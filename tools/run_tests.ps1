param(
    [string]$Source = 'C:\goal!-port\source',
    [string]$V1Assets = 'C:\goal!-port\game\assets\original',
    [string]$Godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
)
$game = Join-Path $PSScriptRoot '..\game'
# The player's options must come through untouched (18 Dec: until then three tests deleted them and one
# wrote test values, because Settings.reload() called Godot's own Script.reload()).
$settings = Join-Path $env:APPDATA 'Godot\app_userdata\Goal! v2\settings.cfg'
$settingsBefore = if (Test-Path $settings) { [IO.File]::ReadAllBytes($settings) } else { $null }
# Every Godot run has a --quit-after frame limit: a script error inside a test's _init would
# otherwise leave Godot idling forever.
& $Godot --headless --path $game --import | Out-Null
$userArgs = @($Source)
if (Test-Path $V1Assets) { $userArgs += $V1Assets }
$main = & $Godot --headless --path $game --quit-after 2000 --script res://tests/run_tests.gd -- @userArgs 2>&1 | Out-String
$code = $LASTEXITCODE
Write-Output $main
# A script that doesn't load (a parse error) prints no checks and still exits 0 (12 Dec).
if ($main -match 'SCRIPT ERROR|Failed to load script') { Write-Output 'FAIL run_tests.gd did not run'; $code = 1 }

