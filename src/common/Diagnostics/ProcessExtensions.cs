using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Runtime.Versioning;
using Microsoft.Win32.SafeHandles;

namespace Uno.Diagnostics
{
    public static class ProcessExtensions
    {
        // Best effort, and Windows only: returns null when the parent has exited, or when we lack
        // access to one of the processes.
        public static Process GetParent(this Process process)
        {
            if (!OperatingSystem.IsWindows())
                return null;

            Process parent = null;

            try
            {
                parent = Process.GetProcessById(GetParentId(process.Id));

                // Windows reuses ids. A process that started after its child isn't the parent.
                if (parent.StartTime <= process.StartTime)
                {
                    // Read the name while the parent is running, so that it's cached. It can't be
                    // read after the parent has exited.
                    _ = parent.ProcessName;
                    return parent;
                }
            }
            catch (Exception)
            {
            }

            parent?.Dispose();
            return null;
        }

        public static List<Process> GetParents(this Process process)
        {
            var parents = new List<Process>();
            var ids = new HashSet<int>();
            var parent = process.GetParent();

            // Stop at an id we have already seen, so that a cycle can't loop forever.
            while (parent != null && ids.Add(parent.Id))
            {
                parents.Add(parent);
                parent = parent.GetParent();
            }

            return parents;
        }

        // Best effort: the process may already have exited, or we may lack access to it.
        // Note that this does nothing when called on the current process, because .NET refuses
        // to kill a tree containing the caller.
        public static void KillTree(this Process process)
        {
            try
            {
                process.Kill(entireProcessTree: true);
            }
            catch (Exception)
            {
            }
        }

        // .NET doesn't expose the parent id, but gets it with the same call to kill process trees.
        [SupportedOSPlatform("windows")]
        static int GetParentId(int id)
        {
            using (var handle = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, id))
            {
                if (handle.IsInvalid ||
                    NtQueryInformationProcess(handle, ProcessBasicInformation, out var info,
                        Marshal.SizeOf<PROCESS_BASIC_INFORMATION>(), out _) != 0)
                    throw new InvalidOperationException("Failed to get the parent id of process " + id);

                return (int)info.InheritedFromUniqueProcessId;
            }
        }

        const int PROCESS_QUERY_LIMITED_INFORMATION = 0x1000;
        const int ProcessBasicInformation = 0;

        [StructLayout(LayoutKind.Sequential)]
        struct PROCESS_BASIC_INFORMATION
        {
            public int ExitStatus;
            public IntPtr PebBaseAddress;
            public IntPtr AffinityMask;
            public int BasePriority;
            public IntPtr UniqueProcessId;
            public IntPtr InheritedFromUniqueProcessId;
        }

        [DllImport("kernel32.dll")]
        static extern SafeProcessHandle OpenProcess(int dwDesiredAccess, bool bInheritHandle, int dwProcessId);

        [DllImport("ntdll.dll")]
        static extern int NtQueryInformationProcess(SafeProcessHandle processHandle, int processInformationClass,
            out PROCESS_BASIC_INFORMATION processInformation, int processInformationLength, out int returnLength);
    }
}
