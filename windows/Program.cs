using System;
using System.Drawing;
using System.IO;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Windows.Automation;
using System.Windows.Automation.Text;
using System.Windows.Forms;

sealed partial class Grab : Form
{
    readonly Timer timer = new() { Interval = 80 };
    readonly ToolStripMenuItem moves = new("Allow moves") { CheckOnClick = true };
    Point? anchor, down;
    bool busy, dragging;
    string? file;
    long checkedAt;

    [STAThread]
    static void Main()
    {
        Application.EnableVisualStyles();
        using var grab = new Grab();
        using var menu = new ContextMenuStrip();
        menu.Items.Add("Hold Ctrl to drag or copy a path").Enabled = false;
        menu.Items.Add(grab.moves);
        menu.Items.Add("Quit", null, (_, _) => Application.Exit());
        using var tray = new NotifyIcon {
            Icon = SystemIcons.Application, Text = "PathGrab", ContextMenuStrip = menu, Visible = true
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
    static string? Lookup(Point point)
    {
        var p = new System.Windows.Point(point.X,point.Y);
        var el = AutomationElement.FromPoint(p);
        for (int i=0; i<4 && el != null; i++, el=TreeWalker.ControlViewWalker.GetParent(el))
        {
            if (el.Current.IsPassword) return null;
            if (el.TryGetCurrentPattern(TextPattern.Pattern, out var obj))
            {
                var cursor = ((TextPattern)obj).RangeFromPoint(p);
                var line = cursor.Clone();
                line.ExpandToEnclosingUnit(TextUnit.Line);
                var prefix = line.Clone();
                prefix.MoveEndpointByRange(TextPatternRangeEndpoint.End,cursor,TextPatternRangeEndpoint.Start);
                var text = line.GetText(4097);
                if (text.Length > 4096) return null;
                return Find(text, Math.Min(prefix.GetText(4097).Length, text.Length-1));
            }
            if (el.Current.ControlType == ControlType.Text) {
                string name = el.Current.Name;
                if (Find(name,0) is string full && full == name) return full;
            }
        }
        return null;
    }

    internal static string? Find(string text,int offset)
    {
        if (offset < 0 || text.Length > 4096) return null;
        int budget = 64;
        foreach (Match start in Regex.Matches(text, @"(?<![\w:/\\])[A-Za-z]:\\"))
        {
            if (start.Index > offset) break;
            for (int end=text.Length; end>offset && end>start.Index+3; end--)
            {
                if (end < text.Length && !char.IsWhiteSpace(text[end]) &&
                    !"'\"<>),;:]}!?.\u0060".Contains(text[end])) continue;
                if (--budget < 0) return null;
                string path = text[start.Index..end];
                if (path.EndsWith(' ') || path.EndsWith('.') || path[2..].IndexOfAny([':', '/', '"', '<', '>', '|', '\r', '\n']) >= 0) continue;
                if (File.Exists(path) || Directory.Exists(path)) return path;
            }
        }
        return null;
    }

    async void Tick()
    {
        if (dragging || down != null || copy.Capture) return;
        if (!ModifierKeys.HasFlag(Keys.Control) || MouseButtons != MouseButtons.None) {
            if (Visible) Hide();
            anchor = null;
            return;
        }
        Point p = Cursor.Position;
        if (Visible && Bounds.Contains(p)) return;
        if (Visible) Hide();
        if (busy || (p == anchor && Environment.TickCount64-checkedAt < 600)) return;
        anchor = p;
        checkedAt = Environment.TickCount64;
        busy = true;
        try { file = await Task.Run(() => Lookup(p)); }
        catch (Exception) { return; } // UIA providers can disappear or reject access.
        finally { busy = false; }
        if (file == null || anchor != p || Cursor.Position != p ||
            !ModifierKeys.HasFlag(Keys.Control) || MouseButtons != MouseButtons.None) return;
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
