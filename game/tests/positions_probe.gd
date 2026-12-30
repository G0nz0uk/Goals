extends SceneTree
## Match ratings by position (the owner, 21 Dec: "I'm only worried goal scorers will always be the highest"): real
## matches between clubs of the 2026/27 career (MatchRunner), then a line a position: mean, spread, how often the
## match's best, passes, tackles. Several can run at once, each with its own first match.
##   godot --headless --path game --script res://tests/positions_probe.gd -- <first> <matches> [length] [division]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var first := int(a[0]) if a.size() > 0 else 0
	var n := int(a[1]) if a.size() > 1 else 2
	var length := int(a[2]) if a.size() > 2 else 1
	var packs := C26Pack.installed()
	if packs.is_empty():
		print("POSITIONS: no career pack installed, skipped")
		quit()
		return
	var c := C26Career.start(C26Pack.load_pack(packs.keys()[0]), "", 7)
	var squads := C26Market.all_squads(c)
	var teams: Array = c.season.s.divisions[int(a[3]) if a.size() > 3 else 0].teams
	for k in range(first, first + n):
		var r := RandomNumberGenerator.new()
		r.seed = 1000 + k
		var home: String = teams[r.randi() % teams.size()]
		var away: String = teams[r.randi() % teams.size()]
		if home == away:
			continue
		OriginalAssets.select_teams("c26:" + home, "c26:" + away)
		OriginalAssets.match_team = [C26Squads.team_for(home, c.name_of(home), squads), C26Squads.team_for(away, c.name_of(away), squads)]
		var m := MatchRunner.play(500 + k, length, 0, [0, 0], 1, Callable(), [], Callable(), true)
		print("MATCH %s %d-%d %s goals %d assists %d" % [home, m.score[0], m.score[1], away, m.goals.size(), m.ratings.reduce(func(t, x): return t + int(x.get("assists", 0)), 0)])
		for x in m.ratings:
			print("R %d %.1f %d %d %d %d %d %d %d %d" % [int(x.position), float(x.rating), int(x.goals), int(x.get("assists", 0)), int(x.passes_ok), int(x.passes), int(x.won), int(x.lost), int(x.saves), int(bool(x.motm))])
	quit()
