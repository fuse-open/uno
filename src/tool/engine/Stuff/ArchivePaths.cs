using System;
using System.Formats.Tar;
using System.IO;
using System.IO.Compression;

namespace Uno.Build.Stuff
{
    public static class ArchivePaths
    {
        /// <summary>
        /// Returns the full path of an archive entry extracted to 'targetDir',
        /// or throws if that isn't a path inside 'targetDir'.
        /// </summary>
        public static string GetEntryPath(string targetDir, string entryName)
        {
            var root = Path.GetFullPath(targetDir);
            var name = entryName
                .Replace('\\', Path.DirectorySeparatorChar)
                .Replace('/', Path.DirectorySeparatorChar);

            if (!Path.IsPathRooted(name))
            {
                var path = Path.GetFullPath(Path.Combine(root, name));
                var prefix = Path.EndsInDirectorySeparator(root)
                    ? root
                    : root + Path.DirectorySeparatorChar;

                if (path == root || path.StartsWith(prefix, StringComparison.Ordinal))
                    return path;
            }

            throw new InvalidDataException("Archive entry " + entryName.Quote() + " is outside the target directory");
        }

        public static void CheckZip(string filename, string targetDir)
        {
            using (var archive = ZipFile.OpenRead(filename))
                foreach (var entry in archive.Entries)
                    GetEntryPath(targetDir, entry.FullName);
        }

        public static void CheckTar(string filename, string targetDir)
        {
            using (var file = File.OpenRead(filename))
            using (var gzip = new GZipStream(file, CompressionMode.Decompress))
            using (var reader = new TarReader(gzip))
            {
                TarEntry entry;
                while ((entry = reader.GetNextEntry()) != null)
                    GetEntryPath(targetDir, entry.Name);
            }
        }
    }
}
