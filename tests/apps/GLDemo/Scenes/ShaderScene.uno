using Uno.Diagnostics;
using Uno.Graphics.Utils.Text;

public class ShaderScene : DemoScene
{
    readonly DemoShaders _shaders;
    readonly bool _es300;

    public ShaderScene(DemoShaders shaders, bool es300)
        : base(es300
            ? (shaders.IsDesktop ? "GLSL 1.30 WAVES" : "GLSL ES 3.00 WAVES")
            : (shaders.IsDesktop ? "GLSL 1.20 WAVES" : "GLSL ES 1.00 WAVES"))
    {
        _shaders = shaders;
        _es300 = es300;
    }

    public override string Status { get { return _shaders.Status; } }

    public override void Draw(double startTime, BitmapFont font, TextRenderer text)
    {
        _shaders.Draw(_es300, (float)(Clock.GetSeconds() - startTime));
    }
}
