using OpenGL;
using Uno;
using Uno.Graphics;
using Uno.Graphics.Utils.Text;
using Uno.Platform;

public class TextScene : DemoScene
{
    public TextScene() : base("TEXT RENDERING") {}

    public override void Draw(double startTime, BitmapFont font, TextRenderer text)
    {
        var viewport = GL.GetInteger(GLInteger4Name.Viewport);
        float width = viewport.Z;
        float height = viewport.W;
        var stripe = new[]
        {
            float2(-0.95f, -0.65f), float2(0.95f, -0.65f), float2(0.95f, -0.35f),
            float2(-0.95f, -0.65f), float2(0.95f, -0.35f), float2(-0.95f, -0.35f)
        };
        draw
        {
            float2 position: vertex_attrib(stripe);
            VertexCount: 6;
            DepthTestEnabled: false;
            WriteDepth: false;
            CullFace: PolygonFace.None;
            ClipPosition: float4(position, 0, 1);
            PixelColor: float4(0.15f, 0.3f, 0.65f, 1);
        };

        if (text == null)
            return;

        float density = Displays.MainDisplay.Density;
        if (density < 1)
            density = 1;

        text.Begin(font);
        text.Scale = 3 * density;
        text.Color = float4(1, 0.85f, 0.2f, 1);
        text.WriteString(float2(12 * density, height * 0.25f), "LARGE TEXT");
        text.Scale = 2 * density;
        text.Color = float4(0.3f, 1, 0.8f, 1);
        string centered = "CENTERED TEXT";
        text.WriteString(float2((width - text.MeasureString(centered).X) / 2, height * 0.45f), centered);
        text.Scale = 1.5f * density;
        text.Color = float4(0.8f, 0.6f, 1, 1);
        string right = "RIGHT ALIGNED";
        text.WriteString(float2(width - text.MeasureString(right).X - 12 * density, height * 0.60f), right);
        text.Scale = 2 * density;
        text.Color = float4(1, 0.3f, 0.3f, 0.5f);
        text.WriteString(float2(12 * density, height * 0.75f), "HALF ALPHA");
        text.End();
    }
}
