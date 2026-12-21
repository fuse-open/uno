namespace Uno.Platform
{
    public extern(!MOBILE) abstract partial class WindowBackend
    {
        int _lastMouseX;
        int _lastMouseY;

        int _lastPrimaryFingerId = -1;
        int _fingerCount;

        static bool IsPrimaryFinger(WindowBackend window, int fingerId)
        {
            return window._lastPrimaryFingerId == fingerId && (defined(Android) || defined(iOS));
        }

        static EventModifiers GetEventModifiers(WindowBackend window)
        {
            return
                (window.GetKeyState(Key.ControlKey) ? EventModifiers.ControlKey : 0) |
                (window.GetKeyState(Key.ShiftKey) ? EventModifiers.ShiftKey : 0) |
                (window.GetKeyState(Key.AltKey) ? EventModifiers.AltKey : 0) |
                (window.GetKeyState(Key.MetaKey) ? EventModifiers.MetaKey : 0) |
                (window.GetMouseButtonState(MouseButton.Left) ? EventModifiers.LeftButton : 0) |
                (window.GetMouseButtonState(MouseButton.Middle) ? EventModifiers.MiddleButton : 0) |
                (window.GetMouseButtonState(MouseButton.Right) ? EventModifiers.RightButton : 0);
        }

        static readonly TimerEventArgs _standInArgs = new TimerEventArgs(0, 0, 0);

        public static void OnUpdate()
        {
            // {TODO} put real data in this arg
            _standInArgs.Update(0, 0, Uno.Diagnostics.Clock.GetSeconds());
            Uno.Platform.Displays.TickAll(_standInArgs);
            Application.Current.Update();
        }

        // Expose the app's redraw request to both native and .NET window loops.
        public static bool DrawNextFrame
        {
            get { return Application.Current.NeedsRedraw; }
        }

        public static void OnDraw()
        {
            var app = Application.Current;
            var gc = app.GraphicsController;

            gc.SetRenderTarget(gc.Backbuffer);
            gc.Clear(gc.ClearColor, gc.ClearDepth);

            app.Draw();
        }

        public static bool OnKeyDown(WindowBackend window, Key key)
        {
            return Uno.Platform.EventSources.HardwareKeys.OnKeyDown(key, GetEventModifiers(window));
        }

        public static bool OnKeyUp(WindowBackend window, Key key)
        {
            return Uno.Platform.EventSources.HardwareKeys.OnKeyUp(key, GetEventModifiers(window));
        }

        public static bool OnTextInput(WindowBackend window, string text)
        {
            return Uno.Platform.EventSources.TextSource.OnTextInput(text, GetEventModifiers(window));
        }

        public static bool OnMouseDown(WindowBackend window, int x, int y, MouseButton button)
        {
            var app = Application.Current;

            if (app == null)
                return false;

            var args = new PointerEventArgs(PointerType.Mouse, GetEventModifiers(window), button == MouseButton.Left, float2((float)x, (float)y), 0, button, float2(0, 0), WheelDeltaMode.DeltaPixel);
            Uno.Platform.EventSources.MouseSource.OnPointerPressed(args);

            return args.Handled;
        }

        public static bool OnMouseUp(WindowBackend window, int x, int y, MouseButton button)
        {
            var app = Application.Current;

            if (app == null)
                return false;

            var args = new PointerEventArgs(PointerType.Mouse, GetEventModifiers(window), button == MouseButton.Left, float2((float)x, (float)y), 0, button, float2(0, 0), WheelDeltaMode.DeltaPixel);
            Uno.Platform.EventSources.MouseSource.OnPointerReleased(args);

            return args.Handled;
        }

        public static bool OnMouseMove(WindowBackend window, int x, int y)
        {
            var app = Application.Current;

            if (app == null)
                return false;

            var modifiers = GetEventModifiers(window);

            var args = new PointerEventArgs(PointerType.Mouse, modifiers, modifiers.HasFlag(EventModifiers.LeftButton), float2((float)x, (float)y), 0, 0, float2(0, 0), WheelDeltaMode.DeltaPixel);
            Uno.Platform.EventSources.MouseSource.OnPointerMoved(args);

            window._lastMouseX = x;
            window._lastMouseY = y;

            return args.Handled;
        }

        public static bool OnMouseOut(WindowBackend window)
        {
            var app = Application.Current;

            if (app == null)
                return false;

            var modifiers = GetEventModifiers(window);

            var args = new PointerEventArgs(PointerType.Mouse, modifiers, modifiers.HasFlag(EventModifiers.LeftButton), float2((float)0, (float)0), 0, 0, float2(0, 0), WheelDeltaMode.DeltaPixel);
            Uno.Platform.EventSources.MouseSource.OnPointerLeft(args);

            return args.Handled;
        }

        public static bool OnMouseWheel(WindowBackend window, float dHori, float dVert, int wheelDeltaMode)
        {
            var app = Application.Current;

            if (app == null)
                return false;

            var args = new PointerEventArgs(PointerType.Mouse, GetEventModifiers(window), false, float2((float)window._lastMouseX, (float)window._lastMouseY), 0, 0, float2(dHori, dVert), (WheelDeltaMode)wheelDeltaMode);
            Uno.Platform.EventSources.MouseSource.OnPointerWheelChanged(args);

            return args.Handled;
        }

        public static bool OnTouchDown(WindowBackend window, float x, float y, int id)
        {
            var app = Application.Current;

            window._fingerCount++;

            if (window._fingerCount == 1)
                window._lastPrimaryFingerId = id;

            if (app == null)
                return false;

            var args = new PointerEventArgs(PointerType.Touch, GetEventModifiers(window), IsPrimaryFinger(window, id), float2(x, y), id, 0, float2(0, 0), WheelDeltaMode.DeltaPixel);
            Uno.Platform.EventSources.MouseSource.OnPointerPressed(args);

            return args.Handled;
        }

        public static bool OnTouchMove(WindowBackend window, float x, float y, int id)
        {
            var app = Application.Current;

            if (window._fingerCount == 1)
                window._lastPrimaryFingerId = id;

            if (app == null)
                return false;

            var args = new PointerEventArgs(PointerType.Touch, GetEventModifiers(window), IsPrimaryFinger(window, id), float2(x, y), id, 0, float2(0, 0), WheelDeltaMode.DeltaPixel);
            Uno.Platform.EventSources.MouseSource.OnPointerMoved(args);

            return args.Handled;
        }

        public static bool OnTouchUp(WindowBackend window, float x, float y, int id)
        {
            var app = Application.Current;

            window._fingerCount--;

            if (window._lastPrimaryFingerId == id)
                window._lastPrimaryFingerId = -1;

            if (app == null)
                return false;

            var args = new PointerEventArgs(PointerType.Touch, GetEventModifiers(window), IsPrimaryFinger(window, id), float2(x, y), id, 0, float2(0, 0), WheelDeltaMode.DeltaPixel);
            Uno.Platform.EventSources.MouseSource.OnPointerReleased(args);

            return args.Handled;
        }

        public static void OnWindowSizeChanged(WindowBackend window)
        {
            var app = Application.Current;

            if (app != null)
            {
                app.GraphicsController.UpdateBackbuffer();
                app.Window.OnResized(EventArgs.Empty);
            }
        }

        public static bool OnAppTerminating(WindowBackend window)
        {
            EnterBackground();
            Terminate();
            return false;
        }

        // Public lifecycle entrypoints for app loaders outside UnoCore.
        public static void StartApp() { CoreApp.Start(); }
        public static void EnterForeground() { CoreApp.EnterForeground(); }
        public static void EnterInteractive() { CoreApp.EnterInteractive(); }
        public static void ExitInteractive() { CoreApp.ExitInteractive(); }
        public static void EnterBackground() { CoreApp.EnterBackground(); }
        public static void Terminate() { CoreApp.Terminate(); }
        public static void OnReceivedLowMemoryWarning() { CoreApp.OnReceivedLowMemoryWarning(); }
    }
}
