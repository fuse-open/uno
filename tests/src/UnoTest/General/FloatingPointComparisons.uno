using Uno;
using Uno.Testing;

namespace UnoTest.General
{
    // Every comparison with NaN is false, except !=. So the opposite of a < b is not a >= b.
    public class FloatingPointComparisons
    {
        static readonly bool yes = true;
        static readonly bool no = false;

        [Test]
        public void Value()
        {
            Check(Value, Value);
        }

        [Test]
        public void If()
        {
            Check(If, If);
        }

        [Test]
        public void While()
        {
            Check(While, While);
        }

        [Test]
        public void For()
        {
            Check(For, For);
        }

        [Test]
        public void Conditional()
        {
            Check(Conditional, Conditional);
        }

        [Test]
        public void AndLeft()
        {
            Check(AndLeft, AndLeft);
        }

        [Test]
        public void AndRight()
        {
            Check(AndRight, AndRight);
        }

        [Test]
        public void AndValue()
        {
            Check(AndValue, AndValue);
        }

        [Test]
        public void OrLeft()
        {
            Check(OrLeft, OrLeft);
        }

        [Test]
        public void OrRight()
        {
            Check(OrRight, OrRight);
        }

        [Test]
        public void OrValue()
        {
            Check(OrValue, OrValue);
        }

        static void Check(Func<float, float, string> f, Func<double, double, string> d)
        {
            const string less = " < <= !=, not > >= ==";
            const string greater = " > >= !=, not < <= ==";
            const string equal = " <= >= ==, not < > !=";
            const string nan = " !=, not < > <= >= ==";

            Assert.AreEqual(less, f(1, 2));
            Assert.AreEqual(greater, f(2, 1));
            Assert.AreEqual(equal, f(1, 1));
            Assert.AreEqual(nan, f(float.NaN, 1));
            Assert.AreEqual(nan, f(1, float.NaN));
            Assert.AreEqual(nan, f(float.NaN, float.NaN));

            Assert.AreEqual(less, d(1, 2));
            Assert.AreEqual(greater, d(2, 1));
            Assert.AreEqual(equal, d(1, 1));
            Assert.AreEqual(nan, d(double.NaN, 1));
            Assert.AreEqual(nan, d(1, double.NaN));
            Assert.AreEqual(nan, d(double.NaN, double.NaN));
        }

        static string Name(bool condition, string op)
        {
            return condition ? op : "";
        }

        static string Value(float a, float b)
        {
            var s = "";
            s += Name(a < b, " <"); s += Name(a > b, " >"); s += Name(a <= b, " <=");
            s += Name(a >= b, " >="); s += Name(a == b, " =="); s += Name(a != b, " !=");
            s += ", not";
            s += Name(!(a < b), " <"); s += Name(!(a > b), " >"); s += Name(!(a <= b), " <=");
            s += Name(!(a >= b), " >="); s += Name(!(a == b), " =="); s += Name(!(a != b), " !=");
            return s;
        }

        static string If(float a, float b)
        {
            var s = "";
            if (a < b) s += " <"; if (a > b) s += " >"; if (a <= b) s += " <=";
            if (a >= b) s += " >="; if (a == b) s += " =="; if (a != b) s += " !=";
            s += ", not";
            if (!(a < b)) s += " <"; if (!(a > b)) s += " >"; if (!(a <= b)) s += " <=";
            if (!(a >= b)) s += " >="; if (!(a == b)) s += " =="; if (!(a != b)) s += " !=";
            return s;
        }

        static string While(float a, float b)
        {
            var s = "";
            while (a < b) { s += " <"; break; } while (a > b) { s += " >"; break; } while (a <= b) { s += " <="; break; }
            while (a >= b) { s += " >="; break; } while (a == b) { s += " =="; break; } while (a != b) { s += " !="; break; }
            s += ", not";
            while (!(a < b)) { s += " <"; break; } while (!(a > b)) { s += " >"; break; } while (!(a <= b)) { s += " <="; break; }
            while (!(a >= b)) { s += " >="; break; } while (!(a == b)) { s += " =="; break; } while (!(a != b)) { s += " !="; break; }
            return s;
        }

