using Uno;
using Uno.Compiler.ExportTargetInterop;

namespace Uno.Graphics.Utils.Cpp
{
    [Require("source.include", "@{Exception:include}")]
    [Require("source.include", "Uno.Byte.h")]
    [Require("source.include", "JpegHelper.h")]
    [Require("source.include", "climits")]
    [Require("source.include", "cstring")]
    [Require("source.include", "stdexcept")]
    [Require("source.include", "vector")]
    [Require("template", "jpeg")]
    internal extern(CPLUSPLUS) static class CppJpeg
    {
        internal static byte[] Decode(byte[] bytes, ref int width, ref int height, ref int channels)
        @{
            try
            {
                const uint8_t* data = (const uint8_t*)$0->Ptr();
                size_t length = $0->Length();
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
                    int decodedChannels = decoder.output_components;
                    unsigned int w = decoder.output_width;
                    unsigned int h = decoder.output_height;
                    if ((decodedChannels != 1 && decodedChannels != 3) || !w || !h
                        || w > INT_MAX / 4 || h > INT_MAX / (w * 4))
                        throw std::runtime_error("Unsupported JPEG dimensions");

                    uArray* output = uArray::New(@{byte[]:typeof}, w * h * decodedChannels);
                    uint8_t* pixels = (uint8_t*)output->Ptr();
                    while (decoder.output_scanline < h)
                    {
                        unsigned int y = decoder.output_scanline;
                        JSAMPROW scanline = pixels + (size_t)y * w * decodedChannels;
                        if (jpeg_read_scanlines(&decoder, &scanline, 1) != 1)
                            throw std::runtime_error("Failed to read JPEG scanline");
                    }

                    jpeg_finish_decompress(&decoder);
                    jpeg_destroy_decompress(&decoder);

                    *$1 = w;
                    *$2 = h;
                    *$3 = decodedChannels;
                    return output;
                }
                catch (...)
                {
                    jpeg_destroy_decompress(&decoder);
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
                    throw std::runtime_error("Invalid JPEG dimensions or pixel buffer");

                jpeg_compress_struct encoder = {};
                jpeg_error_mgr errors;
                encoder.err = jpeg_std_error(&errors);
                errors.error_exit = [](j_common_ptr cinfo)
                {
                    char message[JMSG_LENGTH_MAX];
                    (*cinfo->err->format_message)(cinfo, message);
                    throw std::runtime_error(message);
                };

                struct Destination
                {
                    jpeg_destination_mgr manager;
                    JOCTET buffer[4096];
                    std::vector<JOCTET> bytes;
                } destination = {};
                destination.manager.init_destination = [](j_compress_ptr cinfo)
                {
                    Destination* dst = (Destination*)cinfo->dest;
                    dst->manager.next_output_byte = dst->buffer;
                    dst->manager.free_in_buffer = sizeof(dst->buffer);
                };
                destination.manager.empty_output_buffer = [](j_compress_ptr cinfo) -> boolean
                {
                    Destination* dst = (Destination*)cinfo->dest;
                    dst->bytes.insert(dst->bytes.end(), dst->buffer, dst->buffer + sizeof(dst->buffer));
                    dst->manager.next_output_byte = dst->buffer;
                    dst->manager.free_in_buffer = sizeof(dst->buffer);
                    return TRUE;
                };
                destination.manager.term_destination = [](j_compress_ptr cinfo)
                {
                    Destination* dst = (Destination*)cinfo->dest;
                    size_t count = sizeof(dst->buffer) - dst->manager.free_in_buffer;
                    dst->bytes.insert(dst->bytes.end(), dst->buffer, dst->buffer + count);
                };

                jpeg_create_compress(&encoder);
                try
                {
                    encoder.dest = &destination.manager;
                    encoder.image_width = $1;
                    encoder.image_height = $2;
                    encoder.input_components = $3 <= 2 ? 1 : 3;
                    encoder.in_color_space = $3 <= 2 ? JCS_GRAYSCALE : JCS_RGB;
                    jpeg_set_defaults(&encoder);
                    jpeg_set_quality(&encoder, 90, TRUE);
                    jpeg_start_compress(&encoder, TRUE);

                    const uint8_t* data = (const uint8_t*)$0->Ptr();
                    int outputChannels = encoder.input_components;
                    std::vector<JSAMPLE> row;
                    if ($3 != outputChannels)
                        row.resize($1 * outputChannels);

                    while (encoder.next_scanline < (JDIMENSION)$2)
                    {
                        unsigned int y = encoder.next_scanline;
                        JSAMPROW scanline;
                        if ($3 == outputChannels)
                            scanline = (JSAMPROW)(data + (size_t)y * $1 * $3);
                        else
                        {
                            for (int x = 0; x < $1; ++x)
                            {
                                const uint8_t* src = data + ((size_t)y * $1 + x) * $3;
                                row[x * outputChannels] = src[0];
                                if (outputChannels == 3)
                                {
                                    row[x * 3 + 1] = src[1];
                                    row[x * 3 + 2] = src[2];
                                }
                            }

                            scanline = row.data();
                        }
                        if (jpeg_write_scanlines(&encoder, &scanline, 1) != 1)
                            throw std::runtime_error("Failed to write JPEG scanline");
                    }
                    jpeg_finish_compress(&encoder);
                    jpeg_destroy_compress(&encoder);
                }
                catch (...)
                {
                    jpeg_destroy_compress(&encoder);
                    throw;
                }

                if (destination.bytes.size() > INT_MAX)
                    throw std::runtime_error("Encoded JPEG is too large");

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
