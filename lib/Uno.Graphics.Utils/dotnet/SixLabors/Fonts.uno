using Uno.Compiler.ExportTargetInterop;
using Uno.IO;

namespace Uno.Graphics.Utils.ImageSharp
{
    [DotNetType("SixLabors.Fonts.Unicode.CodePoint")]
    extern(DOTNET) struct CodePoint
    {
        public extern CodePoint(char value);
    }

    [DotNetType("SixLabors.Fonts.FontCollection")]
    extern(DOTNET) sealed class FontCollection
    {
        public extern FontCollection();
        public extern FontFamily Add(Stream stream, out FontDescription description);
    }

    [DotNetType("SixLabors.Fonts.FontDescription")]
    extern(DOTNET) class FontDescription
    {
        public extern string FontFamilyInvariantCulture { get; }
        public extern string FontSubFamilyNameInvariantCulture { get; }
    }

    [DotNetType("SixLabors.Fonts.FontFamily")]
    extern(DOTNET) struct FontFamily
    {
        public extern SharpFont CreateFont(float size);
    }

    [DotNetType("SixLabors.Fonts.FontMetrics")]
    extern(DOTNET) abstract class FontMetrics
    {
        public extern ushort UnitsPerEm { get; }
        public extern HorizontalMetrics HorizontalMetrics { get; }
    }

    [DotNetType("SixLabors.Fonts.FontRectangle")]
    extern(DOTNET) struct FontRectangle
    {
        public extern float X { get; }
        public extern float Y { get; }
        public extern float Right { get; }
        public extern float Bottom { get; }
        public extern float Width { get; }
    }

    [DotNetType("SixLabors.Fonts.GlyphOptions")]
    extern(DOTNET) class GlyphOptions
    {
        public extern GlyphOptions();
        public extern SharpFont Font { get; set; }
        public extern Vector2 Origin { get; set; }
        public extern TextBaseline TextBaseline { get; set; }
    }

    [DotNetType("SixLabors.Fonts.HorizontalMetrics")]
    extern(DOTNET) class HorizontalMetrics
    {
        public extern short Ascender { get; }
        public extern short Descender { get; }
        public extern short LineHeight { get; }
    }

    [DotNetType("SixLabors.Fonts.Font")]
    extern(DOTNET) class SharpFont
    {
        public extern float Size { get; }
        public extern FontMetrics FontMetrics { get; }
        public extern bool TryGetGlyphId(CodePoint codePoint, out ushort glyphId);
    }

    [DotNetType("SixLabors.Fonts.TextBaseline")]
    extern(DOTNET) enum TextBaseline
    {
        LineBox = 0,
        Alphabetic = 5
    }

    [DotNetType("SixLabors.Fonts.TextMeasurer")]
    extern(DOTNET) static class TextMeasurer
    {
        public extern static FontRectangle MeasureBounds(ushort glyphId, GlyphOptions options);
        public extern static FontRectangle MeasureAdvance(ushort glyphId, GlyphOptions options);
        public extern static FontRectangle MeasureAdvance(string text, TextOptions options);
    }

    [DotNetType("SixLabors.Fonts.TextOptions")]
    extern(DOTNET) class TextOptions
    {
        public extern TextOptions(SharpFont font);
        public extern TextBaseline TextBaseline { get; set; }
    }
}
