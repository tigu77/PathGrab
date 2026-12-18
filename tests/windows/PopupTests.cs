using System;
using System.IO;
using System.Drawing;
using System.Windows.Forms;

sealed partial class Grab
{
    internal void CheckPopup(string path)
    {
        Configure(path);
        Show();
        Application.DoEvents();
        var expected = Path.TrimEndingDirectorySeparator(path);
        if (name != Path.GetFileName(expected) || parent != Path.GetDirectoryName(expected) ||
            !ClientRectangle.Contains(copy.Bounds) || Width > Px(420))
            throw new Exception("Popup layout failed");
        foreach (Control surface in new Control[] { this, copy }) {
            var shape = surface.Region;
            if (shape == null || shape.IsVisible(0, 0) ||
                shape.IsVisible(surface.Width-1, surface.Height-1) ||
                !shape.IsVisible(surface.Width/2, surface.Height/2))
                throw new Exception($"Invalid {surface.GetType().Name} {surface.ClientSize} " +
                    $"TL={shape?.IsVisible(0,0)} BR={shape?.IsVisible(surface.Width-1,surface.Height-1)} " +
                    $"center={shape?.IsVisible(surface.Width/2,surface.Height/2)}");
        }
        using var bitmap = new Bitmap(Width,Height);
        DrawToBitmap(bitmap, ClientRectangle);
        copy.PerformClick();
        if (!copied || Clipboard.GetText() != expected)
            throw new Exception("Full path copy failed");
        Console.WriteLine("Layout and clipboard passed for " + name);
    }
    internal bool OcrEnabled => ocr.Checked;
    internal bool ShowingCheck => copied;
}

static class PopupTests
{
    [STAThread]
    static void Main()
    {
        // Only run on the isolated CI desktop, never change a developer's clipboard.
        if (Environment.GetEnvironmentVariable("GITHUB_ACTIONS") != "true") throw new Exception("CI only");
        Application.EnableVisualStyles();
        using var popup = new Grab();
        if (popup.OcrEnabled) throw new Exception("OCR must default to off");
        var dir = Directory.CreateTempSubdirectory();
        try {
            var longDir = dir.CreateSubdirectory(new string('a',70) + @"\프로젝트 자료");
            var file = Path.Combine(longDir.FullName, "분기 보고서.txt");
            File.WriteAllText(file,"Test");
            LookupTests.Check();
            OcrTests.Check();
            WrappedPaths.Check(file);
            popup.CheckPopup(file);
            popup.CheckPopup(longDir.FullName + Path.DirectorySeparatorChar);
            Application.DoEvents();
            System.Threading.Thread.Sleep(1200);
            Application.DoEvents();
            if (popup.ShowingCheck) throw new Exception("Feedback did not reset");
        } finally { dir.Delete(true); }
    }
}
