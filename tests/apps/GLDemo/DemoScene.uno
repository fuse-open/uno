using Uno.Graphics.Utils.Text;

public abstract class DemoScene
{
    public string Name { get; private set; }
    public virtual string Status { get { return null; } }

    protected DemoScene(string name)
    {
        Name = name;
    }

    public abstract void Draw(double startTime, BitmapFont font, TextRenderer text);
}
