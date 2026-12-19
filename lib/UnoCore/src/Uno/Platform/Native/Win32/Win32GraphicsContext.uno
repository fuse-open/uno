using Uno.Compiler.ExportTargetInterop;
using OpenGL;

namespace Uno.Platform.Native.Win32
{
    [Require("source.include", "uno/WinAPI.h")]
    [Require("source.include", "uPlatform/GLHelper.h")]
    [Require("source.include", "stdexcept")]
    extern(CPLUSPLUS && WIN32) class Win32GraphicsContext : GraphicsContextBackend
    {
        long _window;
        long _deviceContext;
        long _context;

        public Win32GraphicsContext(long windowHandle)
        {
            _window = windowHandle;
            CreateNative();
        }

        void CreateNative()
        @{
            HWND window = (HWND)(intptr_t)@{$$._window};
            HDC dc = GetDC(window);
            if (!dc)
                throw std::runtime_error("Unable to get window device context");

            PIXELFORMATDESCRIPTOR format = {};
            format.nSize = sizeof(format);
            format.nVersion = 1;
            format.dwFlags = PFD_DRAW_TO_WINDOW | PFD_SUPPORT_OPENGL | PFD_DOUBLEBUFFER;
            format.iPixelType = PFD_TYPE_RGBA;
            format.cRedBits = format.cGreenBits = format.cBlueBits = format.cAlphaBits = 8;
            format.cDepthBits = 24;
            format.cStencilBits = 8;
            format.iLayerType = PFD_MAIN_PLANE;

            int pixelFormat = 0;
            HWND temporaryWindow = CreateWindowExW(0, L"STATIC", L"", 0, 0, 0, 16, 16,
                window, 0, GetModuleHandleW(nullptr), nullptr);
            if (temporaryWindow)
            {
                HDC temporaryDC = GetDC(temporaryWindow);
                int temporaryFormat = ChoosePixelFormat(temporaryDC, &format);
                if (temporaryFormat && SetPixelFormat(temporaryDC, temporaryFormat, &format))
                {
                    HGLRC temporaryContext = wglCreateContext(temporaryDC);
                    if (temporaryContext)
                    {
                        wglMakeCurrent(temporaryDC, temporaryContext);
                        glewInit();
                        if (wglChoosePixelFormatARB)
                        {
                            int attributes[] = {
                                WGL_DRAW_TO_WINDOW_ARB, GL_TRUE,
                                WGL_SUPPORT_OPENGL_ARB, GL_TRUE,
                                WGL_ACCELERATION_ARB, WGL_FULL_ACCELERATION_ARB,
                                WGL_RED_BITS_ARB, 8, WGL_GREEN_BITS_ARB, 8,
                                WGL_BLUE_BITS_ARB, 8, WGL_ALPHA_BITS_ARB, 8,
                                WGL_DEPTH_BITS_ARB, 24, WGL_STENCIL_BITS_ARB, 8,
                                WGL_DOUBLE_BUFFER_ARB, GL_TRUE,
                                WGL_SAMPLE_BUFFERS_ARB, GL_TRUE,
                                WGL_SAMPLES_ARB, 4,
                                0, 0
                            };
                            for (int samples = 4; samples >= 2; samples /= 2)
                            {
                                attributes[23] = samples;
                                UINT count = 0;
                                if (wglChoosePixelFormatARB(dc, attributes, nullptr, 1, &pixelFormat, &count) && count)
                                    break;
                                pixelFormat = 0;
                            }
                        }
                        wglMakeCurrent(nullptr, nullptr);
                        wglDeleteContext(temporaryContext);
                    }
                }
                ReleaseDC(temporaryWindow, temporaryDC);
                DestroyWindow(temporaryWindow);
            }

            if (!pixelFormat)
                pixelFormat = ChoosePixelFormat(dc, &format);
            if (!pixelFormat || !SetPixelFormat(dc, pixelFormat, &format))
                throw std::runtime_error("Unable to set OpenGL pixel format");

            HGLRC context;
#ifdef U_USE_GLES3
            if (!wglCreateContextAttribsARB)
                throw std::runtime_error("OpenGL 3.0 is not supported");
            int contextAttributes[] = {
                WGL_CONTEXT_MAJOR_VERSION_ARB, 3,
                WGL_CONTEXT_MINOR_VERSION_ARB, 0,
                0
            };
            context = wglCreateContextAttribsARB(dc, nullptr, contextAttributes);
#else
            context = wglCreateContext(dc);
#endif
            if (!context || !wglMakeCurrent(dc, context))
                throw std::runtime_error("Unable to create OpenGL context");
            glewInit();
            glClear(GL_DEPTH_BUFFER_BIT | GL_COLOR_BUFFER_BIT | GL_STENCIL_BUFFER_BIT);
            ::SwapBuffers(dc);

            @{$$._deviceContext} = (int64_t)(intptr_t)dc;
            @{$$._context} = (int64_t)(intptr_t)context;
        @}

        protected override void DisposeNative()
        @{
            HDC dc = (HDC)(intptr_t)@{$$._deviceContext};
            wglMakeCurrent(nullptr, nullptr);
            wglDeleteContext((HGLRC)(intptr_t)@{$$._context});
            ReleaseDC((HWND)(intptr_t)@{$$._window}, dc);
        @}

        protected override void SwapBuffers()
        @{
            ::SwapBuffers((HDC)(intptr_t)@{$$._deviceContext});
        @}

        protected override void SetSwapInterval(int interval)
        @{
            if (wglSwapIntervalEXT)
                wglSwapIntervalEXT($0);
        @}

        extern(OPENGL)
        public override GLFramebufferHandle GetBackbufferGLHandle()
        {
            return GLFramebufferHandle.Zero;
        }

        public override int2 GetBackbufferOffset()
        {
            return int2(0, 0);
        }

        public override Recti GetBackbufferScissor()
        {
            return new Recti(GetBackbufferOffset(), GetBackbufferSize());
        }

        public override int GetRealBackbufferHeight()
        {
            return GetBackbufferSize().Y;
        }

        public override int2 GetBackbufferSize()
        @{
            RECT rect;
            GetClientRect((HWND)(intptr_t)@{$$._window}, &rect);
            @{int2} size;
            size.X = rect.right;
            size.Y = rect.bottom;
            return size;
        @}
    }
}
