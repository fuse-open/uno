using Uno;
using Uno.Testing;

namespace LanguageFeatureTest
{
    public class UsingDeclarations
    {
        class Resource : IDisposable
        {
            readonly UsingDeclarations _owner;
            readonly string _name;

            public Resource(UsingDeclarations owner, string name)
            {
                _owner = owner;
                _name = name;
            }

            public void Dispose()
            {
                _owner._events += _name;
            }
        }

        string _events;

        [Test]
        public void ScopeAndReverseOrder()
        {
            _events = "";
            {
                using var first = new Resource(this, "1");
                using Resource second = new Resource(this, "2"), third = new Resource(this, "3");
                Assert.AreEqual("", _events);
            }
            Assert.AreEqual("321", _events);
        }

        void ReturnEarly()
        {
            using var resource = new Resource(this, "R");
            return;
        }

        [Test]
        public void ReturnAndThrow()
        {
            _events = "";
            ReturnEarly();
            Assert.AreEqual("R", _events);

            try
            {
                using var resource = new Resource(this, "T");
                throw new Exception();
            }
            catch (Exception)
            {
                Assert.AreEqual("RT", _events);
            }
        }
    }
}
