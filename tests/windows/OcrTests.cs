using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;

static class OcrTests
{
    internal static void Check()
    {
        var area = new Rectangle(-900, 30, 700, 300);
        var strip = ScreenText.Region(new Point(-899, 32), area, 1100, 28);
        if (!area.Contains(strip) || strip.Height > 28) throw new Exception("Capture bounds");
        // Render known text only. No user screen, clipboard or network input.
        string file = Path.Combine(Path.GetTempPath(), "PathGrabTest.txt");
        using var temp = new FileStream(file, FileMode.CreateNew, FileAccess.Write, FileShare.Read,
                                        4096, FileOptions.DeleteOnClose);
        using var image = new Bitmap(1600, 60, PixelFormat.Format32bppRgb);
        using (var g = Graphics.FromImage(image)) {
            g.Clear(Color.White);
            using var font = new Font("Consolas", 28, GraphicsUnit.Pixel);
            g.DrawString(file, font, Brushes.Black, 20, 10);
        }
        string? found = ScreenText.Recognize(image, new Point(90, 28), true).GetAwaiter().GetResult();
        if (!string.Equals(found, file, StringComparison.OrdinalIgnoreCase))
            throw new Exception("Windows OCR did not resolve the generated test file");
        Console.WriteLine("Native Windows OCR passed");
    }
}
