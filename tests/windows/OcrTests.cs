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
        using var image = new Bitmap(1600, 60, PixelFormat.Format32bppRgb);
        using (var g = Graphics.FromImage(image)) {
            g.Clear(Color.White);
            using var font = new Font("Consolas", 28, GraphicsUnit.Pixel);
            g.DrawString(file, font, Brushes.Black, 20, 10);
        }
        string? found = Task.Run(() => ScreenText.Recognize(image, new Point(90, 28), true))
            .WaitAsync(TimeSpan.FromSeconds(45)).GetAwaiter().GetResult();
        if (!string.Equals(found, file, StringComparison.OrdinalIgnoreCase))
            throw new Exception("Windows OCR did not resolve the test folder");
        Console.WriteLine("Native Windows OCR passed");
    }
}
