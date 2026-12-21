using System;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using System.Threading;

static class UpdateTests
{
    static void Reject(Action run) {
        try { run(); }
        catch (Exception e) when (e is InvalidDataException or CryptographicException) { return; }
        throw new Exception("Accepted invalid update");
    }
    internal static void Check() {
        using var item = Updates.CreateItem();
        var current = new Version(1,0,2);
        static byte[] Release(string tag) => Encoding.UTF8.GetBytes(
            $"{{\"tag_name\":\"{tag}\",\"prerelease\":false,\"draft\":false}}");
        if (Updates.Newer(Release("v1.0.2"), current) != null ||
            Updates.Newer(Release("v1.0.1"), current) != null ||
            Updates.Newer(Release("v1.0.10"), current) != new Version(1,0,10))
            throw new Exception("Version comparison failed");
        Reject(() => Updates.Newer(Release("v1.0.3-beta"), current));
        var sums = File.ReadAllBytes("tests/update/SHA256SUMS.txt");
        var sig = File.ReadAllBytes("tests/update/SHA256SUMS.txt.sig");
        string name = Updates.Installer(current);
        var hash = Updates.Expected(sums, sig, name);
        if (Convert.ToHexStringLower(hash) != "c4368feb42f117560b027397d9b8261fedccf3e6ae479311a16da40a3c66ba96")
            throw new Exception("Wrong Windows digest");
        Reject(() => Updates.Expected(sums, sig, Updates.Installer(new Version(1,0,3))));
        sums[0] ^= 1;
        Reject(() => Updates.Expected(sums, sig, name));
        sums[0] ^= 1;
        sig[^1] ^= 1;
        Reject(() => Updates.Expected(sums, sig, name));
        using var file = new MemoryStream(sums);
        Reject(() => Updates.Verify(file, hash, CancellationToken.None).GetAwaiter().GetResult());
        file.Position = 0;
        Updates.Verify(file, SHA256.HashData(sums), CancellationToken.None).GetAwaiter().GetResult();
        Console.WriteLine("Update signature, asset binding, tampering and versions OK");
    }
}
