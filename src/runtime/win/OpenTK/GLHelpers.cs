using System;
using System.Reflection;
using OpenTK.Graphics;
using OpenTK.Graphics.OpenGL;
using OpenTK.Platform;

namespace Uno.AppLoader.OpenTK
{
    public static class GLHelpers
    {
        public static GraphicsContext CreateContext(IWindowInfo window)
        {
            var color = new ColorFormat(8, 8, 8, 8);
            var accum = new ColorFormat();
            var depthBufferBits = 24;
            var stencilBufferBits = 8;
            var majorVersion = 2;

            foreach (var attribute in typeof(GLHelpers).Assembly.GetCustomAttributes())
                if (attribute is AssemblyMetadataAttribute metadata && metadata.Key == "Uno.GLES3" && metadata.Value == "true")
                    majorVersion = 3;

            try
            {
                var mode = new GraphicsMode(color, depthBufferBits, stencilBufferBits, 1, accum);
                var result = new GraphicsContext(mode, window, majorVersion, 0, GraphicsContextFlags.Embedded);

                result.MakeCurrent(window);
                result.LoadAll();

                if (majorVersion == 3)
                {
                    var version = global::OpenTK.Graphics.ES20.GL.GetString(global::OpenTK.Graphics.ES20.StringName.Version);
                    if (version == null || !version.StartsWith("OpenGL ES 3."))
                        Console.Error.WriteLine("Warning: GLES3 was requested, but the OpenGL context reports " + (version ?? "no version") + ".");
                }

                return result;
            }
            catch (Exception e)
            {
                throw new Exception("Failed to create OpenGL ES " + majorVersion + ".0 context", e);
            }
        }
    }
}
