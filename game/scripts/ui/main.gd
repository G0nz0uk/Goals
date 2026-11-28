extends Control
## Entry point: import the player's disks first, then the title menu.
## Screens: "import", "title", "teams", "browser". --screen=<name> opens one directly (tests).

const ImportScreen := preload("res://scripts/ui/import_screen.gd")
const AssetBrowser := preload("res://scripts/ui/asset_browser.gd")
const TeamSelect := preload("res://scripts/ui/team_select.gd")
const OptionsScreen := preload("res://scripts/ui/options_screen.gd")
const AmigaOptions := preload("res://scripts/ui/amiga/options_menu.gd")
const LeagueMenu := preload("res://scripts/ui/amiga/league_menu.gd")
const DesignLeague := preload("res://scripts/ui/amiga/design_league.gd")
const LeagueTable := preload("res://scripts/ui/amiga/league_table.gd")
const CareerHub := preload("res://scripts/ui/amiga/career_hub.gd")
## DESIGN LEAGUE's choices while OPTIONS is open from it.
static var _design := {}
const AmigaMainMenu := preload("res://scripts/ui/amiga/main_menu.gd")
const AmigaSingleMatch := preload("res://scripts/ui/amiga/single_match.gd")
const AmigaTeamsPicker := preload("res://scripts/ui/amiga/teams_picker.gd")
const AmigaMatchScreen := preload("res://scripts/ui/amiga/match_screen.gd")

var _screen: Control
var _current := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Settings.apply()
	# Remembered choices become this session's defaults.
	OriginalAssets.pitch_surface = Settings.get_value("match", "pitch")
	if OriginalAssets.pitch_surface == "random":  # Options: RANDOM picks one per match
		OriginalAssets.pitch_surface = "norm"
	OriginalAssets.match_length_option = int(Settings.get_value("match", "length"))
	if OriginalAssets.selected == ["", ""]:
		OriginalAssets.select_teams(Settings.get_value("match", "home"), Settings.get_value("match", "away"))
	var start := "title"
	if ReplayStore.return_screen != "":
		start = ReplayStore.return_screen
		ReplayStore.return_screen = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screen="):
			start = a.substr(9)
		if a == "--match" and GameData.ready_to_play():
			# Straight into a match (exported builds can't take a scene path).
			get_tree().change_scene_to_file.call_deferred("res://scenes/match.tscn")
			return
	_show(start)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			for p in OS.get_cmdline_user_args():
				if p.begins_with("--press="):  # screenshots: a key/pad action first (pointer glide)
					await get_tree().process_frame
					var ev := InputEventAction.new()
					ev.action = p.substr(8)
					ev.pressed = true
					Input.parse_input_event(ev)
					for i in 60:
						await get_tree().process_frame
			for i in 20:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(a.substr(7))
			get_tree().quit()


