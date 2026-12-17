using System;
using System.Collections.Generic;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading.Tasks;

namespace Uno.AppLoader
{
    public static class DpiAwareness
    {
        const int ERROR_ACCESS_DENIED = 5;
        static readonly IntPtr DpiAwarenessContextPerMonitorAwareV2 = new IntPtr(-4);

        public static void SetPerMonitorV2DpiAware()
        {
            try
            {
                if (NativeMethods.SetProcessDpiAwarenessContext(DpiAwarenessContextPerMonitorAwareV2))
                    return;

                if (Marshal.GetLastWin32Error() == ERROR_ACCESS_DENIED)
                    return;
            }
            catch (EntryPointNotFoundException)
            {
                // Older Windows versions before 10 1703 fall back below.
            }

            SetDpiAware(ProcessDpiAwareness.MonitorAware);
        }

        public static void SetDpiAware(ProcessDpiAwareness value)
        {
            if (Environment.OSVersion.Version >= new Version(6, 3) /* Windows 8.1 */)
            {
                var result = NativeMethods.SetProcessDpiAwareness(value);
                if (result != HRESULT.Ok)
                    Console.WriteLine("Failed to set application to be DPI aware: " + result);
            }
            else if (Environment.OSVersion.Version >= new Version(6, 0) /* Windows Vista */)
            {
                // This platform only supports system dpi awareness.
                if (!NativeMethods.SetProcessDPIAware())
                    Console.WriteLine("Failed to set application to be DPI aware.");
            }
            else
                Console.WriteLine("This platform does not support DPI awareness.");
        }

        public static double GetDpi(IntPtr hWnd)
        {
            if (hWnd != IntPtr.Zero)
            {
                try
                {
                    var windowDpi = NativeMethods.GetDpiForWindow(hWnd);
                    if (windowDpi > 0)
                        return (double)windowDpi / 96.0;
                }
                catch (EntryPointNotFoundException)
                {
                    // Older Windows versions before 10 1607 fall back below.
                }
            }

            if (Environment.OSVersion.Version >= new Version(6, 3) /* Windows 8.1 */)
            {
                // Return per monitor dpi
                var monitor = NativeMethods.MonitorFromWindow(hWnd, 0x00000002 /* MONITOR_DEFAULTTONEAREST */);
                uint dpiX, dpiY;
                if (NativeMethods.GetDpiForMonitor(monitor, 0, out dpiX, out dpiY) == HRESULT.Ok && dpiX > 0)
                    return (double)dpiX / 96.0;
            }

            // Return system dpi
            var hDC = NativeMethods.GetDC(IntPtr.Zero);
            var systemDpiX = NativeMethods.GetDeviceCaps(hDC, DeviceCap.LOGPIXELSX);
            NativeMethods.ReleaseDC(IntPtr.Zero, hDC);
            return systemDpiX > 0 ? (double)systemDpiX / 96.0 : 1.0;
        }

        static class NativeMethods
        {
            [DllImport("user32.dll")]
            public static extern IntPtr MonitorFromWindow(IntPtr hwnd, uint dwFlags);

            [DllImport("user32.dll", SetLastError = true)]
            public static extern IntPtr GetDC(IntPtr hWnd);

            [DllImport("user32.dll")]
            public static extern bool ReleaseDC(IntPtr hWnd, IntPtr hDC);

            [DllImport("gdi32.dll")]
            public static extern int GetDeviceCaps(IntPtr hdc, DeviceCap nIndex);

            [DllImport("Shcore.dll")]
            public static extern HRESULT GetDpiForMonitor(IntPtr hmonitor, uint dpiType, out uint dpiX, out uint dpiY);

            [DllImport("user32.dll")]
            public static extern bool SetProcessDPIAware();

            [DllImport("user32.dll", SetLastError = true)]
            public static extern bool SetProcessDpiAwarenessContext(IntPtr dpiContext);

            [DllImport("user32.dll")]
            public static extern uint GetDpiForWindow(IntPtr hwnd);

            [DllImport("Shcore.dll")]
            public static extern HRESULT SetProcessDpiAwareness(ProcessDpiAwareness value);

            [DllImport("Shcore.dll")]
            public static extern HRESULT GetProcessDpiAwareness(IntPtr hprocess, out ProcessDpiAwareness value);
        }

        enum HRESULT : uint
        {
            Ok = 0,
            InvalidArg = 0x80070057,
            AccessDenied = 0x80070005
        }

