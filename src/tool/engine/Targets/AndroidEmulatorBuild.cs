using System.Runtime.InteropServices;
using Uno.Compiler.API;

namespace Uno.Build.Targets
{
    public class AndroidEmulatorBuild : AndroidBuild
    {
        static string DefaultArchitecture =>
            RuntimeInformation.OSArchitecture == Architecture.Arm64 ? "arm64-v8a" : "x86_64";

        public override string Identifier => "android-emu";
        public override string Description => $"C++/JNI/GLES2 code and APK. Runs on emulator ({DefaultArchitecture}).";

        public override void Initialize(IEnvironment env)
        {
            base.Initialize(env);
            env.Define("ANDROID_EMU");
            env.Set("android.emulator.defaultArchitecture", DefaultArchitecture);
        }
    }
}
