extends SceneTree
## The bookmakers' predictions (C26Tips) and the board's words for the place they expect (C26Board.wish); 30 Dec.
## godot --headless --path game --script res://tests/tips_probe.gd

const SEASONS := 300
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("ok    " if ok else "FAIL  ") + what)


func _init() -> void:
	Settings.PATH = "user://tips_test_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))   # left by a run that was stopped
	Settings.reread()
	var ids := C26Pack.installed().keys()
	ids.sort()
	if ids.is_empty():
		print("TIPS: no 2026/27 pack imported, skipped")
		quit()
		return
	var pack := C26Pack.load_pack(ids[0])
	var squads := C26Squads.load_squads(ids[0])
	var club := ""
	for t in pack.teams:
		if String(t.name) == "Essex Blue":
			club = t.id
	var c := C26Career.start(pack, club, 5, squads)
	var before := [c.rng.state, hash(c.season.s), hash(c.strength)]
	check(C26Tips.unseen(c), "a new career has predictions to show")
	for di in c.season.s.divisions.size():
		var d: Dictionary = c.season.s.divisions[di]
		var tips := C26Tips.league(c, di)
		var sum := func(k: String) -> float: return tips.reduce(func(a, t): return a + t[k], 0.0)
		var up: float = d.up.size() + (1 if not d.stages.is_empty() and int(d.playoff_winners) > 0 else 0)
		check(tips.size() == d.teams.size() and absf(sum.call("win") - 1.0) < 0.001 and absf(sum.call("up") - up) < 0.001 and absf(sum.call("down") - d.down.size()) < 0.001,
			"%s: one winner, %d up, %d down" % [d.name, up, d.down.size()])
		var rows := C26Tips.league_rows(c, di)
		check(rows[0].has("heading") and rows.filter(func(r): return not r.has("heading")).size() == d.teams.size(), "%s: every club under a heading" % d.name)
	for id in C26Tips.cups(c):
		var tips := C26Tips.cup(c, id)
		check(absf(tips.reduce(func(a, t): return a + t.win, 0.0) - 1.0) < 0.001 and tips[0].win < 0.6, "%s: one winner, no certainty (%s %s)" % [id, c.name_of(tips[0].id), C26Tips.odds(tips[0].win)])
	check(before == [c.rng.state, hash(c.season.s), hash(c.strength)], "looking changes nothing in the career")
	_against_seasons(c, c.division_index())
	_one_match(c)
	# The board and the bookmakers agree, and the board say what the place means.
	for di in c.season.s.divisions.size():
		var d: Dictionary = c.season.s.divisions[di]
		var tips := C26Tips.league(c, di)
		for i in tips.size():
			var b := C26Career.new()
			b.season = c.season
			b.strength = c.strength
			b.club = tips[i].id
			var words := C26Board.wish(b)
			var place := C26Board.expected(b)
			if place > i + 1 or absf(tips[place - 1].strength - tips[i].strength) > 0.011:   # level clubs share the best of their places
				check(false, "%s %s: tipped %d, the board expect %d" % [d.name, tips[i].id, i + 1, place])
			var last_safe: int = int(d.down.min()) - 1
			if (place in d.up) != words.contains("PROMOTION") or (place in d.playoff) != words.contains("PLAY-OFFS") or (place > last_safe) != words.contains("FEAR"):
				check(false, "%s, %d: %s" % [d.name, place, words])
	check(C26Board.wish(c).contains("OF 24") and C26Board.wish(c).contains("STAY UP"), "Colchester's board: %s" % C26Board.wish(c))
	print("  ", C26Tips.yours(c))
	# Kept as the season began, through a save, transfers and a season; new ones for the next.
	var di := c.division_index()
	var first := C26Tips.league(c, di)
	c.tips.seen = true
	c.strength[club] = 500.0
	var back := C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(C26Tips.league(back, di) == first and not C26Tips.unseen(back), "the same after a save, whatever has happened to the clubs since, and shown once")
	c.strength[club] = int(c.tips.strength[club]) / 100.0
	c.simulate_season()
	check(C26Tips.league_rows(c, di).filter(func(r): return not r.has("heading")).all(func(r): return r.now >= 1), "beside the places at the end")
	c.next_season()
	check(C26Tips.unseen(c) and String(c.tips.season) == "2027/28", "new ones for the next season")
	# A career saved before this.
	var old: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	old.erase("tips")
	var was := C26Career.from_dict(old)
	check(not C26Tips.unseen(was) and C26Tips.league(was, 0).size() == 20 and String(was.tips.season) == "2027/28", "an older career has them when asked")
	check(C26Tips.odds(0.0) == "-" and C26Tips.odds(1.0) == "1/10" and C26Tips.odds(0.46) == "EVENS" and C26Tips.odds(0.185) == "4/1", "odds: %s" % [[0.0, 1.0, 0.46, 0.185].map(C26Tips.odds)])
	# Another country's career.
	var sco := C26World.pack_for("Germany")
	var g := C26Career.start(sco, String(sco.teams[0].id), 5)
	check(g.season.s.divisions.size() > 1 and range(g.season.s.divisions.size()).all(func(k): return not C26Tips.league_rows(g, k).is_empty()) and C26Tips.cups(g).size() >= 1, "Germany's: %s" % C26Tips.yours(g))
	print("TIPS: %d checks, %d failures" % [checks, failures])
	quit()