        public enum ProcessDpiAwareness
        {
            Unaware = 0,
            SystemAware = 1,
            MonitorAware = 2
        }

        enum DeviceCap
        {
            /// <summary>
            /// Device driver version
            /// </summary>
            DRIVERVERSION = 0,
            /// <summary>
            /// Device classification
            /// </summary>
            TECHNOLOGY = 2,
            /// <summary>
            /// Horizontal size in millimeters
            /// </summary>
            HORZSIZE = 4,
            /// <summary>
            /// Vertical size in millimeters
            /// </summary>
            VERTSIZE = 6,
            /// <summary>
            /// Horizontal width in pixels
            /// </summary>
            HORZRES = 8,
            /// <summary>
            /// Vertical height in pixels
            /// </summary>
            VERTRES = 10,
            /// <summary>
            /// Number of bits per pixel
            /// </summary>
            BITSPIXEL = 12,
            /// <summary>
            /// Number of planes
            /// </summary>
            PLANES = 14,
            /// <summary>
            /// Number of brushes the device has
            /// </summary>
            NUMBRUSHES = 16,
            /// <summary>
            /// Number of pens the device has
            /// </summary>
            NUMPENS = 18,
            /// <summary>
            /// Number of markers the device has
            /// </summary>
            NUMMARKERS = 20,
            /// <summary>
            /// Number of fonts the device has
            /// </summary>
            NUMFONTS = 22,
            /// <summary>
            /// Number of colors the device supports
            /// </summary>
            NUMCOLORS = 24,
            /// <summary>
            /// Size required for device descriptor
            /// </summary>
            PDEVICESIZE = 26,
            /// <summary>
            /// Curve capabilities
            /// </summary>
            CURVECAPS = 28,
            /// <summary>
            /// Line capabilities
            /// </summary>
            LINECAPS = 30,
            /// <summary>
            /// Polygonal capabilities
            /// </summary>
            POLYGONALCAPS = 32,
            /// <summary>
            /// Text capabilities
            /// </summary>
            TEXTCAPS = 34,
            /// <summary>
            /// Clipping capabilities
            /// </summary>
            CLIPCAPS = 36,
            /// <summary>
            /// Bitblt capabilities
            /// </summary>
            RASTERCAPS = 38,
            /// <summary>
            /// Length of the X leg
            /// </summary>
            ASPECTX = 40,
            /// <summary>
            /// Length of the Y leg
            /// </summary>
            ASPECTY = 42,
            /// <summary>
            /// Length of the hypotenuse
            /// </summary>
            ASPECTXY = 44,
            /// <summary>
            /// Shading and Blending caps
            /// </summary>
            SHADEBLENDCAPS = 45,

            /// <summary>
            /// Logical pixels inch in X
            /// </summary>
            LOGPIXELSX = 88,
            /// <summary>
            /// Logical pixels inch in Y
            /// </summary>
            LOGPIXELSY = 90,

            /// <summary>
            /// Number of entries in physical palette
            /// </summary>
            SIZEPALETTE = 104,
            /// <summary>
            /// Number of reserved entries in palette
            /// </summary>
            NUMRESERVED = 106,
            /// <summary>
            /// Actual color resolution
            /// </summary>
            COLORRES = 108,

            // Printing related DeviceCaps. These replace the appropriate Escapes
            /// <summary>
            /// Physical Width in device units
            /// </summary>
            PHYSICALWIDTH = 110,
            /// <summary>
            /// Physical Height in device units
            /// </summary>
            PHYSICALHEIGHT = 111,
            /// <summary>
            /// Physical Printable Area x margin
            /// </summary>
            PHYSICALOFFSETX = 112,
            /// <summary>
            /// Physical Printable Area y margin
            /// </summary>
            PHYSICALOFFSETY = 113,
            /// <summary>
            /// Scaling factor x
            /// </summary>
            SCALINGFACTORX = 114,
            /// <summary>
            /// Scaling factor y
            /// </summary>
            SCALINGFACTORY = 115,

            /// <summary>
            /// Current vertical refresh rate of the display device (for displays only) in Hz
            /// </summary>
            VREFRESH = 116,
            /// <summary>
            /// Vertical height of entire desktop in pixels
            /// </summary>
            DESKTOPVERTRES = 117,
            /// <summary>
            /// Horizontal width of entire desktop in pixels
            /// </summary>
            DESKTOPHORZRES = 118,
            /// <summary>
            /// Preferred blt alignment
            /// </summary>
            BLTALIGNMENT = 119
        }
    }
}
