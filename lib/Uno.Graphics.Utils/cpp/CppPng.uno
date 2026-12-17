using Uno;
using Uno.Compiler.ExportTargetInterop;

namespace Uno.Graphics.Utils.Cpp
{
    [Require("source.include", "@{Exception:include}")]
    [Require("source.include", "Uno.Byte.h")]
    [Require("source.include", "png.h")]
    [Require("source.include", "climits")]
    [Require("source.include", "cstring")]
    [Require("source.include", "stdexcept")]
    [Require("source.include", "vector")]
    [Require("template", "png")]
    internal extern(CPLUSPLUS) static class CppPng
    {
        internal static byte[] Decode(byte[] bytes, ref int width, ref int height, ref int channels)
        @{
            try
            {
                const uint8_t* data = (const uint8_t*)$0->Ptr();
                size_t length = $0->Length();
                if (length < 8 || png_sig_cmp((png_const_bytep)data, 0, 8))
                    throw std::runtime_error("Not a PNG file");

                png_structp png = png_create_read_struct(PNG_LIBPNG_VER_STRING, nullptr,
                    [](png_structp, png_const_charp message)
                    {
                        throw std::runtime_error(message);
                    }, nullptr);
                if (!png)
                    throw std::runtime_error("png_create_read_struct failed");

                png_infop info = png_create_info_struct(png);
                if (!info)
                {
                    png_destroy_read_struct(&png, nullptr, nullptr);
                    throw std::runtime_error("png_create_info_struct failed");
                }

                struct PngMemory { const uint8_t* data; size_t length; size_t offset; };
                PngMemory input = {data, length, 0};
                try
                {
                    png_set_read_fn(png, &input, [](png_structp png, png_bytep output, png_size_t count)
                    {
                        PngMemory* input = (PngMemory*)png_get_io_ptr(png);
                        if (count > input->length - input->offset)
                            png_error(png, "Failed to read PNG data");
                        std::memcpy(output, input->data + input->offset, count);
                        input->offset += count;
                    });

                    png_read_info(png, info);
                    int bitDepth = png_get_bit_depth(png, info);
                    int colorType = png_get_color_type(png, info);
                    if (colorType == PNG_COLOR_TYPE_PALETTE) png_set_palette_to_rgb(png);
                    else if (colorType == PNG_COLOR_TYPE_GRAY && bitDepth < 8)
                        png_set_expand_gray_1_2_4_to_8(png);
                    if (png_get_valid(png, info, PNG_INFO_tRNS)) png_set_tRNS_to_alpha(png);
                    if (bitDepth == 16) png_set_strip_16(png);
                    else if (bitDepth < 8) png_set_packing(png);
                    png_set_interlace_handling(png);
                    png_read_update_info(png, info);

                    png_uint_32 w = png_get_image_width(png, info);
                    png_uint_32 h = png_get_image_height(png, info);
                    colorType = png_get_color_type(png, info);
                    int decodedChannels;
                    switch (colorType)
                    {
                    case PNG_COLOR_TYPE_GRAY: decodedChannels = 1; break;
                    case PNG_COLOR_TYPE_GRAY_ALPHA: decodedChannels = 2; break;
                    case PNG_COLOR_TYPE_RGB: decodedChannels = 3; break;
                    case PNG_COLOR_TYPE_RGB_ALPHA: decodedChannels = 4; break;
                    default: throw std::runtime_error("Unsupported PNG pixel format");
                    }
                    if (!w || !h || w > INT_MAX / 4 || h > INT_MAX / (w * 4))
                        throw std::runtime_error("Unsupported PNG dimensions");
                    if (png_get_rowbytes(png, info) != w * decodedChannels)
                        throw std::runtime_error("Unsupported PNG row format");

                    std::vector<uint8_t> decoded(w * h * decodedChannels);
                    std::vector<png_bytep> rows(h);
                    for (png_uint_32 y = 0; y < h; ++y)
                        rows[y] = decoded.data() + y * w * decodedChannels;
                    png_read_image(png, rows.data());
                    png_read_end(png, nullptr);

                    uArray* output = uArray::New(@{byte[]:typeof}, w * h * decodedChannels);
                    std::memcpy(output->Ptr(), decoded.data(), decoded.size());
                    png_destroy_read_struct(&png, &info, nullptr);

                    *$1 = w;
                    *$2 = h;
                    *$3 = decodedChannels;
                    return output;
                }
                catch (...)
                {
                    png_destroy_read_struct(&png, &info, nullptr);
                    throw;
                }
            }
            catch (const std::exception& e)
            {
                U_THROW(@{Exception(string):new(uString::Utf8(e.what()))});
            }
        @}

        public static byte[] Encode(byte[] pixels, int width, int height, int channels)
        @{
            try
            {
                if (!$0 || $1 <= 0 || $2 <= 0 || $3 < 1 || $3 > 4 ||
                    $1 > INT_MAX / $3 || $2 > INT_MAX / ($1 * $3) ||
                    $0->Length() != $1 * $2 * $3)
                    throw std::runtime_error("Invalid PNG dimensions or pixel buffer");

                png_structp png = png_create_write_struct(PNG_LIBPNG_VER_STRING,
                    nullptr, nullptr, nullptr);
                if (!png)
                    throw std::runtime_error("Failed to create PNG writer");
                png_infop info = png_create_info_struct(png);
                if (!info)
                {
                    png_destroy_write_struct(&png, nullptr);
                    throw std::runtime_error("Failed to create PNG info");
                }

                struct Destination { std::vector<uint8_t> bytes; } destination;
                if (setjmp(png_jmpbuf(png)))
                {
                    png_destroy_write_struct(&png, &info);
                    throw std::runtime_error("Failed to encode PNG");
                }
                png_set_write_fn(png, &destination,
                    [](png_structp png, png_bytep data, png_size_t count)
                    {
                        Destination* dst = (Destination*)png_get_io_ptr(png);
                        dst->bytes.insert(dst->bytes.end(), data, data + count);
                    },
                    [](png_structp) {});

                int colorType = $3 == 1 ? PNG_COLOR_TYPE_GRAY :
                    $3 == 2 ? PNG_COLOR_TYPE_GRAY_ALPHA :
                    $3 == 3 ? PNG_COLOR_TYPE_RGB : PNG_COLOR_TYPE_RGBA;
                png_set_IHDR(png, info, $1, $2, 8, colorType,
                    PNG_INTERLACE_NONE, PNG_COMPRESSION_TYPE_BASE, PNG_FILTER_TYPE_BASE);
                png_write_info(png, info);

                const uint8_t* data = (const uint8_t*)$0->Ptr();
                int pitch = $1 * $3;
                for (int y = 0; y < $2; ++y)
                    png_write_row(png, (png_const_bytep)(data + y * pitch));
                png_write_end(png, info);
                png_destroy_write_struct(&png, &info);

                if (destination.bytes.size() > INT_MAX)
                    throw std::runtime_error("Encoded PNG is too large");

                uArray* result = uArray::New(@{byte[]:typeof}, (int)destination.bytes.size());
                std::memcpy(result->Ptr(), destination.bytes.data(), destination.bytes.size());
                return result;
            }
            catch (const std::exception& e)
            {
                U_THROW(@{Exception(string):new(uString::Utf8(e.what()))});
            }
        @}
    }
}
