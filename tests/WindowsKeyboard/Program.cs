using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using Uno.AppLoader.WinForms;
using Uno.Platform;
using Uno.Platform.EventSources;
using Uno.Platform.Internal;
using Keys = System.Windows.Forms.Keys;

// SetKeyboardState only changes the calling thread's input queue. No window,
// focused control, synthetic keystrokes or changes to other apps are needed.
static class Program
{
    [DllImport("user32.dll", SetLastError = true)]
    static extern bool GetKeyboardState([Out] byte[] state);

    [DllImport("user32.dll", SetLastError = true)]
    static extern bool SetKeyboardState(byte[] state);

    static void Main()
    {
        var original = new byte[256];
        if (!GetKeyboardState(original))
            throw new Win32Exception();

        try
        {
            var window = new WinFormsPlatformWindow(null);
            KeyEventArgs down = null, up = null;
            HardwareKeys.KeyDown += (_, e) => down = e;
            HardwareKeys.KeyUp += (_, e) => up = e;

            // The modifier may already be physically released when Ctrl+1
            // leaves the queue. Check both edges, then check for stale state.
            foreach (var modifiers in new[] { Keys.Control, Keys.Shift, Keys.Alt,
                Keys.Control | Keys.Shift, Keys.None })
            {
                var state = new byte[256];
                if (modifiers.HasFlag(Keys.Control)) state[(int)Keys.ControlKey] = 0x80;
                if (modifiers.HasFlag(Keys.Shift)) state[(int)Keys.ShiftKey] = 0x80;
                if (modifiers.HasFlag(Keys.Alt)) state[(int)Keys.Menu] = 0x80;
                if (!SetKeyboardState(state))
                    throw new Win32Exception();

                down = up = null;
                Bootstrapper.OnKeyDown(window, Key.D1);
                Bootstrapper.OnKeyUp(window, Key.D1);
                Check(down, modifiers, "KeyDown");
                Check(up, modifiers, "KeyUp");
            }
        }
        finally
        {
            if (!SetKeyboardState(original))
                throw new Win32Exception();
        }
    }

    static void Check(KeyEventArgs e, Keys modifiers, string edge)
    {
        if (e == null || e.Key != Key.D1 ||
            e.IsControlKeyPressed != modifiers.HasFlag(Keys.Control) ||
            e.IsShiftKeyPressed != modifiers.HasFlag(Keys.Shift) ||
            e.IsAltKeyPressed != modifiers.HasFlag(Keys.Alt) ||
            e.IsMetaKeyPressed != modifiers.HasFlag(Keys.Control))
            throw new Exception($"{edge} did not preserve the queued modifiers {modifiers}.");
    }
}
