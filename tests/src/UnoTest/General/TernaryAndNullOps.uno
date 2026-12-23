using Uno;
using Uno.Testing;

namespace UnoTest.General
{
    public class TernaryOps
    {
        class Foo
        {
        }

        class FooWrapper
        {
            Foo _foo;

            public Foo Foo
            {
                get { return _foo ?? (Foo = new Foo()); }
                set { _foo = value; }
            }

            public Foo FooSimple
            {
                get { return _foo ?? (_foo = new Foo()); }
                set { _foo = value; }
            }
        }

        [Test]
        public void Run()
        {
            float x = 1.0f;
            float s = x != 0.0f ? Math.Sin(x) / x : 1.0f;

            int a = 5, b = 10, c = 3, d = 2, e = 7;

            int min = a < b ? a : b;
            Assert.IsTrue(min ==a);

            int lol = a == 3 ? b : c == 3 ? d : e;
            Assert.IsTrue(lol == d);

            var cam = ObjectThingie.Current ?? ObjectThingie.Default;
            Assert.IsFalse(cam == ObjectThingie.Default);

            ObjectThingie cam2 = null;
            cam = cam2 ?? ObjectThingie.Current;
            Assert.IsTrue(cam == ObjectThingie.Current);

            var derp = "derp";
            Assert.IsTrue((true ? derp : null) == derp);
            Assert.IsTrue((false ? null : derp) == derp);
            Assert.IsTrue((null ?? derp) == derp);
            Assert.IsTrue((derp ?? null) == derp);

            Assert.IsTrue(new FooWrapper().Foo != null);
            Assert.IsTrue(new FooWrapper().FooSimple != null);

            // This is not allowed
            //Assert.IsTrue(new FooWrapper() == new Foo());
        }

        interface IBar
        {
        }

        class Bar : Foo, IBar
        {
        }

        struct Meters
        {
            public float Value;

            public static implicit operator Meters(float value)
            {
                return new Meters { Value = value };
            }
        }

        static object IntOrDouble(bool c, int a, double b) { return c ? a : b; }
        static object FloatOrDouble(bool c, float a, double b) { return c ? a : b; }
        static object ByteOrShort(bool c, byte a, short b) { return c ? a : b; }
        static object LiteralOrDouble(bool c, double b) { return c ? 1 : b; }
        static object LiteralOrLong(bool c, long b) { return c ? 1 : b; }
        static object LiteralOrUInt(bool c, uint b) { return c ? 1 : b; }
        static object IntOrObject(bool c, int a, object b) { return c ? a : b; }
        static Meters FloatOrMeters(bool c, float a, Meters b) { return c ? a : b; }
        static Foo DerivedOrBase(bool c, Bar a, Foo b) { return c ? a : b; }
        static IBar ClassOrInterface(bool c, Bar a, IBar b) { return c ? a : b; }
        static Func<int> MethodOrDelegate(bool c, Func<int> b) { return c ? One : b; }
        static Func<int> LambdaOrDelegate(bool c, Func<int> b) { return c ? () => 1 : b; }

        static int One()
        {
            return 1;
        }

        [Test]
        public void FirstOperandIsConverted()
        {
            // The casts from object fail when the result has another type
            Assert.AreEqual(1.0, (double)IntOrDouble(true, 1, 0.5));
            Assert.AreEqual(0.5, (double)IntOrDouble(false, 1, 0.5));
            Assert.AreEqual(1.5, (double)FloatOrDouble(true, 1.5f, 0.5));
            Assert.AreEqual(0.5, (double)FloatOrDouble(false, 1.5f, 0.5));
            Assert.AreEqual(1, (short)ByteOrShort(true, 1, 1000));
            Assert.AreEqual(1000, (short)ByteOrShort(false, 1, 1000));
            Assert.AreEqual(1.0, (double)LiteralOrDouble(true, 0.5));
            Assert.AreEqual(0.5, (double)LiteralOrDouble(false, 0.5));
            Assert.AreEqual(1, (long)LiteralOrLong(true, 10000000000));
            Assert.AreEqual(10000000000, (long)LiteralOrLong(false, 10000000000));
            Assert.AreEqual(1, (uint)LiteralOrUInt(true, 2));
            Assert.AreEqual(2, (uint)LiteralOrUInt(false, 2));
            Assert.AreEqual(1, (int)IntOrObject(true, 1, "b"));
            Assert.AreEqual("b", (string)IntOrObject(false, 1, "b"));

            Assert.AreEqual(1.5f, FloatOrMeters(true, 1.5f, 2.5f).Value);
            Assert.AreEqual(2.5f, FloatOrMeters(false, 1.5f, 2.5f).Value);

            var a = new Bar();
            var b = new Bar();
            Assert.IsTrue(DerivedOrBase(true, a, b) == a);
            Assert.IsTrue(DerivedOrBase(false, a, b) == b);
            Assert.IsTrue(ClassOrInterface(true, a, b) == a);
            Assert.IsTrue(ClassOrInterface(false, a, b) == b);

            Assert.AreEqual(1, MethodOrDelegate(true, () => 2)());
            Assert.AreEqual(2, MethodOrDelegate(false, () => 2)());
            Assert.AreEqual(1, LambdaOrDelegate(true, () => 2)());
            Assert.AreEqual(2, LambdaOrDelegate(false, () => 2)());
        }

        [Test]
        public void SecondOperandIsConverted()
        {
            var yes = true;
            var no = false;
            object o = yes ? 0.5 : 1;
            Assert.AreEqual(0.5, (double)o);
            o = no ? 0.5 : 1;
            Assert.AreEqual(1.0, (double)o);
        }

        class ObjectThingie
        {
            static ObjectThingie current;
            public static ObjectThingie Current
            {
                get
                {
                    return current;
                }
                set
                {
                    current = value;
                }
            }
            public static ObjectThingie Default
            {
                get
                {
                    return new ObjectThingie();
                }
            }

            // This is not allowed
            /*
            public string Foo
            {
                get; set {}
            }
            */

            // This is not allowed
            /*
            public string Bar
            {
                get {} set;
            }
            */
        }
    }
}
