param(
    [string]$V1 = 'C:\goal!-port',
    [string]$Godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
)
# Proves v2 runs v1's simulation identically. v1 runs from a temporary copy (so its
# folder is never written to) and replays tests/lab-input.json. v2 replays the same
# input twice:
#   reference: v1's exported JSON read in place, with tables from the player's master.dex.
#              This must be byte-identical to v1.
#   disks:     everything from the player's disks. Expected to differ only by v1.1 data
#              and fresh kick-off speeds; reported, not failed.
$ErrorActionPreference = 'Stop'
$tmp = Join-Path $env:TEMP "goal-v2-equivalence"
Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
New-Item -ItemType Directory $tmp | Out-Null
$v1game = Join-Path $tmp 'v1game'
New-Item -ItemType Directory $v1game | Out-Null
foreach ($item in 'project.godot','export_presets.cfg','scripts','assets') { Copy-Item -Recurse (Join-Path "$V1\game" $item) $v1game }
Copy-Item "$V1\game\*.tscn" $v1game
$inputScript = "$V1\tests\lab-input.json"
$v2game = Join-Path $PSScriptRoot '..\game'

& $Godot --headless --path $v1game --import | Out-Null
& $Godot --headless --path $v1game -- "--input=$inputScript" "--trace=$tmp\v1.json" | Out-Null
& $Godot --headless --path $v2game --import | Out-Null
& $Godot --headless --path $v2game res://v1/lab.tscn -- "--input=$inputScript" "--trace=$tmp\v2-reference.json" "--v1-reference=$V1\game\assets\original" | Out-Null
& $Godot --headless --path $v2game res://v1/lab.tscn -- "--input=$inputScript" "--trace=$tmp\v2-disks.json" | Out-Null

$a = Get-FileHash "$tmp\v1.json"; $b = Get-FileHash "$tmp\v2-reference.json"; $c = Get-FileHash "$tmp\v2-disks.json"
if ($a.Hash -ne $b.Hash) { Write-Output "FAIL: v2 reference trace differs from v1"; exit 1 }
Write-Output "PASS: v2 reproduces v1's replay trace byte-for-byte (tables read from master.dex)."
if ($a.Hash -eq $c.Hash) { Write-Output "Disk-data trace also identical." }
else { Write-Output "Disk-data trace differs (expected: v1.1 data, kick-off speeds). Traces in $tmp" }
exit 0
