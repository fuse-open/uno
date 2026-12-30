using Uno;
using Uno.Platform;

namespace Uno.Graphics.Hosting
{
    // Application base for a GL surface on mobile. Other targets use the
    // regular Uno application window and frame loop.
    extern(OPENGL)
    public abstract class GLApplication : Application
    {
        GraphicsHost _host;

        protected GLApplication()
        {
            if defined(MOBILE)
                _host = new GraphicsHost(Draw);
        }

        protected int2 ViewportSize
        {
            get
            {
                if defined(MOBILE)
                    return _host.Size;
                else
                    return Window.ClientSize;
            }
        }

        // Insets in framebuffer pixels: left, top, right, bottom.
        protected int4 SafeArea
        {
            get
            {
                if defined(MOBILE)
                    return _host.SafeArea;
                else
                    return int4(0, 0, 0, 0);
            }
        }
    }
}
