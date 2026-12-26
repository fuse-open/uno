using OpenGL;
using Uno;
using Uno.Graphics;
using Uno.Diagnostics;
using Uno.Graphics.Utils.Text;
using Uno.Platform;

public class SamplingScene : DemoScene
{
    texture2D _samplePot;
    texture2D _sampleNpot;
    float2[] _tileCorners;
    float2[] _tileUv;
    bool _mipmapReady;
    bool _samplingFailed;
    string _samplingStatus;

    public SamplingScene() : base("TEXTURE SAMPLING") {}

    public override string Status { get { return _samplingStatus; } }

    public override void Draw(double startTime, BitmapFont font, TextRenderer text)
    {
        if (_samplingFailed)
            return;
        if (_samplePot == null)
        {
            try
            {
                CreateSamplingTextures();
            }
            catch (Exception e)
            {
                _samplingFailed = true;
                _samplingStatus = "TEXTURE SETUP FAILED";
                Log.Error("Texture sampling setup: " + e.Message);
                return;
            }
        }

        try
        {
            var viewport = GL.GetInteger(GLInteger4Name.Viewport);
            if (viewport.Z <= 0 || viewport.W <= 0)
                return;

            float tilePixels = Math.Floor(Math.Min(240f, Math.Min(viewport.Z * 0.42f, viewport.W * 0.32f)));
            float halfWidth = tilePixels / viewport.Z;
            float halfHeight = tilePixels / viewport.W;
            float uvScale = tilePixels / 40f;

            float leftX = SnapCenter(-0.48f, viewport.Z, tilePixels);
            float rightX = SnapCenter(0.48f, viewport.Z, tilePixels);
            float topY = SnapCenter(0.40f, viewport.W, tilePixels);
            float bottomY = SnapCenter(-0.40f, viewport.W, tilePixels);

            DrawSamplingTile(_samplePot, SamplerState.NearestWrap, leftX, topY, halfWidth, halfHeight, uvScale);
            DrawSamplingTile(_samplePot, SamplerState.LinearWrap, rightX, topY, halfWidth, halfHeight, uvScale);
            DrawSamplingTile(_samplePot, _mipmapReady ? SamplerState.TrilinearWrap : SamplerState.LinearWrap,
                leftX, bottomY, halfWidth, halfHeight, uvScale);
            DrawSamplingTile(_sampleNpot, SamplerState.NearestClamp, rightX, bottomY, halfWidth, halfHeight, 1);

            if (text != null)
            {
                float density = Displays.MainDisplay.Density;
                if (density < 1)
                    density = 1;
                text.Begin(font);
                text.Scale = 1.5f * density;
                text.Color = float4(1, 1, 1, 1);
                DrawSamplingLabel(text, "POT NEAREST", leftX, topY - halfHeight, viewport, density);
                DrawSamplingLabel(text, "POT LINEAR", rightX, topY - halfHeight, viewport, density);
                DrawSamplingLabel(text, _mipmapReady ? "POT MIPMAP" : "MIPMAP SKIPPED", leftX, bottomY - halfHeight, viewport, density);
                DrawSamplingLabel(text, "NPOT 7X5 CLAMP", rightX, bottomY - halfHeight, viewport, density);
                text.End();
            }

            var error = GL.GetError();
            if (error != GLError.NoError)
            {
                _samplingStatus = "SAMPLING GL ERROR";
                Log.Error("Texture sampling GL error: " + error);
            }
        }
        catch (Exception e)
        {
            _samplingFailed = true;
            _samplingStatus = "SAMPLING FAILED";
            Log.Error("Texture sampling: " + e.Message);
        }
    }

    static float SnapCenter(float position, int viewportPixels, float tilePixels)
    {
        float edge = Math.Floor(viewportPixels * (position + 1) * 0.5f + (1.0f - tilePixels) * 0.5f);
        return (edge + tilePixels * 0.5f) * 2 / viewportPixels - 1;
    }

    void DrawSamplingLabel(TextRenderer text, string label, float centerX, float bottom, int4 viewport, float density)
    {
        float x = viewport.Z * (centerX + 1) * 0.5f;
        float y = viewport.W * (1 - bottom) * 0.5f + 7 * density;
        text.WriteString(float2(x - text.MeasureString(label).X * 0.5f, y), label);
    }

    void DrawSamplingTile(texture2D texture, SamplerState filter, float centerX, float centerY,
        float halfWidth, float halfHeight, float uvScale)
    {
        if (_tileCorners == null)
        {
            _tileCorners = new[]
            {
                float2(-1, -1), float2(1, -1), float2(1, 1),
                float2(-1, -1), float2(1, 1), float2(-1, 1)
            };
            _tileUv = new[]
            {
                float2(0, 0), float2(1, 0), float2(1, 1),
                float2(0, 0), float2(1, 1), float2(0, 1)
            };
        }

        draw
        {
            float2 corner: vertex_attrib(_tileCorners);
            float2 texCoord: vertex_attrib(_tileUv);
            SamplerState SamplerState: filter;
            VertexCount: 6;
            DepthTestEnabled: false;
            WriteDepth: false;
            CullFace: PolygonFace.None;
            ClipPosition: float4(corner.X * halfWidth + centerX, corner.Y * halfHeight + centerY, 0, 1);
            PixelColor: sample(texture, texCoord * uvScale, SamplerState);
        };
    }

    void CreateSamplingTextures()
    {
        var potPixels = new byte[64 * 64 * 4];
        for (int y = 0; y < 64; y++)
        for (int x = 0; x < 64; x++)
        {
            int i = (y * 64 + x) * 4;
            bool light = ((x / 16 + y / 16) % 2) == 0;
            potPixels[i] = (byte)(light ? 255 : 20);
            potPixels[i + 1] = (byte)(light ? 210 : 50);
            potPixels[i + 2] = (byte)(light ? 65 : 200);
            potPixels[i + 3] = 255;
        }

        _samplePot = new texture2D(int2(64, 64), Format.RGBA8888, true);
        _samplePot.Update(potPixels);
        try
        {
            _samplePot.GenerateMipmap();
            var mipError = GL.GetError();
            _mipmapReady = mipError == GLError.NoError;
            if (!_mipmapReady)
                Log.Error("Texture mipmap generation: " + mipError);
        }
        catch (Exception e)
        {
            Log.Error("Texture mipmap generation: " + e.Message);
        }

        _samplingStatus = _mipmapReady ? "POT 64X64 + NPOT 7X5" : "MIPMAP SKIPPED";

        var npotPixels = new byte[7 * 5 * 4];
        for (int y = 0; y < 5; y++)
        for (int x = 0; x < 7; x++)
        {
            int i = (y * 7 + x) * 4;
            npotPixels[i] = (byte)(30 + x * 35);
            npotPixels[i + 1] = (byte)(30 + y * 48);
            npotPixels[i + 2] = (byte)(((x + y) % 2 == 0) ? 240 : 40);
            npotPixels[i + 3] = 255;
        }
        _sampleNpot = new texture2D(int2(7, 5), Format.RGBA8888, false);
        _sampleNpot.Update(npotPixels);
    }
}
