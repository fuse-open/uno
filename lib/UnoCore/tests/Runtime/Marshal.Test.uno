using Uno;
using Uno.Runtime.InteropServices;
using Uno.Testing;

namespace Uno.Runtime.InteropServices.Test
{
    public class MarshalTest
    {
        [Test]
        public void CopyIntoOffset()
        {
            var source = new byte[] { 10, 20, 30, 40 };
            var destination = new byte[] { 1, 2, 3, 4, 5, 6 };
            var pin = GCHandle.Alloc(source, GCHandleType.Pinned);
            try
            {
                Marshal.Copy(pin.AddrOfPinnedObject(), destination, 1, 4);
            }
            finally
            {
                pin.Free();
            }

            Assert.AreEqual((byte)1, destination[0]);
            Assert.AreEqual((byte)10, destination[1]);
            Assert.AreEqual((byte)20, destination[2]);
            Assert.AreEqual((byte)30, destination[3]);
            Assert.AreEqual((byte)40, destination[4]);
            Assert.AreEqual((byte)6, destination[5]);
        }

        [Test]
        public void CopyZeroBytes()
        {
            if defined(CPLUSPLUS)
            {
                var destination = new byte[] { 1, 2 };
                Marshal.Copy(IntPtr.Zero, destination, 2, 0);
                Assert.AreEqual((byte)1, destination[0]);
                Assert.AreEqual((byte)2, destination[1]);
            }
        }

        [Test]
        public void CopyRejectsInvalidRange()
        {
            if defined(CPLUSPLUS)
                Assert.Throws<ArgumentOutOfRangeException>(() =>
                    Marshal.Copy(IntPtr.Zero, new byte[2], 1, 2));
        }
    }
}
