using Uno.Compiler.API;
using Uno.Compiler.API.Backends;
using Uno.Compiler.Backends.CPlusPlus;
using Uno.Compiler.Graphics.OpenGL;
using Uno.Compiler.Foreign;

namespace Uno.Build.Targets
{
    public class WebGLBuild : BuildTarget
    {
        public override string Identifier => "webgl";
        public override bool SupportsDeviceSelection => true;
        public override string Description => "C++/WebGL code and an Emscripten CMake project (experimental).";

        public override Backend CreateBackend()
        {
            return new CppBackend(new GLBackend(), new ForeignExtension());
        }

        public override void Initialize(IEnvironment env)
        {
            env.Define("WEBGL");
        }

        public override void Configure(ICompiler compiler)
        {
            if (compiler.Environment.IsDefined("GLES3"))
                compiler.Log.Warning("GLES3 is not implemented for WebGL; this target uses WebGL 1.");
        }
    }
}
