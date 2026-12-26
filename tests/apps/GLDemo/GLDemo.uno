using OpenGL;
using Uno;
using Uno.Diagnostics;
using Uno.Graphics;
using Uno.Graphics.Hosting;
using Uno.Graphics.Utils;
using Uno.Graphics.Utils.Text;
using Uno.Platform;
using Uno.Platform.EventSources;

public class GLDemo : GLApplication
{
    DemoScene[] _scenes;
    int _scene;
    BitmapFont _font;
    TextRenderer _text;
    string _glVersion;
    double _fpsStart;
    double _startTime;
    int _fpsFrames;
    int _fps;
    string _glInfo;
    bool _textUnavailable;
    float2[] _previousButton;
    float2[] _nextButton;
    float4[] _buttonColors;
    int2 _buttonSize;
    float _buttonDensity;
    string _pageLabel;

    public GLDemo()
    {
        MouseSource.PointerPressed += OnPointerPressed;
    }

    public override void Draw()
    {
        if (_scenes == null)
        {
            _glVersion = GL.GetString(GLStringName.Version) ?? "UNKNOWN";
            var geometry = new GeometryScene();
            var cube = new CubeScene(geometry);
            var shaders = new DemoShaders();
            _scenes = new DemoScene[]
            {
                geometry, new BitmapScene(), cube, new TextScene(),
                new ShaderScene(shaders, false), new ShaderScene(shaders, true),
                new FramebufferScene(cube), new SamplingScene(), new CubeMapScene(cube)
            };
            _pageLabel = "1 / " + _scenes.Length;
            _startTime = _fpsStart = Clock.GetSeconds();
            UpdateGlInfo();
        }

        if (_font == null && !_textUnavailable)
        {
            try
            {
                _font = DemoFont.Create();
                _text = new TextRenderer(256, new SpriteFontShader(), new DemoTextTransform());
            }
            catch (Exception e)
            {
                _textUnavailable = true;
                Log.Error("Demo font: " + e.Message);
            }
        }

        _fpsFrames++;
        double now = Clock.GetSeconds();
        if (now - _fpsStart >= 1.0)
        {
            _fps = (int)(_fpsFrames / (now - _fpsStart));
            _fpsFrames = 0;
            _fpsStart = now;
            UpdateGlInfo();
        }

        TextRenderer text = _textUnavailable ? null : _text;
        if (_scene == 3)
        {
            try
            {
                _scenes[_scene].Draw(_startTime, _font, text);
            }
            catch (Exception e)
            {
                _textUnavailable = true;
                Log.Error("Demo text scene: " + e.Message);
            }
        }
        else
            _scenes[_scene].Draw(_startTime, _font, text);

        DrawButton(-1);
        DrawButton(1);

        if (_text != null && !_textUnavailable)
        {
            try
            {
                DrawOverlay();
            }
            catch (Exception e)
            {
                _textUnavailable = true;
                Log.Error("Demo text: " + e.Message);
            }
        }
    }

    void OnPointerPressed(object sender, PointerEventArgs e)
    {
        if (!e.IsPrimary)
            return;

        if (Navigate(e.Position, ViewportSize))
            e.Handled = true;
    }

    bool Navigate(float2 position, int2 size)
    {
        if (_scenes == null || size.X <= 0 || size.Y <= 0)
            return false;

        float x = position.X * 2.0f / size.X - 1.0f;
        float y = 1.0f - position.Y * 2.0f / size.Y;

        float2 previousOffset = NavigationOffset(-1, size);
        float2 nextOffset = NavigationOffset(1, size);
        if (y < -0.78f + previousOffset.Y && y > -0.97f + previousOffset.Y)
        {
            if (x < -0.52f + previousOffset.X && x > -0.98f + previousOffset.X)
                _scene = (_scene + _scenes.Length - 1) % _scenes.Length;
            else if (x > 0.52f + nextOffset.X && x < 0.98f + nextOffset.X)
                _scene = (_scene + 1) % _scenes.Length;
            else
                return false;

            _pageLabel = (_scene + 1) + " / " + _scenes.Length;

            return true;
        }
        return false;
    }

    float2 NavigationOffset(float direction, int2 size)
    {
        int4 safe = SafeArea;
        float contentWidth = size.X - safe.X - safe.Z;
        float center = safe.X + contentWidth * (direction < 0 ? 0.12f : 0.88f);
        return float2(center * 2.0f / size.X - 1.0f - direction * 0.76f,
            safe.W * 2.0f / size.Y);
    }

    void UpdateGlInfo()
    {
        string version = _glVersion.ToUpper();
        int details = version.IndexOf('(');
        if (details > 0)
            version = version.Substring(0, details);

        if (version.Length > 24)
            version = version.Substring(0, 24);

        _glInfo = "GL: " + version + "  FPS: " + _fps;
    }

