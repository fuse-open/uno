using System.Collections.Generic;

namespace Uno.Compiler.Foreign.Java
{
    internal static class KotlinIdentifiers
    {
        static readonly HashSet<string> Keywords = new HashSet<string>
        {
            "as", "break", "class", "continue", "do", "else", "false", "for", "fun",
            "if", "in", "interface", "is", "null", "object", "package", "return",
            "super", "this", "throw", "true", "try", "typealias", "typeof", "val",
            "var", "when", "while",
        };

        public static string Escape(string identifier)
        {
            return Keywords.Contains(identifier)
                ? "`" + identifier + "`"
                : identifier;
        }
    }
}
