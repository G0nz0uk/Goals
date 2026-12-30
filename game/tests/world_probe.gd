extends SceneTree
## Other countries' careers (C26World, owner 6 Dec): from the imported OpenSWOS world file (the
## player's own, user://packs/world2627.json; skipped when it isn't there). Spain, Scotland (four
## divisions of 10-12) and Italy (two divisions only): the packs' divisions, moves and cup; a
## season played out with quick results; promotion and relegation into the next season, the
## super cup drawn; the career saved and loaded back (in a test folder). Prints "WORLD: n checks,
## m failures".

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _init() -> void:
	if not FileAccess.file_exists(C26Teams.WORLD):
		print("WORLD: skipped (no world file imported)")
		quit(0)
		return
	var real_dir := C26Career.DIR
	C26Career.DIR = "user://world_probe"
	var names: Array = C26World.countries().map(func(c): return c.name)
	check(names.has("Spain") and names.has("Scotland") and not names.has("European Nations"),
		"countries from the world file, national teams left out (%d countries)" % names.size())
	var italy := C26World.pack_for("Italy")
	check(italy.divisions.size() == 2, "Italy: two divisions (the lower lists are regional groups)")
	var spain := C26World.pack_for("Spain")
	var d1: Dictionary = spain.divisions[0]
	var d2: Dictionary = spain.divisions[1]
	check(spain.divisions.size() == 2 and d1.clubs == 20 and d2.clubs == 22 and d1.down == [18, 19, 20] and d2.up == [1, 2, 3] and d2.down.is_empty(),
		"Spain: 20 and 22 clubs, three up and down, none down from the second (%s %s)" % [d1.down, d2.up])
	var squads := C26World.squads(spain.id)
	check(squads.size() == spain.teams.size() and squads.values().all(func(s): return (s.players as Array).size() >= 11),
		"a squad for every Spanish club (%d)" % squads.size())
	var madrid: Array = spain.teams.filter(func(t): return String(t.name).contains("Madrid White"))
	var c := C26Career.start(spain, madrid[0].id if not madrid.is_empty() else spain.teams[0].id, 1234)
	check(c.season.s.divisions.size() == 9 and c.season.s.cups.has("CUP") and String(c.season.s.cups.CUP.name) == "SPANISH CUP",
		"a Spanish career: two divisions, seven below them (C26Lower) and the Spanish Cup")
	check(c.budget > 0, "a budget from the squad (%s)" % C26Market.money(c.budget))
	var top: Array = c.season.s.divisions[0].teams.duplicate()
	top.sort_custom(func(a, b): return c.strength[a] > c.strength[b])
	check(top.slice(0, 3).any(func(id): return String(c.clubs[id].name).contains("Madrid") or String(c.clubs[id].name).contains("Catalonia Blue")),
		"the strongest clubs from the reference (%s)" % [top.slice(0, 3).map(func(id): return c.clubs[id].name)])
	# Suspensions (owner, 7 Dec): two yellows in a match, a red, miss the next match; a straight red,
	# the next three. Played in the career's results: a match with both, then the bans count down.
	var bans := C26Career.sent_off_bans([[0, "A", 20, false], [0, "A", 60, true], [0, "B", 70, true], [0, "C", 80, false]])
	check(bans == {"A": 1, "B": 3}, "two yellows: one match; a straight red: three; a yellow alone: none (%s)" % [bans])
	var first: Dictionary = c.season.s.divisions[0].rounds[0].matches[0]
	var fm := first.duplicate()
	fm.kind = "league"
	fm.ref = [0, 0, 0]
	var xi_names: Array = C26Market.squad(c, fm.home).players.filter(func(p): return int(p.shirt) >= 1 and int(p.shirt) <= 11).map(func(p): return String(p.name))
	fm.cards = [[0, xi_names[5], 30, false], [0, xi_names[5], 70, true], [0, xi_names[6], 50, true]]
	c._on_result(fm, 1, 0)
	var banned_now: Dictionary = c.suspensions.get(fm.home, {}).duplicate()
	var out_xi: Array = C26Market.match_squad(c, fm.home).players.filter(func(p): return int(p.shirt) >= 1 and int(p.shirt) <= 11).map(func(p): return String(p.name))
	var fm2 := fm.duplicate()
	fm2.erase("cards")
	fm2.cards = []
	c._on_result(fm2, 0, 0)
	var after_one: Dictionary = c.suspensions.get(fm.home, {}).duplicate()
	check(banned_now == {xi_names[5]: 1, xi_names[6]: 3} and not out_xi.has(xi_names[5]) and not out_xi.has(xi_names[6]) and after_one == {xi_names[6]: 2},
		"in the career: both left out of the next match, then one ban served (%s, then %s)" % [banned_now, after_one])
	c.suspensions = {}
	c.simulate_season()
	var reds := 0
	for d in c.season.s.divisions:
		for rd in d.rounds:
			for mt in rd.matches:
				reds += (mt.get("cards", []) as Array).filter(func(e): return bool(e[3])).size()
	check(reds > 10, "made-up results have cards and sendings-off (%d reds)" % reds)
	check(c.season.finished(), "the season played out")
	var cup_winner := C26Career._cup_winner(c.season.s.cups.CUP)
	check(cup_winner != "", "the cup won (%s)" % c.name_of(cup_winner))
	var down: Array = c.season.table(0).slice(17).map(func(r): return r.team)
	var up: Array = c.season.table(1).slice(0, 3).map(func(r): return r.team)
	var entry := c.next_season()
	check(entry.errors.is_empty() and up.all(func(id): return id in c.season.s.divisions[0].teams) and down.all(func(id): return id in c.season.s.divisions[1].teams),
		"promotion and relegation: %s up, %s down" % [up.map(func(id): return c.name_of(id)), down.map(func(id): return c.name_of(id))])
	check(c.season.s.cups.has("CS") and c.season.s.cups.CS.rounds[0].entrants.size() == 2, "the second season's super cup")
	c.save("probe")
	var back := C26Career.load_slot("probe")
	check(back != null and back.season.s.cups.has("CUP") and back.rules.get("shield_cup", "") == "CUP", "saved and loaded back")
	# Scotland: four small divisions, one up and down.
	var scot := C26World.pack_for("Scotland")
	var sc := C26Career.start(scot, scot.teams[0].id, 99)
	sc.simulate_season()
	var e2 := sc.next_season()
	check(String(sc.history[0].cups.get("CUP", "")) != "" and String(sc.history[0].cups.get("LC", "")) != "" and String(sc.season.s.cups.LC.name) == "SCOTTISH LEAGUE CUP",
		"the Scottish Cup (%s) and League Cup (%s) won" % [sc.name_of(sc.history[0].cups.get("CUP", "")), sc.name_of(sc.history[0].cups.get("LC", ""))])
	var bare := []
	for ctry in names:
		var pk := C26World.pack_for(ctry)
		if not pk.rules.cups.has("CUP") or pk.rules.calendar.league_matchdays != 46 or pk.rules.calendar.cup_rounds.CUP.values().max() != 47:
			bare.append(ctry)
	check(bare.is_empty(), "every country has its cup (%d countries; not: %s)" % [names.size(), bare])
	# Dates (owner, 18 Dec): in order, never two of one club's matches on a date, a week apart or less.
	for cc in [sc, back]:
		var by := {}
		for f in C26View.fixtures(cc):
			for cid in [f.home, f.away]:
				by.get_or_add(cid, []).append(C26Calendar.of(cc.season.s, int(f.day), String(f.cup)))
		var clash := 0
		for cid in by:
			for k in range(1, by[cid].size()):
				if Time.get_unix_time_from_datetime_dict(by[cid][k]) <= Time.get_unix_time_from_datetime_dict(by[cid][k - 1]):
					clash += 1
		check(clash == 0, "%s: every club's matches on different dates, in order (%d clashes)" % [cc.country(), clash])
	check(scot.divisions.size() == 4 and e2.errors.is_empty(), "Scotland: four divisions, a season and the next (%s)" % [e2.errors])
	# Pitches by the time of year (owner, 7 Dec): Scottish winters wet and muddy, Spanish summers dry.
	var count := func(career: C26Career, month: int) -> Dictionary:
		var day := 1
		while career.month_of(day) != month and day < 60:
			day += 1
		var out := {}
		for i in 200:
			var s2: String = career.pitch_for({"home": "h%d" % i, "away": "a%d" % i}, day)
			out[s2] = int(out.get(s2, 0)) + 1
		return out
	var scot_winter: Dictionary = count.call(sc, 1)
	var spain_august: Dictionary = count.call(back, 8)
	check(sc.country() == "Scotland" and int(scot_winter.get("wet", 0)) + int(scot_winter.get("muddy", 0)) > 100 and not spain_august.has("muddy") and int(spain_august.get("dry", 0)) > 50,
		"career pitches: Scotland in January %s, Spain in August %s" % [scot_winter, spain_august])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(C26Career.DIR.path_join("probe.json")))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(C26Career.DIR))
	C26Career.DIR = real_dir
	print("WORLD: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
