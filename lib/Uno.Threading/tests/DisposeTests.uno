using Uno;
using Uno.Threading;
using Uno.Testing;

namespace ThreadingTests
{
    public class DisposeTests
    {
        [Test]
        [Ignore("Synchronization primitives are not implemented on WebGL", "WEBGL")]
        public void EventWaitHandleDisposeTwice()
        {
            var e = new ManualResetEvent(false);
            e.Set();
            Assert.IsTrue(e.WaitOne(0));
            e.Dispose();
            e.Dispose();
        }

        [Test]
        [Ignore("Synchronization primitives are not implemented on WebGL", "WEBGL")]
        public void SemaphoreDisposeTwice()
        {
            var s = new Semaphore(1, 1);
            Assert.IsTrue(s.WaitOne(0));
            s.Release();
            s.Dispose();
            s.Dispose();
        }

        [Test]
        [Ignore("Synchronization primitives are not implemented on WebGL", "WEBGL")]
        public void MutexDisposeTwice()
        {
            var m = new Mutex();
            Assert.IsTrue(m.WaitOne(0));
            m.ReleaseMutex();
            m.Dispose();
            m.Dispose();
        }

        [Test]
        [Ignore("Synchronization primitives are not implemented on WebGL", "WEBGL")]
        public void UndisposedHandlesCanBeDropped()
        {
            for (int i = 0; i < 100; i++)
                MakeAndDrop();
        }

        static void MakeAndDrop()
        {
            if defined(CPLUSPLUS)
                extern "::uAutoReleasePool __pool";
            var e = new AutoResetEvent(true);
            e.WaitOne(0);
            var s = new Semaphore(0, 1);
            s.Release();
            var m = new Mutex();
            m.WaitOne(0);
            m.ReleaseMutex();
        }
    }
}
