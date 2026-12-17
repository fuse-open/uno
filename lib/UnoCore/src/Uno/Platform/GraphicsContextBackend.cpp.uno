namespace Uno.Platform
{
    extern(CPLUSPLUS && !MOBILE)
    public abstract partial class GraphicsContextBackend
    {
        public static void Initialize()
        {
            var window = WindowBackend.Instance;
            GraphicsContextBackend.Instance = CreateNativeContext(window.GetNativeHandle());
        }

        extern(WIN32)
        static GraphicsContextBackend CreateNativeContext(long windowHandle)
        {
            return new Native.Win32.Win32GraphicsContext(windowHandle);
        }

        extern(SDL2)
        static GraphicsContextBackend CreateNativeContext(long windowHandle)
        {
            return new Native.SDL2.SDL2GraphicsContext(windowHandle);
        }

        extern(SDL3)
        static GraphicsContextBackend CreateNativeContext(long windowHandle)
        {
            return new Native.SDL3.SDL3GraphicsContext(windowHandle);
        }

        public static void Shutdown()
        {
            var context = GraphicsContextBackend.Instance;
            if (context != null)
            {
                context.DisposeNative();
                GraphicsContextBackend.Instance = null;
            }
        }

        public static void SwapCurrent()
        {
            GraphicsContextBackend.Instance.SwapBuffers();
        }

        public static void SetCurrentSwapInterval(int interval)
        {
            GraphicsContextBackend.Instance.SetSwapInterval(interval);
        }

        protected abstract void DisposeNative();
        protected abstract void SwapBuffers();
        protected abstract void SetSwapInterval(int interval);
    }
}
