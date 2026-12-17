using Uno.Compiler.ExportTargetInterop;

namespace Uno.Platform.Native.Win32
{
    [Require("source.include", "uno/WinAPI.h")]
    [Require("source.include", "uno/Memory.h")]
    [Require("source.include", "string")]
    [Require("source.include", "vector")]
    [Require("source.include", "stdexcept")]
    [Require("source.declaration", "extern LRESULT CALLBACK uWin32WindowProc(HWND, UINT, WPARAM, LPARAM);")]
    extern(CPLUSPLUS && WIN32) class Win32Window : WindowBackend
    {
        long _handle;
        int _windowStyle;
        int4 _restoreRect;
        bool _fullscreen;
        PointerCursor _cursor;

        public Win32Window(string title)
        {
            _handle = CreateNative(title);
            _windowStyle = GetWindowStyle();
            _cursor = PointerCursor.Default;
        }

        long CreateNative(string title)
        @{
            static bool registered = false;
            if (!registered)
            {
                WNDCLASSEXW windowClass = {};
                windowClass.cbSize = sizeof(windowClass);
                windowClass.style = CS_HREDRAW | CS_VREDRAW;
                windowClass.lpfnWndProc = uWin32WindowProc;
                windowClass.hInstance = GetModuleHandleW(nullptr);
                windowClass.hCursor = LoadCursorW(nullptr, IDC_ARROW);
                windowClass.hIcon = LoadIconW(windowClass.hInstance, IDI_APPLICATION);
                windowClass.hIconSm = windowClass.hIcon;
                windowClass.lpszClassName = L"UnoWindow";
                if (!RegisterClassExW(&windowClass))
                    throw std::runtime_error("Unable to register window class");
                registered = true;
            }

            RECT bounds = { 0, 0, 375, 667 };
            DWORD style = WS_OVERLAPPEDWINDOW;
            AdjustWindowRect(&bounds, style, FALSE);
            HWND window = CreateWindowW(L"UnoWindow", (LPCWSTR)$0->Ptr(), style,
                CW_USEDEFAULT, CW_USEDEFAULT, bounds.right - bounds.left,
                bounds.bottom - bounds.top, nullptr, nullptr, GetModuleHandleW(nullptr), nullptr);
            if (!window)
                throw std::runtime_error("Unable to create window");

            HICON icon = LoadIconW(GetModuleHandleW(nullptr), MAKEINTRESOURCEW(101));
            SendMessageW(window, WM_SETICON, ICON_BIG, (LPARAM)icon);
            SendMessageW(window, WM_SETICON, ICON_SMALL, (LPARAM)icon);
            ShowWindow(window, SW_NORMAL);
            SetForegroundWindow(window);
            SetFocus(window);
            return (int64_t)(intptr_t)window;
        @}

        protected override void DisposeNative()
        @{
            HWND window = (HWND)(intptr_t)@{$$._handle};
            if (IsWindow(window))
                DestroyWindow(window);
        @}

        public override long GetNativeHandle()
        {
            return _handle;
        }

        public override void BeginTextInput(TextInputHint hint) { }
        public override void EndTextInput() { }
        public override bool IsTextInputActive() { return false; }
        public override bool HasOnscreenKeyboardSupport() { return false; }
        public override bool IsOnscreenKeyboardVisible() { return false; }

        [Require("source.include", "uno/WinAPI.h")]
        protected override int GetRefreshRate()
        @{
            DEVMODEW mode = {};
            mode.dmSize = sizeof(mode);
            return EnumDisplaySettingsW(nullptr, ENUM_CURRENT_SETTINGS, &mode) && mode.dmDisplayFrequency > 0
                ? (int)mode.dmDisplayFrequency : 60;
        @}

        public override float GetDensity()
        {
            return 1.0f;
        }

        protected override bool GetVisible()
        {
            return true;
        }

        protected override void HideNative()
        @{
            ShowWindow((HWND)(intptr_t)@{$$._handle}, SW_HIDE);
        @}

        protected override void PumpMessages()
        @{
            MSG message;
            while (PeekMessageW(&message, nullptr, 0, 0, PM_REMOVE))
            {
                TranslateMessage(&message);
                ::DispatchMessageW(&message);
            }
        @}

        public static long DispatchMessage(long handle, uint message, long wParam, long lParam)
        @{
            HWND window = (HWND)(intptr_t)$0;
            UINT nativeMessage = (UINT)$1;
            WPARAM nativeWParam = (WPARAM)$2;
            LPARAM nativeLParam = (LPARAM)$3;
            if (!@{Uno.Platform.WindowBackend.IsReady():call()})
                return DefWindowProcW(window, nativeMessage, nativeWParam, nativeLParam);

            uAutoReleasePool pool;
            auto x = [](LPARAM value) { return (int)(short)LOWORD(value); };
            auto y = [](LPARAM value) { return (int)(short)HIWORD(value); };
            auto key = [](WPARAM value) -> int
            {
                if (value == VK_LMENU || value == VK_RMENU) return 18;
                if (value == VK_LSHIFT || value == VK_RSHIFT) return 16;
                if (value == VK_LCONTROL || value == VK_RCONTROL) return 17;
                if ((value >= '0' && value <= '9') ||
                    (value >= 'A' && value <= 'Z') ||
                    (value >= VK_F1 && value <= VK_F12)) return (int)value;
                switch (value)
                {
                    case VK_BACK: case VK_TAB: case VK_RETURN: case VK_SHIFT:
                    case VK_CONTROL: case VK_MENU: case VK_CAPITAL: case VK_ESCAPE:
                    case VK_SPACE: case VK_PRIOR: case VK_NEXT: case VK_END:
                    case VK_HOME: case VK_LEFT: case VK_UP: case VK_RIGHT:
                    case VK_DOWN: case VK_INSERT: case VK_DELETE:
                        return (int)value;
                }
                return 0;
            };

            switch (nativeMessage)
            {
                case WM_KEYDOWN:
                case WM_KEYUP:
                {
                    int mapped = key(nativeWParam);
                    if (mapped && (nativeMessage == WM_KEYDOWN
                        ? @{Uno.Platform.WindowBackend.OnNativeKeyDown(int):call(mapped)}
                        : @{Uno.Platform.WindowBackend.OnNativeKeyUp(int):call(mapped)}))
                        return 0;
                    break;
                }
                case WM_CHAR:
                {
                    char16_t character = (char16_t)nativeWParam;
                    if (@{Uno.Platform.WindowBackend.OnTextInput(string):call(uString::Utf16(&character, 1))})
                        return 0;
                    break;
                }
                case WM_MOUSEMOVE:
                    if (@{Uno.Platform.WindowBackend.OnMouseMove(int,int):call(x(nativeLParam), y(nativeLParam))}) return 0;
                    break;
                case WM_LBUTTONDOWN: case WM_LBUTTONUP:
                case WM_MBUTTONDOWN: case WM_MBUTTONUP:
                case WM_RBUTTONDOWN: case WM_RBUTTONUP:
                case WM_XBUTTONDOWN: case WM_XBUTTONUP:
                {
                    int button = nativeMessage == WM_LBUTTONDOWN || nativeMessage == WM_LBUTTONUP ? 1 :
                        nativeMessage == WM_MBUTTONDOWN || nativeMessage == WM_MBUTTONUP ? 2 :
                        nativeMessage == WM_RBUTTONDOWN || nativeMessage == WM_RBUTTONUP ? 3 :
                        GET_XBUTTON_WPARAM(nativeWParam) == XBUTTON1 ? 4 : 5;
                    bool down = nativeMessage == WM_LBUTTONDOWN || nativeMessage == WM_MBUTTONDOWN ||
                        nativeMessage == WM_RBUTTONDOWN || nativeMessage == WM_XBUTTONDOWN;
                    if (down
                        ? @{Uno.Platform.WindowBackend.OnNativeMouseDown(int,int,int):call(x(nativeLParam), y(nativeLParam), button)}
                        : @{Uno.Platform.WindowBackend.OnNativeMouseUp(int,int,int):call(x(nativeLParam), y(nativeLParam), button)})
                        return 0;
                    break;
                }
                case WM_MOUSEWHEEL:
                    if (@{Uno.Platform.WindowBackend.OnMouseWheel(float,float):call(0.0f, (float)GET_WHEEL_DELTA_WPARAM(nativeWParam))}) return 0;
                    break;
                case WM_MOUSEHWHEEL:
                    if (@{Uno.Platform.WindowBackend.OnMouseWheel(float,float):call((float)GET_WHEEL_DELTA_WPARAM(nativeWParam), 0.0f)}) return 0;
                    break;
                case WM_TOUCH:
                {
                    int count = LOWORD(nativeWParam);
                    std::vector<TOUCHINPUT> points(count);
                    if (count && GetTouchInputInfo((HTOUCHINPUT)nativeLParam, count,
                        points.data(), sizeof(TOUCHINPUT)))
                    {
                        for (const auto& point : points)
                        {
                            float px = (float)point.x / 100.0f;
                            float py = (float)point.y / 100.0f;
                            int id = (int)point.dwID;
                            if (point.dwFlags & TOUCHEVENTF_DOWN)
                                @{Uno.Platform.WindowBackend.OnTouchDown(float,float,int):call(px, py, id)};
                            if (point.dwFlags & TOUCHEVENTF_MOVE)
                                @{Uno.Platform.WindowBackend.OnTouchMove(float,float,int):call(px, py, id)};
                            if (point.dwFlags & TOUCHEVENTF_UP)
                                @{Uno.Platform.WindowBackend.OnTouchUp(float,float,int):call(px, py, id)};
                        }
                        CloseTouchInputHandle((HTOUCHINPUT)nativeLParam);
                        return 0;
                    }
                    break;
                }
                case WM_SIZE:
                    @{Uno.Platform.WindowBackend.OnSizeChanged():call()};
                    return 0;
                case WM_CLOSE:
                    @{Uno.Platform.WindowBackend.OnClosing():call()};
                    DestroyWindow(window);
                    return 0;
                case WM_DESTROY:
                    PostQuitMessage(0);
                    @{Uno.Platform.WindowBackend.OnClosed():call()};
                    return 0;
            }
            return DefWindowProcW(window, nativeMessage, nativeWParam, nativeLParam);
        @}

        public override void Close()
        {
            if (_closed)
                return;
            OnClosing();
            DestroyNative();
        }

        void DestroyNative()
        @{
            DestroyWindow((HWND)(intptr_t)@{$$._handle});
        @}

        int GetWindowStyle()
        @{
            return GetWindowLongW((HWND)(intptr_t)@{$$._handle}, GWL_STYLE);
        @}

        int4 GetWindowRect()
        @{
            RECT rect;
            ::GetWindowRect((HWND)(intptr_t)@{$$._handle}, &rect);
            @{int4} result;
            result.X = rect.left; result.Y = rect.top;
            result.Z = rect.right; result.W = rect.bottom;
            return result;
        @}

        void SetFullscreenNative(bool fullscreen, int style, int4 rect)
        @{
            HWND window = (HWND)(intptr_t)@{$$._handle};
            if ($0)
            {
                MONITORINFO monitor = { sizeof(MONITORINFO) };
                GetMonitorInfoW(MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST), &monitor);
                RECT bounds = monitor.rcMonitor;
                SetWindowLongW(window, GWL_STYLE, WS_POPUP);
                SetWindowPos(window, nullptr, bounds.left, bounds.top,
                    bounds.right - bounds.left, bounds.bottom - bounds.top + 1,
                    SWP_NOZORDER | SWP_FRAMECHANGED);
                BringWindowToTop(window);
                ShowWindow(window, SW_SHOWNORMAL);
            }
            else
            {
                SetWindowLongW(window, GWL_STYLE, $1);
                SetWindowPos(window, nullptr, $2.X, $2.Y,
                    $2.Z - $2.X, $2.W - $2.Y, SWP_NOZORDER | SWP_FRAMECHANGED);
                ShowWindow(window, SW_SHOWNORMAL);
            }
        @}