func _show(screen_name: String) -> void:
	if _screen:
		_screen.queue_free()
	if not GameData.ready_to_play():
		screen_name = "import"
	match screen_name:
		"import":
			var importer := ImportScreen.new()
			importer.imported.connect(func(): _show("title"))
			_screen = importer
		"teams":
			var teams := TeamSelect.new()
			teams.back.connect(func(): _show("title"))
			_screen = teams
		"replays":
			_screen = _replays()
		"options":
			var options := OptionsScreen.new()
			options.back.connect(func(): _show("extras"))
			_screen = options
		"original_options", "league_options":
			var original := AmigaOptions.new()
			var back_to := "league_design" if screen_name == "league_options" else "title"
			original.back.connect(func(): _show(back_to))
			_screen = original
		"league":
			_screen = _league_menu()
		"league_design":
			_screen = _league_design()
		"league_table":
			_screen = _league_table()
		"career":
			_screen = _career_hub()
		"career_menu":
			_screen = _career_menu()
		"career_new":
			_screen = _career_new()
		"career_table":
			_screen = _career_table()
		"browser":
			var browser := AssetBrowser.new()
			browser.change_files.connect(func(): GameData.forget(); _show("import"))
			_screen = browser
		_ when screen_name.begins_with("edit:"):
			var parts := screen_name.split(":", true, 2)
			var editor: Control = load("res://scripts/ui/team_editor.gd").new()
			editor.setup(parts[1], parts[2])
			editor.closed.connect(func(): _show("teams"))
			_screen = editor
		"single":
			_screen = _single_match()
		"picker":  # for tests and screenshots
			var picker := AmigaTeamsPicker.new()
			picker.setup(Settings.get_value("match", "home"))
			picker.cancelled.connect(func(): _show("single"))
			_screen = picker
		"match_screen":  # for tests and screenshots
			_screen = _match_screen()
		"extras":
			_screen = _title()
		_:
			# The original's main menu (rebuilt from recordings); F10 opens v2's extras.
			var menu := AmigaMainMenu.new()
			menu.activated.connect(_main_menu_choice)
			_screen = menu
			screen_name = "title"
	# v2's own pages share V2Theme: menus in the original font; data screens (team editor,
	# asset browser, import) in the same colours with the clearer system font.
	if screen_name in ["extras", "teams", "options", "replays"]:
		_screen.theme = GoalFont.menu_theme()
		_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	elif screen_name in ["browser", "import"] or screen_name.begins_with("edit:"):
		_screen.theme = V2Theme.get_data_theme()
		_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Menu size (Options > Display) applies to v2's pages only; the original's screens fill
	# the window at their own scale.
	var v2_page := screen_name in ["extras", "teams", "options", "replays", "browser", "import"] or screen_name.begins_with("edit:")
	get_window().content_scale_factor = Settings.menu_scale() if v2_page else 1.0
	add_child(_screen)
	_current = screen_name
	_focus_later(_screen)


## Leaving for a match or the v1 lab: back to the normal scale.
func _exit_tree() -> void:
	get_window().content_scale_factor = 1.0


## Main menu choices. Screens not rebuilt from the original yet open v2's equivalents.
func _main_menu_choice(id: String) -> void:
	match id:
		"single": _show("single")
		"edit", "practice", "arcade": _show("teams")
		"options": _show("original_options")
		"replays": _show("replays")
		"league": _show("league")
		"career": _show("career_menu" if Career.exists() else "career_new")


func _title() -> Control:
	var page := Control.new()
	page.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	page.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(360, 0)
	center.add_child(box)
	# The original title logo, decoded from the player's disk.
	var logo := TextureRect.new()
	logo.texture = ImageTexture.create_from_image(Ilbm.decode(GameData.read("goal.iff")).to_image(true))
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 120)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	box.add_child(logo)
	var sub := Label.new()
	sub.text = "v2 — enhanced port (research build)"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	for item in [["Play match", func(): _show("teams")],
			["Replays", func(): _show("replays")],
			["Options", func(): _show("options")],
			["Asset browser", func(): _show("browser")],
			["v1 research lab", func(): get_tree().change_scene_to_file("res://v1/play.tscn")],
			["Change game files", func(): GameData.forget(); _show("import")],
			["Quit", func(): get_tree().quit()]]:
		var b := Button.new()
		b.text = item[0]
		b.pressed.connect(item[1])
		box.add_child(b)
	return page


func _replays() -> Control:
	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)
	page.add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.text = "Saved replays"
	title.add_theme_font_size_override("font_size", 28)
	page.add_child(title)
	var hint := Label.new()
	hint.text = "Save one during a match: Enter to replay, then S. Watching: 1/2/3 speed, Esc back."
	# Wrapped, in the small note font: unwrapped, it made the page wider than the window and
	# pushed the list and the hint off the right edge.
	hint.theme_type_variation = "Note"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(hint)
	var list := ItemList.new()
	list.size_flags_vertical = SIZE_EXPAND_FILL
	var files := ReplayStore.list()
	for f in files:
		list.add_item(f.get_file().get_basename().replace("_", " "))
	if files.is_empty():
		list.add_item("(no saved replays yet)")
	page.add_child(list)
	var row := HBoxContainer.new()
	page.add_child(row)
	var watch := func():
		var sel := list.get_selected_items()
		if sel.is_empty() or files.is_empty():
			return
		var data := ReplayStore.load_file(files[sel[0]])
		if data.is_empty():
			hint.text = "That replay could not be read."
			return
		ReplayStore.pending = data
		get_tree().change_scene_to_file("res://scenes/match.tscn")
	var b_watch := Button.new()
	b_watch.text = "Watch"
	b_watch.pressed.connect(watch)
	list.item_activated.connect(func(_i): watch.call())
	row.add_child(b_watch)
	var b_del := Button.new()
	b_del.text = "Delete"
	b_del.pressed.connect(func():
		var sel := list.get_selected_items()
		if not sel.is_empty() and not files.is_empty():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(files[sel[0]]))
			_show("replays"))
	row.add_child(b_del)
	var b_back := Button.new()
	b_back.text = "Back"
	b_back.pressed.connect(func(): _show("title"))
	row.add_child(b_back)
	return page


