using System;
using System.Drawing;
using System.IO;
using System.Threading.Tasks;
using System.Windows.Forms;

sealed partial class Grab : Form
{
    static readonly ShortcutBinding binding = new();
    static bool editing;
    static bool Held => !editing && binding.Held;
    readonly ToolStripMenuItem moves, ocr;
    const string SettingsKey = @"HKEY_CURRENT_USER\Software\PathGrab";
    static ToolStripMenuItem OcrItem() => new(Language.Ocr) {
        CheckOnClick = true,
        Checked = Microsoft.Win32.Registry.GetValue(SettingsKey, "OcrFallback", 1) is null or 1,
        ToolTipText = Language.Text("Read a small area around the pointer locally only when normal lookup fails.", "기본 인식에 실패할 때만 포인터 주변의 글자를 이 PC에서 읽습니다.")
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
        Grab? grab = null;
        var moves = new ToolStripMenuItem(Language.Text("Allow moves", "이동 허용")) { CheckOnClick = true };
        var ocr = OcrItem();
        using var menu = new ContextMenuStrip();
        using var registration = binding;
        var saved = Shortcut.Decode(Microsoft.Win32.Registry.GetValue(SettingsKey, "Shortcut", null));
        binding.Bind(saved);
        string Caption() => Language.Text("Activation key", "활성화 키") + "    " +
            (binding.Current?.ToString() ?? "⚠ " + saved) + "…";
        menu.Items.Add(Caption(), null, (sender, _) => {
            if (editing) return;
            editing = true;
            try {
                if (grab != null) { grab.generation++; grab.Tick(false); }
                binding.Edit(saved);
                if (binding.Current is Shortcut choice && choice != saved) {
                    saved = choice;
                    Microsoft.Win32.Registry.SetValue(SettingsKey, "Shortcut", saved.Packed);
                }
                ((ToolStripItem)sender!).Text = Caption();
            } finally { editing = false; }
        });
        menu.Items.Add(moves);
        menu.Items.Add(ocr);
        menu.Items.Add(Login.CreateItem(menu));
        ocr.CheckedChanged += (_, _) => {
            if (grab != null) { grab.generation++; grab.lastOcr = null; }
            ocr.Text = Language.Ocr;
            Microsoft.Win32.Registry.SetValue(SettingsKey, "OcrFallback", ocr.Checked ? 1 : 0);
        };
        menu.Items.Add(new ToolStripSeparator());
        menu.Items.Add(Updates.CreateItem());
        menu.Items.Add(Language.Text("Quit", "PathGrab 종료"), null, (_, _) => Application.Exit());
        using var tray = new NotifyIcon {
            Icon = appIcon, Text = "PathGrab", ContextMenuStrip = menu, Visible = true
        };
        // Keep the original sampling interval. Create the popup only on first activation.
        using var timer = new Timer { Interval = 80 };
        bool active = false;
        timer.Tick += (_, _) => {
            bool held = Held;
            if (!held && !active) return;
            if (grab == null) {
                grab = new Grab(moves, ocr) { Icon = appIcon };
                _ = grab.Handle;
            }
            if (grab.dragging || grab.down != null || grab.copy.Capture) return;
            active = held;
            grab.Tick(held);
        };
        timer.Start();
        Application.Run();
        timer.Stop();
        grab?.Dispose();
    }

    internal Grab(ToolStripMenuItem moves, ToolStripMenuItem ocr)
    {
        this.moves = moves;
        this.ocr = ocr;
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
    async void Tick(bool held)
    {
        if (!held || MouseButtons != MouseButtons.None) {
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
            Held && MouseButtons == MouseButtons.None;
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
                    ocr.Text = Language.Text("Screen text recognition (OCR unavailable)", "화면 문자 인식 (OCR 사용 불가)");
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
