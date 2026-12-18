using System;
using System.ComponentModel;
using System.Drawing;
using System.Linq;
using System.Runtime.InteropServices;
using System.Security;
using System.Threading;
using System.Windows.Forms;
using Uno.Diagnostics;
using Uno.Platform.Internal;
using Uno.AppLoader.WinForms;

namespace Uno.AppLoader
{
    public partial class MainForm : Form, IUnoWindow
    {
        const int WM_SIZE = 0x0005;
        const int WM_ERASEBKGND = 0x0014;
        const int WM_NCCALCSIZE = 0x0083;
        const int WM_NCHITTEST = 0x0084;
        const int WM_NCLBUTTONDOWN = 0x00A1;
        const int WM_SYSCOMMAND = 0x0112;
        const int WM_TIMER = 0x0113;
        const int WM_ENTERSIZEMOVE = 0x0231;
        const int WM_EXITSIZEMOVE = 0x0232;
        const int WM_DPICHANGED = 0x02E0;
        const int HTCLIENT = 1;
        const int HTCAPTION = 2;
        const int HTLEFT = 10;
        const int HTRIGHT = 11;
        const int HTTOP = 12;
        const int HTTOPLEFT = 13;
        const int HTTOPRIGHT = 14;
        const int SM_CXSIZEFRAME = 32;
        const int SM_CYSIZEFRAME = 33;
        const int SM_CXPADDEDBORDER = 92;
        const uint SWP_NOSIZE = 0x0001;
        const uint SWP_NOMOVE = 0x0002;
        const uint SWP_NOZORDER = 0x0004;
        const uint SWP_NOACTIVATE = 0x0010;
        const uint SWP_FRAMECHANGED = 0x0020;
        const uint MONITOR_DEFAULTTONEAREST = 0x00000002;
        const uint MF_BYCOMMAND = 0x00000000;
        const uint MF_ENABLED = 0x00000000;
        const uint MF_GRAYED = 0x00000001;
        const uint TPM_RIGHTBUTTON = 0x0002;
        const uint TPM_RETURNCMD = 0x0100;
        const uint SC_SIZE = 0xF000;
        const uint SC_MOVE = 0xF010;
        const uint SC_MINIMIZE = 0xF020;
        const uint SC_MAXIMIZE = 0xF030;
        const uint SC_RESTORE = 0xF120;
        const int DWMWA_USE_IMMERSIVE_DARK_MODE_BEFORE_20H1 = 19;
        const int DWMWA_USE_IMMERSIVE_DARK_MODE = 20;
        static readonly IntPtr ResizeTimerId = new IntPtr(1);
        const double IdleThresholdSeconds = 0.25;
        const uint IdleWaitMs = 32;
        const uint MinimizedWaitMs = 50;
        const uint QS_ALLINPUT = 0x04FF;
        const uint WAIT_OBJECT_0 = 0;

        FormWindowState _state = FormWindowState.Normal;
        FormBorderStyle _style = FormBorderStyle.Sizable;
        Size _preFullscreenClientSize;
        bool _extendContentIntoTitleBar;
        readonly UnoGLControl _control = new UnoGLControl();
        bool _inSizeMove;
        bool _resizeTimerActive;
        double _lastResizeRenderTime;

        public MainForm(Action initializeApp)
        {
            InitializeComponent();
            ResizeRedraw = false;
            Controls.Add(_control);
            _control.Initialize(this);
            var dpi = DpiAwareness.GetDpi(Handle);
            _control.SetDensity((float)dpi);
            ClientSize = new Size((int)(375*dpi), (int)(667*dpi));
            FormClosing += (sender, e) => e.Cancel = _control.OnClosing();
            FormClosed += (sender, e) =>
            {
                StopResizeTimer();
                _control.OnClosed();
            };
            Title = GetAssemblyTitle();

            initializeApp();
            DotNetApplication.Start();
        }

        protected override void SetVisibleCore(bool value)
        {
            base.SetVisibleCore(Environment.GetEnvironmentVariable("UNO_WINDOW_HIDDEN") != "1" && value);
        }

