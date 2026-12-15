using Uno;
using Uno.Testing;
using Uno.Compiler.ExportTargetInterop;

// The project name starts with a digit, which Xcode turns into '_' in the Swift module
// name (and so in the name of the generated -Swift.h header). The only Swift method uses
// no macros, so the Uno wrapper protocols must reach Swift without a macro bridge.
public extern(FOREIGN_SWIFT_SUPPORTED) class SwiftModuleName
{
    [Test]
    public void Test()
    {
        Assert.IsTrue(IsNull(null));
        Assert.IsFalse(IsNull(this));
    }

    [Foreign(Language.Swift)]
    static bool IsNull(SwiftModuleName o)
    @{
        return o == nil
    @}
}

public extern(!FOREIGN_SWIFT_SUPPORTED) class SwiftModuleNameDummy
{
    [Test]
    public void Test()
    {
        Assert.AreEqual(0, 0);
    }
}
