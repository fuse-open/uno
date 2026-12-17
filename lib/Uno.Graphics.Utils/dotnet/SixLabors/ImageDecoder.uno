using Uno.IO;

namespace Uno.Graphics.Utils.ImageSharp
{
    extern(DOTNET)
    static class ImageDecoder
    {
        public static TexturePixels Decode(byte[] data)
        {
            TexturePixels result = null;
            using (var stream = new MemoryStream(data))
            using (var image = SharpImage.Load<Rgba32>(stream))
            {
                byte[] pixels = new byte[image.Width * image.Height * 4];
                for (int y = 0; y < image.Height; ++y)
                    for (int x = 0; x < image.Width; ++x)
                    {
                        Rgba32 color = image[x, y];
                        int offset = (y * image.Width + x) * 4;
                        pixels[offset] = color.R;
                        pixels[offset + 1] = color.G;
                        pixels[offset + 2] = color.B;
                        pixels[offset + 3] = color.A;
                    }
                result = new TexturePixels(image.Width, image.Height, pixels);
            }
            return result;
        }
    }
}
