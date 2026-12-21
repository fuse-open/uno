using Uno;

namespace Uno.IO
{
    extern(!(MSVC || UNIX || WEBGL)) internal static class FileStatusHelpers
    {
        public static FileStatus GetFileStatus(string path)
        {
            throw new NotImplementedException();
        }
    }
}