        string GetAssemblyTitle()
        {
            return (string) typeof(MainForm).Assembly.CustomAttributes
                .First(a => a.AttributeType.Name == "AssemblyTitleAttribute")
                .ConstructorArguments.First().Value;
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            if (_extendContentIntoTitleBar)
                ApplyTitleBarFrame();
        }

        int GetTopResizeBorderThickness()
        {
            var dpiScale = _control.CoreWindow.GetDensity();
            var dpi = dpiScale > 0 ? (uint)System.Math.Round(dpiScale * 96.0) : 96u;
            int nativeBorder;
            try
            {
                nativeBorder = GetSystemMetricsForDpi(SM_CYSIZEFRAME, dpi)
                    + GetSystemMetricsForDpi(SM_CXPADDEDBORDER, dpi);
            }
            catch (EntryPointNotFoundException)
            {
                nativeBorder = GetSystemMetrics(SM_CYSIZEFRAME) + GetSystemMetrics(SM_CXPADDEDBORDER);
            }

            var minBorder = (int)System.Math.Ceiling(6.0 * (dpiScale > 0 ? dpiScale : 1.0));
            return System.Math.Max(nativeBorder, minBorder);
        }

        int GetHorizontalResizeBorderThickness()
        {
            var dpiScale = _control.CoreWindow.GetDensity();
            var dpi = dpiScale > 0 ? (uint)System.Math.Round(dpiScale * 96.0) : 96u;
            try
            {
                return GetSystemMetricsForDpi(SM_CXSIZEFRAME, dpi)
                    + GetSystemMetricsForDpi(SM_CXPADDEDBORDER, dpi);
            }
            catch (EntryPointNotFoundException)
            {
                return GetSystemMetrics(SM_CXSIZEFRAME) + GetSystemMetrics(SM_CXPADDEDBORDER);
            }
        }

        void ApplyTitleBarFrame()
        {
            if (IsDisposed || !IsHandleCreated)
                return;

            var extended = _extendContentIntoTitleBar && !IsFullscreen;
            try
            {
                var margins = new MARGINS { cyTopHeight = extended ? 1 : 0 };
                DwmExtendFrameIntoClientArea(Handle, ref margins);

                var dark = extended ? 1 : 0;
                if (DwmSetWindowAttribute(Handle, DWMWA_USE_IMMERSIVE_DARK_MODE, ref dark, sizeof(int)) != 0)
                    DwmSetWindowAttribute(Handle, DWMWA_USE_IMMERSIVE_DARK_MODE_BEFORE_20H1, ref dark, sizeof(int));
            }
            catch (DllNotFoundException)
            {
                // DWM unavailable on older or headless Windows configurations.
            }
            catch (EntryPointNotFoundException)
            {
            }

            SetWindowPos(
                Handle,
                IntPtr.Zero,
                0,
                0,
                0,
                0,
                SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE);
        }

        protected override Size SizeFromClientSize(Size clientSize)
        {
            if (_extendContentIntoTitleBar && !IsFullscreen && IsHandleCreated && WindowState == FormWindowState.Normal)
            {
                if (GetWindowRect(Handle, out var wr) && GetClientRect(Handle, out var cr))
                {
                    var ncWidth = (wr.Right - wr.Left) - (cr.Right - cr.Left);
                    var ncHeight = (wr.Bottom - wr.Top) - (cr.Bottom - cr.Top);
                    if (ncWidth >= 0 && ncHeight >= 0)
                        return new Size(clientSize.Width + ncWidth, clientSize.Height + ncHeight);
                }
            }

            var baseSize = base.SizeFromClientSize(clientSize);
            if (_extendContentIntoTitleBar && !IsFullscreen)
            {
                var ncWidth = baseSize.Width - clientSize.Width;
                var bottomFrame = System.Math.Max(0, ncWidth / 2);
                return new Size(baseSize.Width, clientSize.Height + bottomFrame);
            }

            return baseSize;
        }

        protected override void SetClientSizeCore(int x, int y)
        {
            if (_extendContentIntoTitleBar && !IsFullscreen)
            {
                var windowSize = SizeFromClientSize(new Size(x, y));
                SetBoundsCore(Location.X, Location.Y, windowSize.Width, windowSize.Height, BoundsSpecified.Size);
                return;
            }

            base.SetClientSizeCore(x, y);
        }

