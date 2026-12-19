using Uno.Compiler.ExportTargetInterop;

namespace Uno
{
    [extern(DOTNET) DotNetType("System.OutOfMemoryException")]
    public class OutOfMemoryException : Exception
    {
        public OutOfMemoryException()
            : base("Out of memory")
        {
        }

        public OutOfMemoryException(string message)
            : base(message)
        {
        }
    }
}
