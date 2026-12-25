using System.IO;
using NUnit.Framework;
using Uno.Compiler;
using Uno.Compiler.API.Domain.Serialization;

namespace Uno.TestRunner.Tests
{
    class CacheTests
    {
        static readonly string[] _strings =
        {
            // Half of a surrogate pair
            "\uD83D",
            "\uDE00",
            "x\uD83D",
            "\uD83Dx",
            "a \uD83D.b",
            "line\n\uDE00",
            "\uDE00\uD83D",
            // The same string again is stored as an index
            "x\uD83D",
            // Strings that were stored correctly before
            null,
            "",
            "x",
            "\u00FF",
            "\uFFFD",
            "\uD83D\uDE00",
            "a b.c",
            "a b.c",
            "line\nline",
        };

        string _filename;

        [SetUp]
        public void SetUp()
        {
            _filename = Path.GetTempFileName();
        }

        [TearDown]
        public void TearDown()
        {
            File.Delete(_filename);
        }

        [Test]
        public void StringsAreReadAsWritten()
        {
            var bundle = new SourceBundle("test");

            using (var w = new CacheWriter(bundle, _filename))
                foreach (var s in _strings)
                    w.WriteGlobal(s);

            using (var r = new CacheReader(bundle, _filename))
            {
                foreach (var s in _strings)
                    Assert.That(r.ReadGlobalString(), Is.EqualTo(s));

                Assert.That(r.BaseStream.Position, Is.EqualTo(r.BaseStream.Length));
            }
        }
    }
}
