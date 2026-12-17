using Uno.IO;

namespace Uno.Graphics.Utils.DotNet
{
    extern(DOTNET) static class DotNetImage
    {
        public static byte[] Decode(byte[] bytes, string extension, ref int width, ref int height, ref Format format)
        {
            using var image = new FuseOpen.Native.Images.Image("image." + extension, bytes, FuseOpen.Native.Images.ImageBackend.Auto);

            width = image.Width;
            height = image.Height;
            var source = image.ReadData();

            switch (image.PixelFormat)
            {
                case FuseOpen.Native.Images.PixelFormat.L8:
                    format = Format.L8; break;
                case FuseOpen.Native.Images.PixelFormat.LA88:
                    format = Format.LA88; break;
                case FuseOpen.Native.Images.PixelFormat.RGB888:
                    format = Format.RGB888; break;
                case FuseOpen.Native.Images.PixelFormat.RGBA8888:
                    format = Format.RGBA8888; break;
                default:
                    throw new IOException("Unsupported image pixel format: " + image.PixelFormat);
            }

            return source;
        }
    }
}
