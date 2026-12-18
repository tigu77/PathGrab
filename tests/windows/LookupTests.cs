using System;

static class LookupTests
{
    internal static void Check()
    {
        const string first = @"C:\one.txt", second = @"C:\two.txt";
        const string pair = first + " " + second;
        static bool Exists(string path) => path is first or second or @"C:\space here.txt";
        static void Expect(string? actual, string? expected)
        {
            if (actual != expected) throw new Exception($"Got '{actual}', expected '{expected}'");
        }

        var search = new PathLookup(Exists);
        search.Remember(null, first);
        search.Remember("file:///C:/two.txt", null);
        Expect(search.Fallback(), second);
        Expect(search.Line(pair, 2), first);
        Expect(search.Label(pair, 16, pair.Length, 16), second);
        Expect(search.Label(pair, first.Length, pair.Length, 16), null);
        Expect(search.Label(pair, pair.Length, pair.Length, 16), null);
        Expect(search.Label(first + "\n" + second, 1, 250, 16), null);
        Expect(search.Fallback(), null);

        Expect(search.Line("cd C:/one.txt && echo", 6), first);
        Expect(search.Line("C:/space here.txt", 9), @"C:\space here.txt");
        Expect(search.Label("C:/two.txt", 4, 10, 70), second);
        Expect(PathLookup.Find(@"D:/work\sub/file.txt", 12, _ => true), @"D:\work\sub\file.txt");
        Expect(PathLookup.Find("C:/", 2, _ => true), @"C:\");
        Expect(PathLookup.Find("https://example.org/C:/one.txt", 25, _ => true), null);
        Expect(PathLookup.Find("C://example.org", 6, _ => true), null);
        Expect(PathLookup.Find("//server/share", 6, _ => true), null);
        Expect(search.Line("C:/gone.txt", 6), null);

        var missing = new PathLookup(Exists);
        missing.Remember(first, second);
        Expect(missing.Line(@"C:\gone.txt", 4), null);
        Expect(missing.Fallback(), null);
        Expect(PathLookup.LocalTarget("file:///C:/space%20here.txt", Exists), @"C:\space here.txt");
        foreach (var invalid in new[] { @"\\server\share", "https://example.org", "file://server/share",
                "file:///C:/one.txt?q", @"C:\one.txt:stream", "C:\\one.txt\n", "Open " + first })
            Expect(PathLookup.LocalTarget(invalid, _ => true), null);
        Console.WriteLine("Path lookup checks passed");
    }
}