        protected override void OnHandleDestroyed(EventArgs e)
        {
            _inSizeMove = false;
            StopResizeTimer();
            base.OnHandleDestroyed(e);
        }

        protected override void OnPaintBackground(PaintEventArgs e)
        {
            // UnoGLControl fills the client area and paints via OpenGL; avoid WinForms flicker.
        }

        void StartResizeTimer()
        {
            if (!_resizeTimerActive && IsHandleCreated)
                _resizeTimerActive = SetTimer(Handle, ResizeTimerId, 16, IntPtr.Zero) != IntPtr.Zero;
        }

        void StopResizeTimer()
        {
            if (!_resizeTimerActive)
                return;

            if (IsHandleCreated)
                KillTimer(Handle, ResizeTimerId);

            _resizeTimerActive = false;
        }

        void RenderDuringResize(bool fromTimer = false)
        {
            if (IsDisposed || Disposing || !IsHandleCreated || WindowState == FormWindowState.Minimized)
                return;

            var now = Clock.GetSeconds();
            if (fromTimer && now - _lastResizeRenderTime < 0.012)
                return;

            _lastResizeRenderTime = now;
            _control.OnRender();
        }

        protected override void WndProc(ref Message m)
        {
            switch (m.Msg)
            {
                case WM_NCCALCSIZE:
                    if (_extendContentIntoTitleBar && !IsFullscreen && m.WParam != IntPtr.Zero && m.LParam != IntPtr.Zero)
                    {
                        var nccsp = Marshal.PtrToStructure<NCCALCSIZE_PARAMS>(m.LParam);
                        var origTop = nccsp.rgrc0.Top;
                        base.WndProc(ref m);
                        nccsp = Marshal.PtrToStructure<NCCALCSIZE_PARAMS>(m.LParam);

                        if (IsZoomed(Handle))
                        {
                            var monitor = MonitorFromWindow(Handle, MONITOR_DEFAULTTONEAREST);
                            var mi = new MONITORINFO { cbSize = Marshal.SizeOf<MONITORINFO>() };
                            if (monitor != IntPtr.Zero && GetMonitorInfo(monitor, ref mi))
                                nccsp.rgrc0.Top = System.Math.Max(origTop, mi.rcWork.Top);
                            else
                                nccsp.rgrc0.Top = origTop + GetTopResizeBorderThickness();
                        }
                        else
                        {
                            nccsp.rgrc0.Top = origTop;
                        }

                        Marshal.StructureToPtr(nccsp, m.LParam, false);
                        m.Result = IntPtr.Zero;
                        return;
                    }
                    break;

                case WM_NCHITTEST:
                    base.WndProc(ref m);
                    if (_extendContentIntoTitleBar && !IsFullscreen && !IsMaximized)
                    {
                        var hit = m.Result.ToInt64();
                        if (hit == HTCLIENT || hit == HTLEFT || hit == HTRIGHT)
                        {
                            var screenX = unchecked((short)(m.LParam.ToInt64() & 0xFFFF));
                            var screenY = unchecked((short)((m.LParam.ToInt64() >> 16) & 0xFFFF));
                            if (GetWindowRect(Handle, out var wr))
                            {
                                var topBorder = GetTopResizeBorderThickness();
                                if (screenY >= wr.Top && screenY < wr.Top + topBorder)
                                {
                                    var cornerWidth = GetHorizontalResizeBorderThickness() + topBorder;
                                    if (screenX < wr.Left + cornerWidth)
                                        m.Result = new IntPtr(HTTOPLEFT);
                                    else if (screenX >= wr.Right - cornerWidth)
                                        m.Result = new IntPtr(HTTOPRIGHT);
                                    else
                                        m.Result = new IntPtr(HTTOP);
                                }
                            }
                        }
                    }
                    return;

                case WM_ERASEBKGND:
                    m.Result = new IntPtr(1);
                    return;

                case WM_ENTERSIZEMOVE:
                    _inSizeMove = true;
                    StartResizeTimer();
                    base.WndProc(ref m);
                    return;

                case WM_EXITSIZEMOVE:
                    _inSizeMove = false;
                    StopResizeTimer();
                    base.WndProc(ref m);
                    RenderDuringResize();
                    return;

                case WM_SIZE:
                    base.WndProc(ref m);
                    if (_inSizeMove)
                        RenderDuringResize();
                    return;

                case WM_TIMER:
                    if (m.WParam == ResizeTimerId)
                    {
                        if (_inSizeMove)
                            RenderDuringResize(fromTimer: true);
                        else
                            StopResizeTimer();
                        return;
                    }
                    break;

                case WM_DPICHANGED:
                    var dpiX = unchecked((ushort)(m.WParam.ToInt64() & 0xFFFF));
                    if (dpiX > 0)
                        _control.SetDensity(dpiX / 96.0f);

                    if (m.LParam != IntPtr.Zero)
                    {
                        var suggested = Marshal.PtrToStructure<RECT>(m.LParam);
                        var width = suggested.Right - suggested.Left;
                        var height = suggested.Bottom - suggested.Top;
                        if (width > 0 && height > 0)
                        {
                            SetWindowPos(
                                Handle,
                                IntPtr.Zero,
                                suggested.Left,
                                suggested.Top,
                                width,
                                height,
                                SWP_NOZORDER | SWP_NOACTIVATE);
                        }
                    }

                    _control.NotifySizeChanged();
                    RenderDuringResize();
                    m.Result = IntPtr.Zero;
                    return;
            }

            base.WndProc(ref m);
        }

