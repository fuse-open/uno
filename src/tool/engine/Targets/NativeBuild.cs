using Uno.Build.Targets.Generators;
using Uno.Compiler.API;
using Uno.Compiler.API.Backends;
using Uno.Compiler.Backends.CPlusPlus;
using Uno.Compiler.Graphics.OpenGL;
using Uno.Compiler.Foreign;

namespace Uno.Build.Targets
{
    public class NativeBuild : BuildTarget
    {
        public override string Identifier => "native";
        public override string FormerName => "cmake";
        public override string[] FormerNames => new[] {"cmake", "msvc"};
        public override string Description => "C++/GL code, CMake project and native executable.";

        public override Backend CreateBackend()
        {
            return new CppBackend(new GLBackend(), new ForeignExtension());
        }

        public override void Initialize(IEnvironment env)
        {
            env.Define("NATIVE");
        }

        public override void Configure(ICompiler compiler)
        {
            if (compiler.Environment.IsDefined("GLES3") && compiler.Environment.IsDefined("HOST_OSX"))
                compiler.Log.Warning("GLES3 is not implemented for native macOS; this target uses the legacy OpenGL context.");

            new CMakeGenerator(compiler.Environment).Configure();
        }
    }
}
