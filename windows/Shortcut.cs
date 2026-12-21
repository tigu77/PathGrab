using System;
using System.Linq;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using static Language;

[Flags]
internal enum Mods { Alt = 1, Ctrl = 2, Shift = 4, Win = 8 }

internal readonly record struct Shortcut(Mods Modifiers, Keys Key)
{
    internal static readonly Mods[] Options = { Mods.Ctrl, Mods.Alt, Mods.Shift, Mods.Win };
    internal static readonly Keys[] Extras = new[] { Keys.None, Keys.Space }
        .Concat(Enumerable.Range('A', 26).Select(i => (Keys)i))
        .Concat(Enumerable.Range('0', 10).Select(i => (Keys)i))
        .Concat(Enumerable.Range((int)Keys.F1, 24).Select(i => (Keys)i))
        .Concat(new[] { Keys.Left, Keys.Right, Keys.Up, Keys.Down }).ToArray();
    internal static string Label(Keys k) => k switch {
        Keys.None => Language.Text("None", "없음"),
        >= Keys.D0 and <= Keys.D9 => ((char)k).ToString(),
        _ => k.ToString()
    };
    internal bool Valid => Modifiers is > 0 and <= (Mods)15 && Extras.Contains(Key);
    internal int Packed => ((int)Modifiers << 16) | (int)Key;
    internal static Shortcut Decode(object? value) {
        if (value is int n) {
            var saved = new Shortcut((Mods)(n >> 16), (Keys)(n & 65535));
            if (saved.Valid) return saved;
        }
        return new(Mods.Ctrl, Keys.None);
    }
    public override string ToString() {
        var mods = Modifiers;
        return string.Join(" + ", Options.Where(m => (mods & m) != 0)) +
            (Key == Keys.None ? "" : " + " + Label(Key));
    }
    internal bool Matches(Mods current, Func<Keys,bool> down) =>
        current == Modifiers && (Key == Keys.None || down(Key));
}

internal sealed class ShortcutBinding : IDisposable
{
    [DllImport("user32.dll")] static extern short GetAsyncKeyState(int key);
    [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr window, int id, int mods, int key);
    [DllImport("user32.dll")] static extern bool UnregisterHotKey(IntPtr window, int id);
    static bool Down(Keys key) => GetAsyncKeyState((int)key) < 0;
    static Mods Pressed => (Down(Keys.ControlKey) ? Mods.Ctrl : 0) |
        (Down(Keys.Menu) ? Mods.Alt : 0) | (Down(Keys.ShiftKey) ? Mods.Shift : 0) |
        (Down(Keys.LWin) || Down(Keys.RWin) ? Mods.Win : 0);
    internal Shortcut? Current { get; private set; }
    internal bool Held => Current is Shortcut s && s.Matches(Pressed, Down);
    int id;
    internal bool Bind(Shortcut next) {
        if (!next.Valid) return false;
        if (Current == next) return true;
        int nextId = id == 1 ? 2 : 1;
        const int noRepeat = 0x4000;
        if (next.Key != Keys.None &&
            !RegisterHotKey(IntPtr.Zero, nextId, (int)next.Modifiers | noRepeat, (int)next.Key))
            return false;
        if (id != 0) UnregisterHotKey(IntPtr.Zero, id);
        id = next.Key == Keys.None ? 0 : nextId;
        Current = next;
        return true;
    }
    public void Dispose() {
        if (id != 0) UnregisterHotKey(IntPtr.Zero, id);
        id = 0;
        Current = null;
    }

    internal sealed class Recorder : Form {
        internal Action<Shortcut>? Preview;

