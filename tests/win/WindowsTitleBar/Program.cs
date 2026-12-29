using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using Uno;
using Uno.AppLoader;
using Uno.AppLoader.WinForms;
using Uno.Platform;
using Uno.Platform.EventSources;

static class Program
{
    const int WM_NCHITTEST = 0x0084;
    const int WM_LBUTTONDOWN = 0x0201;
    const int HTTRANSPARENT = -1;
    const int HTCLIENT = 1;
    const int HTTOP = 12;
    const int HTTOPLEFT = 13;
    const int HTTOPRIGHT = 14;
    const int MK_LBUTTON = 0x0001;

    [DllImport("user32.dll")]
    static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);

    static IntPtr MakeLParam(int x, int y) =>
        new IntPtr(unchecked((int)(((uint)(ushort)(short)y << 16) | (ushort)(short)x)));

    sealed class TestApp : Uno.Application
    {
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

            var window = app.Window;
            Check(!window.ExtendContentIntoTitleBar, "ExtendContentIntoTitleBar should default to false.");
            Check(!window.IsMaximized, "IsMaximized should default to false.");

            // (a) Toggling ExtendContentIntoTitleBar preserves exact ClientSize and native window styles.
            var initialClientSize = form.ClientSize;
            var initialOuterHeight = form.Height;
            Check(initialClientSize.Width > 0 && initialClientSize.Height > 0, "Expected non-empty initial ClientSize.");

            window.ExtendContentIntoTitleBar = true;
            Check(window.ExtendContentIntoTitleBar, "ExtendContentIntoTitleBar did not become true.");
            Check(form.FormBorderStyle == FormBorderStyle.Sizable, "ExtendContentIntoTitleBar must preserve FormBorderStyle.Sizable.");
            Check(
                form.ClientSize == initialClientSize,
                $"Enabling ExtendContentIntoTitleBar drifted ClientSize from {initialClientSize} to {form.ClientSize}.");
            Check(
                form.Height < initialOuterHeight,
                $"Enabling ExtendContentIntoTitleBar should reduce outer window height by caption height (before={initialOuterHeight}, after={form.Height}).");
            Check(
                window.ClientSize.X == initialClientSize.Width && window.ClientSize.Y == initialClientSize.Height,
                $"Window.ClientSize ({window.ClientSize.X}x{window.ClientSize.Y}) did not match Form.ClientSize ({initialClientSize.Width}x{initialClientSize.Height}).");

            // (b) SetClientSize while extended produces exact w x h (no +31px OS caption drift).
            var targetSize = new Size(375, 667);
            window.ClientSize = new Int2(targetSize.Width, targetSize.Height);
            Check(
                form.ClientSize == targetSize,
                $"SetClientSize(375, 667) while extended produced {form.ClientSize} instead of {targetSize}.");
            Check(
                glControl.ClientSize == targetSize,
                $"UnoGLControl.ClientSize while extended was {glControl.ClientSize} instead of {targetSize}.");

            var targetSize2 = new Size(520, 410);
            form.SetClientSize(targetSize2.Width, targetSize2.Height);
            Check(
                form.ClientSize == targetSize2,
                $"MainForm.SetClientSize(520, 410) while extended produced {form.ClientSize} instead of {targetSize2}.");

            // (c) WM_NCHITTEST on top border & top corners when Normal vs Maximized.
            form.Location = new Point(200, 150);
            var topLeftScreen = form.PointToScreen(new Point(2, 2));
            var topCenterScreen = form.PointToScreen(new Point(form.ClientSize.Width / 2, 2));
            var topRightScreen = form.PointToScreen(new Point(form.ClientSize.Width - 2, 2));
            var bodyScreen = form.PointToScreen(new Point(form.ClientSize.Width / 2, 24));

            // Client area top must match outer window top (0px OS caption remaining).
            Check(
                form.PointToScreen(Point.Empty).Y == form.Top,
                $"Expected extended client top ({form.PointToScreen(Point.Empty).Y}) to equal window top ({form.Top}).");

            // UnoGLControl delegates top resize strip to MainForm via HTTRANSPARENT,
            // and leaves points below the top strip to default client hit-testing.
            CheckHitTest(glControl.Handle, topLeftScreen, HTTRANSPARENT, "UnoGLControl Normal top-left");
            CheckHitTest(glControl.Handle, topCenterScreen, HTTRANSPARENT, "UnoGLControl Normal top-center");
            CheckHitTest(glControl.Handle, topRightScreen, HTTRANSPARENT, "UnoGLControl Normal top-right");
            CheckHitTestNot(glControl.Handle, bodyScreen, HTTRANSPARENT, "UnoGLControl Normal below top strip");
            var glBodyScreen = glControl.PointToScreen(new Point(glControl.ClientSize.Width / 2, System.Math.Max(24, form.Top - glControl.PointToScreen(Point.Empty).Y + 24)));
            CheckHitTest(glControl.Handle, glBodyScreen, HTCLIENT, "UnoGLControl Normal client body");

            // MainForm maps top resize strip and corners to HTTOPLEFT / HTTOP / HTTOPRIGHT.
            CheckHitTest(form.Handle, topLeftScreen, HTTOPLEFT, "MainForm Normal top-left");
            CheckHitTest(form.Handle, topCenterScreen, HTTOP, "MainForm Normal top-center");
            CheckHitTest(form.Handle, topRightScreen, HTTOPRIGHT, "MainForm Normal top-right");
            CheckHitTest(form.Handle, bodyScreen, HTCLIENT, "MainForm Normal body");

            // (d) Maximize / Restore / ToggleMaximize / IsMaximized / Minimize / IsFullscreen round-trip.
            window.Maximize();
            Check(window.IsMaximized, "Maximize() did not set IsMaximized = true.");
            Check(form.WindowState == FormWindowState.Maximized, "Maximize() did not set WindowState = Maximized.");

            // When Maximized, top border must be HTCLIENT (no top resize grip stealing Fitts's law edge clicks).
            var maxTopCenter = form.PointToScreen(new Point(System.Math.Max(10, form.ClientSize.Width / 2), 2));
            var maxTopRight = form.PointToScreen(new Point(System.Math.Max(2, form.ClientSize.Width - 2), 2));
            CheckHitTestNot(glControl.Handle, maxTopCenter, HTTRANSPARENT, "UnoGLControl Maximized top-center");
            CheckHitTest(glControl.Handle, glControl.PointToScreen(new Point(System.Math.Max(10, glControl.ClientSize.Width / 2), 2)), HTCLIENT, "UnoGLControl Maximized client top");
            CheckHitTest(form.Handle, maxTopCenter, HTCLIENT, "MainForm Maximized top-center");
            CheckHitTest(form.Handle, maxTopRight, HTCLIENT, "MainForm Maximized top-right");

            window.Restore();
            Check(!window.IsMaximized, "Restore() did not clear IsMaximized.");
            Check(form.WindowState == FormWindowState.Normal, "Restore() did not restore WindowState = Normal.");

            window.ToggleMaximize();
            Check(window.IsMaximized, "First ToggleMaximize() did not maximize.");
            window.ToggleMaximize();
            Check(!window.IsMaximized, "Second ToggleMaximize() did not restore.");

            window.Minimize();
            Check(form.WindowState == FormWindowState.Minimized, "Minimize() did not set WindowState = Minimized.");
            window.Restore();
            Check(form.WindowState == FormWindowState.Normal, "Restore() from Minimized did not set WindowState = Normal.");

            // Fullscreen round-trip preserves ExtendContentIntoTitleBar and restores exact ClientSize.
            form.SetClientSize(480, 360);
            Check(form.ClientSize == new Size(480, 360), $"Pre-fullscreen ClientSize was {form.ClientSize}.");
            window.Fullscreen = true;
            Check(window.Fullscreen, "Fullscreen did not become true.");
            Check(!window.IsMaximized, "IsMaximized should be false while Fullscreen.");
            window.Fullscreen = false;
            Check(!window.Fullscreen, "Fullscreen did not become false.");
            Check(window.ExtendContentIntoTitleBar, "ExtendContentIntoTitleBar should remain true after fullscreen round-trip.");
            Check(form.FormBorderStyle == FormBorderStyle.Sizable, "FormBorderStyle should be restored to Sizable after fullscreen.");
            Check(
                form.ClientSize == new Size(480, 360),
                $"Fullscreen round-trip drifted extended ClientSize to {form.ClientSize} (expected 480x360).");

            var postFullscreenTop = form.PointToScreen(new Point(form.ClientSize.Width / 2, 2));
            CheckHitTest(form.Handle, postFullscreenTop, HTTOP, "MainForm Normal top-center after fullscreen round-trip");

            // (e) BeginMove() and ShowSystemMenu() are safe no-ops in hidden mode, and BeginMove releases in-flight mouse press.
            var pressedEvents = new List<PointerEventArgs>();
            var releasedEvents = new List<PointerEventArgs>();
            EventHandler<PointerEventArgs> onPressed = (_, e) => pressedEvents.Add(e);
            EventHandler<PointerEventArgs> onReleased = (_, e) => releasedEvents.Add(e);
            MouseSource.PointerPressed += onPressed;
            MouseSource.PointerReleased += onReleased;
            try
            {
                SendMessage(glControl.Handle, WM_LBUTTONDOWN, new IntPtr(MK_LBUTTON), MakeLParam(40, 14));
                Check(pressedEvents.Count == 1, $"Expected 1 PointerPressed from WM_LBUTTONDOWN, got {pressedEvents.Count}.");
                Check(releasedEvents.Count == 0, "Did not expect PointerReleased before BeginMove().");

                window.BeginMove();
                Check(
                    releasedEvents.Count == 1 && releasedEvents[0].MouseButton == MouseButton.Left,
                    $"Expected BeginMove() to release in-flight Left button press (got {releasedEvents.Count} releases).");

                // Calling BeginMove() again with no button held must not emit a duplicate release.
                window.BeginMove();
                Check(releasedEvents.Count == 1, $"Second BeginMove() emitted duplicate release ({releasedEvents.Count}).");

                // ShowSystemMenu must return immediately without blocking when hidden.
                window.ShowSystemMenu(new Int2(40, 14));
            }
            finally
            {
                MouseSource.PointerPressed -= onPressed;
                MouseSource.PointerReleased -= onReleased;
            }

            // Disabling ExtendContentIntoTitleBar preserves ClientSize and restores native title bar height.
            var clientBeforeDisable = form.ClientSize;
            var outerHeightBeforeDisable = form.Height;
            window.ExtendContentIntoTitleBar = false;
            Check(!window.ExtendContentIntoTitleBar, "ExtendContentIntoTitleBar did not become false.");
            Check(
                form.ClientSize == clientBeforeDisable,
                $"Disabling ExtendContentIntoTitleBar drifted ClientSize from {clientBeforeDisable} to {form.ClientSize}.");
            Check(
                form.Height > outerHeightBeforeDisable,
                $"Disabling ExtendContentIntoTitleBar should restore outer window height (before={outerHeightBeforeDisable}, after={form.Height}).");
        }

        Console.WriteLine("WindowsTitleBar tests passed.");
    }

    static void CheckHitTest(IntPtr hwnd, Point screenPt, int expected, string label)
    {
        var result = SendMessage(hwnd, WM_NCHITTEST, IntPtr.Zero, MakeLParam(screenPt.X, screenPt.Y)).ToInt32();
        Check(result == expected, $"{label}: expected WM_NCHITTEST={expected}, got {result} at ({screenPt.X}, {screenPt.Y}).");
    }

    static void CheckHitTestNot(IntPtr hwnd, Point screenPt, int disallowed, string label)
    {
        var result = SendMessage(hwnd, WM_NCHITTEST, IntPtr.Zero, MakeLParam(screenPt.X, screenPt.Y)).ToInt32();
        Check(result != disallowed, $"{label}: did not expect WM_NCHITTEST={disallowed} at ({screenPt.X}, {screenPt.Y}).");
    }

    static void Check(bool condition, string message)
    {
        if (!condition)
            throw new Exception(message);
    }
}
