extends SceneTree
## How each tactic does against each of the original's four: the same two clubs of the 2026/27 career, computer
## against computer (MatchRunner), side 0's tactic and side 1's tactic in turn. For the assistant (scripts/match/assistant.gd).
##   godot --headless --path game --script res://tests/tactics_probe.gd -- <first> <matches> [length] [tactics, as 4,5,6,7,8; the original's four when left out]
## Prints "T own theirs goals_for goals_against fouls injuries" for each match.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var first := int(a[0]) if a.size() > 0 else 0
	var n := int(a[1]) if a.size() > 1 else 16
	var length := int(a[2]) if a.size() > 2 else 0
	var own: Array = Array(a[3].split(",")).map(func(s): return int(s)) if a.size() > 3 else [0, 1, 2, 3]
	var packs := C26Pack.installed()
	if packs.is_empty():
		print("TACTICS: no career pack installed, skipped")
		quit()
		return
	var c := C26Career.start(C26Pack.load_pack(packs.keys()[0]), "", 7)
	var squads := C26Market.all_squads(c)
	var teams: Array = c.season.s.divisions[0].teams
	for k in range(first, first + n):
		var r := RandomNumberGenerator.new()
		r.seed = 7000 + k / (own.size() * 8)   # the same clubs for every pair, each way round
		var home: String = teams[r.randi() % teams.size()]
		var away: String = teams[r.randi() % teams.size()]
		if home == away:
			away = teams[(teams.find(home) + 1) % teams.size()]
		OriginalAssets.select_teams("c26:" + home, "c26:" + away)
		OriginalAssets.match_team = [C26Squads.team_for(home, c.name_of(home), squads), C26Squads.team_for(away, c.name_of(away), squads)]
		var t := [own[k % own.size()], (k / own.size()) % 4]
		if (k / (own.size() * 4)) % 2 == 1:   # and from the away side
			t.reverse()
		for side in 2:
			OriginalAssets.match_team[side].default_tactic = t[side]
			BestLineup.reseat(OriginalAssets.match_team[side])
		OriginalAssets.match_team_changed()
		var m := MatchRunner.play(900 + k, length, 0, [0, 0], 1, Callable(), [], Callable(), true)
		print("T %d %d %d %d %d %d" % [t[0], t[1], m.score[0], m.score[1], int(m.fouls[0]) + int(m.fouls[1]), m.injuries.size()])
	quit()