## A frame later: focusing straight away was lost when the old screen was freed, so pad users
## had nothing focused on the extras and Options pages.
func _focus_later(screen: Node) -> void:
	await get_tree().process_frame
	if is_instance_valid(screen) and screen == _screen and get_viewport().gui_get_focus_owner() == null:
		_focus_first(screen)


## Pad and keyboard users: focus the first usable control on each screen.
func _focus_first(node: Node) -> void:
	if not is_instance_valid(node):
		return
	for c in node.get_children():
		if c is Control and c.visible and (c is BaseButton or c is ItemList or c is Tree or c is OptionButton) and c.focus_mode != Control.FOCUS_NONE:
			c.grab_focus()
			return
		_focus_first(c)
		if get_viewport().gui_get_focus_owner() != null:
			return


## B on a pad (ui_cancel) goes back to the title from any menu screen; F10 or Start/Back
## toggles v2's extras page.
func _unhandled_input(event: InputEvent) -> void:
	# F10, or Start / Back (View) on a pad: v2's extras page (v2 Options and more).
	var extras_key: bool = event is InputEventKey and event.pressed and event.keycode == KEY_F10
	var extras_pad: bool = event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_START, JOY_BUTTON_BACK]
	if extras_key or extras_pad:
		_show("extras" if _current == "title" else "title")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and _current not in ["title", "import"] and not _current.begins_with("edit:"):
		_show("title")
		get_viewport().set_input_as_handled()


## The original Single Match screen; teams and speeds are remembered in Settings.
func _single_match() -> Control:
	var screen := AmigaSingleMatch.new()
	screen.teams = [Settings.get_value("match", "home"), Settings.get_value("match", "away")]
	screen.speeds = Settings.get_value("match", "speeds").duplicate()
	screen.quit.connect(func(): _show("title"))
	screen.pick_team.connect(func(side: int):
		Settings.set_value("match", "speeds", screen.speeds)
		var picker := AmigaTeamsPicker.new()
		picker.setup(screen.teams[side])
		picker.cancelled.connect(func(): _show("single"))
		picker.picked.connect(func(spec: String):
			Settings.set_value("match", "home" if side == 0 else "away", spec)
			_show("single"))
		_replace(picker))
	screen.play.connect(func():
		Settings.set_value("match", "speeds", screen.speeds)
		var table := MatchFlow.speeds()
		for side in 2:
			OriginalAssets.side_speed[side] = int(table[screen.speeds[side]]) if table.size() == 5 else 250
		OriginalAssets.select_teams(screen.teams[0], screen.teams[1])
		_replace(_match_screen()))
	return screen


## LEAGUE: the original's league menu (session 3 frame 575).
func _league_menu() -> Control:
	var menu := LeagueMenu.new()
	menu.chosen.connect(_league_choice)
	return menu


func _league_choice(id: String) -> void:
	var current := League.load_from()
	match id:
		"new":
			_design = {}
			_show("league_design")
		"restart":
			if current:
				current.restart()
				current.save()
				_show("league_table")
		"load":
			var saved := League.load_from(League.SAVED)
			if saved:
				saved.save()
				_show("league_table")
		"continue":
			_show("league_table" if current else "league_design")
		"exit":
			_show("title")


func _league_design() -> Control:
	var design := DesignLeague.new()
	if not _design.is_empty():
		design.settings = _design
	design.cancelled.connect(func(): _show("league"))
	design.options.connect(func():
		_design = design.settings
		_show("league_options"))
	design.play.connect(func(settings: Dictionary):
		_design = settings
		var picker := AmigaTeamsPicker.new()
		picker.want = int(settings.teams)
		picker.setup("national.tms:", settings.name)
		picker.cancelled.connect(func(): _show("league_design"))
		picker.picked_many.connect(func(teams: Array):
			var l := League.new()
			l.name = settings.name
			l.teams = teams
			l.plays = settings.plays
			l.win_points = settings.win_points
			l.computer_level = settings.computer_level
			l.human_level = settings.human_level
			l.make_fixtures()
			l.save()
			_show("league_table"))
		_replace(picker))
	return design


