# -Teams <teams.csv>: first make the teams and players that come with the game from this spreadsheet
# (exported on the game's Import and export page); without it, the ones made last time go in.
param(
    [string]$Teams = '',
    [string]$Godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
)
# Builds build\Goal-v2.exe (and the Linux binary) and smoke-tests the Windows build.
# The builds contain only v2's code; players supply their own Goal! disks on first run.
$root = Join-Path $PSScriptRoot '..'
$game = Join-Path $root 'game'
New-Item -ItemType Directory -Force (Join-Path $root 'build') | Out-Null
& $Godot --headless --path $game --import | Out-Null
$base = Join-Path $game 'data\football\teams_2627.json'
if ($Teams) {
    $made = & $Godot --headless --path $game --quit-after 90000 --script res://tests/make_team_base.gd -- (Resolve-Path $Teams).Path $base 2>&1 | Out-String
    if ($made -notmatch 'TEAM BASE: ok') { Write-Output "FAIL the teams weren't made:`n$made"; exit 1 }
}
if (-not (Test-Path $base)) { Write-Output 'Note: no data\football\teams_2627.json, so this build has the squads without the owner''s ratings' }
# No real player's name goes out (the owner, 30 Dec): tools/alter_names.py makes the data again from the originals.
$names = & $Godot --headless --path $game --script res://tests/names_probe.gd 2>&1 | Out-String
if ($names -notmatch 'NAMES: \d+ checks, 0 failures') { Write-Output "FAIL real names in the data, so no build:`n$names"; exit 1 }
$clubs = & $Godot --headless --path $game --script res://tests/clubs_probe.gd 2>&1 | Out-String
if ($clubs -notmatch 'CLUBS: \d+ checks, 0 failures') { Write-Output "FAIL real clubs in the data, so no build:`n$clubs"; exit 1 }
$started = Get-Date
& $Godot --headless --path $game --export-release 'Windows Desktop' (Join-Path $root 'build\Goal-v2.exe') | Out-Null
& $Godot --headless --path $game --export-release 'Linux' (Join-Path $root 'build\Goal-v2.x86_64') | Out-Null
$exe = Join-Path $root 'build\Goal-v2.exe'
foreach ($f in $exe, (Join-Path $root 'build\Goal-v2.x86_64')) {   # an old build left there isn't a new one
    if (-not (Test-Path $f) -or (Get-Item $f).LastWriteTime -lt $started) { Write-Output "FAIL: the export made no new $f"; exit 1 }
}
$log = & $exe --headless --audio-driver Dummy -- --match --smoke=120 2>&1 | Out-String
if ($log -match 'SCRIPT ERROR') { Write-Output "FAIL exported build smoke:`n$log"; exit 1 }
Write-Output "Built $exe ($([math]::Round((Get-Item $exe).Length / 1MB)) MB); 120-tick match smoke OK."
