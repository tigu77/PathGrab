using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Runtime.InteropServices;
using System.Windows.Forms;

sealed partial class Grab
{
    readonly Button copy = new() {
        FlatStyle = FlatStyle.Flat, TabStop = false, AccessibleName = Language.CopyPath,
        BackColor = Color.FromArgb(20, 36, 51), Cursor = Cursors.Hand
    };
    readonly ToolTip tip = new() { ShowAlways = true };
    readonly Timer feedback = new() { Interval = 1000 };
    readonly Font heading = new("Segoe UI Semibold", 10.5f);
    readonly Font detail = new("Segoe UI", 9);
    Icon? itemIcon;
    string name = "", parent = "";
    bool copied, hovering, pressed, nativeCorners;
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

    [DllImport("dwmapi.dll")]
    static extern int DwmSetWindowAttribute(IntPtr window, int attribute, ref int value, int size);

    void ApplyCorners()
    {
        if (nativeCorners) return;
        using var panelShape = RoundedPath(ClientRectangle, Px(13));
        Region = new Region(panelShape);
    }

    void InitPopup()
    {
        DoubleBuffered = true;
        HandleCreated += (_, _) => {
            // Windows 11 can composite smooth corners unless a window region is set.
            int round = 2; // DWMWCP_ROUND
            nativeCorners = OperatingSystem.IsWindowsVersionAtLeast(10, 0, 22000) &&
                DwmSetWindowAttribute(Handle, 33, ref round, sizeof(int)) == 0;
            if (nativeCorners) Region = null;
            else ApplyCorners();
        };
        copy.FlatAppearance.BorderSize = 0;
        copy.FlatAppearance.MouseOverBackColor = copy.FlatAppearance.MouseDownBackColor = BackColor;
        copy.MouseEnter += (_, _) => { hovering = true; copy.Invalidate(); };
        copy.MouseLeave += (_, _) => { hovering = false; copy.Invalidate(); };
        copy.MouseDown += (_, _) => { pressed = true; copy.Invalidate(); };
        copy.MouseCaptureChanged += (_, _) => { pressed = false; copy.Invalidate(); };
        copy.Paint += DrawCopy;
        copy.Click += (_, _) => {
            if (file == null) return;
            try {
                Clipboard.SetText(file, TextDataFormat.UnicodeText);
                SetFeedback(true);
            } catch (ExternalException) {
                SetFeedback(false);
                tip.Show(Language.Text("Clipboard busy. Try again.", "클립보드가 사용 중입니다. 다시 시도하세요."), copy, 0, copy.Height, 1600);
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
        copy.AccessibleName = success ? Language.Text("Copied", "복사됨") : Language.CopyPath;
        tip.SetToolTip(copy, copy.AccessibleName);
        copy.Invalidate();
        if (success) feedback.Start();
    }

    void DrawCopy(object? sender, PaintEventArgs e)
    {
        var g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.Clear(BackColor);
        g.ScaleTransform(copy.Width/32f, copy.Height/28f);
        using var button = RoundedPath(new Rectangle(1,1,30,26), 8);
        using var fill = new SolidBrush(Color.FromArgb(pressed ? 65 : hovering ? 48 : 26, Color.White));
        g.FillPath(fill, button);
        using var pen = new Pen(copied ? Color.Aquamarine : Color.WhiteSmoke, 1.5f) {
            LineJoin = LineJoin.Round, StartCap = LineCap.Round, EndCap = LineCap.Round
        };
        if (copied) {
            g.DrawLines(pen, new Point[] { new(9,14), new(14,19), new(23,10) });
        } else {
            using var back = RoundedPath(new Rectangle(14,6,9,12), 2);
            using var front = RoundedPath(new Rectangle(9,10,9,12), 2);
            g.DrawPath(pen, back);
            using var gap = new Pen(BackColor, 4);
            g.DrawPath(gap, front);
            g.DrawPath(pen, front);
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
        if (name.Length == 0) name = file;
        parent = Path.GetDirectoryName(file) ?? "";
        SetFeedback(false);
        tip.SetToolTip(this, parent);
        itemIcon?.Dispose();
        itemIcon = ShellIcon(file);
        var width = Math.Max(TextRenderer.MeasureText(name,heading).Width + Px(74),
                             TextRenderer.MeasureText(parent,detail).Width + Px(110));
        ClientSize = new Size(Math.Clamp(width, Px(260), Px(420)), Px(64));
        copy.Bounds = new Rectangle(ClientSize.Width-Px(41),Px(30),Px(32),Px(28));
        ApplyCorners();
        Invalidate();
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        const TextFormatFlags common = TextFormatFlags.NoPrefix | TextFormatFlags.SingleLine |
                                        TextFormatFlags.VerticalCenter;
        var g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        if (!nativeCorners) {
            using var outline = RoundedPath(new Rectangle(0, 0, ClientSize.Width-1, ClientSize.Height-1), Px(13));
            using var edge = new Pen(Color.FromArgb(32, Color.White), 1);
            g.DrawPath(edge, outline);
        }
        g.DrawIcon(itemIcon ?? Icon ?? SystemIcons.Application, new Rectangle(Px(14),Px(16),Px(32),Px(32)));
        TextRenderer.DrawText(g, name, heading, new Rectangle(Px(56),Px(9),Width-Px(70),Px(23)),
            ForeColor, common | TextFormatFlags.EndEllipsis);
        TextRenderer.DrawText(g, parent, detail, new Rectangle(Px(56),Px(32),Width-Px(105),Px(22)),
            Color.FromArgb(189, 205, 219), common | TextFormatFlags.PathEllipsis);
    }
}
