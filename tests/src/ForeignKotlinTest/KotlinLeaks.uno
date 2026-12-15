using Uno;
using Uno.Testing;
using Uno.Threading;
using Uno.Compiler.ExportTargetInterop;

public class KotlinLeakPayload
{
    public int Value;

    public KotlinLeakPayload(int value) { Value = value; }

    public void Touch() { Value++; }
}

public extern(android) class KotlinLeaks
{
    delegate void Scenario(WeakReference<KotlinLeakPayload> weak);

    [Test]
    public void NotPassedToKotlin()
    {
        Assert.IsTrue(IsFreedAfter(Untouched));
    }

    [Test]
    public void PassedToJava()
    {
        Assert.IsTrue(IsFreedAfter(PassedJava));
    }

    [Test]
    public void PassedToKotlin()
    {
        Assert.IsTrue(IsFreedAfter(Passed));
    }

    [Test]
    public void ReturnedFromKotlin()
    {
        Assert.IsTrue(IsFreedAfter(Returned));
    }

    [Test]
    public void CreatedByKotlin()
    {
        Assert.IsTrue(IsFreedAfter(Created));
    }

    [Test]
    public void ReadByKotlinMacro()
    {
        Assert.IsTrue(IsFreedAfter(Read));
    }

    [Test]
    public void DelegatePassedToKotlin()
    {
        Assert.IsTrue(IsFreedAfter(Delegated));
    }

    static void Untouched(WeakReference<KotlinLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        weak.SetTarget(new KotlinLeakPayload(0));
    }

    static void PassedJava(WeakReference<KotlinLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        var payload = new KotlinLeakPayload(1);
        TakeInJava(payload);
        weak.SetTarget(payload);
    }

    static void Passed(WeakReference<KotlinLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        var payload = new KotlinLeakPayload(1);
        Take(payload);
        weak.SetTarget(payload);
    }

    static void Returned(WeakReference<KotlinLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        var payload = new KotlinLeakPayload(2);
        Assert.AreEqual(payload, Echo(payload));
        weak.SetTarget(payload);
    }

    static void Created(WeakReference<KotlinLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        var payload = (KotlinLeakPayload)Create();
        Assert.AreEqual(3, payload.Value);
        weak.SetTarget(payload);
    }

    static void Read(WeakReference<KotlinLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        var payload = new KotlinLeakPayload(4);
        Assert.AreEqual(4, ValueOf(payload));
        weak.SetTarget(payload);
    }

    static void Delegated(WeakReference<KotlinLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        var payload = new KotlinLeakPayload(5);
        Run(payload.Touch);
        Assert.AreEqual(6, payload.Value);
        weak.SetTarget(payload);
    }

    static bool IsFreedAfter(Scenario scenario)
    {
        var weak = new WeakReference<KotlinLeakPayload>(null);
        scenario(weak);

        for (var i = 0; i < 300; i++)
        {
            if (!IsAlive(weak))
                return true;
            CollectJavaGarbage();
            Thread.Sleep(10);
        }

        return false;
    }

    static bool IsAlive(WeakReference<KotlinLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        KotlinLeakPayload target;
        return weak.TryGetTarget(out target);
    }

    [Foreign(Language.Java)]
    static void CollectJavaGarbage()
    @{
        System.gc();
        System.runFinalization();
    @}

    [Foreign(Language.Java)]
    static void TakeInJava(KotlinLeakPayload payload)
    @{
        payload.hashCode();
    @}

    [Foreign(Language.Kotlin)]
    static void Take(KotlinLeakPayload payload)
    @{
        payload.hashCode()
    @}

    [Foreign(Language.Kotlin)]
    static object Echo(object payload)
    @{
        return payload
    @}

    [Foreign(Language.Kotlin)]
    static object Create()
    @{
        return @{KotlinLeakPayload(int):New(3)}
    @}

    [Foreign(Language.Kotlin)]
    static int ValueOf(KotlinLeakPayload payload)
    @{
        return @{KotlinLeakPayload:Of(payload).Value:Get()}
    @}

    [Foreign(Language.Kotlin)]
    static void Run(Action action)
    @{
        action?.run()
    @}
}
