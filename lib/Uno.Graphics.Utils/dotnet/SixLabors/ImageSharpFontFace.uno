using Uno.IO;

namespace Uno.Graphics.Utils.ImageSharp
{
    extern(DOTNET)
    sealed class ImageSharpFontFace : IDisposable
    {
        sealed class GlyphDrawer
        {
            readonly ushort _id;
            readonly RichGlyphOptions _options;

            internal GlyphDrawer(ushort id, RichGlyphOptions options)
            {
                _id = id;
                _options = options;
            }

            internal void Mutate(ProcessingContext context)
            {
                PaintExtensions.Paint(context, Draw);
            }

            void Draw(DrawingCanvas canvas)
            {
                canvas.DrawText(_id, _options, Brushes.Solid(Color.White), null);
            }
        }

        readonly FontCollection _collection;
        readonly FontFamily _family;
        readonly FontDescription _description;

        public string FamilyName { get { return _description.FontFamilyInvariantCulture; } }
        public string StyleName { get { return _description.FontSubFamilyNameInvariantCulture; } }

        public ImageSharpFontFace(Stream stream)
        {
            _collection = new FontCollection();
            FontDescription description;
            _family = _collection.Add(stream, out description);
            _description = description;
        }

        SharpFont GetFont(float size)
        {
            return _family.CreateFont(size);
        }

        public float GetAscender(float size)
        {
            var font = GetFont(size);
            return font.FontMetrics.HorizontalMetrics.Ascender * size / font.FontMetrics.UnitsPerEm;
        }

        public float GetDescender(float size)
        {
            var font = GetFont(size);
            return -font.FontMetrics.HorizontalMetrics.Descender * size / font.FontMetrics.UnitsPerEm;
        }

        public float GetLineHeight(float size)
        {
            var font = GetFont(size);
            return font.FontMetrics.HorizontalMetrics.LineHeight * size / font.FontMetrics.UnitsPerEm;
        }

        public bool ContainsGlyph(float size, char glyph)
        {
            ushort id;
            return GetFont(size).TryGetGlyphId(new CodePoint(glyph), out id);
        }

        public GlyphPixels RenderGlyph(float size, char glyph)
        {
            var font = GetFont(size);
            ushort id;
            if (!font.TryGetGlyphId(new CodePoint(glyph), out id))
                return new GlyphPixels();

            var options = new GlyphOptions();
            options.Font = font;
            options.TextBaseline = TextBaseline.Alphabetic;
            var bounds = TextMeasurer.MeasureBounds(id, options);
            var advance = TextMeasurer.MeasureAdvance(id, options);
            int left = (int)Math.Floor(bounds.X);
            int top = (int)Math.Floor(bounds.Y);
            int width = (int)Math.Ceil(bounds.Right) - left;
            int height = (int)Math.Ceil(bounds.Bottom) - top;
            var result = new GlyphPixels
            {
                AdvanceX = advance.Width,
                BearingX = left,
                BearingY = top,
                Width = width,
                Height = height
            };

            if (width <= 0 || height <= 0)
                return result;

            using (var image = new SharpImage<Rgba32>(width, height))
            {
                var drawOptions = new RichGlyphOptions();
                drawOptions.Font = font;
                drawOptions.TextBaseline = TextBaseline.Alphabetic;
                drawOptions.Origin = new Vector2(-left, -top);
                var drawer = new GlyphDrawer(id, drawOptions);
                ProcessingExtensions.Mutate(image, drawer.Mutate);

                var coverage = new byte[width * height];
                for (int y = 0; y < height; ++y)
                    for (int x = 0; x < width; ++x)
                        coverage[y * width + x] = image[x, y].A;
                result.Bitmap = coverage;
            }
            return result;
        }

        public bool TryGetKerning(float size, char left, char right, out float x, out float y)
        {
            var font = GetFont(size);
            ushort leftId, rightId;
            x = 0;
            y = 0;
            if (!font.TryGetGlyphId(new CodePoint(left), out leftId) ||
                !font.TryGetGlyphId(new CodePoint(right), out rightId))
                return false;

            var options = new TextOptions(font);
            var pair = left.ToString() + right.ToString();
            x = TextMeasurer.MeasureAdvance(pair, options).Width
                - TextMeasurer.MeasureAdvance(left.ToString(), options).Width
                - TextMeasurer.MeasureAdvance(right.ToString(), options).Width;
            return true;
        }

        public void Dispose()
        {
        }
    }
}
