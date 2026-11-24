param(
    [string]$Godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
)
# Builds build\Goal-v2.exe (and the Linux binary) and smoke-tests the Windows build.
# The builds contain only v2's code; players supply their own Goal! disks on first run.
$root = Join-Path $PSScriptRoot '..'
$game = Join-Path $root 'game'
New-Item -ItemType Directory -Force (Join-Path $root 'build') | Out-Null
& $Godot --headless --path $game --import | Out-Null
& $Godot --headless --path $game --export-release 'Windows Desktop' (Join-Path $root 'build\Goal-v2.exe') | Out-Null
& $Godot --headless --path $game --export-release 'Linux' (Join-Path $root 'build\Goal-v2.x86_64') | Out-Null
$exe = Join-Path $root 'build\Goal-v2.exe'
if (-not (Test-Path $exe)) { Write-Output 'FAIL: export produced no exe'; exit 1 }
$log = & $exe --headless --audio-driver Dummy -- --match --smoke=120 2>&1 | Out-String
if ($log -match 'SCRIPT ERROR') { Write-Output "FAIL exported build smoke:`n$log"; exit 1 }
Write-Output "Built $exe ($([math]::Round((Get-Item $exe).Length / 1MB)) MB); 120-tick match smoke OK."
