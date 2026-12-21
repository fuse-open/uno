using Uno.Testing;

namespace LanguageFeatureTest
{
    public class NullConditionalAccess
    {
        class Child
        {
            public string Name => "child";
        }

        class Parent
        {
            public Child Child => new Child();
            public string GetName(string suffix) => Child.Name + suffix;
        }

        int _receiverCalls;
        int _argumentCalls;

        Parent GetParent(Parent value)
        {
            _receiverCalls++;
            return value;
        }

        string GetSuffix()
        {
            _argumentCalls++;
            return "!";
        }

        [Test]
        public void ReferenceAccess()
        {
            Parent missing = null;
            Assert.AreEqual(null, missing?.Child.Name);
            Assert.AreEqual(null, missing?.GetName(GetSuffix()));
            Assert.AreEqual(0, _argumentCalls);

            var parent = new Parent();
            Assert.AreEqual("child", parent?.Child.Name);
            Assert.AreEqual("child!", parent?.GetName(GetSuffix()));
            Assert.AreEqual(1, _argumentCalls);

            Assert.AreEqual(null, GetParent(null)?.Child?.Name);
            Assert.AreEqual(1, _receiverCalls);
            Assert.AreEqual("child", GetParent(parent)?.Child?.Name);
            Assert.AreEqual(2, _receiverCalls);
            Assert.AreEqual("fallback", missing?.Child.Name ?? "fallback");

            Assert.AreEqual("a", string.Concat((object)"a", (object)null));
            Assert.AreEqual(null, new Uno.UX.NameTable(null, new string[0]).This);
        }
    }
}
