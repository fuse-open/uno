using OpenGL;
using Uno;
using Uno.Graphics;
using Uno.Graphics.Utils.Text;

// A generated 5x7 atlas keeps the demo self-contained while exercising TextRenderer.
public static class DemoFont
{
    public static BitmapFont Create()
    {
        const string letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .:/-+()";
        var rows = new[]
        {
            "EHHVHHH", "UHHUHHU", "EHGGGHE", "UHHHHHU", "VGGUGGV", "VGGUGGG", "EHGNHHE",
            "HHHVHHH", "E44444E", "7222IIC", "HIKOKIH", "GGGGGGV", "HRLLHHH", "HPLJHHH",
            "EHHHHHE", "UHHUGGG", "EHHHLID", "UHHUKIH", "FGGE11U", "V444444", "HHHHHHE",
            "HHHHHA4", "HHHLLRH", "HHA4AHH", "HHA4444", "V1248GV",
            "EHJLPHE", "4C4444E", "EH1248V", "U11E11U", "26AIV22", "VGGU11U", "EGGUHHE",
            "V124888", "EHHEHHE", "EHHF11E", "0000000", "0000004", "0040040", "11248GG",
            "000V000", "044E440", "2488842", "8422248"
        };

        const int width = 64;
        const int height = 64;
        var pixels = new byte[width * height * 4];
        var font = new BitmapFont();
        font.PixelSize = 7;
        font.Ascent = 7;
        font.Descent = 1;
        font.LineHeight = 8;
        font.FamilyName = "Demo pixel font";

        for (int i = 0; i < letters.Length; i++)
        {
            int left = (i % 8) * 8 + 1;
            int top = (i / 8) * 8;
            for (int y = 0; y < 7; y++)
            {
                char code = rows[i][y];
                int bits = code >= 'A' ? (int)code - (int)'A' + 10 : (int)code - (int)'0';
                for (int x = 0; x < 5; x++)
                    if ((bits & (16 >> x)) != 0)
                    {
                        int offset = ((top + y) * width + left + x) * 4;
                        pixels[offset] = 255;
                        pixels[offset + 1] = 255;
                        pixels[offset + 2] = 255;
                        pixels[offset + 3] = 255;
                    }
            }

            var glyph = new BitmapFont.GlyphInfo();
            glyph.Advance = 6;
            glyph.Size = float2(5, 7);
            glyph.UpperLeft = ushort2((ushort)(left * 65535 / width), (ushort)(top * 65535 / height));
            glyph.LowerRight = ushort2((ushort)((left + 5) * 65535 / width), (ushort)((top + 7) * 65535 / height));

            font.Glyphs.Add(letters[i], glyph);
        }

        font.Texture = new texture2D(int2(width, height), Format.RGBA8888, false);
        font.Texture.Update(pixels);

        return font;
    }
}

public class DemoTextTransform : TextTransform
{
    public override float4x4 ResolveClipSpaceMatrix()
    {
        var viewport = GL.GetInteger(GLInteger4Name.Viewport);
        if (viewport.Z <= 0 || viewport.W <= 0)
            return float4x4.Identity;

        var scale = float2(2.0f / viewport.Z, -2.0f / viewport.W);
        return Uno.Matrix.Mul(
            Uno.Matrix.Scaling(float3(scale, 1)),
            Uno.Matrix.Translation(float3(-1, 1, 0)));
    }
}
