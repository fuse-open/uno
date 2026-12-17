using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Drawing;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;
using Uno.AppLoader;
using Uno.AppLoader.WinForms;
using Uno.Platform;
using Uno.Platform.EventSources;

static class Program
{
    const int CS_VREDRAW = 0x0001;
    const int CS_HREDRAW = 0x0002;
    const int CS_OWNDC = 0x0020;
    const int GCL_STYLE = -26;

    const int WM_ERASEBKGND = 0x0014;
    const int WM_TIMER = 0x0113;
    const int WM_MOUSEWHEEL = 0x020A;
    const int WM_MOUSEHWHEEL = 0x020E;
    const int WM_ENTERSIZEMOVE = 0x0231;
    const int WM_EXITSIZEMOVE = 0x0232;
    const int WM_DPICHANGED = 0x02E0;
    const ushort MK_SHIFT = 0x0004;

    static readonly IntPtr DpiAwarenessContextPerMonitorAwareV2 = new IntPtr(-4);
    static readonly IntPtr ResizeTimerId = new IntPtr(1);

    [StructLayout(LayoutKind.Sequential)]
    struct RECT
    {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }

    [DllImport("user32.dll", SetLastError = true)]
    static extern bool GetKeyboardState([Out] byte[] state);

    [DllImport("user32.dll", SetLastError = true)]
    static extern bool SetKeyboardState(byte[] state);

