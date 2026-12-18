using System;
using System.IO;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Automation;
using System.Windows.Controls;
using System.Windows.Interop;

static class WrappedPaths
{
    static string? Resolve(string text, int position)
    {
        var row = PathLookup.LogicalLine(text[..position], text[position..], false, false);
        return row is { } span ? PathLookup.Find(span.Text, span.Offset) : null;
    }

    public static void Check(string file)
    {
        var parent = Path.GetDirectoryName(file)!;
        var padded = "previous\r\n" + file + "\r\nnext";
        for (int i = 0; i < file.Length; i++)
            if (Resolve(padded, 10+i) != file) throw new Exception($"Mismatch at {i}");
        foreach (string br in new[] { "\r\n", "\n", "\r", "\u2028", "\u2029" }) {
            var split = file.Insert(file.Length - 3, br);
            if (Resolve(split, 3) != null || Resolve(split, split.Length-1) != null)
                throw new Exception("Joined across a line break");
        }
        if (PathLookup.LogicalLine(parent, "", false, true) != null ||
            PathLookup.LogicalLine("", file, true, false) != null ||
            Resolve(parent, 5) != parent) throw new Exception("Incorrect handling of path boundaries");
        Console.WriteLine("All offsets, real breaks, folders and clipping passed");

        // Exercise the actual Windows UI Automation provider with a narrow text box.
        CheckField(file, file);
        CheckField(file.Replace('\\', '/'), file);
    }

    static void CheckField(string text, string file)
    {
        var field = new TextBox { Text = text, TextWrapping = TextWrapping.Wrap,
            FontSize = 15, AcceptsReturn = true, FontFamily = new System.Windows.Media.FontFamily("Consolas") };
        AutomationProperties.SetAutomationId(field, "WrapFixture");
        var window = new Window { Width = 250, Height = 360, Content = field, Left = 20, Top = 20 };
        window.Show();
        try {
            window.UpdateLayout();
            if (field.LineCount < 3) throw new Exception("Text did not wrap");
            var handle = new WindowInteropHelper(window).Handle;
            Point At(int i) {
                Rect r = field.GetRectFromCharacterIndex(i);
                return field.PointToScreen(new Point(r.X + 1, r.Y + r.Height/2));
            }
            var points = new[] { At(2), At(file.Length/2), At(file.Length-2) };
            if (points[0].Y >= points[2].Y) throw new Exception("Expected separate visual rows");
            var test = Task.Run(() => {
                var root = AutomationElement.FromHandle(handle);
                var el = root.FindFirst(TreeScope.Descendants,
                    new PropertyCondition(AutomationElement.AutomationIdProperty, "WrapFixture"));
                var pattern = (TextPattern)el.GetCurrentPattern(TextPattern.Pattern);
                foreach (var point in points) {
                    var range = pattern.RangeFromPoint(point);
                    var result = Grab.FromRange(range, new PathLookup());
                    if (result != file) throw new Exception($"UIA lookup failed at {point}: {result}");
                }
            });
            var frame = new System.Windows.Threading.DispatcherFrame();
            var dispatch = field.Dispatcher;
            _ = test.ContinueWith(_ => dispatch.InvokeAsync(() => { frame.Continue = false; }));
            System.Windows.Threading.Dispatcher.PushFrame(frame);
            test.GetAwaiter().GetResult();
            Console.WriteLine($"UI Automation passed across {field.LineCount} visual rows");
        } finally { window.Close(); }
    }
}
