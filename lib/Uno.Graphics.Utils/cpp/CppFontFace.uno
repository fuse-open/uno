using Uno;
using Uno.Compiler.ExportTargetInterop;
using Uno.Graphics.Utils.Text;
using Uno.IO;

namespace Uno.Graphics.Utils.Cpp
{
    [TargetSpecificType]
    [Set("typeName", "FT_Library")]
    [Set("include", "CppFreeType.h")]
    extern(CPLUSPLUS) struct FreeTypeLibraryHandle {}

    [TargetSpecificType]
    [Set("typeName", "FT_Face")]
    [Set("include", "CppFreeType.h")]
    extern(CPLUSPLUS) struct FreeTypeFaceHandle {}

    [TargetSpecificType]
    [Set("typeName", "FT_Byte*")]
    [Set("include", "CppFreeType.h")]
    extern(CPLUSPLUS) struct FontDataHandle {}

    [Require("source.include", "CppFreeType.h")]
    [Require("source.include", "Uno.Byte.h")]
    [Require("source.include", "cstdlib")]
    [Require("source.include", "cstring")]
    [Require("template", "freetype")]
    extern(CPLUSPLUS) class CppFontFace : FontFace
    {
        FreeTypeLibraryHandle _library;
        FreeTypeFaceHandle _face;
        FontDataHandle _fontData;
        bool _disposed;

        public CppFontFace(BundleFile file)
        {
            byte[] data = file.ReadAllBytes();
            Init(data, 0, data.Length);
        }

        public CppFontFace(byte[] data, int offset, int length)
        {
            Init(data, offset, length);
        }

        void Init(byte[] data, int offset, int length)
        {
            if (data == null || offset < 0 || length < 0 || offset > data.Length - length)
                throw new ArgumentException("data");

            _library = InitLibrary();
            try
            {
                _fontData = CopyFontData(data, offset, length);
                try
                {
                    _face = OpenFace(_library, _fontData, length);
                }
                catch (Exception)
                {
                    extern(_fontData) "std::free($0)";
                    throw;
                }
            }
            catch (Exception)
            {
                extern(_library) "FT_Done_FreeType($0)";
                throw;
            }
        }

        static FreeTypeLibraryHandle InitLibrary()
        @{
            FT_Library library = nullptr;
            if (FT_Init_FreeType(&library))
                U_THROW_IOE("Error initializing FreeType");

            return library;
        @}

        static FontDataHandle CopyFontData(byte[] data, int offset, int length)
        @{
            FT_Byte* copy = (FT_Byte*)std::malloc($2 ? $2 : 1);
            if (!copy)
                U_THROW_IOE("Could not allocate font data");

            std::memcpy(copy, (const char*)$0->Ptr() + $1, $2);

            return copy;
        @}

        static FreeTypeFaceHandle OpenFace(FreeTypeLibraryHandle library, FontDataHandle data, int length)
        @{
            FT_Face face = nullptr;
            if (FT_New_Memory_Face($0, $1, $2, 0, &face))
                U_THROW_IOE("Error loading font face");

            return face;
        @}

        public override void Dispose()
        {
            if (_disposed)
                return;

            _disposed = true;

            extern(_face, _fontData, _library)
            @{
                FT_Done_Face($0);
                std::free($1);
                FT_Done_FreeType($2);
            @}

            _face = extern<FreeTypeFaceHandle> "nullptr";
            _fontData = extern<FontDataHandle> "nullptr";
            _library = extern<FreeTypeLibraryHandle> "nullptr";
        }

        public override string FamilyName
        {
            get { return extern<string>(_face) "uString::Utf8($0->family_name)"; }
        }

        public override string StyleName
        {
            get { return extern<string>(_face) "uString::Utf8($0->style_name)"; }
        }

        public override float GetAscender(float size)
        {
            return extern<float>(_face, size)
                "$1 * (float)$0->ascender / (float)$0->units_per_EM";
        }

        public override float GetDescender(float size)
        {
            return extern<float>(_face, size)
                "-$1 * (float)$0->descender / (float)$0->units_per_EM";
        }

        public override float GetLineHeight(float size)
        {
            return extern<float>(_face, size)
                "$1 * (float)$0->height / (float)$0->units_per_EM";
        }

        public override bool ContainsGlyph(float size, char glyph)
        {
            return extern<bool>(_face, glyph) "FT_Get_Char_Index($0, $1) != 0";
        }

        public override RenderedGlyph RenderGlyph(float size, char glyph)
        @{
            if (FT_Set_Pixel_Sizes(@{$$._face}, 0, (FT_UInt)$0) ||
                FT_Load_Char(@{$$._face}, $1, FT_LOAD_RENDER))
                U_THROW_IOE("Error rendering font glyph");

            FT_GlyphSlot slot = @{$$._face}->glyph;
            int width = slot->bitmap.width;
            int height = slot->bitmap.rows;
            uArray* bytes = uArray::New(@{byte[]:typeof}, width * height);
            unsigned char* dst = (unsigned char*)bytes->Ptr();

            for (int y = 0; y < height; y++)
            {
                const unsigned char* src = slot->bitmap.buffer +
                    (slot->bitmap.pitch >= 0 ? y * slot->bitmap.pitch :
                     (height - 1 - y) * -slot->bitmap.pitch);
                std::memcpy(dst + y * width, src, width);
            }

            return @{RenderedGlyph(float2,float2,int2,Format,byte[]):New(
                @{float2(float,float):new((float)slot->advance.x / 64.0f, (float)slot->advance.y / 64.0f)},
                @{float2(float,float):new((float)slot->bitmap_left, (float)-slot->bitmap_top)},
                @{int2(int,int):new(width, height)},
                @{Uno.Graphics.Format.L8}, bytes)};
        @}

        public override bool TryGetKerning(float size, char left, char right, out float2 result)
        @{
            if (FT_Set_Pixel_Sizes(@{$$._face}, 0, (FT_UInt)$0))
                U_THROW_IOE("Error setting font size");

            FT_Vector kerning;
            if (FT_Get_Kerning(@{$$._face}, FT_Get_Char_Index(@{$$._face}, $1),
                FT_Get_Char_Index(@{$$._face}, $2), FT_KERNING_DEFAULT, &kerning))
            {
                $3->X = $3->Y = 0;
                return false;
            }

            $3->X = (float)kerning.x / 64.0f;
            $3->Y = (float)kerning.y / 64.0f;

            return true;
        @}
    }
}
