# Tries the 2026/27 career without screens (game/tests/career26_try.gd): your pack zip, your
# OpenSWOS zip (optional), how many seasons, your club's id (optional, e.g. arsenal).
param(
    [Parameter(Mandatory = $true)][string]$Pack,
    [string]$Squads = '',
    [int]$Seasons = 1,
    [string]$Club = '',
    [string]$Godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
)
$game = Join-Path $PSScriptRoot '..\game'
& $Godot --headless --path $game --quit-after 100000 --script res://tests/career26_try.gd -- $Pack $Squads $Seasons $Club 2>&1 |
    Where-Object { $_ -notmatch '^\s*at:|WARNING|leaked|resources still|^Godot Engine' }
