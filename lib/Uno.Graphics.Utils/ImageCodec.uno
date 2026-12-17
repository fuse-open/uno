using Uno;
using Uno.IO;
using Uno.Graphics.Utils.Cpp;
using Uno.Graphics.Utils.DotNet;

namespace Uno.Graphics.Utils
{
    // Decoders return top-down pixels in their decoded format.
    public static class ImageCodec
    {
        public static string GetExtension(byte[] bytes)
        {
            if (bytes == null)
                throw new ArgumentNullException(nameof(bytes));

            if (bytes.Length >= 8 &&
                bytes[0] == 0x89 && bytes[1] == 0x50 &&
                bytes[2] == 0x4e && bytes[3] == 0x47 &&
                bytes[4] == 0x0d && bytes[5] == 0x0a &&
                bytes[6] == 0x1a && bytes[7] == 0x0a)
                return "png";

            if (bytes.Length >= 3 &&
                bytes[0] == 0xff && bytes[1] == 0xd8 && bytes[2] == 0xff)
                return "jpg";

            throw new FormatException("Only PNG and JPEG images are supported");
        }

        public static void Validate(byte[] bytes)
        {
            int width = 0;
            int height = 0;
            Format format = Format.Unknown;
            Decode(bytes, ref width, ref height, ref format);
        }

        public static byte[] Decode(byte[] bytes, ref int width, ref int height, ref Format format)
        {
            if defined(CPLUSPLUS)
            {
                var extension = GetExtension(bytes);
                int channels = 0;

                var pixels = extension == "png"
                    ? CppPng.Decode(bytes, ref width, ref height, ref channels)
                    : CppJpeg.Decode(bytes, ref width, ref height, ref channels);

                switch (channels)
                {
                    case 1: format = Format.L8; break;
                    case 2: format = Format.LA88; break;
                    case 3: format = Format.RGB888; break;
                    case 4: format = Format.RGBA8888; break;
                    default: throw new IOException("Unsupported image channel count: " + channels);
                }

                return pixels;
            }
            else if defined(DOTNET)
                return DotNetImage.Decode(bytes, GetExtension(bytes), ref width, ref height, ref format);
            else
                throw new NotSupportedException("Image decoding is unavailable on this target");
        }

        public static byte[] Encode(byte[] pixels, int width, int height, Format format, string extension)
        {
            if (extension == null)
                throw new ArgumentNullException(nameof(extension));

            extension = extension.ToLower();
            bool png = extension == "png" || extension == ".png";
            bool jpeg = extension == "jpg" || extension == ".jpg" ||
                extension == "jpeg" || extension == ".jpeg";

            if (!png && !jpeg)
                throw new NotSupportedException("Unsupported image extension: " + extension);

            int channels = format == Format.L8 ? 1 :
                format == Format.LA88 ? 2 :
                format == Format.RGB888 ? 3 :
                format == Format.RGBA8888 ? 4 :
                format == Format.RGB565 || format == Format.RGBA4444 ||
                    format == Format.RGBA5551 ? 2 : 0;
            long byteCount = (long)width * height * channels;

            if (channels < 1 || channels > 4 || width <= 0 || height <= 0 ||
                byteCount > int.MaxValue ||
                pixels == null || pixels.Length != byteCount)
                throw new ArgumentException("Invalid dimensions, pixel format, or pixel buffer");

            if (format != Format.L8 && format != Format.LA88 &&
                format != Format.RGB888 && format != Format.RGBA8888)
            {
                pixels = new Bitmap(int2(width, height), format, pixels).ToRGBA8888().Data;
                channels = 4;
            }

            if defined(CPLUSPLUS)
            {
                return png ? CppPng.Encode(pixels, width, height, channels)
                    : CppJpeg.Encode(pixels, width, height, channels);
            }
            else if defined(DOTNET)
            {
                var nativeFormat = (FuseOpen.Native.Images.PixelFormat)channels;
                using var output = new MemoryStream();

                if (png)
                    FuseOpen.Native.Images.PngWriter.Save(output, width, height,
                        nativeFormat, pixels);
                else
                    FuseOpen.Native.Images.JpegWriter.Save(output, width, height,
                        nativeFormat, pixels);

                var result = new byte[(int)output.Length];
                Array.Copy(output.GetBuffer(), result, result.Length);
                
                return result;
            }
            else
                throw new NotSupportedException("Image encoding is unavailable on this target");
        }
    }
}
