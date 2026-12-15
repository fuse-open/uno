using System.Collections.Generic;
using System.Linq;
using Uno.Compiler.API.Domain.IL;

namespace Uno.Compiler.Foreign.Swift
{
    partial class ForeignSwiftPass
    {
        static readonly HashSet<string> SwiftKeywords = new HashSet<string>
        {
            "associatedtype", "class", "deinit", "enum", "extension", "fileprivate", "func",
            "import", "init", "inout", "internal", "let", "open", "operator", "private",
            "protocol", "public", "rethrows", "static", "struct", "subscript", "typealias",
            "var", "break", "case", "continue", "default", "defer", "do", "else",
            "fallthrough", "for", "guard", "if", "in", "repeat", "return", "switch", "where",
            "while", "as", "Any", "catch", "false", "is", "nil", "super", "self", "Self",
            "throw", "throws", "true", "try",
        };

        static string EscapeIdentifier(string name)
        {
            return SwiftKeywords.Contains(name)
                ? "`" + name + "`"
                : name;
        }

        internal static string Mangle(string name)
        {
            var sb = new System.Text.StringBuilder(name.Length);

            foreach (var c in name)
            {
                if (c == '_')
                    sb.Append("__");
                else if (char.IsLetterOrDigit(c))
                    sb.Append(c);
                else
                    sb.Append('_');
            }

            return sb.ToString();
        }

        static string MangleType(DataType dt)
        {
            return dt.IsArray
                ? MangleType(dt.ElementType) + "Array"
                : Mangle(dt.FullName);
        }

        static string NameSuffix(IEnumerable<DataType> parameterTypes)
        {
            var parts = parameterTypes.Select(MangleType).ToArray();

            return parts.Length == 0
                ? ""
                : "_" + string.Join("_", parts);
        }

        static string MethodName(Function f)
        {
            return "swift_" + Mangle(f.Name) + NameSuffix(f.Parameters.Select(x => x.Type));
        }
    }
}
