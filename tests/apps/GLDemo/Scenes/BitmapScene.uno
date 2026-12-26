using OpenGL;
using Uno;
using Uno.Graphics;
using Uno.Graphics.Utils;
using Uno.Graphics.Utils.Text;

public class BitmapScene : DemoScene
{
    texture2D _bitmapRgb;
    texture2D _bitmapRgba;

    public BitmapScene() : base("BITMAP TEXTURES") {}

    public override void Draw(double startTime, BitmapFont font, TextRenderer text)
    {
        if (_bitmapRgb == null)
            CreateBitmapTextures();

        DrawQuad(_bitmapRgb, -0.52f);
        DrawQuad(_bitmapRgba, 0.52f);
    }

    void DrawQuad(texture2D texture, float centerX)
    {
        var corners = new[]
        {
            float2(-1, -1), float2(1, -1), float2(1, 1),
            float2(-1, -1), float2(1, 1), float2(-1, 1)
        };
        var uv = new[]
        {
            float2(0, 0), float2(1, 0), float2(1, 1),
            float2(0, 0), float2(1, 1), float2(0, 1)
        };

        draw
        {
            float2 corner: vertex_attrib(corners);
            float2 texCoord: vertex_attrib(uv);
            SamplerState SamplerState: SamplerState.NearestClamp;
            VertexCount: 6;
            DepthTestEnabled: false;
            WriteDepth: false;
            CullFace: PolygonFace.None;
            ClipPosition: float4(corner.X * 0.35f + centerX, corner.Y * 0.30f - 0.5f, 0, 1);
            PixelColor: sample(texture, texCoord, SamplerState);
        };
    }

    void CreateBitmapTextures()
    {
        var bitmap = new Bitmap(int2(8, 8), Format.RGB888);
        for (int y = 0; y < 8; y++)
        for (int x = 0; x < 8; x++)
        {
            int i = (y * 8 + x) * 3;
            bitmap.Data[i] = (byte)(30 + x * 30);
            bitmap.Data[i + 1] = (byte)(30 + y * 28);
            bitmap.Data[i + 2] = (byte)(((x + y) % 2 == 0) ? 40 : 230);
        }

        var converted = bitmap.ToRGBA8888();
        for (int i = 0; i < converted.Data.Length; i += 4)
        {
            converted.Data[i] = (byte)(255 - converted.Data[i]);
            converted.Data[i + 2] = (byte)(255 - converted.Data[i + 2]);
        }

        _bitmapRgb = TextureLoader.Load2D(bitmap);
        _bitmapRgba = TextureLoader.Load2D(converted);

        GL.PixelStore(GLPixelStoreParameter.UnpackAlignment, 4);
    }
}