func _league_table() -> Control:
	var table := LeagueTable.new()
	table.league = League.load_from()
	if "--league-demo" in OS.get_cmdline_user_args():  # screenshots: a league in memory only
		table.league = League.new()
		for t in ["England", "Denmark", "Cyprus", "R.C.S."]:
			table.league.teams.append({"spec": "national.tms:" + t, "name": t, "human": t == "England"})
		table.league.make_fixtures()
		table.league.record(0, 3, 1)
	if table.league == null:
		table.league = League.new()
	table.chosen.connect(_table_choice.bind(table))
	return table


func _table_choice(id: String, table: Control) -> void:
	var l: League = table.league
	var next := l.next_index()
	match id:
		"play", "skip":
			if next < 0:
				return
			if id == "play" and l.human_in(next):
				_play_league_match(l, next)
				return
			var r := l.quick_result(next, RandomNumberGenerator.new())
			l.record(next, r.x, r.y)
			l.save()
			table.queue_redraw()
		"save":
			l.save(League.SAVED)
		"exit":
			_show("league")


## A league fixture with a human team: that team is side 0 (v2 controls side 0 only); the
## result is put back the right way round at full time (match_view.gd).
func _play_league_match(l: League, i: int) -> void:
	var f: Dictionary = l.fixtures[i]
	var swapped := not bool(l.teams[f.home].human)
	var human: Dictionary = l.teams[f.away] if swapped else l.teams[f.home]
	var other: Dictionary = l.teams[f.home] if swapped else l.teams[f.away]
	OriginalAssets.league_fixture = i
	OriginalAssets.league_swapped = swapped
	OriginalAssets.select_teams(human.spec, other.spec)
	_replace(_match_screen())


## v2 career mode (career.gd). CAREER on the main menu: a career in progress offers NEW
## CAREER / CONTINUE / EXIT (the league menu's look); otherwise straight to choosing a club.
func _career_menu() -> Control:
	var menu := LeagueMenu.new()
	menu.title = "CAREER"
	menu.buttons = [["new", -1, Rect2(50, 100, 101, 19), "NEW CAREER"], ["continue", 5, Rect2(179, 100, 101, 19)],
		["exit", 4, Rect2(89, 157, 156, 14)]]
	menu.chosen.connect(func(id: String):
		var to := {"new": "career_new", "continue": "career"}
		_show(to.get(id, "title")))
	return menu


## Choosing the club: the team picker on the six countries' leagues (not the European clubs
## or the national teams). The previous career is replaced only once a club is chosen.
func _career_new() -> Control:
	var picker := AmigaTeamsPicker.new()
	picker.only_files = Career.countries().keys()
	picker.setup("english.tms:", "CHOOSE YOUR CLUB")
	picker.cancelled.connect(func(): _show("career_menu" if Career.exists() else "title"))
	picker.picked.connect(func(spec: String):
		var c := Career.start(spec)
		if c:
			c.save()
			_show("career"))
	return picker


func _career_hub() -> Control:
	var hub := CareerHub.new()
	hub.career = Career.load_from()
	hub.chosen.connect(func(id: String):
		var c: Career = hub.career
		if c == null:
			_show("title")
			return
		var rng := RandomNumberGenerator.new()
		if id == "play":
			var i := c.advance(rng)
			c.save()
			if i >= 0:
				_play_career_match(c, i)
			else:
				hub.queue_redraw()
		elif id == "skip":
			c.skip(rng)
			c.save()
			hub.queue_redraw()
		elif id == "next":
			c.next_season()
			c.save()
			hub.queue_redraw()
		elif id == "table":
			_career_division = c.division()
			_show("career_table")
		else:
			_show("title"))
	return hub