        public void MainLoop()
        {
            var context = new ApplicationContext(this);
            context.MainForm.Visible = true;

            var openAdapter = new D3DKMT_OPENADAPTERFROMHDC();
            var waitForVblankEvent = new D3DKMT_WAITFORVERTICALBLANKEVENT();

            openAdapter.hDc = CreateDC(Screen.PrimaryScreen.DeviceName, null, null, IntPtr.Zero);

            bool useD3DKMT = false;
            double targetTime = 1.0 / 60;
            if (D3DKMTOpenAdapterFromHdc(ref openAdapter) == 0)
            {
                useD3DKMT = true;
                waitForVblankEvent.hAdapter = openAdapter.hAdapter;
                waitForVblankEvent.hDevice = 0;
                waitForVblankEvent.VidPnSourceId = openAdapter.VidPnSourceId;
            }
            else
            {
                var mode = new DEVMODE();
                if (EnumDisplaySettings(null, ENUM_CURRENT_SETTINGS, ref mode) && mode.dmBitsPerPel > 0 && mode.dmDisplayFrequency > 1)
                    targetTime = 1.0 / mode.dmDisplayFrequency;
            }

            var lastActiveTime = Clock.GetSeconds();
            try
            {
                while (!IsDisposed)
                {
                    var pumpedMessage = false;
                    var msg = new MSG();
                    while (PeekMessage(ref msg, IntPtr.Zero, 0, 0, 0x0001 /*PM_REMOVE*/))
                    {
                        pumpedMessage = true;
                        TranslateMessage(ref msg);
                        DispatchMessage(ref msg);
                    }

                    if (IsDisposed)
                        return;

                    if (pumpedMessage)
                        lastActiveTime = Clock.GetSeconds();

                    var now = Clock.GetSeconds();
                    var minimized = WindowState == FormWindowState.Minimized;
                    var active = !minimized && (now - lastActiveTime) < IdleThresholdSeconds;

                    if (active)
                    {
                        if (useD3DKMT)
                        {
                            D3DKMTWaitForVerticalBlankEvent(ref waitForVblankEvent);

                            if (!_control.OnRender(out var drewFrame))
                                return;

                            if (drewFrame)
                                lastActiveTime = Clock.GetSeconds();
                        }
                        else
                        {
                            var startTime = Clock.GetSeconds();

                            if (!_control.OnRender(out var drewFrame))
                                return;

                            if (drewFrame)
                                lastActiveTime = Clock.GetSeconds();

                            var renderTime = Clock.GetSeconds() - startTime;
                            var msTimeout = (int)((targetTime - renderTime) * 1000.0 + 0.5);

                            if (msTimeout > 0)
                                Thread.Sleep(msTimeout);
                        }
                    }
                    else
                    {
                        if (!_control.OnRender(out var drewFrame))
                            return;

                        if (drewFrame && !minimized)
                        {
                            lastActiveTime = Clock.GetSeconds();
                            continue;
                        }

                        var waitMs = minimized ? MinimizedWaitMs : IdleWaitMs;
                        var waitResult = MsgWaitForMultipleObjects(0, IntPtr.Zero, false, waitMs, QS_ALLINPUT);
                        if (waitResult == WAIT_OBJECT_0 && !minimized)
                            lastActiveTime = Clock.GetSeconds();
                    }
                }
            }
            finally
            {
                StopResizeTimer();
                if (openAdapter.hDc != IntPtr.Zero)
                    DeleteDC(openAdapter.hDc);
            }
        }