        public override bool GetFullscreen() { return _fullscreen; }

        public override void SetFullscreen(bool fullscreen)
        {
            if (_fullscreen == fullscreen)
                return;
            if (fullscreen)
                _restoreRect = GetWindowRect();
            SetFullscreenNative(fullscreen, _windowStyle, _restoreRect);
            _fullscreen = fullscreen;
        }

        public override string GetTitle()
        @{
            HWND window = (HWND)(intptr_t)@{$$._handle};
            int length = GetWindowTextLengthW(window);
            std::wstring title(length + 1, L'\0');
            int copied = GetWindowTextW(window, &title[0], length + 1);
            return uString::Utf16((const char16_t*)title.c_str(), copied);
        @}

        public override void SetTitle(string title)
        @{
            SetWindowTextW((HWND)(intptr_t)@{$$._handle}, (LPCWSTR)$0->Ptr());
        @}

        public override int2 GetClientSize()
        @{
            RECT rect;
            GetClientRect((HWND)(intptr_t)@{$$._handle}, &rect);
            @{int2} size;
            size.X = rect.right; size.Y = rect.bottom;
            return size;
        @}

        public override void SetClientSize(int2 size)
        @{
            HWND window = (HWND)(intptr_t)@{$$._handle};
            RECT rect = { 0, 0, $0.X, $0.Y };
            AdjustWindowRect(&rect, GetWindowLongW(window, GWL_STYLE), FALSE);
            SetWindowPos(window, nullptr, 0, 0, rect.right - rect.left,
                rect.bottom - rect.top, SWP_NOZORDER | SWP_NOMOVE);
        @}

