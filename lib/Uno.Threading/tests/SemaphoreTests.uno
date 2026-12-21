using Uno;
using Uno.Collections;
using Uno.Threading;
using Uno.Testing;

namespace ThreadingTests
{
    public class SemaphoreTests
    {
        [Test]
        [Ignore("Synchronization primitives are not implemented on WebGL", "WEBGL")]
        public void Construct()
        {
            var sem = new Semaphore(0, 1);
            var sem2 = new Semaphore(10, 10);

            Assert.Throws<ArgumentOutOfRangeException>(() => new Semaphore(-1, 1));
            Assert.Throws<ArgumentOutOfRangeException>(() => new Semaphore(0, 0));
            Assert.Throws<ArgumentException>(() => new Semaphore(11, 10));
        }

        Semaphore _sem;
        ConcurrentQueue<string> _events;

        void SemaphoreEvent(string evt)
        {
            _events.Enqueue(Thread.CurrentThread.Name + ": " + evt);
        }

        void SemaphoreTester()
        {
            SemaphoreEvent("waiting");
            if (!_sem.WaitOne(100000))
                SemaphoreEvent("failed to get semaphore");
            else
            {
                try
                {
                    SemaphoreEvent("got semaphore");
                    Thread.Sleep(1000); // keep the permit long enough for another thread to wait
                    SemaphoreEvent("releasing semaphore");
                }
                finally
                {
                    _sem.Release();
                }
            }
        }

        public static T[] ToArray<T>(ConcurrentQueue<T> queue)
        {
            var list = new List<T>();

            T tmp;
            while (queue.TryDequeue(out tmp))
                list.Add(tmp);

            return list.ToArray();
        }

        [Test]
        [Ignore("Synchronization primitives are not implemented on WebGL", "WEBGL")]
        public void SemaphoreOrdering()
        {
            _sem = new Semaphore(2, 2);
            _events = new ConcurrentQueue<string>();

            var threads = new List<Thread>();
            for (int i = 0; i < 3; ++i)
            {
                var thread = new Thread(SemaphoreTester);
                thread.Name = "thread" + i;
                thread.Start();
                Thread.Sleep(250); // stagger starts to make contention likely
                threads.Add(thread);
            }

            foreach (var thread in threads)
                thread.Join();

            var events = ToArray(_events);
            Assert.AreEqual(9, events.Length);

            for (int i = 0; i < 3; ++i)
            {
                var prefix = "thread" + i + ": ";
                var waiting = Array.IndexOf(events, prefix + "waiting");
                var acquired = Array.IndexOf(events, prefix + "got semaphore");
                var releasing = Array.IndexOf(events, prefix + "releasing semaphore");
                Assert.IsTrue(waiting >= 0 && waiting < acquired && acquired < releasing);
            }
        }

        [Test]
        [Ignore("Synchronization primitives are not implemented on WebGL", "WEBGL")]
        public void WaitOneTimeout()
        {
            var sem = new Semaphore(0, 1);

            var start = Uno.Diagnostics.Clock.GetSeconds();
            var ret = sem.WaitOne(1000);
            var stop = Uno.Diagnostics.Clock.GetSeconds();

            Assert.AreEqual(false, ret);
            Assert.AreEqual(1000.0, (stop - start) * 1000, 400.0); // valid range is 600.0 through 1400.0
        }

        [Test]
        [Ignore("Synchronization primitives are not implemented on WebGL", "WEBGL")]
        public void Release()
        {
            var sem = new Semaphore(0, 2);
            Assert.AreEqual(0, sem.Release());
            Assert.AreEqual(1, sem.Release());

            var sem2 = new Semaphore(0, 2);
            Assert.Throws<Exception>(() => sem2.Release(3));
        }
    }
}