        // Set at run time only; the designer must not save them.
        [DesignerSerializationVisibility(DesignerSerializationVisibility.Hidden)]
        public string Title
        {
            get { return Text; }
            set { Text = value; }
        }

        // Set at run time only; the designer must not save them.
        [DesignerSerializationVisibility(DesignerSerializationVisibility.Hidden)]
        public bool IsFullscreen
        {
            get
            {
                return FormBorderStyle == FormBorderStyle.None;
            }
            set
            {
                if (value != IsFullscreen)
                {
                    if (value)
                    {
                        _style = FormBorderStyle;
                        _state = WindowState;
                        _preFullscreenClientSize = WindowState == FormWindowState.Normal ? ClientSize : Size.Empty;
                        WindowState = FormWindowState.Normal;
                        FormBorderStyle = FormBorderStyle.None;
                        WindowState = FormWindowState.Maximized;
                        if (_extendContentIntoTitleBar)
                            ApplyTitleBarFrame();
                    }
                    else
                    {
                        FormBorderStyle = _style;
                        WindowState = _state;
                        if (_extendContentIntoTitleBar)
                        {
                            ApplyTitleBarFrame();
                            if (_state == FormWindowState.Normal &&
                                _preFullscreenClientSize.Width > 0 &&
                                _preFullscreenClientSize.Height > 0)
                            {
                                SetClientSizeCore(_preFullscreenClientSize.Width, _preFullscreenClientSize.Height);
                            }
                        }
                    }
                }
            }
        }

        public void SetClientSize(int width, int height)
        {
            ClientSize = new Size(width, height);
        }

        // Set at run time only; the designer must not save them.
        [DesignerSerializationVisibility(DesignerSerializationVisibility.Hidden)]
        public bool ExtendContentIntoTitleBar
        {
            get { return _extendContentIntoTitleBar; }
            set
            {
                if (value == _extendContentIntoTitleBar)
                    return;

                var preserveClientSize = IsHandleCreated && !IsFullscreen && WindowState == FormWindowState.Normal;
                var previousClientSize = ClientSize;

                _extendContentIntoTitleBar = value;
                ApplyTitleBarFrame();

                if (preserveClientSize && !IsDisposed)
                    SetClientSizeCore(previousClientSize.Width, previousClientSize.Height);
            }
        }

        public bool IsMaximized
        {
            get
            {
                if (IsFullscreen)
                    return false;

                if (IsHandleCreated && Visible)
                    return IsZoomed(Handle);

                return WindowState == FormWindowState.Maximized;
            }
        }

        public void Minimize()
        {
            if (IsDisposed)
                return;

            WindowState = FormWindowState.Minimized;
        }

        public void Maximize()
        {
            if (IsDisposed || IsFullscreen)
                return;

            WindowState = FormWindowState.Maximized;
        }

        public void Restore()
        {
            if (IsDisposed)
                return;

            if (IsFullscreen)
                IsFullscreen = false;

            WindowState = FormWindowState.Normal;
        }

        public void ToggleMaximize()
        {
            if (IsDisposed || IsFullscreen)
                return;

            if (IsMaximized)
                Restore();
            else
                Maximize();
        }

        public void BeginMove()
        {
            if (IsDisposed || !IsHandleCreated || IsFullscreen || WindowState == FormWindowState.Minimized)
                return;

            _control.RaiseMouseUp();

            if (!Visible)
                return;

            ReleaseCapture();
            SendMessage(Handle, WM_NCLBUTTONDOWN, new IntPtr(HTCAPTION), IntPtr.Zero);
        }

