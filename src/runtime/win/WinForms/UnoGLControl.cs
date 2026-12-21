using System;
using System.Drawing;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using OpenGL;
using OpenTK;
using OpenTK.Graphics;
using OpenTK.Platform;
using Uno.Platform;
using Uno.AppLoader.OpenTK;
using GL = Uno.AppLoader.OpenTK.GL;

namespace Uno.AppLoader.WinForms
{
    public class UnoGLControl : UserControl
    {
        readonly GL GL;
        readonly IWindowInfo _glWindow;
        readonly GraphicsContext _glContext;

        public IUnoWindow Window;
        public readonly WinFormsPlatformWindow CoreWindow;
        public readonly WinFormsGraphicsContext CoreGC;

        public IntPtr WindowHandle => _glWindow.Handle;
        public event Action PreUpdate;
        public event Action PostDraw;

        protected override CreateParams CreateParams
        {
            get
            {
                const int CS_OWNDC = 0x20;

                var cp = base.CreateParams;
                // Setup necessary class style for OpenGL on windows (avoid CS_HREDRAW/CS_VREDRAW resize wobble)
                cp.ClassStyle |= CS_OWNDC;
                return cp;
            }
        }

        bool _hasDown;
        int _lastX, _lastY;
        MouseButton _lastbutton;

        public void RaiseMouseUp()
        {
            if (_hasDown)
            {
                WindowBackend.OnMouseUp(CoreWindow, _lastX, _lastY, _lastbutton);
                _hasDown = false;
            }
        }

        public UnoGLControl()
        {
            Toolkit.Init(new ToolkitOptions
            {
                Backend = PlatformBackend.PreferNative
            });

            SetStyle(ControlStyles.Opaque, true);
            SetStyle(ControlStyles.UserPaint, true);
            SetStyle(ControlStyles.AllPaintingInWmPaint, true);

            DoubleBuffered = false;
            Dock = DockStyle.Fill;

            _glWindow = Utilities.CreateWindowsWindowInfo(Handle);
            _glContext = GLHelpers.CreateContext(_glWindow);
            _glContext.SwapInterval = 0; // We do vsync in the form

            CoreWindow = new WinFormsPlatformWindow(this);
            CoreGC = new WinFormsGraphicsContext(this);
            GL = new GL();
        }

        const int WM_NCHITTEST = 0x0084;
        const int WM_MOUSEHWHEEL = 0x020E;
        const int HTTRANSPARENT = -1;
        const int SM_CYSIZEFRAME = 33;
        const int SM_CXPADDEDBORDER = 92;

        public void SetDensity(float density)
        {
            CoreWindow.SetDensity(density);
        }

        int GetTopResizeBorderThickness()
        {
            var dpiScale = CoreWindow.GetDensity();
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

        public void NotifySizeChanged()
        {
            WindowBackend.OnWindowSizeChanged(CoreWindow);
        }

        protected override void OnPaintBackground(PaintEventArgs e)
        {
            // Rendered completely by OpenGL.
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            if (!DesignMode && Application.Current != null && ClientSize.Width > 0 && ClientSize.Height > 0)
                OnRender();
        }

        protected override void WndProc(ref Message m)
        {
            if (m.Msg == WM_NCHITTEST &&
                Window != null &&
                Window.ExtendContentIntoTitleBar &&
                !Window.IsFullscreen &&
                !Window.IsMaximized)
            {
                var screenX = unchecked((short)(m.LParam.ToInt64() & 0xFFFF));
                var screenY = unchecked((short)((m.LParam.ToInt64() >> 16) & 0xFFFF));
                var topForm = FindForm();
                if (topForm != null && topForm.IsHandleCreated && GetWindowRect(topForm.Handle, out var wr))
                {
                    if (screenX >= wr.Left && screenX < wr.Right &&
                        screenY >= wr.Top && screenY < wr.Top + GetTopResizeBorderThickness())
                    {
                        m.Result = new IntPtr(HTTRANSPARENT);
                        return;
                    }
                }
                else
                {
                    var clientPt = PointToClient(new Point(screenX, screenY));
                    if (clientPt.Y >= 0 && clientPt.Y < GetTopResizeBorderThickness())
                    {
                        m.Result = new IntPtr(HTTRANSPARENT);
                        return;
                    }
                }
            }

            if (m.Msg == WM_MOUSEHWHEEL)
            {
                var rawDelta = unchecked((short)((m.WParam.ToInt64() >> 16) & 0xFFFF));
                var numLinesPerScroll = SystemInformation.MouseWheelScrollLines;
                var deltaMode = numLinesPerScroll > 0
                    ? WheelDeltaMode.DeltaLine
                    : WheelDeltaMode.DeltaPage;

                var delta = deltaMode == WheelDeltaMode.DeltaLine
                    ? (rawDelta / 120.0f) * numLinesPerScroll
                    : rawDelta / 120.0f;
                // Positive WM_MOUSEHWHEEL tilts right; Uno wheel delta follows scroll-content sign.
                WindowBackend.OnMouseWheel(CoreWindow, -delta, 0, (int)deltaMode);
                m.Result = IntPtr.Zero;
                return;
            }

            base.WndProc(ref m);
        }

        [StructLayout(LayoutKind.Sequential)]
        struct RECT
        {
            public int Left;
            public int Top;
            public int Right;
            public int Bottom;
        }

        [DllImport("user32.dll")]
        static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);

