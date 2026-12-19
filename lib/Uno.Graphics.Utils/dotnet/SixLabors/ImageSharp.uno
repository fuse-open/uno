using Uno.Compiler.ExportTargetInterop;
using Uno.IO;

namespace Uno.Graphics.Utils.ImageSharp
{
    [DotNetType("SixLabors.ImageSharp.Color")]
    extern(DOTNET) struct Color
    {
        public static readonly Color White;
    }

    [DotNetType("SixLabors.ImageSharp.Processing.IImageProcessingContext")]
    extern(DOTNET) interface ProcessingContext
    {
    }

    [DotNetType("SixLabors.ImageSharp.Processing.ProcessingExtensions")]
    extern(DOTNET) static class ProcessingExtensions
    {
        public extern static void Mutate(SharpImage image, Action<ProcessingContext> action);
    }

    [DotNetType("SixLabors.ImageSharp.PixelFormats.Rgba32")]
    extern(DOTNET) struct Rgba32
    {
        public byte R, G, B, A;
    }

    [DotNetType("SixLabors.ImageSharp.Image")]
    extern(DOTNET) abstract class SharpImage : IDisposable
    {
        public extern int Width { get; }
        public extern int Height { get; }
        public extern static SharpImage<T> Load<T>(Stream stream) where T : struct;
        public extern void Dispose();
    }

    [DotNetType("SixLabors.ImageSharp.Image`1")]
    extern(DOTNET) sealed class SharpImage<T> : SharpImage where T : struct
    {
        public extern SharpImage(int width, int height);
        public extern T this[int x, int y] { get; set; }
    }
}
