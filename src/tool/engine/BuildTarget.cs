using System;
using System.IO;
using System.Threading;
using System.Threading.Tasks;
using Uno.CLI;
using Uno.Compiler.API;
using Uno.Compiler.API.Backends;
using Uno.Configuration;
using Uno.Diagnostics;
using Uno.IO;
using Uno.ProjectFormat;

namespace Uno.Build
{
    public abstract class BuildTarget
    {
        public abstract string Identifier { get; }
        public virtual string ProjectGroup => Identifier;
        public virtual string FormerName => "";
        public virtual string[] FormerNames => new[] {FormerName};
        public virtual string Description => "";
        public virtual bool IsExperimental => false;
        public virtual bool IsObsolete => false;
        public virtual bool DefaultStrip => true;
        public virtual bool SupportsLazy => false;
        public virtual bool SupportsDeviceSelection => false;

        public string WithDevice(string args, string device)
        {
            if (device == null)
                return args;

            if (!SupportsDeviceSelection)
                throw new ArgumentException("--device is not supported by target " + Identifier);

            if (string.IsNullOrWhiteSpace(device))
                throw new ArgumentException("--device requires a device or browser name");

            return (string.IsNullOrEmpty(args) ? "" : args + " ") +
                "--device=" + device.QuoteSpace();
        }

        public virtual Backend CreateBackend()
        {
            throw new NotImplementedException();
        }

        public virtual Backend CreateBackend(UnoConfig config)
        {
            return CreateBackend();
        }

        public virtual void Initialize(IEnvironment env)
        {
        }

        public virtual void Configure(ICompiler compiler)
        {
        }

        public virtual void DeleteOutdated(Disk disk, IEnvironment env)
        {
        }

        public virtual bool CanBuild(BuildFile file)
        {
            return !string.IsNullOrEmpty(file.BuildCommand);
        }

        public virtual bool CanRun(BuildFile file)
        {
            return !string.IsNullOrEmpty(file.RunCommand);
        }

        public virtual bool Build(Shell shell, BuildFile file, string args = null)
        {
            var filename = PrepareCommand(file.BuildCommand, file.RootDirectory, ref args);
            return shell.Run(filename, args, file.RootDirectory, RunFlags.Colors | RunFlags.Compact) == 0;
        }

        public virtual async Task<bool> Run(Shell shell, BuildFile file, string args = null, CancellationToken ct = default(CancellationToken))
        {
            var filename = PrepareCommand(file.RunCommand, file.RootDirectory, ref args);
            return await shell.Start(filename, args, file.RootDirectory, 0, null, ct) == 0;
        }

        static string PrepareCommand(string command, string workingDir, ref string args)
        {
            var filename = string.Concat(command, " ", args).SplitCommand(workingDir, out args);

            // Generated scripts may be readable even when direct execution is denied.
            if (Path.GetExtension(filename).Equals(".sh", StringComparison.OrdinalIgnoreCase))
            {
                args = filename.QuoteSpace() + (string.IsNullOrEmpty(args) ? "" : " " + args);
                filename = "sh";
            }

            return filename;
        }

        public override string ToString()
        {
            return Identifier;
        }
    }
}
