using Uno.Testing;

namespace LanguageFeatureTest
{
    public class StringInterpolation
    {
        [Test]
        public void InterpolatedStrings()
        {
            var name = "Uno";
            Assert.AreEqual("Hello Uno", $"Hello {name}");
            Assert.AreEqual("7 + 2 = 9", $"{7} + {2} = {7 + 2}");
            Assert.AreEqual("{Uno}", $"{{{name}}}");
            Assert.AreEqual("line\nUno", $"line\n{name}");
            Assert.AreEqual("yes", $"{name == "Uno" ? "yes" : "no"}");
            Assert.AreEqual("outer inner 3", $"outer {$"inner {3}"}");
            Assert.AreEqual("empty", $"empty");

            int next = 0;
            Assert.AreEqual("1, 2", $"{++next}, {++next}");
            Assert.AreEqual(2, next);

            object missing = null;
            Assert.AreEqual("value: ", $"value: {missing}");

            Assert.AreEqual("1, 2", int2(1, 2).ToString());
            Assert.AreEqual("1, 2, 3", int3(1, 2, 3).ToString());
        }
    }
}
