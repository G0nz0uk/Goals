extends Node
## The captains (Captains) and the cup lifted after a won final (TrophyScreen), through the game's own menus and match scene.
##   godot --headless --fixed-fps 50 --path game res://tests/trophy_probe.tscn -- [out=folder: a picture of each page, run without --headless]
## Its saves and options are in a folder of its own. Prints "TROPHY: n checks, m failures".

var dir := "user://trophy_test_%d" % OS.get_process_id()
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
		print("TROPHY: skipped (no game files)")
		get_tree().quit()
		return
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	await _frames(2)
	_rules()
	await _run()
	print("TROPHY: %d checks, %d failures" % [checks, failures])
	while C26World.reading():
		await get_tree().process_frame
	_clear(dir)
	get_tree().quit(1 if failures else 0)


func _man(name: String, shirt: int, position: int, born: int) -> TeamFile.Player:
	var p := TeamFile.Player.new()
	p.name = name
	p.shirt = shirt
	p.position = position
	p.born = born
	return p


func _rules() -> void:
	for x in [["VIOREL VAN DINS", "Merseyside Red", true], ["V.VAN DINS", "Merseyside Red", true], ["HIRAM HANO", "England", true], ["HIRAM MAREINE", "England", false],
			["TOMMY HANO", "England", false], ["RONDI", "Spain", true], ["I.AL-MANDAN", "Qatar", false], ["H.AL-KAYDEL", "Qatar", true]]:
		_check(Captains.is_him(x[0], Captains.named(x[1])) == x[2], "%s %s %s's captain" % [x[0], "is" if x[2] else "isn't", x[1]])
	var t := TeamFile.Team.new()
	t.name = "NOBODY'S TEAM"
	for i in 11:
		t.players.append(_man("MAN %d" % i, i + 1, 0 if i == 0 else 2, 2002))
	t.players[6].born = 1993
	t.players.append(_man("OLD SUB", 12, 2, 1988))
	_check(Captains.of(t) == t.players[6], "no name known: the oldest of the eleven, not of the bench")
	t.players[6].shirt = 12
	t.players[11].shirt = 7
	_check(Captains.of(t) == t.players[11], "and another when he is left out")
	_check(Captains.mark(t.players[11], t) == " (C)" and Captains.mark(t.players[6], t) == "", "only the captain is marked")


## A tournament played to its final, `nation` winning all its matches 3-0 on the way.
func _to_final(kind: String, nation: String) -> Tournament:
	var spec: String = Tournament.nations().filter(func(n): return n.name == nation)[0].spec
	var t := Tournament.create(kind, spec, 9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	while t.next_index() >= 0:
		var i := t.next_index()
		if t.stage_name(i).to_upper() == "FINAL":
			return t if t.human_in(i) else null
		if t.human_in(i):
			var home := bool(t.teams[t.fixtures[i].home].human)
			t.record(i, 3 if home else 0, 0 if home else 3, false, [], {}, [])
		else:
			var r := t.quick(i, rng)
			t.record(i, int(r.hg), int(r.ag), bool(r.et), r.pens, r.get("details", {}), r.ft)
	return null


## The final's result put in from the real match scene: the page the game would go to.
func _final(t: Tournament, win: bool) -> String:
	var i := t.next_index()
	var home := bool(t.teams[t.fixtures[i].home].human)
	t.save()
	OriginalAssets.intl_match = i
	OriginalAssets.intl_swapped = false
	get_tree().change_scene_to_file("res://scenes/match.tscn")
	await _frames(6)
	var v = get_tree().current_scene
	v.flow.score = [2, 0] if home == win else [0, 2]
	return v._record_result()


func _run() -> void:
	var t := _to_final("world", "England")
	_check(t != null and not TrophyScreen.won(t), "a World Finals up to its final: nothing won yet")
	if t == null:
		return
	var before := t.fixtures.duplicate(true)
	_check(await _final(t, false) == "intl_table", "a lost final: the tournament's page")
	_check(not TrophyScreen.won(Tournament.load_from()), "and no cup")
	t.fixtures = before
	Settings.set_value("match", "trophy_scene", false)
	_check(await _final(t, true) == "intl_table", "won, with the option off: the tournament's page")
	t.fixtures = before.duplicate(true)
	Settings.set_value("match", "trophy_scene", true)
	var page := await _final(t, true)
	_check(page == "trophy", "won: the cup is lifted (%s)" % page)
	ReplayStore.return_screen = page
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await _frames(6)
	var main = get_tree().current_scene
	var on = main._screen
	_check(on is TrophyScreen and on._scene != null, "the scene opens after the match")
	if not on is TrophyScreen or on._scene == null:
		return
	_check(on._scene.cast.men[0].name.to_upper().contains("HANO"), "England's captain has the cup (%s)" % on._scene.cast.men[0].name)
	while on._scene.t < 12.4:
		await _frames(1)
	await _picture("trophy")
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_A
	e.pressed = true
	Input.parse_input_event(e)
	await _frames(8)
	_check(main._current == "intl_table" and not main._screen is TrophyScreen, "a button leaves it for the tournament's page (%s)" % main._current)
	await _picture("hub")
	for style in ["modern", "original"]:
		Settings.set_value("display", "menu_style", style)
		main._show("intl_table")
		await _frames(4)
		main._screen.chosen.emit("trophy")
		await _frames(4)
		_check(main._screen is TrophyScreen, "TROPHY shows it again (%s menus)" % style)
	on = main._screen
	on._scene.t = on._scene.length() - 0.2
	await _frames(40)
	_check(main._current == "intl_table", "and it ends by itself")
	Settings.set_value("display", "menu_style", "modern")
	var packs := C26Pack.installed()
	if packs.is_empty():
		return
	var c := C26Career.start(C26Pack.load_pack(packs.keys()[0]), "manchester_united", 3)
	c.save(C26Career.slot)
	main._show("c26_squad")
	await _frames(6)
	var marked: Array = main._screen.rows.filter(func(r): return String(r.get("text", "")).contains("(C)"))
	_check(marked.size() == 1, "one captain in the career's squad (%s)" % [marked.map(func(r): return r.text)])
	await _frames(60)
	await _picture("career")
	main.visible = false
	for style in ["modern", "original"]:
		Settings.set_value("display", "menu_style", style)
		var s = load("res://scripts/ui/modern/modern_squad_screen.gd" if style == "modern" else "res://scripts/ui/amiga/squad_screen.gd").new()
		s.own = Teams.find(String(Tournament.nations().filter(func(n): return n.name == "England")[0].spec))
		add_child(s)
		await _frames(10)
		await _picture("squad_" + style)
		s.queue_free()
		var sheet = load("res://scripts/ui/modern/modern_team_sheet.gd" if style == "modern" else "res://scripts/ui/amiga/team_sheet_screen.gd").new()
		add_child(sheet)
		await _frames(10)
		await _picture("sheet_" + style)
		sheet.queue_free()
