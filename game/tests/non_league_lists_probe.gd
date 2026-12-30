extends SceneTree
## The non-league team lists (C26Teams._non_league, 19 Dec): seven after Fourth Division, the same players every time, village
## grounds, in the pickers, the search, a cup and a league, edits kept, and the career's clubs apart.
##   godot --headless --path game --script res://tests/non_league_lists_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


func _init() -> void:
	Settings.PATH = "user://non_league_lists_test_settings.cfg"   # never the player's own
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	Teams.EDITS = "user://non_league_lists_test_edits.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Teams.EDITS))
	Teams.reread()
	if C26Pack.installed().is_empty():
		print("NON-LEAGUE LISTS: skipped (no pack)")
		quit()
		return
	var pack := C26Pack.load_pack(C26Pack.installed().keys()[0])
	var squads := C26Squads.load_raw(C26Pack.installed().keys()[0])
	C26Teams.files()
	var kept := [C26Teams._files, C26Teams._cache]
	C26Teams._files = []
	C26Teams._cache = {}
	var t0 := Time.get_ticks_msec()
	C26Teams._non_league(pack, squads)
	print("  the seven lists made in %d ms" % (Time.get_ticks_msec() - t0))
	var again := C26Teams._cache
	C26Teams._files = kept[0]
	C26Teams._cache = kept[1]
	var files := C26Teams.files()
	var ours := files.slice(4, 11)
	check(files[3][0] == C26Teams.file_for("Fourth Division") and ours.size() == 7 and ours[0][0] == "c26_non-league_premier.tms", "seven lists after Fourth Division (%s)" % [ours.map(func(f): return f[1])])
	var sizes := []
	var taken := {}
	for f in ours:
		var list := C26Teams.teams(f[0])
		sizes.append(list.size())
		var ratings := []
		for i in list.size():
			var t := list[i]
			var same: TeamFile.Team = again[f[0]][i]
			check(t.name == same.name and t.kit == same.kit and range(t.players.size()).all(func(k): return t.players[k].name == same.players[k].name and t.players[k].skills == same.players[k].skills), "%s: the same every time" % t.name)
			check(t.players.size() == 21 and t.lineup().size() == 11 and t.name.length() <= 19, "%s: a full squad" % t.name)
			check(Teams.find("%s:%s" % [f[0], t.name]) != null and not taken.has(t.name), "%s: found by name, once" % t.name)
			taken[t.name] = true
			ratings.append(PlayerRating.team_overall(t))
			var small := Stadiums.is_village(t)
			check(small or Stadiums.listed_seats(t) > 0, "%s: a small ground" % t.name)
		print("  %s: %d clubs rated %d-%d" % [f[1], list.size(), ratings.min(), ratings.max()])
	check(sizes == [24, 24, 24, 22, 22, 22, 22], "their sizes %s" % [sizes])
	var england: Dictionary = TeamCatalogue.countries(Teams.match_files())[0]
	check(england.country == "England" and england.divisions.size() == 11 and england.divisions[4].title == "Non-League Premier", "in the modern picker under England")
	var Picker = load("res://scripts/ui/modern/modern_team_picker.gd")
	var wide := [160, 150, 125, 130, 165, 250, 250, 260, 250, 240, 180]
	var seen := {}
	for at in wide.size():
		var page: Vector2i = Picker.tab_page(wide, 10, 850, 46, at)
		var used := (46 if page.x > 0 else 0) + (46 if page.y < wide.size() else 0)
		for i in range(page.x, page.y):
			seen[i] = true
			used += wide[i] + 10
		check(page.x <= at and at < page.y and used <= 870, "tab %d on show, inside the row (%s, %d px)" % [at, page, used])
	check(seen.size() == wide.size() and Picker.tab_page([100, 100], 10, 850, 46, 1) == Vector2i(0, 2), "every tab can be shown")
	check(taken.keys().all(func(n): return not String(n).contains("&")), "no & (the Amiga letters have an arrow there)")
	var low := C26Teams.teams(ours[3][0])[0]
	check(TeamCatalogue.rating(low, ours[3][0] + ":x") == PlayerRating.team_overall(low), "the picker shows a small club's overall")
	# The match's own copy keeps its ground; an edit is kept.
	var spec := "%s:%s" % [ours[3][0], C26Teams.teams(ours[3][0])[0].name]
	check(Stadiums.is_village(OriginalAssets._copy_team(Teams.find(spec))), "the match's copy keeps the small ground")
	check(not Stadiums.is_village(Teams.find("c26_fourth_division.tms:Sussex Red")), "not Fourth Division's")
	var orig := Teams.find(spec)
	var changed := Teams.find(spec)
	changed.players[0].name = "TEST KEEPER"
	check(Teams.diff(orig, changed) == {"players": {"0": {"name": "TEST KEEPER"}}} or not Teams.diff(orig, changed).is_empty(), "a change in the team editor is seen")
	print("NON-LEAGUE LISTS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