        public void ShowSystemMenu(int x, int y)
        {
            if (IsDisposed || !IsHandleCreated || !Visible)
                return;

            var hMenu = GetSystemMenu(Handle, false);
            if (hMenu == IntPtr.Zero)
                return;

            var maximized = IsMaximized;
            EnableMenuItem(hMenu, SC_RESTORE, MF_BYCOMMAND | (maximized ? MF_ENABLED : MF_GRAYED));
            EnableMenuItem(hMenu, SC_MAXIMIZE, MF_BYCOMMAND | (maximized ? MF_GRAYED : MF_ENABLED));
            EnableMenuItem(hMenu, SC_MOVE, MF_BYCOMMAND | (maximized ? MF_GRAYED : MF_ENABLED));
            EnableMenuItem(hMenu, SC_SIZE, MF_BYCOMMAND | (maximized ? MF_GRAYED : MF_ENABLED));
            EnableMenuItem(hMenu, SC_MINIMIZE, MF_BYCOMMAND | MF_ENABLED);

            var screenPoint = PointToScreen(new Point(x, y));
            var cmd = TrackPopupMenuEx(
                hMenu,
                TPM_RETURNCMD | TPM_RIGHTBUTTON,
                screenPoint.X,
                screenPoint.Y,
                Handle,
                IntPtr.Zero);

            if (cmd != 0)
                PostMessage(Handle, WM_SYSCOMMAND, new IntPtr(cmd), IntPtr.Zero);
        }

        [StructLayout(LayoutKind.Sequential)]
        struct RECT
        {
            public int Left;
            public int Top;
            public int Right;
            public int Bottom;
        }

        [StructLayout(LayoutKind.Sequential)]
        struct NCCALCSIZE_PARAMS
        {
            public RECT rgrc0;
            public RECT rgrc1;
            public RECT rgrc2;
            public IntPtr lppos;
        }

        [StructLayout(LayoutKind.Sequential)]
        struct MONITORINFO
        {
            public int cbSize;
            public RECT rcMonitor;
            public RECT rcWork;
            public uint dwFlags;
        }

        [StructLayout(LayoutKind.Sequential)]
        struct MARGINS
        {
            public int cxLeftWidth;
            public int cxRightWidth;
            public int cyTopHeight;
            public int cyBottomHeight;
        }

        [DllImport("user32.dll")]
        static extern bool SetWindowPos(IntPtr hWnd, IntPtr hWndInsertAfter, int X, int Y, int cx, int cy, uint uFlags);

        [DllImport("user32.dll")]
        static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);

        [DllImport("user32.dll")]
        static extern bool GetClientRect(IntPtr hWnd, out RECT lpRect);

        [DllImport("user32.dll")]
        static extern bool IsZoomed(IntPtr hWnd);

        [DllImport("user32.dll")]
        static extern IntPtr MonitorFromWindow(IntPtr hwnd, uint dwFlags);

        [DllImport("user32.dll", CharSet = CharSet.Auto)]
        static extern bool GetMonitorInfo(IntPtr hMonitor, ref MONITORINFO lpmi);

        [DllImport("user32.dll")]
        static extern int GetSystemMetrics(int nIndex);

        [DllImport("user32.dll")]
        static extern int GetSystemMetricsForDpi(int nIndex, uint dpi);

        [DllImport("user32.dll")]
        static extern bool ReleaseCapture();

