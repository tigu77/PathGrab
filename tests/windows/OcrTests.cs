using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Threading.Tasks;

static class OcrTests
{
    internal static void Check()
    {
        var area = new Rectangle(-900, 30, 700, 300);
        var strip = ScreenText.Region(new Point(-899, 32), area, 1100, 28);
        if (!area.Contains(strip) || strip.Height > 28) throw new Exception("Capture bounds");
        // Render known text only. No user screen, clipboard or network input.
        string file = Environment.SystemDirectory;
        bool passed = false;
        foreach (var fontName in new[] { "Consolas", "Segoe UI", "Arial" }) {
            using var image = new Bitmap(720, 60, PixelFormat.Format32bppRgb);
            using (var g = Graphics.FromImage(image)) {
                g.Clear(Color.White);
                using var font = new Font(fontName, 28, GraphicsUnit.Pixel);
                g.DrawString(file, font, Brushes.Black, 20, 10);
            }
            var result = Task.Run(() => ScreenText.Read(image))
                .WaitAsync(TimeSpan.FromSeconds(45)).GetAwaiter().GetResult();
            foreach (var line in result.Lines)
                foreach (var word in line.Words)
                    Console.WriteLine($"{fontName} test word: {word.Text} {word.BoundingRect}");
            var found = ScreenText.Resolve(result, new Point(90, 28), image.Width, true);
            if (string.Equals(found, file, StringComparison.OrdinalIgnoreCase)) passed = true;
        }
        if (!passed) throw new Exception("Windows OCR did not resolve the test folder");
        Console.WriteLine("Native Windows OCR passed");
    }
}
