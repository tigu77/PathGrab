using System;
using System.Windows.Automation;
using System.Windows.Automation.Text;

sealed partial class Grab
{
    // TextUnit.Line can be a display row. Read on both sides of the insertion
    // point so a wrapped directory prefix cannot win over the complete file.
    internal static string? FromRange(TextPatternRange cursor, PathLookup search, bool suspectZero = false)
    {
        const TextPatternRangeEndpoint start = TextPatternRangeEndpoint.Start;
        const TextPatternRangeEndpoint end = TextPatternRangeEndpoint.End;
        var before = cursor.Clone();
        before.MoveEndpointByRange(end, cursor, start);
        var after = before.Clone();
        int previous = 0;
        foreach (int radius in new[] { 256, 2049 }) {
            int step = radius - previous;
            previous = radius;
            int left = before.MoveEndpointByUnit(start, TextUnit.Character, -step);
            int right = after.MoveEndpointByUnit(end, TextUnit.Character, step);
            string prefix = before.GetText(4097);
            string suffix = after.GetText(4097);
            if (prefix.Length > 4096 || suffix.Length > 4096) return null;
            var line = PathLookup.LogicalLine(prefix, suffix, left == -step, right == step);
            if (line is { } span)
                return suspectZero && span.Offset == 0 ? null : search.Line(span.Text, span.Offset);
        }
        return null;
    }

    static readonly TreeWalker Walker = TreeWalker.ControlViewWalker;

    static string? Lookup(System.Drawing.Point point, out System.Drawing.Rectangle surface)
    {
        surface = default;
        System.Drawing.Rectangle candidate = default;
        var p = new System.Windows.Point(point.X, point.Y);
        var search = new PathLookup();
        var el = AutomationElement.FromPoint(p);
        AutomationElement? canvas = null;
        for (int depth=0; depth<8 && el != null; depth++, el=Walker.GetParent(el)) {
            if (el.Current.IsPassword) return null;
            var type = el.Current.ControlType;

            bool label = type == ControlType.Text || type == ControlType.Hyperlink;
            var bounds = el.Current.BoundingRectangle;
            if (depth == 0 && bounds.Contains(p) && !bounds.IsEmpty)
                candidate = System.Drawing.Rectangle.FromLTRB((int)Math.Ceiling(bounds.Left),
                    (int)Math.Ceiling(bounds.Top), (int)Math.Floor(bounds.Right), (int)Math.Floor(bounds.Bottom));
            if (type == ControlType.Window) break;
            if (!bounds.IsEmpty && !bounds.Contains(p)) continue;
            if (depth == 0 && (type == ControlType.Image || type == ControlType.Custom))
                canvas = el;

            if (el.TryGetCurrentPattern(TextPattern.Pattern, out var pattern)) {
                var range = ((TextPattern)pattern).RangeFromPoint(p);
                bool suspectZero = label && !bounds.IsEmpty && p.X-bounds.Left > bounds.Height;
                if (range != null && FromRange(range, search, suspectZero) is string file) return file;
                if (type == ControlType.Edit) break;
            }
            if (bounds.IsEmpty) continue;
            if (label && search.Label(el.Current.Name, p.X-bounds.Left, bounds.Width, bounds.Height) is string path)
                return path;
            if (depth <= 2 && search.NeedsMetadata && (label || type == ControlType.Button || type == ControlType.Group)) {
                string? link = type == ControlType.Hyperlink &&
                    el.TryGetCurrentPattern(ValuePattern.Pattern, out var value)
                    ? ((ValuePattern)value).Current.Value : null;
                search.Remember(link, bounds.Height <= 80 ? el.Current.HelpText : null);
            }
        }
        // A canvas can cover a separate accessible text layer. Never scan the desktop.
        if (canvas != null) {
            int budget = 72;
            var root = Walker.GetParent(canvas);
            if (root != null && root.Current.ControlType != ControlType.Window &&
                Nearby(root, p, search, 6, ref budget) is string nearby) return nearby;
        }
        var fallback = search.Fallback();
        if (fallback == null) surface = candidate;
        return fallback;
    }

    static string? Nearby(AutomationElement root, System.Windows.Point p, PathLookup search,
                          int depth, ref int budget)
    {
        if (depth == 0 || budget <= 0) return null;
        for (var child = Walker.GetFirstChild(root); child != null; child = Walker.GetNextSibling(child)) {
            if (--budget < 0) break;
            var bounds = child.Current.BoundingRectangle;
            if (!bounds.Contains(p) || child.Current.IsPassword || child.Current.IsOffscreen) continue;
            var type = child.Current.ControlType;
            if (type == ControlType.Image) continue;
            if (type == ControlType.Text &&
                search.Label(child.Current.Name, p.X-bounds.Left, bounds.Width, bounds.Height) is string path)
                return path;
            if (Nearby(child, p, search, depth-1, ref budget) is string nested) return nested;
        }
        return null;
    }
}
