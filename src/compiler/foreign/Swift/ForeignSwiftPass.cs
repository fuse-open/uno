using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using Uno.Compiler.API;
using Uno.Compiler.API.Domain.Extensions;
using Uno.Compiler.API.Domain.IL;
using Uno.Compiler.API.Domain.IL.Members;
using Uno.Compiler.Backends.CPlusPlus;
using Uno.Compiler.Foreign.ObjC;

namespace Uno.Compiler.Foreign.Swift
{
    partial class ForeignSwiftPass : ForeignObjCPass
    {
        public ForeignSwiftPass(CppBackend backend)
            : base(backend)
        {
        }

        readonly Dictionary<DataType, SwiftFile> _files = new Dictionary<DataType, SwiftFile>();
        readonly HashSet<DataType> _objCIncludesSeen = new HashSet<DataType>();

        SwiftTypeMap _types;
        SwiftTypeMap Types => _types ?? (_types = new SwiftTypeMap(Essentials, ObjCObjectType, IntPtrType));

        protected override string ForeignLanguageName => "Swift";

        protected override bool AlwaysWrapBody => true;

        protected override void OnForeignFunction(Function f, List<string> annotations, string language)
        {
            EnsureInitialized(f.Source, f);
            ValidateFunction(f);

            Helpers.TryAddProperty(
                f.DeclaringType,
                "FileExtension",
                new Element(f.Source, "mm"));

            var file = GetFile(f.DeclaringType);

            Environment.Require(
                f.DeclaringType,
                "source.include",
                f.Source,
                file.BridgeHeaderName);

            foreach (var import in Helpers.GetForeignIncludes(f.DeclaringType, ForeignLanguageName))
                file.AddImport(import);

            if (_objCIncludesSeen.Add(f.DeclaringType))
            {
                var objCIncludes = Helpers.GetForeignIncludes(f.DeclaringType, "ObjC");

                if (objCIncludes.Count > 0)
                    Helpers.SourceInclude(objCIncludes, f.DeclaringType);
            }

            var foreignBody = Helpers.GetForeignCodeFromFunction(f);

            var body = Environment.Expand(
                f.Source,
                new ExpandInterceptor((m, e, c, mc) => SwiftInterceptEntity(f, m, e, c, mc)),
                foreignBody,
                false,
                f,
                Helpers.GetExternFunctionScopes(f));

            var usesThis = !f.IsStatic && foreignBody.Contains("_this");

            file.AddMethod(GenSwiftMethod(f, body, annotations, usesThis));

            Helpers.ReplaceBody(f, Preprocess(f.Source, WrapBody(f, foreignBody), f, Helpers.GetExternFunctionScopes(f)));
        }

        public override void End()
        {
            if (_files.Count == 0)
                return;

            EnsureSwiftModuleName();

            foreach (var file in _files.Values.OrderBy(x => x.BridgeHeaderName))
            {
                WriteSwiftFile(file);
                WriteBridgeHeader(file);

                if (file.HasBridge)
                    WriteBridgeImplementation(file);
            }

            WriteSwiftBridgingHeader();
        }

        void ValidateFunction(Function f)
        {
            if (Environment.IsLibrary)
                throw new Exception("Foreign Code Limitation: [Foreign(Language.Swift)] is not supported " +
                    "when building a library (-DLIBRARY), because Swift framework targets can not use a " +
                    "bridging header.\nFound in: " + f.FullName);

            if (f.DeclaringType.IsGenericType)
                throw new Exception("Foreign Code Limitation: The compiler cannot currently " +
                    "expose generic types to Swift.\nFound in: " + f.DeclaringType.FullName);

            if (!f.IsStatic && f.DeclaringType.IsStruct)
                throw new Exception("Foreign Code Limitation: Instance methods on structs can not " +
                    "be exposed to Swift.\nFound in: " + f.FullName);

            foreach (var p in f.Parameters)
                ValidateType(f, p.Type, "'" + p.UnoName + "'");

            ValidateType(f, f.ReturnType, "the return value");

            if (f.ReturnType.IsSubclassOfOrEqual(Essentials.Delegate))
                throw new Exception("Foreign Code Limitation: Swift foreign code can not return " +
                    "delegates.\nFound in: " + f.FullName);

            if (f.Parameters.Any(x => x.IsReference))
                throw new Exception("Foreign Code Limitation: Swift foreign code does not support " +
                    "out/ref parameters.\nFound in: " + f.FullName);
        }

        void ValidateType(Function f, DataType dt, string what)
        {
            SwiftTypeMap.Info info;
            string error;

            if (Types.TryGet(dt, out info, out error))
                return;

            throw new Exception("Foreign Code Limitation: " + error +
                " (" + what + ")\nFound in: " + f.FullName);
        }

        protected override string GetForeignBodyOverride(Function f, string[] foreignParamNames)
        {
            var file = GetFile(f.DeclaringType);
            var call = new StringBuilder("[" + file.ClassName + " " + MethodName(f));

            foreach (var name in foreignParamNames)
                call.Append(":" + name);

            call.Append("]");

            return f.ReturnType.IsVoid
                ? call + ";"
                : "return " + call + ";";
        }
    }
}
