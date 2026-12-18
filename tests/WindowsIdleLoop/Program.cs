using System;
using System.Diagnostics;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;
using Uno.AppLoader;
using Uno.AppLoader.WinForms;
using Uno.Platform;
using Uno.Platform.Internal;

static class Program
{
    const int WM_APP = 0x8000;
    const int WM_APP_MINIMIZE = 0x8001;
    const int WM_CLOSE = 0x0010;

    [DllImport("user32.dll")]
    static extern bool PostMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);

    sealed class TestApp : Uno.Application
    {
        public volatile bool Redraw = true;
        public int Updates;
        public int Draws;

        public override bool NeedsRedraw => Redraw;
        public override void Update() => Interlocked.Increment(ref Updates);
        public override void Draw() => Interlocked.Increment(ref Draws);
    }

    sealed class WakeHook : NativeWindow
    {
        readonly Form _form;
        public readonly ManualResetEventSlim Received = new ManualResetEventSlim(false);
        public readonly ManualResetEventSlim Minimized = new ManualResetEventSlim(false);
        public long ReceivedTimestamp;

        public WakeHook(Form form)
        {
            _form = form;
            AssignHandle(form.Handle);
        }

        protected override void WndProc(ref Message m)
        {
            if (m.Msg == WM_APP && !Received.IsSet)
            {
                ReceivedTimestamp = Stopwatch.GetTimestamp();
                Received.Set();
                return;
            }

            if (m.Msg == WM_APP_MINIMIZE)
            {
                _form.WindowState = FormWindowState.Minimized;
                Minimized.Set();
                return;
            }

            base.WndProc(ref m);
        }
    }

    [STAThread]
    static void Main()
    {
        Environment.SetEnvironmentVariable("UNO_WINDOW_HIDDEN", "1");

        TestApp app = null;
        using (var form = new MainForm(() => app = new TestApp()))
        {
            Check(app != null, "MainForm did not invoke initializeApp.");
            Check(!form.Visible, "UNO_WINDOW_HIDDEN=1 must keep MainForm hidden.");

            var glControl = form.Controls.OfType<UnoGLControl>().SingleOrDefault();
            Check(glControl != null, "MainForm did not create an UnoGLControl child.");

            // 1. Bootstrapper.OnUpdate() must allocate 0 bytes per tick after warmup.
            double lastSeenTime = -1;
            EventHandler<TimerEventArgs> tickHandler = (_, e) => lastSeenTime = e.CurrentTime;
            Displays.MainDisplay.Tick += tickHandler;
            try
            {
                for (int i = 0; i < 64; i++)
                    Bootstrapper.OnUpdate();

                Check(lastSeenTime > 0, $"Expected positive TimerEventArgs.CurrentTime, got {lastSeenTime}.");

                var beforeBytes = GC.GetAllocatedBytesForCurrentThread();
                for (int i = 0; i < 1000; i++)
                    Bootstrapper.OnUpdate();
                var allocated = GC.GetAllocatedBytesForCurrentThread() - beforeBytes;

                Check(
                    allocated == 0,
                    $"Bootstrapper.OnUpdate() allocated {allocated} bytes across 1,000 ticks (expected 0).");
            }
            finally
            {
                Displays.MainDisplay.Tick -= tickHandler;
            }

            // 2. UnoGLControl.OnRender(out bool drewFrame) reports whether a frame was drawn.
            app.Redraw = true;
            Check(glControl.OnRender(out var drewActive), "Active OnRender(out bool) returned false.");
            Check(drewActive, "Expected drewFrame=true when NeedsRedraw=true.");

            app.Redraw = false;
            // Flush any initial _wasResized follow-up frame before asserting idle no-draw.
            Check(glControl.OnRender(out _), "Second OnRender(out bool) returned false.");
            Check(glControl.OnRender(out var drewIdle), "Idle OnRender(out bool) returned false.");
            Check(!drewIdle, "Expected drewFrame=false when NeedsRedraw=false and size unchanged.");

            // 3. Drive real MainForm.MainLoop(): active vs idle throttling + instant Win32 wakeup.
            var formHandle = form.Handle;
            var idleTickSignal = new AutoResetEvent(false);
            bool watchIdleTicks = false;
            glControl.PreUpdate += () =>
            {
                if (watchIdleTicks)
                    idleTickSignal.Set();
            };

            Exception driverError = null;
            int activeTicks = 0;
            int idleTicks = 0;
            double wakeLatencyMs = -1;
            int postWakeActiveTicks = 0;
            int minimizedTicks = 0;
            var wakeHook = new WakeHook(form);

            var driver = new Thread(() =>
            {
                try
                {
                    // Phase A: Active mode (NeedsRedraw=true) over 400 ms.
                    app.Redraw = true;
                    Thread.Sleep(60); // Let MainLoop enter steady state.
                    var startActive = Volatile.Read(ref app.Updates);
                    Thread.Sleep(400);
                    activeTicks = Volatile.Read(ref app.Updates) - startActive;

                    // Phase B: Idle mode (NeedsRedraw=false, no input).
                    // Wait 380 ms to cross the 250 ms active->idle threshold cleanly.
                    app.Redraw = false;
                    Thread.Sleep(380);
                    var startIdle = Volatile.Read(ref app.Updates);
                    Thread.Sleep(400);
                    idleTicks = Volatile.Read(ref app.Updates) - startIdle;

                    // Phase C: Instant Win32 message wakeup during idle wait.
                    // Wait for an idle tick to fire, then pause 6 ms so MainLoop is parked inside MsgWaitForMultipleObjects(32 ms).
                    watchIdleTicks = true;
                    idleTickSignal.Reset();
                    Check(idleTickSignal.WaitOne(500), "Did not observe an idle tick within 500 ms.");
                    watchIdleTicks = false;
                    Thread.Sleep(6);

                    var postStartUpdates = Volatile.Read(ref app.Updates);
                    var sentTs = Stopwatch.GetTimestamp();
                    Check(PostMessage(formHandle, WM_APP, IntPtr.Zero, IntPtr.Zero), "PostMessage(WM_APP) failed.");
                    Check(wakeHook.Received.Wait(500), "MainLoop did not wake and pump WM_APP within 500 ms.");
                    wakeLatencyMs = (wakeHook.ReceivedTimestamp - sentTs) * 1000.0 / Stopwatch.Frequency;

                    // Verify MainLoop snapped back into active cadence immediately after waking
                    // (measured over 200 ms, comfortably inside the 250 ms active window).
                    Thread.Sleep(200);
                    postWakeActiveTicks = Volatile.Read(ref app.Updates) - postStartUpdates;

                    // Phase D: Minimized mode must stay throttled (~20 Hz) even when NeedsRedraw=true.
                    app.Redraw = true;
                    Check(PostMessage(formHandle, WM_APP_MINIMIZE, IntPtr.Zero, IntPtr.Zero), "PostMessage(WM_APP_MINIMIZE) failed.");
                    Check(wakeHook.Minimized.Wait(500), "MainLoop did not process WM_APP_MINIMIZE within 500 ms.");
                    Thread.Sleep(60);
                    var startMin = Volatile.Read(ref app.Updates);
                    Thread.Sleep(300);
                    minimizedTicks = Volatile.Read(ref app.Updates) - startMin;
                }
                catch (Exception ex)
                {
                    driverError = ex;
                }
                finally
                {
                    // Close cleanly on the UI thread via WM_CLOSE.
                    PostMessage(formHandle, WM_CLOSE, IntPtr.Zero, IntPtr.Zero);
                }
            })
            {
                IsBackground = true
            };

            driver.Start();
            try
            {
                form.MainLoop();
            }
            finally
            {
                driver.Join(5000);
                wakeHook.ReleaseHandle();
            }

            if (driverError != null)
                throw new Exception("MainLoop test driver failed.", driverError);

            Console.WriteLine(
                $"IdleLoop metrics: active={activeTicks} ticks/400ms, idle={idleTicks} ticks/400ms, wake={wakeLatencyMs:F2} ms, postWake={postWakeActiveTicks} ticks/200ms, minimized={minimizedTicks} ticks/300ms");

            var expectedPostWakeMin = Math.Max(4, (int)Math.Floor(activeTicks * (200.0 / 400.0) * 0.6));
            var expectedIdleIn200Ms = idleTicks * (200.0 / 400.0);

            Check(activeTicks >= 10, $"Expected active mode to run unthrottled (>=10 ticks/400ms), got {activeTicks}.");
            Check(idleTicks >= 4, $"Expected idle mode to keep background ticks alive (>=4 ticks/400ms), got {idleTicks}.");
            Check(idleTicks <= 18, $"Expected idle mode to throttle ticks (<=18 ticks/400ms), got {idleTicks}.");
            Check(
                idleTicks < activeTicks,
                $"Expected idle ticks ({idleTicks}) to be strictly fewer than active ticks ({activeTicks}).");
            Check(
                wakeLatencyMs >= 0 && wakeLatencyMs < 20.0,
                $"Expected Win32 message wakeup latency < 20 ms during idle wait, got {wakeLatencyMs:F2} ms.");
            Check(
                postWakeActiveTicks >= expectedPostWakeMin && postWakeActiveTicks > expectedIdleIn200Ms,
                $"Expected MainLoop to snap back to active cadence after Win32 message wakeup (>={expectedPostWakeMin} and >{expectedIdleIn200Ms:F1} ticks/200ms), got {postWakeActiveTicks}.");
            Check(
                minimizedTicks >= 2 && minimizedTicks <= 12,
                $"Expected minimized mode to throttle to ~20 Hz (2..12 ticks/300ms), got {minimizedTicks}.");
        }

        Console.WriteLine("WindowsIdleLoop tests passed.");
    }

    static void Check(bool condition, string message)
    {
        if (!condition)
            throw new Exception(message);
    }
}
