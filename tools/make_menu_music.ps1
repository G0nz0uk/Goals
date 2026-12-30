# Makes the menus' music (game\audio\music\menu.ogg) from a song, so that it loops without a gap: the opening comes in
# again at -LoopAt, under the last echoes, and play goes round from there. The song itself isn't changed.
# The music isn't in git (.gitignore), only in the builds: run this again if game\audio\music is lost. Needs ffmpeg.
param(
    [Parameter(Mandatory)][string]$Song,
    [double]$LoopAt = 54.0,   # seconds: goalv2.wav's last phrase starts at 48.3 and has nearly died away by here
    [double]$GainDb = 9.0,    # goalv2.wav peaks at -11 dB
    [string]$Godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
)
$ErrorActionPreference = 'Stop'
$en = [Globalization.CultureInfo]::InvariantCulture
$game = (Resolve-Path (Join-Path $PSScriptRoot '..\game')).Path
$length = [double]::Parse((& ffprobe -v error -show_entries format=duration -of csv=p=0 $Song), $en)
$over = $length - $LoopAt   # how long the end and the opening sound together
if ($over -le 0.1 -or $over -ge $LoopAt) { Write-Output "FAIL: -LoopAt must be in the second half of the song ($length s)"; exit 1 }
$t = $LoopAt.ToString('F6', $en); $o = $over.ToString('F6', $en); $g = $GainDb.ToString('F2', $en)
New-Item -ItemType Directory -Force (Join-Path $game 'audio\music') | Out-Null
$out = Join-Path $game 'audio\music\menu.ogg'
$f = "[0:a]aformat=sample_fmts=fltp,volume=${g}dB,asplit=3[a][b][c];[a]atrim=0:$t[body];[b]atrim=0:$o,afade=t=in:d=0.03[head];" +
    "[c]atrim=start=$t,asetpts=PTS-STARTPTS[tail];[head][tail]amix=inputs=2:normalize=0:duration=longest[join];[body][join]concat=n=2:v=0:a=1[out]"
& ffmpeg -v error -y -i $Song -filter_complex $f -map '[out]' -map_metadata -1 -c:a libvorbis -q:a 7 $out
if ($LASTEXITCODE) { Write-Output 'FAIL: ffmpeg'; exit 1 }
# Godot keeps the loop in the .import file: made by the first import, used by the second.
& $Godot --headless --path $game --import | Out-Null
$import = "$out.import"
$s = [IO.File]::ReadAllText($import) -replace '(?m)^loop=.*$', 'loop=true' -replace '(?m)^loop_offset=.*$', "loop_offset=$o"
[IO.File]::WriteAllText($import, $s)
& $Godot --headless --path $game --import | Out-Null
Write-Output "Made $out ($([math]::Round((Get-Item $out).Length / 1KB)) KB): $length s, then round from $o s"
