using OpenGL;
using Uno.IO;
using Uno.Runtime.InteropServices;
using Uno.Graphics.OpenGL;

namespace Uno.Graphics.Utils
{
    public static class TextureLoader
    {
        public static Texture2D Load2D(BundleFile file)
        {
            return Load2D(file.Name, file.ReadAllBytes());
        }

        public static Texture2D Load2D(string filename)
        {
            return Load2D(filename, File.ReadAllBytes(filename));
        }

        public static Texture2D Load2D(string filename, byte[] bytes)
        {
            return Load2D(bytes);
        }

        public static Texture2D Load2D(byte[] bytes)
        {
            return Load2D(Bitmap.Load(bytes));
        }

        public static Texture2D Load2D(Bitmap bitmap)
        {
            if (bitmap == null)
                throw new ArgumentNullException(nameof(bitmap));

            if defined(OPENGL)
            {
                var originalSize = bitmap.Size;
                int maxTextureSize = GL.GetInteger(GLIntegerName.MaxTextureSize);

                if (maxTextureSize < 1)
                    throw new IOException("OpenGL reported an invalid maximum texture size");

                while (bitmap.Size.X > maxTextureSize || bitmap.Size.Y > maxTextureSize)
                    bitmap = bitmap.Downsample();

                return Upload2D(bitmap, originalSize);
            }
            else
                throw new NotSupportedException("Texture loading requires OpenGL");
        }

        public static TextureCube LoadCube(BundleFile file)
        {
            return LoadCube(file.Name, file.ReadAllBytes());
        }

        public static TextureCube LoadCube(string filename)
        {
            return LoadCube(filename, File.ReadAllBytes(filename));
        }

        public static TextureCube LoadCube(string filename, byte[] bytes)
        {
            return LoadCube(bytes);
        }

        public static TextureCube LoadCube(byte[] bytes)
        {
            return LoadCube(Bitmap.Load(bytes));
        }

        public static TextureCube LoadCube(Bitmap bitmap)
        {
            if (bitmap == null)
                throw new ArgumentNullException(nameof(bitmap));

            if defined(OPENGL)
            {
                bitmap = bitmap.ToRGBA8888();

                int width = bitmap.Size.X;
                int height = bitmap.Size.Y;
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
                else if ((long)width == (long)height * 6)
                {
                    size = height;
                    for (int i = 0; i < 6; ++i) x[i] = i;
                }
                else if ((long)width * 2 == (long)height * 3)
                {
                    size = height / 2;
                    x[1] = 1; x[2] = 2; x[4] = 1; x[5] = 2;
                    y[3] = 1; y[4] = 1; y[5] = 1;
                }
                else
                    throw new IOException("Unable to create cube map: Invalid image dimensions");

                return UploadCube(bitmap.Data, width, size, x, y);
            }
            else
                throw new NotSupportedException("Texture loading requires OpenGL");
        }

        extern(OPENGL) static Texture2D Upload2D(Bitmap bitmap, int2 originalSize)
        {
            Format format = bitmap.Format;

            var textureHandle = GL.CreateTexture();
            GL.BindTexture(GLTextureTarget.Texture2D, textureHandle);
            GL.PixelStore(GLPixelStoreParameter.PackAlignment, 1);
            GL.PixelStore(GLPixelStoreParameter.UnpackAlignment, 1);

            var pin = GCHandle.Alloc(bitmap.Data, GCHandleType.Pinned);

            try
            {
                GLHelper.TexImage2DFromIntPtr(GLTextureTarget.Texture2D,
                    bitmap.Size.X, bitmap.Size.Y, 0, format, pin.AddrOfPinnedObject());
            }
            finally
            {
                pin.Free();
            }

            GL.GenerateMipmap(GLTextureTarget.Texture2D);
            int mipCount = 1;

            if (GL.GetError() == GLError.NoError)
            {
                for (int width = bitmap.Size.X, height = bitmap.Size.Y; width > 1 || height > 1; )
                {
                    width = width > 1 ? width / 2 : 1;
                    height = height > 1 ? height / 2 : 1;
                    mipCount++;
                }
            }

            return new Texture2D(textureHandle, originalSize, mipCount, format);
        }

        extern(OPENGL) static TextureCube UploadCube(byte[] pixels, int width, int size, int[] x, int[] y)
        {
            var textureHandle = GL.CreateTexture();
            GL.BindTexture(GLTextureTarget.TextureCubeMap, textureHandle);
            GL.PixelStore(GLPixelStoreParameter.PackAlignment, 1);
            GL.PixelStore(GLPixelStoreParameter.UnpackAlignment, 1);

            byte[] face = new byte[size * size * 4];
            var sourcePin = GCHandle.Alloc(pixels, GCHandleType.Pinned);

            try
            {
                for (int i = 0; i < 6; ++i)
                {
                    for (int row = 0; row < size; ++row)
                    {
                        int sourceOffset = ((y[i] * size + row) * width + x[i] * size) * 4;
                        Marshal.Copy(sourcePin.AddrOfPinnedObject() + sourceOffset,
                            face, row * size * 4, size * 4);
                    }

                    var facePin = GCHandle.Alloc(face, GCHandleType.Pinned);
                    try
                    {
                        GL.TexImage2D((GLTextureTarget)(GLTextureTarget.TextureCubeMapPositiveX + i),
                            0, GLPixelFormat.Rgba, size, size, 0, GLPixelFormat.Rgba,
                            GLPixelType.UnsignedByte, facePin.AddrOfPinnedObject());
                    }
                    finally
                    {
                        facePin.Free();
                    }
                }
            }
            finally
            {
                sourcePin.Free();
            }

            GL.GenerateMipmap(GLTextureTarget.TextureCubeMap);
            int mipCount = 1;

            if (GL.GetError() == GLError.NoError)
                for (int mipWidth = size; mipWidth > 1; mipWidth /= 2) mipCount++;

            return new TextureCube(textureHandle, size, mipCount, Format.RGBA8888);
        }
    }
}
