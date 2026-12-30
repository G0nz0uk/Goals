param(
    [string]$OutDir,
    [string]$Process = 'winuae64',
    [int]$Seconds = 480,
    [int]$EveryMs = 250
)
# Passive recorder: captures one program's window (WinUAE by default; -Process Goal-v2 for
# the port) only while it is the foreground window. Frames go to reference/ (gitignored: they
# show the original's graphics and must never be committed).
# Sends no input and never changes focus, so the player can play normally.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public class UaeWatch {
 [StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out Rect r);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
}
'@
New-Item -ItemType Directory -Force $OutDir | Out-Null
$end = (Get-Date).AddSeconds($Seconds)
$n = 0
while ((Get-Date) -lt $end) {
    $p = @(Get-Process $Process -ErrorAction SilentlyContinue | Where-Object MainWindowHandle -NE 0)
    if ($p.Count -eq 0) { break }
    $h = $p[0].MainWindowHandle
    if ([UaeWatch]::GetForegroundWindow() -eq $h) {
        $r = New-Object UaeWatch+Rect; [void][UaeWatch]::GetWindowRect($h, [ref]$r)
        $b = New-Object System.Drawing.Bitmap(($r.Right - $r.Left), ($r.Bottom - $r.Top))
        $g = [System.Drawing.Graphics]::FromImage($b)
        $g.CopyFromScreen($r.Left, $r.Top, 0, 0, $b.Size)
        $b.Save((Join-Path $OutDir ('{0:d5}_{1}.png' -f $n, (Get-Date -Format 'HHmmss_fff'))), [System.Drawing.Imaging.ImageFormat]::Png)
        $g.Dispose(); $b.Dispose(); $n++
    }
    Start-Sleep -Milliseconds $EveryMs
}
Write-Output "recorded $n frames"