        public override void SetPointerCursor(PointerCursor cursor)
        {
            if (_cursor == cursor)
                return;
            _cursor = cursor;
            SetCursorVisible(cursor != PointerCursor.None);
        }

        void SetCursorVisible(bool visible)
        @{
            ::ShowCursor($0);
        @}

        public override PointerCursor GetPointerCursor() { return _cursor; }

        public override bool GetMouseButtonState(MouseButton button)
        @{
            int key = 0;
            switch ((int)$0)
            {
                case 1: key = GetSystemMetrics(SM_SWAPBUTTON) ? VK_RBUTTON : VK_LBUTTON; break;
                case 2: key = VK_MBUTTON; break;
                case 3: key = GetSystemMetrics(SM_SWAPBUTTON) ? VK_LBUTTON : VK_RBUTTON; break;
                case 4: key = VK_XBUTTON1; break;
                case 5: key = VK_XBUTTON2; break;
            }
            return key && (GetAsyncKeyState(key) & 0x8000);
        @}

        public override bool GetKeyState(Key key)
        @{
            int nativeKey = (int)$0;
            if (nativeKey >= '0' && nativeKey <= '9' ||
                nativeKey >= 'A' && nativeKey <= 'Z')
                return (GetAsyncKeyState(nativeKey) & 0x8000) != 0;
            switch (nativeKey)
            {
                case 16: nativeKey = VK_SHIFT; break;
                case 17: nativeKey = VK_CONTROL; break;
                case 18: nativeKey = VK_MENU; break;
                case 19: nativeKey = VK_PAUSE; break;
                case 20: nativeKey = VK_CAPITAL; break;
                case 8: case 9: case 13: case 27: case 32:
                case 33: case 34: case 35: case 36: case 37: case 38:
                case 39: case 40: case 45: case 46:
                    break;
                default:
                    if (nativeKey < 112 || nativeKey > 123)
                        return false;
            }
            return (GetAsyncKeyState(nativeKey) & 0x8000) != 0;
        @}
    }
}
