using Uno.Compiler.ExportTargetInterop;

namespace Uno.Platform.Native.SDL3
{
    [Require("source.include", "SDL3/SDL.h")]
    [Require("source.include", "uno/Memory.h")]
    [Require("source.include", "stdexcept")]
    extern(CPLUSPLUS && SDL3) class SDL3Window : WindowBackend
    {
        long _handle;
        bool _fullscreen;
        int2 _restorePosition;
        int2 _restoreSize;

        public SDL3Window(string title)
        {
            _handle = CreateNative(title);
        }

        long CreateNative(string title)
        @{
            if (!SDL_InitSubSystem(SDL_INIT_VIDEO))
                throw std::runtime_error(SDL_GetError());
            uCString value($0);
            SDL_Window* window = SDL_CreateWindow(value.Ptr, 402, 874, SDL_WINDOW_OPENGL | SDL_WINDOW_RESIZABLE);
            if (!window)
                throw std::runtime_error(SDL_GetError());
            return (int64_t)(intptr_t)window;
        @}

        protected override void DisposeNative()
        @{
            SDL_DestroyWindow((SDL_Window*)(intptr_t)@{$$._handle});
            SDL_QuitSubSystem(SDL_INIT_VIDEO);
        @}

        public override long GetNativeHandle()
        {
            return _handle;
        }

        protected override int GetRefreshRate()
        @{
            SDL_Window* window = (SDL_Window*)(intptr_t)@{$$._handle};
            SDL_DisplayID display = SDL_GetDisplayForWindow(window);
            const SDL_DisplayMode* mode = SDL_GetCurrentDisplayMode(display ? display : SDL_GetPrimaryDisplay());
            return mode && mode->refresh_rate > 0 ? (int)mode->refresh_rate : 60;
        @}

        public override float GetDensity()
        {
            if defined(MAC)
                return GetSdlDensity();
            else
                return 1.0f;
        }

        extern(MAC) float GetSdlDensity()
        @{
            float scale = SDL_GetWindowDisplayScale((SDL_Window*)(intptr_t)@{$$._handle});
            return scale > 0 ? scale : 1.0f;
        @}

        protected override bool GetVisible()
        {
            return IsVisibleNative();
        }

        bool IsVisibleNative()
        @{
            return (SDL_GetWindowFlags((SDL_Window*)(intptr_t)@{$$._handle}) & SDL_WINDOW_HIDDEN) == 0;
        @}

        protected override void HideNative()
        @{
            SDL_HideWindow((SDL_Window*)(intptr_t)@{$$._handle});
        @}

        protected override void PumpMessages()
        @{
            auto mapKey = [](SDL_Keycode key) -> int
            {
                switch (key)
                {
                case SDLK_BACKSPACE: return 8;
                case SDLK_TAB: return 9;
                case SDLK_RETURN:
                case SDLK_RETURN2: return 13;
                case SDLK_LSHIFT:
                case SDLK_RSHIFT: return 16;
                case SDLK_LCTRL:
                case SDLK_RCTRL: return 17;
                case SDLK_LALT:
                case SDLK_RALT: return 18;
                case SDLK_PAUSE: return 19;
                case SDLK_CAPSLOCK: return 20;
                case SDLK_ESCAPE: return 27;
                case SDLK_SPACE: return 32;
                case SDLK_PAGEUP: return 33;
                case SDLK_PAGEDOWN: return 34;
                case SDLK_END: return 35;
                case SDLK_HOME: return 36;
                case SDLK_LEFT: return 37;
                case SDLK_UP: return 38;
                case SDLK_RIGHT: return 39;
                case SDLK_DOWN: return 40;
                case SDLK_INSERT: return 45;
                case SDLK_DELETE: return 46;
                case SDLK_0: return 48;
                case SDLK_1: return 49;
                case SDLK_2: return 50;
                case SDLK_3: return 51;
                case SDLK_4: return 52;
                case SDLK_5: return 53;
                case SDLK_6: return 54;
                case SDLK_7: return 55;
                case SDLK_8: return 56;
                case SDLK_9: return 57;
                case SDLK_A: return 65;
                case SDLK_B: return 66;
                case SDLK_C: return 67;
                case SDLK_D: return 68;
                case SDLK_E: return 69;
                case SDLK_F: return 70;
                case SDLK_G: return 71;
                case SDLK_H: return 72;
                case SDLK_I: return 73;
                case SDLK_J: return 74;
                case SDLK_K: return 75;
                case SDLK_L: return 76;
                case SDLK_M: return 77;
                case SDLK_N: return 78;
                case SDLK_O: return 79;
                case SDLK_P: return 80;
                case SDLK_Q: return 81;
                case SDLK_R: return 82;
                case SDLK_S: return 83;
                case SDLK_T: return 84;
                case SDLK_U: return 85;
                case SDLK_V: return 86;
                case SDLK_W: return 87;
                case SDLK_X: return 88;
                case SDLK_Y: return 89;
                case SDLK_Z: return 90;
                case SDLK_KP_0: return 96;
                case SDLK_KP_1: return 97;
                case SDLK_KP_2: return 98;
                case SDLK_KP_3: return 99;
                case SDLK_KP_4: return 100;
                case SDLK_KP_5: return 101;
                case SDLK_KP_6: return 102;
                case SDLK_KP_7: return 103;
                case SDLK_KP_8: return 104;
                case SDLK_KP_9: return 105;
                case SDLK_F1: return 112;
                case SDLK_F2: return 113;
                case SDLK_F3: return 114;
                case SDLK_F4: return 115;
                case SDLK_F5: return 116;
                case SDLK_F6: return 117;
                case SDLK_F7: return 118;
                case SDLK_F8: return 119;
                case SDLK_F9: return 120;
                case SDLK_F10: return 121;
                case SDLK_F11: return 122;
                case SDLK_F12: return 123;

                case SDLK_LGUI:
                case SDLK_RGUI:
                case SDLK_MENU: return 200;
                }

                return 0;

            };

            SDL_Window* window = (SDL_Window*)(intptr_t)@{$$._handle};
            SDL_Event event;
            SDL_PumpEvents();
            while (SDL_PollEvent(&event))
            {
                uAutoReleasePool pool;
                switch (event.type)
                {
                    case SDL_EVENT_QUIT:
                        @{$$._closed} = true;
                        continue;
                    case SDL_EVENT_WINDOW_CLOSE_REQUESTED:
                        if (SDL_GetWindowFromID(event.window.windowID) != window)
                            break;
                        @{Uno.Platform.WindowBackend.OnClosing():call()};
                        SDL_HideWindow(window);
                        @{$$._closed} = true;
                        @{Uno.Platform.WindowBackend.OnClosed():call()};
                        break;
                    case SDL_EVENT_WINDOW_RESIZED:
                    case SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED:
                        if (SDL_GetWindowFromID(event.window.windowID) == window)
                            @{Uno.Platform.WindowBackend.OnSizeChanged():call()};
                        break;
                    case SDL_EVENT_KEY_DOWN:
                    case SDL_EVENT_KEY_UP:
                        if (SDL_GetWindowFromID(event.key.windowID) == window)
                        {
                            int key = mapKey(event.key.key);
                            if (key)
                            {
                                if (event.type == SDL_EVENT_KEY_DOWN)
                                    @{Uno.Platform.WindowBackend.OnNativeKeyDown(int):call(key)};
                                else
                                    @{Uno.Platform.WindowBackend.OnNativeKeyUp(int):call(key)};
                            }
                        }
                        break;
                    case SDL_EVENT_TEXT_INPUT:
                        if (SDL_GetWindowFromID(event.text.windowID) == window)
                            @{Uno.Platform.WindowBackend.OnTextInput(string):call(uString::Utf8(event.text.text))};
                        break;
                    case SDL_EVENT_MOUSE_BUTTON_DOWN:
                        if (SDL_GetWindowFromID(event.button.windowID) == window)
                            @{Uno.Platform.WindowBackend.OnNativeMouseDown(int,int,int):call((int)event.button.x, (int)event.button.y, (int)event.button.button)};
                        break;
                    case SDL_EVENT_MOUSE_BUTTON_UP:
                        if (SDL_GetWindowFromID(event.button.windowID) == window)
                            @{Uno.Platform.WindowBackend.OnNativeMouseUp(int,int,int):call((int)event.button.x, (int)event.button.y, (int)event.button.button)};
                        break;
                    case SDL_EVENT_MOUSE_MOTION:
                        if (SDL_GetWindowFromID(event.motion.windowID) == window)
                            @{Uno.Platform.WindowBackend.OnMouseMove(int,int):call((int)event.motion.x, (int)event.motion.y)};
                        break;
                    case SDL_EVENT_MOUSE_WHEEL:
                        if (SDL_GetWindowFromID(event.wheel.windowID) == window)
                            @{Uno.Platform.WindowBackend.OnMouseWheel(float,float):call((float)event.wheel.x, (float)event.wheel.y)};
                        break;
                }
            }
        @}

        public override void Close()
        {
            if (_closed)
                return;
            OnClosing();
            HideNative();
            OnClosed();
        }

        public override string GetTitle()
        @{
            return uString::Utf8(SDL_GetWindowTitle((SDL_Window*)(intptr_t)@{$$._handle}));
        @}

        public override void SetTitle(string title)
        @{
            uCString value($0);
            SDL_SetWindowTitle((SDL_Window*)(intptr_t)@{$$._handle}, value.Ptr);
        @}

        public override int2 GetClientSize()
        @{
            @{int2} size;
            SDL_GetWindowSize((SDL_Window*)(intptr_t)@{$$._handle}, &size.X, &size.Y);
            return size;
        @}

        public override void SetClientSize(int2 size)
        @{
            SDL_SetWindowSize((SDL_Window*)(intptr_t)@{$$._handle}, $0.X, $0.Y);
        @}

        int2 GetWindowPosition()
        @{
            @{int2} position;
            SDL_GetWindowPosition((SDL_Window*)(intptr_t)@{$$._handle}, &position.X, &position.Y);
            return position;
        @}

        void SetFullscreenNative(bool fullscreen, int2 position, int2 size)
        @{
            SDL_Window* window = (SDL_Window*)(intptr_t)@{$$._handle};
            if ($0)
            {
                SDL_DisplayID display = SDL_GetDisplayForWindow(window);
                SDL_Rect bounds;
                SDL_GetDisplayBounds(display ? display : SDL_GetPrimaryDisplay(), &bounds);
                SDL_SetWindowPosition(window, bounds.x, bounds.y);
                SDL_SetWindowSize(window, bounds.w, bounds.h);
                SDL_SetWindowFullscreen(window, true);
            }
            else
            {
                SDL_SetWindowFullscreen(window, false);
                SDL_SetWindowPosition(window, $1.X, $1.Y);
                SDL_SetWindowSize(window, $2.X, $2.Y);
            }
        @}

        public override bool GetFullscreen()
        {
            return _fullscreen;
        }

        public override void SetFullscreen(bool fullscreen)
        {
            if (_fullscreen == fullscreen)
                return;
            if (fullscreen)
            {
                _restorePosition = GetWindowPosition();
                _restoreSize = GetClientSize();
            }
            SetFullscreenNative(fullscreen, _restorePosition, _restoreSize);
            _fullscreen = fullscreen;
        }

        public override void SetPointerCursor(PointerCursor cursor) { }
        public override PointerCursor GetPointerCursor() { return PointerCursor.None; }

        public override bool GetMouseButtonState(MouseButton button)
        @{
            return (SDL_GetMouseState(nullptr, nullptr) & SDL_BUTTON_MASK((int)$0)) != 0;
        @}

        public override bool GetKeyState(Key key)
        @{
            const bool* keys = SDL_GetKeyboardState(nullptr);
            switch ((int)$0)
            {
            case 8: return keys[SDL_SCANCODE_BACKSPACE];
            case 9: return keys[SDL_SCANCODE_TAB];
            case 13: return keys[SDL_SCANCODE_RETURN] || keys[SDL_SCANCODE_RETURN2];
            case 16: return keys[SDL_SCANCODE_LSHIFT] || keys[SDL_SCANCODE_RSHIFT];
            case 17: return keys[SDL_SCANCODE_LCTRL] || keys[SDL_SCANCODE_RCTRL];
            case 18: return keys[SDL_SCANCODE_LALT] || keys[SDL_SCANCODE_RALT];
            case 19: return keys[SDL_SCANCODE_PAUSE];
            case 20: return keys[SDL_SCANCODE_CAPSLOCK];
            case 27: return keys[SDL_SCANCODE_ESCAPE];
            case 32: return keys[SDL_SCANCODE_SPACE];
            case 33: return keys[SDL_SCANCODE_PAGEUP];
            case 34: return keys[SDL_SCANCODE_PAGEDOWN];
            case 35: return keys[SDL_SCANCODE_END];
            case 36: return keys[SDL_SCANCODE_HOME];
            case 37: return keys[SDL_SCANCODE_LEFT];
            case 38: return keys[SDL_SCANCODE_UP];
            case 39: return keys[SDL_SCANCODE_RIGHT];
            case 40: return keys[SDL_SCANCODE_DOWN];
            case 45: return keys[SDL_SCANCODE_INSERT];
            case 46: return keys[SDL_SCANCODE_DELETE];
            case 48: return keys[SDL_SCANCODE_0];
            case 49: return keys[SDL_SCANCODE_1];
            case 50: return keys[SDL_SCANCODE_2];
            case 51: return keys[SDL_SCANCODE_3];
            case 52: return keys[SDL_SCANCODE_4];
            case 53: return keys[SDL_SCANCODE_5];
            case 54: return keys[SDL_SCANCODE_6];
            case 55: return keys[SDL_SCANCODE_7];
            case 56: return keys[SDL_SCANCODE_8];
            case 57: return keys[SDL_SCANCODE_9];
            case 65: return keys[SDL_SCANCODE_A];
            case 66: return keys[SDL_SCANCODE_B];
            case 67: return keys[SDL_SCANCODE_C];
            case 68: return keys[SDL_SCANCODE_D];
            case 69: return keys[SDL_SCANCODE_E];
            case 70: return keys[SDL_SCANCODE_F];
            case 71: return keys[SDL_SCANCODE_G];
            case 72: return keys[SDL_SCANCODE_H];
            case 73: return keys[SDL_SCANCODE_I];
            case 74: return keys[SDL_SCANCODE_J];
            case 75: return keys[SDL_SCANCODE_K];
            case 76: return keys[SDL_SCANCODE_L];
            case 77: return keys[SDL_SCANCODE_M];
            case 78: return keys[SDL_SCANCODE_N];
            case 79: return keys[SDL_SCANCODE_O];
            case 80: return keys[SDL_SCANCODE_P];
            case 81: return keys[SDL_SCANCODE_Q];
            case 82: return keys[SDL_SCANCODE_R];
            case 83: return keys[SDL_SCANCODE_S];
            case 84: return keys[SDL_SCANCODE_T];
            case 85: return keys[SDL_SCANCODE_U];
            case 86: return keys[SDL_SCANCODE_V];
            case 87: return keys[SDL_SCANCODE_W];
            case 88: return keys[SDL_SCANCODE_X];
            case 89: return keys[SDL_SCANCODE_Y];
            case 90: return keys[SDL_SCANCODE_Z];
            case 96: return keys[SDL_SCANCODE_KP_0];
            case 97: return keys[SDL_SCANCODE_KP_1];
            case 98: return keys[SDL_SCANCODE_KP_2];
            case 99: return keys[SDL_SCANCODE_KP_3];
            case 100: return keys[SDL_SCANCODE_KP_4];
            case 101: return keys[SDL_SCANCODE_KP_5];
            case 102: return keys[SDL_SCANCODE_KP_6];
            case 103: return keys[SDL_SCANCODE_KP_7];
            case 104: return keys[SDL_SCANCODE_KP_8];
            case 105: return keys[SDL_SCANCODE_KP_9];
            case 112: return keys[SDL_SCANCODE_F1];
            case 113: return keys[SDL_SCANCODE_F2];
            case 114: return keys[SDL_SCANCODE_F3];
            case 115: return keys[SDL_SCANCODE_F4];
            case 116: return keys[SDL_SCANCODE_F5];
            case 117: return keys[SDL_SCANCODE_F6];
            case 118: return keys[SDL_SCANCODE_F7];
            case 119: return keys[SDL_SCANCODE_F8];
            case 120: return keys[SDL_SCANCODE_F9];
            case 121: return keys[SDL_SCANCODE_F10];
            case 122: return keys[SDL_SCANCODE_F11];
            case 123: return keys[SDL_SCANCODE_F12];
            default: return false;
            }
        @}

        public override void BeginTextInput(TextInputHint hint)
        @{
            SDL_StartTextInput((SDL_Window*)(intptr_t)@{$$._handle});
        @}

        public override void EndTextInput()
        @{
            SDL_StopTextInput((SDL_Window*)(intptr_t)@{$$._handle});
        @}

        public override bool IsTextInputActive()
        @{
            return SDL_TextInputActive((SDL_Window*)(intptr_t)@{$$._handle});
        @}

        public override bool HasOnscreenKeyboardSupport()
        @{
            return SDL_HasScreenKeyboardSupport();
        @}

        public override bool IsOnscreenKeyboardVisible()
        @{
            return SDL_ScreenKeyboardShown((SDL_Window*)(intptr_t)@{$$._handle});
        @}

        public override bool IsStatusBarVisible()
        {
            return !_fullscreen;
        }
    }
}