## The division tables: the club's division first, OTHER DIVISION switches.
var _career_division := 0
func _career_table() -> Control:
	var table := LeagueTable.new()
	var c := Career.load_from()
	if c == null:
		return _career_hub()
	_career_division = clampi(_career_division, 0, c.divisions.size() - 1)
	table.league = c.divisions[_career_division]
	table.buttons = [["division", -1, Rect2(29, 207, 134, 10), "OTHER DIVISION"], ["exit", 19, Rect2(169, 207, 134, 10)]]
	if c.divisions.size() < 2:
		table.buttons = [table.buttons[1]]
	table.chosen.connect(func(id: String):
		if id == "division":
			_career_division = (_career_division + 1) % c.divisions.size()
			_show("career_table")
		else:
			_show("career"))
	return table


## The club's fixture: played as a league match is (the club is side 0), the result put into
## the career at full time (match_view.gd).
func _play_career_match(c: Career, i: int) -> void:
	var l := c.league()
	var f: Dictionary = l.fixtures[i]
	var swapped: bool = l.teams[f.home].spec != c.club
	OriginalAssets.league_fixture = i
	OriginalAssets.league_swapped = swapped
	OriginalAssets.career_match = true
	OriginalAssets.select_teams(c.club, l.teams[f.home if swapped else f.away].spec)
	_replace(_match_screen())


## The original match screen: toss, referee, pitch, wind, then hold fire to start.
func _match_screen() -> Control:
	# A new match: the referee is picked afresh and the wind starts calm (the original's Options
	# Wind default is Off, $e65e; v2 has no Wind option yet).
	OriginalAssets.match_referee = int(Settings.get_value("match", "referee"))  # Options: -1 RANDOM
	OriginalAssets.match_wind = Vector2i.ZERO
	if Settings.get_value("match", "pitch") == "random":
		OriginalAssets.pitch_surface = AmigaMatchScreen.SURFACES[randi() % AmigaMatchScreen.SURFACES.size()]
	if Settings.get_value("match", "wind"):
		OriginalAssets.match_wind = AmigaMatchScreen.roll_wind()  # $150dc: rolled at match setup
	var args := OS.get_cmdline_user_args()
	if "--match-screen=wind" in args or "--match-screen=half" in args:  # screenshots
		OriginalAssets.match_wind = Vector2i(-4 * 0x3d70 - 100, 2 * 0x3d70 + 100)  # shows 2▼ 4◄
	var screen := AmigaMatchScreen.new()
	screen.toss_winner = randi() % 2
	if "--match-screen=fire" in args:
		screen.state = screen.State.FIRE
	if "--match-screen=referee" in args:
		screen.picking = true
	if "--match-screen=squad" in args or "--match-screen=pick" in args or "--match-screen=stats" in args:
		screen.ready.connect(func():
			screen._open_squad(0)
			var squad: Control = screen.get_child(screen.get_child_count() - 1)
			if "--match-screen=pick" in args:
				squad._press("pick")
			elif "--match-screen=stats" in args:
				squad._press("sq8"), CONNECT_DEFERRED)
	if "--match-screen=report" in args:
		screen.ready.connect(func():
			var report: Control = load("res://scripts/ui/amiga/match_report.gd").new()
			report.score = [5, 2]
			report.stats = {"corners": [0, 1], "throw_ins": [0, 2], "goal_kicks": [1, 6], "percentage": [54, 46]}
			screen.add_child(report), CONNECT_DEFERRED)
	if "--match-screen=half" in args:
		screen.state = screen.State.BREAK
		screen.score = [0, 7]
	screen.quit.connect(func():
		var league_match := OriginalAssets.league_fixture >= 0
		var career_match := OriginalAssets.career_match
		OriginalAssets.league_fixture = -1
		OriginalAssets.career_match = false
		_show("career" if career_match else ("league_table" if league_match else "single")))
	screen.start_match.connect(func():
		OriginalAssets.toss_winner = screen.toss_winner
		OriginalAssets.match_referee = screen.referee
		OriginalAssets.match_wind = screen.wind
		OriginalAssets.pitch_surface = AmigaMatchScreen.SURFACES[screen.surface]
		if Settings.get_value("match", "pitch") != "random":
			Settings.set_value("match", "pitch", OriginalAssets.pitch_surface)
		get_tree().change_scene_to_file("res://scenes/match.tscn"))
	return screen


func _replace(screen: Control) -> void:
	if _screen:
		_screen.queue_free()
	_screen = screen
	add_child(_screen)
