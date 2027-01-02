extends Node
## Menu and save checks, run as a scene so the GameData autoload is there:
##   godot --headless --path game res://tests/menu_flow.tscn
## Opens every menu screen in both menu styles; goes through Single Match (the modern team
## picker, its search), the League (design, choosing teams, quick results, SAVE, RESTART, LOAD),
## the Goal! career, the 2026/27 career with its cups, and a saved replay; checks each is saved
## and loads back the same. Everything is written under user://menu_test (Settings, team edits,
## leagues, careers, replays are pointed there), so the player's own saves are untouched.
## Prints "MENU FLOW: n checks, m failures".

const DIR := "user://menu_test"

var checks := 0
var failures := 0
var main: Control


func _ready() -> void:
	_clear(DIR)
	DirAccess.make_dir_recursive_absolute(DIR)
	Settings.PATH = DIR + "/settings.cfg"
	Settings.reread()
	Teams.EDITS = DIR + "/edits.json"
	Teams.reread()
	League.CURRENT = DIR + "/league_current.json"
	League.SAVED = DIR + "/league_saved.json"
	Cup.CURRENT = DIR + "/cup_current.json"
	Cup.SAVED = DIR + "/cup_saved.json"
	Career.PATH = DIR + "/career.json"
	C26Career.DIR = DIR + "/career26"
	ReplayStore.DIR = DIR + "/replays"
	Tournament.CURRENT = DIR + "/intl_current.json"
	TacticList.PATH = DIR + "/tactics.json"
	TacticList._mine = null
	if not GameData.ready_to_play():
		print("MENU FLOW: skipped (no game files imported)")
		get_tree().quit(0)
		return
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(3)
	ModernStyle.watched = _button_drawn
	await _run()
	await _one_size()
	print("MENU FLOW: %d checks, %d failures" % [checks, failures])
	_clear(DIR)
	get_tree().quit(1 if failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _clear(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	for sub in d.get_directories():
		_clear(path.path_join(sub))
		d.remove(sub)


func _show(screen_name: String) -> Control:
	main._show(screen_name)
	await _frames(2)
	return main._screen


func _key(target: Control, keycode: Key, unicode := 0) -> void:
	var e := InputEventKey.new()
	e.keycode = keycode
	e.unicode = unicode
	e.pressed = true
	target._gui_input(e)


func _action(target: Control, action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	target._gui_input(e)


func _pressed(action: String) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	return e


## EDIT TEAMS with a pad (owner, 7 Dec): its own page (no kick-off), the list focused; A on a
## team opens the editor; in it A on a number, right raises it, A ends; B closes the editor.
## The edit isn't saved (Close without Save).
func _press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await _frames(2)
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event(r)
	await _frames(1)


func _edit_teams_pad() -> void:
	var page := await _show("edit_teams")
	_check(page.editing and page._columns.size() == 1 and (page._columns[0].list as ItemList).has_focus(),
		"EDIT TEAMS: its own page, one list, focused for the pad")
	(page._columns[0].list as ItemList).item_activated.emit(0)
	await _frames(3)
	var editor: Node = null
	for c in page.get_children():
		if c.get_script() == page.TeamEditor:
			editor = c
	_check(editor != null and editor._grid.has_focus(), "A on a team opens the editor, its grid focused")
	if editor == null:
		return
	var it: TreeItem = editor._grid.get_root().get_first_child()
	editor._grid.set_selected(it, 4)   # pace
	var before: float = it.get_range(4)
	await _press("ui_accept")
	await _press("ui_left" if before >= 200 else "ui_right")
	await _press("ui_accept")
	_check(not editor._adjusting and absf(it.get_range(4) - before) == 1.0, "pad: A, then left/right changes pace by one (%d to %d)" % [before, it.get_range(4)])
	var closed := [false]
	editor.closed.connect(func(): closed[0] = true)
	await _press("ui_cancel")
	await _frames(2)
	_check(closed[0] and main._current == "edit_teams" and not _find_text(page, "Kick off"), "B closes the editor, back on EDIT TEAMS (no kick-off)")


## EDIT TEAMS' search (owner, 18 Dec) and the one import: a player found by name opens the editor on
## his row; the import tells a teams.csv from a ratings file.
func _search_and_import() -> void:
	if C26Teams.files().is_empty():
		return
	var page := await _show("edit_teams")
	var t0 := Time.get_ticks_msec()
	page._search.grab_focus()
	page._search.text = "suki north london"
	page._look_for(page._search.text)
	print("  search: %d ms the first time" % (Time.get_ticks_msec() - t0))
	_check(page._found.size() == 1 and String(page._found[0].name).contains("SUKI") and page._results.visible and not page._cols_box.visible, "search: \"suki north london\" finds him alone")
	await _press("ui_down")
	_check(page._results.has_focus(), "down goes to what was found")
	page._results.item_activated.emit(0)
	await _frames(3)
	var editor: Node = null
	for c in page.get_children():
		if c.get_script() == page.TeamEditor:
			editor = c
	_check(editor != null and editor._grid.get_selected() != null and editor._grid.get_selected().get_text(0).contains("SUKI"), "the editor opens on his row")
	if editor:
		editor.closed.emit()
		await _frames(3)
	_check(page._results.has_focus() and page._found.size() == 1, "and back to the search after")
	await _press("ui_cancel")
	_check(page._search.text == "" and page._cols_box.visible and main._current == "edit_teams", "B clears the search, the page stays")
	page._look_for("north london red")
	_check(int(page._found[0].player) < 0 and page._found[0].name == "North London Red", "a team's name finds the team first")
	page._look_for("zzzzq")
	_check(page._found.is_empty(), "nobody found")
	_check(not _find_text(page, "Export CSV") and not _find_text(page, "Import CSV"), "no spreadsheet buttons here")
	var csv := DIR + "/one_team.csv"
	var out := FileAccess.open(csv, FileAccess.WRITE)
	out.store_string("list,file,team,player,manager\nx,c26_first_division.tms,North London Red,0,T. Ester\n")
	out.close()
	var said: String = main._import_any(csv)
	_check(Teams.find("c26_first_division.tms:North London Red").manager == "T. Ester" and said.contains("1 team changed"), "import knows a teams.csv (%s)" % said)
	out = FileAccess.open(csv, FileAccess.WRITE)
	out.store_string("colour,size\nred,3\n")
	out.close()
	said = main._import_any(csv)
	_check(said.begins_with("Not imported"), "and says when a file isn't one it knows (%s)" % said)
	Teams.pack().teams.erase("c26_first_division.tms:North London Red")
	Teams.write()


func _find_text(node: Node, text: String) -> bool:
	for c in node.get_children():
		if c is Button and c.text == text and c.is_visible_in_tree():
			return true
		if _find_text(c, text):
			return true
	return false


func _run() -> void:
	await _team_lists()
	await _single_match()
	await _league()
	await _whole_league()
	await _cup()
	await _random_and_real()
	await _goal_career()
	await _career_2026()
	await _edit_teams_pad()
	await _search_and_import()
	await _replays()
	await _options()
	await _menu_music()
	await _modern_match_screen()
	await _international()
	# Every screen in both menu styles, with the saves made above behind them.
	for style in ["modern", "original"]:
		Settings.set_value("display", "menu_style", style)
		for s in ["title", "extras", "quit", "practice", "single", "picker", "picker_league", "league", "league_design", "league_table",
				"cup", "cup_design", "cup_table", "comp_teams", "real_country", "real_comp", "real_division", "real_club", "league_end", "career_menu", "career_new", "career", "career_table", "original_options", "options", "replays", "teams",
				"edit_teams", "c26_menu", "c26_club", "c26_club_div", "c26_club_list", "c26_club_preview", "import_data", "c26", "c26_table", "c26_tips", "c26_cups", "c26_results", "c26_squad", "c26_assistant", "c26_sell", "c26_team", "c26_fixtures", "c26_news", "c26_deals", "c26_transfers", "c26_clubs", "c26_scorers", "c26_stadium", "c26_board", "c26_finances", "c26_money",
				"c26_history", "c26_stats", "c26_seasons", "c26_club_season", "c26_jobs", "c26_intl", "match_screen", "intl", "intl_pick", "intl_table"]:
			var screen := await _show(s)
			_check(is_instance_valid(screen) and screen.is_inside_tree(), "%s screen opens (%s style)" % [s, style])
	Settings.set_value("display", "menu_style", "modern")


## The player's own menu music: added, listed, removed; a file that isn't music is refused.
func _menu_music() -> void:
	MenuMusic.folder = DIR + "/music"
	var from := DIR + "/from"
	DirAccess.make_dir_recursive_absolute(from)
	var tone := AudioStreamWAV.new()
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = 8000
	var data := PackedByteArray()
	data.resize(16000)
	tone.data = data
	tone.save_to_wav(from + "/my song.wav")
	var bad := FileAccess.open(from + "/bad.mp3", FileAccess.WRITE)
	bad.store_string("not music")
	bad.close()
	var screen := await _show("options")
	screen.add_songs(PackedStringArray([from + "/my song.wav", from + "/bad.mp3", from + "/my song.wav"]))
	_check(MenuMusic.songs() == ["my song (2).wav", "my song.wav"] or MenuMusic.songs() == ["my song.wav", "my song (2).wav"], "songs are copied in, one that isn't music refused (%s)" % [MenuMusic.songs()])
	_check(screen._songs.get_child_count() == 2 and screen._help.text.contains("bad.mp3"), "both listed, and the bad one named")
	_check(MenuMusic.read(MenuMusic.folder + "/my song.wav") != null, "a song loads")
	# The music's own volume (30 Dec), apart from everything else's.
	var all: float = Settings.get_value("sound", "volume")
	(screen._controls["sound/music_volume"][0] as HSlider).value = 0.25
	_check(is_equal_approx(Settings.get_value("sound", "music_volume"), 0.25) and is_equal_approx(Settings.get_value("sound", "volume"), all), "the music's volume changes, the rest's doesn't")
	(screen._controls["sound/volume"][0] as HSlider).value = 0.5
	_check(is_equal_approx(Settings.get_value("sound", "volume"), 0.5) and is_equal_approx(Settings.get_value("sound", "music_volume"), 0.25), "and the other way round")
	Settings.set_value("sound", "volume", all)
	Settings.set_value("sound", "music_volume", Settings.DEFAULTS.sound.music_volume)
	Settings.apply()
	_check(MenuMusic.level(0.0) == 0.0 and MenuMusic.level(1.0) == 1.0 and MenuMusic.level(0.5) < 0.5, "from silent to full")
	for path in MenuMusic.BUILT_IN:
		if ResourceLoader.exists(path):   # the game's own goes round by itself, not from the start
			var own = load(path)
			_check(own.loop and own.loop_offset > 1.0 and own.loop_offset < own.get_length() / 2.0, "the game's music loops (from %.1f s)" % own.loop_offset)
	for name in MenuMusic.songs():
		DirAccess.remove_absolute(MenuMusic.folder + "/" + name)   # (not REMOVE: that uses the computer's bin)
	screen._list_songs()
	_check(screen._songs.get_child_count() == 0 and FileAccess.file_exists(from + "/my song.wav"), "gone again, the player's own file still there")
	for f in ["my song.wav", "bad.mp3"]:
		DirAccess.remove_absolute(from + "/" + f)
	MenuMusic.folder = "user://music"


## International in the modern style (owner, 11 Dec): the menu's cards, choosing a nation by
## typing its name, the tournament's hub (groups, knockout, quick results).
func _international() -> void:
	var menu := await _show("intl")
	_check(menu.get_script() == main.ModernIntl and menu.view == "menu" and menu._focus == "world", "International opens on the modern cards, WORLD FINALS in focus")
	_action(menu, "ui_right")
	_check(menu._focus == "euro", "right moves to the Euros (%s)" % menu._focus)
	_action(menu, "ui_left")
	_action(menu, "ui_accept")
	await _frames(2)
	var pick: Control = main._screen
	_check(main._current == "intl_pick" and pick.view == "pick" and pick._list.size() == 48, "fire: the World Finals's 48 nations to choose from (%d)" % pick._list.size())
	_check(pick._list.all(func(n): return NationFlags.has_design(n.name)), "every nation in it has a flag")
	var first := ModernIntl_rating(pick, 0)
	_check(first >= ModernIntl_rating(pick, pick._list.size() - 1), "the strongest first")
	for c in "england":
		_key(pick, KEY_NONE, c.unicode_at(0))
	_check(pick._list.size() == 1 and pick._list[0].name == "England", "typing \"england\" finds England (%d)" % pick._list.size())
	_action(pick, "ui_accept")
	await _frames(2)
	var t := Tournament.load_from()
	var hub: Control = main._screen
	_check(t != null and t.kind == "world" and t.teams.any(func(x): return bool(x.human) and x.name == "England"), "choosing England starts the World Finals with England")
	_check(main._current == "intl_table" and hub.view == "hub" and hub.hub_view == "groups", "then the hub, on the groups")
	hub.chosen.emit("view:knockout")
	await _frames(2)
	_check(main._screen.hub_view == "knockout", "KNOCKOUT shows the bracket")
	main._screen.chosen.emit("skip")
	await _frames(2)
	t = Tournament.load_from()
	_check(t.fixtures.filter(func(f): return f.played).size() > 0, "SKIP plays quick results up to England's match")
	# 18 Dec: injuries and bans carry over, the African Finals, Russia only with the option.
	var mine := main.ModernIntl._human_team(t) as int
	var next := t.next_index()
	var home := int(t.fixtures[next].home) == mine
	var side := 0 if home else 1
	t.out = {}
	t.record(next, 1, 1, false, [], {"goals": [], "motm": [], "cards": [[side, "B. BANNED", 50, true]], "injuries": [[side, "A. KNOCK", false], [side, "C. SERIOUS", true]]})
	var absent := t.unavailable(mine)
	_check(absent.size() == 3 and String(absent["A. KNOCK"]) == "INJURED 1" and String(absent["B. BANNED"]) == "SUSPENDED 2", "a knock misses one match, a straight red two (%s)" % [absent])
	t = Tournament.from_dict(JSON.parse_string(JSON.stringify(t.to_dict())))
	while not t.human_in(t.next_index()):
		t.record(t.next_index(), 0, 0)
	t.record(t.next_index(), 1, 0, false, [], {"goals": [], "motm": [], "cards": [], "injuries": []})
	absent = t.unavailable(mine)
	_check(not absent.has("A. KNOCK") and String(absent.get("B. BANNED", "")) == "SUSPENDED 1", "after the next match the knock is over, the ban one match less, saved and loaded (%s)" % [absent])
	var squad: TeamFile.Team = OriginalAssets._copy_team(Teams.find(String(t.teams[mine].spec)))
	var star: TeamFile.Player = squad.lineup()[9]
	BestLineup.leave_out(squad, {star.name.to_upper(): "INJURED 1"})
	_check(star.shirt == 0 and squad.lineup().size() == 11 and not squad.lineup().has(star), "an injured starter is left out of the eleven and off the bench")
	var africa := Tournament.create("africa", "", 3)
	_check(africa.teams.size() == 24 and africa.teams.all(func(x): return x.conf == "CAF"), "the African Finals has 24 African nations")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	while africa.next_index() >= 0:
		var r := africa.quick(africa.next_index(), rng)
		africa.record(africa.next_index(), int(r.hg), int(r.ag), bool(r.et), r.pens, {}, r.ft)
	_check(africa.completed() and africa.fixtures.size() == 52, "and plays 52 matches to a champion")
	_check(not Tournament.eligible("euro").any(func(n): return n.name == "Russia"), "Russia isn't in tournaments by default")
	Settings.set_value("teams", "russia", true)
	_check(Tournament.eligible("euro").any(func(n): return n.name == "Russia"), "and is with the option on")
	Settings.set_value("teams", "russia", false)
	# 23 Dec: the Nations Series, its leagues, play-offs and an away match at the other nation's ground.
	menu = await _show("intl")
	menu.chosen.emit("nations")
	await _frames(2)
	pick = main._screen
	_check(main._current == "intl_pick" and pick._list.size() == 54, "the Nations Series's 54 nations (%d)" % pick._list.size())
	pick._activate("tab:5")
	_check(pick._list.size() == 6 and pick._list.any(func(n): return n.name == "Andorra"), "a league at a time: D's six (%d)" % pick._list.size())
	main._intl_start("nations", Tournament.nations().filter(func(n): return n.name == "Scotland")[0].spec, [0, 1])
	_check(Tournament.load_from().levels == [0, 1], "a tournament keeps the levels it was started with")
	await _frames(2)
	hub = main._screen
	_check(hub.hub_view == "groups" and hub._league == 1, "the hub opens on Scotland's league")
	hub._activate("league:3")
	await _frames(2)
	_check(hub._league == 3, "and shows the others")
	t = Tournament.load_from()
	while not (t.human_in(t.next_index()) and bool(t.teams[t.fixtures[t.next_index()].away].human)):
		t.record(t.next_index(), 0, 0)
	OriginalAssets.intl_match = t.next_index()
	OriginalAssets.intl_swapped = true
	OriginalAssets.intl_away = not t.neutral(t.next_index())
	_check(OriginalAssets.home_side() == 1 and OriginalAssets.first_side() == 1, "away, the other nation is at home")
	OriginalAssets.intl_match = -1
	OriginalAssets.intl_swapped = false
	OriginalAssets.intl_away = false
	while t.next_index() >= 0 and String(t.fixtures[t.next_index()].stage) != "po":
		t.record(t.next_index(), 1, 0)
	t.save()
	main._intl_view = ""
	await _show("intl_table")
	_check(main._screen.hub_view == "playoffs", "the play-offs show when they are next")
	for v in ["knockout", "groups", "playoffs", "results"]:
		main._intl_table_action(t, "view:" + v, "groups")
		await _frames(2)
	_clear_intl()
	var quit := await _show("quit")
	_check(quit.items[quit._focus].id == "no", "QUIT asks first, NO lit")
	quit.chosen.emit("no")
	await _frames(2)
	_check(main._current == "title", "NO goes back to the main menu")


func ModernIntl_rating(pick: Control, i: int) -> int:
	return main.ModernIntl.rating(String(pick._list[i].spec))


func _clear_intl() -> void:
	DirAccess.remove_absolute(Tournament.CURRENT)


## The match screen in the modern style: a wide layout over the original screen's logic; keys
## move a highlight in the original's order, the referee list opens and closes, the pitch
## steps both ways and CONTINUE goes on to PRESS FIRE TO START.
func _modern_match_screen() -> void:
	Settings.set_value("display", "menu_style", "modern")
	var ms := await _show("match_screen")
	_check(ms.get_script() == main.ModernMatchScreen, "the modern match screen opens")
	for i in 4:
		_action(ms, "ui_down")                       # side0 -> pick -> side1 -> referee
	_check(ms._hover == "referee", "keys move the highlight to REFEREE (%s)" % ms._hover)
	_action(ms, "ui_accept")
	_check(ms.picking, "REFEREE opens the referee list")
	_action(ms, "ui_cancel")
	_check(not ms.picking and ms._hover == "referee", "Escape closes it")
	_action(ms, "ui_down")
	var before: int = ms.surface
	_action(ms, "ui_right")
	_action(ms, "ui_right")
	_action(ms, "ui_left")
	_check(ms.surface == posmod(before + 1, ms.pitches.size()), "left and right step the pitch")
	ms._press("side0", 1)
	var sq = ms.get_children().filter(func(n): return n.get_script() != null and String(n.get_script().resource_path).ends_with("modern_squad_screen.gd"))
	_check(sq.size() == 1, "PICK/VIEW TEAMS opens the modern squad screen")
	if sq.size() == 1:
		var s = sq[0]
		_check(s._areas().size() >= 4 and s._areas()[0][1] == "sq0", "its areas: the squad rows, then the tactic arrows and buttons")
		s._press("pick")
		var a = s._picks[0]
		var b = s._picks[1]
		_check(range(s._picks.size()).all(func(i): return (s._picks[i].shirt >= 1 and s._picks[i].shirt <= 11) == (i < 11)), "PICK PLAYERS: the starting eleven first, then the rest")
		_check(range(1, 11).all(func(i): return s._picks[i].position >= s._picks[i - 1].position), "the eleven from the keeper to the forwards")
		var sub = s._picks[12]
		var out = s._picks[4]
		s._pick(4)
		s._pick(12)
		_check(s._picks.slice(0, 11).has(sub) and not s._picks.slice(0, 11).has(out), "a substitute swapped in moves to the eleven, the other to the bench")
		s._stats_for("pk3")
		_check(s._stats_player == s._picks[3], "right-click shows the player under the pointer")
		s._press("done")
		s._hover = "pk2"
		_action(s, "ui_right")
		_check(int(String(s._hover).substr(2)) >= 11, "right goes over to the substitutes (%s)" % s._hover)
		a = s._picks[0]
		b = s._picks[1]
		var shirts := [a.shirt, b.shirt]
		s._pick(0)
		s._pick(1)
		_check(a.shirt == shirts[1] and b.shirt == shirts[0], "PICK PLAYERS: two clicks swap shirts")
		s._press("pk_ok")
		s._press("ok")
		await get_tree().process_frame
	ms._press("continue", 1)
	_check(ms.state == ms.State.FIRE, "CONTINUE: press fire to start")
	await _show("title")


## The 2026/27 teams only in match and league lists (owner, 5 Dec); the disk's back with the option.
func _team_lists() -> void:
	var files := Teams.match_files()
	if C26Teams.files().is_empty():
		print("  (no 2026/27 teams imported: the disk's teams are listed)")
		_check(files.size() == Teams.DISK_FILES.size(), "without 2026/27 teams the disk's are listed")
		return
	_check(files.all(func(f): return C26Teams.is_file(f[0])), "match and league lists hold only 2026/27 teams")
	var countries := TeamCatalogue.countries(files)
	_check(not countries.is_empty() and countries[0].country == "England", "England is the first country")
	_check(countries[0].divisions.size() == 11 and countries[0].divisions[0].title == "First Division" and countries[0].divisions[3].title == "Fourth Division" and countries[0].divisions[4].title == "Non-League Premier",
		"England's four divisions, the First Division first, then the seven non-league ones")
	_check(countries.any(func(c): return c.country == "National Teams"), "Europe's national teams are listed")
	_check(not countries.any(func(c): return c.country == "1992 Teams"), "no 1992 teams")
	Settings.set_value("teams", "disk_teams", true)
	_check(Teams.match_files().any(func(f): return f[0] == "european.tms"), "Options Disk teams brings the disk's teams back")
	Settings.set_value("teams", "disk_teams", false)
	_check(Teams.usable_spec("european.tms:Aberdeen", 0).begins_with("c26_first_division.tms:"), "an old team gives way to a 2026/27 one")


func _single_match() -> void:
	Settings.set_value("match", "home", "european.tms:Aberdeen")
	var single := await _show("single")
	_check(String(single.teams[0]).begins_with("c26_") and String(single.teams[1]).begins_with("c26_"), "Single Match opens on 2026/27 teams (%s)" % [single.teams])
	if C26Teams.files().is_empty():
		return
	single.pick_team.emit(1)
	await _frames(2)
	var picker: Control = main._screen
	_check(picker.get_script() == main.ModernTeamPicker, "the modern team picker opens")
	for ch in "catalonia":
		_key(picker, KEY_A, ch.unicode_at(0))
	var found: Array = picker._teams.map(func(e): return String(e.team.name))
	_check(found.any(func(n): return "Catalonia Blue" in n), "searching \"catalonia\" finds Catalonia Blue (%s)" % [found])
	_action(picker, "ui_accept")
	await _frames(2)
	_check("Catalonia Blue" in String(Settings.get_value("match", "away")), "the team chosen is remembered (%s)" % Settings.get_value("match", "away"))
	_check(main._current == "single" or main._screen.get_script() == main.ModernSingleMatch, "back on Single Match")
	# Keys on the picker: Escape clears a search before it goes back.
	single = main._screen
	single.pick_team.emit(0)
	await _frames(2)
	picker = main._screen
	_key(picker, KEY_X, "x".unicode_at(0))
	_key(picker, KEY_ESCAPE)
	_check(picker._query == "" and main._screen == picker, "Escape clears the search first")
	_key(picker, KEY_PAGEDOWN)
	_check(picker._di == 1, "Page Down shows the next division")
	# J/C (career plan A): the home side can be the computer, a match to watch; the away side
	# stays the computer.
	_key(picker, KEY_ESCAPE)
	await _frames(2)
	single = await _show("single")
	single._press("jc0", 1)
	single._press("jc1", 1)
	_check(single.controllers == ["C", "J"], "J/C: the home side switches to the computer, the away side to player 2 (%s)" % [single.controllers])
	single._press("jc1", 1)
	single.play.emit()
	_check(OriginalAssets.home_computer, "PLAY starts a computer v computer match")
	await _frames(2)
	OriginalAssets.select_teams(Settings.get_value("match", "home"), Settings.get_value("match", "away"))
	_check(not OriginalAssets.home_computer, "choosing teams again puts the human back")
	await _show("title")


## ADD THIS LEAGUE: the First Division's 20 teams in one go (owner, 5 Dec: "up to 20 teams ...
## choose the country and which league").
func _whole_league() -> void:
	if C26Teams.files().is_empty():
		return
	var design := await _show("league_design")
	design.settings.teams = 4
	design.play.emit(design.settings)
	await _frames(2)
	var picker: Control = main._screen
	_check(picker.get("grow_to") == 20, "the League picker can grow to 20 teams")
	picker._button("whole")                          # the first division shown: the First Division
	_check(picker._marks.size() == 20 and picker.want == 20, "ADD THIS LEAGUE marks all 20 (%d)" % picker._marks.size())
	picker._button("clear")
	_check(picker._marks.is_empty() and picker.want == 4, "CLEAR goes back to four")
	picker._button("whole")
	picker._choose(0)                                # one of them: CPU -> YOU
	picker._done()
	await _frames(2)
	main._screen.chosen.emit("start")
	await _frames(2)
	var l := League.load_from()
	_check(l != null and l.teams.size() == 20 and l.fixtures.size() == 380, "a 20-team league, 380 matches")
	var lt := await _show("league_table")
	_check(lt.rows.size() == 20, "the table shows 20 teams")


## The Cup: design (rounds and rules), teams, quick results to the end, save and load.
func _cup() -> void:
	var menu := await _show("cup")
	_check(menu.get("items") != null and menu.items[1].id == "new", "the Cup menu opens")
	var design := await _show("cup_design")
	_check(design.get("cup") == true, "Design Cup opens (modern)")
	design._step(0, 1)                               # rounds 3 -> 4
	_check(int(design.settings.rounds) == 4, "right adds a round")
	design._step(1, 1)                               # the semi-finals' rules
	design._step(2, 1)                               # legs: one -> two (aggregate)
	_check(int(design.settings.stages.semi.legs) == 2, "the semi-finals' legs change to two with away goals")
	design.play.emit(design.settings)
	await _frames(2)
	var picker: Control = main._screen
	_check(picker.get("want") == 16, "the Cup picker asks for 16 teams")
	picker.add_random()
	_check(picker._marks.size() == 16, "RANDOM picks 16 teams (%d)" % picker._marks.size())
	picker._button("clear")
	# Teams from any league or country (owner, 8 Dec): RANDOM, ANY draws from every country, and
	# a team chosen in one country stays chosen after changing to another.
	picker.add_random("any")
	var countries := {}
	for spec in picker._marks:
		countries[String(spec).get_slice(":", 0)] = true
	_check(picker._marks.size() == 16 and countries.size() > 1, "RANDOM, ANY picks 16 teams from %d lists" % countries.size())
	picker._button("clear")
	if picker._countries.size() > 1:
		picker._choose(0)
		picker._show_country(1)
		picker._choose(0)
		_check(picker._marks.size() == 2, "teams chosen in two countries both stay chosen (%d)" % picker._marks.size())
		picker._button("clear")
		picker._show_country(0)
	if not C26Teams.files().is_empty():
		picker._button("whole")
		_check(picker._marks.size() == 16, "FILL FROM HERE fills the cup with the 16 strongest")
	else:
		for i in 16:
			picker._choose(i)
	picker._done()
	await _frames(2)
	main._screen.chosen.emit("start")
	await _frames(2)
	var c := Cup.load_from()
	_check(c != null and c.teams.size() == 16 and c.rounds.size() == 1 and c.rounds[0].ties.size() == 8, "the cup is drawn: 8 ties")
	var table := await _show("cup_table")
	_check(table.rows.size() == 8, "the cup screen lists the ties")
	for k in 40:
		table.chosen.emit("skip")
		await _frames(1)
		table = main._screen
		if Cup.load_from().completed():
			break
	c = Cup.load_from()
	_check(c.completed() and c.winner() >= 0, "SKIP plays the cup to the end (%s)" % c.team_name(c.winner()))
	table.chosen.emit("save")
	await _frames(1)
	_check(Cup.load_from(Cup.SAVED) != null, "SAVE keeps the cup")
	Settings.set_value("display", "menu_style", "original")
	var op = await _show("picker_league")
	if op.get("want") != null and int(op.want) > 0:
		op.add_random()
		_check(op._marks.size() == int(op.want), "the original-style picker's RANDOM fills the places")
	var od := await _show("cup_design")
	_check(od.get("settings") != null and od.get("cup") == null, "the original-style Design Cup opens")
	var before := int(od.settings.stages.semi.legs)
	od._cycle("cell01")
	_check(int(od.settings.stages.semi.legs) == (before + 1) % 3, "a grid cell changes the semi-finals' legs")
	var om := await _show("cup")
	_check(om.get("title") == "CUP COMPETITION", "the original-style Cup menu")
	Settings.set_value("display", "menu_style", "modern")


## 28 Dec: teams at random, the page of the chosen teams, and a country's own league and cup, in both menu styles.
func _random_and_real() -> void:
	for style in ["modern", "original"]:
		Settings.set_value("display", "menu_style", style)
		# One team at random, for Single Match.
		var before: String = Settings.get_value("match", "away")
		var single := await _show("single")
		single.pick_team.emit(1)
		await _frames(2)
		main._screen.random_press("any")
		await _frames(2)
		_check(main._current == "single" and Teams.find(Settings.get_value("match", "away")) != null, "%s: a random team for Single Match (%s)" % [style, Settings.get_value("match", "away")])
		Settings.set_value("match", "away", before)
		# A custom cup, all at random from one country.
		var design := await _show("cup_design")
		design.settings.rounds = 3
		design.play.emit(design.settings)
		await _frames(2)
		main._screen.random_press("country")
		await _frames(2)
		var pages: CompPages = main._pages
		_check(main._current == "comp_teams" and pages.teams.size() == 8 and main._screen.rows.size() == 8, "%s: eight at random, and they are shown" % style)
		var from := {}
		for t in pages.teams:
			from[TeamCatalogue.home_of(t.spec)[0]] = true
		_check(from.size() == 1 and pages.drawn.size() == 8, "%s: all from one country (%s)" % [style, from.keys()])
		main._screen.row_chosen.emit(2)
		await _frames(2)
		_check(bool(pages.teams[2].human) and pages.teams.filter(func(t): return t.human).size() == 1, "%s: the third is yours" % style)
		var mine: String = pages.teams[2].spec
		var were := pages.teams.map(func(t): return t.spec)
		main._screen.chosen.emit("again")
		await _frames(2)
		var are := pages.teams.map(func(t): return t.spec)
		var different := {}
		for s in are:
			different[s] = true
		_check(are[2] == mine and are != were and different.size() == 8, "%s: DRAW AGAIN changes the others, none twice" % style)
		main._screen.chosen.emit("mine")
		await _frames(2)
		_check(not bool(pages.teams[2].human) and pages.teams.filter(func(t): return t.human).size() == 1, "%s: a random team for you" % style)
		main._screen.chosen.emit("back")
		await _frames(2)
		_check(main._screen.get("_marks") != null and main._screen._marks.size() == 8 and main._screen._marks.values().count("J") == 1, "%s: BACK keeps them marked" % style)
		main._screen._done()
		await _frames(2)
		main._screen.chosen.emit("start")
		await _frames(2)
		_check(main._current == "cup_table" and Cup.load_from().teams.map(func(t): return t.spec) == are and Cup.load_from().country == "", "%s: the cup has those teams" % style)
		# The English Cup.
		main._cup_choice("real")
		await _frames(2)
		var all := CountryComps.countries().map(func(c): return c.country)
		main._screen.row_chosen.emit(all.find("England"))
		await _frames(2)
		_check(main._current == "real_comp" and main._screen.rows.size() == 2, "%s: England has two cups to play" % style)
		main._screen.row_chosen.emit(0)
		await _frames(2)
		main._screen.row_chosen.emit(3)
		await _frames(2)
		main._screen.chosen.emit("level:0")
		await _frames(2)
		var level: int = main._start_levels[0]
		main._screen.chosen.emit("random")
		await _frames(2)
		var c := Cup.load_from()
		_check(main._current == "cup_table" and c.name == "ENGLISH CUP" and c.teams.size() == 64 and c.levels[0] == level
			and c.teams.filter(func(t): return t.human and String(t.spec).begins_with("c26_fourth_division")).size() == 1, "%s: the English Cup with a Fourth Division club" % style)
		for k in 12:
			if not Cup.load_from().completed():
				main._screen.chosen.emit("skip")
				await _frames(1)
		_check(Cup.load_from().completed() and main._screen.rows.size() > 0, "%s: played to the final" % style)
		# A country's league, with a season's end.
		main._league_choice("real")
		await _frames(2)
		main._screen.row_chosen.emit(all.find("Scotland"))
		await _frames(2)
		main._screen.row_chosen.emit(1)
		await _frames(2)
		main._screen.row_chosen.emit(0)
		await _frames(2)
		var l := League.load_from()
		_check(main._current == "league_table" and l.country == "Scotland" and l.division == 1 and l.ladder.size() == 4, "%s: Scotland's second division" % style)
		main._screen.chosen.emit("skip")
		await _frames(2)
		l = League.load_from()
		_check(l.table().all(func(r): return r.p == 1), "%s: SKIP plays the day's matches" % style)
		main._screen.chosen.emit("rest")
		await _frames(2)
		_check(League.load_from().completed(), "%s: REST OF SEASON" % style)
		main._screen.chosen.emit("end")
		await _frames(2)
		_check(main._current == "league_end" and main._screen.rows.size() >= 14, "%s: the season's end, every division (%d rows)" % [style, main._screen.rows.size()])
		main._screen.chosen.emit("next")
		await _frames(2)
		l = League.load_from()
		_check(main._current == "league_table" and l.season == 2 and l.next_index() == 0 and l.teams.any(func(t): return t.human), "%s: season 2" % style)
	Settings.set_value("display", "menu_style", "modern")


func _league() -> void:
	var design := await _show("league_design")
	_check(design.get_script() == main.ModernDesignLeague, "the modern Design League opens")
	_action(design, "ui_right")                     # it opens on the number of teams
	design._step(5, 1)                               # right: harder (0 is hard)
	design._step(6, -1)
	_check([design.settings.difficulty, design.settings.keeper_level] == [maxi(MatchLevels.options()[0] - 1, 0), mini(MatchLevels.options()[1] + 1, 2)], "Design League changes the computer difficulty and keeper level")
	var chosen_levels := [design.settings.difficulty, design.settings.keeper_level]
	design.settings.name = "TEST LEAGUE"
	_check(int(design.settings.teams) == 5, "right adds a team (%d)" % int(design.settings.teams))
	design.settings.teams = 4
	design.play.emit(design.settings)
	await _frames(2)
	var picker: Control = main._screen
	_check(picker.get("want") == 4, "the picker asks for four teams")
	picker._choose(0)
	picker._choose(0)                                # CPU -> YOU
	for i in [1, 2, 3]:
		picker._choose(i)
	picker._choose(4)                                # no more than four
	_check(picker._marks.size() == 4, "four teams marked")
	picker._done()
	await _frames(2)
	_check(main._current == "comp_teams" and main._screen.rows.size() == 4, "the chosen teams are shown before the league starts")
	main._screen.chosen.emit("start")
	await _frames(2)
	var l := League.load_from()
	_check(l != null and l.teams.size() == 4 and l.name == "TEST LEAGUE", "the new league is saved")
	if l == null:
		return
	_check(l.teams.filter(func(t): return t.human).size() == 1, "one human team")
	_check(l.levels == chosen_levels, "and the league keeps them (%s)" % [l.levels])
	_check(l.fixtures.size() == 12, "12 fixtures (4 teams, twice)")
	_check(l.teams.all(func(t): return C26Teams.is_file(String(t.spec).get_slice(":", 0))) or C26Teams.files().is_empty(), "the league's teams are 2026/27 teams")
	for i in 3:
		main._table_choice("skip")
		await _frames(1)
	l = League.load_from()
	_check(l.fixtures.filter(func(f): return f.played).size() == 3, "three quick results saved")
	main._table_choice("save")
	await _frames(1)
	var saved := League.load_from(League.SAVED)
	_check(saved != null and JSON.stringify(saved.to_dict()) == JSON.stringify(l.to_dict()), "SAVE keeps the league as it is")
	var menu := await _show("league")
	_check(menu.get("items") != null and menu.items[0].id == "continue" and menu.items[0].enabled and "3 of 12" in String(menu.items[0].detail),
		"the League menu offers CONTINUE with the league's progress")
	var lt := await _show("league_table")
	_check(lt.get("rows") != null and lt.rows.size() == 4 and lt.rows.filter(func(r): return r.get("mine", false)).size() == 1, "the league table: four teams, the human one marked")
	main._league_choice("restart")
	await _frames(2)
	_check(League.load_from().fixtures.all(func(f): return not f.played), "RESTART clears the results")
	main._league_choice("load")
	await _frames(2)
	_check(League.load_from().fixtures.filter(func(f): return f.played).size() == 3, "LOAD brings the saved league back")


func _goal_career() -> void:
	var picker := await _show("career_new")
	picker.picked.emit("english.tms:Arsenal")
	await _frames(2)
	var c := Career.load_from()
	_check(c != null and c.club == "english.tms:Arsenal", "a Goal! career is started and saved")
	if c == null:
		return
	var hub: Control = main._screen
	hub.chosen.emit("skip")
	await _frames(2)
	var after := Career.load_from()
	_check(after != null and JSON.stringify(after.to_dict()) != JSON.stringify(c.to_dict()), "SKIP is saved")
	_check(JSON.stringify(Career.from_dict(after.to_dict()).to_dict()) == JSON.stringify(after.to_dict()), "the career loads back the same")


func _career_2026() -> void:
	if main._c26_pack_id() == "":
		print("  (no 2026/27 pack imported: the 2026/27 career isn't checked)")
		return
	# Country (England first), division, club, then the squad and TAKE THE JOB (7 Dec).
	var clubs := await _show("c26_club")
	# The modern lists have column headings, not a heading row (13 Dec): their first row is 0.
	var first_row := 0 if clubs.get("columns") is Array and not (clubs.columns as Array).is_empty() else 1
	clubs.row_chosen.emit(first_row)
	await _frames(2)
	_check(main._current == "c26_club_div", "choosing England shows its divisions")
	main._screen.row_chosen.emit(first_row)
	await _frames(2)
	_check(main._current == "c26_club_list", "a division shows its clubs, strongest first")
	main._screen.row_chosen.emit(first_row)
	await _frames(2)
	_check(main._current == "c26_club_preview" and main._screen.rows.size() > 11, "a club shows its squad and budget before the job is taken")
	main._screen.chosen.emit("level:0:0")
	await _frames(2)
	main._screen.chosen.emit("level:1:2")
	await _frames(2)
	_check(main._current == "c26_club_preview", "choosing its levels stays on the club's page")
	main._screen.chosen.emit("take")
	await _frames(2)
	var c := C26Career.load_slot(C26Career.slot)
	_check(c != null, "a 2026/27 career is started and saved")
	_check(c == null or c.levels == [0, 2], "with the levels chosen")
	if c == null:
		return
	# Through the hub until cup ties have been played.
	var played := 0
	for step in 80:
		var hub: Control = main._screen
		c = C26Career.load_slot(C26Career.slot)
		if c.season.finished():
			break
		hub.chosen.emit("quick" if not c.pending().is_empty() else "continue")
		await _frames(1)
		played = _cup_ties_won(C26Career.load_slot(C26Career.slot))
		if played >= 20:
			break
	c = C26Career.load_slot(C26Career.slot)
	_check(played > 0, "cup ties are played and saved (%d decided, day %d)" % [played, int(c.season.s.day)])
	var again := C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	_check(JSON.stringify(again.to_dict()) == JSON.stringify(c.to_dict()), "the 2026/27 career (league, cups, squads) loads back the same")
	_check(_cup_ties_won(again) == played, "cup results load back")
	# Transfers: SEARCH, type a name, the list narrows; a player opens with his stats and a bid.
	var tr := await _show("c26_transfers")
	_faces_in(tr, c)
	var all_rows: int = tr.rows.size()
	tr.chosen.emit("search")
	await _frames(1)
	tr = main._screen
	for ch in "NORTH LONDON RED":
		var k := InputEventKey.new()
		k.pressed = true
		k.unicode = ch.unicode_at(0)
		tr._gui_input(k)
		await _frames(1)
		tr = main._screen
	_check(String(tr.title).begins_with("TRANSFERS") and tr.rows.size() < all_rows and tr.rows.size() > 3, "typing NORTH LONDON RED narrows the transfer list (%d of %d)" % [tr.rows.size(), all_rows])
	# The club itself comes first (20 Dec): its squad opens, a player in it, and BACK all the way to the search.
	tr.row_chosen.emit(0)
	await _frames(1)
	_check(main._current == "c26_clubview" and main._c26_club_shown.contains("arsenal") or String(main._screen.title) == "NORTH LONDON RED", "a search for a club finds the club: its squad opens")
	main._screen.row_chosen.emit(3)
	await _frames(1)
	_check(main._current == "c26_player", "a player in the club's squad opens")
	main._screen.chosen.emit("back")
	await _frames(1)
	_check(main._current == "c26_clubview" and main._screen._focus_row == 3, "back to the squad, on the same player")
	main._screen.chosen.emit("back")
	await _frames(1)
	_check(main._current == "c26_transfers" and main._c26_search == "NORTH LONDON RED", "and back to the search")
	tr = main._screen
	tr.row_chosen.emit(1)
	await _frames(1)
	var pl = main._screen
	# A row's text, or its first cell's (the modern player page shows the skills as cells).
	_check(pl.rows.any(func(r): return String(r.get("text", r.get("cells", [{}])[0].get("text", "") if r.has("cells") else "")).begins_with("SHOOTING")), "a player's page shows his skills")
	_check(pl.rows.any(func(r): return String(r.get("text", "")).begins_with("ASKING") or String(r.get("text", "")).begins_with("NOT FOR SALE")), "a player's page says what his club wants")
	pl.chosen.emit("club")
	await _frames(1)
	_check(main._screen.title == "NORTH LONDON RED" or String(main._screen.rows[0].text).begins_with("BUDGET"), "HIS CLUB shows the club's squad and budget")
	await _transfer_search()
	for scr in ["c26_clubs", "c26_scorers"]:
		var x := await _show(scr)
		_check(is_instance_valid(x) and x.rows.size() > 0, "%s screen opens" % scr)


## The assistant's report from SQUAD (1 Jan 2027), both styles: a much better man among the reserves is to go in, and PUT THEM IN does it.
func _assistant_report(c: C26Career) -> void:
	var kept: Dictionary = c.squads.get(c.club, {}).duplicate(true)
	for style in ["modern", "original"]:
		Settings.set_value("display", "menu_style", style)
		var players: Array = C26Market._own(c, c.club).players
		var sub: Dictionary = players.filter(func(p): return int(p.shirt) > 11 and int(p.position) == 1 and not c.unavailable(c.club).has(String(p.name)))[0]
		sub.overall = 97
		var sq := await _show("c26_squad")
		_check(sq.buttons.any(func(b): return b[0] == "assistant"), "SQUAD has ASSISTANT (%s)" % style)
		sq.chosen.emit("assistant")
		await _frames(2)
		var row: int = main._screen.rows.find_custom(func(r): return String(r.text).begins_with("PUT IN %s" % sub.name))
		_check(main._current == "c26_assistant" and row >= 0, "he'd put the better man in (%s)" % style)
		main._screen.row_chosen.emit(maxi(row, 0))
		await _frames(2)
		_check(main._current == "c26_player" and String(players[int(main._c26_view.index)].name) == String(sub.name), "choosing him opens his page (%s)" % style)
		await _show("c26_assistant")
		main._screen.chosen.emit("agree")
		await _frames(2)
		_check(int(sub.shirt) <= 11 and not main._screen.rows.any(func(r): return String(r.text).begins_with("PUT IN %s" % sub.name)), "PUT THEM IN does it (%s)" % style)
		if kept.is_empty():
			c.squads.erase(c.club)
		else:
			c.squads[c.club] = kept.duplicate(true)
	Settings.set_value("display", "menu_style", "modern")
	C26Market._restrength(c, c.club)
	c.save(C26Career.slot)


## The owner, 1 Jan 2027: NEWS and DEALS for all the divisions, or one chosen from the drop-down, in both menu styles.
func _news_page(c: C26Career) -> void:
	var kept := [c.transfers.duplicate(true), c.boards.duplicate(true)]
	var leagues := C26News.leagues(c)
	var label := String(c.season.s.label)
	var day := int(c.season.s.day)
	var far := leagues.find_custom(func(l): return int(l.far) >= 0)
	_check(leagues.size() > c.season.s.divisions.size() and far >= 0, "news: the divisions, then the leagues abroad (%d)" % leagues.size())
	var ids := [String(leagues[0].teams[0]), String(leagues[1].teams[0]), String(leagues[far].teams[0])]
	c.transfers = [{"season": label, "day": day, "player": "FIRSTMAN", "from": ids[0], "to": ids[0], "fee": 1000},
		{"season": label, "day": day, "player": "SECONDMAN", "from": ids[2], "to": ids[1], "fee": 1000},
		{"season": "1999/00", "day": day, "player": "OLDMAN", "from": ids[0], "to": ids[1], "fee": 1000}]
	c.boards["news"] = [{"season": label, "day": day, "club": ids[0], "text": "FIRSTSTORY"}, {"season": label, "day": day, "club": ids[1], "text": "SECONDSTORY"}]
	var has := func(what: String) -> bool:
		return main._screen.rows.any(func(r): return String(r.get("text", "")).contains(what) or r.get("cells", []).any(func(x): return x is Dictionary and String(x.get("text", "")) == what))
	for style in ["modern", "original"]:
		Settings.set_value("display", "menu_style", style)
		await _show("c26")
		main._screen.chosen.emit("news")
		await _frames(2)
		_check(main._current == "c26_news" and ["FIRSTSTORY", "SECONDSTORY", "FIRSTMAN", "SECONDMAN"].all(has) and not has.call("OLDMAN"), "news: every division's (%s)" % style)
		if style == "modern":
			main._screen.chosen.emit("league:2")
		else:
			main._screen.chosen.emit("league")
			await _frames(2)
			_check(has.call("FIRSTSTORY") and not has.call("SECONDSTORY"), "news: the button goes on to the first division")
			main._screen.chosen.emit("league")
		await _frames(2)
		_check(["SECONDSTORY", "SECONDMAN"].all(has) and not has.call("FIRSTSTORY") and not has.call("FIRSTMAN"), "news: one division's only (%s)" % style)
		main._screen.chosen.emit("deals")
		await _frames(2)
		_check(main._current == "c26_deals" and has.call("SECONDMAN") and not has.call("FIRSTMAN"), "its deals only (%s)" % style)
		main._screen.chosen.emit("back")
		await _frames(2)
		_check(main._current == "c26_news" and has.call("SECONDSTORY"), "and back to its news (%s)" % style)
	for at in leagues.size():
		main._screen.chosen.emit("league:%d" % (at + 1))
		await _frames(1)
		_check(main._screen.title == "NEWS: " + String(leagues[at].name).to_upper() and main._screen.rows.size() > 1 and has.call("SECONDMAN") == (ids[1] in leagues[at].teams or ids[2] in leagues[at].teams), "news: %s" % main._screen.title)
	Settings.set_value("display", "menu_style", "modern")
	c.transfers = kept[0]
	c.boards = kept[1]
	c.save(C26Career.slot)


## The owner, 23 Dec: SQUAD to look at players and set the team up, selling under TRANSFERS; left and right along the career page's
## bottom row; its table and fixtures panels open their pages.
func _career_pages() -> void:
	var hub := await _show("c26")
	await _frames(2)
	var bottom: Array = ["exit"] + hub.top_buttons.map(func(b): return String(b[0]))
	hub._focus = "exit"
	var seen := []
	for i in bottom.size():
		seen.append(hub._focus)
		_action(hub, "ui_right")
	_check(seen.size() == bottom.size() and bottom.all(func(id): return id in seen) and hub._focus == "exit", "right from EXIT: the day's choices, and round again (%s)" % [seen])
	_action(hub, "ui_left")
	_check(hub._focus == bottom[-1], "left from EXIT: round to the furthest right (%s)" % hub._focus)
	# The bookmakers' predictions (30 Dec): once as the season begins, each division and cup, then from TABLES.
	var tipped: C26Career = C26Career.current(C26Career.slot)
	C26Tips.note(tipped, false)
	if int(tipped.season.s.day) <= 1:
		await _show("c26")
		_check(main._current == "c26_tips", "a new season opens with the predictions (%s)" % main._current)
		main._screen.chosen.emit("exit")
		await _frames(2)
		_check(main._current == "c26" and main._screen.title != "", "CONTINUE goes on to the career (%s)" % main._current)
	await _show("c26_table")
	_check(main._screen.buttons.any(func(b): return b[0] == "tips"), "the tables have PREDICTIONS")
	main._screen.chosen.emit("tips")
	await _frames(2)
	_check(main._current == "c26_tips" and main._screen.rows.size() > 10, "and it opens them (%s)" % main._current)
	for at in tipped.season.s.divisions.size() + C26Tips.cups(tipped).size():
		main._screen.chosen.emit("other:%d" % at)
		await _frames(1)
		_check(main._screen.rows.size() > 8 and main._screen.rows.all(func(r): return String(r.text) != ""), "predictions: %s" % main._screen.title)
	main._screen.chosen.emit("exit")
	await _frames(2)
	_check(main._current == "c26_table", "and back to the tables (%s)" % main._current)
	_button_rows()
	for pair in [["panel:table", "c26_table"], ["panel:fixtures", "c26_fixtures"], ["panel:news", "c26_news"], ["news", "c26_news"]]:
		hub = await _show("c26")
		await _frames(2)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = hub._rect_of(pair[0]).get_center()
		hub._gui_input(click)
		await _frames(1)
		_check(main._current == pair[1], "a click on %s opens %s (%s)" % [pair[0], pair[1], main._current])
		main._screen.chosen.emit("exit")
		await _frames(2)
		_check(main._current == "c26" and main._screen._focus == pair[0], "and back on it (%s)" % main._screen._focus)
	var c: C26Career = C26Career.current(C26Career.slot)
	await _news_page(c)
	var fx := await _show("c26_fixtures")
	var league: Dictionary = c.season.s.divisions[c.division_index()]
	_check(fx.rows.size() >= league.rounds.filter(func(r): return r.matches.any(func(x): return x.home == c.club or x.away == c.club)).size() and fx.rows.filter(func(r): return r.get("mine", false)).size() <= 1, "all the club's matches (%d)" % fx.rows.size())
	_check(C26View.cups_ahead(c).all(func(f): return fx.rows.any(func(r): return String(r.text).contains(String(f.comp)))), "and the cup rounds to come (%d)" % C26View.cups_ahead(c).size())
	var sq := await _show("c26_squad")
	_check(not sq.buttons.any(func(b): return b[0] in ["sell", "loan_out", "keep"]), "nothing to sell with on SQUAD")
	sq.row_chosen.emit(1)
	await _frames(1)
	_check(main._current == "c26_player" and main._screen.rows.any(func(r): return String(r.get("text", "")) == "CAREER") and not main._screen.top_buttons.any(func(b): return b[0] in ["list_sale", "list_loan", "price_up"] or String(b[0]).begins_with("sign:")) and main._screen.buttons.map(func(b): return b[0]) == ["seasons", "back"], "a click on a player: his skills and seasons, nothing to sell him with")
	main._screen.chosen.emit("back")
	await _frames(1)
	main._screen.chosen.emit("team")
	await _frames(1)
	var page = main._screen
	_check(main._current == "c26_team" and page.team != null and page.team.lineup().size() == 11, "TEAM & TACTICS opens the team")
	await _assistant_report(C26Career.current(C26Career.slot))
	await _show("c26_team")
	page = main._screen
	# The reserves are in the list too, down past the bench (31 Dec), and one can be swapped in from his statistics.
	_check(page._squad.size() == C26Market.squad(c, c.club).players.size() and page._squad.size() > 16, "all the squad in the list (%d)" % page._squad.size())
	page._hover = "sq0"
	for i in page._squad.size() - 1:
		page._move("ui_down")
	_check(page._hover == "sq%d" % (page._squad.size() - 1) and page._areas().any(func(a): return a[1] == page._hover), "down to the last reserve, in sight (%s)" % page._hover)
	page._press(page._hover)
	_check(page._stats_player == page._squad[-1], "a reserve chosen: his statistics")
	page._press("swap")
	_check(page._selected == page._squad[-1] and page._hover.begins_with("pk"), "SWAP HIM: picked up on PICK PLAYERS")
	page._press("pk_ok")
	page._hover = "sq%d" % (page._squad.size() - 1)
	page._move("ui_down")
	_check(page._hover == "tactic_l", "past the last: the tactic (%s)" % page._hover)
	page._move("ui_up")
	_check(page._hover == "sq%d" % (page._squad.size() - 1), "and back up to him (%s)" % page._hover)
	var tactic: int = page.team.default_tactic
	page._press("tactic_r")
	var men: Array = page._squad.filter(func(p): return p.position != 0 and not page.own_out.has(p.name.to_upper()))
	var starts: TeamFile.Player = men.filter(func(p): return p.shirt <= 11)[0]
	var sits: TeamFile.Player = men.filter(func(p): return p.shirt > 11)[0]
	page._press("pick")
	page._pick(page._picks.find(starts))
	page._pick(page._picks.find(sits))
	page._press("pk_ok")
	# The player's own tactic (23 Dec): a man picked up with the pad, moved, put down and kept.
	page._press("edit_tactic")
	await _frames(1)
	var editor: TacticEditor = page.get_children().filter(func(n): return n is TacticEditor)[0]
	editor._age = 1.0
	editor._at = "with8"
	var stood: Vector2 = editor._spot("with8")
	await _press("ui_accept")
	Input.action_press("ui_down")
	await get_tree().create_timer(0.3).timeout
	Input.action_release("ui_down")
	await _press("ui_accept")
	_check(editor._held == "" and editor._spot("with8").y > stood.y + 30.0, "a man carried back with the pad (%s to %s)" % [stood, editor._spot("with8")])
	await _press("ui_accept")
	editor._put("with8", Vector2(456, 700))
	await _press("ui_cancel")
	_check(editor._held == "" and editor._spot("with8").y < 1392.0 and editor._spot("with8") != Vector2(456, 700), "B puts him back where he was")
	editor.press("save")
	await _frames(2)
	_check(page.team.default_tactic == TacticList.MINE and TacticList.name_of(TacticList.MINE) == "MY TACTIC 1" and page.team.lineup().size() == 11, "kept as MY TACTIC 1, and the team plays it")
	page._press("ok")
	await _frames(1)
	var now := C26Squads.to_team(C26Market.squad(C26Career.load_slot(C26Career.slot), c.club))
	_check(main._current == "c26_squad" and now.default_tactic != tactic and now.lineup().any(func(p): return p.name == sits.name) and not now.lineup().any(func(p): return p.name == starts.name), "the swap and the tactic are kept in the career (%s for %s)" % [sits.name, starts.name])


## v2 (20 Dec): clubs looked through by division and abroad, players found by any skill, free players' pages, and up or
## down held.
func _transfer_search() -> void:
	# 22 Dec: who's watching the player chosen, and not for sale at any price, on the squad page and his own.
	await _career_pages()
	var squad_c = C26Career.load_slot(C26Career.slot)
	var free_man: int = C26Market.squad(squad_c, squad_c.club).players.find_custom(func(p): return not C26Moves.on_loan(p))
	var tr0 := await _show("c26_transfers")
	tr0.chosen.emit("squad")
	await _frames(1)
	_check(main._current == "c26_sell", "TRANSFERS, YOUR SQUAD: the page to sell from")
	main._screen.row_chosen.emit(main._screen.rows.find_custom(func(r): return String(r.text).contains(String(C26Market.squad(squad_c, squad_c.club).players[free_man].name))))
	await _frames(1)
	_check(main._current == "c26_player" and main._screen.rows.any(func(r): return String(r.get("text", "")).contains("WATCH")), "a player chosen there: his page says who's watching him")
	main._screen.chosen.emit("back")
	await _frames(1)
	_check(main._current == "c26_sell", "and back")
	main._c26_open_player(squad_c, squad_c.club, free_man, "c26_sell")
	await _frames(1)
	main._screen.chosen.emit("keep")
	await _frames(1)
	_check(main._screen.top_buttons.any(func(b): return b[1] == "LET CLUBS BID"), "NOT FOR SALE marks him, and the button undoes it")
	await _show("c26_sell")
	_check(main._screen.rows.any(func(r): return String(r.text).contains("NOT FOR SALE")), "the list shows it too")
	main._c26_open_player(squad_c, squad_c.club, free_man, "c26_sell")
	await _frames(1)
	main._screen.chosen.emit("keep")
	await _frames(1)
	_check(main._screen.top_buttons.any(func(b): return b[1] == "NOT FOR SALE"), "clubs may bid again")
	main._c26_search = ""
	main._c26_typing = false
	var t := await _show("c26_transfers")
	t.chosen.emit("clubs")
	await _frames(1)
	var first: int = main._screen.rows.size()
	_check(main._current == "c26_clubs" and first >= 18 and first <= 24, "VIEW CLUBS shows a division's clubs (%d)" % first)
	main._screen.chosen.emit("division:%d" % (main._screen.drops.division.options.size() - 1))
	await _frames(1)
	_check(String(main._screen.title).begins_with("CLUBS: SWITZERLAND") and main._screen.rows.size() > 5, "and a league abroad's (%s, %d)" % [main._screen.title, main._screen.rows.size()])
	main._screen.row_chosen.emit(0)
	await _frames(1)
	_check(main._current == "c26_clubview" and main._screen.rows.size() > 11, "its squad opens")
	t = await _show("c26_filters")
	for k in 8:
		_check(String(t.rows[k].text) == main._C26_SKILLS[k] + ":  ANY", "a search by %s" % main._C26_SKILLS[k])
	for n in 7:                                     # PASSING 180 or more
		main._screen.row_chosen.emit(4)
		await _frames(1)
	_check(main._screen._focus_row == 4 and String(main._screen.rows[4].text) == "PASSING:  180 OR MORE", "the highlight stays on the line being changed")
	var c := C26Career.load_slot(C26Career.slot)
	var found := C26Market.for_sale(c, -1, -1, "", main._c26_filter_values())
	_check(found.size() > 0 and found.all(func(e): return int(e.player.skills[4]) >= 180), "only good passers are found (%d)" % found.size())
	_check(found.any(func(e): return C26Abroad.has(c, e.club)), "abroad too")
	for k in 8:
		var by := C26Market.for_sale(c, -1, -1, "", {"sort": C26Market.SKILLS[k]})
		_check(by.size() > 1000 and int(by[0].player.skills[k]) >= int(by[50].player.skills[k]) and int(by[50].player.skills[k]) >= int(by[-1].player.skills[k]), "sorted by %s" % C26Market.SKILLS[k])
	var young := C26Market.for_sale(c, -1, -1, "", {"max_age": 21, "sort": "youngest"})
	_check(young.size() > 0 and young.all(func(e): return C26Ages.age(e.player) <= 21), "21 or younger (%d)" % young.size())
	main._screen.chosen.emit("done")
	await _frames(1)
	_check(main._screen.columns.any(func(x): return x.title == "PASSING"), "the skill asked for has a column")
	main._c26_div = -1
	t = await _show("c26_filters")
	t.chosen.emit("clear")
	await _frames(1)
	_check(main._c26_filters_active() == 0, "CLEAR ALL clears the skills")
	if C26Contracts.has(c):
		var p: Dictionary = C26Market.squad(c, c.club).players[-1].duplicate(true)
		p.name = "FREE FELLOW"
		c.free.append(p)
		c.save(C26Career.slot)
		t = await _show("c26_free")
		t.row_chosen.emit(0)
		await _frames(1)
		_check(main._current == "c26_freeplayer" and main._screen.rows.any(func(r): return String(r.get("cells", [{}])[0].get("text", "") if r.has("cells") else "") == "KEEPING"), "a free player's page shows his skills")
		main._screen.chosen.emit("back")
		await _frames(1)
		_check(main._current == "c26_free", "and back")
	# Up or down held.
	t = await _show("c26_transfers")
	var hold: Node = main.get_children().filter(func(n): return n.get_script() == preload("res://scripts/ui/hold_repeat.gd"))[0]
	hold.set_process(false)
	var was: int = t._focus_row
	hold.step(0.02, false, true)
	for n in 10:
		hold.step(0.03, false, true)
	_check(t._focus_row == was, "down just pressed: nothing more yet")
	for n in 30:
		hold.step(0.03, false, true)
	var down: int = t._focus_row
	_check(down >= was + 6, "down held goes on (%d rows)" % (down - was))
	hold.step(0.03, false, false)
	for n in 40:
		hold.step(0.03, true, false)
	_check(t._focus_row < down and not Input.is_action_pressed("ui_up"), "up held goes back, and nothing is left held")
	hold.step(0.03, false, false)
	hold.set_process(true)
	await _pad_pages()


## The career's pages with a pad (the owner, 20 Dec: "a bit confusing when using a joypad"), and the career kept in memory.
func _pad_button(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _pad_pages() -> void:
	main._c26_div = 0
	main._c26_rows.clear()
	await _show("c26")
	await _press("ui_down")
	main._screen._focus = "transfers"
	var t := await _show("c26_transfers")
	_check(t._focus_row == 0, "the transfers open on the first row")
	# One push of the stick, told in many steps, is one row.
	for v in [0.2, 0.45, 0.55, 0.7, 0.8, 0.95, 1.0, 1.0, 0.9, 0.6, 0.4, 0.1, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.axis = JOY_AXIS_LEFT_Y
		e.axis_value = v
		Input.parse_input_event(e)
		await _frames(1)
	_check(t._focus_row == 1, "a push of the stick is one row (%d)" % t._focus_row)
	await _pad_button(JOY_BUTTON_DPAD_DOWN)
	_check(t._focus_row == 2, "and the D-pad too (%d)" % t._focus_row)
	await _pad_button(JOY_BUTTON_RIGHT_SHOULDER)
	_check(t._focus_row == 2 + t.visible_rows() and t._focus_row >= t.scroll and t._focus_row < t.scroll + t.visible_rows(), "RB goes a page down, in sight (%d)" % t._focus_row)
	await _pad_button(JOY_BUTTON_LEFT_SHOULDER)
	_check(t._focus_row == 2, "LB back up (%d)" % t._focus_row)
	for n in 3:
		await _pad_button(JOY_BUTTON_DPAD_UP)
	_check(t._focus_row == -1 and t._focus_button == 0, "up past the first row: the buttons above")
	await _pad_button(JOY_BUTTON_DPAD_LEFT)
	_check(t._focus_button == t.top_buttons.size() - 1, "left goes round the same bar")
	await _pad_button(JOY_BUTTON_DPAD_DOWN)
	_check(t._focus_row == 0, "down: the row it left (%d)" % t._focus_row)
	await _pad_button(JOY_BUTTON_DPAD_RIGHT)
	_check(t._focus_row == -1 and t._focus_button == t.top_buttons.size(), "right from a row: the first button below")
	await _pad_button(JOY_BUTTON_DPAD_UP)
	_check(t._focus_row == 0 and t.scroll == 0, "up: the row again")
	t._focus_row = t.rows.size() - 1
	t.scroll = t.rows.size() - t.visible_rows()
	await _pad_button(JOY_BUTTON_DPAD_DOWN)
	_check(t._focus_row == -1 and t._focus_button >= t.top_buttons.size(), "down past the last row: the buttons below")
	await _pad_button(JOY_BUTTON_B)
	_check(main._current == "c26" and main._screen._focus == "transfers", "B: the career's page, on TRANSFERS (%s)" % main._screen.get("_focus"))
	# A choice on a page leaves the highlight where it is.
	var sq := await _show("c26_squad")
	for n in 5:
		await _pad_button(JOY_BUTTON_DPAD_DOWN)
	var row: int = sq._focus_row
	await _pad_button(JOY_BUTTON_A)
	_check(main._current == "c26_player", "a player chosen in the squad: his page")
	await _pad_button(JOY_BUTTON_B)
	_check(main._current == "c26_squad" and main._screen._focus_row == row, "B: the squad again, still on him (%d, %d)" % [row, main._screen._focus_row])
	await _show("c26")
	var res := await _show("c26_results")
	res._focus_row = -1
	res._focus_button = 2   # the league, PREVIOUS, NEXT
	await _pad_button(JOY_BUTTON_A)
	_check(main._current == "c26_results" and main._screen._focus_button == 2, "NEXT stays on NEXT")
	await _results_page()
	# The career kept in memory: the same one until its file changes.
	var kept := C26Career.current(C26Career.slot)
	_check(kept == C26Career.current(C26Career.slot), "read once")
	kept.budget += 1000
	kept.save(C26Career.slot)
	_check(C26Career.load_slot(C26Career.slot).budget == kept.budget and C26Career.current(C26Career.slot) == kept, "a change is saved")
	var other := C26Career.load_slot(C26Career.slot)
	other.budget += 1000
	other.save(C26Career.slot)   # a match's result is saved by a copy of its own
	_check(C26Career.current(C26Career.slot) != kept and C26Career.current(C26Career.slot).budget == other.budget, "another copy's save is read afresh")
	# Transfer talks (the owner, 20 Dec): SELL lists him, it doesn't sell him; a bid is sent and answered later.
	var c: C26Career = C26Career.current(C26Career.slot)
	var sqd := await _show("c26_sell")
	var players: Array = C26Market.squad(c, c.club).players
	var spare := -1
	for i in players.size():
		if int(players[i].shirt) > 11 and C26Deals.listing(c, String(players[i].name)).is_empty() and not C26Market.settled(c, players[i]):
			spare = i
	var count := players.size()
	sqd.row_chosen.emit(sqd.rows.find_custom(func(r): return String(r.text).contains(String(players[spare].name))))
	await _frames(2)
	c = C26Career.current(C26Career.slot)
	var who := String(C26Market.squad(c, c.club).players[spare].name)
	_check(main._current == "c26_player" and C26Deals.listing(c, who).is_empty() and main._screen.footer[1].contains("YOUR PRICE"), "choosing him opens his page to set a price: %s" % main._screen.footer[1])
	# A new contract: one drop-down of how long (31 Dec), and he goes away to think.
	for i in players.size():
		if C26Contracts.contract_refusal(c, players[i], c.year + 2) == "" and i != spare:
			var until := int(players[i].until)
			main._c26_open_player(c, c.club, i, "c26_sell")
			await _frames(2)
			_check(main._screen.top_buttons.size() <= 7 and main._screen.drops.has("contract") and main._screen.drops.contract.options.size() >= 2, "one button for a new contract (%d in the row)" % main._screen.top_buttons.size())
			main._screen.chosen.emit("contract:1")
			await _frames(2)
			c = C26Career.load_slot(C26Career.slot)
			var asked: Dictionary = C26Market.squad(c, c.club).players[i]
			_check(int(asked.until) == until and C26Contracts.thinking(c, asked) and main._screen.footer[1].contains("ANSWER") and not main._screen.drops.has("contract"), "he'll think about it: %s" % main._screen.footer[1])
			break
	c = C26Career.current(C26Career.slot)
	main._c26_open_player(c, c.club, spare, "c26_sell")
	await _frames(2)
	var worth := C26Deals.worth(c, C26Market.squad(c, c.club).players[spare])
	main._screen.chosen.emit("price_up")
	await _frames(2)
	_check(main._c26_ask > worth and C26Deals.listing(C26Career.current(C26Career.slot), who).is_empty(), "RAISE PRICE before listing: %d over %d" % [main._c26_ask, worth])
	main._screen.chosen.emit("price_down")
	await _frames(2)
	main._screen.chosen.emit("price_down")
	await _frames(2)
	var ask: int = main._c26_ask
	_check(ask < worth, "and LOWER PRICE under what he's worth: %d" % ask)
	main._screen.chosen.emit("list_sale")
	await _frames(2)
	c = C26Career.current(C26Career.slot)
	_check(int(C26Deals.listing(c, who).get("price", 0)) == ask and C26Market.squad(c, c.club).players.size() == count, "TRANSFER LIST at your price: %s" % main._c26_note)
	await _show("c26_sell")
	_check(main._screen.rows.any(func(r): return r.has("cells") and String(r.cells[-1].get("text", "")).contains("FOR SALE")), "the squad shows him for sale")
	main._c26_open_player(c, c.club, spare, "c26_sell")
	await _frames(2)
	var price: int = int(C26Deals.listing(c, who).price)
	main._screen.chosen.emit("price_up")
	await _frames(2)
	_check(int(C26Deals.listing(C26Career.current(C26Career.slot), who).price) > price and main._screen.footer[1].contains("ASKING"), "RAISE PRICE: %s" % main._screen.footer[1])
	main._screen.chosen.emit("list_sale")
	await _frames(2)
	_check(C26Deals.listing(C26Career.current(C26Career.slot), who).is_empty(), "and off the list again")
	if C26Market.window_open(int(c.season.s.day)) and C26Market.window_open(int(c.season.s.day) + 1):
		var e: Dictionary = C26Market.for_sale(c, -1, -1, "", {"available": true, "max_price": "budget"})[0]
		main._c26_open_player(c, e.club, e.index, "c26_transfers")
		await _frames(2)
		main._screen.chosen.emit("offer")
		await _frames(2)
		c = C26Career.current(C26Career.slot)
		_check(not C26Deals.waiting(c, String(e.player.name)).is_empty() and main._current == "c26_player" and main._screen.footer[1].contains("ANSWER"), "OFFER sends the bid: %s" % main._screen.footer[1])


func _cup_ties_won(c: C26Career) -> int:
	var n := 0
	for cup in c.season.s.cups.values():
		for r in cup.rounds:
			for t in r.ties:
				if String(t.winner) != "":
					n += 1
	return n


func _two_updates() -> Array:   # the least a replay can be
	return [{"list": {}, "camera": Vector2.ZERO, "frame": 0}, {"list": {}, "camera": Vector2.ZERO, "frame": 1}]


func _replays() -> void:
	var path := ReplayStore.save(_two_updates(), "c26_first_division.tms:North London Red", "c26_first_division.tms:West London Blue", "norm", [2, 1])
	_check(FileAccess.file_exists(path), "a replay is saved")
	_check(ReplayStore.list().has(path), "the replay is listed")
	var d := ReplayStore.load_file(path)
	_check(d.get("home", "") == "c26_first_division.tms:North London Red" and d.get("score", []) == [2, 1], "the replay loads back")
	var page := await _show("replays")
	_check(page.get("rows") != null and page.rows.size() == 1 and "North London Red v West London Blue" in String(page.rows[0].text), "the Replays page lists it (%s)" % [page.get("rows")])
	page.row_chosen.emit(0)
	await _frames(2)
	_check(main._replay_sel == 0 and main._screen.rows[0].get("mine", false), "choosing a replay marks it")
	main._screen.chosen.emit("delete")
	await _frames(2)
	_check(ReplayStore.list().is_empty(), "DELETE removes it")
	ReplayStore.save(_two_updates(), "c26_first_division.tms:North London Red", "c26_first_division.tms:West London Blue", "norm", [2, 1])


func _options() -> void:
	var o := await _show("original_options")
	_check(o.get_script() == main.OptionsScreen, "OPTIONS opens from the main menu")
	# One page with everything once (30 Dec), its groups, search and explanations (18 Dec: "hard to read and find anything").
	var length: OptionButton = o._controls["match/length"][0]
	length.select(3)
	length.item_selected.emit(3)
	_check(int(Settings.get_value("match", "length")) == 3 and OriginalAssets.match_length_option == 3, "a choice is saved, and is the next match's (length 2 x 10)")
	o.change("match/length", 1)
	var showing := func() -> Array: return o._sections.filter(func(x): return x.panel.visible).map(func(x): return x.name)
	var total := 0
	for k in o._sections.size():
		o._open(k)
		total += o._sections[k].rows.size()
		_check(showing.call() == [o._sections[k].name], "only the group %s shows" % o._sections[k].name)
	_check(total >= 110, "every option is in a group (%d)" % total)
	var play: int = o._sections.map(func(x): return x.name).find("Team play")
	o._open(play)
	await _frames(2)
	var tab: Button = o._tabs.get_child(play)
	tab.grab_focus()
	var beside := tab.find_valid_focus_neighbor(SIDE_RIGHT)
	_check(beside != null and o._sections[play].panel.is_ancestor_of(beside), "pad: right goes from the group to its options")
	_check(beside != null and beside.find_valid_focus_neighbor(SIDE_LEFT) == tab, "and left back to the group")
	var out: CheckBox = o._controls["match/keeper_rush"][0]
	out.grab_focus()
	_check(o._help.text.begins_with("They come out. They run out to meet"), "the option in hand is explained")
	var was := bool(Settings.get_value("match", "keeper_rush"))
	out.button_pressed = not was
	_check(bool(Settings.get_value("match", "keeper_rush")) != was, "and changes its setting")
	out.button_pressed = was
	o._search.text = "goalkeepers penalties"
	o._filter()
	_check(showing.call() == ["Set pieces"] and o._sections[3].rows.filter(func(r): return r.row.visible).size() == 1, "search finds one option by two words")
	_check(o._sections[3].parts.filter(func(p): return p.label.visible).size() == 1 and o._sections[3].title.visible, "under its own heading, with its group's name")
	_check(o._sections[3].panel.is_ancestor_of(o._search.find_valid_focus_neighbor(SIDE_BOTTOM)), "down from the search goes to what was found")
	o._search.text = "zzz"
	o._filter()
	_check(showing.call().is_empty() and o._none.visible, "and says when nothing is found")
	o._open(0)
	# One that does nothing as things are set is greyed.
	var bar: Control = o._controls["match/bar_alpha"][1]
	o.change("match/hud", "floating")
	_check(bar.modulate.a < 1.0, "the score bar's option is greyed without the bar")
	o.change("match/hud", "bar")
	_check(bar.modulate.a == 1.0, "and not with it")
	o.change("match/hud", "floating")
	for way in [["original_options", "title"], ["options", "extras"], ["league_options", "league_design"], ["cup_options", "cup_design"]]:
		var page := await _show(way[0])
		_check(page.get_script() == main.OptionsScreen and page.theme != null, "the same page from %s" % way[1])
		page.back.emit()
		await _frames(2)
		_check(main._current == way[1], "and back there (%s)" % main._current)
	await _show("original_options")
	# CONTROLS (18 Dec): its button, a key of the player's own added and cleared, and back.
	main._screen.controls.emit()
	await _frames(2)
	_check(main._current == "controls", "CONTROLS opens the controls page")
	for want in [KEY_T, KEY_BACKSPACE]:
		main._screen._press("up")
		var k := InputEventKey.new()
		k.physical_keycode = want
		k.pressed = true
		main._screen._input(k)
		_check(Settings.get_value("keys", "up") == ([KEY_T] if want == KEY_T else []), "a key added, then cleared (%s)" % [Settings.get_value("keys", "up")])
	main._screen._press("back")
	await _frames(2)
	_check(main._current == "original_options", "and back to OPTIONS from the controls")
	Settings.set_value("display", "menu_animation", false)
	_check(StadiumPage.moving() and not ModernStyle.animated(), "the backgrounds move with the menus' own movement off")
	Settings.set_value("display", "menu_animation", true)
	Settings.set_value("display", "moving_backgrounds", false)
	_check(not StadiumPage.moving() and ModernStyle.animated(), "and stand still by their own option")
	Settings.set_value("display", "moving_backgrounds", true)
	var pictures := StadiumPage.all()
	_check(pictures.size() >= 20 and pictures.all(func(n): return ResourceLoader.exists("res://art/menu/%s.png" % n)), "%d backgrounds, each with its picture" % pictures.size())
	for hour in [6, 13, 18, 23]:
		var seen := {}
		for turn in 6:
			seen[StadiumPage.which("stadium", turn * StadiumPage.CHANGE + 1.0, hour)] = true
		_check(seen.size() >= 5 and seen.keys().all(func(n): return n in StadiumPage.TIMES[StadiumPage.time_of_day(hour)]), "the clock's pictures at %d o'clock, one after another" % hour)
	for pair in [["North London Red", "Amarater Stadium"], ["Black Country Gold", "Colinead"], ["West London Hoops", "Portus Road"], ["Sussex Red", "Briandield Stadium"], ["Nowhere Town", ""]]:
		_check(StadiumNames.of(pair[0]) == pair[1], "%s play at %s" % pair)
	# The S of GOALS! is shaded row by row as the L beside it is (30 Dec: its top was speckled with the G's rim).
	var disk_logo: Image = Ilbm.decode(GameData.read("goal.iff")).to_image(true)
	disk_logo.convert(Image.FORMAT_RGBA8)
	var shades := GoalsLogo._row_fills(disk_logo)
	var odd_rows := []
	for y in range(3, 53):
		var lx := 211 - int(round((y - 3) * 0.46))   # inside the L's upright, clear of its rim
		var pair := [disk_logo.get_pixel(lx, y), disk_logo.get_pixel(lx + 1, y)]
		# Either way round: the disk's own letters start their dots a pixel apart on some rows.
		if not shades.has(y) or (shades[y] != pair and shades[y] != [pair[1], pair[0]]):
			odd_rows.append(y)
	_check(odd_rows.is_empty(), "the S of the logo is shaded as the L is %s" % [odd_rows])
	_check(main._screen._controls["display/menu_background"][0].item_count == pictures.size() + 4, "every background can be chosen")
	var first := StadiumPage.today()
	_check(first in pictures and StadiumPage.which("random", 500.0, 13) == first and FileAccess.get_file_as_string(StadiumPage.LAST) == first, "one picture for as long as the game is open (%s)" % first)
	var next := {}
	for k in 300:
		next[StadiumPage.another(first)] = true
	_check(not next.has(first) and next.size() == pictures.size() - 1, "the next start shows any of the others (%d)" % next.size())
	var strengths: CheckBox = main._screen._controls["teams/club_strengths"][0]
	strengths.button_pressed = false
	_check(not bool(Settings.get_value("teams", "club_strengths")) and _rating_is_skills(),
		"Club strengths off: the reference is off")
	strengths.button_pressed = true
	_check(bool(Settings.get_value("teams", "club_strengths")), "and back on")
	main._screen.change("display/menu_style", "original")
	await _frames(3)
	_check(Settings.get_value("display", "menu_style") == "original" and main._screen.get_script() == main.AmigaOptions, "Menu style ORIGINAL shows the original OPTIONS at once")
	main._screen._press(Vector2i(main._screen.ROWS.size(), 2))
	await _frames(3)
	_check(Settings.get_value("display", "menu_style") == "modern" and main._screen.get_script() == main.OptionsScreen,
		"MODERN on the original OPTIONS brings the modern menus back")
	Settings.set_value("display", "menu_style", "modern")
	var extras := await _show("extras")
	_check(extras.get("items") != null and extras.items.size() == 10, "the modern extras page (with LAN friendly and Export and import teams)")
	extras.chosen.emit("replays")
	await _frames(2)
	_check(main._current == "replays", "extras: Replays opens")
	var c26 := await _show("c26_menu")
	_check(c26.get("items") != null and c26.items.any(func(it): return it.id == "continue"), "the modern 2026/27 menu")


## With the reference off, a 2026/27 team's rating is its skills' (no spread, no adjusting).
func _rating_is_skills() -> bool:
	var teams := Teams.load_file("c26_first_division.tms")
	if teams.is_empty():
		return true
	var t: TeamFile.Team = teams[0]
	return TeamCatalogue.rating(t, "c26_first_division.tms:" + t.name) == TeamCatalogue.skills_rating(t)


## v2 (owner, 24 Dec): the players for sale have their faces and countries, the same face as on the pitch; his page too.
func _faces_in(tr, c: C26Career) -> void:
	var men: Array = tr.rows.filter(func(r): return r.has("who"))
	_check(men.size() > 50 and men.size() == tr.rows.filter(func(r): return String(r.get("text", "")).contains("ASKING")).size(), "every player for sale has a face to show (%d)" % men.size())
	_check(men.all(func(r): return r.cells[1].get("who") == r.who and String(r.who.player.name) == String(r.cells[1].text)), "his own")
	var known := men.filter(func(r): return String(r.who.nation) != "").size()
	_check(known > men.size() * 0.9, "nearly all have a country (%d of %d)" % [known, men.size()])
	_check(men.slice(0, 40).all(func(r): return PlayerFaces.of(r.who) != null), "the faces are drawn")
	var same := 0
	var tried := 0
	for e in C26Market.for_sale(c, -1, -1).slice(0, 60):
		var sq := C26Market.squad(c, e.club)
		var team := C26Squads.to_team(sq)
		var w := PlayerFaces.who(e.player, sq)
		var there: Array = team.players.filter(func(q): return q.name == String(e.player.name))
		tried += 1
		if int(e.player.position) == 0:
			same += int(there[0].look == w.player.look and w.team == team.name)
		else:
			same += int(PlayerFaces.head(there[0], PlayerFaces.shirt_of(team), team.name) == PlayerFaces.of(w))
	_check(tried == 60 and same == tried, "the face and shirt of the match squad (%d of %d)" % [same, tried])


## A row's words are one size, big enough to read, and fit their buttons and the row (1 Jan 2027).
## The results of one competition at a time, and the highlighted one's details (the owner, 2 Jan 2027).
func _results_page() -> void:
	var c: C26Career = C26Career.current(C26Career.slot)
	var groups := C26View.result_groups(c)
	var own := "league:" + String(c.season.s.divisions[c.division_index()].name)
	main._c26_results_of = ""
	main._c26_day = -1
	await _show("c26_results")
	_check(main._c26_results_of == own, "results open on your own division (%s)" % main._c26_results_of)
	var seen := 0
	for at in groups.size() + 1:
		main._screen.chosen.emit("league:%d" % at)
		await _frames(1)
		var list = main._screen
		var played: Array = list.rows.filter(func(r): return r.has("m"))
		var heads: Array = list.rows.filter(func(r): return r.get("heading", false))
		seen += played.size()
		if at == 0:
			_check(played.size() > 0 and list.details, "all competitions: %d results" % played.size())
			continue
		var days := C26View.result_days(c, groups[at - 1].group)
		_check(days.is_empty() and played.is_empty() or heads.size() == 1 and played.size() > 0 and main._c26_day in days, "%s: only its own results (%d)" % [groups[at - 1].name, played.size()])
		_check(played.all(func(r): return int(r.m.crowd) > 0 and (r.m.details.goals as Array).size() <= int(r.m.hg) + int(r.m.ag) and (r.m.details.motm as Array).size() == 2), "each with a crowd and a man of the match")
	_check(seen > 0, "%d results seen" % seen)
	main._screen.chosen.emit("league:0")
	await _frames(2)
	var list = main._screen
	_check(list._focus_row == -1 and list._shown >= 0 and list.rows[list._shown].has("m"), "a league chosen: no row highlighted, the first result's details shown")
	list._focus_button = 0   # where the drop-down leaves it
	list._keys(_pressed("ui_down"))
	await _frames(2)
	var row: int = list._focus_row
	_check(row >= 0 and list._shown == row and list.rows[row].has("m"), "down: the first result, and its details")
	list._keys(_pressed("ui_down"))
	await _frames(2)
	_check(list._focus_row > row and list._shown == list._focus_row, "down: the next one's")
	list._keys(_pressed("ui_right"))
	await _frames(2)
	_check(list._focus_row == -1 and list._focus_button >= list.top_buttons.size() and list._shown > row, "on a button the last one's stay")
	Settings.set_value("display", "menu_style", "original")
	main._c26_results_of = "all"
	await _show("c26_results")
	main._screen.chosen.emit("league")
	await _frames(1)
	_check(main._c26_results_of == groups[0].group and main._screen.rows.size() > 0, "original style: the button goes on to the next league")
	Settings.set_value("display", "menu_style", "modern")


## Every row of buttons has words of one size, on every page (the owner, 2 Jan 2027: "can you check this on all pages"): all those drawn while
## the pages above were gone through, then the modern pages again in windows of other shapes.
var _drawn := {}      # page and height on it -> [frame, {words: size}]
var _uneven := {}     # "page: words size, ..." once each
var _drawn_n := 0
func _button_drawn(page: CanvasItem, r: Rect2, words: String, px: int) -> void:
	_drawn_n += 1
	var key := "%d:%d" % [page.get_instance_id(), roundi(r.get_center().y)]
	var now := Engine.get_process_frames()
	if not _drawn.has(key) or _drawn[key][0] != now:
		_drawn[key] = [now, {}]
	var row: Dictionary = _drawn[key][1]
	row[words] = px
	if row.values().min() != row.values().max():
		var at := "%s (%s) %s" % [main._current, String(page.get_script().resource_path).get_file(), page.get_viewport_rect().size]
		_uneven[at] = ", ".join(row.keys().map(func(w): return "%s %d" % [w, row[w]]))


func _one_size() -> void:
	Settings.set_value("display", "menu_style", "modern")
	var pages := ["title", "extras", "quit", "practice", "single", "picker", "picker_league", "league", "league_design", "league_table", "cup", "cup_design", "cup_table", "comp_teams", "real_country",
		"real_comp", "real_division", "real_club", "league_end", "controls", "replays", "c26_menu", "c26_club", "c26_club_div", "c26_club_list", "c26_club_preview", "import_data", "c26", "c26_table", "c26_tips",
		"c26_cups", "c26_results", "c26_squad", "c26_assistant", "c26_sell", "c26_team", "c26_fixtures", "c26_ins_outs", "c26_news", "c26_deals", "c26_transfers", "c26_filters", "c26_player", "c26_clubs", "c26_clubview",
		"c26_scorers", "c26_stadium", "c26_ground", "c26_board", "c26_finances", "c26_money", "c26_wishlist", "c26_free", "c26_contracts", "c26_history", "c26_stats", "c26_seasons", "c26_club_season", "c26_jobs",
		"match_screen", "intl", "intl_pick", "intl_table"]
	for shape in [Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1024, 768), Vector2i(1920, 1080)]:
		get_window().size = shape
		await _frames(2)
		for s in pages:
			var page := await _show(s)
			if s == "match_screen":
				page._open_squad(0)
				await _frames(2)
				var squad = page.get_child(-1)
				for id in ["pick", "done", "edit_tactic"]:
					squad._press(id)
					await _frames(2)
				page._open_advice()
				await _frames(2)
				for n in 2:
					var half = main.ModernMatchScreen.new()
					half.state = 2
					half.can_heat = true
					half.can_change = true
					half.can_advise = true
					half.can_score = n == 0
					main._replace(half)
					await _frames(2)
				var editor := TacticEditor.new()
				editor.set_anchors_preset(Control.PRESET_FULL_RECT)
				main._screen.add_child(editor)
				await _frames(3)
		print("  buttons at %s: %s" % [shape, main._screen.size])
	get_window().size = Vector2i(1280, 800)
	Settings.set_value("display", "menu_style", "original")
	for s in pages:
		var page := await _show(s)
		if page.get_script() == main.C26List and not page._faces.is_empty():   # one squeeze for all, and room for the words in each
			var faces: Array = page._faces
			var fit: bool = faces.all(func(f): return AmigaScreen.words_width(String(f[2]), GoalFont.Style.SMALL_SILVER) * page._squeeze <= f[1].size.x - 3.9 and f[1].end.x <= 303.5 and f[1].position.y > page._row_y(page.visible_rows() - 1) + 8.0)
			var apart := range(1, faces.size()).all(func(i): return not (faces[i][1] as Rect2).grow(1).intersects(faces[i - 1][1]))
			_check(fit and apart and page._squeeze >= 0.5, "%s, original style: words of one size in %d buttons (%.2f)" % [s, faces.size(), page._squeeze])
	Settings.set_value("display", "menu_style", "modern")
	for at in _uneven:
		print("  UNEVEN %s: %s" % [at, _uneven[at]])
	_check(_drawn_n > 500 and _uneven.is_empty(), "each row of buttons has words of one size (%d drawn, %d pages not)" % [_drawn_n, _uneven.size()])


func _button_rows() -> void:
	var hub := ["SQUAD", "TRANSFERS", "NEWS", "TABLES", "CUPS", "RESULTS", "STATS", "STADIUM", "BOARD", "FINANCES", "HISTORY", "JOBS"]
	for a in [[hub, 1200.0, 8.0, INF, 14.0, 17], [["CONTINUE", "MATCH REPORT", "HEATMAP", "TEAM CHANGES", "ASSISTANT", "LATEST SCORES", "QUIT"], 1200.0, 14.0, 240.0, 20.0, 18], [hub + ["NATIONS"], 1200.0, 8.0, INF, 14.0, 16], [["EXIT"], 1100.0, 12.0, 220.0, 20.0, 20],
			[["TEAM & TACTICS", "NEW CONTRACT  ▾", "TRANSFER LIST", "NOT FOR SALE", "LOWER PRICE", "LOAN: EITHER", "EXIT"], 1100.0, 12.0, 220.0, 20.0, 15]]:
		var row := ModernStyle.row(a[0], a[1], a[2], 1.0, a[3], a[4])
		var total: float = row.widths.reduce(func(x, y): return x + y, 0.0) + a[2] * (a[0].size() - 1)
		var fits := range(a[0].size()).all(func(i): return ModernStyle.font().get_string_size(a[0][i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(row.px)).x <= row.widths[i] - 8.0)
		_check(fits and total <= a[1] + 0.5 and row.px >= a[5], "a row of %d buttons: words of %d, %d wide of %d" % [a[0].size(), row.px, total, a[1]])
