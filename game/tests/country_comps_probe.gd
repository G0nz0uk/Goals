extends SceneTree
## A country's own league and cup (28 Dec; CountryComps): divisions, a season's end with clubs going up and down, byes, round names,
## a winner, saving and loading, and the pools teams are drawn from at random.
##   godot --headless --path game --script res://tests/country_comps_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func specs_of(list: Array) -> Array:
	return list.map(func(t): return String(t.spec))


func _init() -> void:
	Settings.PATH = "user://probe_settings.cfg"
	var levels := [1, 2]
	var countries := CountryComps.countries()
	check(countries.size() > 20 and not countries.any(func(c): return c.country in ["National Teams", "1992 Teams"]), "the countries (%d)" % countries.size())
	for c in countries:
		var moves := CountryComps.exchange(c.country)
		if moves.size() != c.divisions.size() - 1:
			check(false, c.country + ": moves")
		for i in moves.size():
			var up := TeamCatalogue.specs(c.divisions[i].files).size()
			if moves[i] * 2 >= up:
				check(false, "%s: %d go down from %d" % [c.country, moves[i], up])
		for cup in CountryComps.cups(c.country):
			if TeamCatalogue.flag(c.country) == null:
				check(false, c.country + ": no flag")
	# England, from the top down to the Non-League Premier.
	var club := "c26_first_division.tms:North London Red"
	var l := CountryComps.league("England", 0, club, levels, 5)
	check(l.ladder.map(func(d): return d.teams.size()) == [20, 24, 24, 24, 24] and l.moves == [3, 3, 4, 2], "England's five divisions (%s)" % l.name)
	check(l.teams.size() == 20 and l.fixtures.size() == 380 and l.teams.filter(func(t): return t.human).size() == 1 and l.levels == levels, "the club's division, 380 matches")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	l.play_to(l.next_human(), rng)
	var first := l.next_human()
	l.record(first, 1, 0)
	l.finish_round(rng)
	check(l.table().all(func(r): return r.p == l.round_of(first) + 1), "the round is finished: everybody has played as many")
	check(l.zone(0) == "up" and l.zone(1) == "" and l.zone(17) == "down" and l.zone(16) == "", "the table's places")
	var t0 := Time.get_ticks_msec()
	l.play_to(-1, rng)
	print("      the season's quick results: %d ms" % (Time.get_ticks_msec() - t0))
	check(l.completed(), "the season is played")
	l.save("user://probe_league.json")
	print("      saved: %d KB" % (FileAccess.get_file_as_bytes("user://probe_league.json").size() / 1024))
	t0 = Time.get_ticks_msec()
	var back := League.load_from("user://probe_league.json")
	print("      loaded in %d ms" % (Time.get_ticks_msec() - t0))
	check(JSON.stringify(back.to_dict()) == JSON.stringify(League.from_dict(JSON.parse_string(JSON.stringify(l.to_dict()))).to_dict()) and back.moves == l.moves, "it loads back")
	t0 = Time.get_ticks_msec()
	var ends := CountryComps.final_tables(back)
	print("      the other divisions: %d ms" % (Time.get_ticks_msec() - t0))
	check(JSON.stringify(ends) == JSON.stringify(CountryComps.final_tables(back)), "the season's end is the same asked twice")
	var down: Array = specs_of(ends[0].order.slice(17))
	var up: Array = specs_of(ends[1].order.slice(0, 3))
	var before := {}
	for d in l.ladder:
		for t in d.teams:
			before[t.spec] = true
	CountryComps.next_season(back)
	var now := back.ladder.map(func(d): return specs_of(d.teams))
	check(up.all(func(s): return s in now[0]) and down.all(func(s): return s in now[1]) and not down.any(func(s): return s in now[0]), "three up (%s), three down (%s)" % [up, down])
	var after := {}
	for d in now:
		for s in d:
			after[s] = true
	check(now.map(func(d): return d.size()) == [20, 24, 24, 24, 24] and after.size() == before.size(), "no club lost or twice")
	check(back.season == 2 and not back.completed() and back.next_index() == 0 and back.honours.size() == 1, "season 2 begins")
	# A club that goes down plays in the division below.
	var weak := CountryComps.league("Germany", 0, "", levels, 9)
	var worst: String = weak.teams[0].spec
	for t in weak.teams:
		t.human = t.spec == worst
	for i in weak.fixtures.size():
		var f: Dictionary = weak.fixtures[i]
		weak.record(i, 0 if weak.teams[f.home].spec == worst else 2, 0 if weak.teams[f.away].spec == worst else 1)
	check(weak.place_of_human() == weak.teams.size(), "bottom of the table")
	CountryComps.next_season(weak)
	check(weak.division == 1 and weak.teams.any(func(t): return t.spec == worst and t.human) and weak.zone(0) == "up", "and down it goes: %s" % weak.name)
	for f in weak.fixtures.size():
		var x: Dictionary = weak.fixtures[f]
		weak.record(f, 3 if weak.teams[x.home].spec == worst else 0, 3 if weak.teams[x.away].spec == worst else 0)
	CountryComps.next_season(weak)
	check(weak.division == 0 and weak.season == 3, "and straight back up")
	# A second team stays below the top division, and the next club goes up instead.
	var pt := CountryComps.league("Portugal", 0, "", levels, 50)
	var ends2 := CountryComps.final_tables(pt)
	var b: Array = ends2[1].order.filter(func(t): return String(t.spec).ends_with(":Northern Dragons B"))
	check(b.size() == 1, "Northern Dragons B are in Portugal's second division")
	ends2[1].order.erase(b[0])
	ends2[1].order.push_front(b[0])
	var ups := CountryComps.going_up(ends2[1], 1)
	check(ups.size() == ends2[1].up and not b[0] in ups and ups[0] == ends2[1].order[1], "champions, but they stay down")
	pt.play_to(-1, rng)
	CountryComps.next_season(pt)
	check(not pt.ladder[0].teams.any(func(t): return String(t.spec).get_slice(":", 1) in C26Seconds.SIDES), "no second team in the top division")
	# One division only.
	var small := CountryComps.league("San Marino", 0, "", levels, 2)
	small.play_to(-1, rng)
	CountryComps.next_season(small)
	check(small.season == 2 and small.ladder.size() == 1, "a country with one division: %s, %d clubs, %d matches" % [small.name, small.teams.size(), small.fixtures.size()])
	# Cups.
	for want in [["England", "fa", 64, 0, "3RD ROUND"], ["England", "league", 92, 36, "1ST ROUND"], ["Germany", "cup", 56, 8, "1ST ROUND"]]:
		var spec: String = "c26_fourth_division.tms:" + Teams.original("c26_fourth_division.tms")[0].name if want[0] == "England" else ""
		var c := CountryComps.cup(want[0], want[1], spec, levels, 11)
		check(c.teams.size() == want[2] and c.byes == want[3] and c.rounds[0].name == want[4], "%s: %d clubs, %d byes, %s" % [c.name, c.teams.size(), c.byes, c.rounds[0].name])
		check(spec == "" or c.teams.filter(func(t): return t.human and t.spec == spec).size() == 1, "your club is in it")
	var names := []
	for c in countries:
		for cup in CountryComps.cups(c.country):
			var k := CountryComps.cup(c.country, cup.id, "", levels, 21)
			var guard := 0
			while not k.completed() and guard < 400:
				guard += 1
				var at := k.next_match()
				if at.is_empty():
					break
				var r := k.quick(at, rng)
				k.record(at, int(r.hg), int(r.ag), bool(r.et), r.pens, {}, r.ft)
				if guard == 5:
					k = Cup.from_dict(JSON.parse_string(JSON.stringify(k.to_dict())))
			var seen := {}
			for r in k.rounds:
				for t in r.ties:
					seen[t.a] = true
					seen[t.b] = true
			names.append("%s (%d): %s" % [k.name, k.teams.size(), ", ".join(k.rounds.map(func(r): return "%d" % r.ties.size()))])
			if not k.completed() or seen.size() != k.teams.size() or k.rounds[-1].name != "FINAL":
				check(false, "%s ends with a winner, every club having played" % k.name)
	check(names.size() >= countries.size(), "every country's cup has a winner")
	print("      ", "\n      ".join(names.filter(func(n): return not n.contains(" CUP (") or n.begins_with("FA") or n.begins_with("LEAGUE"))))
	# At random.
	var all := TeamCatalogue.countries(Teams.match_files())
	var english := TeamCatalogue.pool(all, "England")
	check(english.size() > 116 and english.all(func(s): return TeamCatalogue.home_of(s)[0] == "England") and TeamCatalogue.pool(all).size() > 5 * english.size() / 2, "a country's teams, and everybody's (%d of %d)" % [english.size(), TeamCatalogue.pool(all).size()])
	check(TeamCatalogue.home_of("c26_w_san_marino.tms:Marana")[0] == "San Marino" and Teams.find("c26_w_san_marino.tms:Marana") != null, "Marana are from San Marino")
	var lost := Teams.match_files().filter(func(f): return C26Teams.is_file(f[0]) and TeamCatalogue.home_of(String(f[0]) + ":x")[0] == "")
	check(lost.is_empty(), "every list has its country %s" % [lost])
	var bare := []
	for s in TeamCatalogue.pool(all):
		var h: String = TeamCatalogue.home_of(s)[0]
		if TeamCatalogue.flag(h) == null and not h in bare:
			bare.append(h)
	check(bare.is_empty(), "every team has a flag %s" % [bare])
	print("COUNTRY COMPS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
