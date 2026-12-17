namespace Uno.Platform
{
    extern(DOTNET)
    public partial class WindowBackend
    {
        public static void SetInstance(WindowBackend instance)
        {
            Instance = instance;
        }
    }
}
