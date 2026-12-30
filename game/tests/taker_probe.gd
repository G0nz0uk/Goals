extends SceneTree
## The taker of a throw-in, free kick, corner, goal kick or kick-off can't play the ball twice (MatchFlow.no_double_touch, 18 Dec):
## computer v computer matches with the rule on and off, then a person's throw-ins and free kicks.
##   godot --headless --path game --script res://tests/taker_probe.gd
const TOUCHES := ["contact", "acquired", "kick", "pass", "header"]
const PLAY := MatchFlow.State.PLAY
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print("  %s %s" % ["ok  " if ok else "FAIL", what])


func _init() -> void:
	Settings.PATH = "user://taker_test_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))   # left by a run that was stopped
	Settings.reread()
	OriginalAssets.as_filed = false
	OriginalAssets.select_teams("c26_first_division.tms:North London Red", "c26_first_division.tms:West London Blue")
	check(Settings.get_value("match", "no_double_touch") == true, "the rule is on unless turned off")
	# In parts, to run side by side: -- on, -- off, -- person. None of them: all.
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or "on" in args:
		_rule_on()
	if args.is_empty() or "off" in args:
		var without := _matches(false)
		print("rule off %s" % without)
		check(without.twice > 0, "without the rule some play it twice: %d" % without.twice)
	if args.is_empty() or "person" in args:
		_throws()
		_free_kicks()
	print("TAKER: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _rule_on() -> void:
	var with := _matches(true)
	print("rule on %s" % with)
	check(with.taken > 20, "enough of them: %d" % with.taken)
	for kind in ["throw_in", "free_kick", "corner", "goal_kick", "kick_off"]:
		check(int(with.kinds.get(kind, 0)) >= 4, "%s: %d taken" % [kind, int(with.kinds.get(kind, 0))])
	check(with.twice == 0, "no taker plays it twice")
	check(with.lost == 0, "somebody always gets to the ball")
	# (One or two are cut short by the next whistle, which frees him too.)
	check(with.freed >= with.taken - 8, "the taker is free again afterwards: %d of %d" % [with.freed, with.taken])


func _pair(rule: bool, seed: int, person: bool) -> Array:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_seed = seed + 1
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_ai_slide.enabled = true
	m.v2_slide.enabled = true
	m.v2_dribble = true
	m.v2_release_fire = true
	m.v2_nearest_control = seed % 2 == 0
	var f := MatchFlow.new(OriginalAssets.match_length())
	f.scripted = not person
	f.no_double_touch = rule
	f.free_kick_distance = true
	for side in 2:
		var t := OriginalAssets.side_team(side)
		f.player_names[side] = t.lineup().map(func(p): return p.name.to_upper())
		f.squads[side] = t.players.duplicate()
		f.on_pitch[side] = t.lineup().duplicate()
	f.start(m, seed & 1)
	if not person:
		m.set_home_computer(true)
	return [m, f]


func _matches(rule: bool) -> Dictionary:
	var got := {"taken": 0, "twice": 0, "lost": 0, "freed": 0, "kinds": {}, "twice_by": {}}
	for seed in 4:
		var pair := _pair(rule, seed, false)
		var m: GoalSimulation = pair[0]
		var f: MatchFlow = pair[1]
		var n := 0
		var since := 0
		var forced := seed
		var taker := []      # [side, slot, updates]
		var setting := []
		while f.state != MatchFlow.State.FULL_TIME and n < 12000:
			n += 1
			since = since + 1 if f.state == PLAY and taker.is_empty() else 0
			if since > 60:   # more of them than a match has
				since = 0
				forced += 1
				var team := (forced + forced / 6) % 2
				var y := 150 + (forced * 173) % 1100
				if forced % 6 == 4:
					var line := 0 if team == 0 else 1391
					f._restart = {"kind": "corner", "team": team, "exit": Vector2i(200 if forced % 4 else 700, line), "spot": Vector2(5 if forced % 4 else 907, 5 if team == 0 else 1386)}
					f._start_corner(m)
				elif forced % 6 == 5:
					f._restart = {"kind": "goal_kick", "team": team, "exit": Vector2i(300, 1391 if team == 0 else 0), "spot": Vector2(348, 1326 if team == 0 else 66)}
					f._start_goal_kick(m)
				elif forced % 6 < 2:
					f._restart = {"kind": "throw_in", "team": team, "exit": Vector2i(-2 if forced % 3 else 914, y), "spot": Vector2(4 if forced % 3 else 908, y)}
					f._start_throw_in(m)
				else:
					f._restart = {"kind": "free_kick", "team": team, "spot": Vector2(100 + (forced * 97) % 700, y)}
					f._start_free_kick(m)
			var moved := f.before_tick(m)
			if moved:
				m.tick(Vector2.ZERO, false)
			if not taker.is_empty() and moved:
				taker[2] += 1
				var next := 0   # 1 another, 2 the taker
				for side in 2:
					for e in (m.home_events if side == 0 else m.opponent_events):
						if next == 0 and e.kind in TOUCHES:
							next = 2 if side == taker[0] and int(e.player) == taker[1] else 1
				for side in 2:
					for e in (m.v2_home_keeper_events if side == 0 else m.keeper_events):
						if next == 0 and e in ["contact", "caught", "clearance"]:
							next = 2 if side == taker[0] and int(taker[1]) == 0 else 1
				got.twice += int(next == 2)
				if next == 2:
					got.twice_by[taker[3]] = int(got.twice_by.get(taker[3], 0)) + 1
				got.lost += int(taker[2] > 500)
				if next > 0 or taker[2] > 500:
					taker = []
			var bar := m.v2_barred.duplicate()
			f.after_tick(m)
			if bar[0] >= 0 and m.v2_barred[0] < 0:
				got.freed += 1
			if f.state in [MatchFlow.State.THROW_IN, MatchFlow.State.FREE_KICK] and f._set_piece.has("index"):
				setting = [int(f._set_piece.team), int(f._set_piece.index) + 1, 0, f._set_piece.kind]
			elif f.state == MatchFlow.State.CORNER and f._corner.has("index"):
				setting = [int(f._corner.team), int(f._corner.index) + 1, 0, "corner"]
			elif f.state == MatchFlow.State.GOAL_KICK:
				setting = [int(f._set_piece.team), 0, 0, "goal_kick"] if f._set_piece.has("keeper") else []
			elif f.state == MatchFlow.State.KICK_OFF and f._ko_index >= 0:
				setting = [f.kicking_team, f._ko_index + 1, 0, "kick_off"]
			elif not setting.is_empty():
				if f.state == PLAY:
					taker = setting
					got.taken += 1
					got.kinds[taker[3]] = int(got.kinds.get(taker[3], 0)) + 1
				setting = []
			if f.state != PLAY:
				taker = []
	return got


## A person's throw-ins: he chases the ball himself with the stick and fire; the thrower never has it.
func _throws() -> void:
	var twice := 0
	var thrower_kept := 0
	var others := 0
	var thrown := 0
	for seed in 24:
		var pair := _pair(true, seed, true)
		var m: GoalSimulation = pair[0]
		var f: MatchFlow = pair[1]
		_play_on(m, f)
		f._restart = {"kind": "throw_in", "team": 0, "exit": Vector2i(-2, 300 + seed * 30), "spot": Vector2(4, 300 + seed * 30)}
		f._start_throw_in(m)
		var slot := -1
		for n in 900:
			var d := -1
			var fire := false
			if f.state == MatchFlow.State.THROW_IN:
				slot = int(f._set_piece.index) + 1
				d = seed % 8
				fire = n % 60 > 50
			else:
				var to: Vector2 = m.ball - m.player
				d = posmod(roundi(atan2(to.x, -to.y) / (PI / 4.0)), 8)
				fire = seed % 3 == 0 and n % 20 < 5
			f.input_direction = d
			f.input_fire = fire
			if f.before_tick(m):
				m.tick(Vector2(OriginalLocomotion.VECTORS[d]), fire)
			if f.state != PLAY and f.state != MatchFlow.State.THROW_IN:
				break
			if f.state == PLAY and slot > 0:
				if m.v2_barred[0] == 0:
					twice += int((m.has_ball or m.trapped or m.v2_slide.touched) and m.controlled_index + 1 == slot)
					thrower_kept += int(m.passing_target < 0 and m.controlled_index + 1 == slot and m.frame > int(f._taken.frame) + 1)
				f.after_tick(m)
				if m.v2_barred[0] < 0:
					others += 1
					break
				continue
			f.after_tick(m)
		thrown += int(slot > 0)
	print("a person's throw-ins: %d thrown, %d played by another, thrower on the ball %d updates, under control %d" % [thrown, others, twice, thrower_kept])
	check(thrown == 24 and others > 18, "his throw-ins are played by somebody else")
	check(twice == 0, "his thrower never plays it again")
	check(thrower_kept == 0, "and the stick goes to another player for a loose ball")


## A free kick at his player's feet: he turns on the spot, then kicks or passes, and can't follow it up.
func _free_kicks() -> void:
	var ran := 0.0
	var gone := 0
	var twice := 0
	var faces := {}
	for seed in 16:
		var pair := _pair(true, seed, true)
		var m: GoalSimulation = pair[0]
		var f: MatchFlow = pair[1]
		_play_on(m, f)
		var spot := Vector2(300 + seed * 20, 900)
		f._restart = {"kind": "free_kick", "team": 0, "spot": spot}
		f._start_free_kick(m)
		while f.state == MatchFlow.State.FREE_KICK:
			f.before_tick(m)
			f.after_tick(m)
		var slot := m.controlled_index + 1
		var struck := false
		for n in 400:
			var d := seed % 8
			var fire := n >= 60 and n < (64 if seed < 8 else 90)   # a tap, or held to pass
			if struck:
				var to: Vector2 = m.ball - m.players[slot - 1].position_pixels()
				d = posmod(roundi(atan2(to.x, -to.y) / (PI / 4.0)), 8)
				fire = false
			if f.before_tick(m):
				m.tick(Vector2(OriginalLocomotion.VECTORS[d]), fire)
			f.after_tick(m)
			if n == 58:
				ran = maxf(ran, m.ball.distance_to(spot))
				faces[m.players[slot - 1].direction] = true
			if not struck and m.v2_barred[0] == 0:
				struck = true
				gone += 1
			elif struck:
				if m.v2_barred[0] < 0 or f.state != PLAY:
					break
				twice += int((m.has_ball or m.trapped) and m.controlled_index + 1 == slot)
	print("a person's free kicks: ran %.1f px with it, %d of 16 struck, ways faced %d, played again %d" % [ran, gone, faces.size(), twice])
	check(ran < 1.0, "he can't run with a free kick")
	check(faces.size() == 8, "he turns to face any way")
	check(gone == 16, "a tap shoots it and a held press passes it")
	check(twice == 0, "he can't follow up his own free kick")


func _play_on(m: GoalSimulation, f: MatchFlow) -> void:
	for n in 2000:
		f.input_direction = 0
		f.input_fire = n % 40 > 30
		if f.before_tick(m):
			m.tick(Vector2.ZERO, false)
		f.after_tick(m)
		if f.state == PLAY:
			return