    [DllImport("user32.dll")]
    static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);

    [DllImport("user32.dll")]
    static extern bool KillTimer(IntPtr hWnd, IntPtr uIDEvent);

    [DllImport("user32.dll", EntryPoint = "GetClassLongPtrW")]
    static extern IntPtr GetClassLongPtr64(IntPtr hWnd, int nIndex);

    [DllImport("user32.dll", EntryPoint = "GetClassLongW")]
    static extern uint GetClassLong32(IntPtr hWnd, int nIndex);

    static int GetWindowClassStyle(IntPtr hWnd) =>
        IntPtr.Size == 8
            ? unchecked((int)GetClassLongPtr64(hWnd, GCL_STYLE).ToInt64())
            : unchecked((int)GetClassLong32(hWnd, GCL_STYLE));

    [DllImport("user32.dll")]
    static extern IntPtr GetThreadDpiAwarenessContext();

    [DllImport("user32.dll")]
    static extern bool AreDpiAwarenessContextsEqual(IntPtr dpiContextA, IntPtr dpiContextB);

    static IntPtr MakeWParam(ushort low, short high) =>
        new IntPtr(unchecked((int)(((uint)(ushort)high << 16) | low)));

    static IntPtr MakeDpiWParam(ushort dpiX, ushort dpiY) =>
        new IntPtr(unchecked((int)(((uint)dpiY << 16) | dpiX)));

    sealed class TestApp : Uno.Application
    {
        public int Updates;
        public int Draws;

        public override void Update() => Updates++;
        public override void Draw() => Draws++;
    }

    [STAThread]
    static void Main()
    {
        Environment.SetEnvironmentVariable("UNO_WINDOW_HIDDEN", "1");

        // 1. Per-Monitor V2 DPI awareness and DPI lookup.
        DpiAwareness.SetPerMonitorV2DpiAware();
        DpiAwareness.SetPerMonitorV2DpiAware(); // Idempotent when already set.

        try
        {
            var currentContext = GetThreadDpiAwarenessContext();
            Check(
                AreDpiAwarenessContextsEqual(currentContext, DpiAwarenessContextPerMonitorAwareV2),
                "Process did not enter Per-Monitor V2 DPI awareness.");
        }
        catch (EntryPointNotFoundException)
        {
            // Older Windows versions before 10 1703 fall back to MonitorAware.
        }

        var systemDpi = DpiAwareness.GetDpi(IntPtr.Zero);
        Check(systemDpi > 0 && systemDpi <= 10.0, $"Expected positive DPI scale for IntPtr.Zero, got {systemDpi}.");

        TestApp app = null;
        UnoGLControl glControlRef = null;
        using (var form = new MainForm(() => app = new TestApp()))
        {
            Check(app != null, "MainForm did not invoke initializeApp.");
            Check(!form.Visible, "UNO_WINDOW_HIDDEN=1 must keep MainForm hidden.");

            var glControl = form.Controls.OfType<UnoGLControl>().SingleOrDefault();
            Check(glControl != null, "MainForm did not create an UnoGLControl child.");
            glControlRef = glControl;

            var windowDpi = DpiAwareness.GetDpi(form.Handle);
            Check(windowDpi > 0 && windowDpi <= 10.0, $"Expected positive DPI scale for form handle, got {windowDpi}.");
            CheckClose(glControl.CoreWindow.GetDensity(), (float)windowDpi, "Initial window density did not match GetDpi(Handle).");

            // 2. UnoGLControl CreateParams and native class style: CS_OWNDC set, CS_HREDRAW/CS_VREDRAW absent.
            var createParamsProp = typeof(Control).GetProperty("CreateParams", BindingFlags.Instance | BindingFlags.NonPublic);
            Check(createParamsProp != null, "Could not inspect Control.CreateParams.");
            var cp = (CreateParams)createParamsProp.GetValue(glControl);
            Check((cp.ClassStyle & CS_OWNDC) != 0, $"Expected CS_OWNDC in CreateParams.ClassStyle (0x{cp.ClassStyle:X}).");
            Check((cp.ClassStyle & CS_HREDRAW) == 0, $"Expected CS_HREDRAW to be absent from CreateParams.ClassStyle (0x{cp.ClassStyle:X}).");
            Check((cp.ClassStyle & CS_VREDRAW) == 0, $"Expected CS_VREDRAW to be absent from CreateParams.ClassStyle (0x{cp.ClassStyle:X}).");

            var nativeClassStyle = GetWindowClassStyle(glControl.Handle);
            Check((nativeClassStyle & CS_OWNDC) != 0, $"Expected CS_OWNDC in native window class style (0x{nativeClassStyle:X}).");
            Check((nativeClassStyle & CS_HREDRAW) == 0, $"Expected CS_HREDRAW absent in native window class style (0x{nativeClassStyle:X}).");
            Check((nativeClassStyle & CS_VREDRAW) == 0, $"Expected CS_VREDRAW absent in native window class style (0x{nativeClassStyle:X}).");

            // 3. Horizontal wheel (WM_MOUSEHWHEEL) and Shift + MouseWheel.
            TestMouseWheel(glControl);

            // 4. WM_ERASEBKGND returns 1 to suppress GDI flicker during resize.
            var eraseResult = SendMessage(form.Handle, WM_ERASEBKGND, IntPtr.Zero, IntPtr.Zero);
            Check(eraseResult == new IntPtr(1), $"Expected WM_ERASEBKGND to return 1, got {eraseResult}.");

            // 5. Re-entrancy guard and zero-size (minimized) safety in UnoGLControl.OnRender.
            int preUpdates = 0, postDraws = 0, resizedCount = 0;
            bool testedReentrancy = false;
            int nestedPreUpdates = 0;
            glControl.PreUpdate += () =>
            {
                preUpdates++;
                if (!testedReentrancy)
                {
                    testedReentrancy = true;
                    var beforeNested = preUpdates;
                    Check(glControl.OnRender(), "Reentrant OnRender() should return true without failing.");
                    nestedPreUpdates = preUpdates - beforeNested;
                }
            };
            glControl.PostDraw += () => postDraws++;
            app.Window.Resized += (_, __) => resizedCount++;

            Check(glControl.OnRender(), "Initial UnoGLControl.OnRender() failed.");
            Check(testedReentrancy, "Initial OnRender() did not invoke PreUpdate.");
            Check(nestedPreUpdates == 0, $"Reentrant OnRender() was not guarded (nested PreUpdate calls: {nestedPreUpdates}).");
            Check(app.Updates >= 1 && app.Draws >= 1 && postDraws >= 1, "Initial OnRender() did not run update/draw.");

            // Zero-size (minimized) render must no-op and return true.
            var updatesBeforeEmpty = app.Updates;
            glControl.Dock = DockStyle.None;
            glControl.Size = Size.Empty;
            Check(glControl.OnRender(), "Zero-size OnRender() should return true (keep MainLoop alive).");
            Check(app.Updates == updatesBeforeEmpty, "Zero-size OnRender() should not draw when ClientSize is empty.");
            glControl.Dock = DockStyle.Fill;

            // 6. Live resize cycle: WM_ENTERSIZEMOVE -> WM_SIZE -> WM_TIMER -> WM_EXITSIZEMOVE.
            var updatesBeforeResize = app.Updates;
            var drawsBeforeResize = app.Draws;
            var postDrawsBeforeResize = postDraws;
            var resizedBeforeResize = resizedCount;

            SendMessage(form.Handle, WM_ENTERSIZEMOVE, IntPtr.Zero, IntPtr.Zero);
            form.ClientSize = new Size(form.ClientSize.Width + 40, form.ClientSize.Height + 30);

            Check(app.Updates > updatesBeforeResize, "WM_SIZE during WM_ENTERSIZEMOVE did not trigger live Update.");
            Check(app.Draws > drawsBeforeResize && postDraws > postDrawsBeforeResize, "WM_SIZE during WM_ENTERSIZEMOVE did not trigger live Draw.");
            Check(resizedCount > resizedBeforeResize, "Resizing MainForm did not raise Window.Resized.");

            var updatesBeforeTimer = app.Updates;
            Thread.Sleep(20);
            SendMessage(form.Handle, WM_TIMER, ResizeTimerId, IntPtr.Zero);
            Check(app.Updates > updatesBeforeTimer, "Resize WM_TIMER did not drive live render during size/move.");

            var updatesBeforeExit = app.Updates;
            SendMessage(form.Handle, WM_EXITSIZEMOVE, IntPtr.Zero, IntPtr.Zero);
            Check(app.Updates > updatesBeforeExit, "WM_EXITSIZEMOVE did not render final resting frame.");
            Check(!KillTimer(form.Handle, ResizeTimerId), "Resize timer leaked after WM_EXITSIZEMOVE.");

            var updatesAfterExit = app.Updates;
            SendMessage(form.Handle, WM_TIMER, ResizeTimerId, IntPtr.Zero);
            Check(app.Updates == updatesAfterExit, "Stale WM_TIMER after WM_EXITSIZEMOVE should not render.");

            // 7. WM_DPICHANGED with lParam == 0 and with a suggested RECT.
            var updatesBeforeDpi = app.Updates;
            var resizedBeforeDpi = resizedCount;
            var dpiResult = SendMessage(form.Handle, WM_DPICHANGED, MakeDpiWParam(144, 144), IntPtr.Zero);
            Check(dpiResult == IntPtr.Zero, $"Expected WM_DPICHANGED to return 0, got {dpiResult}.");
            CheckClose(glControl.CoreWindow.GetDensity(), 1.5f, "WM_DPICHANGED (144 DPI, lParam=0) did not update density to 1.5.");
            Check(resizedCount > resizedBeforeDpi, "WM_DPICHANGED (lParam=0) did not notify Window.Resized.");
            Check(app.Updates > updatesBeforeDpi, "WM_DPICHANGED (lParam=0) did not render updated DPI frame.");

            var updatesBeforeDpiRect = app.Updates;
            var resizedBeforeDpiRect = resizedCount;
            var rectPtr = Marshal.AllocHGlobal(Marshal.SizeOf<RECT>());
            try
            {
                Marshal.StructureToPtr(new RECT { Left = 80, Top = 90, Right = 600, Bottom = 510 }, rectPtr, false);
                var dpiRectResult = SendMessage(form.Handle, WM_DPICHANGED, MakeDpiWParam(192, 192), rectPtr);
                Check(dpiRectResult == IntPtr.Zero, $"Expected WM_DPICHANGED (with RECT) to return 0, got {dpiRectResult}.");
                CheckClose(glControl.CoreWindow.GetDensity(), 2.0f, "WM_DPICHANGED (192 DPI) did not update density to 2.0.");
                Check(form.Bounds == new Rectangle(80, 90, 520, 420), $"WM_DPICHANGED did not apply suggested RECT (got {form.Bounds}).");
                Check(resizedCount > resizedBeforeDpiRect, "WM_DPICHANGED (with RECT) did not notify Window.Resized.");
                Check(app.Updates > updatesBeforeDpiRect, "WM_DPICHANGED (with RECT) did not render updated DPI frame.");

                // Malformed/empty suggested RECT should not collapse bounds to empty.
                var boundsBeforeEmptyRect = form.Bounds;
                Marshal.StructureToPtr(new RECT { Left = 80, Top = 90, Right = 80, Bottom = 90 }, rectPtr, false);
                var emptyRectResult = SendMessage(form.Handle, WM_DPICHANGED, MakeDpiWParam(144, 144), rectPtr);
                Check(emptyRectResult == IntPtr.Zero, $"Expected WM_DPICHANGED (empty RECT) to return 0, got {emptyRectResult}.");
                CheckClose(glControl.CoreWindow.GetDensity(), 1.5f, "WM_DPICHANGED (empty RECT) should still update density.");
                Check(form.Bounds == boundsBeforeEmptyRect, "WM_DPICHANGED with non-positive RECT should not collapse window bounds.");
            }
            finally
            {
                Marshal.FreeHGlobal(rectPtr);
            }

            // 8. Clean disposal even if a size/move cycle is still active.
            SendMessage(form.Handle, WM_ENTERSIZEMOVE, IntPtr.Zero, IntPtr.Zero);
        }

        Check(glControlRef.IsDisposed, "UnoGLControl was not disposed with MainForm.");
        Check(!glControlRef.OnRender(), "Disposed UnoGLControl.OnRender() should return false without throwing.");

        Console.WriteLine("WindowsWindowing tests passed.");
    }

    static void TestMouseWheel(UnoGLControl glControl)
    {
        var lines = SystemInformation.MouseWheelScrollLines;
        var expectedMode = lines > 0
            ? Uno.Platform.WheelDeltaMode.DeltaLine
            : Uno.Platform.WheelDeltaMode.DeltaPage;
        var expectedMag = lines > 0 ? (float)lines : 1.0f;

        var events = new List<PointerEventArgs>();
        EventHandler<PointerEventArgs> handler = (_, e) => events.Add(e);
        MouseSource.PointerWheelChanged += handler;

        var originalKeyboard = new byte[256];
        if (!GetKeyboardState(originalKeyboard))
            throw new Win32Exception();

        try
        {
            // WM_MOUSEHWHEEL: positive (+120) tilts right -> negative Uno X delta.
            events.Clear();
            var hResultRight = SendMessage(glControl.Handle, WM_MOUSEHWHEEL, MakeWParam(0, 120), IntPtr.Zero);
            Check(hResultRight == IntPtr.Zero, $"Expected WM_MOUSEHWHEEL (+120) to return 0, got {hResultRight}.");
            CheckWheelEvent(events, -expectedMag, 0f, expectedMode, "WM_MOUSEHWHEEL (+120 right tilt)");

            // WM_MOUSEHWHEEL: negative (-120) tilts left -> positive Uno X delta.
            events.Clear();
            var hResultLeft = SendMessage(glControl.Handle, WM_MOUSEHWHEEL, MakeWParam(0, -120), IntPtr.Zero);
            Check(hResultLeft == IntPtr.Zero, $"Expected WM_MOUSEHWHEEL (-120) to return 0, got {hResultLeft}.");
            CheckWheelEvent(events, expectedMag, 0f, expectedMode, "WM_MOUSEHWHEEL (-120 left tilt)");

            // Unshifted WM_MOUSEWHEEL: vertical scroll (+120 up -> +Y).
            var noModifiers = new byte[256];
            if (!SetKeyboardState(noModifiers))
                throw new Win32Exception();
            events.Clear();
            SendMessage(glControl.Handle, WM_MOUSEWHEEL, MakeWParam(0, 120), IntPtr.Zero);
            CheckWheelEvent(events, 0f, expectedMag, expectedMode, "WM_MOUSEWHEEL (+120 unshifted)");

            // Shift + WM_MOUSEWHEEL: scroll down (-120) -> scroll right (-X).
            var shiftState = new byte[256];
            shiftState[(int)Keys.ShiftKey] = 0x80;
            if (!SetKeyboardState(shiftState))
                throw new Win32Exception();
            events.Clear();
            SendMessage(glControl.Handle, WM_MOUSEWHEEL, MakeWParam(MK_SHIFT, -120), IntPtr.Zero);
            CheckWheelEvent(events, -expectedMag, 0f, expectedMode, "Shift + WM_MOUSEWHEEL (-120)");

            // Shift + WM_MOUSEWHEEL: scroll up (+120) -> scroll left (+X).
            events.Clear();
            SendMessage(glControl.Handle, WM_MOUSEWHEEL, MakeWParam(MK_SHIFT, 120), IntPtr.Zero);
            CheckWheelEvent(events, expectedMag, 0f, expectedMode, "Shift + WM_MOUSEWHEEL (+120)");
        }
        finally
        {
            MouseSource.PointerWheelChanged -= handler;
            if (!SetKeyboardState(originalKeyboard))
                throw new Win32Exception();
        }
    }

    static void CheckWheelEvent(
        List<PointerEventArgs> events,
        float expectedX,
        float expectedY,
        Uno.Platform.WheelDeltaMode expectedMode,
        string label)
    {
        Check(events.Count == 1, $"{label}: expected 1 PointerWheelChanged event, got {events.Count}.");
        var e = events[0];
        CheckClose(e.WheelDelta.X, expectedX, $"{label}: unexpected WheelDelta.X (got {e.WheelDelta.X}, expected {expectedX}).");
        CheckClose(e.WheelDelta.Y, expectedY, $"{label}: unexpected WheelDelta.Y (got {e.WheelDelta.Y}, expected {expectedY}).");
        Check(e.WheelDeltaMode == expectedMode, $"{label}: unexpected WheelDeltaMode (got {e.WheelDeltaMode}, expected {expectedMode}).");
    }

    static void CheckClose(float actual, float expected, string message)
    {
        if (Math.Abs(actual - expected) > 1e-4f)
            throw new Exception($"{message} (actual={actual}, expected={expected})");
    }

    static void Check(bool condition, string message)
    {
        if (!condition)
            throw new Exception(message);
    }
}
