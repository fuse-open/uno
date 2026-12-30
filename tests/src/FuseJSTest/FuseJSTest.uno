using Uno.IO;
using Uno.Testing;

public class FuseJSTest
{
    [Test]
    public void TypeScriptIsTranspiled()
    {
        int count = 0;
        foreach (var file in Bundle.Get("FuseJSTest").Files)
        {
            Assert.AreEqual("Script.js", file.Name);

            var code = file.ReadAllText();
            Assert.IsTrue(code.IndexOf("42") >= 0);
            Assert.IsTrue(code.IndexOf(": number") < 0);
            count++;
        }

        Assert.AreEqual(1, count);
    }
}
