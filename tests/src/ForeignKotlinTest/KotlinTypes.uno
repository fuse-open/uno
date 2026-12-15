using Uno;
using Uno.Testing;
using Uno.Compiler.ExportTargetInterop;

// Types and call patterns beyond KotlinBasics: nulls, more primitives, Kotlin keywords as
// parameter names, delegates, calls into Uno, Java objects, arrays, and Java and Kotlin
// foreign methods on the same type.
public extern(android) class KotlinTypes
{
    int _calls;
    public static string Last = "";

    public void Record(string s) { Last = s; _calls++; }
    public static int Twice(int x) { return x * 2; }

    [Test]
    public void Test()
    {
        Assert.AreEqual(null, EchoString(null));
        Assert.AreEqual("héllo ✓", EchoString("héllo ✓"));
        Assert.AreEqual(-1, LengthOrMinusOne(null));
        Assert.AreEqual(3, LengthOrMinusOne("abc"));

        Assert.AreEqual(1.5f, AddFloat(1f, 0.5f));
        Assert.AreEqual(5000000000L, AddLong(2500000000L, 2500000000L));
        Assert.AreEqual('b', NextChar('a'));
        Assert.AreEqual((short)7, AddShort(3, 4));

        Assert.AreEqual(10, Keywords(1, 2, 3, 4));

        Assert.AreEqual(9, CallFunc(Triple, 3));
        CallAction(Remember, "from kotlin");
        Assert.AreEqual("from kotlin", _remembered);

        Assert.AreEqual(14, CallUnoStatic(7));
        CallUnoInstance("kotlin called me");
        Assert.AreEqual("kotlin called me", Last);
        Assert.AreEqual(1, _calls);

        var list = NewList();
        AddToList(list, "a");
        AddToList(list, "b");
        Assert.AreEqual(2, ListSize(list));
        Assert.AreEqual(null, NullObject());

        var a = StringArray();
        Assert.AreEqual(3, a.Length);
        Assert.AreEqual("c", a[2]);
        Assert.AreEqual(6.0, Sum(new double[] { 1, 2, 3 }));

        Assert.AreEqual(5, JavaAdd(2, 3));
        Assert.AreEqual(5, KotlinAdd(2, 3));
    }

    static int Triple(int x) { return x * 3; }
    static string _remembered;
    static void Remember(string s) { _remembered = s; }

    [Foreign(Language.Kotlin)] static string EchoString(string s) @{ return s @}
    [Foreign(Language.Kotlin)] static int LengthOrMinusOne(string s) @{ return s?.length ?: -1 @}
    [Foreign(Language.Kotlin)] static float AddFloat(float a, float b) @{ return a + b @}
    [Foreign(Language.Kotlin)] static long AddLong(long a, long b) @{ return a + b @}
    [Foreign(Language.Kotlin)] static char NextChar(char c) @{ return c + 1 @}
    [Foreign(Language.Kotlin)] static short AddShort(short a, short b) @{ return (a + b).toShort() @}
    [Foreign(Language.Kotlin)] static int Keywords(int @object, int when, int fun, int val) @{ return `object` + `when` + `fun` + `val` @}
    [Foreign(Language.Kotlin)] static int CallFunc(Func<int, int> f, int x) @{ return f!!.run(x) @}
    [Foreign(Language.Kotlin)] static void CallAction(Action<string> a, string s) @{ a!!.run(s) @}
    [Foreign(Language.Kotlin)] static int CallUnoStatic(int x) @{ return @{KotlinTypes.Twice(int):Call(x)} @}
    [Foreign(Language.Kotlin)] void CallUnoInstance(string s) @{ @{KotlinTypes:Of(_this).Record(string):Call(s)} @}
    [Foreign(Language.Kotlin)] static Java.Object NewList() @{ return java.util.ArrayList<String>() @}
    [Foreign(Language.Kotlin)] static void AddToList(Java.Object list, string s) @{ (list as java.util.ArrayList<String>).add(s!!) @}
    [Foreign(Language.Kotlin)] static int ListSize(Java.Object list) @{ return (list as java.util.ArrayList<*>).size @}
    [Foreign(Language.Kotlin)] static Java.Object NullObject() @{ return null @}
    [Foreign(Language.Kotlin)] static string[] StringArray() @{ return com.uno.StringArray(arrayOf("a", "b", "c")) @}
    [Foreign(Language.Kotlin)] static double Sum(double[] xs) @{ return xs!!.copyArray().sum() @}
    [Foreign(Language.Java)] static int JavaAdd(int a, int b) @{ return a + b; @}
    [Foreign(Language.Kotlin)] static int KotlinAdd(int a, int b) @{ return a + b @}
}