        [DllImport("user32.dll")]
        static extern int GetSystemMetrics(int nIndex);

        [DllImport("user32.dll")]
        static extern int GetSystemMetricsForDpi(int nIndex, uint dpi);


        public void Initialize(IUnoWindow parent)
        {
            Window = parent;
            OpenGL.GL.Initialize(GL, !string.IsNullOrEmpty(Environment.GetEnvironmentVariable("DEBUG_GL")));
            GraphicsContextBackend.SetInstance(CoreGC);
            WindowBackend.SetInstance(CoreWindow);

            SizeChanged += (sender, e) => WindowBackend.OnWindowSizeChanged(CoreWindow);

            MouseDown += (sender, e) =>
            {
                MouseButton button;
                if (!WinFormsHelper.TryGetUnoMouseButton(e.Button, out button))
                    return;

                _hasDown = true;
                _lastX = e.X;
                _lastY = e.Y;
                _lastbutton = button;
                WindowBackend.OnMouseDown(CoreWindow, e.X, e.Y, button);
            };

            MouseUp += (sender, e) =>
            {
                MouseButton button;
                if (!WinFormsHelper.TryGetUnoMouseButton(e.Button, out button))
                    return;

                WindowBackend.OnMouseUp(CoreWindow, e.X, e.Y, button);
                _hasDown = false;
            };

            MouseLeave += (sender, e) => WindowBackend.OnMouseOut(CoreWindow);
            MouseMove += (sender, e) => WindowBackend.OnMouseMove(CoreWindow, e.X, e.Y);

            MouseWheel += (sender, e) =>
            {
                var numLinesPerScroll = SystemInformation.MouseWheelScrollLines;
                var deltaMode = numLinesPerScroll > 0
                    ? WheelDeltaMode.DeltaLine
                    : WheelDeltaMode.DeltaPage;

                var delta = deltaMode == WheelDeltaMode.DeltaLine ? (e.Delta / 120.0f) * numLinesPerScroll : e.Delta / 120.0f;
                if ((ModifierKeys & Keys.Shift) != 0)
                    WindowBackend.OnMouseWheel(CoreWindow, delta, 0, (int)deltaMode);
                else
                    WindowBackend.OnMouseWheel(CoreWindow, 0, delta, (int)deltaMode);
            };

            PreviewKeyDown += (sender, e) =>
            {
                // TODO: By doing this the tab key will not be sent to wpf at all, it should be treated as IsInputKey only when not handled by Uno. A better solution could be done by reading http://msdn.microsoft.com/en-us/library/ms742474%28v=vs.110%29.aspx and http://blogs.msdn.com/b/nickkramer/archive/2006/06/09/623203.aspx
                switch (e.KeyData)
                {
                    case Keys.Left:
                    case Keys.Right:
                    case Keys.Up:
                    case Keys.Down:
                    case Keys.Tab:
                        e.IsInputKey = true;
                        break;

                    case Keys.Control | Keys.Left:
                    case Keys.Control | Keys.Right:
                    case Keys.Control | Keys.Up:
                    case Keys.Control | Keys.Down:
                    case Keys.Control | Keys.Tab:
                        e.IsInputKey = true;
                        break;

                    case Keys.Shift | Keys.Left:
                    case Keys.Shift | Keys.Right:
                    case Keys.Shift | Keys.Up:
                    case Keys.Shift | Keys.Down:
                    case Keys.Shift | Keys.Tab:
                        e.IsInputKey = true;
                        break;

                    case Keys.Control | Keys.Shift | Keys.Left:
                    case Keys.Control | Keys.Shift | Keys.Right:
                    case Keys.Control | Keys.Shift | Keys.Up:
                    case Keys.Control | Keys.Shift | Keys.Down:
                    case Keys.Control | Keys.Shift | Keys.Tab:
                        e.IsInputKey = true;
                        break;
                }
            };

            KeyDown += (sender, e) =>
            {
                Key key;
                if (!WinFormsHelper.TryGetUnoKey(e.KeyCode, out key))
                    return;

                e.Handled = WindowBackend.OnKeyDown(CoreWindow, key);

                if (!e.Handled && key == Key.F11)
                    Window.IsFullscreen = !Window.IsFullscreen;
            };

            KeyUp += (sender, e) =>
            {
                Key key;
                if (!WinFormsHelper.TryGetUnoKey(e.KeyCode, out key))
                    return;

                e.Handled = WindowBackend.OnKeyUp(CoreWindow, key);
            };

            KeyPress += (sender, e) =>
            {
                if (CoreWindow.IsTextInputActive() && (ModifierKeys & (Keys.Control | Keys.Alt)) != Keys.Control)
                    e.Handled = WindowBackend.OnTextInput(CoreWindow, e.KeyChar.ToString());
            };

            GotFocus += (sender, e) => WindowBackend.EnterInteractive();
            LostFocus += (senders, e) => WindowBackend.ExitInteractive();
        }

