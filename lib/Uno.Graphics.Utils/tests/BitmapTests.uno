using Uno;
using Uno.Graphics;
using Uno.Graphics.Utils;
using Uno.Testing;

namespace Uno.Graphics.Utils.Test
{
    public class BitmapTests
    {
        [Test]
        public void LoadsRgbPng()
        {
            var bitmap = Bitmap.Load(import("TestData/rgb.png").ReadAllBytes());
            Assert.AreEqual(int2(2, 2), bitmap.Size);
            if defined(CPLUSPLUS)
            {
                Assert.AreEqual(Format.RGB888, bitmap.Format);
                Assert.AreEqual(12, bitmap.Data.Length);
            }
            var rgba = bitmap.ToRGBA8888();
            Assert.AreEqual((byte)255, rgba.Data[0]);
            Assert.AreEqual((byte)0, rgba.Data[1]);
            Assert.AreEqual((byte)0, rgba.Data[2]);
            Assert.AreEqual((byte)255, rgba.Data[3]);
            Assert.AreEqual((byte)0, rgba.Data[4]);
            Assert.AreEqual((byte)255, rgba.Data[5]);
        }

        [Test]
        public void DownsamplesRgbWithoutChangingFormat()
        {
            var pixels = new byte[] {
                0, 20, 40, 40, 60, 80,
                80, 100, 120, 120, 140, 160
            };
            var result = new Bitmap(int2(2, 2), Format.RGB888, pixels).Downsample();
            Assert.AreEqual(Format.RGB888, result.Format);
            Assert.AreEqual(int2(1, 1), result.Size);
            Assert.AreEqual((byte)60, result.Data[0]);
            Assert.AreEqual((byte)80, result.Data[1]);
            Assert.AreEqual((byte)100, result.Data[2]);
        }

        [Test]
        public void ExpandsRgbForRgbaConsumers()
        {
            var source = new Bitmap(int2(1, 1), Format.RGB888,
                new byte[] { 12, 34, 56 });
            var rgba = source.ToRGBA8888();
            Assert.AreEqual(Format.RGBA8888, rgba.Format);
            Assert.AreEqual((byte)12, rgba.Data[0]);
            Assert.AreEqual((byte)34, rgba.Data[1]);
            Assert.AreEqual((byte)56, rgba.Data[2]);
            Assert.AreEqual((byte)255, rgba.Data[3]);
        }

        [Test]
        public void EncodesRgbPng()
        {
            var pixels = new byte[] { 12, 34, 56 };
            var encoded = ImageCodec.Encode(pixels, 1, 1, Format.RGB888, "png");
            var decoded = Bitmap.Load(encoded).ToRGBA8888();
            Assert.AreEqual((byte)12, decoded.Data[0]);
            Assert.AreEqual((byte)34, decoded.Data[1]);
            Assert.AreEqual((byte)56, decoded.Data[2]);
        }
    }
}
