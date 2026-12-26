using OpenGL;
using Uno;
using Uno.Graphics;

public class DemoShaders
{
    const string VertexLegacy = "attribute vec2 aPosition;\n"
        + "varying vec2 vUv;\n"
        + "void main() { vUv = aPosition * 0.5 + 0.5; gl_Position = vec4(aPosition, 0.0, 1.0); }\n";
    const string FragmentLegacy = "varying vec2 vUv; uniform float uTime;\n"
        + "void main() { float w = sin(vUv.x * 13.0 + uTime) * cos(vUv.y * 11.0 - uTime);"
        + " gl_FragColor = vec4(0.5 + 0.5 * w, vUv.y, 0.5 + 0.5 * sin(uTime + vUv.x * 8.0), 1.0); }\n";
    const string VertexModern = "in vec2 aPosition;\n"
        + "out vec2 vUv;\n"
        + "void main() { vUv = aPosition * 0.5 + 0.5; gl_Position = vec4(aPosition, 0.0, 1.0); }\n";
    const string FragmentModern = "in vec2 vUv; uniform float uTime; out vec4 fragColor;\n"
        + "void main() { float w = sin(vUv.x * 13.0 + uTime) * cos(vUv.y * 11.0 - uTime);"
        + " fragColor = vec4(0.5 + 0.5 * w, vUv.y, 0.5 + 0.5 * sin(uTime + vUv.x * 8.0), 1.0); }\n";

    const string Vertex100 = "#version 100\n" + VertexLegacy;
    const string Fragment100 = "#version 100\nprecision mediump float;\n" + FragmentLegacy;
    const string Vertex300 = "#version 300 es\n" + VertexModern;
    const string Fragment300 = "#version 300 es\nprecision mediump float;\n" + FragmentModern;
    const string Vertex120 = "#version 120\n" + VertexLegacy;
    const string Fragment120 = "#version 120\n" + FragmentLegacy;
    const string Vertex130 = "#version 130\n" + VertexModern;
    const string Fragment130 = "#version 130\n" + FragmentModern;

    public bool IsDesktop { get; private set; }
    VertexBuffer _vertices;
    GLProgramHandle _es100;
    GLProgramHandle _es300;
    bool _tried100;
    bool _tried300;
    string _error100;
    string _error300;

    public string Status { get; private set; }

    public DemoShaders()
    {
        string version = GL.GetString(GLStringName.Version) ?? "";
        IsDesktop = !version.StartsWith("OpenGL ES") && !version.StartsWith("WebGL");
    }

    public void Draw(bool useEs300, float time)
    {
        if (useEs300 && !_tried300)
        {
            _tried300 = true;
            _es300 = IsDesktop ? Compile(Vertex130, Fragment130) : Compile(Vertex300, Fragment300);
            if (_es300 == GLProgramHandle.Zero)
                _error300 = IsDesktop ? "GLSL 1.30 SHADER UNAVAILABLE (SEE LOG)"
                    : "ES 3.00 SHADER UNAVAILABLE (SEE LOG)";
        }
        else if (!useEs300 && !_tried100)
        {
            _tried100 = true;
            _es100 = IsDesktop ? Compile(Vertex120, Fragment120) : Compile(Vertex100, Fragment100);
            if (_es100 == GLProgramHandle.Zero)
                _error100 = IsDesktop ? "GLSL 1.20 SHADER UNAVAILABLE (SEE LOG)"
                    : "ES 1.00 SHADER UNAVAILABLE (SEE LOG)";
        }

        Status = useEs300 ? _error300 : _error100;

        var program = useEs300 ? _es300 : _es100;
        if (program == GLProgramHandle.Zero)
            return;

        if (_vertices == null)
            _vertices = new VertexBuffer(new[]
            {
                float2(-0.9f, -0.65f), float2(0.9f, -0.65f), float2(0.9f, 0.65f),
                float2(-0.9f, -0.65f), float2(0.9f, 0.65f), float2(-0.9f, 0.65f)
            }, BufferUsage.Immutable);

        GL.Disable(GLEnableCap.DepthTest);
        GL.Disable(GLEnableCap.Blend);
        GL.Disable(GLEnableCap.CullFace);
        GL.DepthMask(false);
        GL.UseProgram(program);
        GL.BindBuffer(GLBufferTarget.ArrayBuffer, _vertices.GLBufferHandle);

        int position = GL.GetAttribLocation(program, "aPosition");
        int uniform = GL.GetUniformLocation(program, "uTime");
        GL.Uniform1(uniform, time);
        GL.EnableVertexAttribArray(position);
        GL.VertexAttribPointer(position, 2, GLDataType.Float, false, 0, 0);
        GL.DrawArrays(GLPrimitiveType.Triangles, 0, 6);
        GL.DisableVertexAttribArray(position);
        GL.BindBuffer(GLBufferTarget.ArrayBuffer, GLBufferHandle.Zero);
        GL.UseProgram(GLProgramHandle.Zero);
        GL.DepthMask(true);
    }

    static GLProgramHandle Compile(string vertexSource, string fragmentSource)
    {
        var vertex = GL.CreateShader(GLShaderType.VertexShader);
        var fragment = GL.CreateShader(GLShaderType.FragmentShader);
        var program = GLProgramHandle.Zero;
        try
        {
            GL.ShaderSource(vertex, vertexSource);
            GL.CompileShader(vertex);
            if (GL.GetShaderParameter(vertex, GLShaderParameter.CompileStatus) != 1)
            {
                debug_log GL.GetShaderInfoLog(vertex);
                return GLProgramHandle.Zero;
            }

            GL.ShaderSource(fragment, fragmentSource);
            GL.CompileShader(fragment);
            if (GL.GetShaderParameter(fragment, GLShaderParameter.CompileStatus) != 1)
            {
                debug_log GL.GetShaderInfoLog(fragment);
                return GLProgramHandle.Zero;
            }

            program = GL.CreateProgram();
            GL.AttachShader(program, vertex);
            GL.AttachShader(program, fragment);
            GL.LinkProgram(program);
            if (GL.GetProgramParameter(program, GLProgramParameter.LinkStatus) != 1)
            {
                debug_log GL.GetProgramInfoLog(program);
                GL.DeleteProgram(program);
                return GLProgramHandle.Zero;
            }

            return program;
        }
        finally
        {
            GL.DeleteShader(vertex);
            GL.DeleteShader(fragment);
        }
    }
}
