extends SceneTree
## The human side's passes and kicks in the player figures (andre, 12 Dec: "passing player stats
## not working"): a short match with a simple scripted human (runs at the ball, taps fire towards
## the goal or a team-mate with it), the set pieces by the computer (MatchFlow.scripted). Checks
## the human side's passes are counted and some are completed. Prints "HUMAN PASS: n checks, m failures".
##   godot --headless --path game --script res://tests/human_pass_probe.gd

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _init() -> void:
	OriginalAssets.as_filed = true   # the team files' own elevens (BestLineup aside)
	if Teams.find("english.tms:Arsenal") == null:
		print("HUMAN PASS: teams not found (no disks imported?), skipped")
		quit()
		return
	OriginalAssets.select_teams("english.tms:Arsenal", "english.tms:Liverpool")
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_seed = 3
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_ai_slide.enabled = true
	m.v2_dribble = true
	var f := MatchFlow.new(0)
	f.scripted = true
	for side in 2:
		var t := OriginalAssets.side_team(side)
		f.player_names[side] = t.lineup().map(func(p): return p.name.to_upper())
		f.squads[side] = t.players.duplicate()
		f.on_pitch[side] = t.lineup().duplicate()
	f.start(m, 1)
	var n := 0
	var held := 0
	while f.state != MatchFlow.State.FULL_TIME and n < 200000:
		var dir := Vector2.ZERO
		var fire := false
		var to_ball := m.ball - m.player
		if m.has_ball:
			dir = Vector2(0, -1) if n % 120 < 80 else Vector2(1 if n % 240 < 120 else -1, 0)
			held += 1
			fire = held % 40 >= 36    # a short tap now and then
		else:
			held = 0
			dir = to_ball.normalized() if to_ball.length() > 4.0 else Vector2.ZERO
		f.input_direction = -1
		f.input_fire = false
		if f.before_tick(m):
			m.tick(dir, fire)
		f.after_tick(m)
		n += 1
	var home := f.player_ratings().filter(func(r): return int(r.side) == 0)
	var passes := 0
	var ok := 0
	var shots := 0
	for r in home:
		passes += int(r.passes)
		ok += int(r.passes_ok)
		shots += int(r.shots)
		print("%-14s %4.1f  passes %2d/%2d  shots %d  won %2d  lost %2d%s" % [r.name, r.rating, r.passes_ok, r.passes, r.shots, r.won, r.lost, "  MOTM" if r.motm else ""])
	print("score %s, %d updates" % [f.score, n])
	check(passes > 5, "the human side's passes and kicks are counted (%d)" % passes)
	check(ok > 0 and ok < passes, "some completed, some not (%d of %d)" % [ok, passes])
	print("HUMAN PASS: %d checks, %d failures" % [checks, failures])
	quit()
