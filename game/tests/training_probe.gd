extends SceneTree
## Training and the assistant's report (C26Training; the owner, 1 Jan 2027).
##   godot --headless --path game --script res://tests/training_probe.gd
## With "years=<n> seed=<n> [off]": n seasons of a career, and the players' ratings each summer, to compare the option on and off.

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func _levels(c: C26Career) -> String:
	var all := 0.0
	var n := 0
	var eighty := 0
	var xi := []
	for d in c.season.s.divisions:
		xi.append("%.1f" % (d.teams.reduce(func(a, id): return a + C26Moves.eleven_average(C26Market.squad(c, id)), 0.0) / d.teams.size()))
	for id in C26Ages._clubs(c):
		for p in C26Market.squad(c, id).players:
			all += PlayerRating.of_dict(p)
			n += 1
			eighty += int(PlayerRating.of_dict(p) >= 80)
	return "all %.2f  80 or over %d  elevens %s" % [all / n, eighty, " ".join(xi)]


func _init() -> void:
	var real := Settings.PATH
	Settings.PATH = "user://training_probe_%d.cfg" % OS.get_process_id()
	Settings.reread()
	C26Bundled.import_if_needed()
	var ids := C26Pack.installed().keys()
	ids.sort()
	var pack := C26Pack.load_pack(ids[0]) if not ids.is_empty() else {}
	var squads := C26Squads.load_squads(String(pack.get("id", ""))) if not pack.is_empty() else {}
	if squads.size() < 40:
		print("TRAINING: no 2026/27 pack")
		quit()
		return
	var club: String = pack.teams.filter(func(t): return t.name == "Kent White")[0].id
	var years := 0
	var number := 5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("years="):
			years = int(a.substr(6))
		elif a.begins_with("seed="):
			number = int(a.substr(5))
		elif a == "off":
			Settings.set_value("teams", "training", false)
	if years > 0:
		var c := C26Career.start(pack, club, number, squads)
		print("start  ", _levels(c))
		for y in years:
			c.simulate_season()
			c.next_season()
			print("%d  %s" % [c.year, _levels(c)])
	else:
		_checks(pack, club, squads)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.PATH = real
	Settings.reread()
	if years == 0:
		print("TRAINING: %d checks, %d failures" % [checks, failures])
	quit()


