extends SceneTree
## The African Finals in January and the players it takes from the clubs (C26Winter; 23 Dec).
## godot --headless --path game --script res://tests/winter_probe.gd

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("ok    " if ok else "FAIL  ") + what)


func _start(pack: Dictionary, club: String, squads: Dictionary, year: int) -> C26Career:
	var c := C26Career.start(pack, club, 5, squads)
	c.year = year
	c.season.s.year = year
	c.season.s.label = "%d/%02d" % [year, (year + 1) % 100]
	return c


## On to a match day, the club's own matches as quick results.
func _to(c: C26Career, day: int) -> void:
	var guard := 0
	while int(c.season.s.day) < day and guard < 500:
		guard += 1
		if not c.advance():
			var m := c.pending()
			if not m.is_empty():
				c.quick_player(m)


func _init() -> void:
	var real := Settings.PATH
	Settings.PATH = "user://winter_test_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	var ids := C26Pack.installed().keys()
	ids.sort()
	if ids.is_empty() or Tournament.nations().size() < 48:
		print("WINTER: no 2026/27 pack imported, skipped")
		quit()
		return
	var pack := C26Pack.load_pack(ids[0])
	var squads := C26Squads.load_squads(ids[0])
	var probe := _start(pack, "", squads, 2026)
	check(C26Winter.first_day(probe) == 0, "June 2027's stays in the summer")
	probe.season.s.year = 2028
	check(C26Winter.first_day(probe) == 0, "none in January 2029")
	probe.season.s.year = 2027
	var from := C26Winter.first_day(probe)
	check(from > 0 and int(C26Calendar.of(probe.season.s, from).month) == 1, "2028's begins on %s, match day %d" % [C26Calendar.text(probe.season.s, from), from])

	# A club with players who are called up.
	C26Winter._begin(probe, from)
	var most := ""
	for d in probe.season.s.divisions[0].teams:
		if most == "" or C26Winter._of(probe, d, from).size() > C26Winter._of(probe, most, from).size():
			most = d
	var c := _start(pack, most, squads, 2027)
	_to(c, from - C26Winter.NOTICE - 1)
	check(c.winter.is_empty(), "nobody picked yet")
	_to(c, from - 1)
	check(not c.winter.is_empty() and c.unavailable(c.club).keys().all(func(n): return c.why_out(c.club, n) != "AFRICAN FINALS"), "picked, but still here")
	print("      ", C26Winter.news(c))
	check(C26Winter.news(c).size() == 1, "the news says who is going")
	_to(c, from)
	c.advance()
	var gone := C26Winter.away(c, most)
	print("      %s: %s" % [c.name_of(most), gone])
	var everyone := 0
	for id in C26Winter.clubs(c):
		everyone += C26Winter.away(c, id).size()
	print("      %d players of %d clubs away" % [everyone, C26Winter.clubs(c).size()])
	check(gone.size() > 0, "%d of the club's players are away" % gone.size())
	var ok := true
	for id in C26Winter.clubs(c):
		for p in C26Market.match_squad(c, id).get("players", []):
			if int(p.shirt) >= 1 and int(p.shirt) <= 11 and C26Winter.away(c, id).has(String(p.name)):
				ok = false
				print("      still playing: ", id, " ", p.name)
	check(ok, "none of them in any club's eleven")
	check(gone.keys().all(func(n): return c.why_out(most, n) in ["AFRICAN FINALS"] or c.injured_for(most, n) > 0 or c.suspended_for(most, n) > 0), "the lists say why")
	var strength := c.match_strength()
	check(C26Winter.clubs(c).any(func(id): return float(strength.get(id, 0.0)) < float(c.strength.get(id, 0.0))), "their clubs are weaker for it")
	var again := C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(C26Winter.away(again, most) == gone, "the same after saving")
	# Sold while he's away: away from his new club.
	var name := String(gone.keys()[0])
	var other: String = again.season.s.divisions[0].teams.filter(func(id): return id != most)[0]
	var mine := C26Market._own(again, most)
	var p: Dictionary = mine.players.filter(func(q): return String(q.name) == name)[0]
	mine.players.erase(p)
	C26Market._own(again, other).players.append(p)
	check(C26Winter.away(again, other).has(name) and not C26Winter.away(again, most).has(name), "a player sold is away from his new club")
	check(not C26Summers.unseen(c), "the winner isn't given away early")
	var sizes := [gone.size()]
	for d in range(from + 1, from + 5):
		_to(c, d)
		c.advance()
		sizes.append(C26Winter.away(c, most).size())
	check(sizes[-1] == 0, "back as their countries go out: %s" % [sizes])
	check(C26Summers.unseen(c) and String(c.tournaments[-1].kind) == "africa", "then the results are shown: %s" % c.tournaments[-1].winner)
	var guard := 0
	while not c.season.finished() and guard < 300:
		guard += 1
		_to(c, int(c.season.s.day) + 1)
	c.next_season()
	var kinds := c.tournaments.map(func(t): return "%s %d" % [t.kind, int(t.year)])
	check(kinds == ["africa 2028", "qual 2028", "euro 2028"], "no second one in the summer: %s" % [kinds])
	check(c.winter.is_empty(), "over by the next season")
	# Off: in the summer as before.
	Settings.set_value("teams", "winter_africa", false)
	var off := _start(pack, most, squads, 2027)
	_to(off, from + 1)
	check(off.winter.is_empty() and C26Winter.clubs(off).is_empty(), "off: nobody is away")
	off.year = 2028
	C26Summers.play(off)
	check(off.tournaments.map(func(t): return t.kind) == ["qual", "euro", "africa"], "off: both in the summer: %s" % [off.tournaments.map(func(t): return t.kind)])
	# "Nations Series and qualifying" switched off after a season with it: nothing left over is played or used.
	var q := C26Qualifying.create(off, 2028, null, [])
	var left := Tournament.nations().slice(0, 24).map(func(n): return n.name)
	off.nations = {"year": 2026, "done": 5, "news": {}, "called": {}, "next": [], "field": [], "q": q.to_dict()}
	off.year = 2028
	check(C26Nations.finish(off).is_empty() and int(off.nations.year) == 2026, "switched off: the old qualifying isn't played on")
	off.nations = {"year": 2027, "done": 5, "news": {}, "called": {}, "next": [], "field": left}
	off.year = 2032
	off.tournaments = []
	C26Summers.play(off)
	var plain := C26Summers.play_one(off, "euro", 2032)
	var euro: Array = off.tournaments.filter(func(t): return t.kind == "euro")
	check(euro.size() == 1 and euro[0].rows == plain.entry.rows, "nor are Euro 2028's teams at Euro 2032")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.PATH = real
	Settings.reread()
	print("WINTER: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
