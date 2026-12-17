using Uno.Compiler.ExportTargetInterop;

namespace Uno.Graphics.Utils.ImageSharp
{
    [DotNetType("SixLabors.ImageSharp.Drawing.Processing.Brush")]
    extern(DOTNET) abstract class Brush
    {
    }

    [DotNetType("SixLabors.ImageSharp.Drawing.Processing.Brushes")]
    extern(DOTNET) static class Brushes
    {
        public extern static SolidBrush Solid(Color color);
    }

    [DotNetType("SixLabors.ImageSharp.Drawing.Processing.CanvasAction")]
    extern(DOTNET) delegate void CanvasAction(DrawingCanvas canvas);

    [DotNetType("SixLabors.ImageSharp.Drawing.Processing.DrawingCanvas")]
    extern(DOTNET) abstract class DrawingCanvas
    {
        internal extern void DrawText(ushort glyphId, RichGlyphOptions options, Brush brush, Pen pen);
    }

    [DotNetType("SixLabors.ImageSharp.Drawing.Processing.PaintExtensions")]
    extern(DOTNET) static class PaintExtensions
    {
        public extern static ProcessingContext Paint(ProcessingContext context, CanvasAction action);
    }

    [DotNetType("SixLabors.ImageSharp.Drawing.Processing.Pen")]
    extern(DOTNET) abstract class Pen
    {
    }

    [DotNetType("SixLabors.ImageSharp.Drawing.Processing.RichGlyphOptions")]
    extern(DOTNET) class RichGlyphOptions : GlyphOptions
    {
        public extern RichGlyphOptions();
    }

    [DotNetType("SixLabors.ImageSharp.Drawing.Processing.SolidBrush")]
    extern(DOTNET) class SolidBrush : Brush
    {
    }
}
