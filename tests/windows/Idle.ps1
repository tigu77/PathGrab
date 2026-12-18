# Run both release builds on the same isolated runner, without touching user input.
$ErrorActionPreference = 'Stop'
# Processor time is rounded to scheduler ticks. Also record actual process cycles.
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class ProcessCycles {
    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool QueryProcessCycleTime(IntPtr handle, out ulong count);
    public static ulong Read(IntPtr handle) {
        if (!QueryProcessCycleTime(handle, out var count)) throw new System.ComponentModel.Win32Exception();
        return count;
    }
}
"@
$apps = @()
try {
    foreach ($build in 'before','after') {
        $apps += Start-Process "build/$build/PathGrab.exe" -PassThru
    }
    Start-Sleep 5
    $initial = foreach ($app in $apps) { $app.Refresh(); $app.TotalProcessorTime.TotalMilliseconds }
    $cycles = foreach ($app in $apps) { [ProcessCycles]::Read($app.Handle) }
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $samples = foreach ($i in 1..61) {
        Start-Sleep 1
        foreach ($app in $apps) {
            $app.Refresh()
            if ($app.HasExited) { throw "PathGrab exited" }
            [pscustomobject]@{ Id=$app.Id; RSS=$app.WorkingSet64; Private=$app.PrivateMemorySize64 }
        }
    }
    foreach ($n in 0,1) {
        $app = $apps[$n]
        $app.Refresh()
        $delta = [ProcessCycles]::Read($app.Handle) - $cycles[$n]
        $cpu = $app.TotalProcessorTime.TotalMilliseconds - $initial[$n]
        $elapsed = $clock.Elapsed.TotalMilliseconds
        $rows = $samples | Where-Object Id -eq $app.Id
        $rss = ($rows.RSS | Sort-Object)[30]
        $priv = ($rows.Private | Sort-Object)[30]
        "idle {0}: elapsed={1:F2}s cpu={2:F3}ms core={3:F4}% RSS={4:F2}MiB private={5:F2}MiB cycles={6}" -f @('before','after')[$n],($elapsed/1000),$cpu,($cpu*100/$elapsed),($rss/1MB),($priv/1MB),$delta
    }
} finally {
    foreach ($app in $apps) { if (!$app.HasExited) { $app.Kill() } }
}
