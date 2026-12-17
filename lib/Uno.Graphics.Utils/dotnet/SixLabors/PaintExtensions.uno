using Uno.Compiler.ExportTargetInterop;
namespace Uno.Graphics.Utils.ImageSharp
{
    [DotNetType("SixLabors.ImageSharp.Drawing.Processing.PaintExtensions")]
    extern(DOTNET) static class PaintExtensions
    {
        public extern static ProcessingContext Paint(ProcessingContext context, CanvasAction action);
    }
}
