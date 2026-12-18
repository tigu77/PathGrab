using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Runtime.InteropServices;
using System.Windows.Forms;

sealed partial class Grab
{
    readonly Button copy = new() {
        FlatStyle = FlatStyle.Flat, TabStop = false, AccessibleName = "Copy full path",
        BackColor = Color.FromArgb(45, 60, 74), Cursor = Cursors.Hand
    };
    readonly ToolTip tip = new() { ShowAlways = true };
    readonly Timer feedback = new() { Interval = 1000 };
    readonly Font heading = new("Segoe UI", 10.5f, FontStyle.Bold);
    readonly Font detail = new("Segoe UI", 9);
    Icon? itemIcon;
    string name = "", parent = "";
    bool copied;
    int Px(int units) => LogicalToDeviceUnits(units);

    static GraphicsPath RoundedPath(Rectangle bounds, int radius)
    {
        int d = Math.Min(radius * 2, Math.Min(bounds.Width, bounds.Height));
        var path = new GraphicsPath();
        path.AddArc(bounds.Left, bounds.Top, d, d, 180, 90);
        path.AddArc(bounds.Right-d, bounds.Top, d, d, 270, 90);
        path.AddArc(bounds.Right-d, bounds.Bottom-d, d, d, 0, 90);
        path.AddArc(bounds.Left, bounds.Bottom-d, d, d, 90, 90);
        path.CloseFigure();
        return path;
    }

    void ApplyCorners()
    {
        using var panelShape = RoundedPath(ClientRectangle, Px(12));
        using var buttonShape = RoundedPath(copy.ClientRectangle, Px(6));
        Region = new Region(panelShape);
        copy.Region = new Region(buttonShape);
    }

    void InitPopup()
    {
        DoubleBuffered = true;
        copy.FlatAppearance.BorderSize = 0;
        copy.FlatAppearance.MouseOverBackColor = Color.FromArgb(66, 85, 104);
        copy.Paint += DrawCopy;
        copy.Click += (_, _) => {
            if (file == null) return;
            try {
                Clipboard.SetText(file, TextDataFormat.UnicodeText);
                SetFeedback(true);
            } catch (ExternalException) {
                SetFeedback(false);
                tip.Show("Clipboard busy. Try again.", copy, 0, copy.Height, 1600);
            }
        };
        feedback.Tick += (_, _) => SetFeedback(false);
        Controls.Add(copy);
        DpiChanged += (_, _) => ApplyCorners();
        Shown += (_, _) => ApplyCorners();
        Disposed += (_, _) => {
            feedback.Dispose();
            tip.Dispose();
            itemIcon?.Dispose();
            heading.Dispose();
            detail.Dispose();
        };
    }

    void SetFeedback(bool success)
    {
        feedback.Stop();
        copied = success;
        copy.AccessibleName = success ? "Copied" : "Copy full path";
        tip.SetToolTip(copy, copy.AccessibleName);
        copy.Invalidate();
        if (success) feedback.Start();
    }

    void DrawCopy(object? sender, PaintEventArgs e)
    {
        var g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.ScaleTransform(copy.Width/30f, copy.Height/26f);
        using var pen = new Pen(copied ? Color.Aquamarine : Color.White, 1.6f);
        pen.LineJoin = LineJoin.Round;
        if (copied) {
            g.DrawLines(pen, new Point[] { new(8,13), new(13,18), new(22,8) });
        } else {
            g.DrawLines(pen, new Point[] { new(12,9), new(12,5), new(22,5), new(22,17), new(18,17) });
            g.DrawRectangle(pen,8,9,10,12);
        }
    }

    [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
    struct ShellFileInfo {
        public IntPtr Handle;
        public int Index;
        public uint Attributes;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=260)] public string DisplayName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=80)] public string TypeName;
    }

    [DllImport("shell32.dll", CharSet=CharSet.Unicode)]
    static extern IntPtr SHGetFileInfo(string path, uint attributes, out ShellFileInfo info, uint size, uint flags);
    [DllImport("user32.dll")]
    static extern bool DestroyIcon(IntPtr icon);

    static Icon? ShellIcon(string path)
    {
        const uint SHGFI_ICON = 0x100;
        if (SHGetFileInfo(path, 0, out var info, (uint)Marshal.SizeOf<ShellFileInfo>(), SHGFI_ICON)
            == IntPtr.Zero || info.Handle == IntPtr.Zero) return null;
        try { return (Icon)Icon.FromHandle(info.Handle).Clone(); }
        finally { DestroyIcon(info.Handle); }
    }

    void Configure(string path)
    {
        file = Path.TrimEndingDirectorySeparator(path);
        name = Path.GetFileName(file);
        parent = Path.GetDirectoryName(file) ?? "";
        SetFeedback(false);
        tip.SetToolTip(this, parent);
        itemIcon?.Dispose();
        itemIcon = ShellIcon(file);
        var width = Math.Max(TextRenderer.MeasureText(name,heading).Width + Px(70),
                             TextRenderer.MeasureText(parent,detail).Width + Px(104));
        ClientSize = new Size(Math.Clamp(width, Px(260), Px(420)), Px(60));
        copy.Bounds = new Rectangle(ClientSize.Width-Px(38),Px(29),Px(30),Px(26));
        ApplyCorners();
        Invalidate();
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        const TextFormatFlags common = TextFormatFlags.NoPrefix | TextFormatFlags.SingleLine |
                                        TextFormatFlags.VerticalCenter;
        var g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        using var outline = RoundedPath(new Rectangle(0, 0, ClientSize.Width-1, ClientSize.Height-1), Px(12));
        using var edge = new Pen(Color.FromArgb(60, 79, 96), Px(1));
        g.DrawPath(edge, outline);
        g.DrawIcon(itemIcon ?? Icon ?? SystemIcons.Application, new Rectangle(Px(11),Px(12),Px(36),Px(36)));
        TextRenderer.DrawText(g, name, heading, new Rectangle(Px(56),Px(6),Width-Px(68),Px(24)),
            ForeColor, common | TextFormatFlags.EndEllipsis);
        TextRenderer.DrawText(g, parent, detail, new Rectangle(Px(56),Px(30),Width-Px(100),Px(22)),
            Color.LightGray, common | TextFormatFlags.PathEllipsis);
    }
}
