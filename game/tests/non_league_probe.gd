extends SceneTree
## The English Cup's clubs from tiers 6 and 7 (C26NonLeague, 19 Dec): the list, a career's eight a season, their squads,
## grounds and results, and that nothing else in the career has them.
##   godot --headless --path game --script res://tests/non_league_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


func _init() -> void:
	Settings.PATH = "user://non_league_test_settings.cfg"   # never the player's own
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	var all := C26NonLeague.all()
	var ids := {}
	for x in all:
		ids[C26NonLeague.id_of(x[0])] = true
	check(all.size() == 136 and ids.size() == 136 and all.filter(func(x): return x[1] == 6).size() == 48, "48 clubs of tier 6 and 88 of tier 7, no two alike")
	var pids := C26Pack.installed().keys()
	if not "england-2026-27" in pids:
		print("  no English pack here: the career part is skipped")
		_end()
		return
	var pack := C26Pack.load_pack("england-2026-27")
	Settings.set_value("teams", "non_league", false)   # the Non-League Premier as a pool; with it played: pyramid_probe.gd
	for t in pack.teams:
		check(not ids.has("nl_" + String(t.id)), "%s isn't in the list too" % t.name)
	var c := C26Career.start(pack, pack.teams.filter(func(t): return t.name == "Sussex Red")[0].id, 5, C26Squads.load_squads("england-2026-27"))
	var seasons := []
	for year in 3:
		var eight: Array = c.season.s.minnows
		seasons.append(eight)
		check(eight.size() == 8, "eight this season")
		var first: Dictionary = c.season.s.cups.FA.rounds[0]
		check(first.byes.is_empty() and first.entrants.size() == 80 and eight.all(func(id): return id in first.entrants), "the first round is full: 80 clubs, no byes")
		Stadiums.non_league = c.non_league()
		var squads := C26Market.all_squads(c)
		var lines := []
		for id in eight:
			var t := C26Squads.team_for(id, c.name_of(id), squads)
			var overall := PlayerRating.team_overall(t)
			lines.append("%s %d" % [t.name, overall])
			check(t.players.size() == 21 and overall >= 35 and overall <= 50, "%s: a squad in the 40s (%d)" % [t.name, overall])
			check(Stadiums.is_village(t) and Stadiums.seats_of(t) <= 2400, "%s: a village ground" % t.name)
			check(not c.sponsors.has(id) and not id in C26Ages._clubs(c) and not id in c.season.s.feeder, "%s: in the cup only" % t.name)
			check(c.strength[id] < c.strength[c.season.s.divisions[-1].teams[0]] * 0.8, "%s: far weaker than Fourth Division" % t.name)
		print("  %s: %s" % [c.season.s.label, ", ".join(lines)])
		check(c.squads.keys().filter(func(id): return String(id).begins_with("nl_")).size() == 8, "only this season's squads are kept")
		# Saved and loaded the same.
		c = C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
		check(c.season.s.minnows == eight and c.non_league().size() == 32, "the same after saving and loading")
		c.simulate_season()
		var won := 0
		for r in c.season.s.cups.FA.rounds:
			for tie in r.ties:
				won += int(tie.winner in eight)
		print("    they won %d cup ties" % won)
		check(won <= 8, "giant-killings, not many (%d)" % won)
		c.next_season()
		check(c.season.s.divisions.all(func(d): return d.teams.all(func(id): return not String(id).begins_with("nl_"))), "none promoted")
	check(seasons[0] != seasons[1] and seasons[1] != seasons[2], "others each season")
	_end()


func _end() -> void:
	print("NON-LEAGUE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
