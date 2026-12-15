using Uno;
using Uno.Testing;
using Uno.Compiler.ExportTargetInterop;

// A type without Swift foreign code of its own, used from Swift through macros.
public class SwiftMacroTarget
{
    public static int Count = 3;
    public int Value;

    public SwiftMacroTarget(int value) { Value = value; }

    public static int Twice(int x) { return x * 2; }
}

[ForeignTypeName("::UIView*")]
public extern(FOREIGN_SWIFT_SUPPORTED) class SwiftTestView : ObjC.Object
{
    public SwiftTestView() {}
}

[Require("source.include", "UIKit/UIKit.h")]
[ForeignInclude(Language.Swift, "UIKit")]
public extern(FOREIGN_SWIFT_SUPPORTED) class SwiftRegressions
{
    static int _called;
    static void Called() { _called++; }
    static int Triple(int x) { return x * 3; }

    [Test]
    public void Test()
    {
        // Delegate parameters.
        RunAction(Called);
        Assert.AreEqual(1, _called);
        Assert.AreEqual(9, RunFunc(Triple, 3));

        // Macros for a type with no Swift foreign code.
        Assert.AreEqual(3, OtherTypeField());
        Assert.AreEqual(14, OtherTypeCall(7));
        Assert.AreEqual(5, ((SwiftMacroTarget)OtherTypeNew()).Value);

        // [ForeignTypeName] types in and out of Swift.
        var view = MakeView();
        Assert.IsTrue(view != null);
        Assert.IsTrue(IsView(view));
    }

    [Foreign(Language.Swift)]
    static void RunAction(Action a)
    @{
        a?()
    @}

    [Foreign(Language.Swift)]
    static int RunFunc(Func<int, int> f, int x)
    @{
        return f!(x)
    @}

    [Foreign(Language.Swift)]
    static int OtherTypeField()
    @{
        return @{SwiftMacroTarget.Count:Get()}
    @}

    [Foreign(Language.Swift)]
    static int OtherTypeCall(int x)
    @{
        return @{SwiftMacroTarget.Twice(int):Call(x)}
    @}

    [Foreign(Language.Swift)]
    static object OtherTypeNew()
    @{
        return @{SwiftMacroTarget(int):New(5)}
    @}

    [Foreign(Language.Swift)]
    static SwiftTestView MakeView()
    @{
        return UIView()
    @}

    [Foreign(Language.Swift)]
    static bool IsView(SwiftTestView v)
    @{
        return v is UIView
    @}
}
