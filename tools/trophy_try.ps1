# Shows the trophy scene prototypes (game/tests/trophy): 1 to 6 changes the scene, C the cup, G the fly-by's ground, ESC quits.
#   powershell -File tools/trophy_try.ps1 [-Scene 6] [-Cup euros] [-Team "national.tms:Denmark"]
param(
    [ValidateRange(1, 6)][int]$Scene = 2,
    [ValidateSet('world', 'euros')][string]$Cup = 'world',
    [string]$Team = '',
    [string]$Godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
)
$game = Join-Path $PSScriptRoot '..\game'
$more = @("--scene=$Scene", "--cup=$Cup")
if ($Team) { $more += "--team=$Team" }
& $Godot --path $game res://tests/trophy/trophy_try.tscn -- @more
