using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Xml.Linq;
using Uno.Compiler.API.Domain.IL;
using Uno.Compiler.API.Domain.IL.Expressions;
using Uno.Compiler.Backends.CPlusPlus;
using Uno.IO;

namespace Uno.Compiler.Foreign
{
    public class InlineNativeViewPass : Pass
    {
        readonly SourceBundle Bundle;
        readonly bool Swift;
        readonly bool Kotlin;

        class InlineViewBlock
        {
            public string Name;
            public string Id;
            public string Code;
            public string File;
            public int Line;
        }

        public InlineNativeViewPass(SourceBundle bundle, CppBackend backend, bool swift, bool kotlin)
            : base(backend)
        {
            Bundle = bundle;
            Swift = swift;
            Kotlin = kotlin;
        }

        public static string Normalize(string code)
        {
            return code.Replace("\r\n", "\n").Trim();
        }

        public static string NameOf(string code)
        {
            var hash = 2166136261u;
            foreach (var c in Normalize(code))
                hash = unchecked((hash ^ c) * 16777619u);
            return "fuse-inline-" + hash.ToString("x8");
        }

        static string IdOf(string name)
        {
            return name.Replace("-", "_").Replace(".", "_");
        }

        public override void Run()
        {
            var swift = new List<InlineViewBlock>();
            var kotlin = new List<InlineViewBlock>();
            var seen = new List<SourceBundle>();
            var toProcess = new List<SourceBundle> {Bundle};

            while (toProcess.Count > 0)
            {
                var bundle = toProcess[0];
                toProcess.RemoveAt(0);
                seen.Add(bundle);

                foreach (var ux in bundle.UXFiles)
                    Collect(Path.Combine(bundle.SourceDirectory, ux.NativePath), swift, kotlin);

                foreach (var p in bundle.References)
                    if (!seen.Contains(p))
                        toProcess.Add(p);
            }

            if (Swift && swift.Count > 0)
                WriteSwift(swift);

            if (Kotlin && kotlin.Count > 0)
                WriteKotlin(kotlin);
        }

        void Collect(string path, List<InlineViewBlock> swift, List<InlineViewBlock> kotlin)
        {
            if (!File.Exists(path))
                return;

            XDocument doc;
            try
            {
                var names = new System.Xml.NameTable();
                var manager = new System.Xml.XmlNamespaceManager(names);
                manager.AddNamespace("ux", "http://schemas.fusetools.com/ux");
                var context = new System.Xml.XmlParserContext(names, manager, null, System.Xml.XmlSpace.Preserve);
                using (var reader = System.Xml.XmlReader.Create(path, new System.Xml.XmlReaderSettings(), context))
                    doc = XDocument.Load(reader, LoadOptions.SetLineInfo);
            }
            catch (Exception)
            {
                return;
            }

            foreach (var e in doc.Descendants().ToList())
            {
                var kind = e.Name.LocalName;
                if (kind != "SwiftUI" && kind != "Compose")
                    continue;

                var code = Normalize(string.Concat(e.Nodes().OfType<XText>().Select(x => x.Value)));
                if (code.Length == 0)
                    continue;

                var name = e.Parent?.Attribute("ViewName")?.Value;
                if (string.IsNullOrEmpty(name))
                    name = NameOf(code);

                var info = (System.Xml.IXmlLineInfo) e;
                var block = new InlineViewBlock
                {
                    Name = name,
                    Id = IdOf(NameOf(code)),
                    Code = code,
                    File = path,
                    Line = info.HasLineInfo() ? info.LineNumber : 1
                };

                var list = kind == "SwiftUI" ? swift : kotlin;
                var existing = list.FirstOrDefault(x => x.Name == name);
                if (existing != null)
                {
                    if (existing.Code != code)
                        Log.Error("Inline " + kind + " views named '" + name + "' have different code (" + existing.File + ", " + path + ")");
                    continue;
                }

                list.Add(block);
            }
        }

        void WriteSwift(List<InlineViewBlock> blocks)
        {
            var sb = new StringBuilder();
            sb.AppendLine("import SwiftUI");
            sb.AppendLine();
            foreach (var b in blocks)
            {
                sb.AppendLine("struct FuseInline_" + b.Id + ": View {");
                sb.AppendLine("    @EnvironmentObject var data: PlatformViewData");
                sb.AppendLine("    var body: some View {");
                sb.AppendLine("#sourceLocation(file: \"" + b.File.Replace("\\", "/").Replace("\"", "\\\"") + "\", line: " + b.Line + ")");
                sb.AppendLine(b.Code);
                sb.AppendLine("#sourceLocation()");
                sb.AppendLine("    }");
                sb.AppendLine("}");
                sb.AppendLine();
            }
            sb.AppendLine("@objc(FuseInlinePlatformViews)");
            sb.AppendLine("final class FuseInlinePlatformViews: NSObject, PlatformViewSetup {");
            sb.AppendLine("    static func install() {");
            foreach (var b in blocks)
                sb.AppendLine("        PlatformViewRegistry.register(\"" + b.Name + "\", FuseInline_" + b.Id + "())");
            sb.AppendLine("    }");
            sb.AppendLine("}");

            var directory = Path.Combine(Environment.GetOutputPath("sourceDirectory"), "Foreign");
            Disk.WriteAllText(Path.Combine(directory, "FuseInlinePlatformViews.swift"), sb.ToString());
            Environment.Require("sourceFile", "Foreign/FuseInlinePlatformViews.swift");
        }

        void WriteKotlin(List<InlineViewBlock> blocks)
        {
            var sb = new StringBuilder();
            sb.AppendLine("package com.fuse.platformview");
            sb.AppendLine();
            sb.AppendLine("import androidx.compose.foundation.layout.*");
            sb.AppendLine("import androidx.compose.material3.*");
            sb.AppendLine("import androidx.compose.runtime.*");
            sb.AppendLine("import androidx.compose.runtime.livedata.observeAsState");
            sb.AppendLine("import com.fuse.android.kt.PlatformViewData");
            sb.AppendLine("import com.fuse.android.kt.PlatformViewRegistry");
            sb.AppendLine();
            sb.AppendLine("object GeneratedPlatformViews {");
            sb.AppendLine("    @JvmStatic");
            sb.AppendLine("    fun install() {");
            foreach (var b in blocks)
                sb.AppendLine("        PlatformViewRegistry.register(\"" + b.Name + "\") { data -> FuseInline_" + b.Id + "(data) }");
            sb.AppendLine("    }");
            sb.AppendLine("}");
            sb.AppendLine();
            foreach (var b in blocks)
            {
                sb.AppendLine("// " + b.File.Replace("\\", "/") + ":" + b.Line);
                sb.AppendLine("@Composable");
                sb.AppendLine("private fun FuseInline_" + b.Id + "(data: PlatformViewData) {");
                sb.AppendLine(b.Code);
                sb.AppendLine("}");
                sb.AppendLine();
            }

            var path = Environment.Combine(Environment.GetString("java.sourceDirectory"), "com/fuse/platformview/GeneratedPlatformViews.kt");
            Disk.WriteAllText(path, sb.ToString());
            Environment.Require("kotlin.enabled", "true");
        }
    }
}
