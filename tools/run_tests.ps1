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
# Full 2*1 match at fixed 50 fps (runs as fast as possible): the original clock must reach half
# time and full time at 3000 updates each, and a test shot at the top goal must score.
$full = & $Godot --headless --fixed-fps 50 --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=20000 --length=0 --test-shot=40 2>&1 | Out-String
if ($full -match 'SCRIPT ERROR' -or $full -notmatch 'GOAL! after \d+ clock updates, half 1, score 1-0' -or $full -notmatch 'HALF TIME after 3001 clock updates, half 1' -or $full -notmatch 'FULL TIME after 3001 clock updates, half 2') {
    Write-Output "FAIL full match:`n$full"; $code = 1
} else { Write-Output 'full match: goal; half and full time after 3001 updates (original strict deadline)' }
# Saved replay round trip (in a test folder, so the player's replays are untouched).
$save = & $Godot --headless --fixed-fps 50 --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=150 --save-replay-at=120 --replay-dir=user://replays_test 2>&1 | Out-String
$file = ([regex]::Match($save, 'replay saved: (\S+)')).Groups[1].Value
$watch = if ($file) { & $Godot --headless --fixed-fps 50 --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=1 --replay-at=1 "--watch-replay=$file" 2>&1 | Out-String } else { '' }
if ($watch -notmatch 'replay watched: 120 ticks' -or $save -match 'SCRIPT ERROR' -or $watch -match 'SCRIPT ERROR') { Write-Output "FAIL saved replay:`n$save`n$watch"; $code = 1 }
else { Write-Output 'saved replay: saved 120 ticks and watched them back' }
$testDir = Join-Path $env:APPDATA 'Godot\app_userdata\Goal! v2\replays_test'
Remove-Item -Recurse -Force $testDir -ErrorAction SilentlyContinue
exit $code
