using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using Uno.Build.Adb;
using Uno.Build.Libraries;
using Uno.Diagnostics;

namespace Uno.CLI.Building
{
    class Devices : Command
    {
        static readonly string[] Targets = { "android", "android-emu", "ios-sim", "webgl" };

        public override string Name => "devices";
        public override string Description => "List devices, simulators, or browsers available to --device.";

        public override void Help()
        {
            WriteUsage("[target]");

            WriteHead("Examples", 27);
            WriteRow("uno devices",             "List devices for all supported targets");
            WriteRow("uno devices ios-sim",     "List simulator names and UUIDs");
            WriteRow("uno devices webgl",       "List emrun browser aliases");

            WriteHead("Supported targets", 18);
            WriteRow("android",                 "Connected adb devices (serial or running AVD name)");
            WriteRow("android-emu",             "Running Android emulators (serial or AVD name)");
            WriteRow("ios-sim",                 "Available iOS simulators (name or UUID)");
            WriteRow("webgl",                   "emrun browsers (alias or executable path)");
        }

        public override void Execute(IEnumerable<string> args)
        {
            var input = args.ToArray();
            if (input.Length > 1 || input.Length == 1 && !Targets.Contains(input[0]))
                throw new ArgumentException("Expected one of: " + string.Join(", ", Targets));

            if (input.Length == 1)
            {
                List(input[0]);
                return;
            }

            foreach (var target in Targets)
            {
                WriteHead(target);

                try
                {
                    List(target);
                }
                catch (Exception e)
                {
                    WriteLine("Unavailable: " + e.Message);
                }
            }
        }

        void List(string target)
        {
            if (target == "android" || target == "android-emu")
            {
                var devices = new AdbRunner(Shell).GetDevices(target == "android-emu");
                if (devices.Count == 0)
                    WriteLine("(none)");

                foreach (var device in devices)
                {
                    var avd = device.EmulatorName;
                    WriteLine(device + (string.IsNullOrEmpty(avd) ? "" : "  " + avd));
                }

                return;
            }

            var bundle = new BundleCache().GetBundle("UnoCore");
            var script = Path.Combine(bundle.SourceDirectory,
                target == "ios-sim" ? "ios" : "webgl", "devices.sh");
            if (!File.Exists(script))
                throw new FileNotFoundException("UnoCore device script was not found", script);

            int exitCode;
            var output = Shell.GetOutput("bash", script.QuoteSpace(), null,
                RunFlags.NoThrow | RunFlags.NoOutput, null, out exitCode);
            if (exitCode != 0)
                throw new InvalidOperationException(output.Trim());

            WriteLine(output.TrimEnd());
        }
    }
}
