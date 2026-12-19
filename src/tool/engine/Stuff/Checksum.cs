using System;
using System.IO;
using System.Linq;
using System.Security.Cryptography;

namespace Uno.Build.Stuff
{
    public static class Checksum
    {
        const string Sha256Suffix = "#sha256=";

        /// <summary>
        /// Splits "URL#sha256=DIGEST" into URL and DIGEST. The digest is optional,
        /// and is null when it isn't specified.
        /// </summary>
        public static string SplitUrl(string value, out string sha256)
        {
            var index = value?.LastIndexOf(Sha256Suffix, StringComparison.Ordinal) ?? -1;

            if (index == -1)
            {
                sha256 = null;
                return value;
            }

            sha256 = value.Substring(index + Sha256Suffix.Length).ToLowerInvariant();
            return value.Substring(0, index);
        }

        public static bool IsSha256(string str)
        {
            return str != null && str.Length == 64 && str.All(Uri.IsHexDigit);
        }

        public static string GetSha256(string filename)
        {
            using (var stream = File.OpenRead(filename))
                return Convert.ToHexString(SHA256.HashData(stream)).ToLowerInvariant();
        }

        public static bool Test(string filename, string sha256)
        {
            return string.Equals(GetSha256(filename), sha256, StringComparison.OrdinalIgnoreCase);
        }

        public static void Verify(string filename, string sha256, string url)
        {
            var actual = GetSha256(filename);

            if (!string.Equals(actual, sha256, StringComparison.OrdinalIgnoreCase))
                throw new InvalidDataException("SHA-256 mismatch for " + url + " (expected " + sha256.ToLowerInvariant() + ", got " + actual + ")");
        }
    }
}