# Release builds leave asserts out, so an assert must only check, never do the work (8 Dec: the
# computer's free kick pass was inside one and never happened in the game).
$asserts = Get-ChildItem (Join-Path $game 'scripts') -Recurse -Filter *.gd | Select-String -Pattern 'assert\(.*\.(run|step|pass_to|kick|tick|start|play|apply)\w*\(' 
if ($asserts) { Write-Output "FAIL asserts that do work (left out of release builds):`n$($asserts -join "`n")"; $code = 1 }
else { Write-Output 'asserts: none does work' }

# Every script must compile (UI scripts need the GameData autoload, absent under --script).
$compile = & $Godot --headless --path $game --quit-after 2000 --script res://tests/compile_all.gd 2>&1 | Out-String
$broken = ([regex]::Matches($compile, 'BROKEN (\S+)') | ForEach-Object { $_.Groups[1].Value }) | Where-Object { $_ -notlike 'res://scripts/ui/*' }
if ($broken) { Write-Output "FAIL compile: $($broken -join ', ')"; $code = 1 } else { Write-Output 'compile: all simulation and decoder scripts OK' }

# Match smoke test: 120 ticks of the v2 match view with scripted input, no script errors.
$smoke = & $Godot --headless --quit-after 60000 --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=120 2>&1 | Out-String
if ($smoke -match 'SCRIPT ERROR') { Write-Output "FAIL match smoke:`n$smoke"; $code = 1 } else { Write-Output 'match smoke: 120 ticks OK' }
# Replay smoke test: replay 50 ticks at quarter speed, then carry on.
$replay = & $Godot --headless --quit-after 60000 --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=60 --replay-at=50 2>&1 | Out-String
if ($replay -match 'SCRIPT ERROR') { Write-Output "FAIL replay smoke:`n$replay"; $code = 1 } else { Write-Output 'replay smoke: OK' }
# Penalty shoot-out in the match view: kicks alternate and it ends at full time.
$so = & $Godot --headless --fixed-fps 50 --quit-after 30000 --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=8000 --test-shootout 2>&1 | Out-String
if ($so -match 'SCRIPT ERROR' -or $so -notmatch 'PENALTY 1 COMPUTER' -or $so -notmatch 'FULL TIME') { Write-Output "FAIL shoot-out:`n$so"; $code = 1 } else { Write-Output 'shoot-out: played to full time' }
# Full 2*1 match at fixed 50 fps (runs as fast as possible): the original clock must reach half
# time and full time at 3000 updates each, and a test shot at the top goal must score.
$full = & $Godot --headless --fixed-fps 50 --quit-after 60000 --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=20000 --length=0 --test-shot=40 --log-sounds 2>&1 | Out-String
if ($full -match 'SCRIPT ERROR' -or $full -notmatch 'GOAL! - PLAYER 1 after \d+ clock updates, half 1, score 1-0' -or $full -notmatch 'HALF TIME after 3001 clock updates, half 1' -or $full -notmatch 'FULL TIME after 3001 clock updates, half 2') {
    Write-Output "FAIL full match:`n$full"; $code = 1
} else { Write-Output 'full match: goal; half and full time after 3001 updates (original strict deadline)' }
# Lob button (andre, 8 Dec): the highest lob, asked with the stick held forward, still rises high.
# --no-close-down: with defenders stepping out (12 Dec) one meets the kicker and cuts the lob off.
$lob = & $Godot --headless --fixed-fps 50 --quit-after 60000 --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=300 --test-lob=200 --log-lob --no-close-down 2>&1 | Out-String
$lobTop = [regex]::Match($lob, 'LOB top (\d+) px')
if ($lob -match 'SCRIPT ERROR' -or -not $lobTop.Success -or [int]$lobTop.Groups[1].Value -lt 60) { Write-Output "FAIL lob:`n$lob"; $code = 1 } else { Write-Output "lob: the highest rose to $($lobTop.Groups[1].Value) px" }
# Sound (owner, 5 Dec: "full testing of ... sound"): in that match every kind of sound was started:
# the original's effects (kick, whistle, ball bounce, the goal roar) from master.dex's records and
# the disks' samples, and v2's crowd (the bed, applause).
$sounds = ([regex]::Match($full, 'SOUNDS: .*')).Value
# The crowd: the default Stadium crowd's generator under play (11 Dec; before, the original's
# murmurs, bongo3, which loop every 0.4 s: andre heard them as a constant high-pitched echo).
$missing = @('effect:kick1', 'effect:whistle4', 'effect:bounce1', 'crowd bed:generator') | Where-Object { $sounds -notmatch [regex]::Escape($_) }
# A goal: the disks' roar, or a recorded one in its place (18 Dec)
if ($sounds -notmatch 'effect:score1|crowd rec:goal') { $missing = @($missing) + 'a goal' }
if (-not $sounds -or $missing) { Write-Output "FAIL sound: missing $($missing -join ', ')`n$sounds"; $code = 1 } else { Write-Output "sound: $($sounds.Substring(8))" }
# Defenders step out (option close_down, andre 12 Dec: "I can run in a straight line to the keeper"):
# a runner who only goes straight at goal gets through less often than as the original plays.
$runOrig = & $Godot --headless --path $game --script res://tests/run_through_probe.gd -- --original --seed=2 2>&1 | Out-String
$runNew = & $Godot --headless --path $game --script res://tests/run_through_probe.gd -- --seed=2 2>&1 | Out-String
$ro = [regex]::Match($runOrig, 'RUN THROUGH: (\d+) long runs, (\d+) reached')
$rn = [regex]::Match($runNew, 'RUN THROUGH: (\d+) long runs, (\d+) reached')
if (-not $ro.Success -or -not $rn.Success -or [int]$rn.Groups[2].Value -ge [int]$ro.Groups[2].Value) { Write-Output "FAIL run through:`n$runOrig`n$runNew"; $code = 1 }
else { Write-Output "run through: straight runs reaching goal, original $($ro.Groups[2].Value) of $($ro.Groups[1].Value), defenders stepping out $($rn.Groups[2].Value) of $($rn.Groups[1].Value)" }
# Ball out of play: the opponents knock it over the touchline -> throw-in to the home side,
# thrown back in from the right touchline (scripted runs: the computer's throw for both sides).
$out = & $Godot --headless --quit-after 60000 --fixed-fps 50 --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=400 --test-out=120 2>&1 | Out-String
if ($out -notmatch 'KICK-OFF after 0 clock updates' -or $out -notmatch 'THROW-IN TO PLAYER 1' -or $out -notmatch 'throw-in taken from \(9\d\d\.0, \d+\.0\), ball moving \(-') { Write-Output "FAIL out of play:`n$out"; $code = 1 }
else { Write-Output 'out of play: kick-off, throw-in to the right side, thrown in from the touchline' }
# Diving save on the goal line (owner playtest 25 Nov): the keeper holds the ball at y 0-1, which
# must not count as crossing the line (no corner, goal kick or goal); he then distributes it.
$save = & $Godot --headless --quit-after 60000 --fixed-fps 50 --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=420 --test-save=200 --test-save-top=30,8,9 --log-keeper --keeper-tips=0 2>&1 | Out-String
if ($save -cmatch 'match: (CORNER|GOAL)' -or $save -notmatch 'mode=save holds=true' -or $save -notmatch 'mode=run_up ') { Write-Output "FAIL keeper save on the line:`n$((($save -split "`n") | Select-String 'match:|ERROR|t=2[01]\d |mode=run_up' | Select-Object -First 40) -join "`n")"; $code = 1 }
else { Write-Output 'keeper save on the line: held, no restart, then distributed' }
# The injured player's substitute chosen on the panel (andre, 1.2.27 on the Deck: fire did nothing
# and the panel stayed): the stick down once, fire, and the chosen player comes on.
$isub = & $Godot --headless --quit-after 60000 --fixed-fps 50 --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=200 --human-set-pieces --test-injury --test-restart=foul,1,456,600,1 --pick-injury-sub-panel 2>&1 | Out-String
$ipick = [regex]::Match($isub, 'injury panel answered: (.+)')
if ($isub -match 'SCRIPT ERROR' -or -not $ipick.Success -or $isub -notmatch ('SUB: ' + [regex]::Escape($ipick.Groups[1].Value.Trim()) + ' ON FOR')) { Write-Output "FAIL injury substitute panel:`n$((($isub -split "`n") | Select-String 'match:|injury panel|ERROR' | Select-Object -First 20) -join "`n")"; $code = 1 }
else { Write-Output "injury substitute panel: $($ipick.Groups[1].Value.Trim()) picked and comes on" }

# Menus and saves (tests/menu_flow.gd): every menu screen in both styles; Single Match, the League,
# the Goal! career, the 2026/27 career and its cups, replays saved and loaded back (in a test folder).
$menus = & $Godot --headless --audio-driver Dummy --quit-after 40000 --path $game res://tests/menu_flow.tscn 2>&1 | Out-String
if ($menus -match 'SCRIPT ERROR' -or $menus -notmatch 'MENU FLOW: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL menus and saves:`n$menus"; $code = 1 }
else { Write-Output (([regex]::Match($menus, 'MENU FLOW: .*')).Value) }

# 2026/27 data (tests/data_probe.gd): faces (skin, hair) from OpenSWOS, overall ratings and values,
# a CSV export / import round trip (in a test folder).
$data = & $Godot --headless --path $game --quit-after 900000 --script res://tests/data_probe.gd 2>&1 | Out-String
if ($data -match 'SCRIPT ERROR' -or $data -notmatch 'DATA PROBE: 0 failures') { Write-Output "FAIL 2026/27 data:`n$data"; $code = 1 }
else { Write-Output 'data: faces from OpenSWOS, overall ratings, CSV round trip OK' }

# 2026/27 market (tests/market_probe.gd): search, club budgets, bids and refusals, prize money,
# top scorers, injuries.
$market = & $Godot --headless --path $game --quit-after 900000 --script res://tests/market_probe.gd 2>&1 | Out-String
if ($market -match 'SCRIPT ERROR' -or $market -notmatch 'MARKET: \d+ checks, 0 failures') { Write-Output "FAIL 2026/27 market:`n$market"; $code = 1 }
else { Write-Output 'market: search, budgets, bids, prizes, scorers, injuries OK' }

# The career's board and who'd join whom (tests/board_probe.gd).
$board = & $Godot --headless --path $game --quit-after 900000 --script res://tests/board_probe.gd 2>&1 | Out-String
if ($board -match 'SCRIPT ERROR' -or $board -notmatch 'BOARD: (\d+ checks, 0 failures|no 2026/27 pack)') { Write-Output "FAIL the board:`n$board"; $code = 1 }
else { Write-Output 'the board: money for players and the ground, sell first, who joins whom OK' }

# Other countries' careers (tests/world_probe.gd; C26World): from the imported world file (skipped
# without it): Spain, Scotland and Italy's divisions, a season, promotion and relegation, the cups.
$world = & $Godot --headless --path $game --quit-after 900000 --script res://tests/world_probe.gd 2>&1 | Out-String
if ($world -match 'SCRIPT ERROR' -or $world -notmatch 'WORLD: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL other countries' careers:`n$world"; $code = 1 }
else { Write-Output (([regex]::Match($world, 'WORLD: .*')).Value) }

# Computer v computer (tests/cvc_probe.gd; career plan A): whole matches with no input, the home
# side by the original computer team code; both sides play, the same teams give the same match.
$cvc = & $Godot --headless --path $game --quit-after 9000000 --script res://tests/cvc_probe.gd 2>&1 | Out-String
if ($cvc -match 'SCRIPT ERROR' -or $cvc -notmatch 'CVC: \d+ checks, 0 failures') { Write-Output "FAIL computer v computer:`n$cvc"; $code = 1 } else { Write-Output 'computer v computer: full time, both sides play, repeatable' }
# The human side's passes in the player figures (tests/human_pass_probe.gd; andre, 12 Dec): a
# scripted human's kicks are counted as passes, some completed.
$hpass = & $Godot --headless --path $game --quit-after 900000 --script res://tests/human_pass_probe.gd 2>&1 | Out-String
if ($hpass -match 'SCRIPT ERROR' -or $hpass -notmatch 'HUMAN PASS: (\d+ checks, 0 failures|teams not found)') { Write-Output "FAIL human passes:`n$hpass"; $code = 1 } else { Write-Output 'human passes: counted, some completed' }
# Corners with the original taker's walk back and run-up (tests/corner_probe.gd; option
# match/corner_runup): back behind the flag, 37 updates' wait, run-up, kick; off as before.
$corner = & $Godot --headless --path $game --quit-after 900000 --script res://tests/corner_probe.gd 2>&1 | Out-String
if ($corner -match 'SCRIPT ERROR' -or $corner -notmatch 'CORNER: \d+ checks, 0 failures') { Write-Output "FAIL corners:`n$corner"; $code = 1 } else { Write-Output 'corners: taker walks back, waits, runs up and kicks' }
# Graphics packs (tests/pack_probe.gd): a template from the disks gives back the disk's images;
# a pack's changed file is used, a wrong-sized one ignored.
$pack = & $Godot --headless --path $game --quit-after 900000 --script res://tests/pack_probe.gd 2>&1 | Out-String
if ($pack -match 'SCRIPT ERROR' -or $pack -notmatch 'PACK: \d+ checks, 0 failures') { Write-Output "FAIL graphics packs:`n$pack"; $code = 1 } else { Write-Output 'graphics packs: template, replacement, wrong size ignored' }
# Free kicks at goal (tests/free_kick_probe.gd): the mark, the bar, the curl; better takers score more.
$fk = & $Godot --headless --path $game --quit-after 900000 --script res://tests/free_kick_probe.gd 2>&1 | Out-String
if ($fk -match 'SCRIPT ERROR' -or $fk -notmatch 'FREE KICKS: \d+ checks, 0 failures') { Write-Output "FAIL free kicks:`n$fk"; $code = 1 } else { Write-Output 'free kicks: mark, power bar, curl, better takers OK' }
# The taker of a throw-in or free kick can't play it twice (tests/taker_probe.gd).
$taker = & $Godot --headless --path $game --quit-after 900000 --script res://tests/taker_probe.gd 2>&1 | Out-String
if ($taker -match 'SCRIPT ERROR' -or $taker -notmatch 'TAKER: \d+ checks, 0 failures') { Write-Output "FAIL taker:`n$taker"; $code = 1 } else { Write-Output 'throw-ins and free kicks: the taker leaves the ball to another' }
# The teams and players that come with the game (tests/team_base_probe.gd): everywhere, under the player's edits.
$base = & $Godot --headless --path $game --quit-after 900000 --script res://tests/team_base_probe.gd 2>&1 | Out-String
if ($base -match 'SCRIPT ERROR' -or $base -notmatch 'TEAM BASE: \d+ checks, 0 failures') { Write-Output "FAIL team base:`n$base"; $code = 1 } else { Write-Output 'team base: lists, editor, career, own edits and ratings file OK' }
# Grounds (tests/grounds_probe.gd): adverts, shadows, small grounds' bumps, the career's new seats.
$grounds = & $Godot --headless --path $game --quit-after 900000 --script res://tests/grounds_probe.gd 2>&1 | Out-String
if ($grounds -match 'SCRIPT ERROR' -or $grounds -notmatch 'GROUNDS: \d+ checks, 0 failures') { Write-Output "FAIL grounds:`n$grounds"; $code = 1 } else { Write-Output 'grounds: adverts, shadows, bumps, career seats OK' }

# andre's player file (tests/playerfile_probe.gd): only Goal!'s attributes kept, names and clubs
# matched, missing players moved with their team-mates, ratings from the skills.
$pfile = & $Godot --headless --path $game --quit-after 900000 --script res://tests/playerfile_probe.gd 2>&1 | Out-String
if ($pfile -match 'SCRIPT ERROR' -or $pfile -notmatch 'PLAYER FILE: \d+ checks, 0 failures') { Write-Output "FAIL player file:`n$pfile"; $code = 1 } else { Write-Output 'player file: import, matching, team-mates, ratings OK' }
# International (tests/intl_probe.gd): a World Cup and a European Championship played through,
# the human nation put in, groups, the knockout draw, saving.
$intl = & $Godot --headless --path $game --quit-after 900000 --script res://tests/intl_probe.gd 2>&1 | Out-String
if ($intl -match 'SCRIPT ERROR' -or $intl -notmatch 'INTL PROBE: \d+ checks, 0 failures') { Write-Output "FAIL international:`n$intl"; $code = 1 }
else { Write-Output 'international: World Cup and Euros to a champion, groups, knockouts, saving OK' }
# Derbies, fans at the boards, penalties in the report, half-time changes (tests/derby_probe.gd).
$derby = & $Godot --headless --path $game --quit-after 900000 --script res://tests/derby_probe.gd 2>&1 | Out-String
if ($derby -match 'SCRIPT ERROR' -or $derby -notmatch '\d+ ok, 0 failed') { Write-Output "FAIL derbies:`n$derby"; $code = 1 }
else { Write-Output 'derbies: lists, fans at the boards, penalties, half-time changes OK' }
# The Cup (tests/cup_probe.gd): every number of rounds and rule to a winner, legs, away goals,
# replays, penalties, saving.
$cupp = & $Godot --headless --path $game --quit-after 900000 --script res://tests/cup_probe.gd 2>&1 | Out-String
if ($cupp -match 'SCRIPT ERROR' -or $cupp -notmatch 'CUP PROBE: \d+ checks, 0 failures') { Write-Output "FAIL cup:`n$cupp"; $code = 1 }
else { Write-Output 'cup: rounds, legs, away goals, replays, penalties, saving OK' }

# Saved replay round trip (in a test folder, so the player's replays are untouched).
$save = & $Godot --headless --fixed-fps 50 --quit-after 60000 --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=150 --save-replay-at=120 --replay-dir=user://replays_test 2>&1 | Out-String
$file = ([regex]::Match($save, 'replay saved: (\S+)')).Groups[1].Value
$watch = if ($file) { & $Godot --headless --fixed-fps 50 --quit-after 60000 --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=1 --replay-at=1 "--watch-replay=$file" 2>&1 | Out-String } else { '' }
if ($watch -notmatch 'replay watched: 1[2-9]\d ticks' -or $save -match 'SCRIPT ERROR' -or $watch -match 'SCRIPT ERROR') { Write-Output "FAIL saved replay:`n$save`n$watch"; $code = 1 }
else { Write-Output 'saved replay: saved and watched back (120+ ticks: kick-off updates do not advance the frame)' }
$testDir = Join-Path $env:APPDATA 'Godot\app_userdata\Goal! v2\replays_test'
Remove-Item -Recurse -Force $testDir -ErrorAction SilentlyContinue
$settingsAfter = if (Test-Path $settings) { [IO.File]::ReadAllBytes($settings) } else { $null }
if (($null -eq $settingsBefore) -ne ($null -eq $settingsAfter) -or ($settingsBefore -and [BitConverter]::ToString($settingsBefore) -ne [BitConverter]::ToString($settingsAfter))) {
    if ($settingsBefore) { [IO.File]::WriteAllBytes($settings, $settingsBefore) } else { Remove-Item $settings }
    Write-Output "FAIL the tests changed the player's options (put back as they were)"; $code = 1
} else { Write-Output "player's options: untouched" }
exit $code
