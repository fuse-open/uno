using Uno.Compiler.ExportTargetInterop;

namespace Uno.Platform
{
    public extern(!MOBILE) sealed class Window : OSFrame
    {
        internal WindowBackend Backend = WindowBackend.Instance;

        internal Window() : base()
        {
            Uno.Platform.Displays.MainDisplay.Tick += OnTick;
            Uno.Platform.CoreApp.EnteringInteractive += OnGotFocus;
            Uno.Platform.CoreApp.ExitedInteractive += OnLostFocus;
        }

        public void Close()
        {
            Backend.Close();
        }

        public string Title
        {
            get { return Backend.GetTitle(); }
            set { Backend.SetTitle(value); }
        }

        public PointerCursor PointerCursor
        {
            get { return Backend.GetPointerCursor(); }
            set { Backend.SetPointerCursor(value); }
        }

        public int2 ClientSize
        {
            get { return Backend.GetClientSize(); }
            set { Backend.SetClientSize(value); }
        }

        public bool Fullscreen
        {
            get { return Backend.GetFullscreen(); }
            set { Backend.SetFullscreen(value); }
        }

        public bool ExtendContentIntoTitleBar
        {
            get { return Backend.GetExtendContentIntoTitleBar(); }
            set { Backend.SetExtendContentIntoTitleBar(value); }
        }

        public bool IsMaximized
        {
            get { return Backend.GetIsMaximized(); }
        }

        public void Minimize()
        {
            Backend.Minimize();
        }

        public void Maximize()
        {
            Backend.Maximize();
        }

        public void Restore()
        {
            Backend.Restore();
        }

        public void ToggleMaximize()
        {
            Backend.ToggleMaximize();
        }

        public void BeginMove()
        {
            Backend.BeginMove();
        }

        public void ShowSystemMenu(int2 clientPosition)
        {
            Backend.ShowSystemMenu(clientPosition);
        }

        [Obsolete("Deprecated: Please use Uno.Platform.EventSources.TextSource.IsTextInputActive")]
        public bool IsTextInputActive
        {
            get { return Backend.IsTextInputActive(); }
        }
        [Obsolete("Deprecated: Please use Uno.Platform.EventSources.TextSource.TextInput")]
        public event EventHandler<TextInputEventArgs> TextInput;
        [Obsolete("Deprecated: Invalid on desktop")]
        public event EventHandler KeyboardResized;

        [Obsolete("Deprecated: Please use Uno.Platform.HardwareKeys.KeyDown")]
        public event EventHandler<KeyEventArgs> KeyPressed
        {
            add { Uno.Platform.EventSources.HardwareKeys.KeyDown += value; }
            remove { Uno.Platform.EventSources.HardwareKeys.KeyDown -= value; }
        }

        [Obsolete("Deprecated: Please use Uno.Platform.HardwareKeys.KeyUp")]
        public event EventHandler<KeyEventArgs> KeyReleased
        {
            add { Uno.Platform.EventSources.HardwareKeys.KeyUp += value; }
            remove { Uno.Platform.EventSources.HardwareKeys.KeyUp -= value; }
        }

        [Obsolete("Deprecated: Please use Uno.Platform.Displays.MainDisplay.Tick")]
        public event EventHandler Updating;
        void OnTick(object sender, Uno.Platform.TimerEventArgs args)
        {
            var handler = Updating;
            if (handler!=null)
                handler(sender, EventArgs.Empty);
        }

        [Obsolete("Deprecated: Please use Uno.Platform.CoreApp.EnteringInteractive")]
        public event EventHandler GotFocus;
        void OnGotFocus(Uno.Platform.ApplicationState newState)
        {
            var handler = GotFocus;
            if (handler!=null)
                handler(null, EventArgs.Empty);
        }
        [Obsolete("Deprecated: Please use Uno.Platform.CoreApp.ExitedInteractive")]
        public event EventHandler LostFocus;
        void OnLostFocus(Uno.Platform.ApplicationState newState)
        {
            var handler = LostFocus;
            if (handler!=null)
                handler(null, EventArgs.Empty);
        }
    }
}
