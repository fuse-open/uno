using Uno.IO;
using Uno.Testing;

public class EmptyBundleListTest
{
    [Test]
    public void EmptyBundleList()
    {
        int count = 0;
        foreach (var bundle in Bundle.Bundles)
            count++;

        Assert.AreEqual(0, count);
    }
}
