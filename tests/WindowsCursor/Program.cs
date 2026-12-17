using System;
using System.Collections.Generic;
using System.Linq;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using Uno.AppLoader;
using Uno.AppLoader.WinForms;
using Uno.Platform;

static class Program
{
    [DllImport("user32.dll")]
    static extern int ShowCursor(bool bShow);

    static int GetCursorShowCount()
    {
        ShowCursor(true);
        return ShowCursor(false);
    }

    static void RestoreCursorShowCount(int target)
    {
        var current = GetCursorShowCount();
        while (current < target)
            current = ShowCursor(true);
        while (current > target)
            current = ShowCursor(false);
    }

    sealed class TestApp : Uno.Application
    {
    }

    [STAThread]
    static void Main()
    {
        Environment.SetEnvironmentVariable("UNO_WINDOW_HIDDEN", "1");

        // 1. Verify all PointerCursor mappings (standard resize cursors, never Cursors.Pan*).
        var panCursors = new HashSet<Cursor>
        {
            Cursors.PanEast,
            Cursors.PanNE,
            Cursors.PanNorth,
            Cursors.PanNW,
            Cursors.PanSE,
            Cursors.PanSouth,
            Cursors.PanSW,
            Cursors.PanWest,
        };

        var expectedMappings = new Dictionary<PointerCursor, Cursor>
        {
            [PointerCursor.None] = null,
            [PointerCursor.Default] = Cursors.Default,
            [PointerCursor.Crosshair] = Cursors.Cross,
            [PointerCursor.Pointer] = Cursors.Hand,
            [PointerCursor.Help] = Cursors.Help,
            [PointerCursor.Move] = Cursors.SizeAll,
            [PointerCursor.Wait] = Cursors.WaitCursor,
            [PointerCursor.Progress] = Cursors.AppStarting,
            [PointerCursor.ResizeNorth] = Cursors.SizeNS,
            [PointerCursor.ResizeSouth] = Cursors.SizeNS,
            [PointerCursor.ResizeEast] = Cursors.SizeWE,
            [PointerCursor.ResizeWest] = Cursors.SizeWE,
            [PointerCursor.ResizeNorthEast] = Cursors.SizeNESW,
            [PointerCursor.ResizeSouthWest] = Cursors.SizeNESW,
            [PointerCursor.ResizeNorthWest] = Cursors.SizeNWSE,
            [PointerCursor.ResizeSouthEast] = Cursors.SizeNWSE,
            [PointerCursor.IBeam] = Cursors.IBeam,
        };

        foreach (PointerCursor value in Enum.GetValues(typeof(PointerCursor)))
        {
            Check(expectedMappings.ContainsKey(value), $"Missing test expectation for PointerCursor.{value}.");
            var actual = WinFormsHelper.TryGetCursor(value);
            var expected = expectedMappings[value];
            Check(actual == expected, $"TryGetCursor({value}) returned {actual}, expected {expected}.");
            if (actual != null)
                Check(!panCursors.Contains(actual), $"TryGetCursor({value}) must not return a Cursors.Pan* cursor ({actual}).");
        }

        // 2. Verify balanced Cursor.Hide()/Cursor.Show() refcounting and cleanup on dispose.
        var initialShowCount = GetCursorShowCount();
        try
        {
            TestApp app = null;
            using (var form = new MainForm(() => app = new TestApp()))
            {
                Check(app != null, "MainForm did not invoke initializeApp.");
                Check(!form.Visible, "UNO_WINDOW_HIDDEN=1 must keep MainForm hidden.");

                var glControl = form.Controls.OfType<UnoGLControl>().SingleOrDefault();
                Check(glControl != null, "MainForm did not create an UnoGLControl child.");

                var window = app.Window;
                Check(window.PointerCursor == PointerCursor.Default, "Initial PointerCursor should be Default.");

                // Setting visible cursors without hiding must keep ShowCursor count unchanged.
                window.PointerCursor = PointerCursor.ResizeEast;
                Check(glControl.Cursor == Cursors.SizeWE, $"Expected SizeWE cursor on control, got {glControl.Cursor}.");
                Check(GetCursorShowCount() == initialShowCount, "Setting a visible cursor must not change ShowCursor count.");

                window.PointerCursor = PointerCursor.ResizeNorth;
                Check(glControl.Cursor == Cursors.SizeNS, $"Expected SizeNS cursor on control, got {glControl.Cursor}.");
                Check(GetCursorShowCount() == initialShowCount, "Changing visible cursors must not change ShowCursor count.");

                // Hiding repeatedly must decrement ShowCursor count at most once.
                window.PointerCursor = PointerCursor.None;
                Check(window.PointerCursor == PointerCursor.None, "PointerCursor did not update to None.");
                Check(
                    GetCursorShowCount() == initialShowCount - 1,
                    $"First PointerCursor.None should decrement ShowCursor count by 1 (expected {initialShowCount - 1}, got {GetCursorShowCount()}).");

                window.PointerCursor = PointerCursor.None;
                window.PointerCursor = PointerCursor.None;
                Check(
                    GetCursorShowCount() == initialShowCount - 1,
                    $"Repeated PointerCursor.None must not double-hide cursor (expected {initialShowCount - 1}, got {GetCursorShowCount()}).");

                // Transitioning back to Default must call Cursor.Show() and restore count cleanly.
                window.PointerCursor = PointerCursor.Default;
                Check(glControl.Cursor == Cursors.Default, $"Expected Default cursor on control, got {glControl.Cursor}.");
                Check(
                    GetCursorShowCount() == initialShowCount,
                    $"Transitioning PointerCursor.None -> Default must restore ShowCursor count (expected {initialShowCount}, got {GetCursorShowCount()}).");

                // Another visible transition must not double-show.
                window.PointerCursor = PointerCursor.IBeam;
                Check(glControl.Cursor == Cursors.IBeam, $"Expected IBeam cursor on control, got {glControl.Cursor}.");
                Check(
                    GetCursorShowCount() == initialShowCount,
                    $"Visible cursor after restore must not increment ShowCursor count (expected {initialShowCount}, got {GetCursorShowCount()}).");

                // Hide again right before disposing MainForm: dispose must restore cursor visibility.
                window.PointerCursor = PointerCursor.None;
                Check(GetCursorShowCount() == initialShowCount - 1, "Expected hidden cursor before dispose.");
            }

            Check(
                GetCursorShowCount() == initialShowCount,
                $"Disposing MainForm/UnoGLControl while PointerCursor.None is active must restore cursor visibility (expected {initialShowCount}, got {GetCursorShowCount()}).");

            // Standalone WinFormsPlatformWindow(null) must also balance None -> Default without NRE.
            var headlessWindow = new WinFormsPlatformWindow(null);
            headlessWindow.SetPointerCursor(PointerCursor.None);
            Check(GetCursorShowCount() == initialShowCount - 1, "Headless SetPointerCursor(None) should hide once.");
            headlessWindow.SetPointerCursor(PointerCursor.Default);
            Check(GetCursorShowCount() == initialShowCount, "Headless SetPointerCursor(Default) should restore visibility.");
        }
        finally
        {
            RestoreCursorShowCount(initialShowCount);
        }

        Console.WriteLine("WindowsCursor tests passed.");
    }

    static void Check(bool condition, string message)
    {
        if (!condition)
            throw new Exception(message);
    }
}
