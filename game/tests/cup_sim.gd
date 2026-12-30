extends SceneTree
## Plays whole 2026/27 career seasons (C26Career.simulate_season: the four divisions, the FA
## Cup, the English League Cup) and counts who wins the cups and the First Division:
##  - skills: Settings teams/club_strengths off (squad skills ^ 3.8);
##  - reference: on (ClubStrength: data/club_reference.json, fitted).
##   godot --headless --path game --script res://tests/cup_sim.gd -- [seasons]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if not args.is_empty() else 150
	Settings.PATH = "user://cup_sim_settings.cfg"   # the player's settings stay untouched
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))   # left by a run that was stopped
	Settings.reread()
	var pids := C26Pack.installed().keys()
	pids.sort()
	var pack := C26Pack.load_pack(pids[0])
	var squads := C26Squads.load_squads(pids[0])
	var pl: Array = pack.teams.filter(func(t): return t.division == "First Division").map(func(t): return t.id)
	for mode in ["skills", "reference"]:
		Settings.set_value("teams", "club_strengths", mode == "reference")
		var base := C26Career.start(pack, pl[0], 1, squads)
		var wins := {"FA": {}, "EFL": {}, "PL": {}}
		var pts := {}
		var top := 0.0
		var bottom := 0.0
		var up_pos := 0.0
		var t0 := Time.get_ticks_msec()
		for i in n:
			var c := C26Career.start(pack, pl[0], 1000 + i, squads)
			c.simulate_season()
			for cup in ["FA", "EFL"]:
				var w := C26Career._cup_winner(c.season.s.cups[cup])
				wins[cup][w] = wins[cup].get(w, 0) + 1
			var table: Array = c.season.table(0)
			wins.PL[table[0].team] = wins.PL.get(table[0].team, 0) + 1
			top += float(table[0].pts)
			bottom += float(table[-1].pts)
			for r in table:
				pts[r.team] = pts.get(r.team, 0.0) + float(r.pts)
			# The next season: where the three promoted clubs finish.
			if i < 30:
				var promoted: Array = c.season.s.divisions[1].get("up", [])
				c.next_season()
				c.simulate_season()
				var t2: Array = c.season.table(0)
				for k in t2.size():
					if not t2[k].team in pl:
						up_pos += (k + 1) / 3.0 / 30.0
		print("
=== %s: %d seasons (%d ms) ===" % [mode, n, Time.get_ticks_msec() - t0])
		var ids: Array = pts.keys()
		ids.sort_custom(func(a, b): return pts[a] > pts[b])
		print("First Division table: " + ",  ".join(ids.map(func(id): return "%s %.0f (%.0f)" % [base.name_of(id).capitalize(), pts[id] / n, base.strength[id]])))
		print("champions average %.0f pts, bottom %.0f; promoted clubs' average place next season %.1f" % [top / n, bottom / n, up_pos])
		for k in [["PL", "Title"], ["FA", "English Cup"], ["EFL", "English League Cup"]]:
			var w: Array = wins[k[0]].keys()
			w.sort_custom(func(a, b): return wins[k[0]][a] > wins[k[0]][b])
			print("%-8s %s" % [k[1], ",  ".join(w.slice(0, 9).map(func(id): return "%s %d%%" % [base.name_of(id).capitalize() if id != "" else "?", roundi(100.0 * wins[k[0]][id] / n)]))])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	quit()