        static string For(float a, float b)
        {
            var s = "";
            for (; a < b; ) { s += " <"; break; } for (; a > b; ) { s += " >"; break; } for (; a <= b; ) { s += " <="; break; }
            for (; a >= b; ) { s += " >="; break; } for (; a == b; ) { s += " =="; break; } for (; a != b; ) { s += " !="; break; }
            s += ", not";
            for (; !(a < b); ) { s += " <"; break; } for (; !(a > b); ) { s += " >"; break; } for (; !(a <= b); ) { s += " <="; break; }
            for (; !(a >= b); ) { s += " >="; break; } for (; !(a == b); ) { s += " =="; break; } for (; !(a != b); ) { s += " !="; break; }
            return s;
        }

        static string Conditional(float a, float b)
        {
            var s = "";
            s += a < b ? " <" : ""; s += a > b ? " >" : ""; s += a <= b ? " <=" : "";
            s += a >= b ? " >=" : ""; s += a == b ? " ==" : ""; s += a != b ? " !=" : "";
            s += ", not";
            s += !(a < b) ? " <" : ""; s += !(a > b) ? " >" : ""; s += !(a <= b) ? " <=" : "";
            s += !(a >= b) ? " >=" : ""; s += !(a == b) ? " ==" : ""; s += !(a != b) ? " !=" : "";
            return s;
        }

        static string AndLeft(float a, float b)
        {
            var s = "";
            if (a < b && yes) s += " <"; if (a > b && yes) s += " >"; if (a <= b && yes) s += " <=";
            if (a >= b && yes) s += " >="; if (a == b && yes) s += " =="; if (a != b && yes) s += " !=";
            s += ", not";
            if (!(a < b) && yes) s += " <"; if (!(a > b) && yes) s += " >"; if (!(a <= b) && yes) s += " <=";
            if (!(a >= b) && yes) s += " >="; if (!(a == b) && yes) s += " =="; if (!(a != b) && yes) s += " !=";
            return s;
        }

        static string AndRight(float a, float b)
        {
            var s = "";
            if (yes && a < b) s += " <"; if (yes && a > b) s += " >"; if (yes && a <= b) s += " <=";
            if (yes && a >= b) s += " >="; if (yes && a == b) s += " =="; if (yes && a != b) s += " !=";
            s += ", not";
            if (yes && !(a < b)) s += " <"; if (yes && !(a > b)) s += " >"; if (yes && !(a <= b)) s += " <=";
            if (yes && !(a >= b)) s += " >="; if (yes && !(a == b)) s += " =="; if (yes && !(a != b)) s += " !=";
            return s;
        }

        static string AndValue(float a, float b)
        {
            var s = "";
            s += Name(a < b && yes, " <"); s += Name(a > b && yes, " >"); s += Name(a <= b && yes, " <=");
            s += Name(a >= b && yes, " >="); s += Name(a == b && yes, " =="); s += Name(a != b && yes, " !=");
            s += ", not";
            s += Name(!(a < b) && yes, " <"); s += Name(!(a > b) && yes, " >"); s += Name(!(a <= b) && yes, " <=");
            s += Name(!(a >= b) && yes, " >="); s += Name(!(a == b) && yes, " =="); s += Name(!(a != b) && yes, " !=");
            return s;
        }

        static string OrLeft(float a, float b)
        {
            var s = "";
            if (a < b || no) s += " <"; if (a > b || no) s += " >"; if (a <= b || no) s += " <=";
            if (a >= b || no) s += " >="; if (a == b || no) s += " =="; if (a != b || no) s += " !=";
            s += ", not";
            if (!(a < b) || no) s += " <"; if (!(a > b) || no) s += " >"; if (!(a <= b) || no) s += " <=";
            if (!(a >= b) || no) s += " >="; if (!(a == b) || no) s += " =="; if (!(a != b) || no) s += " !=";
            return s;
        }

