using OpenGL;

namespace Uno.Platform
{
    extern(!MOBILE)
    public abstract partial class GraphicsContextBackend
    {
        internal static GraphicsContextBackend Instance;

        extern(OPENGL)
        public abstract GLFramebufferHandle GetBackbufferGLHandle();
        public abstract int2 GetBackbufferSize();
        public abstract int2 GetBackbufferOffset();
        public abstract Recti GetBackbufferScissor();
        public abstract int GetRealBackbufferHeight();
    }
}
