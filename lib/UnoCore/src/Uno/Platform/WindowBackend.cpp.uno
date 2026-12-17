namespace Uno.Platform
{
    extern(CPLUSPLUS && !MOBILE)
    public abstract partial class WindowBackend
    {
        extern(WIN32)
        internal static WindowBackend CreateNativeBackend(string title)
        {
            return new Native.Win32.Win32Window(title);
        }

        extern(SDL2)
        internal static WindowBackend CreateNativeBackend(string title)
        {
            return new Native.SDL2.SDL2Window(title);
        }

        extern(SDL3)
        internal static WindowBackend CreateNativeBackend(string title)
        {
            return new Native.SDL3.SDL3Window(title);
        }

        protected bool _closed;

        public static void Initialize(string title)
        {
            WindowBackend.Instance = WindowBackend.CreateNativeBackend(title);
        }

        public static void Shutdown()
        {
            var window = WindowBackend.Instance;
            if (window != null)
            {
                window.DisposeNative();
                WindowBackend.Instance = null;
            }
        }

        public static bool HasClosed()
        {
            return WindowBackend.Instance._closed;
        }

        public static bool IsReady()
        {
            return WindowBackend.Instance != null;
        }

        public static bool IsVisible()
        {
            return WindowBackend.Instance.GetVisible();
        }

        public static void Hide()
        {
            WindowBackend.Instance.HideNative();
        }

        public static void ProcessMessages()
        {
            WindowBackend.Instance.PumpMessages();
        }

        public static int GetCurrentRefreshRate()
        {
            return WindowBackend.Instance.GetRefreshRate();
        }

        public abstract long GetNativeHandle();
        protected abstract int GetRefreshRate();
        protected abstract bool GetVisible();
        protected abstract void HideNative();
        protected abstract void PumpMessages();
        protected abstract void DisposeNative();

        public static bool OnKeyDown(Key key)
        {
            var window = WindowBackend.Instance;
            if (Uno.Platform.Internal.Bootstrapper.OnKeyDown(window, key))
                return true;

            if (defined(WIN32) && key == Key.F11)
            {
                window.SetFullscreen(!window.GetFullscreen());
                return true;
            }

            return false;
        }

        public static bool OnNativeKeyDown(int key)
        {
            return OnKeyDown((Key)key);
        }

        public static bool OnKeyUp(Key key)
        {
            return Uno.Platform.Internal.Bootstrapper.OnKeyUp(WindowBackend.Instance, key);
        }

        public static bool OnNativeKeyUp(int key)
        {
            return OnKeyUp((Key)key);
        }

        public static bool OnTextInput(string text)
        {
            return Uno.Platform.Internal.Bootstrapper.OnTextInput(WindowBackend.Instance, text);
        }

        public static bool OnMouseDown(int x, int y, MouseButton button)
        {
            return Uno.Platform.Internal.Bootstrapper.OnMouseDown(WindowBackend.Instance, x, y, button);
        }

        public static bool OnNativeMouseDown(int x, int y, int button)
        {
            return OnMouseDown(x, y, (MouseButton)button);
        }

        public static bool OnMouseUp(int x, int y, MouseButton button)
        {
            return Uno.Platform.Internal.Bootstrapper.OnMouseUp(WindowBackend.Instance, x, y, button);
        }

        public static bool OnNativeMouseUp(int x, int y, int button)
        {
            return OnMouseUp(x, y, (MouseButton)button);
        }

        public static bool OnMouseMove(int x, int y)
        {
            return Uno.Platform.Internal.Bootstrapper.OnMouseMove(WindowBackend.Instance, x, y);
        }

        public static bool OnMouseWheel(float x, float y)
        {
            return Uno.Platform.Internal.Bootstrapper.OnMouseWheel(WindowBackend.Instance, x, y, 1);
        }

        public static bool OnTouchDown(float x, float y, int id)
        {
            return Uno.Platform.Internal.Bootstrapper.OnTouchDown(WindowBackend.Instance, x, y, id);
        }

        public static bool OnTouchMove(float x, float y, int id)
        {
            return Uno.Platform.Internal.Bootstrapper.OnTouchMove(WindowBackend.Instance, x, y, id);
        }

        public static bool OnTouchUp(float x, float y, int id)
        {
            return Uno.Platform.Internal.Bootstrapper.OnTouchUp(WindowBackend.Instance, x, y, id);
        }

        public static void OnSizeChanged()
        {
            if (WindowBackend.Instance == null)
                return;

            Uno.Platform.Internal.Bootstrapper.OnWindowSizeChanged(WindowBackend.Instance);

            if ((defined(WIN32) || defined(MAC)) &&
                WindowBackend.Instance.GetMouseButtonState(MouseButton.Left))
            {
                Uno.Platform.Internal.Bootstrapper.OnUpdate();
                if (Application.Current != null && Application.Current.NeedsRedraw)
                {
                    Uno.Platform.Internal.Bootstrapper.OnDraw();
                    GraphicsContextBackend.SwapCurrent();
                }
            }
        }

        public static void OnClosing()
        {
            CoreApp.EnterBackground();
        }

        public static void OnClosed()
        {
            if (WindowBackend.Instance != null)
                WindowBackend.Instance._closed = true;

            CoreApp.Terminate();
        }

        public static void OnLowMemory()
        {
            CoreApp.OnReceivedLowMemoryWarning();
        }

        public static void OnForeground()
        {
            CoreApp.EnterInteractive();
        }

        public static void OnBackground()
        {
            CoreApp.EnterBackground();
        }
    }
}