        static string OrRight(float a, float b)
        {
            var s = "";
            if (no || a < b) s += " <"; if (no || a > b) s += " >"; if (no || a <= b) s += " <=";
            if (no || a >= b) s += " >="; if (no || a == b) s += " =="; if (no || a != b) s += " !=";
            s += ", not";
            if (no || !(a < b)) s += " <"; if (no || !(a > b)) s += " >"; if (no || !(a <= b)) s += " <=";
            if (no || !(a >= b)) s += " >="; if (no || !(a == b)) s += " =="; if (no || !(a != b)) s += " !=";
            return s;
        }

        static string OrValue(float a, float b)
        {
            var s = "";
            s += Name(a < b || no, " <"); s += Name(a > b || no, " >"); s += Name(a <= b || no, " <=");
            s += Name(a >= b || no, " >="); s += Name(a == b || no, " =="); s += Name(a != b || no, " !=");
            s += ", not";
            s += Name(!(a < b) || no, " <"); s += Name(!(a > b) || no, " >"); s += Name(!(a <= b) || no, " <=");
            s += Name(!(a >= b) || no, " >="); s += Name(!(a == b) || no, " =="); s += Name(!(a != b) || no, " !=");
            return s;
        }

        static string Value(double a, double b)
        {
            var s = "";
            s += Name(a < b, " <"); s += Name(a > b, " >"); s += Name(a <= b, " <=");
            s += Name(a >= b, " >="); s += Name(a == b, " =="); s += Name(a != b, " !=");
            s += ", not";
            s += Name(!(a < b), " <"); s += Name(!(a > b), " >"); s += Name(!(a <= b), " <=");
            s += Name(!(a >= b), " >="); s += Name(!(a == b), " =="); s += Name(!(a != b), " !=");
            return s;
        }

        static string If(double a, double b)
        {
            var s = "";
            if (a < b) s += " <"; if (a > b) s += " >"; if (a <= b) s += " <=";
            if (a >= b) s += " >="; if (a == b) s += " =="; if (a != b) s += " !=";
            s += ", not";
            if (!(a < b)) s += " <"; if (!(a > b)) s += " >"; if (!(a <= b)) s += " <=";
            if (!(a >= b)) s += " >="; if (!(a == b)) s += " =="; if (!(a != b)) s += " !=";
            return s;
        }

        static string While(double a, double b)
        {
            var s = "";
            while (a < b) { s += " <"; break; } while (a > b) { s += " >"; break; } while (a <= b) { s += " <="; break; }
            while (a >= b) { s += " >="; break; } while (a == b) { s += " =="; break; } while (a != b) { s += " !="; break; }
            s += ", not";
            while (!(a < b)) { s += " <"; break; } while (!(a > b)) { s += " >"; break; } while (!(a <= b)) { s += " <="; break; }
            while (!(a >= b)) { s += " >="; break; } while (!(a == b)) { s += " =="; break; } while (!(a != b)) { s += " !="; break; }
            return s;
        }

        static string For(double a, double b)
        {
            var s = "";
            for (; a < b; ) { s += " <"; break; } for (; a > b; ) { s += " >"; break; } for (; a <= b; ) { s += " <="; break; }
            for (; a >= b; ) { s += " >="; break; } for (; a == b; ) { s += " =="; break; } for (; a != b; ) { s += " !="; break; }
            s += ", not";
            for (; !(a < b); ) { s += " <"; break; } for (; !(a > b); ) { s += " >"; break; } for (; !(a <= b); ) { s += " <="; break; }
            for (; !(a >= b); ) { s += " >="; break; } for (; !(a == b); ) { s += " =="; break; } for (; !(a != b); ) { s += " !="; break; }
            return s;
        }

        static string Conditional(double a, double b)
        {
            var s = "";
            s += a < b ? " <" : ""; s += a > b ? " >" : ""; s += a <= b ? " <=" : "";
            s += a >= b ? " >=" : ""; s += a == b ? " ==" : ""; s += a != b ? " !=" : "";
            s += ", not";
            s += !(a < b) ? " <" : ""; s += !(a > b) ? " >" : ""; s += !(a <= b) ? " <=" : "";
            s += !(a >= b) ? " >=" : ""; s += !(a == b) ? " ==" : ""; s += !(a != b) ? " !=" : "";
            return s;
        }

