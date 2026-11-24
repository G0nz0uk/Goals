param(
    [string]$Source = 'C:\goal!-port\source',
    [string]$V1Assets = 'C:\goal!-port\game\assets\original',
    [string]$Godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
)
$game = Join-Path $PSScriptRoot '..\game'
& $Godot --headless --path $game --import | Out-Null
$userArgs = @($Source)
if (Test-Path $V1Assets) { $userArgs += $V1Assets }
& $Godot --headless --path $game --script res://tests/run_tests.gd -- @userArgs
$code = $LASTEXITCODE

# Every script must compile (UI scripts need the GameData autoload, absent under --script).
$compile = & $Godot --headless --path $game --script res://tests/compile_all.gd 2>&1 | Out-String
$broken = ([regex]::Matches($compile, 'BROKEN (\S+)') | ForEach-Object { $_.Groups[1].Value }) | Where-Object { $_ -notlike 'res://scripts/ui/*' }
if ($broken) { Write-Output "FAIL compile: $($broken -join ', ')"; $code = 1 } else { Write-Output 'compile: all simulation and decoder scripts OK' }

# Match smoke test: 120 ticks of the v2 match view with scripted input, no script errors.
$smoke = & $Godot --headless --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=120 2>&1 | Out-String
if ($smoke -match 'SCRIPT ERROR') { Write-Output "FAIL match smoke:`n$smoke"; $code = 1 } else { Write-Output 'match smoke: 120 ticks OK' }
# Replay smoke test: replay 50 ticks at quarter speed, then carry on.
$replay = & $Godot --headless --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=60 --replay-at=50 2>&1 | Out-String
if ($replay -match 'SCRIPT ERROR') { Write-Output "FAIL replay smoke:`n$replay"; $code = 1 } else { Write-Output 'replay smoke: OK' }
exit $code