        [DllImport("user32.dll")]
        static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);

        [DllImport("user32.dll")]
        static extern bool PostMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);

        [DllImport("user32.dll")]
        static extern IntPtr GetSystemMenu(IntPtr hWnd, bool bRevert);

        [DllImport("user32.dll")]
        static extern int EnableMenuItem(IntPtr hMenu, uint uIDEnableItem, uint uEnable);

        [DllImport("user32.dll")]
        static extern int TrackPopupMenuEx(IntPtr hMenu, uint fuFlags, int x, int y, IntPtr hwnd, IntPtr lptpm);

        [DllImport("dwmapi.dll")]
        static extern int DwmExtendFrameIntoClientArea(IntPtr hWnd, ref MARGINS pMarInset);

        [DllImport("dwmapi.dll")]
        static extern int DwmSetWindowAttribute(IntPtr hWnd, int attr, ref int attrValue, int attrSize);

        [DllImport("gdi32.dll")]
        static extern IntPtr CreateDC(string strDriver, string strDevice, string strOutput, IntPtr pData);

        [DllImport("gdi32.dll")]
        static extern bool DeleteDC(IntPtr hdc);

        [DllImport("user32.dll")]
        static extern IntPtr SetTimer(IntPtr hWnd, IntPtr nIDEvent, uint uElapse, IntPtr lpTimerFunc);

        [DllImport("user32.dll")]
        static extern bool KillTimer(IntPtr hWnd, IntPtr uIDEvent);

        [SuppressUnmanagedCodeSecurity]
        [DllImport("user32.dll")]
        static extern uint MsgWaitForMultipleObjects(uint nCount, IntPtr pHandles, bool fWaitAll, uint dwMilliseconds, uint dwWakeMask);

        [DllImport("user32.dll")]
        static extern int ReleaseDC(IntPtr hwnd, IntPtr hdc);

        public struct D3DKMT_OPENADAPTERFROMHDC
        {
            public IntPtr hDc;
            public uint hAdapter;
            public uint AdapterLuidLowPart;
            public uint AdapterLuidHighPart;
            public uint VidPnSourceId;
        }

        [DllImport("gdi32.dll")]
        public static extern uint D3DKMTOpenAdapterFromHdc(ref D3DKMT_OPENADAPTERFROMHDC pData);

        public struct D3DKMT_WAITFORVERTICALBLANKEVENT
        {
            public uint hAdapter;
            public uint hDevice;
            public uint VidPnSourceId;
        }

        [DllImport("gdi32.dll")]
        public static extern uint D3DKMTWaitForVerticalBlankEvent(ref D3DKMT_WAITFORVERTICALBLANKEVENT pData);

        [SuppressUnmanagedCodeSecurity]
        [DllImport("user32.dll")]
        public static extern bool PeekMessage(ref MSG msg, IntPtr hWnd, int messageFilterMin, int messageFilterMax, int flags);

        [SuppressUnmanagedCodeSecurity]
        [DllImport("user32.dll")]
        public static extern bool TranslateMessage(ref MSG msg);

        [SuppressUnmanagedCodeSecurity]
        [DllImport("user32.dll")]
        public static extern bool DispatchMessage(ref MSG msg);

        public struct POINT
        {
            public int X;
            public int Y;

            public POINT(int x, int y)
            {
                X = x;
                Y = y;
            }
        }

        [StructLayout(LayoutKind.Sequential)]
        public struct DEVMODE
        {
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 0x20)]
            public string dmDeviceName;
            public short dmSpecVersion;
            public short dmDriverVersion;
            public short dmSize;
            public short dmDriverExtra;
            public int dmFields;
            public int dmPositionX;
            public int dmPositionY;
            public ScreenOrientation dmDisplayOrientation;
            public int dmDisplayFixedOutput;
            public short dmColor;
            public short dmDuplex;
            public short dmYResolution;
            public short dmTTOption;
            public short dmCollate;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 0x20)]
            public string dmFormName;
            public short dmLogPixels;
            public int dmBitsPerPel;
            public int dmPelsWidth;
            public int dmPelsHeight;
            public int dmDisplayFlags;
            public int dmDisplayFrequency;
            public int dmICMMethod;
            public int dmICMIntent;
            public int dmMediaType;
            public int dmDitherType;
            public int dmReserved1;
            public int dmReserved2;
            public int dmPanningWidth;
            public int dmPanningHeight;
        }

        [DllImport("user32.dll")]
        public static extern bool EnumDisplaySettings(string lpszDeviceName, int iModeNum, ref DEVMODE lpDevMode);
        const int ENUM_CURRENT_SETTINGS = -1;

        public struct MSG
        {
            public IntPtr HWnd;
            public uint Message;
            public IntPtr WParam;
            public IntPtr LParam;
            public uint Time;
            public POINT Point;
        }
    }
}
