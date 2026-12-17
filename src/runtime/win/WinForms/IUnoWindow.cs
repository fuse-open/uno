namespace Uno.AppLoader.WinForms
{
    public interface IUnoWindow
    {
        void Close();
        void SetClientSize(int width, int height);
        string Title { get; set; }
        bool IsFullscreen { get; set; }
        bool ExtendContentIntoTitleBar { get; set; }
        bool IsMaximized { get; }
        void Minimize();
        void Maximize();
        void Restore();
        void ToggleMaximize();
        void BeginMove();
        void ShowSystemMenu(int x, int y);
    }
}