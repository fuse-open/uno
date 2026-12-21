using Uno;
using Uno.Collections;
using Uno.IO;
using Uno.Text;
using Uno.Threading;
using Uno.Testing;

namespace BasicTest
{
    public class BasicTests
    {
        class Base
        {
            public virtual int Value() { return 1; }
        }

        class Derived : Base
        {
            public override int Value() { return 2; }
        }

        int _threadResult;

        void SetThreadResult()
        {
            _threadResult = 42;
        }

        [Test]
        public void Arrays()
        {
            var values = new int[] { 3, 5, 8 };
            var copy = new int[values.Length];
            Array.Copy(values, copy, values.Length);
            Assert.AreEqual(values, copy);
            Assert.AreEqual(1, Array.IndexOf(copy, 5));
        }

        [Test]
        public void StringsAndUtf8()
        {
            var value = "A\u00e9B";
            Assert.AreEqual("\u00e9", value.Substring(1, 1));
            Assert.AreEqual(value, Utf8.GetString(Utf8.GetBytes(value)));
        }

        [Test]
        public void Collections()
        {
            var list = new List<int>();
            list.Add(3);
            list.Add(5);
            Assert.AreEqual(2, list.Count);
            Assert.AreEqual(5, list[1]);

            var dictionary = new Dictionary<string, int>();
            dictionary.Add("answer", 42);
            Assert.AreEqual(42, dictionary["answer"]);
        }

        [Test]
        public void ExceptionsAndFinally()
        {
            bool finallyRan = false;
            try
            {
                throw new InvalidOperationException("expected");
            }
            catch (InvalidOperationException e)
            {
                Assert.AreEqual("expected", e.Message);
            }
            finally
            {
                finallyRan = true;
            }

            Assert.IsTrue(finallyRan);
        }

        [Test]
        public void VirtualDispatch()
        {
            Base value = new Derived();
            Assert.AreEqual(2, value.Value());
        }

        [Test]
        public void Delegates()
        {
            int total = 0;
            Action<int> add = x => total += x;
            add(2);
            add(3);
            Assert.AreEqual(5, total);
        }

        [Test]
        public void MemoryStreamRoundTrip()
        {
            using (var stream = new MemoryStream())
            {
                stream.Write(new byte[] { 1, 2, 3 }, 0, 3);
                stream.Position = 0;
                var result = new byte[3];
                Assert.AreEqual(3, stream.Read(result, 0, result.Length));
                Assert.AreEqual(new byte[] { 1, 2, 3 }, result);
            }
        }

        [Test]
        [Ignore("Thread.Start does not create a thread on WebGL", "WEBGL")]
        public void ThreadJoin()
        {
            var thread = new Thread(SetThreadResult);
            thread.Start();
            thread.Join();
            Assert.AreEqual(42, _threadResult);
        }
    }
}