        protected override bool ProcessCmdKey(ref Message msg, Keys keyData) {
            var key = keyData & Keys.KeyCode;
            if (key == Keys.Escape) { DialogResult = DialogResult.Cancel; return true; }
            var mods = (keyData.HasFlag(Keys.Control) ? Mods.Ctrl : 0) |
                (keyData.HasFlag(Keys.Alt) ? Mods.Alt : 0) |
                (keyData.HasFlag(Keys.Shift) ? Mods.Shift : 0) |
                (Pressed & Mods.Win);
            if (mods == 0 && key is Keys.Return or Keys.Tab) return base.ProcessCmdKey(ref msg, keyData);
            if ((msg.LParam.ToInt64() & (1L << 30)) != 0) return true;
            Record(mods, key);
            return true;
        }
        internal void Record(Mods mods, Keys key) {
            Mods added = key switch {
                Keys.ControlKey or Keys.LControlKey or Keys.RControlKey => Mods.Ctrl,
                Keys.ShiftKey or Keys.LShiftKey or Keys.RShiftKey => Mods.Shift,
                Keys.Menu or Keys.LMenu or Keys.RMenu => Mods.Alt,
                Keys.LWin or Keys.RWin => Mods.Win,
                _ => 0
            };
            Preview?.Invoke(new Shortcut(mods | added, added == 0 ? key : Keys.None));
        }
    }

    internal void Edit(Shortcut initial) {
        using var form = new Recorder {
            Text = "PathGrab · " + Text("Activation key", "활성화 키"),
            StartPosition = FormStartPosition.CenterScreen,
            FormBorderStyle = FormBorderStyle.FixedDialog, MinimizeBox = false, MaximizeBox = false,
            AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, Padding = new Padding(14)
        };
        var layout = new FlowLayoutPanel { AutoSize = true, FlowDirection = FlowDirection.TopDown,
            WrapContents = false, Dock = DockStyle.Fill };
        form.Controls.Add(layout);
        layout.Controls.Add(new Label { AutoSize = true, Text = Text(
            "Press your shortcut, then press Enter to save.\nModifiers alone work too. Esc cancels.",
            "원하는 키를 함께 누르고 Enter로 저장하세요.\n보조 키만 눌러도 됩니다. Esc로 취소할 수 있습니다.") });
        var preview = new Label { Text = initial.ToString(), AutoSize = true,
            MinimumSize = new System.Drawing.Size(300, 48), TextAlign = System.Drawing.ContentAlignment.MiddleCenter,
            BackColor = System.Drawing.SystemColors.Window, BorderStyle = BorderStyle.FixedSingle,
            Margin = new Padding(3, 10, 3, 10) };
        layout.Controls.Add(preview);
        var reset = new Button { Text = Text("Restore default (Ctrl)", "기본값으로 초기화 (Ctrl)"),
            AutoSize = true, Anchor = AnchorStyles.None, FlatStyle = FlatStyle.Flat };
        reset.FlatAppearance.BorderSize = 0;
        reset.Click += (_, _) => form.Record(Mods.Ctrl, Keys.None);
        layout.Controls.Add(reset);
        var buttons = new FlowLayoutPanel { AutoSize = true, Anchor = AnchorStyles.Right };
        layout.Controls.Add(buttons);
        var save = new Button { Text = Text("Save", "저장"), AutoSize = true };
        var cancel = new Button { Text = Text("Cancel", "취소"), DialogResult = DialogResult.Cancel, AutoSize = true };
        buttons.Controls.AddRange(new Control[] { save, cancel });
        form.CancelButton = cancel;
        form.AcceptButton = save;
        var next = initial;
        form.Preview = choice => {
            next = choice;
            save.Enabled = choice.Valid;
            preview.Text = choice.Valid ? choice.ToString() : choice.Modifiers == 0
                ? Text("Include a modifier key", "보조 키를 함께 누르세요")
                : Text("Try another key", "다른 키를 눌러 주세요");
        };
        save.Click += (_, _) => {
            if (Bind(next)) form.DialogResult = DialogResult.OK;
            else {
                preview.Text = Text("Shortcut unavailable. Try another.", "다른 조합을 눌러 주세요.");
                save.Enabled = false;
            }
        };
        var previous = Current;
        if (id != 0) {
            UnregisterHotKey(IntPtr.Zero, id);
            id = 0;
            Current = null;
        }
        try { form.ShowDialog(); }
        finally { if (Current == null && previous is Shortcut old) Bind(old); }
    }
}
