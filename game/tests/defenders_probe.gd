extends SceneTree
## 22 Dec: the 2026/27 squads' slow defenders are quicker (DefenderPace), and one of a person's team-mates steps out to the man on
## the ball (GoalSimulation.v2_mates_close_down). godot --headless --path game --script res://tests/defenders_probe.gd [-- seeds]
const PL := "c26_first_division.tms:"

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("ok    " if ok else "FAIL  ") + what)


func option(key: String, on: bool) -> void:
	Settings.cfg().set_value("match", key, on)   # not saved


## A match with a pretend person at side 0, who runs at the ball, and with it runs at goal and shoots.
func person(seed: int) -> Dictionary:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_seed = seed
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_ai_slide.enabled = true
	m.v2_dribble = true
	m.v2_nearest_control = true
	m.v2_close_down = true
	m.v2_mates_close_down = Settings.get_value("match", "mates_close_down")
	m.v2_levels = true
	m.v2_tuning = true
	m.set_levels(1, 1)
	var f := MatchFlow.new(1)
	f.scripted = true
	for side in 2:
		var t := OriginalAssets.side_team(side)
		f.player_names[side] = t.lineup().map(func(p): return p.name.to_upper())
		f.squads[side] = t.players.duplicate()
		f.on_pitch[side] = t.lineup().duplicate()
	f.start(m, seed & 1)
	var out := {"stepped": 0, "wrong": 0, "theirs": 0, "deep": 0}
	var n := 0
	while f.state != MatchFlow.State.FULL_TIME and n < 90000:
		var dir := Vector2.ZERO
		var playing := f.before_tick(m)
		var to_ball := m.ball - m.player
		if m.has_ball:
			dir = Vector2(0, -1)
		elif to_ball.length() > 4.0:
			dir = to_ball.normalized()
		f.input_direction = -1
		f.input_fire = false
		if playing:
			m.tick(dir, m.has_ball and m.ball.y < 300 and n % 12 < 4)
			if m.opponents.owner > 0:
				out.theirs += 1
				if m.ball.y > 1100: out.deep += 1
			if m.v2_closer >= 0:
				out.stepped += 1
				if m.v2_closer == m.controlled_index and not m.has_ball: out.wrong += 1
		f.after_tick(m)
		n += 1
	out.score = f.score.duplicate()
	out.done = f.state == MatchFlow.State.FULL_TIME
	return out


func _init() -> void:
	if Teams.find(PL + "North London White") == null and Teams.find(PL + "North London White") == null:
		print("DEFENDERS: teams not found, skipped")
		quit()
		return
	var spurs := PL + ("North London White" if Teams.find(PL + "North London White") != null else "North London White")
	var chelsea := PL + "West London Blue"
	var args := OS.get_cmdline_user_args()
	var seeds := int(args[0]) if args.size() > 0 else 4
	option("mates_close_down", true)
	option("quicker_defenders", true)
	var d := func(pace: int) -> Array: return [pace, 169, 170, 170, 165, 130, 191, 100]
	var line := [110, 125, 140, 155, 170, 185, 200].map(func(p): return [p, DefenderPace.of(d.call(p), 1)])
	print("      pace, as run: ", line, " (rating about %d)" % PlayerRating.overall(d.call(150), 1))
	check(line.all(func(e): return e[1] >= e[0] and e[1] - e[0] <= DefenderPace.MOST) and line[6][1] == 200, "no one slower, none more than 30 quicker, the quickest as they were")
	check(range(1, 7).all(func(i): return line[i][1] >= line[i - 1][1]), "the order of the slow and the quick is kept")
	var ages := [19, 29, 31, 33, 35, 38].map(func(a): return DefenderPace.of(d.call(140), 1, a))
	print("      pace 140 at 19, 29, 31, 33, 35 and 38: ", ages)
	check(ages[0] == ages[1] and ages[1] > ages[2] and ages[2] > ages[3] and ages[3] > ages[4] and ages[4] == 140 and ages[5] == 140, "older defenders are slower")
	check(DefenderPace.of(d.call(140), 3) == 140 and DefenderPace.of(d.call(140), 2) == 140, "only defenders")
	OriginalAssets.select_teams(spurs, chelsea)
	var t := OriginalAssets.side_team(0)
	var with: Array = OriginalAssets.sample_from(t, 250, spurs).maximum_speeds
	option("quicker_defenders", false)
	var without: Array = OriginalAssets.sample_from(t, 250, spurs).maximum_speeds
	option("quicker_defenders", true)
	var xi := t.lineup()
	print("      ", range(11).map(func(i): return "%s %d>%d" % [xi[i].name, without[i], with[i]]))
	check(with != without and range(11).all(func(i): return with[i] == without[i] or int(xi[i].position) == 1), "in a match: defenders only")
	var found := {}
	for p in Teams.find(spurs).players:
		if PlayerFixes.SKILLS.has(p.name.to_upper()):
			found[p.name.to_upper()] = p.skills
	for name in found:
		var fix: Dictionary = PlayerFixes.SKILLS[name]
		check(fix.keys().all(func(k): return int(found[name][k]) == int(fix[k])), "%s as the owner put him right" % name)
	var hecke: Array = Teams.find(spurs).players.filter(func(p): return p.name == "J.VAN HELLE")
	check(hecke.size() == 1 and DefenderPace.in_match(hecke[0], spurs) == DefenderPace.of(hecke[0].skills, 1, C26Market.SEASON_YEAR - hecke[0].born) + 5 and int(hecke[0].look.hair) == 3, "Van Helle 5 faster, and blond (runs with %d)" % (DefenderPace.in_match(hecke[0], spurs) if hecke.size() == 1 else 0))
	check(Teams.find("c26_first_division.tms:Merseyside Blue").lineup().any(func(p): return p.name == "JAYDEN MICKMARD" and int(p.look.hair) == 3), "Mickmard blond")
	var saved := {"x": {"players": [{"name": "JAMIE MARDIMAN", "skills": [155, 1, 1, 1, 1, 100, 1, 1]}]}}
	PlayerFixes.career(saved)
	var man: Dictionary = saved.x.players[0]
	check(man.skills[0] == 173 and man.skills[5] == 179, "and in a career already going")
	man.skills[0] = 160
	PlayerFixes.career(saved)
	check(man.skills[0] == 160, "once only: age still tells")
	var old := Teams.find("english.tms:Arsenal")
	if old != null:
		option("quicker_defenders", false)
		var off := OriginalAssets.sample_from(old, 250, "english.tms:Arsenal")
		option("quicker_defenders", true)
		check(OriginalAssets.sample_from(old, 250, "english.tms:Arsenal") == off, "the disks' teams are as they were")
	for on in [false, true]:
		option("mates_close_down", on)
		var sum := {"stepped": 0, "wrong": 0, "theirs": 0, "deep": 0, "for": 0, "against": 0, "done": 0}
		for seed in range(1, seeds + 1):
			OriginalAssets.select_teams(spurs, chelsea)
			var r := person(seed)
			for k in ["stepped", "wrong", "theirs", "deep"]: sum[k] += r[k]
			sum["for"] += r.score[0]
			sum["against"] += r.score[1]
			sum["done"] += int(r.done)
		print("      stepping out %s, %d matches: %s" % ["on " if on else "off", seeds, sum])
		check(sum.done == seeds and sum.wrong == 0 and (sum.stepped > 0) == on, "matches end, and a team-mate steps out only with the option on")
	var same := []
	for k in 2:
		OriginalAssets.select_teams(spurs, chelsea)
		same.append(person(9))
	check(same[0] == same[1], "the same match twice")
	print("DEFENDERS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