func _checks(pack: Dictionary, club: String, squads: Dictionary) -> void:
	# A rise: the points it says, mostly in two skills, never pace.
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var right := true
	var gap := 0.0
	var seen := {}
	for n in 400:
		var pos := n % 4
		var p := {"name": "A.YOUNG", "position": pos, "born": C26Market.SEASON_YEAR - 19, "overall": 60, "skills": [120, 120, 120, 120, 120, 120, 120, 120]}
		var d := 1 + n % 3
		var at := C26Training.improve(p, d, false, r)
		var ups := range(8).map(func(k): return int(p.skills[k]) - 120)
		right = right and PlayerRating.of_dict(p) == 60 + d and at.size() == (1 if pos == 0 else 2) and ups.min() >= 0 and at.all(func(k): return ups[k] == ups.max() or ups[k] > 0) and (pos == 0 or not at.has(0))
		gap += PlayerRating.exact(p.skills, pos) - PlayerRating.exact([120, 120, 120, 120, 120, 120, 120, 120], pos) - d
		for k in at:
			seen[k] = true
	check(right and seen.size() == 7, "improving: the points it says, in one or two skills that matter to him, never pace")
	check(absf(gap / 400.0) < 0.25, "and his skills are worth about as much more (%.2f off)" % (gap / 400.0))

	# January: a regular young player who plays well gains, one who doesn't play doesn't; then it comes off his summer.
	var c := C26Career.start(pack, club, 5, squads)
	var own: Array = C26Market._own(c, club).players
	c.season.s.pstats = {}
	for p in own:
		p.born = C26Market.SEASON_YEAR - 19
		if int(p.shirt) <= 11:
			c.season.s.pstats["%s|%s" % [club, p.name]] = {"a": 20, "g": 0, "r": 1400, "l": [70, 70, 70, 70, 70]}
	var was := {}
	for p in own:
		was[p.name] = PlayerRating.of_dict(p)
	C26Training.january(c)
	var up := own.filter(func(p): return PlayerRating.of_dict(p) > was[p.name])
	check(not up.is_empty() and up.size() == c.training.players.size() and up.all(func(p): return int(p.shirt) <= 11 and PlayerRating.of_dict(p) == was[p.name] + 1 and int(p.gained) == 1), "January: %d young regulars a point better, nobody who sits out" % up.size())
	c.season.s.day = int(C26Market.WINDOWS[1][0])
	check(C26View.summer_lines(c).any(func(t): return String(t).begins_with("IMPROVED: ") and String(t).ends_with(")")), "the news says so, and at what (%s)" % C26View.summer_lines(c)[0])
	check(C26Training.less_gained({"gained": 1}, 3) == 2 and C26Training.less_gained({"gained": 1}, 0) == 0 and C26Training.less_gained({"gained": 1}, -2) == -2 and C26Training.less_gained({}, 3) == 3, "it comes off his summer's rise")
	var poor := C26Career.start(pack, club, 5, squads)
	for p in C26Market._own(poor, club).players:
		p.born = C26Market.SEASON_YEAR - 19
		poor.season.s.pstats = poor.season.s.get("pstats", {})
		poor.season.s.pstats["%s|%s" % [club, p.name]] = {"a": 20, "g": 0, "r": 1100}
	C26Training.january(poor)
	check(poor.training.players.is_empty(), "nobody who plays badly")

	# Not playing costs less.
	var lost := []
	for on in [false, true]:
		Settings.set_value("teams", "training", on)
		r.seed = 1
		var sum := 0
		for n in 1000:
			sum += C26Ages.change({"name": "MID", "position": 2, "overall": 70}, 27, false, 70.0, r, true)
		lost.append(sum / 1000.0)
	check(lost[1] > lost[0] + 0.3 and lost[1] < 0.0, "without games: %.2f a summer, %.2f before" % [lost[1], lost[0]])

	# The report.
	c = C26Career.start(pack, club, 5, squads)
	own = C26Market._own(c, club).players
	var sq := C26Market.best_eleven(C26Market.squad(c, club), {})
	c.squads[club] = sq
	own = sq.players
	check(C26Training.changes(c).is_empty(), "the best eleven: no changes to make")
	var sub: Dictionary = own.filter(func(p): return int(p.shirt) > 11 and int(p.position) == 2)[0]
	var high: int = own.filter(func(p): return int(p.shirt) <= 11 and int(p.position) == 2).map(func(p): return PlayerRating.of_dict(p)).max()
	C26Ages.shift(sub, high + 3 - PlayerRating.of_dict(sub))
	c.summer = {"season": c.season.s.label, "better": [[sub.name, high, high + 3, [4, 5]]]}
	var list := C26Training.changes(c)
	check(list.size() >= 1 and own[list[0].on] == sub and String(list[0].why).contains("IMPROVED (PASSING, SHOOTING)"), "he'd start the one who improved (%s)" % [list])
	check(C26Training.report(c).any(func(x): return String(x.text).begins_with("PUT IN %s" % sub.name)), "and the report says so")
	c.injuries[club] = {String(sub.name): 3}
	check(C26Training.changes(c).all(func(x): return own[x.on] != sub), "but not while he's injured")
	c.injuries = {}
	var shirt := int(own[list[0].off].shirt)
	C26Training.agree(c)
	var shirts := own.map(func(p): return int(p.shirt)).filter(func(s): return s >= 1 and s <= 11)
	shirts.sort()
	check(int(sub.shirt) == shirt and shirts == range(1, 12) and C26Training.changes(c).is_empty(), "PUT THEM IN: he takes the shirt, eleven still start, nothing more to change")
	c.season.s.day = 1
	check(not C26Training.due(c), "no report in the first month")
	while C26Stats.month_of(c, int(c.season.s.day)) == 0:
		c.season.s.day = int(c.season.s.day) + 1
	check(C26Training.due(c), "one from September")
	C26Training.seen(c)
	check(not C26Training.due(c), "read: not again that month")
	var back := C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(back.training == c.training and not C26Training.due(back), "saved and loaded")
	Settings.set_value("match", "assistant", false)
	check(not C26Training.due(c), "Assistant off: no report")
	Settings.set_value("match", "assistant", true)

	# Off: as it was.
	Settings.set_value("teams", "training", false)
	c = C26Career.start(pack, club, 5, squads)
	var before := JSON.stringify(c.squads)
	C26Training.january(c)
	check(JSON.stringify(c.squads) == before and C26Training.softer() == 1.0, "Players train OFF: nothing in January, the losses as before")
	Settings.set_value("teams", "training", true)
