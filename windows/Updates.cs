using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net.Http;
using System.Reflection;
using System.Security.Cryptography;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using static Language;

internal static class Updates
{
    const string PublicKey = "MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAElSIlZGsP3oi9lxfZhWZ+keG0NmVQZsnfMd54/yV+hzAewxLgFwIg0CdlW4lejrdI4SSJIFqF4fGxy0M9Ovg3fA==";
    const string Latest = "https://api.github.com/repos/tigu77/PathGrab/releases/latest";
    const string Releases = "https://github.com/tigu77/PathGrab/releases/download/";
    const string Sums = "SHA256SUMS.txt";
    internal const string InstallArgs = "/SILENT /NORESTART /PATHGRABUPDATE=1";
    static string Check => Text("Check for Updates…", "업데이트 확인…");
    internal static string Installer(Version v) => $"PathGrab-{v}-Windows-x64-Setup.exe";

    internal static Version? Newer(byte[] data, Version current) {
        using var json = JsonDocument.Parse(data);
        var root = json.RootElement;
        string? tag = root.GetProperty("tag_name").GetString();
        if (root.GetProperty("draft").GetBoolean() || root.GetProperty("prerelease").GetBoolean() ||
            tag == null || !tag.StartsWith('v') || !Version.TryParse(tag[1..], out var v) ||
            v.Build < 0 || v.Revision >= 0 || tag != "v" + v) throw new InvalidDataException();
        return v > current ? v : null;
    }

    internal static byte[] Expected(byte[] sums, byte[] signature, string name) {
        using var key = ECDsa.Create();
        key.ImportSubjectPublicKeyInfo(Convert.FromBase64String(PublicKey), out _);
        if (!key.VerifyData(sums, signature, HashAlgorithmName.SHA256, DSASignatureFormat.Rfc3279DerSequence))
            throw new CryptographicException();
        var row = System.Text.Encoding.UTF8.GetString(sums).Split('\n')
            .SingleOrDefault(line => line.Length == 66 + name.Length && line[64..] == "  " + name);
        if (row == null) throw new InvalidDataException();
        return Convert.FromHexString(row[..64]);
    }

    internal static async Task Verify(Stream stream, byte[] expected, CancellationToken token) {
        if (!CryptographicOperations.FixedTimeEquals(await SHA256.HashDataAsync(stream, token).ConfigureAwait(false), expected))
            throw new InvalidDataException();
    }

    internal static ToolStripMenuItem CreateItem() {
        var item = new ToolStripMenuItem(Check);
        item.Click += async (_, _) => {
            if (!item.Enabled) return;
            item.Enabled = false;
            try { await Run(item); }
            catch (Exception error) {
                bool network = error is HttpRequestException or OperationCanceledException;
                MessageBox.Show(network
                    ? Text("Could not reach the GitHub release. Try again later.", "GitHub 릴리스에 연결할 수 없습니다. 잠시 후 다시 시도하세요.")
                    : Text("Could not verify or start the update. Check the release on GitHub.", "업데이트를 검증하거나 실행할 수 없습니다. GitHub 릴리스를 확인하세요."),
                    "PathGrab", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            } finally { item.Text = Check; item.Enabled = true; }
        };
        return item;
    }

    static async Task Run(ToolStripMenuItem item) {
        var current = new Version(Assembly.GetExecutingAssembly().GetName().Version!.ToString(3));
        using var http = new HttpClient(new HttpClientHandler { UseCookies = false }) {
            Timeout = TimeSpan.FromSeconds(25), MaxResponseContentBufferSize = 1024 * 1024
        };
        http.DefaultRequestHeaders.UserAgent.ParseAdd("PathGrab/" + current);
        item.Text = Text("Checking…", "업데이트 확인 중…");
        var v = Newer(await http.GetByteArrayAsync(Latest), current);
        if (v == null) {
            MessageBox.Show(Text($"PathGrab {current} is up to date.", $"최신 버전을 사용 중입니다. (PathGrab {current})"), "PathGrab");
            return;
        }
        string url = $"{Releases}v{v}/", name = Installer(v);
        var expected = Expected(await http.GetByteArrayAsync(url + Sums),
            await http.GetByteArrayAsync(url + Sums + ".sig"), name);
        if (MessageBox.Show(Text($"Install PathGrab {v}? The app will restart.",
            $"PathGrab {v}을 설치하시겠습니까? 설치 후 앱이 다시 시작됩니다."),
            $"PathGrab {current} → {v}", MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) return;

        item.Text = Text("Downloading update…", "업데이트 다운로드 중…");
        using var progress = new Form {
            Text = "PathGrab " + v, FormBorderStyle = FormBorderStyle.FixedDialog,
            StartPosition = FormStartPosition.CenterScreen, MinimizeBox = false, MaximizeBox = false,
            ClientSize = new System.Drawing.Size(330, 84), Padding = new Padding(16)
        };
        var bar = new ProgressBar { Dock = DockStyle.Bottom, Style = ProgressBarStyle.Marquee };
        progress.Controls.Add(new Label { Text = item.Text, AutoSize = true, Dock = DockStyle.Top });
        progress.Controls.Add(bar);
        using var timeout = new CancellationTokenSource(TimeSpan.FromMinutes(5));
        progress.FormClosed += (_, _) => timeout.Cancel();
        progress.Show();
        // Keep at most one installer, including across version changes.
        var folder = Directory.CreateDirectory(Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "PathGrab", "Updates"));
        string path = Path.Combine(folder.FullName, "PathGrab-Setup.exe");
        File.Delete(path);
        bool started = false;
        try {
            var token = timeout.Token;
            using var response = await http.GetAsync(url + name, HttpCompletionOption.ResponseHeadersRead, token);
            response.EnsureSuccessStatusCode();
            const int limit = 160 * 1024 * 1024;
            if (response.Content.Headers.ContentLength > limit) throw new InvalidDataException();
            await using (var input = await response.Content.ReadAsStreamAsync(token))
            await using (var file = new FileStream(path, FileMode.CreateNew, FileAccess.ReadWrite, FileShare.None, 81920, true)) {
                var buffer = new byte[81920];
                int n;
                while ((n = await input.ReadAsync(buffer, token)) > 0) {
                    if (file.Position + n > limit) throw new InvalidDataException();
                    await file.WriteAsync(buffer.AsMemory(0, n), token);
                }
                file.Position = 0;
                await Verify(file, expected, token);
            }
            token.ThrowIfCancellationRequested();
            // Preserve Windows' normal downloaded-file checks when launching Setup.
            File.WriteAllText(path + ":Zone.Identifier", "[ZoneTransfer]\r\nZoneId=3\r\n");
            using var setup = Process.Start(new ProcessStartInfo(path, InstallArgs) {
                UseShellExecute = true, WorkingDirectory = folder.FullName
            }) ?? throw new IOException();
            started = true;
            Application.Exit();
        } catch (OperationCanceledException) when (progress.IsDisposed) {
            // Closing the progress window cancels the download.
        } catch (System.ComponentModel.Win32Exception e) when (e.NativeErrorCode == 1223) {
            // User cancelled the Windows launch prompt.
        } finally {
            if (!started) File.Delete(path);
        }
    }
}
