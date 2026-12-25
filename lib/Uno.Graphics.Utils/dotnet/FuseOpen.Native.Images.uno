using Uno.Compiler.ExportTargetInterop;
using Uno.IO;
using Uno;

namespace FuseOpen.Native.Images
{
    [DotNetType("FuseOpen.Native.Images.Image")]
    public extern(DOTNET) class Image : IDisposable
    {
        public extern Image(string filename, byte[] data, ImageBackend backend);
        public extern int Width { get; }
        public extern int Height { get; }
        public extern PixelFormat PixelFormat { get; }
        public extern byte[] ReadData();
        public extern void Dispose();
    }

    [DotNetType("FuseOpen.Native.Images.JpegWriter")]
    public extern(DOTNET) static class JpegWriter
    {
        public static extern void Save(Stream output, int width, int height, PixelFormat format, byte[] pixels);
    }

    [DotNetType("FuseOpen.Native.Images.PngWriter")]
    public extern(DOTNET) static class PngWriter
    {
        public static extern void Save(Stream output, int width, int height, PixelFormat format, byte[] pixels);
    }

    [DotNetType("FuseOpen.Native.Images.PixelFormat")]
    public extern(DOTNET) enum PixelFormat
    {
        Unspecified = 0,
        L8 = 1,
        LA88 = 2,
        RGB888 = 3,
        RGBA8888 = 4
    }

    [DotNetType("FuseOpen.Native.Images.ImageBackend")]
    public extern(DOTNET) enum ImageBackend
    {
        Auto,
        ImageIO,
        LibJpegTurbo,
        LibPng,
        Stb,
        Wic
    }
}
