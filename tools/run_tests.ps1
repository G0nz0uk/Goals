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

# A first run (19 Dec: every match broke until the game was restarted): an empty save folder, the disks
# imported on the real first screen, then a match in the same session.
$appData = $env:APPDATA
$firstDir = Join-Path ([IO.Path]::GetTempPath()) ('goals-first-run-' + [guid]::NewGuid())
New-Item -ItemType Directory -Force $firstDir | Out-Null
$env:APPDATA = $firstDir; $env:GOALSRC = $Source
try { $first = & $Godot --headless --audio-driver Dummy --path $game --quit-after 60000 res://tests/first_import.tscn -- --smoke=120 2>&1 | Out-String }
finally { $env:APPDATA = $appData; Remove-Item Env:GOALSRC; Remove-Item -Recurse -Force $firstDir -ErrorAction SilentlyContinue }
if ($first -match 'SCRIPT ERROR|has not been imported|No original' -or $first -notmatch 'START ready=false' -or $first -notmatch 'AFTER IMPORT ready=true' -or $first -notmatch 'KICK-OFF') { Write-Output "FAIL first run:`n$first"; $code = 1 } else { Write-Output 'first run: disks imported, then a match without restarting' }

# Only one copy of the game at a time (tests/one_copy_probe.gd): the second finds the first, closes it or leaves it be.
$oneCopy = & $Godot --headless --path $game --quit-after 5000 --script res://tests/one_copy_probe.gd 2>&1 | Out-String
if ($oneCopy -match 'SCRIPT ERROR' -or $oneCopy -notmatch 'ONE COPY: \d+ checks, 0 failures') { Write-Output "FAIL one copy:`n$oneCopy"; $code = 1 } else { Write-Output 'one copy: a second one finds the first OK' }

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
# Lob button (owner, 8 Dec): the highest lob, asked with the stick held forward, still rises high.
# --no-close-down: with defenders stepping out (12 Dec) one meets the kicker and cuts the lob off.
$lob = & $Godot --headless --fixed-fps 50 --quit-after 60000 --audio-driver Dummy --path $game res://scenes/match.tscn -- --smoke=300 --test-lob=200 --log-lob --no-close-down 2>&1 | Out-String
$lobTop = [regex]::Match($lob, 'LOB top (\d+) px')
if ($lob -match 'SCRIPT ERROR' -or -not $lobTop.Success -or [int]$lobTop.Groups[1].Value -lt 60) { Write-Output "FAIL lob:`n$lob"; $code = 1 } else { Write-Output "lob: the highest rose to $($lobTop.Groups[1].Value) px" }
# Sound (owner, 5 Dec: "full testing of ... sound"): in that match every kind of sound was started:
# the original's effects (kick, whistle, ball bounce, the goal roar) from master.dex's records and
# the disks' samples, and v2's crowd (the bed, applause).
$sounds = ([regex]::Match($full, 'SOUNDS: .*')).Value
# The crowd: the default Stadium crowd's generator under play (11 Dec; before, the original's
# murmurs, bongo3, which loop every 0.4 s: the owner heard them as a constant high-pitched echo).
$missing = @('effect:kick1', 'effect:whistle4', 'effect:bounce1', 'crowd bed:generator') | Where-Object { $sounds -notmatch [regex]::Escape($_) }
# A goal: the disks' roar, or a recorded one in its place (18 Dec)
if ($sounds -notmatch 'effect:score1|crowd rec:goal') { $missing = @($missing) + 'a goal' }
if (-not $sounds -or $missing) { Write-Output "FAIL sound: missing $($missing -join ', ')`n$sounds"; $code = 1 } else { Write-Output "sound: $($sounds.Substring(8))" }
# Defenders step out (option close_down, the owner 12 Dec: "I can run in a straight line to the keeper"):
# a runner who only goes straight at goal gets through less often than as the original plays.
# Six matches each way, side by side (19 Dec: one match had 3 to 5 runs, so luck decided it).
$jobs = foreach ($seed in 1..6) { foreach ($mode in '--original', '--new') {
	Start-Job -ArgumentList $Godot, $game, $mode, $seed { param($g, $p, $m, $s)
		"$m " + (& $g --headless --path $p --script res://tests/run_through_probe.gd -- $m --seed=$s 2>&1 | Out-String) } } }
$runs = @($jobs | Wait-Job | Receive-Job); $jobs | Remove-Job
$sum = @{ '--original' = @(0, 0, 0); '--new' = @(0, 0, 0) }
foreach ($r in $runs) {
	$hit = [regex]::Match($r, 'RUN THROUGH: (\d+) long runs, (\d+) reached')
	if ($hit.Success) { $k = if ($r.StartsWith('--original')) { '--original' } else { '--new' }
		$sum[$k][0] += 1; $sum[$k][1] += [int]$hit.Groups[1].Value; $sum[$k][2] += [int]$hit.Groups[2].Value }
}
$ro = $sum['--original']; $rn = $sum['--new']
if ($ro[0] -ne 6 -or $rn[0] -ne 6 -or $rn[2] * $ro[1] -ge $ro[2] * $rn[1]) { Write-Output "FAIL run through: original $($ro -join '/'), new $($rn -join '/') (matches/runs/reached)`n$($runs -join "`n")"; $code = 1 }
else { Write-Output "run through: straight runs reaching goal, original $($ro[2]) of $($ro[1]), defenders stepping out $($rn[2]) of $($rn[1])" }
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
# The injured player's substitute chosen on the panel (owner, 1.2.27 on the Deck: fire did nothing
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

# The Options page has every setting, once (tests/options_probe.gd).
$opts = & $Godot --headless --path $game --quit-after 9000 --script res://tests/options_probe.gd 2>&1 | Out-String
if ($opts -match 'SCRIPT ERROR' -or $opts -notmatch 'OPTIONS: \d+ checks, 0 failures') { Write-Output "FAIL options:`n$opts"; $code = 1 }
else { Write-Output ([regex]::Match($opts, 'OPTIONS: .*').Value.Trim()) }
# Every menu background moves (tests/backgrounds_probe.gd).
$backs = & $Godot --headless --path $game --quit-after 90000 --script res://tests/backgrounds_probe.gd 2>&1 | Out-String
if ($backs -match 'SCRIPT ERROR' -or $backs -notmatch 'BACKGROUNDS: \d+ checks, 0 failures') { Write-Output "FAIL backgrounds:`n$backs"; $code = 1 } else { Write-Output 'backgrounds: something moves in every one OK' }

# The bookmakers' predictions for a career's season, and the board's words (tests/tips_probe.gd).
$tips = & $Godot --headless --path $game --quit-after 900000 --script res://tests/tips_probe.gd 2>&1 | Out-String
if ($tips -match 'SCRIPT ERROR' -or $tips -notmatch 'TIPS: (\d+ checks, 0 failures|no 2026/27 pack)') { Write-Output "FAIL predictions:`n$tips"; $code = 1 }
else { Write-Output ([regex]::Match($tips, 'TIPS: .*').Value.Trim()) }
# The career's ages, wages, squads and repeat moves (tests/ages_probe.gd).
$ages = & $Godot --headless --path $game --quit-after 900000 --script res://tests/ages_probe.gd 2>&1 | Out-String
if ($ages -match 'SCRIPT ERROR' -or ($ages -notmatch 'AGES: \d+ checks, 0 failures' -and $ages -notmatch 'AGES: .*skipped')) { Write-Output "FAIL ages:`n$ages"; $code = 1 }
else { Write-Output ([regex]::Match($ages, 'AGES: .*').Value.Trim()) }
# Training and the assistant's report on your players (tests/training_probe.gd).
$training = & $Godot --headless --path $game --quit-after 900000 --script res://tests/training_probe.gd 2>&1 | Out-String
if ($training -match 'SCRIPT ERROR' -or $training -notmatch 'TRAINING: (\d+ checks, 0 failures|no 2026/27 pack)') { Write-Output "FAIL training:`n$training"; $code = 1 }
else { Write-Output ([regex]::Match($training, 'TRAINING: .*').Value.Trim()) }

# The career's market abroad, and who the best players would join (tests/abroad_probe.gd).
$abroad = & $Godot --headless --path $game --quit-after 900000 --script res://tests/abroad_probe.gd 2>&1 | Out-String
if ($abroad -match 'SCRIPT ERROR' -or $abroad -notmatch 'ABROAD: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL abroad:`n$abroad"; $code = 1 }
else { Write-Output ([regex]::Match($abroad, 'ABROAD: .*').Value.Trim()) }
# Your reputation, job offers, the sack, and the summers' tournaments (tests/jobs_probe.gd).
$jobsp = & $Godot --headless --path $game --quit-after 900000 --script res://tests/jobs_probe.gd 2>&1 | Out-String
if ($jobsp -match 'SCRIPT ERROR' -or $jobsp -notmatch 'JOBS: (\d+ checks, 0 failures|no 2026/27 pack)') { Write-Output "FAIL jobs:`n$jobsp"; $code = 1 }
else { Write-Output ([regex]::Match($jobsp, 'JOBS: .*').Value.Trim()) }
# January's Africa Cup and the players away at it (tests/winter_probe.gd).
$winter = & $Godot --headless --path $game --quit-after 900000 --script res://tests/winter_probe.gd 2>&1 | Out-String
if ($winter -match 'SCRIPT ERROR' -or $winter -notmatch 'WINTER: (\d+ checks, 0 failures|no 2026/27 pack)') { Write-Output "FAIL winter:`n$winter"; $code = 1 }
else { Write-Output ([regex]::Match($winter, 'WINTER: .*').Value.Trim()) }
# Asking a club about a player, the leagues abroad's scorers, LED boards by league, work on big and small grounds (tests/scout_probe.gd).
$scout = & $Godot --headless --path $game --quit-after 900000 --script res://tests/scout_probe.gd 2>&1 | Out-String
if ($scout -match 'SCRIPT ERROR' -or $scout -notmatch 'SCOUT: (\d+ checks, 0 failures|no 2026/27 pack)') { Write-Output "FAIL scout:`n$scout"; $code = 1 }
else { Write-Output ([regex]::Match($scout, 'SCOUT: .*').Value.Trim()) }
# Three seasons of a career with the Nations Series, the World Finals and the Euros (tests/career_years.gd).
$years = & $Godot --headless --path $game --quit-after 900000 --script res://tests/career_years.gd -- 1 3 Scotland strongest 2>&1 | Out-String
if ($years -match 'SCRIPT ERROR' -or $years -notmatch 'YEARS: (\d+ checks, 0 failures|no 2026/27 pack)') { Write-Output "FAIL career years:`n$years"; $code = 1 }
else { Write-Output ([regex]::Match($years, 'YEARS: .*').Value.Trim()) }
# Every club's accounts add up, all through a season with deals, building and wages (tests/finance_probe.gd).
$money = & $Godot --headless --path $game --quit-after 900000 --script res://tests/finance_probe.gd -- 1 1 England middle 2>&1 | Out-String
if ($money -match 'SCRIPT ERROR' -or $money -notmatch 'FINANCES: (\d+ checks, 0 failures|no 2026/27 pack)') { Write-Output "FAIL finances:`n$money"; $code = 1 }
else { Write-Output ([regex]::Match($money, 'FINANCES: .*').Value.Trim()) }
# The other clubs' boards: managers, money short, grounds (tests/boards_probe.gd).
foreach ($how in 'plain', 'idle', 'off') {
    $boards = & $Godot --headless --path $game --quit-after 900000 --script res://tests/boards_probe.gd -- 1 1 Scotland $how 2>&1 | Out-String
    if ($boards -match 'SCRIPT ERROR' -or $boards -notmatch 'BOARDS: (\d+ checks, 0 failures|no 2026/27 pack)') { Write-Output "FAIL other boards ($how):`n$boards"; $code = 1 }
    else { Write-Output ("other boards ($how): " + [regex]::Match($boards, 'BOARDS: .*').Value.Trim()) }
}
# The career's board and who'd join whom (tests/board_probe.gd).
$board = & $Godot --headless --path $game --quit-after 900000 --script res://tests/board_probe.gd 2>&1 | Out-String
if ($board -match 'SCRIPT ERROR' -or $board -notmatch 'BOARD: (\d+ checks, 0 failures|no 2026/27 pack)') { Write-Output "FAIL the board:`n$board"; $code = 1 }
else { Write-Output 'the board: money for players and the ground, sell first, who joins whom OK' }

# Ratings, awards, the Ballon d'Or, clubs' and players' seasons, crowds (tests/awards_probe.gd).
$awards = & $Godot --headless --path $game --quit-after 900000 --script res://tests/awards_probe.gd 2>&1 | Out-String
if ($awards -match 'SCRIPT ERROR' -or $awards -notmatch 'AWARDS: (\d+ checks, 0 failures|no career pack)') { Write-Output "FAIL awards:`n$awards"; $code = 1 }
else { Write-Output ([regex]::Match($awards, 'AWARDS: .*').Value.Trim()) }

# Other countries' careers (tests/world_probe.gd; C26World): from the imported world file (skipped
# without it): Spain, Scotland and Italy's divisions, a season, promotion and relegation, the cups.
$world = & $Godot --headless --path $game --quit-after 900000 --script res://tests/world_probe.gd 2>&1 | Out-String
if ($world -match 'SCRIPT ERROR' -or $world -notmatch 'WORLD: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL other countries' careers:`n$world"; $code = 1 }
else { Write-Output (([regex]::Match($world, 'WORLD: .*')).Value) }

# Computer v computer (tests/cvc_probe.gd; career plan A): whole matches with no input, the home
# side by the original computer team code; both sides play, the same teams give the same match.
$cvc = & $Godot --headless --path $game --quit-after 9000000 --script res://tests/cvc_probe.gd 2>&1 | Out-String
if ($cvc -match 'SCRIPT ERROR' -or $cvc -notmatch 'CVC: \d+ checks, 0 failures') { Write-Output "FAIL computer v computer:`n$cvc"; $code = 1 } else { Write-Output 'computer v computer: full time, both sides play, repeatable' }
# The human side's passes in the player figures (tests/human_pass_probe.gd; the owner, 12 Dec): a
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
# Stands behind the goals, corners, non-league grounds, the ball on worn and wet pitches (tests/stands_probe.gd).
$stands = & $Godot --headless --path $game --quit-after 900000 --script res://tests/stands_probe.gd 2>&1 | Out-String
if ($stands -match 'SCRIPT ERROR' -or $stands -notmatch 'STANDS: \d+ checks, 0 failures') { Write-Output "FAIL stands:`n$stands"; $code = 1 } else { Write-Output 'stands: ends, corners, non-league grounds, the ball on worn and wet pitches OK' }

# The four seasons round the small grounds, and the club house ground (tests/seasons_probe.gd).
$seasons = & $Godot --headless --path $game --quit-after 900000 --script res://tests/seasons_probe.gd 2>&1 | Out-String
if ($seasons -match 'SCRIPT ERROR' -or $seasons -notmatch 'SEASONS: \d+ checks, 0 failures') { Write-Output "FAIL seasons:`n$seasons"; $code = 1 } else { Write-Output 'seasons: four of them round every small ground, the club house ground' }

# The English Cup's clubs from tiers 6 and 7 (tests/non_league_probe.gd).
$minnows = & $Godot --headless --path $game --quit-after 900000 --script res://tests/non_league_probe.gd 2>&1 | Out-String
if ($minnows -match 'SCRIPT ERROR' -or $minnows -notmatch 'NON-LEAGUE: \d+ checks, 0 failures') { Write-Output "FAIL non-league:`n$minnows"; $code = 1 } else { Write-Output 'non-league: the list, eight a season, squads, grounds and results OK' }

# The Non-League Premier, North and South in a career (tests/pyramid_probe.gd).
$pyramid = & $Godot --headless --path $game --quit-after 900000 --script res://tests/pyramid_probe.gd 2>&1 | Out-String
if ($pyramid -match 'SCRIPT ERROR' -or $pyramid -notmatch 'PYRAMID: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL non-league divisions:`n$pyramid"; $code = 1 } else { Write-Output 'non-league divisions: up and down, English Cup, money, saving, the option off OK' }

# The lower divisions abroad and other countries' money (tests/lower_probe.gd), the countries at the same time.
$lower = foreach ($c in 'France', 'Spain', 'Germany', 'Netherlands', 'Italy', 'Scotland Wales Belgium') {
    $out = [IO.Path]::GetTempFileName()
    $p = Start-Process $Godot "--headless --path `"$game`" --quit-after 900000 --script res://tests/lower_probe.gd -- $c" -NoNewWindow -PassThru -RedirectStandardOutput $out -RedirectStandardError "$out.err"
    [pscustomobject]@{ Country = $c; Process = $p; Out = $out }
}
$bad = $false
foreach ($l in $lower) {
    $l.Process.WaitForExit()
    $text = (Get-Content $l.Out, "$($l.Out).err") -join "`n"
    Remove-Item $l.Out, "$($l.Out).err"
    if ($text -match 'SCRIPT ERROR' -or $text -notmatch 'LOWER: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL lower divisions, $($l.Country):`n$text"; $code = 1; $bad = $true }
}
if (-not $bad) { Write-Output 'lower divisions abroad: five countries, up and down, cup, grounds, saving, money OK' }

# Contracts and free players (tests/contracts_probe.gd).
$contracts = & $Godot --headless --path $game --quit-after 900000 --script res://tests/contracts_probe.gd 2>&1 | Out-String
if ($contracts -match 'SCRIPT ERROR' -or $contracts -notmatch 'CONTRACTS: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL contracts:`n$contracts"; $code = 1 } else { Write-Output 'contracts: lengths, prices, offers, releases, free players, five summers, the option off OK' }

# Rivals and new signings (tests/rivals_probe.gd).
$rivals = & $Godot --headless --path $game --quit-after 900000 --script res://tests/rivals_probe.gd 2>&1 | Out-String
if ($rivals -match 'SCRIPT ERROR' -or $rivals -notmatch 'RIVALS: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL rivals:`n$rivals"; $code = 1 } else { Write-Output 'rivals: derby rivals hardly deal, old rivals fade, new signings stay, the option off OK' }

# Transfer talks (tests/deals_probe.gd).
$deals = & $Godot --headless --path $game --quit-after 900000 --script res://tests/deals_probe.gd 2>&1 | Out-String
if ($deals -match 'SCRIPT ERROR' -or $deals -notmatch 'DEALS: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL deals:`n$deals"; $code = 1 } else { Write-Output 'transfer talks: listed players draw bids, come back, too dear draws nobody, loans, your bids answered with a price, deadline day, who''s watching, asking for more, loan wages shared OK' }

# Sharing saved goals (tests/replay_share_probe.gd).
$share = & $Godot --headless --path $game --quit-after 900000 --script res://tests/replay_share_probe.gd 2>&1 | Out-String
if ($share -match 'SCRIPT ERROR' -or $share -notmatch 'REPLAY SHARE: \d+ checks, 0 failures') { Write-Output "FAIL sharing saved goals:`n$share"; $code = 1 } else { Write-Output 'saved goals: the teams in the file, nothing from the disks, dropped and spoilt files OK' }

# A throw-in or goal kick dead at its barred taker's feet (tests/taker_feet_probe.gd).
$feet = & $Godot --headless --path $game --quit-after 900000 --script res://tests/taker_feet_probe.gd 2>&1 | Out-String
if ($feet -match 'SCRIPT ERROR' -or $feet -notmatch 'FEET: (\d+ checks, 0 failures|no disks)') { Write-Output "FAIL ball at the taker's feet:`n$feet"; $code = 1 } else { Write-Output 'set pieces: a ball dead at the barred taker''s feet is his again, either side, keepers too OK' }

# Player 2's taps kick the ball (tests/player2_kick_probe.gd; LAN too), and players not for sale (tests/not_for_sale_probe.gd).
$p2kick = & $Godot --headless --path $game --quit-after 900000 --script res://tests/player2_kick_probe.gd 2>&1 | Out-String
if ($p2kick -match 'SCRIPT ERROR' -or $p2kick -notmatch 'PLAYER 2 KICKS: \d+ checks, 0 failures') { Write-Output "FAIL player 2 kicks:`n$p2kick"; $code = 1 } else { Write-Output 'player 2: a tap with the ball at his feet kicks it' }
$kept = & $Godot --headless --path $game --quit-after 900000 --script res://tests/not_for_sale_probe.gd 2>&1 | Out-String
if ($kept -match 'SCRIPT ERROR' -or $kept -notmatch 'NOT FOR SALE: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL not for sale:`n$kept"; $code = 1 } else { Write-Output 'transfers: no bids for players not for sale' }

# The owner's list of 22 Dec: own goals, ratings in a thrashing, the home team first, under 21s, the assistant (tests/youth_assistant_probe.gd).
$youth = & $Godot --headless --path $game --quit-after 900000 --script res://tests/youth_assistant_probe.gd 2>&1 | Out-String
if ($youth -match 'SCRIPT ERROR' -or $youth -notmatch 'YOUTH AND ASSISTANT: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL youth and assistant:`n$youth"; $code = 1 } else { Write-Output 'under 21s, the assistant, own goals and the home side first' }

# No outfield player in goal by mistake, three men's hair, the board behind the top goal on every pitch (tests/keeper_goal_probe.gd).
$inGoal = & $Godot --headless --path $game --quit-after 900000 --script res://tests/keeper_goal_probe.gd 2>&1 | Out-String
if ($inGoal -match 'SCRIPT ERROR' -or $inGoal -notmatch 'KEEPER: (\d+ checks, 0 failures|.*skipped)') { Write-Output "FAIL the goalkeeper's place:`n$inGoal"; $code = 1 } else { Write-Output 'a goalkeeper in goal, the board behind the goal found on every pitch' }

# More off the woodwork (tests/more_woodwork_probe.gd): tips and shots onto the bar and posts with the option, nothing changed without it.
$wood = & $Godot --headless --path $game --quit-after 900000 --script res://tests/more_woodwork_probe.gd 2>&1 | Out-String
if ($wood -match 'SCRIPT ERROR' -or $wood -notmatch 'MORE WOODWORK: \d+ checks, 0 failures') { Write-Output "FAIL more woodwork:`n$wood"; $code = 1 } else { Write-Output 'more off the woodwork: tips, shots and drops OK, off unchanged' }

# Computer teams change tactic by the score (tests/computer_tactics_probe.gd): when, to what, and nothing with the option off.
$cpuTactics = & $Godot --headless --path $game --quit-after 900000 --script res://tests/computer_tactics_probe.gd -- 4 0 108 2>&1 | Out-String
if ($cpuTactics -match 'SCRIPT ERROR' -or $cpuTactics -notmatch 'COMPUTER TACTICS \d+ checks, 0 failures') { Write-Output "FAIL computer teams' tactics:`n$cpuTactics"; $code = 1 } else { Write-Output 'computer teams change tactic by the score, off unchanged' }

# A competition's own computer and keeper level (tests/levels_probe.gd), and through balls (tests/through_ball_probe.gd).
$levels = & $Godot --headless --path $game --quit-after 900000 --script res://tests/levels_probe.gd 2>&1 | Out-String
if ($levels -match 'SCRIPT ERROR' -or $levels -notmatch 'LEVELS: \d+ checks, 0 failures') { Write-Output "FAIL competitions' levels:`n$levels"; $code = 1 } else { Write-Output 'levels: each competition keeps its own, older saves follow Options' }
$through = & $Godot --headless --path $game --quit-after 900000 --script res://tests/through_ball_probe.gd 2>&1 | Out-String
if ($through -match 'SCRIPT ERROR' -or $through -notmatch 'THROUGH BALL: \d+ checks, 0 failures') { Write-Output "FAIL through balls:`n$through"; $code = 1 } else { Write-Output 'through balls: very good passers find the runner, others less often, off by default' }

# Through balls for player 2, LAN and the computer's teams (tests/through_all_probe.gd); the keeper faces the taker of a penalty.
$throughAll = & $Godot --headless --path $game --quit-after 900000 --script res://tests/through_all_probe.gd 2>&1 | Out-String
if ($throughAll -match 'SCRIPT ERROR' -or $throughAll -notmatch 'THROUGH ALL: \d+ checks, 0 failures') { Write-Output "FAIL everyone's through balls:`n$throughAll"; $code = 1 } else { Write-Output "through balls for player 2, LAN and the computer's teams: only with the option" }
$penaltyKeeper = & $Godot --headless --path $game --quit-after 900000 --script res://tests/penalty_keeper_probe.gd 2>&1 | Out-String
if ($penaltyKeeper -match 'SCRIPT ERROR' -or $penaltyKeeper -notmatch 'PENALTY KEEPER: 0 failures') { Write-Output "FAIL the keeper at a penalty:`n$penaltyKeeper"; $code = 1 } else { Write-Output 'penalties: the keeper faces the taker, however he stood before' }

# A slide ends though control has gone to another man (tests/slide_ends_probe.gd).
$slideEnds = & $Godot --headless --path $game --quit-after 900000 --script res://tests/slide_ends_probe.gd 2>&1 | Out-String
if ($slideEnds -match 'SCRIPT ERROR' -or $slideEnds -notmatch 'SLIDE ENDS: 0 failures') { Write-Output "FAIL slides that never end:`n$slideEnds"; $code = 1 } else { Write-Output 'slides: they end though control has moved on' }

# The bicycle kick button (tests/bicycle_probe.gd), and the pad's Y in the match scene (tests/bicycle_button_probe.tscn).
$bicycle = & $Godot --headless --path $game --quit-after 900000 --script res://tests/bicycle_probe.gd 2>&1 | Out-String
if ($bicycle -match 'SCRIPT ERROR' -or $bicycle -notmatch 'BICYCLE: \d+ checks, 0 failures') { Write-Output "FAIL the bicycle kick button:`n$bicycle"; $code = 1 } else { Write-Output 'bicycle kick button: meets a cross, goes where the stick points, off unchanged' }
$bicycleY = & $Godot --headless --audio-driver Dummy --fixed-fps 50 --quit-after 60000 --path $game res://tests/bicycle_button_probe.tscn 2>&1 | Out-String
if ($bicycleY -match 'SCRIPT ERROR' -or $bicycleY -notmatch 'BICYCLE BUTTON: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL the pad's Y:`n$bicycleY"; $code = 1 } else { Write-Output "the pad's Y: a bicycle kick in play with the option, else the replay" }

# A country's own league and cup, and teams at random (tests/country_comps_probe.gd).
$countryComps = & $Godot --headless --path $game --quit-after 900000 --script res://tests/country_comps_probe.gd 2>&1 | Out-String
if ($countryComps -match 'SCRIPT ERROR' -or $countryComps -notmatch 'COUNTRY COMPS: \d+ checks, 0 failures') { Write-Output "FAIL countries' leagues and cups:`n$countryComps"; $code = 1 } else { Write-Output "countries' leagues and cups: up and down, byes, a winner in each" }

# Tired players: the computer's changes, energy in the ratings, the next career match, and the names on scarves (tests/tired_probe.gd).
$tiredOut = & $Godot --headless --path $game --quit-after 900000 --script res://tests/tired_probe.gd 2>&1 | Out-String
if ($tiredOut -match 'SCRIPT ERROR' -or $tiredOut -notmatch 'TIRED: (\d+ checks, 0 failures|.*skipped)') { Write-Output "FAIL tired players:`n$tiredOut"; $code = 1 } else { Write-Output 'tired players: the computer changes them, energy kept for the next match' }
# The nearest team-mate goes for a loose ball while the player slides (tests/mates_loose_probe.gd).
$matesLooseOut = & $Godot --headless --path $game --quit-after 900000 --script res://tests/mates_loose_probe.gd 2>&1 | Out-String
if ($matesLooseOut -match 'SCRIPT ERROR' -or $matesLooseOut -notmatch 'MATES LOOSE: \d+ checks, 0 failures') { Write-Output "FAIL team-mates and loose balls:`n$matesLooseOut"; $code = 1 } else { Write-Output 'team-mates: the nearest goes for a loose ball while the player slides' }

# Defenders: the 2026/27 squads' slow ones quicker, and a person's team-mate who steps out (tests/defenders_probe.gd).
$defendersOut = & $Godot --headless --path $game --quit-after 900000 --script res://tests/defenders_probe.gd 2>&1 | Out-String
if ($defendersOut -match 'SCRIPT ERROR' -or $defendersOut -notmatch 'DEFENDERS: (\d+ checks, 0 failures|.*skipped)') { Write-Output "FAIL defenders:`n$defendersOut"; $code = 1 } else { Write-Output 'defenders: the slow ones quicker, a team-mate steps out' }

# Corners and goal kicks, many of each, some after the keeper gathered the ball as it went out (tests/restart_probe.gd).
$restarts = & $Godot --headless --path $game --quit-after 900000 --script res://tests/restart_probe.gd -- 160 2>&1 | Out-String
if ($restarts -match 'SCRIPT ERROR' -or $restarts -notmatch 'RESTARTS: \d+ checks, 0 failures') { Write-Output "FAIL corners and goal kicks:`n$restarts"; $code = 1 } else { Write-Output 'corners and goal kicks: taken, and the ball goes' }

# How close the best players keep the ball, for both people playing (tests/star_touch_probe.gd).
$starTouch = & $Godot --headless --path $game --quit-after 900000 --script res://tests/star_touch_probe.gd 2>&1 | Out-String
if ($starTouch -match 'SCRIPT ERROR' -or $starTouch -notmatch 'STAR TOUCH: \d+ checks, 0 failures') { Write-Output "FAIL star touch:`n$starTouch"; $code = 1 } else { Write-Output 'star touch: the ball close to the best players' }

# Free kicks after a foul, with and without an injury: the pause, ten yards, the ball at his feet (tests/injury_kick_probe.gd).
$injuryKickOut = & $Godot --headless --path $game --quit-after 900000 --script res://tests/injury_kick_probe.gd 2>&1 | Out-String
if ($injuryKickOut -match 'SCRIPT ERROR' -or $injuryKickOut -notmatch 'INJURY KICK: \d+ checks, 0 failures') { Write-Output "FAIL injury_kick_probe:`n$injuryKickOut"; $code = 1 } else { Write-Output 'free kicks after an injury: the pause, ten yards, his to play' }

# A tap as a loose ball reaches your man shoots first time; at an opponent with the ball it slides (tests/first_time_probe.gd).
$firstTimeOut = & $Godot --headless --path $game --quit-after 900000 --script res://tests/first_time_probe.gd 2>&1 | Out-String
if ($firstTimeOut -match 'SCRIPT ERROR' -or $firstTimeOut -notmatch 'FIRST TIME: \d+ checks, 0 failures') { Write-Output "FAIL first_time_probe:`n$firstTimeOut"; $code = 1 } else { Write-Output 'first-time shots: a tap at a loose ball shoots, at an opponent slides' }

# A pass back to the keeper, who kicks it up the pitch (tests/keeper_pass_probe.gd).
$keeperPassOut = & $Godot --headless --path $game --quit-after 900000 --script res://tests/keeper_pass_probe.gd 2>&1 | Out-String
if ($keeperPassOut -match 'SCRIPT ERROR' -or $keeperPassOut -notmatch 'KEEPER PASS: \d+ checks, 0 failures') { Write-Output "FAIL passes back to the keeper:`n$keeperPassOut"; $code = 1 } else { Write-Output 'passes back to the keeper: he kicks them up the pitch' }

# A loose ball the keeper can't hold goes to the side of the goal (tests/keeper_wide_probe.gd).
$keeperWideOut = & $Godot --headless --path $game --quit-after 900000 --script res://tests/keeper_wide_probe.gd 2>&1 | Out-String
if ($keeperWideOut -match 'SCRIPT ERROR' -or $keeperWideOut -notmatch 'KEEPER WIDE: \d+ checks, 0 failures') { Write-Output "FAIL keepers pushing wide:`n$keeperWideOut"; $code = 1 } else { Write-Output 'keepers pushing wide: to the side, never into the goal' }

# Computer players steady themselves before a shot, keepers gather loose balls (tests/shot_keeper_probe.gd).
$shotKeeperOut = & $Godot --headless --path $game --quit-after 900000 --script res://tests/shot_keeper_probe.gd 2>&1 | Out-String
if ($shotKeeperOut -match 'SCRIPT ERROR' -or $shotKeeperOut -notmatch 'SHOT KEEPER: \d+ checks, 0 failures') { Write-Output "FAIL shots and keepers:`n$shotKeeperOut"; $code = 1 } else { Write-Output 'shots and keepers: no instant shots by the computer, goals still scored' }

# Made-up local names for the referees abroad, and player 2 told when the kick-off is theirs (tests/referee_names_probe.gd).
$refNames = & $Godot --headless --path $game --quit-after 900000 --script res://tests/referee_names_probe.gd 2>&1 | Out-String
if ($refNames -match 'SCRIPT ERROR' -or $refNames -notmatch 'REFEREES: \d+ checks, 0 failures') { Write-Output "FAIL referees' names:`n$refNames"; $code = 1 } else { Write-Output 'referees abroad have local names; player 2 is told to kick off' }

# The career's other matches at half time, the same at full time (tests/latest_scores_probe.gd).
$latest = & $Godot --headless --path $game --quit-after 900000 --script res://tests/latest_scores_probe.gd 2>&1 | Out-String
if ($latest -match 'SCRIPT ERROR' -or $latest -notmatch 'LATEST SCORES: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL the latest scores:`n$latest"; $code = 1 } else { Write-Output 'the other matches at half time: full time agrees with them' }

# Finding hosted LAN friendlies, and the page (tests/lan_find_probe.gd).
$lanfind = & $Godot --headless --path $game --quit-after 900000 --script res://tests/lan_find_probe.gd 2>&1 | Out-String
if ($lanfind -match 'SCRIPT ERROR' -or $lanfind -notmatch 'LAN FIND: \d+ checks, 0 failures') { Write-Output "FAIL finding LAN games:`n$lanfind"; $code = 1 } else { Write-Output 'LAN games: found by broadcast and at a friend''s address, rubbish ignored, the page OK' }

# Other countries' cups with small clubs in (tests/small_clubs_probe.gd).
$small = & $Godot --headless --path $game --quit-after 900000 --script res://tests/small_clubs_probe.gd 2>&1 | Out-String
if ($small -match 'SCRIPT ERROR' -or $small -notmatch 'SMALL CLUBS: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL small clubs:`n$small"; $code = 1 } else { Write-Output 'small clubs: seven countries'' cups full, two seasons each OK' }

# The non-league team lists (tests/non_league_lists_probe.gd).
$lists = & $Godot --headless --path $game --quit-after 900000 --script res://tests/non_league_lists_probe.gd 2>&1 | Out-String
if ($lists -match 'SCRIPT ERROR' -or $lists -notmatch 'NON-LEAGUE LISTS: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL non-league lists:`n$lists"; $code = 1 } else { Write-Output 'non-league lists: seven, the same every time, small grounds, every tab OK' }

# Grounds (tests/grounds_probe.gd): adverts, shadows, small grounds' bumps, the career's new seats.
$grounds = & $Godot --headless --path $game --quit-after 900000 --script res://tests/grounds_probe.gd 2>&1 | Out-String
if ($grounds -match 'SCRIPT ERROR' -or $grounds -notmatch 'GROUNDS: \d+ checks, 0 failures') { Write-Output "FAIL grounds:`n$grounds"; $code = 1 } else { Write-Output 'grounds: adverts, shadows, bumps, career seats OK' }

# the owner's player file (tests/playerfile_probe.gd): only Goal!'s attributes kept, names and clubs
# matched, missing players moved with their team-mates, ratings from the skills.
$pfile = & $Godot --headless --path $game --quit-after 900000 --script res://tests/playerfile_probe.gd 2>&1 | Out-String
if ($pfile -match 'SCRIPT ERROR' -or $pfile -notmatch 'PLAYER FILE: \d+ checks, 0 failures') { Write-Output "FAIL player file:`n$pfile"; $code = 1 } else { Write-Output 'player file: import, matching, team-mates, ratings OK' }
# No real player's or manager's name in the data that goes out (tests/names_probe.gd; the owner, 30 Dec).
$realnames = & $Godot --headless --path $game --quit-after 900000 --script res://tests/names_probe.gd 2>&1 | Out-String
if ($realnames -match 'SCRIPT ERROR' -or $realnames -notmatch 'NAMES: \d+ checks, 0 failures') { Write-Output "FAIL names:`n$realnames"; $code = 1 } else { Write-Output 'names: no real player or manager in the data OK' }
# Nor a real club, league or cup, and every table still finds its clubs (tests/clubs_probe.gd; the owner, 30 Dec).
$ownclubs = & $Godot --headless --path $game --quit-after 900000 --script res://tests/clubs_probe.gd 2>&1 | Out-String
if ($ownclubs -match 'SCRIPT ERROR' -or $ownclubs -notmatch 'CLUBS: \d+ checks, 0 failures') { Write-Output "FAIL clubs:`n$ownclubs"; $code = 1 } else { Write-Output 'clubs: names of their own, grounds, captains, derbies and predictions found OK' }
# International (tests/intl_probe.gd): a World Finals, a European Finals and Nations Leagues played through,
# the human nation put in, groups, the knockout draw, saving.
$intl = & $Godot --headless --path $game --quit-after 900000 --script res://tests/intl_probe.gd 2>&1 | Out-String
if ($intl -match 'SCRIPT ERROR' -or $intl -notmatch 'INTL PROBE: \d+ checks, 0 failures') { Write-Output "FAIL international:`n$intl"; $code = 1 }
else { Write-Output 'international: World Finals and Euros to a champion, groups, knockouts, saving OK' }
# Captains and the cup lifted after a won final (tests/trophy_probe.gd), through the match scene and the menus.
$trophy = & $Godot --headless --audio-driver Dummy --fixed-fps 50 --quit-after 60000 --path $game res://tests/trophy_probe.tscn 2>&1 | Out-String
if ($trophy -match 'SCRIPT ERROR' -or $trophy -notmatch 'TROPHY: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL trophy:`n$trophy"; $code = 1 }
else { Write-Output 'trophy: captains, the cup after a won final, skipping it, the option off OK' }
# The line-up pages before a career match, and the cups and the league lifted in a career (tests/career_trophy_probe.gd).
$lifts = & $Godot --headless --audio-driver Dummy --fixed-fps 50 --quit-after 90000 --path $game res://tests/career_trophy_probe.tscn 2>&1 | Out-String
if ($lifts -match 'SCRIPT ERROR' -or $lifts -notmatch 'CAREER TROPHIES: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL career trophies:`n$lifts"; $code = 1 }
else { Write-Output 'career trophies: line-up pages, a season won, each cup lifted once, again from the table OK' }
# Derbies, stewards and paper after a goal, penalties in the report, half-time changes (tests/derby_probe.gd).
$derby = & $Godot --headless --path $game --quit-after 900000 --script res://tests/derby_probe.gd 2>&1 | Out-String
if ($derby -match 'SCRIPT ERROR' -or $derby -notmatch '\d+ ok, 0 failed') { Write-Output "FAIL derbies:`n$derby"; $code = 1 }
else { Write-Output 'derbies: lists, after a goal, penalties, half-time changes OK' }
# The Cup (tests/cup_probe.gd): every number of rounds and rule to a winner, legs, away goals,
# replays, penalties, saving.
$cupp = & $Godot --headless --path $game --quit-after 900000 --script res://tests/cup_probe.gd 2>&1 | Out-String
if ($cupp -match 'SCRIPT ERROR' -or $cupp -notmatch 'CUP PROBE: \d+ checks, 0 failures') { Write-Output "FAIL cup:`n$cupp"; $code = 1 }
else { Write-Output 'cup: rounds, legs, away goals, replays, penalties, saving OK' }

# The player's own tactics (tests/custom_tactics_probe.gd): kept, every place the ball can be, a match, LAN, deleted.
$custom = & $Godot --headless --path $game --quit-after 900000 --script res://tests/custom_tactics_probe.gd 2>&1 | Out-String
if ($custom -match 'SCRIPT ERROR' -or $custom -notmatch 'CUSTOM TACTICS: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL custom tactics:`n$custom"; $code = 1 }
else { Write-Output 'custom tactics: kept, moved, played, LAN OK' }
# Full time (tests/full_time_probe.gd): a career match worked with the pad to full time, CONTINUE, and CONTINUE after the match report.
foreach ($way in 'continue', 'report', 'tactic', 'play') {
    $ft = & $Godot --headless --fixed-fps 50 --quit-after 900000 --audio-driver Dummy --path $game res://tests/full_time_probe.tscn -- "way=$way" seed=2 2>&1 | Out-String
    if ($ft -match 'SCRIPT ERROR' -or $ft -notmatch 'FULL TIME: (\d+ checks, 0 failures|skipped)') { Write-Output "FAIL full time ($way):`n$ft"; $code = 1 }
    else { Write-Output "full time ($way): back to the career, the result kept OK" }
}

# The ball goes with the weather as it changes (tests/weather_play_probe.gd).
$wp = & $Godot --headless --audio-driver Dummy --quit-after 60000 --path $game res://tests/weather_play_probe.tscn -- --pitch-effects 2>&1 | Out-String
if ($wp -match 'SCRIPT ERROR' -or $wp -notmatch 'WEATHER PLAY: 0 failures') { Write-Output "FAIL weather play:`n$wp"; $code = 1 }
else { Write-Output 'weather: the pitch soaks and dries, and the ball with it OK' }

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
