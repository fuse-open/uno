namespace Uno.Compiler.Foreign.Java
{
    internal enum JvmDialect
    {
        Java,
        Kotlin,
    }

    internal static class JvmDialectExtensions
    {
        public static bool IsKotlin(this JvmDialect dialect) => dialect == JvmDialect.Kotlin;

        public static string FileExtension(this JvmDialect dialect) => dialect.IsKotlin() ? "kt" : "java";

        public static string LanguageName(this JvmDialect dialect) => dialect.IsKotlin() ? "Kotlin" : "Java";
    }
}
