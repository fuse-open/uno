using Uno;
using Uno.Threading;
using Uno.Testing;

namespace ThreadingTests
{
    public class PromiseLeakTests
    {
        class Holder
        {
            public int Work() { return 42; }
            public void OnValue(int value) { }
            public void OnError(Exception reason) { }
        }

        [Test]
        [Ignore("Synchronization primitives are not implemented on WebGL", "WEBGL")]
        public void RunFreesItsFunctionAndFuture()
        {
            var holder = new WeakReference<Holder>(null);
            var future = new WeakReference<Future<int>>(null);
            RunAndWait(holder, future);

            if defined(CPLUSPLUS)
            {
                Assert.IsTrue(IsFreed(holder));
                Assert.IsTrue(IsFreed(future));
            }
        }

        static void RunAndWait(WeakReference<Holder> holder, WeakReference<Future<int>> future)
        {
            if defined(CPLUSPLUS)
                extern "::uAutoReleasePool __pool";
            var h = new Holder();
            var f = Promise<int>.Run(h.Work);
            f.Wait();
            holder.SetTarget(h);
            future.SetTarget(f);
        }

        [Test]
        [Ignore("Synchronization primitives are not implemented on WebGL", "WEBGL")]
        public void ResolvedFreesTheRejectCallbacks()
        {
            var promise = new Promise<int>();
            var holder = new WeakReference<Holder>(null);
            Subscribe(promise, holder);
            Resolve(promise);

            if defined(CPLUSPLUS)
                Assert.IsTrue(IsFreed(holder));
        }

        [Test]
        [Ignore("Synchronization primitives are not implemented on WebGL", "WEBGL")]
        public void RejectedFreesTheResolveCallbacks()
        {
            var promise = new Promise<int>();
            var holder = new WeakReference<Holder>(null);
            Subscribe(promise, holder);
            Reject(promise);

            if defined(CPLUSPLUS)
                Assert.IsTrue(IsFreed(holder));
        }

        static void Subscribe(Promise<int> promise, WeakReference<Holder> holder)
        {
            if defined(CPLUSPLUS)
                extern "::uAutoReleasePool __pool";
            var h = new Holder();
            promise.Then(h.OnValue, h.OnError);
            holder.SetTarget(h);
        }

        static void Resolve(Promise<int> promise)
        {
            if defined(CPLUSPLUS)
                extern "::uAutoReleasePool __pool";
            promise.Resolve(1);
        }

        static void Reject(Promise<int> promise)
        {
            if defined(CPLUSPLUS)
                extern "::uAutoReleasePool __pool";
            promise.Reject(new Exception("Rejected"));
        }

        static bool IsFreed<T>(WeakReference<T> weak) where T : class
        {
            for (var i = 0; i < 300; i++)
            {
                if (!IsAlive(weak))
                    return true;
                Thread.Sleep(10);
            }
            return false;
        }

        static bool IsAlive<T>(WeakReference<T> weak) where T : class
        {
            if defined(CPLUSPLUS)
                extern "::uAutoReleasePool __pool";
            T target;
            return weak.TryGetTarget(out target);
        }
    }
}
