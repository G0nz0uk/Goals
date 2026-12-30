extends Node
## The line-up pages before a career match (LineupScreen), then a season in which the club wins every match: the cups and the league lifted
## on the way back to the career (C26Trophies).
##   godot --headless --fixed-fps 50 --path game res://tests/career_trophy_probe.tscn -- [out=folder: a picture of each page, run without --headless]
## Its saves and options are in a folder of its own. Prints "CAREER TROPHIES: n checks, m failures".

var dir := "user://career_trophy_test_%d" % OS.get_process_id()
var out := ""
var checks := 0
var failures := 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _clear(path: String) -> void:
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path + "/" + f)
	for d in DirAccess.get_directories_at(path):
		_clear(path + "/" + d)
	DirAccess.remove_absolute(path)


func _picture(name: String) -> void:
	if out != "":
		await _frames(12)
		get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(dir)
	Settings.PATH = dir + "/settings.cfg"
	Settings.reread()
	C26Career.DIR = dir + "/career26"
	ReplayStore.DIR = dir + "/replays"
	Tournament.CURRENT = dir + "/intl.json"
	if not GameData.ready_to_play():
		print("CAREER TROPHIES: skipped (no game files)")
		get_tree().quit()
		return
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	await _frames(2)
	await _run()
	print("CAREER TROPHIES: %d checks, %d failures" % [checks, failures])
	while C26World.reading():
		await get_tree().process_frame
	_clear(dir)
	get_tree().quit(1 if failures else 0)


func _run() -> void:
	var packs := C26Pack.installed()
	if packs.is_empty():
		return
	var c := C26Career.start(C26Pack.load_pack(packs.keys()[0]), "manchester_city", 3)
	for k in 7:                    # a few matches played, for the last results
		while c.pending().is_empty():
			c.advance()
		if k < 6:
			c.quick_player(c.pending())
	while c.pending().is_empty() or String(c.pending().kind) != "league":   # a cup's side from abroad has no last results
		if not c.advance():
			c.quick_player(c.pending())
	c.save(C26Career.slot)
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await _frames(5)
	var main = get_tree().current_scene
	for x in [["V.VAN DINS", "VAN DINS"], ["VIOREL VAN DINS", "VAN DINS"], ["RONDI", "RONDI"], ["VAN DINS", "VAN DINS"], ["M.DE LING", "DE LING"], ["ROGER LIAN", "LIAN"]]:
		_check(LineupScreen.surname(x[0]) == x[1], "%s is %s on his plate" % x)
	for ti in TacticList.count():
		var t := C26Squads.to_team(C26Market.squad(c, c.club))
		t.default_tactic = ti
		var spots := LineupScreen.placed(t, BestLineup.by_number(t).slice(0, 11))
		var close := 9.0
		for a in spots.size():
			for b in a:
				if absf(spots[a][2] - spots[b][2]) < 0.15:
					close = minf(close, absf(spots[a][1] - spots[b][1]))
		_check(spots.size() == 11 and spots.all(func(e): return e[1] > 0.08 and e[1] < 0.92 and e[2] >= 0.0 and e[2] < 1.06) and close > 0.19, "%s: eleven places, clear of each other" % TacticList.name_of(ti))
	for style in ["modern", "original"]:
		Settings.set_value("display", "menu_style", style)
		main = get_tree().current_scene
		main._play_c26_match(c, c.pending())
		await _frames(3)
		get_tree().change_scene_to_file("res://scenes/match.tscn")
		await _frames(6)
		var v = get_tree().current_scene
		var seen := []
		for i in 4:
			if v._sheet_layer == null:
				break
			var page = v._sheet_layer.get_child(0)
			seen.append(page.side if page is LineupScreen else -1)
			if page is LineupScreen:
				_check(page.spots.size() == 11 and page.match_name != "" and page.form.size() >= 3, "%s: eleven on the pitch, %s, last results %s" % [style, page.match_name, page.form])
			await _picture("lineup_%s_%d" % [style, i])
			while page._age < 0.6:
				await _frames(1)
			var e := InputEventJoypadButton.new()
			e.button_index = JOY_BUTTON_A
			e.pressed = true
			Input.parse_input_event(e)
			await _frames(4)
		_check(seen == [-1, OriginalAssets.first_side(), 1 - OriginalAssets.first_side()] and v._sheet_layer == null, "%s: both sides, then a page each, then the match (%s)" % [style, seen])
		get_tree().change_scene_to_file("res://scenes/main.tscn")
		await _frames(5)
	Settings.set_value("display", "menu_style", "modern")
	main = get_tree().current_scene
	OriginalAssets.c26_match = {}
	c = C26Career.current(C26Career.slot)
	var lifted := []
	var guard := 0
	while not c.season.finished() and guard < 500:
		guard += 1
		var m := c.pending()
		if not m.is_empty():
			c.record_player(m, 3 if m.home == c.club else 0, 0 if m.home == c.club else 3, false, [])
		c.advance()
		var id := C26Trophies.unseen(c)
		if id == "":
			continue
		lifted.append(id)
		c.save(C26Career.slot)
		main._show("c26")
		await _frames(4)
		var on = main._screen
		_check(on is TrophyScreen and on._scene != null and on.show.squad.men.size() >= 11, "%s: %s" % [id, on.show.title if on is TrophyScreen else "not shown"])
		if not on is TrophyScreen or on._scene == null:
			return
		if id.begins_with("league:") or id in ["FA", "FAC", "UCL"]:
			for at in ([16.0, 32.0] if out != "" else []):
				on._scene.t = at
				await _picture("%s_%d" % [id.replace(":", "_").replace(" ", "_"), at])
		on._end()
		await _frames(4)
		_check(main._current == "c26" and not main._screen is TrophyScreen, "then the career, and not again")
		c = C26Career.current(C26Career.slot)
	print("lifted: %s" % [lifted])
	_check(lifted.any(func(x): return x.begins_with("league:")) and lifted.size() >= 4, "the league and the cups")
	main._c26_division = 0
	main._show("c26_table")
	await _frames(4)
	_check(main._screen.buttons.any(func(b): return b[0] == "trophy"), "TROPHY on the table")
	main._screen.chosen.emit("trophy")
	await _frames(4)
	_check(main._screen is TrophyScreen, "shows it again")
	main._screen._end()
	await _frames(4)
	_check(main._current == "c26_table", "and goes back to the table")
	var other: String = c.season.table(0)[1].team
	c.club = other
	_check(C26Trophies.unseen(c) == "" and not C26Trophies.won(c, lifted[0]), "nothing for a club that won nothing")
