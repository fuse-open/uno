namespace Uno.Compiler.API.Domain.AST.Statements
{
    public sealed class AstUsing : AstStatement
    {
        public readonly AstStatement Initializer;
        public readonly AstStatement OptionalBody;

        // Intentionally not serialized.
        public readonly bool IsDeclaration;

        public override AstStatementType StatementType => AstStatementType.Using;

        public AstUsing(Source src, AstStatement initializer, AstStatement optionalBody, bool isDeclaration = false)
            : base(src)
        {
            Initializer = initializer;
            OptionalBody = optionalBody;
            IsDeclaration = isDeclaration;
        }
    }
}
