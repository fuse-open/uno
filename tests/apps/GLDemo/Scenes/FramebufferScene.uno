using OpenGL;
using Uno;
using Uno.Graphics;
using Uno.Diagnostics;
using Uno.Graphics.Utils.Text;

public class FramebufferScene : DemoScene
{
    readonly CubeScene _cube;
    framebuffer _offscreen;
    bool _offscreenFailed;
    string _offscreenStatus;
    float2[] _alphaPane;
    float2[] _previewCorners;
    float2[] _previewUv;

    public FramebufferScene(CubeScene cube) : base("FRAMEBUFFER TEXTURE")
    {
        _cube = cube;
    }

    public override string Status { get { return _offscreenStatus; } }

    public override void Draw(double startTime, BitmapFont font, TextRenderer text)
    {
        if (_offscreenFailed)
            return;
        if (_offscreen == null)
        {
            try
            {
                _offscreen = new framebuffer(int2(256, 256), Format.RGBA8888, FramebufferFlags.DepthBuffer);
            }
            catch (Exception e)
            {
                _offscreenFailed = true;
                _offscreenStatus = "FBO SETUP FAILED";
                Log.Error("FBO setup: " + e.Message);
                return;
            }
        }

        var previousFramebuffer = GL.GetFramebufferBinding();
        var previousViewport = GL.GetInteger(GLInteger4Name.Viewport);
        var previousScissor = GL.GetInteger(GLInteger4Name.ScissorBox);
        try
        {
            GL.BindFramebuffer(GLFramebufferTarget.Framebuffer, _offscreen.RenderTarget.GLFramebufferHandle);
            GL.Viewport(0, 0, 256, 256);
            GL.Scissor(0, 0, 256, 256);

            var status = GL.CheckFramebufferStatus(GLFramebufferTarget.Framebuffer);
            if (status != GLFramebufferStatus.FramebufferComplete)
            {
                _offscreenFailed = true;
                _offscreenStatus = "FBO INCOMPLETE";
                Log.Error("FBO status: " + status);
                return;
            }

            GL.ClearColor(0.03f, 0.07f, 0.13f, 1);
            GL.ClearDepth(1);
            GL.DepthMask(true);
            GL.Clear(GLClearBufferMask.ColorBufferBit | GLClearBufferMask.DepthBufferBit);

            _cube.Draw(startTime, font, text);
            DrawAlphaPane();

            var error = GL.GetError();
            if (error == GLError.NoError)
                _offscreenStatus = "FBO COMPLETE  DEPTH + ALPHA";
            else
            {
                _offscreenStatus = "FBO GL ERROR";
                Log.Error("FBO GL error: " + error);
            }
        }
        catch (Exception e)
        {
            _offscreenFailed = true;
            _offscreenStatus = "FBO DRAW FAILED";
            Log.Error("FBO draw: " + e.Message);
        }
        finally
        {
            GL.BindFramebuffer(GLFramebufferTarget.Framebuffer, previousFramebuffer);
            GL.Viewport(previousViewport.X, previousViewport.Y, previousViewport.Z, previousViewport.W);
            GL.Scissor(previousScissor.X, previousScissor.Y, previousScissor.Z, previousScissor.W);
        }

        if (!_offscreenFailed)
        {
            try
            {
                DrawFramebufferQuad();

                var error = GL.GetError();
                if (error != GLError.NoError)
                {
                    _offscreenStatus = "FBO GL ERROR";
                    Log.Error("FBO display GL error: " + error);
                }
            }
            catch (Exception e)
            {
                _offscreenFailed = true;
                _offscreenStatus = "FBO DISPLAY FAILED";
                Log.Error("FBO display: " + e.Message);
            }
        }
    }

    void DrawAlphaPane()
    {
        if (_alphaPane == null)
            _alphaPane = new[]
            {
                float2(-0.8f, -0.7f), float2(0.8f, -0.7f), float2(0.8f, 0.05f),
                float2(-0.8f, -0.7f), float2(0.8f, 0.05f), float2(-0.8f, 0.05f)
            };

        draw
        {
            float2 position: vertex_attrib(_alphaPane);
            VertexCount: 6;
            DepthTestEnabled: true;
            WriteDepth: false;
            BlendEnabled: true;
            BlendSrc: BlendOperand.SrcAlpha;
            BlendDst: BlendOperand.OneMinusSrcAlpha;
            CullFace: PolygonFace.None;
            ClipPosition: float4(position, 0.93f, 1);
            PixelColor: float4(1, 0.18f, 0.3f, 0.45f);
        };
    }

    void DrawFramebufferQuad()
    {
        if (_previewCorners == null)
        {
            _previewCorners = new[]
            {
                float2(-1, -1), float2(1, -1), float2(1, 1),
                float2(-1, -1), float2(1, 1), float2(-1, 1)
            };
            _previewUv = new[]
            {
                float2(0, 0), float2(1, 0), float2(1, 1),
                float2(0, 0), float2(1, 1), float2(0, 1)
            };
        }

        var viewport = GL.GetInteger(GLInteger4Name.Viewport);
        float aspect = viewport.W > 0 ? (float)viewport.Z / viewport.W : 1;
        float halfWidth = 0.7f;
        float halfHeight = halfWidth * aspect;

        if (halfHeight > 0.65f)
        {
            halfHeight = 0.65f;
            halfWidth = halfHeight / aspect;
        }

        var texture = _offscreen.ColorBuffer;

        draw
        {
            float2 corner: vertex_attrib(_previewCorners);
            float2 texCoord: vertex_attrib(_previewUv);
            SamplerState SamplerState: SamplerState.LinearClamp;
            VertexCount: 6;
            DepthTestEnabled: false;
            WriteDepth: false;
            CullFace: PolygonFace.None;
            ClipPosition: float4(corner.X * halfWidth, corner.Y * halfHeight, 0, 1);
            PixelColor: sample(texture, texCoord, SamplerState);
        };
    }
}
