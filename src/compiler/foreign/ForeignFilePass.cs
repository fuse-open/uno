using System;
using System.Collections.Generic;
using System.IO;
using System.Text.RegularExpressions;
using Uno.Compiler.API.Domain.Extensions;
using Uno.Compiler.API.Domain.IL;
using Uno.Compiler.Backends.CPlusPlus;
using Uno.Compiler.Foreign.ObjC;
using Uno.IO;

namespace Uno.Compiler.Foreign
{
    public class ForeignFilePass : Pass
    {
        readonly SourceBundle Bundle;
        readonly ExtensionRoot Extensions;
        readonly CppBackend Backend;

        public ForeignFilePass(
            ExtensionRoot extensions,
            SourceBundle bundle,
            CppBackend backend)
            : base(backend)
        {
            Extensions = extensions;
            Bundle = bundle;
            Backend = backend;
        }

        public override void Run()
        {
            var seen = new List<SourceBundle>();
            var toProcess = new List<SourceBundle> {Bundle};

            while (toProcess.Count > 0)
            {
                var bundle = toProcess[0];
                toProcess.RemoveAt(0);
                seen.Add(bundle);

                foreach (var f in bundle.ForeignSourceFiles)
                {
                    if (f.SourceKind != ForeignItem.Kind.Unknown &&
                        Environment.Test(bundle.Source, f.Condition))
                    {
                        var originalSource = new Source(bundle, bundle.SourceDirectory.TrimEnd(Path.DirectorySeparatorChar) + Path.DirectorySeparatorChar);
                        var copyFileType = f.GetCopyFileType();
                        Extensions.CopyFiles.Add(new CopyFile(
                            new SourceValue(originalSource, f.UnixPath),
                            CopyFileFlags.ProcessFile,
                            GetRequiredDestination(f, originalSource),
                            new SourceValue(originalSource, f.Condition),
                            new SourceValue(originalSource, copyFileType),
                            x => Preprocess(f, x)));
                        if (!string.IsNullOrEmpty(copyFileType))
                           Environment.Require(copyFileType, new SourceValue(originalSource, f.UnixPath));
                    }
                }

                foreach (var p in bundle.References)
                    if (!seen.Contains(p))
                        toProcess.Add(p);
            }
        }

        string Preprocess(ForeignItem f, string code)
        {
            switch (f.SourceKind)
            {
                case ForeignItem.Kind.ObjCHeader:
                case ForeignItem.Kind.ObjCSource:
                    return new ForeignObjCPass(Backend).Preprocess(new Source(f.UnixPath), code);
                case ForeignItem.Kind.Java:
                default: return code;
            }
        }

        SourceValue? GetRequiredDestination(ForeignItem fsource, Source projectSource)
        {
            if (fsource.SourceKind != ForeignItem.Kind.Java && fsource.SourceKind != ForeignItem.Kind.Kotlin)
                return null;

            var sourceDirectory = Environment.GetString("java.sourceDirectory");
            if (string.IsNullOrEmpty(sourceDirectory))
                return null;

            var fullSourcePath = fsource.UnixPath.UnixToNative()
                    .ToFullPath(projectSource.Bundle.SourceDirectory);
            var packageName = GetPackageName(fullSourcePath, fsource.SourceKind);
            return new SourceValue(projectSource, sourceDirectory + "/" + packageName.Replace('.', '/') + Path.GetFileName(fsource.UnixPath));
        }

        static string GetPackageName(string path, ForeignItem.Kind kind)
        {
            var code = Regex.Replace(File.ReadAllText(path), @"/\*.*?\*/|//[^\n]*", "", RegexOptions.Singleline);
            var match = Regex.Match(code, @"^\s*package\s+([\w.]+)\s*(;?)", RegexOptions.Multiline);

            if (!match.Success)
                return "";

            if (kind == ForeignItem.Kind.Java && match.Groups[2].Length == 0)
                throw new Exception("Foreign Code Error: Malformed java package line. Missing semicolon");

            return match.Groups[1].Value + ".";
        }
    }
}
