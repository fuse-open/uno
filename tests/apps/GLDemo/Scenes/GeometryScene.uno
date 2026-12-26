using OpenGL;
using Uno;
using Uno.Graphics;
using Uno.Graphics.Utils.Text;

public class GeometryScene : DemoScene
{
    texture2D _rgb;
    texture2D _rgba;

    public GeometryScene() : base("GEOMETRY AND TEXTURES") {}

    public texture2D Rgb
    {
        get
        {
            if (_rgb == null) CreateTextures();

            return _rgb;
        }
    }

    public override void Draw(double startTime, BitmapFont font, TextRenderer text)
    {
        if (_rgb == null)
            CreateTextures();

        var triangle = new[] { float2(-0.7f, 0.1f), float2(0.7f, 0.1f), float2(0, 0.85f) };
        var colors = new[] { float4(1, 0, 0, 1), float4(0, 1, 0, 1), float4(0, 0, 1, 1) };

        draw
        {
            float2 position: vertex_attrib(triangle);
            float4 color: vertex_attrib(colors);
            VertexCount: 3;
            DepthTestEnabled: false;
            WriteDepth: false;
            CullFace: PolygonFace.None;
            ClipPosition: float4(position, 0, 1);
            PixelColor: color;
        };

        DrawQuad(_rgb, -0.52f);
        DrawQuad(_rgba, 0.52f);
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

    void CreateTextures()
    {
        const int width = 7;
        const int height = 5;
        var rgbPixels = new byte[width * height * 3];
        var rgbaPixels = new byte[width * height * 4];

        for (int y = 0; y < height; y++)
        for (int x = 0; x < width; x++)
        {
            int rgb = (y * width + x) * 3;
            int rgba = (y * width + x) * 4;

            rgbPixels[rgb] = (byte)(25 + x * 35);
            rgbPixels[rgb + 1] = (byte)(25 + y * 50);
            rgbPixels[rgb + 2] = (byte)(((x + y) % 2 == 0) ? 220 : 40);

            rgbaPixels[rgba] = (byte)(((x + y) % 2 == 0) ? 255 : 35);
            rgbaPixels[rgba + 1] = (byte)(20 + x * 35);
            rgbaPixels[rgba + 2] = (byte)(220 - y * 40);
            rgbaPixels[rgba + 3] = 255;
        }

        // RGB rows are 21 bytes wide, so the default four-byte alignment is wrong.
        GL.PixelStore(GLPixelStoreParameter.UnpackAlignment, 1);
        _rgb = new texture2D(int2(width, height), Format.RGB888, false);
        _rgb.Update(rgbPixels);
        GL.PixelStore(GLPixelStoreParameter.UnpackAlignment, 4);

        _rgba = new texture2D(int2(width, height), Format.RGBA8888, false);
        _rgba.Update(rgbaPixels);
    }
}
