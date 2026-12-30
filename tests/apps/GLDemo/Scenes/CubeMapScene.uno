using OpenGL;
using Uno;
using Uno.Graphics;
using Uno.Diagnostics;
using Uno.Graphics.Utils;
using Uno.Graphics.Utils.Text;

public class CubeMapScene : DemoScene
{
    readonly CubeScene _cube;
    textureCube _cubeMap;
    bool _cubeMapFailed;
    string _cubeMapStatus;

    public CubeMapScene(CubeScene cube) : base("CUBE MAP")
    {
        _cube = cube;
    }

    public override string Status { get { return _cubeMapStatus; } }

    public override void Draw(double startTime, BitmapFont font, TextRenderer text)
    {
        if (_cubeMapFailed)
            return;
        if (_cubeMap == null)
        {
            try
            {
                CreateCubeMap();
            }
            catch (Exception e)
            {
                _cubeMapFailed = true;
                _cubeMapStatus = "CUBE MAP SETUP FAILED";
                Log.Error("Cube map setup: " + e.Message);
                return;
            }
        }

        try
        {
            var cubeVertices = _cube.Vertices;
            var viewport = GL.GetInteger(GLInteger4Name.Viewport);
            float aspect = viewport.W > 0 ? (float)viewport.Z / viewport.W : 1;
            float distance = aspect < 1.0f ? 3.0f / aspect : 3.0f;
            float angle = (float)((Clock.GetSeconds() - startTime) * 0.7);
            var rotation = Matrix.Mul(Matrix.RotationY(angle), Matrix.RotationX(angle * 0.7f));
            var transform = Matrix.Mul(rotation, Matrix.Translation(0, 0, -distance),
                Matrix.PerspectiveRH(1.0f, aspect, 0.1f, 20.0f));

            var cubeMap = _cubeMap;

            draw
            {
                float3 position: vertex_attrib(cubeVertices);
                SamplerState SamplerState: SamplerState.LinearClamp;
                VertexCount: 36;
                DepthTestEnabled: true;
                WriteDepth: true;
                CullFace: PolygonFace.None;
                ClipPosition: Vector.Transform(float4(position, 1), transform);
                PixelColor: sample(cubeMap, position, SamplerState);
            };

            var error = GL.GetError();
            if (error != GLError.NoError)
            {
                _cubeMapFailed = true;
                _cubeMapStatus = "CUBE MAP GL ERROR";
                Log.Error("Cube map GL error: " + error);
            }
        }
        catch (Exception e)
        {
            _cubeMapFailed = true;
            _cubeMapStatus = "CUBE MAP DRAW FAILED";
            Log.Error("Cube map draw: " + e.Message);
        }
    }

    void CreateCubeMap()
    {
        // LoadCube expects six square faces in a horizontal strip, ordered +X,-X,+Y,-Y,+Z,-Z.
        var bitmap = new Bitmap(int2(96, 16), Format.RGBA8888);
        var colors = new[]
        {
            byte4(240, 70, 70, 255), byte4(70, 220, 100, 255),
            byte4(70, 130, 240, 255), byte4(240, 195, 65, 255),
            byte4(195, 75, 230, 255), byte4(65, 220, 225, 255)
        };

        for (int face = 0; face < 6; face++)
        for (int y = 0; y < 16; y++)
        for (int x = 0; x < 16; x++)
        {
            int i = (y * 96 + face * 16 + x) * 4;
            bool border = x == 0 || y == 0 || x == 15 || y == 15;
            bool marker = x > 3 && x < 12 && y > 3 && y < 12 && x <= y;
            bitmap.Data[i] = border ? (byte)255 : marker ? (byte)30 : colors[face].X;
            bitmap.Data[i + 1] = border ? (byte)255 : marker ? (byte)30 : colors[face].Y;
            bitmap.Data[i + 2] = border ? (byte)255 : marker ? (byte)30 : colors[face].Z;
            bitmap.Data[i + 3] = 255;
        }

        try
        {
            _cubeMap = TextureLoader.LoadCube(bitmap);
        }
        finally
        {
            GL.PixelStore(GLPixelStoreParameter.PackAlignment, 4);
            GL.PixelStore(GLPixelStoreParameter.UnpackAlignment, 4);
        }

        _cubeMapStatus = "SIX PROCEDURAL FACES";
    }
}