    void DrawOverlay()
    {
        var viewport = GL.GetInteger(GLInteger4Name.Viewport);
        int width = viewport.Z;
        int height = viewport.W;
        if (width <= 0 || height <= 0)
            return;

        float density = Displays.MainDisplay.Density;
        if (density < 1)
            density = 1;

        int4 safe = SafeArea;
        float contentWidth = width - safe.X - safe.Z;

        _text.Begin(_font);
        _text.Scale = 2 * density;
        _text.Color = float4(1, 1, 1, 1);
        _text.WriteString(float2(safe.X + 10 * density, safe.Y + 10 * density), _scenes[_scene].Name);

        _text.Scale = 1.5f * density;
        _text.Color = float4(0.75f, 0.9f, 1, 1);
        _text.WriteString(float2(safe.X + 10 * density, safe.Y + 34 * density), _glInfo);

        _text.Color = float4(0.85f, 0.92f, 1, 1);
        float labelY = height * 0.94f - 5 * density - safe.W;
        string previous = "PREV";
        string next = "NEXT";
        _text.WriteString(float2(safe.X + contentWidth * 0.12f - _text.MeasureString(previous).X / 2, labelY), previous);
        _text.WriteString(float2(safe.X + contentWidth * 0.88f - _text.MeasureString(next).X / 2, labelY), next);
        _text.Color = float4(0.6f, 0.7f, 0.8f, 1);
        _text.WriteString(float2(safe.X + (contentWidth - _text.MeasureString(_pageLabel).X) / 2, labelY), _pageLabel);

        string status = _scenes[_scene].Status;
        if (status != null)
        {
            _text.Color = float4(0.8f, 1, 0.8f, 1);
            bool centered = _scene == 4 || _scene == 5;
            float x = centered
                ? safe.X + (contentWidth - _text.MeasureString(status).X) / 2
                : safe.X + 10 * density;
            float y = centered
                ? safe.Y + (height - safe.Y - safe.W - (_font.Ascent + _font.Descent) * _text.Scale) / 2.0f
                : safe.Y + 54 * density;
            _text.WriteString(float2(x, y), status);
        }

        _text.End();
    }

    void DrawButton(float direction)
    {
        var viewport = GL.GetInteger(GLInteger4Name.Viewport);
        int2 size = int2(viewport.Z, viewport.W);
        if (size.X <= 0 || size.Y <= 0)
            return;

        float density = Displays.MainDisplay.Density;
        if (density < 1)
            density = 1;

        if (_previousButton == null || size.X != _buttonSize.X || size.Y != _buttonSize.Y || density != _buttonDensity)
        {
            _buttonSize = size;
            _buttonDensity = density;
            float borderPixels = 2 * density;
            _previousButton = CreateButtonVertices(-0.76f, 2 * borderPixels / size.X, 2 * borderPixels / size.Y);
            _nextButton = CreateButtonVertices(0.76f, 2 * borderPixels / size.X, 2 * borderPixels / size.Y);
        }

        if (_buttonColors == null)
        {
            var border = float4(0.34f, 0.43f, 0.52f, 1);
            var fill = float4(0.10f, 0.14f, 0.19f, 1);
            _buttonColors = new[]
            {
                border, border, border, border, border, border,
                fill, fill, fill, fill, fill, fill
            };
        }

        var vertices = direction < 0 ? _previousButton : _nextButton;
        var colors = _buttonColors;
        float2 offset = NavigationOffset(direction, size);

        draw
        {
            float2 position: vertex_attrib(vertices);
            float4 color: vertex_attrib(colors);
            VertexCount: 12;
            DepthTestEnabled: false;
            WriteDepth: false;
            CullFace: PolygonFace.None;
            ClipPosition: float4(position + offset, 0, 1);
            PixelColor: color;
        };
    }

    float2[] CreateButtonVertices(float centerX, float insetX, float insetY)
    {
        float left = centerX - 0.18f;
        float right = centerX + 0.18f;
        float bottom = -0.93f;
        float top = -0.83f;
        float innerLeft = left + insetX;
        float innerRight = right - insetX;
        float innerBottom = bottom + insetY;
        float innerTop = top - insetY;

        return new[]
        {
            float2(left, bottom), float2(right, bottom), float2(right, top),
            float2(left, bottom), float2(right, top), float2(left, top),
            float2(innerLeft, innerBottom), float2(innerRight, innerBottom), float2(innerRight, innerTop),
            float2(innerLeft, innerBottom), float2(innerRight, innerTop), float2(innerLeft, innerTop)
        };
    }
}
