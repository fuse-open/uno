using Uno.IO;

namespace Uno.Graphics.Utils
{
    public class Bitmap
    {
        public int2 Size
        {
            get;
            private set;
        }

        public Format Format
        {
            get;
            private set;
        }

        public byte[] Data
        {
            get;
            private set;
        }

        public Bitmap(int2 size, Format format, byte[] optionalData = null)
        {
            Size = size;
            Format = format;

            int bpp = FormatHelpers.GetStrideInBytes(Format);
            int byteCount = Size.X * Size.Y * bpp;

            if (byteCount < 0)
                throw new ArgumentException("size", "Cannot be negative");

            if (optionalData != null)
            {
                if (optionalData.Length != byteCount)
                    throw new ArgumentException("optionalData", "Invalid buffer size");

                Data = optionalData;
            }
            else
            {
                Data = new byte[byteCount];
            }
        }

        public static Bitmap Load(string filename)
        {
            return Load(File.ReadAllBytes(filename));
        }

        public static Bitmap Load(byte[] bytes)
        {
            int width = 0;
            int height = 0;
            Format format = Format.Unknown;
            byte[] pixels = ImageCodec.Decode(bytes, ref width, ref height, ref format);

            return new Bitmap(int2(width, height), format, pixels);
        }

        public Bitmap ToRGBA8888()
        {
            if (Format == Format.RGBA8888)
                return this;

            int channels = FormatHelpers.GetStrideInBytes(Format);
            var rgba = new byte[Size.X * Size.Y * 4];

            for (int i = 0, j = 0; i < rgba.Length; i += 4, j += channels)
            {
                if (Format == Format.L8 || Format == Format.LA88)
                {
                    rgba[i] = Data[j];
                    rgba[i + 1] = Data[j];
                    rgba[i + 2] = Data[j];
                    rgba[i + 3] = Format == Format.LA88 ? Data[j + 1] : (byte)255;
                }
                else if (Format == Format.RGB888)
                {
                    rgba[i] = Data[j];
                    rgba[i + 1] = Data[j + 1];
                    rgba[i + 2] = Data[j + 2];
                    rgba[i + 3] = 255;
                }
                else
                {
                    int value = Data[j] | (Data[j + 1] << 8);

                    if (Format == Format.RGB565)
                    {
                        rgba[i] = (byte)((((value >> 11) & 31) * 255) / 31);
                        rgba[i + 1] = (byte)((((value >> 5) & 63) * 255) / 63);
                        rgba[i + 2] = (byte)(((value & 31) * 255) / 31);
                        rgba[i + 3] = 255;
                    }
                    else if (Format == Format.RGBA4444)
                    {
                        rgba[i] = (byte)(((value >> 12) & 15) * 17);
                        rgba[i + 1] = (byte)(((value >> 8) & 15) * 17);
                        rgba[i + 2] = (byte)(((value >> 4) & 15) * 17);
                        rgba[i + 3] = (byte)((value & 15) * 17);
                    }
                    else if (Format == Format.RGBA5551)
                    {
                        rgba[i] = (byte)((((value >> 11) & 31) * 255) / 31);
                        rgba[i + 1] = (byte)((((value >> 6) & 31) * 255) / 31);
                        rgba[i + 2] = (byte)((((value >> 1) & 31) * 255) / 31);
                        rgba[i + 3] = (byte)((value & 1) * 255);
                    }
                }
            }

            return new Bitmap(Size, Format.RGBA8888, rgba);
        }

        public Bitmap Downsample()
        {
            if (Size.X <= 0 || Size.Y <= 0)
                throw new ArgumentException("Downsampling requires a nonempty bitmap");

            int width = Size.X > 1 ? Size.X / 2 : 1;
            int height = Size.Y > 1 ? Size.Y / 2 : 1;

            if (Format != Format.L8 && Format != Format.LA88 &&
                Format != Format.RGB888 && Format != Format.RGBA8888)
                return ToRGBA8888().Downsample();

            int channels = FormatHelpers.GetStrideInBytes(Format);
            byte[] result = new byte[width * height * channels];
            byte[] data = Data;

            for (int y = 0; y < height; ++y)
            {
                int y0 = y * 2;
                int y1 = y0 + 1 < Size.Y ? y0 + 1 : y0;

                for (int x = 0; x < width; ++x)
                {
                    int x0 = x * 2;
                    int x1 = x0 + 1 < Size.X ? x0 + 1 : x0;

                    for (int c = 0; c < channels; ++c)
                    {
                        int a = data[(y0 * Size.X + x0) * channels + c];
                        int b = data[(y0 * Size.X + x1) * channels + c];
                        int d = data[(y1 * Size.X + x0) * channels + c];
                        int e = data[(y1 * Size.X + x1) * channels + c];

                        result[(y * width + x) * channels + c] = (byte)((a + b + d + e) / 4);
                    }
                }
            }

            return new Bitmap(int2(width, height), Format, result);
        }

        public void Save(string filename)
        {
            if (filename == null)
                throw new ArgumentNullException(nameof(filename));

            File.WriteAllBytes(filename, Encode(Path.GetExtension(filename)));
        }

        public void Save(Stream output, string extension)
        {
            if (output == null)
                throw new ArgumentNullException(nameof(output));

            var bytes = Encode(extension);

            output.Write(bytes, 0, bytes.Length);
        }

        byte[] Encode(string extension)
        {
            return ImageCodec.Encode(Data, Size.X, Size.Y, Format, extension);
        }
    }
}
