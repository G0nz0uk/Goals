extends SceneTree
## The Non-League Premier, North and South in a new career (C26Pyramid, 20 Dec): the divisions and the moves between them,
## the English Cup with them in it, money and fees, your own club, saving, and a career with the option off as before.
##   godot --headless --path game --script res://tests/pyramid_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


func _init() -> void:
	Settings.PATH = "user://pyramid_test_settings.cfg"   # never the player's own
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	C26Career.DIR = "user://pyramid_test"
	if not "england-2026-27" in C26Pack.installed().keys():
		print("PYRAMID: skipped, no English pack here")
		quit()
		return
	var plain := C26Pack.load_pack("england-2026-27")
	var pack := C26Pyramid.pack(plain)
	check(not plain.has("pyramid") and plain.divisions.size() + 2 == pack.divisions.size() and C26Pyramid.pack(pack) == pack, "the pack itself isn't changed, and only once")
	for t in pack.teams:
		check(C26Pyramid._lat.has(t.name) or C26Pyramid.latitude(t.name) != 52.5 or int(t.tier) < 5, "%s: where it is" % t.name)
	var club: String = pack.teams.filter(func(t): return t.name == "Creston")[0].id
	var c := C26Career.start(plain, club, 6, C26Squads.load_squads("england-2026-27"))
	var sizes := [20, 24, 24, 24, 24, 24, 24]
	check(c.season.s.divisions.map(func(d): return d.teams.size()) == sizes, "seven divisions")
	check(c.season.s.divisions.map(func(d): return int(d.tier)) == [1, 2, 3, 4, 5, 6, 6], "North and South on one level")
	check(c.season.s.feeder.is_empty() and c.season.s.minnows.size() == 8, "nobody in a pool; eight cup clubs from lower still")
	var level := func(di: int) -> float:
		var x := 0.0
		for id in c.season.s.divisions[di].teams:
			x += C26Moves.eleven_average(C26Market.squad(c, id)) / c.season.s.divisions[di].teams.size()
		return x
	check(level.call(3) > level.call(4) + 2.0 and level.call(4) > level.call(5) + 5.0 and absf(level.call(5) - level.call(6)) < 2.0, "each division weaker than the one above")
	check(c.budget >= 20000 and c.budget <= 100000 and C26Money.bill(c, club) < 5000, "small money: %d, wages %d a week" % [c.budget, C26Money.bill(c, club)])
	# Grounds: a village one for a club whose own isn't known, the same on your Stadium page and in the match; a proper one once up.
	var w := C26Career.start(plain, pack.teams.filter(func(t): return Stadiums.capacity(String(t.name)) == 0)[0].id, 6, C26Squads.load_squads("england-2026-27"))
	var ground := func() -> int: return Stadiums.seats_of(C26Squads.team_for(w.club, w.name_of(w.club), C26Market.all_squads(w)))
	C26Pyramid.grounds(w)
	check(C26Stadium.base(w) == ground.call() and ground.call() <= 2400, "a village ground: %d, %d" % [C26Stadium.base(w), ground.call()])
	var base := C26Stadium.base(w)
	w.stadium["extra"] = 1000
	C26Pyramid.grounds(w)
	check(C26Stadium.base(w) == base and ground.call() == base and C26Stadium.capacity(w) == base + 1000, "a stand of your own on it")
	w.stadium["extra"] = 0
	C26Pyramid._grow(w, w.club, 3)
	C26Pyramid.grounds(w)
	check(C26Stadium.base(w) == 5000 and ground.call() == 5000, "5,000 seats in Fourth Division: %d, %d" % [C26Stadium.base(w), ground.call()])
	C26Pyramid._grow(w, w.club, 2)
	C26Pyramid._grow(w, w.club, 3)
	check(C26Stadium.base(w) == 7000, "more in Third Division, and kept")
	var rounds: Array = c.season.s.cups.FA.rounds
	check(rounds[0].name == "Qualifying 3" and rounds[0].entrants.size() == 32 and rounds[1].name == "Qualifying 4" and rounds[1].entrants.size() == 48
		and rounds[2].size == 80 and rounds[2].entrants.size() == 48 and rounds.all(func(r): return r.get("byes", []).is_empty()), "the English Cup: 32 play the third qualifying round, 64 the fourth, 80 the first, no byes")
	var pages := []
	for year in 3:
		var before: Array = c.season.s.divisions.map(func(d): return d.teams.duplicate())
		# Nobody down here pays a fee.
		c.simulate_season()
		for t in c.transfers:
			if String(t.season) == String(c.season.s.label) and int(t.fee) > 0:
				check(t.to == club or C26Abroad.has(c, t.to) or not C26Pyramid.amateur(c, t.to), "%s joined %s for nothing" % [t.player, c.name_of(t.to)])
		check(c.season.s.playoffs.size() == 6 and c.season.s.playoffs.values().all(func(p): return p.winner != ""), "play-offs in all but the First Division")
		var old := c.season
		var tables: Array = range(7).map(func(i): return old.table(i).map(func(r): return r.team))
		var e := c.next_season()
		check(e.errors.is_empty(), "the moves add up: %s" % [e.errors])
		var now: Array = c.season.s.divisions.map(func(d): return d.teams)
		check(now.map(func(x): return x.size()) == sizes, "as many clubs in each")
		var seen := {}
		for x in now:
			for id in x:
				seen[id] = true
				check(not C26Market.squad(c, id).get("players", []).is_empty() and c.strength.has(id) and c.sponsors.has(id), "%s: a squad, a strength and sponsors" % c.name_of(id))
		check(seen.size() == 164, "no club twice")
		check(tables[4][0] in now[3] and e.divisions[4].playoff_winner in now[3], "the Non-League Premier's two go up to Fourth Division")
		check(tables[3].slice(22).all(func(id): return id in now[4]), "Fourth Division's two come down")
		for side in [5, 6]:
			check(e.divisions[side].promoted.size() == 2 and e.divisions[side].promoted.all(func(id): return id in now[4]), "two up from the %s" % old.s.divisions[side].name)
		check(tables[4].slice(20).all(func(id): return id in now[5] or id in now[6]), "the Non-League Premier's four go down to North or South")
		var low := INF
		var high := -INF
		for id in now[5]:
			low = minf(low, C26Pyramid.latitude(c.club_name(id)))
		for id in now[6]:
			high = maxf(high, C26Pyramid.latitude(c.club_name(id)))
		check(low > high - 2.0 * C26Pyramid.STAY - 0.01, "the North is north of the South (%.1f, %.1f)" % [low, high])
		check(c.division_index() >= 0, "your club is always in a division")
		check(c.season.s.minnows.all(func(id): return not seen.has(id)), "the cup's eight play in no division")
		# Saved and loaded the same.
		c.save("p")
		var again := C26Career.load_slot("p")
		check(JSON.stringify(JSON.parse_string(JSON.stringify(again.to_dict()))) == JSON.stringify(JSON.parse_string(JSON.stringify(c.to_dict()))), "the same after saving and loading")
		c = again
		var lines: Array = now.slice(3).map(func(x): return "%.1f" % (x.reduce(func(a, id): return a + C26Moves.eleven_average(C26Market.squad(c, id)), 0.0) / x.size()))
		print("  %s: up to Fourth Division %s; new in the North and South %d; levels %s" % [e.season, ", ".join(e.divisions[4].promoted.map(func(id): return c.name_of(id))),
			(now[5] + now[6]).filter(func(id): return not id in before[5] + before[6] + before[4]).size(), " ".join(lines)])
	# Last in the North and not out: there is nowhere below to play.
	for di in [5, 6]:
		if club in c.season.s.divisions[di].teams:
			for r in c.season.s.divisions[di].rounds:
				for m in r.matches:
					m.played = true
					m.hg = 0 if m.home == club else (3 if m.away == club else 1)
					m.ag = 0 if m.away == club else (3 if m.home == club else 1)
			c.simulate_season()
			var e := c.next_season()
			check(int(e.club.position) == 24 and String(e.club.outcome) == "" and c.division_index() >= 5 and e.errors.is_empty(), "last, and let off")
			break
	# A cup run pays.
	var c2 := C26Career.start(plain, club, 8, C26Squads.load_squads("england-2026-27"))
	var had := c2.budget
	var tie := {"a": club, "b": c2.season.s.divisions[3].teams[0], "winner": club, "neutral": false}
	C26Pyramid.tie_over(c2, "FA", 2, tie)
	check(c2.budget == had + 45000 + 5600 and int(c2.wages.cups) == 50600, "a first-round win at home: the prize and a share of the gate (%d)" % (c2.budget - had))
	tie = {"a": c2.season.s.divisions[0].teams[0], "b": club, "winner": c2.season.s.divisions[0].teams[0], "neutral": false}
	C26Pyramid.tie_over(c2, "FA", 4, tie)
	check(c2.budget == had + 50600 + 252000, "a third-round defeat at a big club pays too")
	# Off: the old career, the Non-League Premier a pool.
	Settings.set_value("teams", "non_league", false)
	var o := C26Career.start(plain, plain.teams.filter(func(t): return t.name == "Sussex Red")[0].id, 5, C26Squads.load_squads("england-2026-27"))
	check(o.season.s.divisions.size() == 4 and o.season.s.feeder.size() == 24 and not C26Pyramid.has(o), "off: four divisions and the pool")
	o.simulate_season()
	check(o.next_season().errors.is_empty() and o.season.s.feeder.size() == 24, "and its moves")
	Settings.set_value("teams", "non_league", true)
	var kept := C26Career.from_dict(JSON.parse_string(JSON.stringify(o.to_dict())))
	kept.simulate_season()
	kept.next_season()
	check(kept.season.s.divisions.size() == 4 and kept.season.s.feeder.size() == 24, "a career begun without them stays without them")
	print("PYRAMID: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
