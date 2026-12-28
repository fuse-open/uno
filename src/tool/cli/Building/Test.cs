using Mono.Options;
using System;
using System.Collections.Generic;
using System.Net;
using System.Text.RegularExpressions;
using Uno.Build;
using Uno.TestRunner;

namespace Uno.CLI.Building
{
    class Test : Command
    {
        public override string Name => "test";
        public override string Description => "Run test project(s).";

        public override void Help()
        {
            WriteUsage("[target] [options] [paths-to-search]");

            Log.Skip();
            WriteLine("[paths-to-search] is a list of paths to unoprojs to run tests from, and/or");
            WriteLine("directories in which to search for test projects.");
            Log.Skip();
            WriteLine("When a directory is given, uno test searches recursively in that directory");
            WriteLine("for projects named '*Test.unoproj'");

            WriteHead("Examples", 26);
            WriteRow("uno test",                    "Discover tests in the current directory");
            WriteRow("uno test path/projects",      "Discover tests recursively in a directory");
            WriteRow("uno test native -v",          "Run native tests with verbose output");
            WriteRow("uno test FooTest.unoproj",    "Run a specific test project");

            WriteHead("Common options", 26);
            WriteRow("-t, --target=STRING",         "Build target (see: Available build targets)");
            WriteRow("-i, --device=NAME",           "Run on a device, simulator, or browser");
            WriteRow("-v, --verbose",               "Verbose, always prints output from compiler and app");
            WriteRow("-q, --quiet",                 "Quiet, only prints output from compiler and app in case of errors");

            WriteHead("Test selection", 26);
            WriteRow("-f, --filter=STRING",         "Only run tests matching this string");
            WriteRow("-e, --regex-filter=STRING",   "Only run tests matching this regular expression");

            WriteHead("Build options", 26);
            WriteRow("-c, --configuration=STRING",  "Build configuration (debug|release)");
            WriteRow("-b, --build-only",            "Don't run tests; only build");
            WriteRow("-g, --gen-only",              "Don't run tests; only generate code");
            WriteRow("-l, --build-libs",            "Rebuild library sources if necessary");
            WriteRow("-o, --out-dir=PATH",          "Override output directory");
            WriteRow("-z, --clean",                 "Clean the output directory before building");

            WriteHead("Compiler options", 26);
            WriteRow("-D, --define=STRING",         "Add define, to enable a feature");
            WriteRow("-U, --undefine=STRING",       "Remove define, to disable a feature");

            WriteHead("Additional options", 26);
            WriteRow("-L, --logfile=PATH",          "Write output to this file instead of stdout");
            WriteRow("    --no-uninstall",          "Don't uninstall tests after running on device");
            WriteRow("    --trace",                 "Print trace information from unotest");

            WriteHead("Available build targets", 19);

            foreach (var c in BuildTargets.Enumerate(false))
                WriteRow("* " + c.Identifier, c.Description);

            Log.Skip();
            WriteLine("See 'uno build --help' for target-specific defines.");
        }

        public override void Execute(IEnumerable<string> args)
        {
            try
            {
                var options = Parse(args);
                ExitCode = options != null
                            ? UnoTest.DiscoverAndRun(options)
                            : -1;
            }
            catch (HttpListenerException e)
            {
                Log.Error("Failed to open network socket for test communication: " + e.Message);
                Log.WriteErrorLine(
                    "If you're trying to run your tests on an external device, remember to run 'uno test' as Administrator.");
                ExitCode = 1;
            }
            catch (ArgumentException e)
            {
                Log.Error("Invalid argument: " + e.Message);
                ExitCode = 1;
            }
            catch (AggregateException)
            {
                Log.Error("Internal error(s) occured.");
                ExitCode = 1;
            }
            catch (Exception e)
            {
                Log.Error("Exited with exception: " + e.Message);
                ExitCode = 1;
            }
        }

        TestOptions Parse(IEnumerable<string> args)
        {
            var verbose = Log.IsVerbose;
            var quiet = false;

            var options = new TestOptions();

            string targetName = null;
            var p = new OptionSet
            {
                { "L|logfile=",             v => options.LogFile = v },
                { "t|target=",              v => targetName = v },
                { "c=|configuration=",      v => options.Configuration = v.ParseEnum<BuildConfiguration>("configuration") },
                { "i=|device=",             v => options.Device = v },
                { "v|verbose",              v => verbose = v != null },
                { "q|quiet",                v => quiet = v != null },
                { "f|filter=",              v => options.Filter = Regex.Escape(v) },
                { "e|regex-filter=",        v => options.Filter = v },
                { "trace",                  v => { options.Trace = v != null; } },
                { "b|build-only|only-build",    v => options.OnlyBuild = v != null },
                { "g|gen-only",             v => options.OnlyGenerate = v != null },
                { "no-uninstall",           v => options.DontUninstall = v != null },
                { "D=|define=",             options.Defines.Add },
                { "U=|undefine=",           options.Undefines.Add },
                { "o=|out-dir=|output-dir=",    v => options.OutputDirectory = v },
                { "l|build-libs|libs",      v => options.UpdateLibrary = true },
                { "z|clean",                v => options.Clean = true },
            };

            try
            {
                var extra = p.Parse(args);
                options.Target = BuildTargets.Get(targetName, extra);
                options.Target.WithDevice(null, options.Device);

                options.Paths = extra;
                options.Verbose = verbose;

                if (verbose && quiet)
                    throw new ArgumentException("Cannot specify both -q and -v");
            }
            catch (OptionException e)
            {
                Log.WriteErrorLine(e.ToString());
                Help();
                return null;
            }

            return options;
        }
    }
}
