namespace Uno.Compiler.API.Domain.AST.Expressions
{
    public sealed class AstConditionalAccess : AstExpression
    {
        public readonly AstExpression Receiver;
        public readonly string ReceiverName;
        public AstExpression Access;

        public override AstExpressionType ExpressionType => AstExpressionType.ConditionalAccess;

        public AstConditionalAccess(Source src, AstExpression receiver, string receiverName, AstExpression access)
            : base(src)
        {
            Receiver = receiver;
            ReceiverName = receiverName;
            Access = access;
        }
    }
}
