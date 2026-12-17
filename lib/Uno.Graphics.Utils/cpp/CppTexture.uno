using Uno;
using Uno.Compiler.ExportTargetInterop;
using Uno.Graphics;
using Uno.IO;
using OpenGL;

namespace Uno.Graphics.Utils.Cpp
{
    [Require("source.include", "@{texture2D:include}")]
    [Require("source.include", "@{Exception:include}")]
    [Require("source.include", "uPlatform/GLHelper.h")]
    [Require("source.include", "cstdio")]
    [Require("source.include", "JpegHelper.h")]
    [Require("source.include", "png.h")]
    [Require("source.include", "cstring")]
    [Require("source.include", "climits")]
    [Require("source.include", "stdexcept")]
    [Require("source.include", "vector")]
    [Require("template", "ImageCodecs")]
    extern(CPLUSPLUS) static class CppTexture
    {
        public static texture2D Load2DJpeg(byte[] bytes)
        {
            return Load2D(bytes, true);
        }

        public static texture2D Load2DPng(byte[] bytes)
        {
            return Load2D(bytes, false);
        }

        static Bitmap DecodeBitmap(byte[] bytes, bool jpeg)
        {
            int width = 0;
            int height = 0;
            byte[] pixels = DecodePixels(bytes, jpeg, ref width, ref height);
            return new Bitmap(int2(width, height), Format.RGBA8888, pixels);
        }

        static byte[] DecodePixels(byte[] bytes, bool jpeg, ref int width, ref int height)
        @{
            try
            {
                const uint8_t* data = (const uint8_t*)$0->Ptr();
                size_t length = $0->Length();
                if ($1)
                {
                    jpeg_decompress_struct decoder = {};
                    jpeg_error_mgr errors;
                    decoder.err = jpeg_std_error(&errors);
                    errors.error_exit = [](j_common_ptr cinfo)
                    {
                        char message[JMSG_LENGTH_MAX];
                        (*cinfo->err->format_message)(cinfo, message);
                        throw std::runtime_error(message);
                    };

                    jpeg_source_mgr source = {};
                    source.next_input_byte = (const JOCTET*)data;
                    source.bytes_in_buffer = length;
                    source.init_source = [](j_decompress_ptr) {};
                    source.fill_input_buffer = [](j_decompress_ptr) -> boolean
                    {
                        throw std::runtime_error("Truncated JPEG data");
                    };
                    source.skip_input_data = [](j_decompress_ptr cinfo, long count)
                    {
                        if (count <= 0) return;
                        size_t skip = (size_t)count;
                        if (skip > cinfo->src->bytes_in_buffer)
                            skip = cinfo->src->bytes_in_buffer;
                        cinfo->src->next_input_byte += skip;
                        cinfo->src->bytes_in_buffer -= skip;
                    };
                    source.resync_to_restart = jpeg_resync_to_restart;
                    source.term_source = [](j_decompress_ptr) {};

                    jpeg_create_decompress(&decoder);
                    decoder.src = &source;
                    try
                    {
                        if (jpeg_read_header(&decoder, TRUE) != JPEG_HEADER_OK)
                            throw std::runtime_error("Not a JPEG file");
                        if (decoder.num_components != 1 && decoder.num_components != 3)
                            throw std::runtime_error("Unsupported JPEG pixel format");
                        jpeg_start_decompress(&decoder);
                        int channels = decoder.output_components;
                        unsigned int w = decoder.output_width;
                        unsigned int h = decoder.output_height;
                        if ((channels != 1 && channels != 3) || !w || !h
                            || w > INT_MAX / 4 || h > INT_MAX / (w * 4))
                            throw std::runtime_error("Unsupported JPEG dimensions");

                        uArray* output = uArray::New(@{byte[]:typeof}, w * h * 4);
                        uint8_t* pixels = (uint8_t*)output->Ptr();
                        std::vector<JSAMPLE> row(w * channels);
                        while (decoder.output_scanline < h)
                        {
                            unsigned int y = decoder.output_scanline;
                            JSAMPROW scanline = row.data();
                            if (jpeg_read_scanlines(&decoder, &scanline, 1) != 1)
                                throw std::runtime_error("Failed to read JPEG scanline");
                            for (unsigned int x = 0; x < w; ++x)
                            {
                                uint8_t* dst = pixels + (y * w + x) * 4;
                                const JSAMPLE* src = row.data() + x * channels;
                                dst[0] = src[0];
                                dst[1] = channels == 1 ? src[0] : src[1];
                                dst[2] = channels == 1 ? src[0] : src[2];
                                dst[3] = 255;
                            }
                        }
                        jpeg_finish_decompress(&decoder);
                        jpeg_destroy_decompress(&decoder);
                        *$2 = w;
                        *$3 = h;
                        return output;
                    }
                    catch (...)
                    {
                        jpeg_destroy_decompress(&decoder);
                        throw;
                    }
                }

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
                    int channels;
                    switch (colorType)
                    {
                    case PNG_COLOR_TYPE_GRAY: channels = 1; break;
                    case PNG_COLOR_TYPE_GRAY_ALPHA: channels = 2; break;
                    case PNG_COLOR_TYPE_RGB: channels = 3; break;
                    case PNG_COLOR_TYPE_RGB_ALPHA: channels = 4; break;
                    default: throw std::runtime_error("Unsupported PNG pixel format");
                    }
                    if (!w || !h || w > INT_MAX / 4 || h > INT_MAX / (w * 4))
                        throw std::runtime_error("Unsupported PNG dimensions");
                    if (png_get_rowbytes(png, info) != w * channels)
                        throw std::runtime_error("Unsupported PNG row format");
                    std::vector<uint8_t> decoded(w * h * channels);
                    std::vector<png_bytep> rows(h);
                    for (png_uint_32 y = 0; y < h; ++y)
                        rows[y] = decoded.data() + y * w * channels;
                    png_read_image(png, rows.data());
                    png_read_end(png, nullptr);

                    uArray* output = uArray::New(@{byte[]:typeof}, w * h * 4);
                    uint8_t* pixels = (uint8_t*)output->Ptr();
                    for (size_t i = 0; i < (size_t)w * h; ++i)
                    {
                        const uint8_t* src = decoded.data() + i * channels;
                        uint8_t* dst = pixels + i * 4;
                        dst[0] = src[0];
                        dst[1] = channels < 3 ? src[0] : src[1];
                        dst[2] = channels < 3 ? src[0] : src[2];
                        dst[3] = channels == 2 ? src[1] : channels == 4 ? src[3] : 255;
                    }
                    png_destroy_read_struct(&png, &info, nullptr);
                    *$2 = w;
                    *$3 = h;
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

        static Bitmap Downsample(Bitmap source)
        {
            int width = source.Size.X > 1 ? source.Size.X / 2 : 1;
            int height = source.Size.Y > 1 ? source.Size.Y / 2 : 1;
            byte[] result = new byte[width * height * 4];
            byte[] data = source.Data;
            for (int y = 0; y < height; ++y)
            {
                int y0 = y * 2;
                int y1 = y0 + 1 < source.Size.Y ? y0 + 1 : y0;
                for (int x = 0; x < width; ++x)
                {
                    int x0 = x * 2;
                    int x1 = x0 + 1 < source.Size.X ? x0 + 1 : x0;
                    for (int c = 0; c < 4; ++c)
                    {
                        int a = data[(y0 * source.Size.X + x0) * 4 + c];
                        int b = data[(y0 * source.Size.X + x1) * 4 + c];
                        int d = data[(y1 * source.Size.X + x0) * 4 + c];
                        int e = data[(y1 * source.Size.X + x1) * 4 + c];
                        result[(y * width + x) * 4 + c] = (byte)((a + b + d + e) / 4);
                    }
                }
            }
            return new Bitmap(int2(width, height), Format.RGBA8888, result);
        }

        static int GetMaxTextureSize()
        @{
            GLint size;
            glGetIntegerv(GL_MAX_TEXTURE_SIZE, &size);
            return size;
        @}

        static texture2D Load2D(byte[] bytes, bool jpeg)
        {
            Bitmap bitmap = DecodeBitmap(bytes, jpeg);
            int originalWidth = bitmap.Size.X;
            int originalHeight = bitmap.Size.Y;
            int maxTextureSize = GetMaxTextureSize();
            if (maxTextureSize < 1)
                throw new IOException("OpenGL reported an invalid maximum texture size");
            while (bitmap.Size.X > maxTextureSize || bitmap.Size.Y > maxTextureSize)
                bitmap = Downsample(bitmap);
            return Upload2D(bitmap.Data, originalWidth, originalHeight,
                bitmap.Size.X, bitmap.Size.Y);
        }

        static texture2D Upload2D(byte[] pixels, int originalWidth, int originalHeight,
            int width, int height)
        @{
            GLuint handle;
            glGenTextures(1, &handle);
            glBindTexture(GL_TEXTURE_2D, handle);
            glPixelStorei(GL_UNPACK_ALIGNMENT, 1);
            glPixelStorei(GL_PACK_ALIGNMENT, 1);
            glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, $3, $4, 0, GL_RGBA,
                GL_UNSIGNED_BYTE, $0->Ptr());
            glGenerateMipmap(GL_TEXTURE_2D);
            int mipCount = 1;
            if (glGetError() == GL_NO_ERROR)
                for (int w = $3, h = $4; w > 1 || h > 1; )
                {
                    w = w > 1 ? w / 2 : 1;
                    h = h > 1 ? h / 2 : 1;
                    mipCount++;
                }
            return @{texture2D(GLTextureHandle,int2,int,Format):new(
                handle, @{int2(int,int):new($1, $2)}, mipCount, @{Format.Unknown})};
        @}

        public static textureCube LoadCube(string filename, byte[] data)
        {
            string lower = filename.ToLower();
            if (lower.EndsWith(".png"))
                return LoadCubeBitmap(data, false);
            if (lower.EndsWith(".jpg") || lower.EndsWith(".jpeg"))
                return LoadCubeBitmap(data, true);
            throw new IOException("Unsupported texture extension");
        }

        static textureCube LoadCubeBitmap(byte[] bytes, bool jpeg)
        {
            Bitmap bitmap = DecodeBitmap(bytes, jpeg);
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
            return UploadCube(bitmap.Data, width, size, x, y);
        }

        static textureCube UploadCube(byte[] pixels, int width, int size, int[] x, int[] y)
        @{
            const int* xs = (const int*)$3->Ptr();
            const int* ys = (const int*)$4->Ptr();
            std::vector<uint8_t> face($2 * $2 * 4);
            GLuint handle;
            glGenTextures(1, &handle);
            glBindTexture(GL_TEXTURE_CUBE_MAP, handle);
            glPixelStorei(GL_UNPACK_ALIGNMENT, 1);
            glPixelStorei(GL_PACK_ALIGNMENT, 1);
            for (int i = 0; i < 6; ++i)
            {
                for (int row = 0; row < $2; ++row)
                    std::memcpy(face.data() + row * $2 * 4,
                        (const uint8_t*)$0->Ptr() + ((ys[i] * $2 + row) * $1 + xs[i] * $2) * 4,
                        $2 * 4);
                glTexImage2D(GL_TEXTURE_CUBE_MAP_POSITIVE_X + i, 0, GL_RGBA,
                    $2, $2, 0, GL_RGBA, GL_UNSIGNED_BYTE, face.data());
            }
            glGenerateMipmap(GL_TEXTURE_CUBE_MAP);
            int mipCount = 1;
            if (glGetError() == GL_NO_ERROR)
                for (int n = $2; n > 1; n /= 2) mipCount++;
            return @{textureCube(GLTextureHandle,int,int,Format):new(
                handle, $2, mipCount, @{Format.Unknown})};
        @}
    }
}
