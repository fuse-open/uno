using Uno;
using Uno.Compiler.ExportTargetInterop;

namespace Uno.Runtime.InteropServices
{
    [extern(DOTNET) DotNetType("System.Runtime.InteropServices.Marshal")]
    [extern(CPLUSPLUS) Require("source.include", "cstring")]
    public static class Marshal
    {
        [TargetSpecificImplementation]
        public extern(DOTNET) static void Copy(IntPtr source, byte[] destination, int start, int length);

        public extern(CPLUSPLUS) static void Copy(IntPtr source, byte[] destination, int start, int length)
        {
            if (destination == null)
                throw new ArgumentNullException(nameof(destination));
            if (start < 0 || length < 0 || start > destination.Length ||
                length > destination.Length - start)
                throw new ArgumentOutOfRangeException(nameof(start));
            if (length == 0)
                return;
            if (source == IntPtr.Zero)
                throw new ArgumentNullException(nameof(source));

            @{
                std::memcpy((char*)$1->Ptr() + $2, $0, $3);
            @}
        }
    }
}
