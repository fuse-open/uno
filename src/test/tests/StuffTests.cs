using System;
using System.Formats.Tar;
using System.IO;
using System.IO.Compression;
using NUnit.Framework;
using Uno.Build.Stuff;
using Uno.Logging;

namespace Uno.TestRunner.Tests
{
    class StuffTests
    {
        const string AbcSha256 = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad";

        static readonly string _cacheDir = GetTempDirectory();
        readonly Log _log = new Log(TextWriter.Null);
        string _dir;

        [OneTimeSetUp]
        public void OneTimeSetUp()
        {
            // Keep lock files and timestamps out of the real download cache.
            // This must happen before DownloadCache is used the first time.
            Environment.SetEnvironmentVariable("STUFF_CACHE", _cacheDir);
            Assert.That(DownloadCache.StuffDirectory, Is.EqualTo(_cacheDir));
        }

        [OneTimeTearDown]
        public void OneTimeTearDown()
        {
            if (Directory.Exists(_cacheDir))
                Directory.Delete(_cacheDir, true);
        }

        [SetUp]
        public void SetUp()
        {
            _dir = GetTempDirectory();
            Directory.CreateDirectory(_dir);
        }

        [TearDown]
        public void TearDown()
        {
            Directory.Delete(_dir, true);
        }

        [TestCase("a.txt")]
        [TestCase("a/b.txt")]
        [TestCase("a\\b.txt")]
        [TestCase("./a.txt")]
        [TestCase("a/../b.txt")]
        [TestCase("a/")]
        [TestCase("./")]
        public void EntryInsideTargetDirectory(string name)
        {
            var path = ArchivePaths.GetEntryPath(_dir, name);
            Assert.That(path, Does.StartWith(_dir));
        }

        [TestCase("../a.txt")]
        [TestCase("..\\a.txt")]
        [TestCase("a/../../b.txt")]
        [TestCase("a\\..\\..\\b.txt")]
        [TestCase("/a.txt")]
        [TestCase("\\a.txt")]
        [TestCase("..")]
        public void EntryOutsideTargetDirectory(string name)
        {
            Assert.Throws<InvalidDataException>(() => ArchivePaths.GetEntryPath(_dir, name));
        }

        [Test]
        public void EntryInSiblingDirectory()
        {
            var name = "../" + Path.GetFileName(_dir) + "2/a.txt";
            Assert.Throws<InvalidDataException>(() => ArchivePaths.GetEntryPath(_dir, name));
        }

        [TestCase("C:\\a.txt")]
        [TestCase("C:/a.txt")]
        [TestCase("C:a.txt")]
        [TestCase("\\\\server\\share\\a.txt")]
        public void EntryWithDriveOrShare(string name)
        {
            if (!OperatingSystem.IsWindows())
                Assert.Ignore("Windows only");

            Assert.Throws<InvalidDataException>(() => ArchivePaths.GetEntryPath(_dir, name));
        }

        [Test]
        public void CheckZip()
        {
            var good = CreateZip("good.zip", "a.txt", "lib/b.txt");
            var bad = CreateZip("bad.zip", "a.txt", "../b.txt");
            var target = Path.Combine(_dir, "target");

            Assert.DoesNotThrow(() => ArchivePaths.CheckZip(good, target));
            Assert.Throws<InvalidDataException>(() => ArchivePaths.CheckZip(bad, target));
        }

        [Test]
        public void CheckTar()
        {
            var good = CreateTar("good.tar.gz", "./a.txt", "lib/b.txt");
            var bad = CreateTar("bad.tar.gz", "a.txt", "../b.txt");
            var target = Path.Combine(_dir, "target");

            Assert.DoesNotThrow(() => ArchivePaths.CheckTar(good, target));
            Assert.Throws<InvalidDataException>(() => ArchivePaths.CheckTar(bad, target));
        }

        [Test]
        public void SplitUrl()
        {
            string sha256;
            Assert.That(Checksum.SplitUrl("https://example.com/a.zip", out sha256), Is.EqualTo("https://example.com/a.zip"));
            Assert.That(sha256, Is.Null);

            Assert.That(Checksum.SplitUrl("https://example.com/a.zip#sha256=" + AbcSha256.ToUpperInvariant(), out sha256), Is.EqualTo("https://example.com/a.zip"));
            Assert.That(sha256, Is.EqualTo(AbcSha256));

            Assert.That(Checksum.SplitUrl("https://example.com/a.zip#section", out sha256), Is.EqualTo("https://example.com/a.zip#section"));
            Assert.That(sha256, Is.Null);

            Assert.That(Checksum.SplitUrl("a.zip#sha256=abc", out sha256), Is.EqualTo("a.zip"));
            Assert.That(sha256, Is.EqualTo("abc"));

            Assert.That(Checksum.SplitUrl(null, out sha256), Is.Null);
            Assert.That(sha256, Is.Null);
        }

