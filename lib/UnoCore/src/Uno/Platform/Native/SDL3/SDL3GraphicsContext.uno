using Uno.Compiler.ExportTargetInterop;
using OpenGL;

namespace Uno.Platform.Native.SDL3
{
    [Require("source.include", "SDL3/SDL.h")]
    [Require("source.include", "uPlatform/GLHelper.h")]
    [Require("source.include", "stdexcept")]
    extern(CPLUSPLUS && SDL3) class SDL3GraphicsContext : GraphicsContextBackend
    {
        long _window;
        long _context;

        public SDL3GraphicsContext(long windowHandle)
        {
            _window = windowHandle;
            CreateNative();
        }

        void CreateNative()
        @{
            SDL_GL_SetAttribute(SDL_GL_RED_SIZE, 8);
            SDL_GL_SetAttribute(SDL_GL_GREEN_SIZE, 8);
            SDL_GL_SetAttribute(SDL_GL_BLUE_SIZE, 8);
            SDL_GL_SetAttribute(SDL_GL_ALPHA_SIZE, 8);
            SDL_GL_SetAttribute(SDL_GL_DEPTH_SIZE, 24);
            SDL_GL_SetAttribute(SDL_GL_STENCIL_SIZE, 8);
            SDL_GL_SetAttribute(SDL_GL_MULTISAMPLEBUFFERS, 1);
            SDL_GL_SetAttribute(SDL_GL_MULTISAMPLESAMPLES, 4);
            SDL_GL_SetAttribute(SDL_GL_DOUBLEBUFFER, 1);
            SDL_GL_SetAttribute(SDL_GL_STEREO, 0);
#ifdef U_GL_ES2
            SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 2);
            SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 0);
            SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_ES);
#elif defined(U_GL_ES3)
            SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 3);
            SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 0);
            SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_ES);
#elif !defined(__APPLE__) && defined(U_USE_GLES3)
            SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 3);
            SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 0);
#endif
            SDL_Window* window = (SDL_Window*)(intptr_t)@{$$._window};
            SDL_GLContext context = SDL_GL_CreateContext(window);
            if (!context)
                throw std::runtime_error(SDL_GetError());
            @{$$._context} = (int64_t)(intptr_t)context;
            int width, height;
            SDL_GetWindowSize(window, &width, &height);
            glViewport(0, 0, width, height);
#ifdef U_GL_DESKTOP
            glewInit();
#endif
        @}

        protected override void DisposeNative()
        @{
            SDL_GL_DestroyContext((SDL_GLContext)(intptr_t)@{$$._context});
        @}

        protected override void SwapBuffers()
        @{
            SDL_GL_SwapWindow((SDL_Window*)(intptr_t)@{$$._window});
        @}

        protected override void SetSwapInterval(int interval)
        @{
            SDL_GL_SetSwapInterval($0);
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
            SDL_Window* window = (SDL_Window*)(intptr_t)@{$$._window};
            @{int2} size;
#ifdef LINUX
            SDL_GetWindowSize(window, &size.X, &size.Y);
#else
            SDL_GetWindowSizeInPixels(window, &size.X, &size.Y);
#endif
            return size;
        @}
    }
}
