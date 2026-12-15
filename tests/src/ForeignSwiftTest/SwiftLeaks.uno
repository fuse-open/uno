using Uno;
using Uno.Testing;
using Uno.Threading;
using Uno.Compiler.ExportTargetInterop;

public class SwiftLeakPayload
{
    public int Value;

    public SwiftLeakPayload(int value) { Value = value; }

    public void Touch() { Value++; }
}

public extern(FOREIGN_SWIFT_SUPPORTED) class SwiftLeaks
{
    delegate void Scenario(WeakReference<SwiftLeakPayload> weak);

    [Test]
    public void NotPassedToSwift()
    {
        Assert.IsTrue(IsFreedAfter(Untouched));
    }

    [Test]
    public void PassedToSwift()
    {
        Assert.IsTrue(IsFreedAfter(Passed));
    }

    [Test]
    public void ReturnedFromSwift()
    {
        Assert.IsTrue(IsFreedAfter(Returned));
    }

    [Test]
    public void CreatedBySwift()
    {
        Assert.IsTrue(IsFreedAfter(Created));
    }

    [Test]
    public void ReadBySwiftMacro()
    {
        Assert.IsTrue(IsFreedAfter(Read));
    }

    [Test]
    public void CapturedByDelegateNotPassedToSwift()
    {
        Assert.IsTrue(IsFreedAfter(CapturedByUno));
    }

    [Test]
    public void CapturedByDelegatePassedToSwift()
    {
        Assert.IsTrue(IsFreedAfter(Captured));
    }

    static void Untouched(WeakReference<SwiftLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        weak.SetTarget(new SwiftLeakPayload(0));
    }

    static void Passed(WeakReference<SwiftLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        var payload = new SwiftLeakPayload(1);
        Take(payload);
        weak.SetTarget(payload);
    }

    static void Returned(WeakReference<SwiftLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        var payload = new SwiftLeakPayload(2);
        Assert.AreEqual(payload, Echo(payload));
        weak.SetTarget(payload);
    }

    static void Created(WeakReference<SwiftLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        var payload = (SwiftLeakPayload)Create();
        Assert.AreEqual(3, payload.Value);
        weak.SetTarget(payload);
    }

    static void Read(WeakReference<SwiftLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        var payload = new SwiftLeakPayload(4);
        Assert.AreEqual(4, ValueOf(payload));
        weak.SetTarget(payload);
    }

    static void CapturedByUno(WeakReference<SwiftLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        var payload = new SwiftLeakPayload(5);
        RunInUno(payload.Touch);
        Assert.AreEqual(6, payload.Value);
        weak.SetTarget(payload);
    }

    static void RunInUno(Action action)
    {
        action();
    }

    static void Captured(WeakReference<SwiftLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        var payload = new SwiftLeakPayload(5);
        Run(payload.Touch);
        Assert.AreEqual(6, payload.Value);
        weak.SetTarget(payload);
    }

    static bool IsFreedAfter(Scenario scenario)
    {
        var weak = new WeakReference<SwiftLeakPayload>(null);
        scenario(weak);

        for (var i = 0; i < 300; i++)
        {
            if (!IsAlive(weak))
                return true;
            Thread.Sleep(10);
        }

        return false;
    }

    static bool IsAlive(WeakReference<SwiftLeakPayload> weak)
    {
        extern "::uAutoReleasePool __pool";
        SwiftLeakPayload target;
        return weak.TryGetTarget(out target);
    }

    [Foreign(Language.Swift)]
    static void Take(SwiftLeakPayload payload)
    @{
        _ = payload
    @}

    [Foreign(Language.Swift)]
    static object Echo(object payload)
    @{
        return payload
    @}

    [Foreign(Language.Swift)]
    static object Create()
    @{
        return @{SwiftLeakPayload(int):New(3)}
    @}

    [Foreign(Language.Swift)]
    static int ValueOf(SwiftLeakPayload payload)
    @{
        return @{SwiftLeakPayload:Of(payload).Value:Get()}
    @}

    [Foreign(Language.Swift)]
    static void Run(Action action)
    @{
        action?()
    @}
}
