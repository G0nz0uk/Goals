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
const C26List := preload("res://scripts/ui/amiga/c26_list.gd")
const ModernList := preload("res://scripts/ui/modern/modern_list.gd")
const ModernMainMenu := preload("res://scripts/ui/modern/modern_main_menu.gd")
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
	resized.connect(queue_redraw)
	Settings.apply()
	# Remembered choices become this session's defaults.
	OriginalAssets.pitch_surface = Settings.get_value("match", "pitch")
	if OriginalAssets.pitch_surface == "random":  # Options: RANDOM picks one per match
		OriginalAssets.pitch_surface = "norm"
	OriginalAssets.match_length_option = int(Settings.get_value("match", "length"))
	if OriginalAssets.selected == ["", ""]:
		OriginalAssets.select_teams(Settings.get_value("match", "home"), Settings.get_value("match", "away"))
	if GameData.ready_to_play():
		C26Bundled.import_if_needed()  # the 2026/27 zips built into the owner's builds, for every team list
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
		_ when screen_name.begins_with("c26"):
			_screen = _c26_screen(screen_name)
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
			# The original's main menu (rebuilt from recordings), or the modern one (Options >
			# Display > Menu style); F10 opens v2's extras.
			var menu: Control = ModernMainMenu.new() if _modern() else AmigaMainMenu.new()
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
		"career": _show("career_menu")
		"extras": _show("extras")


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
	# Team speeds as the original's league match ($f2a2-$f348): every team at the league's
	# computer level, then each human team at its human level (both NOVICE..ACE, the Single Match
	# speed table A5-$4c70: 150/200/250/300/320). Difficulty comes from Options as in a single
	# match (the original uses the league's own copy of the Options computer level, A5-$4abc).
	var table := MatchFlow.speeds()
	if table.size() == 5:
		OriginalAssets.side_speed[0] = int(table[clampi(l.human_level, 0, 4)])
		OriginalAssets.side_speed[1] = int(table[clampi(l.human_level if bool(other.human) else l.computer_level, 0, 4)])
	OriginalAssets.select_teams(human.spec, other.spec)
	_replace(_match_screen())


