param(
    [string[]]$Hold = @(),          # keys held together: up down left right fire
    [int]$HoldMs = 300,
    [int]$WaitMs = 1000,
    [string]$Out = '',               # capture path (single) or prefix (burst)
    [int]$Frames = 1,
    [int]$EveryMs = 200
)
# Drives the running WinUAE (keyboard joystick layout A: keypad 8/2/4/6, 0 fire) and captures
# its window. Like v1's winuae_control.ps1: acts only while WinUAE is the foreground window.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public class UaeWin {
 [StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out Rect r);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);
}
'@
$p = @(Get-Process winuae64 | Where-Object MainWindowHandle -NE 0)[0]
$h = $p.MainWindowHandle
[void][UaeWin]::SetForegroundWindow($h); Start-Sleep -Milliseconds 300
if ([UaeWin]::GetForegroundWindow() -ne $h) { throw 'WinUAE is not in front; nothing sent.' }
$codes = @{ up = @(0x68,0x48); down = @(0x62,0x50); left = @(0x64,0x4b); right = @(0x66,0x4d); fire = @(0x60,0x52) }
foreach ($k in $Hold) { [UaeWin]::keybd_event($codes[$k][0], $codes[$k][1], 0, [UIntPtr]::Zero) }
if ($Hold.Count) { Start-Sleep -Milliseconds $HoldMs }
foreach ($k in $Hold) { [UaeWin]::keybd_event($codes[$k][0], $codes[$k][1], 2, [UIntPtr]::Zero) }
Start-Sleep -Milliseconds $WaitMs
if ($Out -ne '') {
    $r = New-Object UaeWin+Rect; [void][UaeWin]::GetWindowRect($h, [ref]$r)
    for ($i = 0; $i -lt $Frames; $i++) {
        if ([UaeWin]::GetForegroundWindow() -ne $h) { throw "WinUAE lost focus at frame $i; capture stopped." }
        $b = New-Object System.Drawing.Bitmap(($r.Right - $r.Left), ($r.Bottom - $r.Top))
        $g = [System.Drawing.Graphics]::FromImage($b)
        $g.CopyFromScreen($r.Left, $r.Top, 0, 0, $b.Size)
        $path = if ($Frames -eq 1) { $Out } else { '{0}-{1:d2}.png' -f $Out, $i }
        $b.Save($path, [System.Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $b.Dispose()
        if ($i -lt $Frames - 1) { Start-Sleep -Milliseconds $EveryMs }
    }
    Write-Output "captured $Frames to $Out"
}
