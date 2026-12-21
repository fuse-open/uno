namespace Uno.Platform.Internal
{
    // Compatibility facade for .NET callers that have not moved to WindowBackend.
    public extern(DOTNET) static class DotNetApplication
    {
        [Obsolete("Use Uno.Platform.WindowBackend.StartApp")]
        public static void Start() { Uno.Platform.WindowBackend.StartApp(); }

        [Obsolete("Use Uno.Platform.WindowBackend.EnterForeground")]
        public static void EnterForeground() { Uno.Platform.WindowBackend.EnterForeground(); }
        [Obsolete("Use Uno.Platform.WindowBackend.EnterInteractive")]
        public static void EnterInteractive() { Uno.Platform.WindowBackend.EnterInteractive(); }
        [Obsolete("Use Uno.Platform.WindowBackend.ExitInteractive")]
        public static void ExitInteractive() { Uno.Platform.WindowBackend.ExitInteractive(); }
        [Obsolete("Use Uno.Platform.WindowBackend.EnterBackground")]
        public static void EnterBackground() { Uno.Platform.WindowBackend.EnterBackground(); }

        [Obsolete("Use Uno.Platform.WindowBackend.Terminate")]
        public static void Terminate() { Uno.Platform.WindowBackend.Terminate(); }

        [Obsolete("Use Uno.Platform.WindowBackend.OnReceivedLowMemoryWarning")]
        public static void OnReceivedLowMemoryWarning() { Uno.Platform.WindowBackend.OnReceivedLowMemoryWarning(); }
    }
}
