using OpenGL;
using Uno.Graphics.Utils.ImageSharp;
using Uno.IO;
using Uno.Runtime.InteropServices;

namespace Uno.Graphics.Utils.DotNet
{
    extern(DOTNET)
    static class DotNetTexture
    {
        public static texture2D Load2D(string filename, byte[] data)
        {
            var bitmap = ImageDecoder.Decode(data);
            var textureHandle = GL.CreateTexture();
            GL.BindTexture(GLTextureTarget.Texture2D, textureHandle);
            GL.PixelStore(GLPixelStoreParameter.PackAlignment, 1);
            GL.PixelStore(GLPixelStoreParameter.UnpackAlignment, 1);
            var pin = GCHandle.Alloc(bitmap.Data, GCHandleType.Pinned);
            try
            {
                GL.TexImage2D(GLTextureTarget.Texture2D, 0, GLPixelFormat.Rgba,
                    bitmap.Width, bitmap.Height, 0, GLPixelFormat.Rgba,
                    GLPixelType.UnsignedByte, pin.AddrOfPinnedObject());
            }
            finally
            {
                pin.Free();
            }
            return new Uno.Graphics.Texture2D(textureHandle,
                int2(bitmap.Width, bitmap.Height), 1, Uno.Graphics.Format.RGBA8888);
        }

        public static textureCube LoadCube(string filename, byte[] data)
        {
            string lower = filename.ToLower();
            if (!lower.EndsWith(".png") && !lower.EndsWith(".jpg") && !lower.EndsWith(".jpeg"))
                throw new IOException("Unsupported texture extension");

            var bitmap = ImageDecoder.Decode(data);
            int width = bitmap.Width;
            int height = bitmap.Height;
            int size;
            int[] x = new int[6];
            int[] y = new int[6];
            if ((long)height == (long)width * 6)
            {
                size = width;
                for (int i = 0; i < 6; ++i) y[i] = i;
            }
            else if ((long)height * 2 == (long)width * 3)
            {
                size = width / 2;
                x[1] = 1; x[3] = 1; x[5] = 1;
                y[2] = 1; y[3] = 1;
                y[4] = 2; y[5] = 2;
            }
            else if ((long)width * 2 == (long)height * 3)
            {
                size = height / 2;
                x[1] = 1; x[2] = 2; x[4] = 1; x[5] = 2;
                y[3] = 1; y[4] = 1; y[5] = 1;
            }
            else if ((long)width == (long)height * 6)
            {
                size = height;
                for (int i = 0; i < 6; ++i) x[i] = i;
            }
            else
                throw new IOException("Unable to create cube map: Invalid image dimensions");

            var textureHandle = GL.CreateTexture();
            GL.BindTexture(GLTextureTarget.TextureCubeMap, textureHandle);
            GL.PixelStore(GLPixelStoreParameter.PackAlignment, 1);
            GL.PixelStore(GLPixelStoreParameter.UnpackAlignment, 1);
            byte[] face = new byte[size * size * 4];
            for (int i = 0; i < 6; ++i)
            {
                for (int row = 0; row < size; ++row)
                    for (int col = 0; col < size * 4; ++col)
                        face[row * size * 4 + col] = bitmap.Data[((y[i] * size + row) * width + x[i] * size) * 4 + col];

                var pin = GCHandle.Alloc(face, GCHandleType.Pinned);
                try
                {
                    GL.TexImage2D((GLTextureTarget)(GLTextureTarget.TextureCubeMapPositiveX + i),
                        0, GLPixelFormat.Rgba, size, size, 0, GLPixelFormat.Rgba,
                        GLPixelType.UnsignedByte, pin.AddrOfPinnedObject());
                }
                finally
                {
                    pin.Free();
                }
            }
            return new Uno.Graphics.TextureCube(textureHandle, size, 1, Uno.Graphics.Format.RGBA8888);
        }
    }
}
