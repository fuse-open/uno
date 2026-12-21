using Uno.Compiler.ExportTargetInterop;

namespace Uno.Net
{
    [extern(MSVC) Require("source.include", "winsock2.h")]
    [extern(MSVC) Require("linkLibrary", "ws2_32")]
    [extern(UNIX || WEBGL) Require("source.include", "errno.h")]
    extern(CPLUSPLUS) internal class NetworkHelpers
    {
        extern(MSVC) public static string GetError()
        @{
            int err = WSAGetLastError();
            if (err == 0)
                return uString::Utf8("Unknown error");

            LPSTR buf = nullptr;
            DWORD size = FormatMessageA(FORMAT_MESSAGE_ALLOCATE_BUFFER | FORMAT_MESSAGE_FROM_SYSTEM | FORMAT_MESSAGE_IGNORE_INSERTS,
                                        nullptr, err, MAKELANGID(LANG_NEUTRAL, SUBLANG_DEFAULT), (LPSTR)&buf, 0, nullptr);
            if (size == 0)
                return uString::Utf8("Unknown error (FormatMessage failed)");

            uString *ret = uString::Utf8(buf, size);
            LocalFree(buf);
            return ret;
        @}

        extern(UNIX || WEBGL) public static string GetError()
        @{
            return uString::Utf8(strerror(errno));
        @}

        extern(MSVC) public static void EnsureWinsockInitialized()
        @{
            static bool winsockInitialized;
            if (winsockInitialized)
                return;

            WSADATA wsaData;
            int result = WSAStartup(MAKEWORD(2, 2), &wsaData);
            if (result != 0)
                U_THROW(@{Uno.Exception(string):new(uString::Utf8("WSAStartup failed"))});

            winsockInitialized = true;
        @}
    }
}