        [Test]
        public void IsSha256()
        {
            Assert.That(Checksum.IsSha256(AbcSha256), Is.True);
            Assert.That(Checksum.IsSha256(AbcSha256.ToUpperInvariant()), Is.True);
            Assert.That(Checksum.IsSha256(AbcSha256.Substring(1)), Is.False);
            Assert.That(Checksum.IsSha256(AbcSha256 + "0"), Is.False);
            Assert.That(Checksum.IsSha256("g" + AbcSha256.Substring(1)), Is.False);
            Assert.That(Checksum.IsSha256(""), Is.False);
            Assert.That(Checksum.IsSha256(null), Is.False);
        }

        [Test]
        public void VerifySha256()
        {
            var file = Path.Combine(_dir, "abc.txt");
            File.WriteAllText(file, "abc");

            Assert.That(Checksum.GetSha256(file), Is.EqualTo(AbcSha256));
            Assert.DoesNotThrow(() => Checksum.Verify(file, AbcSha256, "abc.txt"));
            Assert.DoesNotThrow(() => Checksum.Verify(file, AbcSha256.ToUpperInvariant(), "abc.txt"));

            var e = Assert.Throws<InvalidDataException>(() => Checksum.Verify(file, new string('0', 64), "abc.txt"));
            Assert.That(e.Message, Does.Contain("abc.txt"));
            Assert.That(e.Message, Does.Contain(AbcSha256));
        }

        [Test]
        public void GetCachedFile()
        {
            var url = "https://example.com/" + Path.GetFileName(_dir) + ".zip";
            var file = DownloadCache.GetFileName(url);
            Directory.CreateDirectory(_cacheDir);
            File.WriteAllText(file, "abc");

            // No download when the cached file has the expected digest
            Assert.That(DownloadCache.GetFile(_log, url, AbcSha256), Is.EqualTo(file));
        }

        [Test]
        public void InstallLocalFile()
        {
            CreateZip("pkg.zip", "a.txt", "lib/b.txt");
            var stuff = CreateStuff("pkg.zip");

            Assert.That(Installer.Install(_log, stuff), Is.True);
            Assert.That(File.Exists(Path.Combine(_dir, "Pkg", "a.txt")), Is.True);
            Assert.That(File.Exists(Path.Combine(_dir, "Pkg", "lib", "b.txt")), Is.True);
        }

        [Test]
        public void InstallLocalFileWithSha256()
        {
            var zip = CreateZip("pkg.zip", "a.txt", "lib/b.txt");
            var stuff = CreateStuff("pkg.zip#sha256=" + Checksum.GetSha256(zip));

            Assert.That(Installer.Install(_log, stuff), Is.True);
            Assert.That(File.Exists(Path.Combine(_dir, "Pkg", "a.txt")), Is.True);
            Assert.That(File.Exists(Path.Combine(_dir, "Pkg", "lib", "b.txt")), Is.True);
            Assert.That(Installer.IsUpToDate(_log, stuff), Is.True);
        }

        [Test]
        public void InstallLocalFileWithWrongSha256()
        {
            CreateZip("pkg.zip", "a.txt");
            var stuff = CreateStuff("pkg.zip#sha256=" + new string('0', 64));

            Assert.That(Installer.Install(_log, stuff), Is.False);
            Assert.That(Directory.Exists(Path.Combine(_dir, "Pkg")), Is.False);
            Assert.That(Installer.IsUpToDate(_log, stuff), Is.False);
        }

        [Test]
        public void InstallLocalFileWithInvalidSha256()
        {
            CreateZip("pkg.zip", "a.txt");
            var stuff = CreateStuff("pkg.zip#sha256=abc");

            Assert.That(Installer.Install(_log, stuff), Is.False);
            Assert.That(Directory.Exists(Path.Combine(_dir, "Pkg")), Is.False);
        }

        [Test]
        public void InstallLocalFileWithEntryOutsideTargetDirectory()
        {
            CreateZip("pkg.zip", "a.txt", "../b.txt");
            var stuff = CreateStuff("pkg.zip");

            Assert.That(Installer.Install(_log, stuff), Is.False);
            Assert.That(File.Exists(Path.Combine(_dir, "b.txt")), Is.False);
            Assert.That(Directory.Exists(Path.Combine(_dir, "Pkg")), Is.False);
        }

        static string GetTempDirectory()
        {
            return Path.Combine(Path.GetFullPath(Path.GetTempPath()), "uno-stuff-tests-" + Guid.NewGuid().ToString("N"));
        }

        string CreateStuff(string value)
        {
            var filename = Path.Combine(_dir, "test.stuff");
            File.WriteAllText(filename, "Pkg: \"" + value + "\"\n");
            return filename;
        }

        string CreateZip(string name, params string[] entries)
        {
            var filename = Path.Combine(_dir, name);

            using (var archive = ZipFile.Open(filename, ZipArchiveMode.Create))
                foreach (var e in entries)
                    using (var writer = new StreamWriter(archive.CreateEntry(e).Open()))
                        writer.Write(e);

            return filename;
        }

        string CreateTar(string name, params string[] entries)
        {
            var filename = Path.Combine(_dir, name);

            using (var file = File.Create(filename))
            using (var gzip = new GZipStream(file, CompressionMode.Compress))
            using (var writer = new TarWriter(gzip))
                foreach (var e in entries)
                    writer.WriteEntry(new PaxTarEntry(TarEntryType.RegularFile, e));

            return filename;
        }
    }
}