## v2 career mode (career.gd). CAREER on the main menu: a career in progress offers NEW
## CAREER / CONTINUE / EXIT (the league menu's look); otherwise straight to choosing a club.
func _career_menu() -> Control:
	var menu := LeagueMenu.new()
	menu.title = "CAREER"
	menu.buttons = [["new", -1, Rect2(50, 81, 101, 19), "NEW CAREER"], ["continue", 5, Rect2(179, 82, 101, 19)],
		["c26", -1, Rect2(50, 120, 230, 19), "2026/27 SEASON"], ["exit", 4, Rect2(89, 157, 156, 14)]]
	menu.chosen.connect(func(id: String):
		var to := {"new": "career_new", "continue": "career" if Career.exists() else "career_new", "c26": "c26_menu"}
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
	# v2 career: both sides at the default speed (250, SEMI-PRO), so a league or single match
	# played before doesn't carry its speeds over.
	OriginalAssets.side_speed = [OriginalAssets.DEFAULT_SPEED, OriginalAssets.DEFAULT_SPEED]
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
		if not OriginalAssets.c26_match.is_empty():  # 2026/27 career: the match stays to play
			OriginalAssets.c26_match = {}
			OriginalAssets.select_teams(Settings.get_value("match", "home"), Settings.get_value("match", "away"))
			_show("c26")
			return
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


# ---- the 2026/27 career (scripts/career26, docs/CAREER_2026_PLAN.md E) ----

var _c26_message := ""          # the last import's outcome, on the 2026/27 menu
var _c26_division := 0          # club choice and tables: the division shown
var _c26_comp := 0              # cups: the competition shown
var _c26_day := -1              # results: the day shown (-1 the latest)


func _c26_pack_id() -> String:
	var ids := C26Pack.installed().keys()
	ids.sort()
	return ids[0] if not ids.is_empty() else ""


func _c26_screen(screen_name: String) -> Control:
	var c: C26Career = null
	if screen_name != "c26_menu" and screen_name != "c26_club":
		c = C26Career.load_slot(C26Career.slot)
		if c == null:
			screen_name = "c26_menu"
	match screen_name:
		"c26_club":
			return _c26_club()
		"c26":
			return _c26_hub(c)
		"c26_table":
			return _c26_table(c)
		"c26_cups":
			return _c26_cups(c)
		"c26_results":
			return _c26_results(c)
		"c26_squad":
			return _c26_squad(c)
		"c26_transfers":
			return _c26_transfers(c)
		"c26_history":
			var h = _c26_list()
			h.title = "HISTORY"
			h.rows = C26View.history_rows(c)
			h.buttons = [["exit", "EXIT"]]
			h.chosen.connect(func(_id): _show("c26"))
			return h
	return _c26_menu()


## The 2026/27 menu: what's imported, and PACK / SQUADS (your files, read at runtime and kept in
## user://packs, never in the project), NEW, CONTINUE, EXIT.
func _c26_menu() -> Control:
	var menu = _c26_list()
	menu.title = "CAREER 2026/27"
	var bundled := C26Bundled.import_if_needed()  # zips built into the owner's builds
	if not bundled.is_empty():
		_c26_message = "\n".join(bundled)
	var pack_id := _c26_pack_id()
	var pack := C26Pack.load_pack(pack_id) if pack_id != "" else {}
	var squads := C26Squads.load_squads(pack_id) if pack_id != "" else {}
	var saved := C26Career.load_slot(C26Career.slot)
	menu.rows.append({"text": "YOUR FILES", "heading": true})
	menu.rows.append({"text": ("PACK: %s, %d CLUBS" % [String(pack.get("season", pack_id)).to_upper(), pack.teams.size()]) if not pack.is_empty()
		else "PACK: NOT IMPORTED (THE 2026/27 ZIP)"})
	menu.rows.append({"text": ("SQUADS: %d CLUBS" % squads.size()) if not squads.is_empty()
		else "SQUADS: NOT IMPORTED (OPENSWOS ZIP, OPTIONAL)"})
	menu.rows.append({"text": "SAVED CAREER", "heading": true})
	menu.rows.append({"text": ("%s, %s" % [saved.name_of(saved.club), saved.season.s.label]) if saved else "NONE"})
	if _c26_message != "":
		menu.rows.append({"text": "IMPORT", "heading": true})
		for line in _c26_message.split("\n"):
			menu.rows.append({"text": line.to_upper()})
	menu.buttons = [["pack", "PACK"], ["squads", "SQUADS"], ["new", "NEW"], ["continue", "CONTINUE"], ["exit", "EXIT"]]
	menu.chosen.connect(func(id: String):
		match id:
			"pack":
				_c26_pick_file("Choose the 2026/27 pack (zip)", func(path: String):
					var p := C26Pack.import(path)
					_c26_message = ("Pack imported: %d clubs" % p.teams.size()) if p.ok else "Pack not imported:\n" + "\n".join(p.errors)
					_show("c26_menu"))
			"squads":
				if pack.is_empty():
					_c26_message = "Import the pack first"
					_show("c26_menu")
					return
				_c26_pick_file("Choose the OpenSWOS World 2026-27 zip", func(path: String):
					var r := C26Squads.import(path, pack, Kits.palette(OriginalBinary.file("master.dex")))
					if r.ok:
						_c26_message = "Squads imported: %d clubs" % r.matched
						var w := C26Teams.import_world(path, Kits.palette(OriginalBinary.file("master.dex")))
						if w.ok:
							_c26_message += "\nEuropean teams: %d in %d lists" % [w.teams, w.lists]
						if not r.unmatched.is_empty():
							_c26_message += "\nNot matched: %s" % ", ".join(r.unmatched)
					else:
						_c26_message = "Squads not imported:\n" + "\n".join(r.errors)
					_show("c26_menu"))
			"new":
				if pack.is_empty():
					_c26_message = "Import the pack first"
					_show("c26_menu")
				else:
					_show("c26_club")
			"continue":
				_show("c26" if saved else "c26_menu")
			_:
				_c26_message = ""
				_show("career_menu")
		pass)  # (a lambda can't end on a match block)
	return menu


func _c26_pick_file(title: String, done: Callable) -> void:
	var d := FileDialog.new()
	d.title = title
	d.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.use_native_dialog = true
	d.filters = PackedStringArray(["*.zip ; Zip files"])
	d.file_selected.connect(func(path: String):
		d.queue_free()
		done.call(path))
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered_ratio(0.6)


## Choosing the club: the played divisions in turn (OTHER DIVISION); a new career replaces the
## saved one once a club is chosen.
func _c26_club() -> Control:
	var pack := C26Pack.load_pack(_c26_pack_id())
	var unplayed: Array = C26Career.default_rules().get("feeder", {}).get("divisions", [])
	var divisions: Array = pack.get("divisions", []).filter(func(d): return not d.name in unplayed)
	var list = _c26_list()
	list.title = "CHOOSE YOUR CLUB"
	if divisions.is_empty():
		list.buttons = [["exit", "EXIT"]]
		list.chosen.connect(func(_id): _show("c26_menu"))
		return list
	_c26_division = posmod(_c26_division, divisions.size())
	var dname: String = divisions[_c26_division].name
	var squads := C26Squads.load_squads(String(pack.id))
	var ids: Array = pack.teams.filter(func(t): return t.division == dname).map(func(t): return t.id)
	var names := {}
	for t in pack.teams:
		names[t.id] = String(t.name).to_upper()
	ids.sort_custom(func(a, b): return names[a] < names[b])
	list.rows.append({"text": dname.to_upper(), "heading": true})
	for id in ids:
		list.rows.append({"text": names[id] + ("" if squads.has(id) or squads.is_empty() else "  (NO SQUAD)")})
	list.selectable = true
	list.buttons = [["division", "OTHER DIVISION"], ["exit", "EXIT"]]
	list.chosen.connect(func(id: String):
		if id == "division":
			_c26_division += 1
			_show("c26_club")
		else:
			_show("c26_menu"))
	list.row_chosen.connect(func(i: int):
		var c := C26Career.start(pack, ids[i - 1])
		c.save(C26Career.slot)
		_c26_day = -1
		_show("c26"))
	return list


## The hub: the season and day, the club's place, today's match, the next ones and the last
## result; PLAY (the real match) or QUICK (a quick result), CONTINUE (days without a match for
## the club go by), NEXT SEASON at the end; TABLES, CUPS, RESULTS, HISTORY, EXIT.
func _c26_hub(c: C26Career) -> Control:
	var hub = _c26_list()
	hub.title = c.name_of(c.club)
	var m := c.pending()
	c.save(C26Career.slot)  # the day's draws
	var s := c.season.s
	hub.rows.append({"text": "%s  DAY %d" % [s.label, int(s.day)], "heading": true})
	var di := c.division_index()
	if di >= 0:
		var tb := c.season.table(di)
		for i in tb.size():
			if tb[i].team == c.club:
				hub.rows.append({"text": "%s: %s OF %d, %d PTS FROM %d" % [String(s.divisions[di].name).to_upper(),
					C26View.ordinal(i + 1), tb.size(), tb[i].pts, tb[i].p]})
	hub.rows.append({"text": "BUDGET %s.  %s" % [C26Market.money(c.budget), C26Market.window_text(int(s.day))]})
	var finished := c.season.finished()
	if finished:
		hub.rows.append({"text": "THE SEASON IS OVER", "heading": true})
		for k in s.divisions.size():
			var order := c.season.table(k)
			hub.rows.append({"text": "%s CHAMPIONS: %s" % [String(s.divisions[k].name).to_upper(), c.name_of(order[0].team)], "mine": order[0].team == c.club})
		for id in s.cups:
			var w := C26Career._cup_winner(s.cups[id])
			if w != "":
				hub.rows.append({"text": "%s: %s" % [C26View.competition_name(c, id), c.name_of(w)], "mine": w == c.club})
	else:
		hub.rows.append({"text": "TODAY", "heading": true})
		if m.is_empty():
			hub.rows.append({"text": "NO MATCH TODAY"})
		else:
			var comp := String(s.divisions[m.ref[0]].name).to_upper() if m.kind == "league" else ""
			for f in C26View.club_next(c, 1):
				comp = f.comp
			hub.rows.append({"text": "%s: %s V %s" % [comp, c.name_of(m.home), c.name_of(m.away)], "mine": true})
		var next := C26View.club_next(c, 6)
		if next.size() > (0 if m.is_empty() else 1):
			hub.rows.append({"text": "NEXT MATCHES", "heading": true})
			for f in next.slice(0 if m.is_empty() else 1):
				hub.rows.append({"text": "DAY %d  %s  %s  (%s)" % [f.day, "H" if f.home else "A", f.opponent, f.comp]})
	var last := C26View.club_last(c)
	if not last.is_empty():
		hub.rows.append({"text": "LAST RESULT", "heading": true})
		hub.rows.append({"text": C26View.score_line(c, last) + "  (%s)" % last.comp})
	if finished:
		hub.top_buttons = [["next", "NEXT SEASON"]]
	elif m.is_empty():
		hub.top_buttons = [["continue", "CONTINUE"]]
	else:
		hub.top_buttons = [["play", "PLAY MATCH"], ["quick", "QUICK RESULT"]]
	hub.buttons = [["squad", "SQUAD"], ["transfers", "TRANSFERS"], ["table", "TABLES"], ["cups", "CUPS"], ["results", "RESULTS"],
		["history", "HISTORY"], ["exit", "EXIT"]]
	hub.chosen.connect(func(id: String):
		match id:
			"play":
				_play_c26_match(c, m)
				return
			"quick":
				c.quick_player(m)
			"continue":
				c.run_to_next()
			"next":
				c.next_season()
				_c26_day = -1
			"table":
				_c26_division = maxi(c.division_index(), 0)
				_show("c26_table")
				return
			"cups":
				_show("c26_cups")
				return
			"results":
				_c26_day = -1
				_show("c26_results")
				return
			"history":
				_show("c26_history")
				return
			"squad", "transfers":
				_c26_sel = -1
				_c26_note = ""
				_c26_div = maxi(c.division_index(), 0)
				_show("c26_" + id)
				return
			_:
				_show("career_menu")
				return
		c.save(C26Career.slot)
		_show("c26"))
	return hub


func _c26_table(c: C26Career) -> Control:
	var s := c.season.s
	_c26_division = posmod(_c26_division, s.divisions.size())
	var d: Dictionary = s.divisions[_c26_division]
	var list = _c26_list()
	list.title = String(d.name).to_upper()
	list.table = true
	var tb := c.season.table(_c26_division)
	var mine := 0
	for i in tb.size():
		var r: Dictionary = tb[i]
		var zone := "up" if i + 1 in d.up else ("playoff" if i + 1 in d.playoff else ("down" if i + 1 in d.down else ""))
		list.rows.append({"cells": [i + 1, c.name_of(r.team), r.p, r.w, r.d, r.l, r.gf, r.ga, r.pts], "mine": r.team == c.club, "zone": zone})
		if r.team == c.club:
			mine = i
	list.footer = ["GREEN UP, GOLD PLAY-OFFS, RED DOWN"]
	list.buttons = [["division", "OTHER DIVISION"], ["exit", "EXIT"]]
	list.ready.connect(func(): list.show_row(mine))
	list.chosen.connect(func(id: String):
		if id == "division":
			_c26_division += 1
			_show("c26_table")
		else:
			_show("c26"))
	return list


func _c26_cups(c: C26Career) -> Control:
	var comps := C26View.competitions(c)
	var list = _c26_list()
	list.buttons = [["other", "OTHER"], ["exit", "EXIT"]]
	list.chosen.connect(func(id: String):
		if id == "other":
			_c26_comp += 1
			_show("c26_cups")
		else:
			_show("c26"))
	if comps.is_empty():
		list.title = "CUPS"
		return list
	_c26_comp = posmod(_c26_comp, comps.size())
	list.title = C26View.competition_name(c, comps[_c26_comp])
	list.rows = C26View.competition_rows(c, comps[_c26_comp])
	# Open at the latest round drawn.
	var at := 0
	for i in list.rows.size():
		if list.rows[i].get("heading", false) and i + 1 < list.rows.size() and not String(list.rows[i + 1].text).begins_with("NOT DRAWN"):
			at = i
	list.ready.connect(func(): list.show_row(at + 2))
	return list


func _c26_results(c: C26Career) -> Control:
	var days := C26View.result_days(c)
	var list = _c26_list()
	list.buttons = [["prev", "PREVIOUS DAY"], ["next", "NEXT DAY"], ["exit", "EXIT"]]
	if days.is_empty():
		list.title = "RESULTS"
		list.rows = [{"text": "NO RESULTS YET"}]
	else:
		var i := days.find(_c26_day)
		if i < 0:
			i = days.size() - 1
		_c26_day = days[i]
		list.title = "RESULTS  DAY %d" % _c26_day
		list.rows = C26View.day_rows(c, _c26_day)
	list.chosen.connect(func(id: String):
		if days.is_empty() or id == "exit":
			_show("c26")
			return
		var i := clampi(days.find(_c26_day) + (1 if id == "next" else -1), 0, days.size() - 1)
		_c26_day = days[i]
		_show("c26_results"))
	return list


## The club's match in the real match: the club is side 0 (v2 controls side 0), the teams from
## the imported squads (C26Squads), both at the default speed; full time records it
## (match_view.gd, C26Career.record_played).
func _play_c26_match(c: C26Career, m: Dictionary) -> void:
	c.match_setup(m)
	c.save(C26Career.slot)
	var squads := C26Market.all_squads(c)  # the career's own squads (transfers, line-up)
	var other: String = m.away if m.home == c.club else m.home
	OriginalAssets.c26_match = m
	OriginalAssets.c26_swapped = m.away == c.club
	OriginalAssets.league_fixture = -1
	OriginalAssets.career_match = false
	OriginalAssets.side_speed = [OriginalAssets.DEFAULT_SPEED, OriginalAssets.DEFAULT_SPEED]
	OriginalAssets.select_teams("c26:" + c.club, "c26:" + other)
	OriginalAssets.match_team = [C26Squads.team_for(c.club, c.name_of(c.club), squads), C26Squads.team_for(other, c.name_of(other), squads)]
	_replace(_match_screen())



## Options > Display > Menu style: "modern" (v2's, ModernStyle) or "original" (the Amiga screens).
func _modern() -> bool:
	return str(Settings.get_value("display", "menu_style")) != "original"


## The 2026/27 screens in the chosen menu style (both take the same settings).
func _c26_list() -> Control:
	return ModernList.new() if _modern() else C26List.new()



## The modern style's page behind v2's own pages (the original-style and modern screens draw
## their own).
func _draw() -> void:
	if _modern():
		ModernStyle.page(self, size)



# ---- the 2026/27 transfer market and squad (C26Market; v2) ----

var _c26_sel := -1        # the row chosen on the squad or transfer screen
var _c26_note := ""       # the last transfer's outcome
var _c26_pos := -1        # transfers: position shown (-1 all, 0 G, 1 D, 2 M, 3 F)
var _c26_div := 0         # transfers: division shown
const _C26_POS := ["G", "D", "M", "F"]


func _c26_player_line(p: Dictionary, extra := "") -> String:
	var sk: Array = p.skills
	var outfield := 0
	for k in 7:
		outfield += int(sk[k])
	var rating := int(sk[7]) if int(p.position) == 0 else outfield / 7
	return "%s  %s  %s  RATING %d  %s%s" % [str(int(p.shirt)) if int(p.shirt) <= 11 else "-", _C26_POS[clampi(int(p.position), 0, 3)],
		String(p.name), rating, C26Market.money(C26Market.value(p)), extra]


## The club's squad: the first eleven (shirts 1-11) and the rest. Choose two players to swap them
## (shirt and place in the formation); SELL sells the one chosen.
func _c26_squad(c: C26Career) -> Control:
	var list = _c26_list()
	var sq := C26Market.squad(c, c.club)
	var players: Array = sq.get("players", [])
	var order := range(players.size())
	order.sort_custom(func(a, b): return int(players[a].shirt) < int(players[b].shirt))
	var map := []   # row -> player index (-1 headings)
	list.title = "%s SQUAD" % c.name_of(c.club)
	list.rows.append({"text": "FIRST ELEVEN", "heading": true})
	map.append(-1)
	var subs_heading := false
	for i in order:
		if int(players[i].shirt) > 11 and not subs_heading:
			subs_heading = true
			list.rows.append({"text": "SUBSTITUTES AND RESERVES", "heading": true})
			map.append(-1)
		list.rows.append({"text": _c26_player_line(players[i]), "mine": i == _c26_sel})
		map.append(i)
	list.selectable = true
	list.footer = ["BUDGET %s  ·  %s" % [C26Market.money(c.budget), C26Market.window_text(int(c.season.s.day))],
		_c26_note if _c26_note != "" else "CHOOSE TWO PLAYERS TO SWAP THEM; SELL SELLS THE ONE CHOSEN"]
	list.buttons = [["sell", "SELL"], ["transfers", "TRANSFERS"], ["exit", "EXIT"]]
	list.row_chosen.connect(func(r: int):
		var i: int = map[r]
		if i < 0:
			return
		if _c26_sel >= 0 and _c26_sel != i:
			C26Market.swap(c, _c26_sel, i)
			_c26_note = "%s AND %s SWAPPED" % [players[_c26_sel].name, players[i].name]
			_c26_sel = -1
			c.save(C26Career.slot)
		else:
			_c26_sel = -1 if _c26_sel == i else i
			_c26_note = ""
		_show("c26_squad"))
	list.chosen.connect(func(id: String):
		match id:
			"sell":
				if _c26_sel < 0:
					_c26_note = "CHOOSE A PLAYER TO SELL FIRST"
				else:
					var r := C26Market.sell(c, _c26_sel)
					_c26_note = ("%s SOLD TO %s FOR %s" % [r.name, c.name_of(r.buyer), C26Market.money(r.fee)]) if r.ok else String(r.error)
					_c26_sel = -1
					c.save(C26Career.slot)
				_show("c26_squad")
			"transfers":
				_c26_sel = -1
				_c26_note = ""
				_show("c26_transfers")
			_:
				_show("c26")
		pass)
	return list


## Players for sale in one division at a time (DIVISION), one position or all (POSITION), dearest
## first; choose one and BUY.
func _c26_transfers(c: C26Career) -> Control:
	var list = _c26_list()
	var divs: Array = c.season.s.divisions
	_c26_div = posmod(_c26_div, divs.size())
	var sale := C26Market.for_sale(c, _c26_pos, _c26_div)
	list.title = "TRANSFERS: %s" % String(divs[_c26_div].name).to_upper()
	for e in sale:
		list.rows.append({"text": _c26_player_line(e.player, "  %s  ASKING %s" % [c.name_of(e.club), C26Market.money(e.asking)]),
			"mine": list.rows.size() == _c26_sel})
	if sale.is_empty():
		list.rows.append({"text": "NOBODY FOR SALE"})
	list.selectable = true
	list.footer = ["BUDGET %s  ·  %s" % [C26Market.money(c.budget), C26Market.window_text(int(c.season.s.day))],
		_c26_note if _c26_note != "" else "CHOOSE A PLAYER, THEN BUY"]
	list.top_buttons = [["position", "POSITION: " + ("ALL" if _c26_pos < 0 else _C26_POS[_c26_pos])], ["division", "OTHER DIVISION"]]
	list.buttons = [["buy", "BUY"], ["squad", "YOUR SQUAD"], ["exit", "EXIT"]]
	if _c26_sel >= 0:
		list.ready.connect(func(): list.show_row(_c26_sel))
	list.row_chosen.connect(func(r: int):
		_c26_sel = -1 if _c26_sel == r else r
		_c26_note = ""
		_show("c26_transfers"))
	list.chosen.connect(func(id: String):
		match id:
			"position":
				_c26_pos = _c26_pos + 1 if _c26_pos < 3 else -1
				_c26_sel = -1
			"division":
				_c26_div += 1
				_c26_sel = -1
			"buy":
				if _c26_sel < 0 or _c26_sel >= sale.size():
					_c26_note = "CHOOSE A PLAYER TO BUY FIRST"
				else:
					var e: Dictionary = sale[_c26_sel]
					var r := C26Market.buy(c, e.club, int(e.index))
					_c26_note = ("%s SIGNED FROM %s FOR %s" % [r.name, c.name_of(e.club), C26Market.money(r.fee)]) if r.ok else String(r.error)
					_c26_sel = -1
					c.save(C26Career.slot)
			"squad":
				_c26_sel = -1
				_c26_note = ""
				_show("c26_squad")
				return
			_:
				_show("c26")
				return
		_show("c26_transfers"))
	return list
