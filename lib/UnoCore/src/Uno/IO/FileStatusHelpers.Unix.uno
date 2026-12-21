using Uno;
using Uno.Compiler.ExportTargetInterop;
using Uno.Time;

namespace Uno.IO
{
    [Require("source.include", "sys/types.h")]
    [Require("source.include", "sys/stat.h")]
    [Require("source.include", "unistd.h")]
    extern(UNIX || WEBGL) internal static class FileStatusHelpers
    {
        extern(UNIX || WEBGL) private static ZonedDateTime UnixTimeToZoned(long sec)
        {
            var ticks = sec * Constants.TicksPerSecond;
            return new ZonedDateTime(new Instant(ticks), DateTimeZone.Utc);
        }

        extern(UNIX || WEBGL) public static FileStatus GetFileStatus(string path)
        @{
            struct stat s;

            if (stat(uCString(path).Ptr, &s) == -1)
                return @{FileStatus():new()};

            @{FileAttributes} attributes = 0;

            // ReadOnly used to be mapped the following way in uno-base,
            // but until we're sure this is the correct way to do we just avoid
            // mapping the ReadOnly attribute at all.
            //
            // if (!(((s.st_mode & S_IWOTH) == S_IWOTH)
            //    || (s.st_gid == getgid() && ((s.st_mode & S_IWGRP) == S_IWGRP))
            //    || (s.st_uid == getuid() && ((s.st_mode & S_IWUSR) == S_IWUSR))))
            //    attributes |= AT{FileAttributes.ReadOnly};

            if (S_ISDIR(s.st_mode))
                attributes |= @{FileAttributes.Directory};

            if (S_ISCHR(s.st_mode) || S_ISBLK(s.st_mode))
                attributes |= @{FileAttributes.Device};

            if (S_ISLNK(s.st_mode))
                attributes |= @{FileAttributes.ReparsePoint};

            // Apparently posix stat standard doesn't define a way to get creation time,
            // so we'll just use lastWriteTime.
            // TODO: It seems like this might be possible on macOS though, in some non-posix way..
            @{ZonedDateTime} lastWriteTime =
                @{UnixTimeToZoned(long):call(s.st_mtime)};
            @{ZonedDateTime} lastAccessTime =
                @{UnixTimeToZoned(long):call(s.st_atime)};

            return @{FileStatus(long, FileAttributes, ZonedDateTime, ZonedDateTime, ZonedDateTime):New(
                s.st_size,
                attributes,
                lastWriteTime,
                lastAccessTime,
                lastWriteTime
            )};
        @}
    }
}
