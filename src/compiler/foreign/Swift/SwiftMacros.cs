using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using Uno.Compiler.API.Domain.IL;
using Uno.Compiler.API.Domain.IL.Members;
using Uno.Compiler.API.Domain.IL.Types;
using Uno.IO;

namespace Uno.Compiler.Foreign.Swift
{
    partial class ForeignSwiftPass
    {
        string SwiftInterceptEntity(Function context, string macroText, string expansionResult, object entity, Macros.MacroCall call)
        {
            switch (entity)
            {
                case DataType dt when call.Method == null:
                    return Types.Get(dt).Swift;

                case Field field:
                    return GenFieldBridge(context, field, macroText, call.Arguments);

                case Property property:
                    return GenPropertyBridge(context, property, macroText, call.Arguments);

                case Function function:
                    return GenCallBridge(context, function, call.Arguments);

                case ArrayType arrayType:
                    return GenArrayBridge(context, arrayType, macroText, call.Arguments);

                default:
                    throw new Exception("Foreign Swift code: unsupported UXL macro '{" + macroText + "}'.");
            }
        }

        static bool IsSetter(string macroText) =>
            macroText.Contains(":set(", StringComparison.InvariantCultureIgnoreCase);

        string GenFieldBridge(Function context, Field field, string macroText, List<string> callArgs) =>
            GenMemberBridge(context, field.DeclaringType, field.UnoName, field.IsStatic, field.ReturnType, macroText, callArgs);

        string GenPropertyBridge(Function context, Property property, string macroText, List<string> callArgs) =>
            GenMemberBridge(context, property.DeclaringType, property.UnoName, property.IsStatic, property.ReturnType, macroText, callArgs);

        string GenMemberBridge(Function context, DataType owner, string name, bool isStatic, DataType type, string macroText, List<string> callArgs)
        {
            callArgs = callArgs ?? new List<string>();

            var isGetter = !IsSetter(macroText);
            var argNames = BridgeArgNames(callArgs.Count);
            var target = isStatic
                ? owner.FullName + "." + name
                : owner.FullName + ":Of(" + argNames[0] + ")." + name;
            var accessor = isGetter
                ? isStatic ? "" : ":get()"
                : ":set(" + argNames[isStatic ? 0 : 1] + ")";
            var macro = "@{" + target + accessor + "}";

            var parameters = new List<DataType>();

            if (!isStatic)
                parameters.Add(owner);

            if (!isGetter)
                parameters.Add(type);

            var nameHint = "callUno_" + Mangle(name) + (isGetter ? "_get" : "_set");

            return AddBridgeMethod(context, owner, nameHint, macro, parameters, argNames, callArgs, isGetter ? type : Essentials.Void);
        }

        string GenCallBridge(Function context, Function function, List<string> callArgs)
        {
            callArgs = callArgs ?? new List<string>();

            var argNames = BridgeArgNames(callArgs.Count);
            var isStatic = function.IsStatic;
            var offset = isStatic ? 0 : 1;

            var callTypes = function.Parameters.Select(x => x.Type.FullName);
            var callArguments = argNames.Skip(offset);

            string macro;

            if (function.IsConstructor)
            {
                macro = "@{" + function.DeclaringType.FullName + "(" + string.Join(",", callTypes) + "):new(" +
                    string.Join(",", callArguments) + ")}";
            }
            else
            {
                var of = isStatic
                    ? ""
                    : ":of(" + argNames[0] + ")";

                macro = "@{" + function.DeclaringType.FullName + of + "." + function.UnoName +
                    "(" + string.Join(",", callTypes) + "):call(" + string.Join(",", callArguments) + ")}";
            }

            var parameters = new List<DataType>();

            if (!isStatic)
                parameters.Add(function.DeclaringType);

            parameters.AddRange(function.Parameters.Select(x => x.Type));

            return AddBridgeMethod(context, function.DeclaringType, "callUno_" + Mangle(function.UnoName),
                macro, parameters, argNames, callArgs, function.ReturnType);
        }

        string GenArrayBridge(Function context, ArrayType arrayType, string macroText, List<string> callArgs)
        {
            callArgs = callArgs ?? new List<string>();

            var isGetter = !IsSetter(macroText);
            var argNames = BridgeArgNames(callArgs.Count);
            var typeName = arrayType.ElementType.FullName + "[]";

            var macro = isGetter
                ? "@{" + typeName + ":Of(" + argNames[0] + ").Get(" + argNames[1] + ")}"
                : "@{" + typeName + ":Of(" + argNames[0] + ").Set(" + argNames[1] + "," + argNames[2] + ")}";

            var parameters = new List<DataType> { arrayType, Essentials.Int };

            if (!isGetter)
                parameters.Add(arrayType.ElementType);

            var returnType = isGetter ? arrayType.ElementType : Essentials.Void;
            var nameHint = "callUno_" + MangleType(arrayType.ElementType) + "Array_" + (isGetter ? "get" : "set");

            return AddBridgeMethod(context, arrayType, nameHint, macro, parameters, argNames, callArgs, returnType);
        }

        static string[] BridgeArgNames(int count)
        {
            var result = new string[count];

            for (var i = 0; i < count; i++)
                result[i] = "__a" + i;

            return result;
        }

        string AddBridgeMethod(
            Function context,
            DataType owner,
            string nameHint,
            string unoMacro,
            List<DataType> parameterTypes,
            string[] argNames,
            List<string> callArgs,
            DataType returnType)
        {
            var file = GetFile(context.DeclaringType);

            if (owner != context.DeclaringType)
                nameHint = Mangle(owner.FullName) + "_" + nameHint;

            var name = file.AllocateBridgeName(nameHint + NameSuffix(parameterTypes));

            var signature = new StringBuilder("+ (" + Types.Get(returnType).ObjC + ")" + name);

            for (var i = 0; i < parameterTypes.Count; i++)
            {
                signature.Append(i == 0 ? "" : " ")
                    .Append(":(")
                    .Append(Types.Get(parameterTypes[i]).ObjC)
                    .Append(")")
                    .Append(argNames[i]);
            }

            var swiftLabels = string.Concat(Enumerable.Repeat("_:", parameterTypes.Count));
            var declaration = signature + " NS_SWIFT_NAME(" + name + "(" + swiftLabels + "));";

            var expanded = Preprocess(
                context.Source,
                unoMacro,
                null,
                Helpers.GetExternFunctionScopes(context));

            string implementation;

            using (var tw = new StringWriter())
            {
                using (var ftw = new TextFormatter(tw))
                {
                    ftw.WriteLine(signature.ToString());
                    ftw.Indent("{");
                    ftw.WriteLine("@autoreleasepool");
                    ftw.Indent("{");
                    ftw.WriteLines(returnType.IsVoid ? expanded + ";" : "return " + expanded + ";");
                    ftw.Unindent("}");
                    ftw.Unindent("}");
                }

                implementation = tw.ToString();
            }

            file.AddBridge(declaration, implementation);

            return file.BridgeClassName + "." + name + "(" + string.Join(", ", callArgs) + ")";
        }
    }
}
