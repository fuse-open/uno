using System.Collections.Generic;
using Uno.Build;

namespace Uno.TestRunner
{
    public class TestOptions
    {
        public List<string> Paths;
        public string LogFile;
        public BuildTarget Target;
        public BuildConfiguration Configuration = BuildConfiguration.Debug;
        public string Device;
        public bool Verbose;
        public string Filter;
        public bool Trace;
        public bool OnlyBuild;
        public bool OnlyGenerate;
        public bool DontUninstall;
        public bool UpdateLibrary;
        public string OutputDirectory;
        public bool Clean;
        public readonly List<string> Defines = new List<string>();
        public readonly List<string> Undefines = new List<string>();
    }
}