## The predicted score and odds of one match (the owner, 2 Jan 2027), against the career's quick results.
func _one_match(c: C26Career) -> void:
	var before := [c.rng.state, hash(c.season.s), hash(c.strength)]
	var teams: Array = c.season.s.divisions[0].teams.duplicate()
	teams.sort_custom(func(a, b): return float(c.strength[a]) > float(c.strength[b]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var power := c.match_strength()
	for pair in [[teams[0], teams[-1]], [teams[-1], teams[0]], [teams[9], teams[10]]]:
		var t := C26Tips.career_match(c, pair[0], pair[1], false)
		check(absf(t.home + t.draw + t.away - 1.0) < 0.001, "%s v %s: %d-%d, %s, %s, %s" % [c.name_of(pair[0]), c.name_of(pair[1]), t.hg, t.ag, C26Tips.odds(t.home), C26Tips.odds(t.draw), C26Tips.odds(t.away)])
		var got := [0, 0, 0]
		for n in 4000:
			var q := C26Season.quick(float(power[pair[0]]), float(power[pair[1]]), rng, "", false)
			got[0 if q.hg > q.ag else 1 if q.hg == q.ag else 2] += 1
		var off := maxf(absf(got[0] / 4000.0 - t.home), maxf(absf(got[1] / 4000.0 - t.draw), absf(got[2] / 4000.0 - t.away)))
		check(off < 0.04, "the odds are those of 4,000 such matches, the furthest off by %.1f in 100" % (off * 100.0))
	var best := C26Tips.career_match(c, teams[0], teams[-1], false)
	check(best.hg > best.ag and best.home > best.away, "the best at home to the worst are tipped to win")
	check(C26Tips.career_match(c, teams[0], teams[-1], true).home < best.home, "less so at a neutral ground")
	check(before == [c.rng.state, hash(c.season.s), hash(c.strength)], "and it changes nothing in the career")


## The odds against seasons really played with the career's quick results.
func _against_seasons(c: C26Career, di: int) -> void:
	var d: Dictionary = c.season.s.divisions[di]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var won := {}
	var down := {}
	for n in SEASONS:
		var pts := {}
		for h in d.teams:
			for a in d.teams:
				if h != a:
					var q := C26Season.quick(float(c.strength[h]), float(c.strength[a]), rng, "", false)
					pts[h] = pts.get(h, 0.0) + (3 if q.hg > q.ag else 1 if q.hg == q.ag else 0) + (q.hg - q.ag) * 0.001
					pts[a] = pts.get(a, 0.0) + (3 if q.ag > q.hg else 1 if q.hg == q.ag else 0) + (q.ag - q.hg) * 0.001
		var order := pts.keys()
		order.sort_custom(func(x, y): return pts[x] > pts[y])
		won[order[0]] = won.get(order[0], 0) + 1
		for p in d.down:
			down[order[int(p) - 1]] = down.get(order[int(p) - 1], 0) + 1
	var worst := 0.0
	for t in C26Tips.league(c, di):
		worst = maxf(worst, maxf(absf(t.win - won.get(t.id, 0) / float(SEASONS)), absf(t.down - down.get(t.id, 0) / float(SEASONS))))
	check(worst < 0.12, "%s: the odds are those of %d seasons played, the furthest off by %d in 100" % [d.name, SEASONS, roundi(worst * 100)])
