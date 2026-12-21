namespace Uno.Platform2.Internal
{
    [Obsolete("Please use Uno.Platform.WindowBackend instead")]
    public extern(DOTNET) static class Application
    {
        public static void Start() { Uno.Platform.WindowBackend.StartApp(); }

        public static void EnterForeground() { Uno.Platform.WindowBackend.EnterForeground(); }
        public static void EnterInteractive() { Uno.Platform.WindowBackend.EnterInteractive(); }
        public static void ExitInteractive() { Uno.Platform.WindowBackend.ExitInteractive(); }
        public static void EnterBackground() { Uno.Platform.WindowBackend.EnterBackground(); }

        public static void Terminate() { Uno.Platform.WindowBackend.Terminate(); }

        public static void OnReceivedLowMemoryWarning() { Uno.Platform.WindowBackend.OnReceivedLowMemoryWarning(); }
    }
}
