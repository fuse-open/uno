namespace Uno.Graphics.Utils.ImageSharp
{
    sealed class GlyphPixels
    {
        public float AdvanceX { get; set; }
        public float AdvanceY { get; set; }
        public float BearingX { get; set; }
        public float BearingY { get; set; }
        public int Width { get; set; }
        public int Height { get; set; }
        public byte[] Bitmap { get; set; }

        public GlyphPixels()
        {
            Bitmap = new byte[0];
        }
    }
}
