// Win32 requires a native callback when registering a window class.
#include <uno/WinAPI.h>
@{Uno.Platform.Native.Win32.Win32Window:includeDirective}

#pragma comment(linker, "\"/manifestdependency:type='Win32' name='Microsoft.Windows.Common-Controls' version='6.0.0.0' processorArchitecture='*' publicKeyToken='6595b64144ccf1df' language='*'\"")

LRESULT CALLBACK uWin32WindowProc(HWND window, UINT message, WPARAM wParam, LPARAM lParam)
{
    return (LRESULT)@{Uno.Platform.Native.Win32.Win32Window.DispatchMessage(long,uint,long,long):call((int64_t)(intptr_t)window, (uint32_t)message, (int64_t)wParam, (int64_t)lParam)};
}
