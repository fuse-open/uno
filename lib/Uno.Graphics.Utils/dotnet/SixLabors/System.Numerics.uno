using Uno.Compiler.ExportTargetInterop;

namespace Uno.Graphics.Utils.ImageSharp
{
    [DotNetType("System.Numerics.Vector2")]
    extern(DOTNET) struct Vector2
    {
        public float X, Y;
        public extern Vector2(float x, float y);
    }
}
