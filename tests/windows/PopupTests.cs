using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Windows.Forms;

sealed partial class Grab
{
    internal Grab() : this(new ToolStripMenuItem(), OcrItem()) { }

    internal void CheckPopup(string path)
    {
        Configure(path);
        Show();
        Application.DoEvents();
        var expected = Path.TrimEndingDirectorySeparator(path);
        if (name != Path.GetFileName(expected) || parent != Path.GetDirectoryName(expected) ||
            !ClientRectangle.Contains(copy.Bounds) || Width > Px(420))
            throw new Exception("Popup layout failed");
        if (!nativeCorners) {
            Control surface = this;
            var shape = surface.Region;
            if (shape == null || shape.IsVisible(0, 0) ||
                shape.IsVisible(surface.Width-1, surface.Height-1) ||
                !shape.IsVisible(surface.Width/2, surface.Height/2))
                throw new Exception($"Invalid {surface.GetType().Name} {surface.ClientSize} " +
                    $"TL={shape?.IsVisible(0,0)} BR={shape?.IsVisible(surface.Width-1,surface.Height-1)} " +
                    $"center={shape?.IsVisible(surface.Width/2,surface.Height/2)}");
        }
        using var bitmap = new Bitmap(Width,Height);
        void Preview(string state) {
            DrawToBitmap(bitmap, ClientRectangle);
            using var image = new Bitmap(Width, Height);
            using var graphics = Graphics.FromImage(image);
            if (Region != null) graphics.SetClip(Region, System.Drawing.Drawing2D.CombineMode.Replace);
            graphics.DrawImageUnscaled(bitmap, 0, 0);
            image.Save("preview-" + (Directory.Exists(expected) ? "folder" : "file") + state + ".png",
                       System.Drawing.Imaging.ImageFormat.Png);
        }
        Preview("");
        copy.PerformClick();
        Preview("-copied");
        if (!copied || Clipboard.GetText() != expected)
            throw new Exception("Full path copy failed");
        Console.WriteLine("Layout and clipboard passed for " + name);
    }
    internal static void CheckLanguages()
    {
        var original = System.Globalization.CultureInfo.CurrentUICulture;
        try {
            foreach (var locale in new[] { "ko-KR", "en-US", "ja-JP", "fr-FR" }) {
                System.Globalization.CultureInfo.CurrentUICulture = new(locale);
                bool ko = locale == "ko-KR";
                using var popup = new Grab();
                popup.SetFeedback(false);
                if (popup.ocr.Text != (ko ? "화면 문자 인식 (OCR)" : "Screen text recognition (OCR)") ||
                    popup.copy.AccessibleName != (ko ? "전체 경로 복사" : "Copy full path") ||
                    Language.StartAtLogin != (ko ? "로그인 시 자동 실행" : "Start at login"))
                    throw new Exception("UI language mismatch: " + locale);
                popup.SetFeedback(true);
                if (popup.copy.AccessibleName != (ko ? "복사됨" : "Copied"))
                    throw new Exception("Copy feedback mismatch: " + locale);
                Console.WriteLine("UI language passed: " + locale);
            }
        } finally { System.Globalization.CultureInfo.CurrentUICulture = original; }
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
        UpdateTests.Check();
        var combo = new Shortcut(Mods.Ctrl | Mods.Shift, Keys.G);
        var basic = Shortcut.Decode(null);
        if (basic != new Shortcut(Mods.Ctrl, Keys.None) || Shortcut.Decode(-1) != basic ||
            Shortcut.Decode(combo.Packed) != combo || new Shortcut(0, Keys.G).Valid ||
            !combo.Matches(combo.Modifiers, k => k == Keys.G) ||
            combo.Matches(Mods.Ctrl, _ => true) || combo.Matches(combo.Modifiers, _ => false) ||
            combo.Matches(combo.Modifiers | Mods.Alt, _ => true))
            throw new Exception("Shortcut matching or persistence failed");
        using (var binding = new ShortcutBinding())
        using (var other = new ShortcutBinding()) {
            var test = new Shortcut(Mods.Ctrl | Mods.Shift | Mods.Alt, Keys.F16);
            if (!binding.Bind(test) || !other.Bind(basic) || other.Bind(test) || other.Current != basic ||
                !binding.Bind(basic) || !other.Bind(test)) throw new Exception("Shortcut registration failed");
        }
        using (var editor = new ShortcutBinding())
        using (var timer = new Timer { Interval = 200 }) {
            timer.Tick += (_, _) => {
                timer.Stop();
                var dialog = Application.OpenForms.OfType<ShortcutBinding.Recorder>().Single();
                var layout = dialog.Controls.OfType<FlowLayoutPanel>().Single();
                var preview = layout.Controls.OfType<Label>().Last();
                var save = (Button)dialog.AcceptButton!;
                void Press(Keys key) {
                    var msg = Message.Create(dialog.Handle, 0x100, (IntPtr)key, IntPtr.Zero);
                    if (!dialog.PreProcessMessage(ref msg)) throw new Exception("Missed key");
                }
                Press(Keys.G);
                if (save.Enabled) throw new Exception("Allowed plain typing");
                layout.Controls.OfType<Button>().Single().PerformClick();
                if (!save.Enabled || preview.Text != "Ctrl") throw new Exception("Reset failed");
                Press(Keys.ControlKey);
                if (!save.Enabled || preview.Text != "Ctrl") throw new Exception("Modifier not captured");
                dialog.Record(Mods.Ctrl, Keys.ShiftKey);
                if (preview.Text != "Ctrl + Shift") throw new Exception("Modifier combination failed");
                dialog.Record(Mods.Ctrl | Mods.Shift | Mods.Alt, Keys.F16);
                if (!preview.Visible || preview.Text != "Ctrl + Alt + Shift + F16")
                    throw new Exception("Shortcut preview failed");
                save.PerformClick();
            };
            timer.Start();
            editor.Edit(basic);
            if (editor.Current != new Shortcut(Mods.Ctrl | Mods.Shift | Mods.Alt, Keys.F16))
                throw new Exception("Shortcut editor failed");
        }
        using (var editor = new ShortcutBinding())
        using (var timer = new Timer { Interval = 200 }) {
            if (!editor.Bind(combo with { Key = Keys.None })) throw new Exception("Setup failed");
            timer.Tick += (_, _) => {
                timer.Stop();
                var dialog = Application.OpenForms.OfType<ShortcutBinding.Recorder>().Single();
                dialog.Controls.OfType<FlowLayoutPanel>().Single().Controls.OfType<Button>().Single().PerformClick();
                ((Button)dialog.AcceptButton!).PerformClick();
            };
            timer.Start();
            editor.Edit(editor.Current!.Value);
            if (editor.Current != basic) throw new Exception("Reset save failed");
        }
        Grab.CheckLanguages();
        using var popup = new Grab();
        if (!popup.OcrEnabled) throw new Exception("OCR must default to on");
        var dir = Directory.CreateTempSubdirectory();
        try {
            var longDir = dir.CreateSubdirectory(new string('a',70) + @"\프로젝트 자료");
            var file = Path.Combine(longDir.FullName, "분기 보고서.txt");
            File.WriteAllText(file,"Test");
            LookupTests.Check();
            LoginTests.Check();
            OcrTests.Check();
            WrappedPaths.Check(file);
            popup.CheckPopup(file);
            popup.CheckPopup(longDir.FullName + Path.DirectorySeparatorChar);
            popup.CheckPopup(Path.Combine(Environment.SystemDirectory, "notepad.exe"));
            popup.CheckPopup(Environment.SystemDirectory);
            Application.DoEvents();
            System.Threading.Thread.Sleep(1200);
            Application.DoEvents();
            if (popup.ShowingCheck) throw new Exception("Feedback did not reset");
        } finally { dir.Delete(true); }
    }
}