        static string AndLeft(double a, double b)
        {
            var s = "";
            if (a < b && yes) s += " <"; if (a > b && yes) s += " >"; if (a <= b && yes) s += " <=";
            if (a >= b && yes) s += " >="; if (a == b && yes) s += " =="; if (a != b && yes) s += " !=";
            s += ", not";
            if (!(a < b) && yes) s += " <"; if (!(a > b) && yes) s += " >"; if (!(a <= b) && yes) s += " <=";
            if (!(a >= b) && yes) s += " >="; if (!(a == b) && yes) s += " =="; if (!(a != b) && yes) s += " !=";
            return s;
        }

        static string AndRight(double a, double b)
        {
            var s = "";
            if (yes && a < b) s += " <"; if (yes && a > b) s += " >"; if (yes && a <= b) s += " <=";
            if (yes && a >= b) s += " >="; if (yes && a == b) s += " =="; if (yes && a != b) s += " !=";
            s += ", not";
            if (yes && !(a < b)) s += " <"; if (yes && !(a > b)) s += " >"; if (yes && !(a <= b)) s += " <=";
            if (yes && !(a >= b)) s += " >="; if (yes && !(a == b)) s += " =="; if (yes && !(a != b)) s += " !=";
            return s;
        }

        static string AndValue(double a, double b)
        {
            var s = "";
            s += Name(a < b && yes, " <"); s += Name(a > b && yes, " >"); s += Name(a <= b && yes, " <=");
            s += Name(a >= b && yes, " >="); s += Name(a == b && yes, " =="); s += Name(a != b && yes, " !=");
            s += ", not";
            s += Name(!(a < b) && yes, " <"); s += Name(!(a > b) && yes, " >"); s += Name(!(a <= b) && yes, " <=");
            s += Name(!(a >= b) && yes, " >="); s += Name(!(a == b) && yes, " =="); s += Name(!(a != b) && yes, " !=");
            return s;
        }

        static string OrLeft(double a, double b)
        {
            var s = "";
            if (a < b || no) s += " <"; if (a > b || no) s += " >"; if (a <= b || no) s += " <=";
            if (a >= b || no) s += " >="; if (a == b || no) s += " =="; if (a != b || no) s += " !=";
            s += ", not";
            if (!(a < b) || no) s += " <"; if (!(a > b) || no) s += " >"; if (!(a <= b) || no) s += " <=";
            if (!(a >= b) || no) s += " >="; if (!(a == b) || no) s += " =="; if (!(a != b) || no) s += " !=";
            return s;
        }

        static string OrRight(double a, double b)
        {
            var s = "";
            if (no || a < b) s += " <"; if (no || a > b) s += " >"; if (no || a <= b) s += " <=";
            if (no || a >= b) s += " >="; if (no || a == b) s += " =="; if (no || a != b) s += " !=";
            s += ", not";
            if (no || !(a < b)) s += " <"; if (no || !(a > b)) s += " >"; if (no || !(a <= b)) s += " <=";
            if (no || !(a >= b)) s += " >="; if (no || !(a == b)) s += " =="; if (no || !(a != b)) s += " !=";
            return s;
        }

        static string OrValue(double a, double b)
        {
            var s = "";
            s += Name(a < b || no, " <"); s += Name(a > b || no, " >"); s += Name(a <= b || no, " <=");
            s += Name(a >= b || no, " >="); s += Name(a == b || no, " =="); s += Name(a != b || no, " !=");
            s += ", not";
            s += Name(!(a < b) || no, " <"); s += Name(!(a > b) || no, " >"); s += Name(!(a <= b) || no, " <=");
            s += Name(!(a >= b) || no, " >="); s += Name(!(a == b) || no, " =="); s += Name(!(a != b) || no, " !=");
            return s;
        }
    }
}
