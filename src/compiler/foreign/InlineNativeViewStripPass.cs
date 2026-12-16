using Uno.Compiler.API.Domain.IL;
using Uno.Compiler.API.Domain.IL.Expressions;
using Uno.Compiler.Backends.CPlusPlus;

namespace Uno.Compiler.Foreign
{
    public class InlineNativeViewStripPass : Pass
    {
        public const string Marker = "\u0001";

        public InlineNativeViewStripPass(CppBackend backend)
            : base(backend)
        {
        }

        public override void End(ref Expression e, ExpressionUsage u)
        {
            var set = e as SetProperty;
            if (set == null ||
                set.Property.Name != "Code" ||
                set.Property.DeclaringType.FullName != "Fuse.Controls.InlineViewCode")
                return;

            var constant = set.Value as Constant;
            var code = constant?.Value as string;
            if (code == null || code.StartsWith(Marker))
                return;

            set.Value = new Constant(constant.Source, constant.ValueType, Marker + InlineNativeViewPass.NameOf(code));
        }
    }
}
