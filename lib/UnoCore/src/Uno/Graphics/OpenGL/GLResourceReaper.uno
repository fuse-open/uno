using OpenGL;
using Uno.Collections;

namespace Uno.Graphics.OpenGL
{
    internal static extern(OPENGL) class GLResourceReaper
    {
        static readonly object _lock = new object();
        static readonly List<GLBufferHandle> _buffers = new List<GLBufferHandle>();
        static readonly List<GLTextureHandle> _textures = new List<GLTextureHandle>();
        static readonly List<GLFramebufferHandle> _framebuffers = new List<GLFramebufferHandle>();
        static readonly List<GLRenderbufferHandle> _renderbuffers = new List<GLRenderbufferHandle>();
        static int _count;

        public static void ScheduleBuffer(GLBufferHandle handle)
        {
            lock (_lock)
            {
                _buffers.Add(handle);
                _count++;
            }
        }

        public static void ScheduleTexture(GLTextureHandle handle)
        {
            lock (_lock)
            {
                _textures.Add(handle);
                _count++;
            }
        }

        public static void ScheduleFramebuffer(GLFramebufferHandle handle)
        {
            lock (_lock)
            {
                _framebuffers.Add(handle);
                _count++;
            }
        }

        public static void ScheduleRenderbuffer(GLRenderbufferHandle handle)
        {
            lock (_lock)
            {
                _renderbuffers.Add(handle);
                _count++;
            }
        }

        public static void Collect()
        {
            if (_count == 0)
                return;

            GLBufferHandle[] buffers = null;
            GLTextureHandle[] textures = null;
            GLFramebufferHandle[] framebuffers = null;
            GLRenderbufferHandle[] renderbuffers = null;

            lock (_lock)
            {
                buffers = _buffers.ToArray();
                textures = _textures.ToArray();
                framebuffers = _framebuffers.ToArray();
                renderbuffers = _renderbuffers.ToArray();
                _buffers.Clear();
                _textures.Clear();
                _framebuffers.Clear();
                _renderbuffers.Clear();
                _count = 0;
            }

            for (int i = 0; i < framebuffers.Length; i++)
                GL.DeleteFramebuffer(framebuffers[i]);

            for (int i = 0; i < renderbuffers.Length; i++)
                GL.DeleteRenderbuffer(renderbuffers[i]);

            for (int i = 0; i < textures.Length; i++)
                GL.DeleteTexture(textures[i]);

            for (int i = 0; i < buffers.Length; i++)
                GL.DeleteBuffer(buffers[i]);
        }
    }
}
