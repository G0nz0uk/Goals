extends SceneTree
## v2 free kicks at goal (v2_free_kick.gd, 18 Dec): the whole match flow, a wall and a keeper, from
## six places with takers of three skills; goals by taker, by how well the bar was used, by curl.
##   godot --headless --path game --script res://tests/free_kick_probe.gd [-- human | computer | log]
const SPOTS := [Vector2(456, 236), Vector2(380, 230), Vector2(540, 240), Vector2(330, 260), Vector2(456, 290), Vector2(590, 250)]
var checks := 0
var failures := 0
var stats := {}


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print("  %s %s" % ["ok  " if ok else "FAIL", what])


func _init() -> void:
	Settings.PATH = "user://free_kick_test_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))   # left by a run that was stopped
	Settings.reread()
	OriginalAssets.as_filed = false
	OriginalAssets.select_teams("c26_first_division.tms:Manchester Blue", "c26_first_division.tms:Birmingham Claret")
	# One half at a time, to run side by side: -- human, -- computer. Neither: both.
	var args := OS.get_cmdline_user_args()
	if not "computer" in args:
		_human()
	if not "human" in args:
		_computer()
	print("FREE KICKS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _human() -> void:
	var rate := {}
	for skill in [50, 62, 75, 90]:
		var line := []
		for way in [["corner", 34, 18, "green", -1], ["low", 34, 4, "green", -1], ["middle", 0, 14, "green", -1], ["curled", 62, 16, "green", 6],
				["edge", 34, 18, "edge", -1], ["timed", 34, 18, "timed", -1], ["nearly", 34, 18, "nearly", -1], ["soft", 34, 18, "soft", -1], ["over", 34, 18, "over", -1], ["hard", 34, 18, "hard", -1]]:
			var got := {"goal": 0, "save": 0, "wide": 0, "wall": 0, "other": 0}
			var fast := 0.0
			for spot in SPOTS:
				for side in [-1, 1]:
					for seed in 4:
						var r := _take(spot, skill, way[1] * side, way[2], way[3], (way[4] if side > 0 else 2) if way[4] >= 0 else -1, seed)
						got[r[0]] += 1
						fast = maxf(fast, r[1])
			rate["%s%d" % [way[0], skill]] = got.goal / 48.0
			stats["%s%d" % [way[0], skill]] = fast
			line.append("%s %s" % [way[0], got.values()])
		print("shooting %d (goal, save, wide, wall, other of 48): %s; pace %.1f" % [skill, "  ".join(line), stats["corner%d" % skill]])
	check(rate.corner90 > rate.corner75 and rate.corner75 > rate.corner50, "better takers score more: %.2f %.2f %.2f" % [rate.corner50, rate.corner75, rate.corner90])
	check(stats.corner90 > stats.corner50 + 0.8, "better takers hit it harder")
	check(rate.corner90 < 0.75 and rate.corner50 > 0.0, "neither certain nor impossible")
	for skill in [50, 62, 75, 90]:
		check(rate["nearly%d" % skill] + rate["soft%d" % skill] + rate["over%d" % skill] + rate["hard%d" % skill] == 0.0, "shooting %d: nothing scored in the grey or the red" % skill)
	check(rate.timed90 > 1.5 * rate.timed75 and rate.timed90 < 0.5, "pressed by a person's timing: %.2f %.2f %.2f %.2f" % [rate.timed50, rate.timed62, rate.timed75, rate.timed90])
	_line()
	_keeper_back()
	var widths := []
	for skill in range(50, 91):
		var one = MatchFlow.FreeKick.new()
		one.skill = skill
		widths.append(one.green_half())
	check(widths[40] > 1.5 * widths[25] and widths[25] > 1.5 * widths[10], "the green by shooting 60, 75, 90: %d %d %d" % [widths[10] * 2, widths[25] * 2, widths[40] * 2])
	var weak = MatchFlow.FreeKick.new()
	weak.keeper = 65
	var strong = MatchFlow.FreeKick.new()
	strong.keeper = 95
	check(weak.keeper_reach(720) < strong.keeper_reach(720), "a better keeper reaches further")
	var a := _take(SPOTS[0], 70, 30, 16, "green", 6, 3)
	var b := _take(SPOTS[0], 70, 30, 16, "green", 6, 3)
	check(a == b, "the same kick twice goes the same way")
	var left := _take(SPOTS[0], 90, 0, 30, "green", 6, 1)
	var right := _take(SPOTS[0], 90, 0, 30, "green", 2, 1)
	check(left[2] < right[2] - 20, "the stick curls it either way: x %d and %d" % [left[2], right[2]])
	_switch_and_player2()


## Where the line is stopped: the green's middle or edge, just short of it, well short, just past
## it, full, or where a person aiming for the middle stops it (up to 0.1 s out, mostly less).
func _bar(shot, how: String, seed: int) -> int:
	var half: int = shot.green_half()
	match how:
		"edge": return shot.GREEN + half - 1
		"nearly": return shot.GREEN - half - 2
		"soft": return 400
		"over": return shot.GREEN + half + 2
		"hard": return 1000
		"timed":
			var r := RandomNumberGenerator.new()
			r.seed = hash([seed, "press"])
			return clampi(shot.GREEN + roundi((r.randf() + r.randf() - 1.0) * 5.0 * 1000.0 / shot.crossing()), 0, 1000)
	return shot.GREEN


## A keeper caught off his line by the foul is back on it for the kick, at either end.
func _keeper_back() -> void:
	for team in 2:
		var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		m.v2_home_keeper = true
		var f := MatchFlow.new(0)
		f.free_kick_target = true
		f.start(m, 1)
		f.state = MatchFlow.State.PLAY
		var k = m.opposing_keeper if team == 0 else m.v2_keeper
		k.movement.fixed_position = Vector2i(525, 60 if team == 0 else 1330) * 65536
		k.mode = "dive"
		for mv in f._side_movers(m, 0) + f._side_movers(m, 1):
			mv.pose = 2
		var spot := Vector2(456, 236 if team == 0 else 1155)
		f._restart = {"kind": "free_kick", "team": team, "spot": spot, "exit": Vector2i(spot)}
		f._start_free_kick(m)
		for t in 80:
			f.before_tick(m)
		var taker: OriginalLocomotion = f._set_piece.movement
		var astray := 0
		for mv in f._side_movers(m, 0) + f._side_movers(m, 1):
			astray += int(mv != taker and mv.pose != mv.direction)
		var to_ball := m.ball - taker.position_pixels()
		var facing := posmod(roundi(atan2(to_ball.x, -to_ball.y) / (PI / 4.0)), 8)
		check(taker.pose == facing and absf(to_ball.x) > 6.0 and (to_ball.y < 0) == (team == 0) and astray == 0, "the taker stands beside the ball facing it, everyone else the way he stands (%d, %d not)" % [taker.pose, astray])
		var at: Vector2i = k.movement.position_pixels()
		check(at == Vector2i(456, 6 if team == 0 else 1386), "the keeper is on his line for a free kick (%s)" % at)


## The running line: there and back, quicker and less even for a poor or tired taker, less green.
func _line() -> void:
	var seen := {}
	for way in [[90, 0.0], [50, 0.0], [90, 1.0]]:
		var s = MatchFlow.FreeKick.new()
		s.skill = way[0]
		s.tired = way[1]
		s.seed = 7
		var most := 0
		var back := 0
		var steps := []
		for t in 400:
			var was: int = s.power()
			s.step(-1, false)
			steps.append(absi(s.power() - was))
			most = maxi(most, s.power())
			back += int(was > 60 and s.power() <= 60)
		steps.sort()
		seen["%d %.0f" % way] = [s.green_half(), steps[200], back, steps[380] - steps[20], most]
	print("  line (half the green, speed, times back, unevenness, furthest): %s" % seen)
	var good: Array = seen["90 0"]
	var poor: Array = seen["50 0"]
	var spent: Array = seen["90 1"]
	check(good[4] > 950 and good[2] > 1, "the line runs to the end and back")
	check(poor[1] > good[1] and spent[1] > good[1] and poor[3] > good[3], "quicker and less even for a poor taker, quicker for a tired one")
	check(poor[0] < good[0] and spent[0] < good[0], "less green for a poor or a tired taker")
	var s = MatchFlow.FreeKick.new()
	s.step(-1, true)
	s.step(-1, true)
	check(s.held == 0 and not s.done, "fire still held from before does nothing")
	s.step(-1, false)
	s.put(500)
	s.step(2, true)
	s.step(2, true)
	check(s.power() == 500 and not s.done, "a press stops the line where it was")
	s.step(-1, false)
	check(s.done, "letting go shoots")


## The lob button's change of aim, a wide free kick's first aim, and player 2 at the bottom goal,
## his own stick curling it.
func _switch_and_player2() -> void:
	var ends := []
	for curl in [2, 6]:
		var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		m.v2_goal_frame = true
		m.v2_home_keeper = true
		m.shooting.random_words = Vector3i(1, 2, 3)
		var f := MatchFlow.new(0)
		f.free_kick_target = true
		f.free_kick_aftertouch = true
		f.player2 = true
		f.start(m, 1)
		f.state = MatchFlow.State.PLAY
		f._restart = {"kind": "free_kick", "team": 1, "spot": Vector2(456, 1155), "exit": Vector2i(456, 1155)}
		f._start_free_kick(m)
		for t in 500:   # player 1 sets his wall first
			f.before_tick(m)
		var first = f.free_kick_shot(1)
		f.input_lob = [false, true]
		f.before_tick(m)
		f.input_lob = [false, false]
		f.before_tick(m)
		var crossing: bool = f.free_kick_shot() == null and f._set_piece.get("aim") != null and f.aim_preview(m).size() == 4
		f.input_lob = [false, true]
		f.before_tick(m)
		f.input_lob = [false, false]
		if curl == 2:
			check(first != null and crossing and f.free_kick_shot(1) != null, "the button changes to the cross and back")
		f.free_kick_shot(1).height = 30 * 16
		for t in 4:
			f.free_kick_shot(1).put(720)
			f.input2_fire = t == 2
			f.before_tick(m)
		check(f.state == MatchFlow.State.PLAY and m.ball_motion.velocity_fixed.y > 0, "player 2 shoots at the bottom goal")
		for t in 22:
			f.input_direction = 8 - curl   # player 1 pushes the other way
			f.input2_direction = curl
			m.player2 = {"dir": curl, "fire": false}
			if f.before_tick(m):
				m.tick(Vector2(-1 if curl == 2 else 1, 0), false)
				f.after_tick(m)
		ends.append(m.ball_motion.position_fixed.x >> 16)
	check(ends[0] > ends[1] + 20, "player 2's stick curls his kick: x %d and %d" % [ends[0], ends[1]])
	check(not MatchFlow.FreeKick.suits(Vector2(172, 200), 0) and MatchFlow.FreeKick.suits(Vector2(456, 236), 0), "a wide one starts on the cross")


## The computer's own free kicks at goal, at either end: better takers score more, far fewer than a
## steady human; with the option off it passes.
func _computer() -> void:
	var rate := {}
	for team in [1, 0]:
		for skill in [50, 62, 75, 90]:
			var got := {"goal": 0, "save": 0, "wide": 0, "wall": 0, "other": 0, "pass": 0}
			for spot in SPOTS:
				for seed in 16:
					got[_computer_kick(team, spot, skill, seed)[0]] += 1
			rate["%d %d" % [team, skill]] = got.goal / float(SPOTS.size() * 16)
			print("computer %s, shooting %d, of %d: %s" % ["away" if team else "home", skill, SPOTS.size() * 16, got])
	for team in [1, 0]:
		check(rate["%d 90" % team] > rate["%d 50" % team] and rate["%d 90" % team] < 0.35, "the computer's better takers score more, not too many")
	check(_computer_kick(1, SPOTS[1], 80, 5) == _computer_kick(1, SPOTS[1], 80, 5), "the computer's kick repeats")
	check(_computer_kick(1, SPOTS[0], 80, 5, false)[0] == "pass", "with the original's aim it passes")


func _computer_kick(team: int, at: Vector2, skill: int, seed: int, target := true) -> Array:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	for key in ["v2_goal_frame", "v2_home_keeper", "v2_tuning", "v2_skill_effects", "v2_bar_rebound", "v2_release_fire"]:
		m.set(key, true)
	m.opponents.sample.shooting_skills = m.opponents.sample.shooting_skills.duplicate()
	for skills in [m.shooting_skills, m.opponents.sample.shooting_skills]:
		for i in skills.size():
			skills[i] = skill
	var f := MatchFlow.new(0)
	f.free_kick_target = target
	f.free_kick_distance = true
	f.scripted = team == 0
	f.start(m, 1)
	f.state = MatchFlow.State.PLAY
	var spot := at if team == 0 else Vector2(at.x, 1391 - at.y)
	f._restart = {"kind": "free_kick", "team": team, "spot": spot, "exit": Vector2i(spot)}
	m.shooting.random_words = Vector3i(1234 + seed * 9773, 4321 + seed * 3331, 999 + seed * 7117)
	f._start_free_kick(m)
	if f._set_piece.get("computer_shot") == null:
		return ["pass", 0]
	for t in 500:
		f.before_tick(m)
		if f.state == MatchFlow.State.PLAY:
			break
	for t in 120:
		if f.before_tick(m):
			m.tick(Vector2.ZERO, false)
			var events := m.v2_events.duplicate()
			f.after_tick(m)
			var x: int = m.ball_motion.position_fixed.x
			if f.score[team] > 0:
				return ["goal", x]
			if "contact" in m.keeper_events or "contact" in m.v2_home_keeper_events or m.opposition_keeper_holds() or m.v2_keeper.holds_ball():
				return ["save", x]
			if "end_line" in events or f.state != MatchFlow.State.PLAY:
				return ["wide", x]
			if (m.opponents.owner > 0) if team == 0 else (m.has_ball or m.trapped):
				return ["wall", x]
	return ["other", m.ball_motion.position_fixed.x]


func _take(spot: Vector2, skill: int, dx: int, h: int, bar: String, curl: int, seed: int) -> Array:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	for key in ["v2_goal_frame", "v2_home_keeper", "v2_tuning", "v2_skill_effects", "v2_bar_rebound", "v2_release_fire"]:
		m.set(key, true)
	for i in m.shooting_skills.size():
		m.shooting_skills[i] = skill
	var f := MatchFlow.new(0)
	f.free_kick_target = true
	f.free_kick_distance = true
	f.start(m, 1)
	f.state = MatchFlow.State.PLAY
	f._restart = {"kind": "free_kick", "team": 0, "spot": spot, "exit": Vector2i(spot)}
	f._start_free_kick(m)
	for t in 70:
		f.before_tick(m)
	var shot = f.free_kick_shot(0)
	if shot == null:
		return ["other", 0.0, 0]
	m.shooting.random_words = Vector3i(1234 + seed * 9773, 4321 + seed * 3331, 999 + seed * 7117)
	shot.x = (456 + dx) * 16
	shot.height = h * 16
	shot.put(_bar(shot, bar, seed + int(spot.x) + dx))
	f.input_fire = true
	f.before_tick(m)
	f.input_fire = false
	f.before_tick(m)
	var pace := Vector2(m.ball_motion.velocity_fixed).length() / 65536.0
	for t in 120:
		f.input_direction = curl
		if f.before_tick(m):
			var d := Vector2.ZERO if curl < 0 else Vector2(roundf(sin(curl * PI / 4.0)), roundf(-cos(curl * PI / 4.0)))
			m.tick(d, false)
			var events := m.v2_events.duplicate()
			f.after_tick(m)
			var x: int = m.ball_motion.position_fixed.x >> 16
			if f.score[0] > 0:
				return ["goal", pace, x]
			if "contact" in m.keeper_events or m.opposition_keeper_holds():
				return ["save", pace, x]
			if "end_line" in events or f.state != MatchFlow.State.PLAY:
				return ["wide", pace, x]
			if m.opponents.owner > 0:
				if "log" in OS.get_cmdline_user_args():
					print("    wall: from %s aim %d,%d skill %d: at %s h %d, update %d" % [spot, dx, h, skill, m.ball, m.ball_motion.height_fixed >> 16, t])
				return ["wall", pace, x]
	return ["other", pace, m.ball_motion.position_fixed.x >> 16]
