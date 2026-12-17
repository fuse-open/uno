using Uno.Compiler.ExportTargetInterop;
using Uno;

namespace FuseOpen.Native.Fonts
{
    [DotNetType("FuseOpen.Native.Fonts.FontFace")]
    extern(DOTNET) class FontFace : IDisposable
    {
        public extern FontFace(Uno.IO.Stream stream, FontBackend backend);
        public extern string FamilyName { get; }
        public extern string StyleName { get; }
        public extern float GetAscender(float pixelSize);
        public extern float GetDescender(float pixelSize);
        public extern float GetLineHeight(float pixelSize);
        public extern bool ContainsGlyph(float pixelSize, char glyph);
        public extern RenderedGlyph RenderGlyph(float pixelSize, char glyph, FontRenderMode mode);
        public extern bool TryGetKerning(float pixelSize, char left, char right, out float kerningX, out float kerningY);
        public extern void Dispose();
    }

    [DotNetType("FuseOpen.Native.Fonts.RenderedGlyph")]
    extern(DOTNET) struct RenderedGlyph
    {
        public float AdvanceX, AdvanceY;
        public float BearingX, BearingY;
        public int Width, Height;
        public byte[] Bitmap;
    }

    [DotNetType("FuseOpen.Native.Fonts.FontRenderMode")]
    extern(DOTNET) enum FontRenderMode
    {
        None,
        Normal,
        Monochrome
    }

    [DotNetType("FuseOpen.Native.Fonts.FontBackend")]
    extern(DOTNET) enum FontBackend
    {
        Auto,
        CoreText,
        DirectWrite,
        FreeType,
        Stb
    }
}
