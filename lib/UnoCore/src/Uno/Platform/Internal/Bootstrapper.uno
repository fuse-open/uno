using Uno.Platform;

namespace Uno.Platform.Internal
{
    // Compatibility facade for callers that have not moved to WindowBackend yet.
    public extern(!MOBILE) static class Bootstrapper
    {
        [Obsolete("Use WindowBackend.OnUpdate")]
        public static void OnUpdate() { WindowBackend.OnUpdate(); }

        [Obsolete("Use WindowBackend.DrawNextFrame")]
        public static bool DrawNextFrame { get { return WindowBackend.DrawNextFrame; } }

        [Obsolete("Use WindowBackend.OnDraw")]
        public static void OnDraw() { WindowBackend.OnDraw(); }

        [Obsolete("Use WindowBackend.OnKeyDown")]
        public static bool OnKeyDown(WindowBackend window, Key key) { return WindowBackend.OnKeyDown(window, key); }

        [Obsolete("Use WindowBackend.OnKeyUp")]
        public static bool OnKeyUp(WindowBackend window, Key key) { return WindowBackend.OnKeyUp(window, key); }

        [Obsolete("Use WindowBackend.OnTextInput")]
        public static bool OnTextInput(WindowBackend window, string text) { return WindowBackend.OnTextInput(window, text); }

        [Obsolete("Use WindowBackend.OnMouseDown")]
        public static bool OnMouseDown(WindowBackend window, int x, int y, MouseButton button) { return WindowBackend.OnMouseDown(window, x, y, button); }

        [Obsolete("Use WindowBackend.OnMouseUp")]
        public static bool OnMouseUp(WindowBackend window, int x, int y, MouseButton button) { return WindowBackend.OnMouseUp(window, x, y, button); }

        [Obsolete("Use WindowBackend.OnMouseMove")]
        public static bool OnMouseMove(WindowBackend window, int x, int y) { return WindowBackend.OnMouseMove(window, x, y); }

        [Obsolete("Use WindowBackend.OnMouseOut")]
        public static bool OnMouseOut(WindowBackend window) { return WindowBackend.OnMouseOut(window); }

        [Obsolete("Use WindowBackend.OnMouseWheel")]
        public static bool OnMouseWheel(WindowBackend window, float dHori, float dVert, int wheelDeltaMode) { return WindowBackend.OnMouseWheel(window, dHori, dVert, wheelDeltaMode); }

        [Obsolete("Use WindowBackend.OnTouchDown")]
        public static bool OnTouchDown(WindowBackend window, float x, float y, int id) { return WindowBackend.OnTouchDown(window, x, y, id); }

        [Obsolete("Use WindowBackend.OnTouchMove")]
        public static bool OnTouchMove(WindowBackend window, float x, float y, int id) { return WindowBackend.OnTouchMove(window, x, y, id); }

        [Obsolete("Use WindowBackend.OnTouchUp")]
        public static bool OnTouchUp(WindowBackend window, float x, float y, int id) { return WindowBackend.OnTouchUp(window, x, y, id); }

        [Obsolete("Use WindowBackend.OnWindowSizeChanged")]
        public static void OnWindowSizeChanged(WindowBackend window) { WindowBackend.OnWindowSizeChanged(window); }

        [Obsolete("Use WindowBackend.OnAppTerminating")]
        public static bool OnAppTerminating(WindowBackend window) { return WindowBackend.OnAppTerminating(window); }
    }
}
