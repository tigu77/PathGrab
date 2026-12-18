# Exercise a real interactive setup on the isolated Windows CI desktop.
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true') { throw 'CI only' }
$setup = (Get-Item dist/*.exe).FullName
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class SetupWindow {
    [DllImport("user32.dll", CharSet=CharSet.Unicode)]
    static extern int GetClassName(IntPtr hwnd, StringBuilder text, int size);
    public static string Class(IntPtr hwnd) {
        var text = new StringBuilder(128);
        GetClassName(hwnd, text, text.Capacity);
        return text.ToString();
    }
}
"@
$process = Start-Process $setup -PassThru
try {
    $ready = $false
    for ($i = 0; $i -lt 120; $i++) {
        Start-Sleep -Milliseconds 200
        $children = Get-CimInstance Win32_Process -Filter "ParentProcessId=$($process.Id)"
        foreach ($child in $children) {
            $window = Get-Process -Id $child.ProcessId -ErrorAction SilentlyContinue
            if (!$window -or !$window.MainWindowHandle) { continue }
            $class = [SetupWindow]::Class($window.MainWindowHandle)
            Write-Host "Setup window: $class - $($window.MainWindowTitle)"
            if ($class -eq 'TSelectLanguageForm') { throw 'Unexpected language prompt' }
            if ($class -eq 'TWizardForm') { $ready = $true; break }
        }
        if ($ready) { break }
    }
    if (!$ready) { throw 'No installer wizard detected' }
} finally {
    if (!$process.HasExited) { $process.Kill($true); $process.WaitForExit() }
}
# Seed the opposite installer language, then check that an upgrade uses the OS UI.
$expected = if ((Get-UICulture).TwoLetterISOLanguageName -eq 'ko') { 'korean' } else { 'english' }
$other = if ($expected -eq 'korean') { 'english' } else { 'korean' }
$run = Start-Process $setup "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /LANG=$other /SAVEINF=first.inf" -Wait -PassThru
if ($run.ExitCode -ne 0 -or !(Select-String -Path first.inf -Pattern "^Lang=$other$")) { throw 'Initial language failed' }
Write-Host "First installation: $other"
