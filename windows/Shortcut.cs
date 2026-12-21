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

    internal void Edit(Shortcut initial) {
        using var form = new Form {
            Text = "PathGrab · " + Text("Activation key", "활성화 키"),
            StartPosition = FormStartPosition.CenterScreen,
            FormBorderStyle = FormBorderStyle.FixedDialog, MinimizeBox = false, MaximizeBox = false,
            AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, Padding = new Padding(14)
        };
        var layout = new FlowLayoutPanel { AutoSize = true, FlowDirection = FlowDirection.TopDown,
            WrapContents = false, Dock = DockStyle.Fill };
        form.Controls.Add(layout);
        layout.Controls.Add(new Label { AutoSize = true, Text = Text(
            "Choose one or more modifiers.\nAn extra key reserves the shortcut across apps.",
            "보조 키를 하나 이상 선택하세요.\n추가 키를 지정하면 모든 앱에서 이 조합을 PathGrab이 사용합니다.") });
        var row = new FlowLayoutPanel { AutoSize = true, WrapContents = false };
        layout.Controls.Add(row);
        var boxes = Shortcut.Options.Select(m => new CheckBox {
            AutoSize = true, Checked = (initial.Modifiers & m) != 0, Text = m.ToString()
        }).ToArray();
        row.Controls.AddRange(boxes);
        var extra = new FlowLayoutPanel { AutoSize = true, WrapContents = false };
        layout.Controls.Add(extra);
        extra.Controls.Add(new Label { AutoSize = true, Anchor = AnchorStyles.Left, Text = Text("Extra key", "추가 키") });
        var list = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList };
        list.Items.AddRange(Shortcut.Extras.Select(Shortcut.Label).ToArray());
        list.SelectedIndex = Array.IndexOf(Shortcut.Extras, initial.Key);
        extra.Controls.Add(list);
        var buttons = new FlowLayoutPanel { AutoSize = true, Anchor = AnchorStyles.Right };
        layout.Controls.Add(buttons);
        var save = new Button { Text = Text("Save", "저장"), AutoSize = true };
        var cancel = new Button { Text = Text("Cancel", "취소"), DialogResult = DialogResult.Cancel, AutoSize = true };
        buttons.Controls.AddRange(new Control[] { save, cancel });
        form.CancelButton = cancel;
        form.AcceptButton = save;
        save.Click += (_, _) => {
            Mods mods = 0;
            for (int i = 0; i < boxes.Length; i++) if (boxes[i].Checked) mods |= Shortcut.Options[i];
            var next = new Shortcut(mods, Shortcut.Extras[list.SelectedIndex]);
            if (Bind(next)) form.DialogResult = DialogResult.OK;
            else MessageBox.Show(form, mods == 0 ?
                Text("Choose at least one modifier.", "보조 키를 하나 이상 선택하세요.") :
                Text("Shortcut unavailable. Choose another combination.", "등록할 수 없는 조합입니다. 다른 조합을 선택하세요."), "PathGrab");
        };
        form.ShowDialog();
    }
}
