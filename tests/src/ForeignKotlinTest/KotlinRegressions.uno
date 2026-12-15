using Uno;
using Uno.Testing;
using Uno.Compiler.ExportTargetInterop;

// Two types with the same name in different namespaces each get their own Kotlin object.
namespace KotlinNamespaceA
{
    public extern(android) class Impl
    {
        [Foreign(Language.Kotlin)]
        public static int Value() @{ return 1 @}
    }
}

namespace KotlinNamespaceB
{
    public extern(android) class Impl
    {
        [Foreign(Language.Kotlin)]
        public static int Value() @{ return 2 @}
    }
}

public extern(android) class KotlinRegressions
{
    public static long LongValue;
    public static void SetLong(long value) { LongValue = value; }

    [Test]
    public void Test()
    {
        Assert.AreEqual(1, KotlinNamespaceA.Impl.Value());
        Assert.AreEqual(2, KotlinNamespaceB.Impl.Value());
        Assert.AreEqual(5, KotlinArrays(new int[] { 1, 2 }));
        Assert.AreEqual(9L, IntToLongMacroArgument(9));
        var o = new KotlinRegressions();
        Assert.AreEqual(o, RoundTripThroughJavaMap(o));
    }

    // Kotlin's own IntArray and ByteArray, not the Uno array wrappers.
    [Foreign(Language.Kotlin)]
    static int KotlinArrays(int[] xs)
    @{
        val a: IntArray = xs!!.copyArray()
        val b: ByteArray = "abc".toByteArray()
        return a.size + b.size
    @}

    // An Int passed where the Uno method takes a long.
    [Foreign(Language.Kotlin)]
    static long IntToLongMacroArgument(int x)
    @{
        @{KotlinRegressions.SetLong(long):Call(x)}
        return @{KotlinRegressions.LongValue:Get()}
    @}

    // A Uno object read back from a Java collection is typed Any, and can be returned
    // for an 'object' return type, as in Java foreign code.
    [Foreign(Language.Kotlin)]
    static object RoundTripThroughJavaMap(object o)
    @{
        val map = java.util.HashMap<String, Any?>()
        map.put("key", o)
        return map.get("key")
    @}
}