        public void StartApp(MethodInfo entrypoint)
        {
            entrypoint.Invoke(null, null);
            WindowBackend.StartApp();
        }

        Size _oldClientSize;
        bool _isRendering;

        public bool OnRender()
        {
            return OnRender(out _);
        }

        public bool OnRender(out bool drewFrame)
        {
            drewFrame = false;
            if (IsDisposed || Disposing)
                return false;

            if (_isRendering || ClientSize.Width <= 0 || ClientSize.Height <= 0)
                return true;

            _isRendering = true;
            try
            {
                /*
                 * Per EGL 3.10.1.1 (Native Windows Resizing), ANGLE detects the resized HWND
                 * and reallocates the swapchain on SwapBuffers. Flush/reallocate before drawing
                 * the new layout so we never render the new viewport into the old-sized buffer.
                 */
                var sizeChanged = _oldClientSize != ClientSize;
                if (sizeChanged)
                {
                    var hadPreviousSize = _oldClientSize.Width > 0 && _oldClientSize.Height > 0;
                    _oldClientSize = ClientSize;
                    _glContext.Update(_glWindow);
                    if (hadPreviousSize)
                    {
                        try
                        {
                            _glContext.SwapBuffers();
                        }
                        catch
                        {
                            return false;
                        }
                    }
                }

                var redraw = sizeChanged;

                if (Application.Current != null)
                {
                    OnPreUpdate();
                    WindowBackend.OnUpdate();
                    redraw = redraw || WindowBackend.DrawNextFrame;
                    if (redraw)
                    {
                        WindowBackend.OnDraw();
                        OnPostDraw();
                    }
                }
                else
                {
                    const float R = 30.0f / 255.0f;
                    const float G = 30.0f / 255.0f;
                    const float B = 30.0f / 255.0f;

                    GL.ClearColor(R, G, B, 1);
                    GL.Clear(GLClearBufferMask.ColorBufferBit);
                }

                try
                {
                    if (redraw)
                    {
                        _glContext.SwapBuffers();
                    }

                    drewFrame = redraw;
                    return true;
                }
                catch
                {
                    // Window was closed, usually ...
                    return false;
                }
            }
            finally
            {
                _isRendering = false;
            }
        }

        void OnPreUpdate()
        {
            PreUpdate?.Invoke();
        }

        void OnPostDraw()
        {
            PostDraw?.Invoke();
        }

        public bool OnClosing()
        {
            return WindowBackend.OnAppTerminating(CoreWindow);
        }

        public void OnClosed()
        {
        }

        public WindowBackend GetWindowBackend()
        {
            return CoreWindow;
        }

        public GraphicsContextBackend GetGraphicsContextBackend()
        {
            return CoreGC;
        }

        public void SetCursor(Cursor cursor)
        {
            Cursor = cursor;
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing)
                CoreWindow?.RestoreCursorVisibility();

            base.Dispose(disposing);
        }
    }
}
