namespace Uno.Platform
{
    extern(DOTNET)
    public partial class GraphicsContextBackend
    {
        public static void SetInstance(GraphicsContextBackend instance)
        {
            Instance = instance;
        }
    }
}
