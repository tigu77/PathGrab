using System;
using System.IO;
using System.Text.RegularExpressions;

// No UI Automation dependencies. All text positions are UTF-16 offsets.
internal sealed class PathLookup
{
    static readonly char[] Breaks = ['\r', '\n', '\u0085', '\u2028', '\u2029'];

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

    static readonly Regex Starts = new(@"(?<![\w:/\\])(?:[A-Za-z]:[\\/]|file:///[A-Za-z]:/)", RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);
    readonly Func<string,bool> exists;
    bool sawPath;
    string? link, help;

    internal PathLookup(Func<string,bool>? exists = null) => this.exists = exists ?? Exists;
    static bool Exists(string path) => File.Exists(path) || Directory.Exists(path);

    // Accept only drive-letter paths, never UNC, device paths or web targets.
    internal static string? LocalTarget(string value, Func<string,bool>? exists = null)
    {
        if (value.Length is < 3 or > 4096 || value.IndexOfAny(Breaks) >= 0) return null;
        if (value.StartsWith("file:///", StringComparison.OrdinalIgnoreCase)) {
            if (!Uri.TryCreate(value, UriKind.Absolute, out var url) || !url.IsFile ||
                url.Host.Length != 0 || url.Query.Length != 0 || url.Fragment.Length != 0) return null;
            value = url.LocalPath;
        }
        // Normalize after hit testing, so the original text offsets stay intact.
        value = value.Replace('/', '\\');
        if (value.Length > 3 && value[3] == '\\') return null;
        if (value.Length < 3 || !char.IsAsciiLetter(value[0]) || value[1] != ':' || value[2] != '\\' ||
            value.EndsWith(' ') || value.EndsWith('.') ||
            value.AsSpan(2).ContainsAny(":/*?\"<>|\0\r\n".AsSpan())) return null;
        return (exists ?? Exists)(value) ? value : null;
    }

    internal static string? Find(string text, int offset, Func<string,bool>? exists = null)
    {
        if (offset < 0 || offset >= text.Length || text.Length > 4096) return null;
        int budget = 64;
        foreach (Match start in Starts.Matches(text)) {
            if (start.Index > offset) break;
            for (int end=text.Length; end>offset && end>=start.Index+3; end--) {
                if (end == start.Index+3 && end < text.Length && !char.IsWhiteSpace(text[end])) continue;
                if (end < text.Length && !char.IsWhiteSpace(text[end]) &&
                    !"'\"<>),;:]}!.?\u0060".Contains(text[end])) continue;
                if (--budget < 0) return null;
                if (LocalTarget(text[start.Index..end], exists) is string path) return path;
            }
        }
        return null;
    }

    internal string? Line(string text, int offset)
    {
        if (!text.Contains('\\') && !text.Contains('/')) return null;
        sawPath = true;
        return Find(text, offset, exists);
    }

    internal string? Label(string text, double x, double width, double height)
    {
        if (text.Length is 0 or > 4096 || x < 0 || x >= width || width <= 1 ||
            height <= 1 || text.IndexOfAny(Breaks) >= 0) return null;
        if (text.Contains('\\') || text.Contains('/')) sawPath = true;
        if (height >= 60) return LocalTarget(text, exists);
        return Line(text, (int)(x / width * text.Length));
    }

    internal bool NeedsMetadata => !sawPath && link == null;

    internal void Remember(string? target, string? tooltip)
    {
        if (!string.IsNullOrWhiteSpace(target)) link ??= target;
        if (!string.IsNullOrWhiteSpace(tooltip)) help ??= tooltip;
    }

    internal string? Fallback() =>
        !sawPath && (link ?? help) is string target ? LocalTarget(target, exists) : null;
}
