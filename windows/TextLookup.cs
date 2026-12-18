using System;
using System.Windows.Automation;
using System.Windows.Automation.Text;

sealed partial class Grab
{
    static readonly char[] Breaks = ['\r', '\n', '\u0085', '\u2028', '\u2029'];

    // TextUnit.Line can be a display row. Read on both sides of the insertion
    // point so a wrapped directory prefix cannot win over the complete file.
    internal static string? FromRange(TextPatternRange cursor)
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
            var line = LogicalLine(prefix, suffix, left == -step, right == step);
            if (line is { } span) return Find(span.Text, span.Offset);
        }
        return null;
    }

    internal static (string Text, int Offset)? LogicalLine(
        string before, string after, bool clippedStart, bool clippedEnd)
    {
        int first = before.LastIndexOfAny(Breaks) + 1;
        int last = after.IndexOfAny(Breaks);
        if ((first == 0 && clippedStart) || (last < 0 && clippedEnd)) return null;
        if (last < 0) last = after.Length;
        int offset = before.Length - first;
        if (offset + last is 0 or > 4096) return null;
        // RangeFromPoint can snap to the insertion point following the last glyph.
        return (before[first..] + after[..last], last == 0 ? offset - 1 : offset);
    }
}
