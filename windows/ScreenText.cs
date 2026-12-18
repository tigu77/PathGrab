using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
using System.Threading.Tasks;
using Windows.Graphics.Imaging;
using Windows.Media.Ocr;
using Windows.Storage.Streams;

internal static class ScreenText
{
    // The engine and image buffers are never created by the normal UIA path.
    static readonly Lazy<OcrEngine?> Engine = new(OcrEngine.TryCreateFromUserProfileLanguages);
    internal static Rectangle Region(Point p, Rectangle visible, int width, int height)
    {
        if (!visible.Contains(p)) return Rectangle.Empty;
        width = Math.Min(width, visible.Width);
        int x = Math.Clamp(p.X-width/2, visible.Left, visible.Right-width);
        return Rectangle.Intersect(visible, new Rectangle(x, p.Y-height/2, width, height));
    }

    internal static Bitmap Capture(Rectangle rect)
    {
        var image = new Bitmap(rect.Width, rect.Height, PixelFormat.Format32bppRgb);
        try {
            using var graphics = Graphics.FromImage(image);
            graphics.CopyFromScreen(rect.Location, Point.Empty, rect.Size);
            return image;
        } catch {
            image.Dispose();
            throw;
        }
    }

    internal static async Task<string?> Recognize(Bitmap image, Point point, bool leftEdge)
    {
        var result = await Read(image);
        return Resolve(result, point, image.Width, leftEdge);
    }

    internal static async Task<OcrResult> Read(Bitmap image)
    {
        var engine = Engine.Value ?? throw new NotSupportedException("No Windows OCR language installed.");
        var data = image.LockBits(new Rectangle(Point.Empty, image.Size),
                                  ImageLockMode.ReadOnly, PixelFormat.Format32bppRgb);
        var pixels = new byte[image.Width * image.Height * 4];
        try { Marshal.Copy(data.Scan0, pixels, 0, pixels.Length); }
        finally { image.UnlockBits(data); }
        using var writer = new DataWriter();
        writer.WriteBytes(pixels);
        using var bitmap = SoftwareBitmap.CreateCopyFromBuffer(writer.DetachBuffer(),
            BitmapPixelFormat.Bgra8, image.Width, image.Height, BitmapAlphaMode.Ignore);
        return await engine.RecognizeAsync(bitmap);
    }

    internal static string? Resolve(OcrResult result, Point point, int width, bool leftEdge)
    {
        foreach (var line in result.Lines) {
            foreach (var word in line.Words) {
                var box = word.BoundingRect;
                if (point.X < box.Left || point.X >= box.Right ||
                    point.Y < box.Top-2 || point.Y >= box.Bottom+2) continue;
                var words = line.Words;
                if ((!leftEdge && words[0].BoundingRect.Left <= 1) ||
                    words[^1].BoundingRect.Right >= width-1) return null;
                // Map the pointed word into the original line, preserving spaces.
                int offset = 0;
                foreach (var token in words) {
                    offset = line.Text.IndexOf(token.Text, offset, StringComparison.Ordinal);
                    if (offset < 0) return null;
                    if (token.BoundingRect.Equals(box)) {
                        int column = (int)((point.X-box.Left) / box.Width * token.Text.Length);
                        return PathLookup.Find(line.Text, offset + column);
                    }
                    offset += token.Text.Length;
                }
            }
        }
        return null;
    }
}
