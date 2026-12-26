using OpenGL;
using Uno;
using Uno.Diagnostics;
using Uno.Graphics;
using Uno.Graphics.Utils.Text;

public class CubeScene : DemoScene
{
    readonly GeometryScene _geometry;
    float3[] _cube;
    float2[] _cubeUv;

    public CubeScene(GeometryScene geometry) : base("ROTATING CUBE")
    {
        _geometry = geometry;
    }

    public float3[] Vertices
    {
        get
        {
            if (_cube == null) CreateCube();
            return _cube;
        }
    }

    public override void Draw(double startTime, BitmapFont font, TextRenderer text)
    {
        if (_cube == null)
            CreateCube();

        var rgb = _geometry.Rgb;

        var viewport = GL.GetInteger(GLInteger4Name.Viewport);
        float aspect = viewport.W > 0 ? (float)viewport.Z / viewport.W : 1.0f;
        float distance = aspect < 1.0f ? 3.0f / aspect : 3.0f;
        float angle = (float)((Clock.GetSeconds() - startTime) * 0.7);
        var transform = Matrix.Mul(
            Matrix.RotationY(angle),
            Matrix.RotationX(angle * 0.7f),
            Matrix.Translation(0, 0, -distance),
            Matrix.PerspectiveRH(1.0f, aspect, 0.1f, 20.0f));

        draw
        {
            float3 position: vertex_attrib(_cube);
            float2 texCoord: vertex_attrib(_cubeUv);
            SamplerState SamplerState: SamplerState.NearestClamp;
            VertexCount: 36;
            DepthTestEnabled: true;
            WriteDepth: true;
            CullFace: PolygonFace.None;
            ClipPosition: Vector.Transform(float4(position, 1), transform);
            PixelColor: sample(rgb, texCoord, SamplerState);
        };
    }

    void CreateCube()
    {
        _cube = new float3[36];
        _cubeUv = new float2[36];

        var normals = new[]
        {
            float3(0, 0, 1), float3(0, 0, -1), float3(1, 0, 0),
            float3(-1, 0, 0), float3(0, 1, 0), float3(0, -1, 0)
        };
        var rights = new[]
        {
            float3(1, 0, 0), float3(-1, 0, 0), float3(0, 0, -1),
            float3(0, 0, 1), float3(1, 0, 0), float3(1, 0, 0)
        };
        var ups = new[]
        {
            float3(0, 1, 0), float3(0, 1, 0), float3(0, 1, 0),
            float3(0, 1, 0), float3(0, 0, -1), float3(0, 0, 1)
        };

        for (int face = 0; face < 6; face++)
        {
            var center = normals[face] * 0.6f;
            var right = rights[face] * 0.6f;
            var up = ups[face] * 0.6f;
            int i = face * 6;

            _cube[i] = center - right - up;
            _cube[i + 1] = center + right - up;
            _cube[i + 2] = center + right + up;
            _cube[i + 3] = _cube[i];
            _cube[i + 4] = _cube[i + 2];
            _cube[i + 5] = center - right + up;

            _cubeUv[i] = float2(0, 0);
            _cubeUv[i + 1] = float2(1, 0);
            _cubeUv[i + 2] = float2(1, 1);
            _cubeUv[i + 3] = float2(0, 0);
            _cubeUv[i + 4] = float2(1, 1);
            _cubeUv[i + 5] = float2(0, 1);
        }
    }
}
