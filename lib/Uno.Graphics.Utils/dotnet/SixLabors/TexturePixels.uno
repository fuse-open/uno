namespace Uno.Graphics.Utils.ImageSharp
{
    sealed class TexturePixels
    {
        public int Width { get; private set; }
        public int Height { get; private set; }
        public byte[] Data { get; private set; }

        public TexturePixels(int width, int height, byte[] data)
        {
            Width = width;
            Height = height;
            Data = data;
        }
    }
}
