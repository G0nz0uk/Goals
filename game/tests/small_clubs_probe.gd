extends SceneTree
## Other countries' cups filled with small clubs (C26NonLeague, 19 Dec): two seasons in each of the seven countries.
##   godot --headless --path game --script res://tests/small_clubs_probe.gd [-- Spain Wales ...]
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


func _init() -> void:
	Settings.PATH = "user://small_clubs_test_settings.cfg"   # never the player's own
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	Settings.set_value("teams", "non_league", false)   # on, the five countries' play in divisions (C26Lower, lower_probe.gd)
	if C26World.countries().is_empty():
		print("SMALL CLUBS: skipped (no world file imported)")
		quit()
		return
	var asked := OS.get_cmdline_user_args()
	for country in ["France", "Spain", "Germany", "Netherlands", "Scotland", "Wales", "Italy"]:
		if asked.is_empty() or country in asked:
			_country(country)
	if asked.is_empty():
		var none := C26Career.start(C26World.pack_for("Portugal"), C26World.pack_for("Portugal").teams[0].id, 3)
		check(none.season.s.minnows.is_empty(), "Portugal has no list, so byes as before")
	print("SMALL CLUBS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _country(country: String) -> void:
	var pack := C26World.pack_for(country)
	var t0 := Time.get_ticks_msec()
	var c := C26Career.start(pack, pack.teams[0].id, 7)
	var ms := Time.get_ticks_msec() - t0
	var before := []
	for year in 2:
		var small: Array = c.season.s.minnows
		var first: Dictionary = c.season.s.cups.CUP.rounds[0]
		check(small.size() >= 8 and first.byes.is_empty() and first.entrants.size() == (1 << c.season.s.cups.CUP.rounds.size()), "%s: the first round full, no byes (%d small of %d)" % [country, small.size(), first.entrants.size()])
		check(small != before, "%s: others each season" % country)
		before = small
		Stadiums.non_league = c.non_league()
		var squads := C26Market.all_squads(c)
		var ratings := []
		var villages := 0
		var weakest := 99
		for id in c.season.s.divisions[-1].teams:
			weakest = mini(weakest, PlayerRating.team_overall(C26Squads.team_for(id, c.name_of(id), squads)))
		for id in small:
			var t := C26Squads.team_for(id, c.name_of(id), squads)
			ratings.append(PlayerRating.team_overall(t))
			villages += int(Stadiums.is_village(t))
			check(t.players.size() >= 14 and c.squads.has(id), "%s: %s has a squad" % [country, t.name])
			check(not c.sponsors.has(id) and not id in C26Ages._clubs(c), "%s: %s in the cup only" % [country, t.name])
		check(ratings.max() <= weakest + 4, "%s: small clubs no better than the divisions' (%d, weakest %d)" % [country, ratings.max(), weakest])
		if year == 0:
			var t := C26Squads.team_for(small[0], c.name_of(small[0]), squads)
			print("  %s: %d small clubs rated %d-%d (the lowest division from %d), %d village grounds, started in %d ms; %s: %s" % [country, small.size(), ratings.min(), ratings.max(), weakest, villages, ms, t.name, ", ".join(t.players.slice(0, 4).map(func(p): return p.name))])
		c = C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
		c.simulate_season()
		var won := 0
		var home := 0
		var mixed := 0
		for r in c.season.s.cups.CUP.rounds:
			for tie in r.ties:
				won += int(tie.winner in small)
				if (tie.a in small) != (tie.b in small):
					if bool(r.neutral):   # a final, or a semi-final of one match: nobody's at home (24 Dec: this counted them)
						print("    %s: %s v %s on neutral ground" % [r.name, c.name_of(tie.a), c.name_of(tie.b)])
						continue
					mixed += 1
					home += int(tie.a in small)
					if not tie.a in small and country in C26World.SMALL_HOSTS:
						print("    %s: %s at home to %s" % [r.name, c.name_of(tie.a), c.name_of(tie.b)])
		if country in C26World.SMALL_HOSTS:
			check(home == mixed, "%s: small clubs at home (%d of %d)" % [country, home, mixed])
		print("    %s: they won %d ties, %d of %d at home to bigger clubs; the cup: %s" % [c.season.s.label, won, home, mixed, c.name_of(C26Career._cup_winner(c.season.s.cups.CUP))])
		var entry := c.next_season()
		check(entry.errors.is_empty() and c.season.s.divisions.all(func(d): return d.teams.all(func(id): return not String(id).begins_with("nl_"))), "%s: none in the divisions" % country)
