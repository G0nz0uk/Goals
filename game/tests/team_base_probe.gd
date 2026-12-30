extends SceneTree
## The teams and players that come with the game (TeamBase, 18 Dec): every list, the editor's
## "original" and a new career have them, with or without a ratings file; a ratings file imported
## since is used instead; the player's own edits go on top. The search: tests/menu_flow.gd.
## Uses a small base of its own. Nothing to check without the 2026/27 squads.
##   godot --headless --path game --script res://tests/team_base_probe.gd [-- <teams.csv>: compare every row of it too]
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print("  %s %s" % ["ok  " if ok else "FAIL", what])


func _init() -> void:
	Settings.PATH = "user://team_base_test_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))   # left by a run that was stopped
	Settings.reread()
	Teams.EDITS = "user://team_base_test_edits.json"
	TeamBase.marker = "user://team_base_test_marker.json"
	for p in [Settings.PATH, Teams.EDITS, TeamBase.marker]:
		DirAccess.remove_absolute(p)
	Teams.reread()
	var args := OS.get_cmdline_user_args()
	if C26Teams.files().is_empty():
		print("TEAM BASE: 0 checks, 0 failures (no 2026/27 squads)")
		quit()
		return
	if not args.is_empty():
		for with_file in [true, false]:
			if not with_file:
				PlayerFile.path = "user://no_such_players.json"
			C26Teams.reread()
			var out := "user://team_base_test.csv"
			TeamCsv.export_all(Teams.match_files(), out)
			var a := _rows(args[0])
			var b := _rows(out)
			var other := {}
			for k in a:
				for c in a[k]:
					if not b.has(k) or b[k][c] != a[k][c]:
						other[c] = int(other.get(c, 0)) + 1
			check(a.size() == b.size() and other.keys().all(func(c): return not with_file and c in ["value", "weekly_wage"]),
				"%s a ratings file: %d rows, columns that differ %s" % ["with" if with_file else "without", b.size(), other])
			DirAccess.remove_absolute(out)
		PlayerFile.path = PlayerFile.PATH
	# A small base: North London Red's first player, and a club abroad renamed player.
	TeamBase.mode = "raw"
	var file := "c26_first_division.tms"
	var raw := Teams.original(file).filter(func(t): return t.name == "North London Red")[0] as TeamFile.Team
	TeamBase.mode = ""
	var made := {"format": 1, "teams": {file + ":North London Red": {"manager": "A. Tester", "players": {"0": {"skills": [101, 102, 103, 104, 105, 106, 107, 108], "overall": 77, "name": "BASE KEEPER"}}}}}
	TeamBase.path = "user://team_base_test.json"
	_write(TeamBase.path, made)
	var real_file := PlayerFile.path
	PlayerFile.path = "user://team_base_test_players.json"
	_write(PlayerFile.path, {"source": "x", "players": []})
	var t := Teams.find(file + ":North London Red")
	check(TeamBase.active() and t.players[0].name == "BASE KEEPER" and t.players[0].overall == 77 and t.players[0].skills[0] == 101, "the base is used, over a ratings file that was there before it")
	check(t.players[1].skills == raw.players[1].skills, "the rest are as imported")
	check(Teams.original(file).filter(func(x): return x.name == "North London Red")[0].manager == "A. Tester", "it is the editor's original")
	var pids := C26Pack.installed().keys()
	pids.sort()
	var pack := C26Pack.load_pack(pids[0])
	var id: String = pack.teams.filter(func(x): return x.name == "North London Red")[0].id
	var sq: Dictionary = C26Squads.load_squads(pids[0])[id]
	check(sq.players[0].name == "BASE KEEPER" and int(sq.players[0].overall) == 77 and int(sq.players[0].skills[7]) == 108 and sq.manager == "A. Tester", "a new career has it")
	Teams.pack().teams[file + ":North London Red"] = {"players": {"0": {"overall": 55}}}
	check(Teams.find(file + ":North London Red").players[0].overall == 55 and Teams.find(file + ":North London Red").players[0].name == "BASE KEEPER", "the player's own edits go on top")
	OS.delay_msec(1100)
	_write(PlayerFile.path, {"source": "y", "players": []})
	check(not TeamBase.active() and Teams.original(file).filter(func(x): return x.name == "North London Red")[0].manager == raw.manager, "a ratings file imported since is used instead")
	Settings.set_value("teams", "player_file", false)
	check(TeamBase.active(), "and the game's own again with that option off")
	for p in [Settings.PATH, Teams.EDITS, TeamBase.marker, TeamBase.path, PlayerFile.path]:
		DirAccess.remove_absolute(p)
	PlayerFile.path = real_file
	print("TEAM BASE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _write(p: String, d: Dictionary) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()


func _rows(p: String) -> Dictionary:
	var f := FileAccess.open(p, FileAccess.READ)
	var head := f.get_csv_line()
	var out := {}
	while not f.eof_reached():
		var r := f.get_csv_line()
		if r.size() < head.size():
			continue
		var d := {}
		for i in head.size():
			d[head[i]] = r[i]
		out["%s:%s:%s" % [d.file, d.team, d.player]] = d
	return out
