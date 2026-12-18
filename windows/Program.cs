using System;
using System.Drawing;
using System.IO;
using System.Threading.Tasks;
using System.Windows.Forms;

sealed partial class Grab : Form
{
    readonly Timer timer = new() { Interval = 80 };
    readonly ToolStripMenuItem moves = new("Allow moves") { CheckOnClick = true };
    const string SettingsKey = @"HKEY_CURRENT_USER\Software\PathGrab";
    readonly ToolStripMenuItem ocr = new("Screen text recognition (OCR)") {
        CheckOnClick = true,
        Checked = Microsoft.Win32.Registry.GetValue(SettingsKey, "OcrFallback", 1) is null or 1,
        ToolTipText = "Read a small area around the pointer locally only when normal lookup fails."
    };
    Point? anchor, down, lastOcr;
    int generation;
    bool recognizing;
    bool busy, dragging;
    string? file;
    long checkedAt;

    [STAThread]
    static void Main()
    {
        Application.EnableVisualStyles();
        using var appIcon = Icon.ExtractIcon(Application.ExecutablePath, 0, SystemInformation.SmallIconSize.Width);
        using var grab = new Grab { Icon = appIcon };
        using var menu = new ContextMenuStrip();
        menu.Items.Add("Hold Ctrl to drag or copy a path").Enabled = false;
        menu.Items.Add(grab.moves);
        menu.Items.Add(grab.ocr);
        grab.ocr.CheckedChanged += (_, _) => {
            grab.generation++;
            grab.lastOcr = null;
            grab.ocr.Text = "Screen text recognition (OCR)";
            Microsoft.Win32.Registry.SetValue(SettingsKey, "OcrFallback", grab.ocr.Checked ? 1 : 0);
        };
        menu.Items.Add("Quit", null, (_, _) => Application.Exit());
        using var tray = new NotifyIcon {
            Icon = grab.Icon, Text = "PathGrab", ContextMenuStrip = menu, Visible = true
        };
        _ = grab.Handle;
        grab.timer.Tick += (_, _) => grab.Tick();
        grab.timer.Start();
        Application.Run();
        grab.timer.Dispose();
    }

    internal Grab()
    {
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false;
        StartPosition = FormStartPosition.Manual;
        TopMost = true;
        BackColor = Color.FromArgb(20,36,51);
        ForeColor = Color.White;
        InitPopup();
    }
    protected override bool ShowWithoutActivation => true;
    protected override CreateParams CreateParams {
        get { var cp = base.CreateParams; cp.ExStyle |= 0x08000000; return cp; }
    }
    async void Tick()
    {
        if (dragging || down != null || copy.Capture) return;
        if (!ModifierKeys.HasFlag(Keys.Control) || MouseButtons != MouseButtons.None) {
            if (Visible) Hide();
            if (anchor != null) generation++;
            anchor = lastOcr = null;
            return;
        }
        Point p = Cursor.Position;
        if (Visible && Bounds.Contains(p)) return;
        if (Visible) Hide();
        if (p != anchor) { generation++; lastOcr = null; }
        if (busy || (p == anchor && Environment.TickCount64-checkedAt < 600)) return;
        anchor = p;
        checkedAt = Environment.TickCount64;
        int ticket = generation;
        bool Current() => !IsDisposed && ticket == generation && anchor == p && Cursor.Position == p &&
            ModifierKeys.HasFlag(Keys.Control) && MouseButtons == MouseButtons.None;
        busy = true;
        Rectangle surface = default;
        string? result;
        try { result = await Task.Run(() => Lookup(p, out surface)); }
        catch (Exception) { return; } // A UIA provider can disappear.
        finally { busy = false; }
        if (!Current()) return;
        if (result == null && ocr.Checked && !recognizing && lastOcr != p && surface.Contains(p)) {
            await Task.Delay(200);
            if (!Current() || !ocr.Checked || recognizing) return;
            var visible = Rectangle.Intersect(surface, Screen.FromPoint(p).Bounds);
            var rect = ScreenText.Region(p, visible, Px(1100), Px(28));
            if (rect.Width < 12 || rect.Height < 7) return;
            lastOcr = p;
            recognizing = true;
            try {
                using var image = ScreenText.Capture(rect);
                var local = new Point(p.X-rect.X, p.Y-rect.Y);
                result = await Task.Run(() => ScreenText.Recognize(image, local, rect.Left == surface.Left));
            } catch (Exception) {
                if (!IsDisposed && ticket == generation)
                    ocr.Text = "Screen text recognition (OCR unavailable)";
            } finally { recognizing = false; }
        }
        if (result == null || !Current() || Visible) return;
        file = result;
        Configure(file);
        var area = Screen.FromPoint(p).Bounds;
        Location = new Point(Math.Clamp(p.X-Px(29),area.Left,area.Right-Width),
                             Math.Clamp(p.Y-Px(20),area.Top,area.Bottom-Height));
        Invalidate();
        Show();
    }
    protected override void OnMouseDown(MouseEventArgs e) {
        if (e.Button == MouseButtons.Left) down = e.Location;
    }
    protected override void OnMouseCaptureChanged(EventArgs e) { down = null; }
    protected override void OnMouseUp(MouseEventArgs e)
    {
        var start = down;
        down = null;
        if (e.Button != MouseButtons.Left || start is not Point first || file == null ||
            Math.Abs(e.X-first.X)>=4 || Math.Abs(e.Y-first.Y)>=4) return;
        Hide();
        var explorer = new System.Diagnostics.ProcessStartInfo(
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows), "explorer.exe"));
        if (File.Exists(file)) explorer.ArgumentList.Add("/select,");
        else if (!Directory.Exists(file)) return;
        explorer.ArgumentList.Add(file);
        try { System.Diagnostics.Process.Start(explorer)?.Dispose(); }
        catch (System.ComponentModel.Win32Exception) { }
    }
    protected override void OnMouseMove(MouseEventArgs e)
    {
        if (down is not Point start || file == null || e.Button != MouseButtons.Left ||
            (Math.Abs(e.X-start.X)<4 && Math.Abs(e.Y-start.Y)<4)) return;
        down = null;
        dragging = true;
        Hide();
        var data = new DataObject(DataFormats.FileDrop, new string[]{file});
        try { DoDragDrop(data, moves.Checked ? DragDropEffects.Copy | DragDropEffects.Move : DragDropEffects.Copy); }
        finally { dragging = false; }
    }
}
