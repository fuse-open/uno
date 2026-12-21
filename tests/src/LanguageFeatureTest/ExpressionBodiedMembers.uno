using Uno.Testing;

namespace LanguageFeatureTest
{
    public class ExpressionBodiedMembers
    {
        class Counter
        {
            int _value;

            public Counter(int value)
            {
                _value = value;
            }

            public int Value => _value;
            public int Next => ++_value;
            public static int Zero => 0;

            public int Add(int amount) => _value + amount;
            public T Identity<T>(T value) => value;
            public void Increment() => AddOne();

            void AddOne()
            {
                _value++;
            }
        }

        class Base
        {
            public virtual int Value => 1;
            public virtual int Twice() => Value * 2;
        }

        class Derived : Base
        {
            public sealed override int Value => 3;
            public override int Twice() => Value * 2;
        }

        [Test]
        public void MethodsAndProperties()
        {
            var counter = new Counter(4);
            Assert.AreEqual(4, counter.Value);
            Assert.AreEqual(7, counter.Add(3));
            Assert.AreEqual("uno", counter.Identity<string>("uno"));
            Assert.AreEqual(0, Counter.Zero);

            counter.Increment();
            Assert.AreEqual(5, counter.Value);
            Assert.AreEqual(6, counter.Next);
            Assert.AreEqual(6, counter.Value);

            Base derived = new Derived();
            Assert.AreEqual(3, derived.Value);
            Assert.AreEqual(6, derived.Twice());
        }
    }
}
