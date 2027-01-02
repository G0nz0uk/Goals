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
const DesignCup := preload("res://scripts/ui/amiga/design_cup.gd")
const LeagueTable := preload("res://scripts/ui/amiga/league_table.gd")
const CareerHub := preload("res://scripts/ui/amiga/career_hub.gd")
const C26List := preload("res://scripts/ui/amiga/c26_list.gd")
const ModernList := preload("res://scripts/ui/modern/modern_list.gd")
const ModernIntl := preload("res://scripts/ui/modern/modern_intl.gd")
const ModernMainMenu := preload("res://scripts/ui/modern/modern_main_menu.gd")
const ModernTeamPicker := preload("res://scripts/ui/modern/modern_team_picker.gd")
const ModernSingleMatch := preload("res://scripts/ui/modern/modern_single_match.gd")
const ModernMatchScreen := preload("res://scripts/ui/modern/modern_match_screen.gd")
const ModernDesignLeague := preload("res://scripts/ui/modern/modern_design_league.gd")
const ModernMenu := preload("res://scripts/ui/modern/modern_menu.gd")
const ModernControls := preload("res://scripts/ui/modern/modern_controls.gd")
## Where the Controls page goes back to: the way in to the options it was opened from.
var _options_return := "original_options"
## DESIGN LEAGUE's choices while OPTIONS is open from it.
static var _design := {}
static var _cup_design := {}
const AmigaMainMenu := preload("res://scripts/ui/amiga/main_menu.gd")
const AmigaSingleMatch := preload("res://scripts/ui/amiga/single_match.gd")
const AmigaTeamsPicker := preload("res://scripts/ui/amiga/teams_picker.gd")
const AmigaMatchScreen := preload("res://scripts/ui/amiga/match_screen.gd")

var _screen: Control
var _current := ""

## The recorded crowd's credits (ZapSplat's licence; Freesound's CC BY: in full in README.md).
const CROWD_CREDIT := "Crowd recordings: ZapSplat (zapsplat.com) and, from freesound.org,\npaulw2k, YannSauvin, klankbeeld (CC BY 4.0), Quistard (CC BY 3.0),\naudiosmedia, felix.blume, huubjeroen, KaleidacousticsAudio. Full credits in the README."

## the owner, 18 Dec: "in the games credits mention it was created by Dino Dini".
const GOAL_CREDIT := "The original Goal! (1993) was created by Dino Dini\nand published by Virgin Games."


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	Settings.apply()
	_hold = preload("res://scripts/ui/hold_repeat.gd").new()
	add_child(_hold)   # up or down held keeps moving (20 Dec)
	var motion := Timer.new()   # what moves on the menu pictures (StadiumMotion)
	motion.wait_time = StadiumPage.TICK
	motion.timeout.connect(StadiumPage.tick)
	add_child(motion)
	motion.start()
	add_child(MenuMusic.new())   # v2: menu music from a file, when there is one (Options > Sound)
	# Remembered choices become this session's defaults.
	OriginalAssets.pitch_surface = Settings.get_value("match", "pitch")
	if OriginalAssets.pitch_surface == "random":  # Options: RANDOM picks one per match
		OriginalAssets.pitch_surface = "norm"
	OriginalAssets.match_length_option = int(Settings.get_value("match", "length"))
	OriginalAssets.remember_lineups = true   # tactics and line-ups kept from match to match (12 Dec)
	if OriginalAssets.selected == ["", ""]:
		OriginalAssets.select_teams(Settings.get_value("match", "home"), Settings.get_value("match", "away"))
	if GameData.ready_to_play():
		C26Bundled.import_if_needed()  # the 2026/27 zips built into the owner's builds, for every team list
	var start := "title"
	if ReplayStore.return_screen != "":
		start = ReplayStore.return_screen
		ReplayStore.return_screen = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--intl-file="):  # tests and screenshots: a tournament file of their own
			Tournament.CURRENT = a.substr(12)
		if a.begins_with("--intl-view="):  # screenshots: groups, knockout or results
			_intl_view = a.substr(12)
		if a.begins_with("--screen="):
			start = a.substr(9)
		if a.begins_with("--c26-slot="):  # tests and screenshots: a career save of their own
			C26Career.slot = a.substr(11)
		if a.begins_with("--c26-stats="):  # screenshots: the stats view shown
			_c26_stats_view = int(a.substr(12))
		if a.begins_with("--c26-graph="):  # screenshots: the finances page's graph
			_c26_money_graph = int(a.substr(12))
		if a.begins_with("--c26-other="):  # screenshots: the other club on its ground and finances pages
			_c26_ground_id = a.substr(12)
			_c26_money_of = a.substr(12)
		if a.begins_with("--c26-view="):  # screenshots: a player's page, club:index:the page he was opened from
			var v := a.substr(11).split(":")
			_c26_view = {"club": v[0], "index": int(v[1]), "back": v[2]}
		if a.begins_with("--c26-comp="):  # screenshots: the competition on the cups screen
			_c26_comp = int(a.substr(11))
		if a.begins_with("--c26-country="):  # screenshots: the club choice in another country
			_c26_country = a.substr(14)
		if a.begins_with("--c26-club="):
			_c26_preview = a.substr(11)
		if a == "--match" and GameData.ready_to_play():
			# Straight into a match (exported builds can't take a scene path).
			get_tree().change_scene_to_file.call_deferred("res://scenes/match.tscn")
			return
	_show(start)
	get_window().files_dropped.connect(_on_files_dropped)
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
			var frames := 20
			for p in OS.get_cmdline_user_args():
				if p.begins_with("--shot-wait="):  # screenshots: frames to wait (animation part-way or settled)
					frames = int(p.substr(12))
			for i in frames:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(a.substr(7))
			get_tree().quit()


## v2 (owner, 21 Dec): a saved goal (.replay) dropped on the window is watched straight away; several are added to the Replays
## page. Not over a page with unsaved work, a LAN game being set up, or the disks' page (it takes its own files).
var _replay_said := ""
func _on_files_dropped(paths: PackedStringArray) -> void:
	if not GameData.ready_to_play() or _screen is ImportScreen or Lan.active() or _current.begins_with("edit:") or _current == "cup_design":
		return
	_replay_said = ReplayStore.open_dropped(paths)
	if _replay_said != "":
		_show("replays")
		_replay_said = ""
	elif not ReplayStore.pending.is_empty():
		get_tree().change_scene_to_file("res://scenes/match.tscn")


static var _bundled_read := false


var _hold: Node
## Where the highlight was on each of the career's pages (20 Dec, "a bit confusing when using a joypad": a page drawn again after a
## choice began at its top, and the career's page at PLAY). Kept while you're in a page and the ones it opens.
var _places := {}


func _keep_place(to: String) -> void:
	if _screen != null and is_instance_valid(_screen) and _screen.has_method("place"):
		_places[_current] = _screen.place()
	if _current == "c26" and to != "c26":   # a page opened from the career's begins at its beginning
		_places = {"c26": _places.get("c26", {})}


func _show(screen_name: String) -> void:
	_keep_place(screen_name)
	ModernStyle.calm = screen_name == _current
	if screen_name not in ["teams", "practice", "single"]:
		OriginalAssets.practice = ""   # only the Practice menu's way to the team choice keeps it
	if _screen:
		_screen.queue_free()
	if not GameData.ready_to_play():
		screen_name = "import"
	elif not _bundled_read:
		_bundled_read = true   # the 2026/27 teams that come with the game are there from the start (18 Dec; before, after a visit to the career)
		C26Bundled.import_if_needed()
	match screen_name:
		"import":
			var importer := ImportScreen.new()
			importer.imported.connect(func(): _show("title"))
			_screen = importer
		"teams", "edit_teams":
			var teams := TeamSelect.new()
			teams.editing = screen_name == "edit_teams"
			teams.back.connect(func(): _show("title"))
			_screen = teams
		"controls":
			var controls := ModernControls.new()
			controls.back.connect(func(): _show(_options_return))
			_screen = controls
		"replays":
			_screen = _replays()
		"options", "original_options", "league_options", "cup_options":   # "options": from Extras, the full page in both styles
			var back_to: String = {"options": "extras", "league_options": "league_design", "cup_options": "cup_design"}.get(screen_name, "title")
			var this := screen_name
			if _modern() or this == "options":
				var options := OptionsScreen.new()
				options.back.connect(func(): _show(back_to))
				options.controls.connect(func(): _options_return = this; _show("controls"))
				options.restyle.connect(func(): _show.call_deferred(this))
				_screen = options
			else:
				var original := AmigaOptions.new()
				original.back.connect(func(): _show(back_to))
				original.restyle.connect(func(): _show.call_deferred(this))
				_screen = original
		"practice":
			_screen = _practice_menu()
		"league":
			_screen = _league_menu()
		"league_design":
			_screen = _league_design()
		"league_table":
			_screen = _league_table()
		"cup":
			_screen = _cup_menu()
		"cup_design":
			_screen = _cup_design_screen()
		"cup_table":
			_screen = _cup_table()
		"comp_stats":
			_screen = _comp_stats()
		_ when screen_name in CompPages.PAGES:
			_screen = _pages.open(screen_name)
		"intl":
			_screen = _intl_menu()
		"intl_pick":
			_screen = _intl_pick()
		"intl_table":
			_screen = _intl_table()
		"trophy":
			_screen = _trophy_scene()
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
			editor.closed.connect(func(): _show("edit_teams"))
			_screen = editor
		"single":
			_screen = _single_match()
		"picker", "picker_league":  # for tests and screenshots
			var picker := _team_picker()
			if screen_name == "picker_league":
				picker.want = 8
			picker.setup(Teams.usable_spec(Settings.get_value("match", "home"), 0), "SINGLE MATCH")
			picker.cancelled.connect(func(): _show("single"))
			_screen = picker
		"match_screen":  # for tests and screenshots
			_screen = _match_screen()
		"extras":
			_screen = _title()
		"quit":
			_screen = _quit_question()
		"lan":   # v2 LAN friendly (Lan)
			var lan: Control = load("res://scripts/ui/lan_screen.gd").new()
			lan.closed.connect(func(): _show("extras"))
			_screen = lan
		"import_data":
			_screen = _import_data()
		_:
			# The original's main menu (rebuilt from recordings), or the modern one (Options >
			# Display > Menu style); F10 opens v2's extras.
			var menu: Control = ModernMainMenu.new() if _modern() else AmigaMainMenu.new()
			menu.activated.connect(_main_menu_choice)
			_screen = menu
			screen_name = "title"
	# v2's own pages share V2Theme: menus in the original font; data screens (team editor,
	# asset browser, import) in the same colours with the clearer system font.
	if screen_name in ["teams", "edit_teams", "lan"] or _screen is OptionsScreen or (screen_name in ["extras", "replays"] and not _modern()):
		_screen.theme = GoalFont.menu_theme()
		_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	elif screen_name in ["browser", "import"] or screen_name.begins_with("edit:"):
		_screen.theme = V2Theme.get_data_theme()
		_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Menu size (Options > Display) applies to v2's pages only; the original's screens fill
	# the window at their own scale.
	var v2_page := screen_name in ["teams", "edit_teams", "browser", "import", "lan"] or _screen is OptionsScreen or (screen_name in ["extras", "replays"] and not _modern()) or screen_name.begins_with("edit:")
	get_window().content_scale_factor = Settings.menu_scale() if v2_page else 1.0
	if _screen.has_method("go_to") and _places.has(screen_name):
		_screen.go_to(_places[screen_name])
	add_child(_screen)
	if _hold != null:
		move_child(_hold, -1)   # asked first about the pad's stick
	_animate(_screen)
	_current = screen_name
	_focus_later(_screen)


## The modern style's screens come in with a little movement (ModernAnimator; v2).
func _animate(screen: Node) -> void:
	if _modern() and screen is Control and ModernStyle.animated():
		screen.add_child(ModernAnimator.new())


## Leaving for a match or the v1 lab: back to the normal scale.
func _exit_tree() -> void:
	get_window().content_scale_factor = 1.0


## Main menu choices. Screens not rebuilt from the original yet open v2's equivalents.
func _main_menu_choice(id: String) -> void:
	match id:
		"single": _show("single")
		"edit": _show("edit_teams")
		"practice": _show("practice")
		"arcade": _show("single")   # was the old Choose teams screen (13 Dec)
		"options": _show("original_options")
		"replays": _show("replays")
		"league": _show("league")
		"cup": _show("cup")
		"intl": _show("intl")
		"career": _show("c26_menu")   # v2 (owner, 6 Dec): the 2026/27 career only; the 1992 one is off the menu
		"extras": _show("extras")
		"quit": _show("quit")


## v2 (owner, 18 Dec: "when you hit quit you get a yes or no option"): the main menu's and Extras'
## Quit. NO is lit first, and Escape or B goes back.
func _quit_question() -> Control:
	var m := ModernMenu.new()
	m.title = "Quit the game?"
	m.items = [{"id": "no", "text": "No", "detail": "Back to the main menu", "primary": true},
		{"id": "yes", "text": "Yes", "detail": "Leave Goals! (everything is already saved)"}]
	m.chosen.connect(func(id: String):
		if id == "yes":
			get_tree().quit()
		else:
			_show("title"))
	return m


func _title() -> Control:
	if _modern():
		var m := ModernMenu.new()
		m.title = "Extras"
		m.subtitle = "v2's own pages.  F10 or Start goes back to the main menu."
		var by := Label.new()
		by.name = "Credits"
		by.text = GOAL_CREDIT
		if ResourceLoader.exists("res://audio/crowd/bed_1.ogg"):   # 18 Dec: the modern menus had no credit
			by.text += "\n" + CROWD_CREDIT
		by.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		by.modulate = Color(1, 1, 1, 0.75)
		by.add_theme_font_size_override("font_size", 13)
		by.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 24)
		by.grow_horizontal = GROW_DIRECTION_BEGIN
		by.mouse_filter = MOUSE_FILTER_IGNORE
		m.add_child(by)
		m.items = [
			{"id": "teams", "text": "Play match", "detail": "Two teams side by side with their kits, the pitch and the length", "primary": true},
			{"id": "replays", "text": "Replays", "detail": "Watch or delete the replays you saved"},
			{"id": "lan", "text": "LAN friendly", "detail": "Play someone on another computer on the same network, or a saved friend"},
			{"id": "options", "text": "Options", "detail": "Everything you can change, in groups"},
			{"id": "edit_teams", "text": "Edit teams and players", "detail": "Search for a team or a player, and change names, skills, kits and looks"},
			{"id": "import_data", "text": "Import and export", "detail": "Teams and players to a spreadsheet and back, and your own ratings"},
			{"id": "browser", "text": "Asset browser", "detail": "Look through the pictures, sounds and data on your Goal! disks"},
			{"id": "lab", "text": "v1 research lab", "detail": "The first port's test bench"},
			{"id": "files", "text": "Change game files", "detail": "Import your Goal! disks again"},
			{"id": "quit", "text": "Quit"},
		]
		m.chosen.connect(func(id: String):
			match id:
				"lab": get_tree().change_scene_to_file("res://v1/play.tscn")
				"files":
					GameData.forget()
					_show("import")
				"quit": _show("quit")
				"import_data":
					_data_return = "extras"
					_data_message = ""
					_show("import_data")
				"exit": _show("title")
				_: _show(id)
			pass)
		return m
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
	logo.texture = ImageTexture.create_from_image(GoalsLogo.make(Ilbm.decode(GameData.read("goal.iff")).to_image(true)))   # "GOALS!" (7 Dec)
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 120)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	box.add_child(logo)
	var sub := Label.new()
	sub.text = "A fan-made port of Goal! (Amiga, 1993), written by Claude"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var made := Label.new()
	made.text = GOAL_CREDIT
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(made)
	# The recorded crowd's licence asks for this credit (ZapSplat Standard licence, free account).
	if ResourceLoader.exists("res://audio/crowd/bed_1.ogg"):
		var credit := Label.new()
		credit.text = CROWD_CREDIT
		credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		credit.modulate = Color(1, 1, 1, 0.6)
		box.add_child(credit)
	for item in [["Play match", func(): _show("teams")],
			["Replays", func(): _show("replays")],
			["LAN friendly", func(): _show("lan")],
			["Options", func(): _show("options")],
			["Edit teams and players", func(): _show("edit_teams")],
			["Import and export", func(): _data_return = "extras"; _data_message = ""; _show("import_data")],
			["Asset browser", func(): _show("browser")],
			["v1 research lab", func(): get_tree().change_scene_to_file("res://v1/play.tscn")],
			["Change game files", func(): GameData.forget(); _show("import")],
			["Quit", func(): _show("quit")]]:
		var b := Button.new()
		b.text = item[0]
		b.pressed.connect(item[1])
		box.add_child(b)
	return page


## v2 (owner, 13 Dec): "on the practice menu we should be able to practice penalties, free kicks,
## corners, throw-ins and choose a single team to play a match with just a single opposition
## keeper". Then the usual team choice: your team on the left, the other side (its keeper, and
## its defenders at the set pieces) on the right.
const PRACTICE_ITEMS := [
	["keeper", "Attack against the keeper", "Your team against the other side's keeper alone: passing and shooting"],
	["penalty", "Penalties", "One penalty after another"],
	["penalty_save", "Saving penalties", "The other side takes penalties at your keeper"],
	["free_kick", "Free kicks", "Free kicks around the edge of the box, with the wall"],
	["corner", "Corners", "Corners from both sides"],
	["throw_in", "Throw-ins", "Throw-ins down both touchlines"],
]
var _practice_focus := 0
func _practice_menu() -> Control:
	var m := ModernMenu.new()
	m.title = "Practice"
	m.subtitle = "Then choose your team (left) and the side you practise against (right)"
	m.items = []
	for it in PRACTICE_ITEMS:
		m.items.append({"id": it[0], "text": it[1], "detail": it[2], "primary": it[0] == "keeper"})
	# the owner, 14 Dec: "on penalties practise be able to choose what goal to shoot at". The view
	# is drawn half a turn round for the bottom goal (MatchView, as at a change of ends).
	var bottom: bool = Settings.get_value("match", "practice_goal") == "bottom"
	m.items.append({"id": "goal", "text": "Goal: %s of the screen" % ("bottom" if bottom else "top"),
		"detail": "The end you practise at (press to change)"})
	m.items.append({"id": "exit", "text": "Back"})
	m.start_focus = _practice_focus
	_practice_focus = 0
	m.chosen.connect(func(id: String):
		if id == "exit":
			_show("title")
			return
		if id == "goal":
			Settings.set_value("match", "practice_goal", "top" if bottom else "bottom")
			_practice_focus = PRACTICE_ITEMS.size()
			_show("practice")
			return
		OriginalAssets.practice = id
		_show("single"))   # 13 Dec (owner: the old Choose teams screen "is horrible to navigate")
	return m


var _replay_sel := -1
func _replays() -> Control:
	if _modern():
		return _modern_replays()
	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)
	page.add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.text = "Saved replays"
	title.add_theme_font_size_override("font_size", 28)
	page.add_child(title)
	var hint := Label.new()
	hint.text = _replay_said if _replay_said != "" else "Save one during a match: Enter to replay, then S. Watching: 1/2/3 speed, Esc back. A friend's .replay file: drop it on this window."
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
	var b_folder := Button.new()
	b_folder.text = "Open folder (to share one)"
	b_folder.pressed.connect(_open_replay_folder)
	row.add_child(b_folder)
	var b_back := Button.new()
	b_back.text = "Back"
	b_back.pressed.connect(func(): _show("title"))
	row.add_child(b_back)
	return page


## v2 (owner, 18 Dec: "a way to share saved goals with friends"): the saved replays' folder in the
## computer's file manager. A .replay file holds positions and names, no original game data; the
## friend's game draws it from their own disks.
func _open_replay_folder() -> void:
	DirAccess.make_dir_recursive_absolute(ReplayStore.folder())
	OS.shell_open(ProjectSettings.globalize_path(ReplayStore.folder()))


## The modern Replays page: the saved replays newest first (date, time, the teams); choose one,
## then WATCH or DELETE (choosing it again watches it).
func _modern_replays() -> Control:
	var files := ReplayStore.list()
	var list = ModernList.new()
	list.title = "Action Replays"
	list.subtitle = "%d saved" % files.size() if not files.is_empty() else "None saved yet"
	_replay_sel = clampi(_replay_sel, -1, files.size() - 1)
	for i in files.size():
		list.rows.append({"text": _replay_title(files[i]), "mine": i == _replay_sel})
	if files.is_empty():
		list.rows.append({"text": "Save one during a match: Enter to watch the replay, then S"})
	list.selectable = not files.is_empty()
	list.footer = [_replay_said if _replay_said != "" else "To share a goal: OPEN FOLDER and send its .replay file. A friend drops the file on their game's window to watch it"]
	list.top_buttons = [["watch", "WATCH"]] if not files.is_empty() else []
	list.buttons = ([["delete", "DELETE"]] if not files.is_empty() else []) + [["folder", "OPEN FOLDER"], ["exit", "BACK"]]
	var watch := func(i: int):
		if i < 0 or i >= files.size():
			return
		var data := ReplayStore.load_file(files[i])
		if data.is_empty():
			list.footer = ["That replay could not be read (saved by an older version?)"]
			list.queue_redraw()
			return
		ReplayStore.pending = data
		get_tree().change_scene_to_file("res://scenes/match.tscn")
	list.row_chosen.connect(func(r: int):
		if r == _replay_sel:
			watch.call(r)
		else:
			_replay_sel = r
			_show("replays"))
	list.chosen.connect(func(id: String):
		match id:
			"watch":
				watch.call(_replay_sel if _replay_sel >= 0 else 0)
			"folder":
				_open_replay_folder()
			"delete":
				if _replay_sel >= 0:
					DirAccess.remove_absolute(ProjectSettings.globalize_path(files[_replay_sel]))
					_replay_sel = -1
					_show("replays")
			_:
				_replay_sel = -1
				_show("title")
		pass)
	if _replay_sel >= 0:
		list.ready.connect(func(): list.show_row(_replay_sel))
	return list


## "2026-11-29T21-12-28_Aberdeen_v_Arsenal.replay" -> "29 Nov 2026, 21:12   Aberdeen v Arsenal".
static func _replay_title(path: String) -> String:
	var base := path.get_file().get_basename()
	var stamp := base.get_slice("_", 0)
	var teams := base.substr(stamp.length() + 1).replace("_", " ")
	var d := stamp.get_slice("T", 0).split("-")
	var t := stamp.get_slice("T", 1).split("-")
	if d.size() == 3 and t.size() >= 2:
		var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
		return "%d %s %s, %s:%s   %s" % [int(d[2]), months[clampi(int(d[1]) - 1, 0, 11)], d[0], t[0], t[1], teams]
	return base.replace("_", " ")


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


## The team picker in the chosen menu style (both take the same settings and signals).
func _team_picker() -> Control:
	return ModernTeamPicker.new() if _modern() else AmigaTeamsPicker.new()


## Single Match (the original's screen, or the modern one); teams and speeds are remembered in
## Settings. Teams from lists no longer offered (the disk's, owner 5 Dec) give way to North London Red v
## West London Blue (Teams.usable_spec).
func _single_match() -> Control:
	var screen: Control = ModernSingleMatch.new() if _modern() else AmigaSingleMatch.new()
	for side in 2:
		var key := "home" if side == 0 else "away"
		var spec := Teams.usable_spec(Settings.get_value("match", key), side)
		if spec != Settings.get_value("match", key):
			Settings.set_value("match", key, spec)
	screen.teams = [Settings.get_value("match", "home"), Settings.get_value("match", "away")]
	screen.speeds = Settings.get_value("match", "speeds").duplicate()
	var jc: Array = Settings.get_value("match", "controllers")
	if jc.size() == 2 and jc.all(func(x): return x in ["J", "C"]):
		screen.controllers = jc.duplicate()
		if "names" in screen:
			screen.names = ["PLAYER 1" if jc[0] == "J" else "COMPUTER 1", "PLAYER 2" if jc[1] == "J" else "COMPUTER"]
	screen.quit.connect(func(): _show("practice" if OriginalAssets.practice != "" else "title"))
	if OriginalAssets.practice != "" and "heading" in screen:
		for it in PRACTICE_ITEMS:
			if it[0] == OriginalAssets.practice:
				screen.heading = "Practice: " + String(it[1])
	screen.pick_team.connect(func(side: int):
		Settings.set_value("match", "speeds", screen.speeds)
		Settings.set_value("match", "controllers", screen.controllers.duplicate())
		var picker := _team_picker()
		picker.setup(screen.teams[side], "Single match: the %s team" % ("home" if side == 0 else "away") if _modern() else "SINGLE MATCH")
		picker.cancelled.connect(func(): _show("single"))
		picker.picked.connect(func(spec: String):
			Settings.set_value("match", "home" if side == 0 else "away", spec)
			_show("single"))
		_replace(picker))
	screen.play.connect(func():
		Settings.set_value("match", "speeds", screen.speeds)
		Settings.set_value("match", "controllers", screen.controllers.duplicate())
		var table := MatchFlow.speeds()
		for side in 2:
			OriginalAssets.side_speed[side] = int(table[screen.speeds[side]]) if table.size() == 5 else 250
		OriginalAssets.select_teams(screen.teams[0], screen.teams[1])
		OriginalAssets.home_computer = screen.controllers[0] == "C"
		OriginalAssets.away_human = screen.controllers[1] == "J"   # player 2 (7 Dec)
		if screen.controllers[0] == "C" and screen.controllers[1] == "J":
			# Player 1 away, the computer at home (8 Dec): player 1 is always side 0, so the
			# away team is side 0 (OriginalAssets.single_swapped).
			OriginalAssets.select_teams(screen.teams[1], screen.teams[0])
			OriginalAssets.single_swapped = true
			var speeds := OriginalAssets.side_speed.duplicate()
			OriginalAssets.side_speed[0] = speeds[1]
			OriginalAssets.side_speed[1] = speeds[0]
		_replace(_match_screen()))
	return screen


## LEAGUE: the original's league menu (session 3 frame 575), or the modern one, which says
## what each choice would open (the league in progress, the one saved).
func _league_menu() -> Control:
	if not _modern():
		var menu := LeagueMenu.new()
		menu.buttons = LeagueMenu.WITH_COUNTRY + [LeagueMenu.COUNTRY + ["A COUNTRY'S LEAGUE"]]
		menu.chosen.connect(_league_choice)
		return menu
	var m := ModernMenu.new()
	m.title = "League"
	m.subtitle = "Your own league of 2026/27 teams" if not Teams.disk_teams() else "Your own league"
	var current := League.load_from()
	var saved := League.load_from(League.SAVED)
	var describe := func(l: League) -> String:
		var played := l.fixtures.filter(func(f): return f.played).size()
		return "%s: %d teams, %d of %d matches played%s" % [String(l.name).capitalize(), l.teams.size(), played, l.fixtures.size(),
			", finished" if l.completed() else ""]
	var has_current := current != null and not current.teams.is_empty()
	m.items = [
		{"id": "continue", "text": "Continue", "detail": describe.call(current) if has_current else "No league in progress",
			"primary": has_current, "enabled": has_current},
		{"id": "new", "text": "New competition", "detail": "Name it, choose the rules, then the teams", "primary": not has_current},
		{"id": "real", "text": "A country's league", "detail": "England, Germany, Spain ... season after season, with promotion and relegation"},
		{"id": "restart", "text": "Restart", "detail": "The same league again from the first match" if has_current else "No league in progress",
			"enabled": has_current},
		{"id": "load", "text": "Load", "detail": ("Saved with SAVE on the table: " + describe.call(saved)) if saved else "Nothing saved yet (SAVE on the league table)",
			"enabled": saved != null},
		{"id": "exit", "text": "Back"},
	]
	m.chosen.connect(_league_choice)
	return m


func _league_choice(id: String) -> void:
	var current := League.load_from()
	match id:
		"new":
			_design = {}
			_show("league_design")
		"real":
			_pages.begin("league")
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


## Options' computer and keeper level as a design screen was opened (MatchLevels.follow).
var _design_levels := MatchLevels.UNSET.duplicate()
var _pages := CompPages.new(self)   # the chosen teams, a country's league or cup

func _league_design() -> Control:
	var design: Control = ModernDesignLeague.new() if _modern() else DesignLeague.new()
	if not _design.is_empty():
		MatchLevels.follow(_design, _design_levels)
		design.settings = _design
	_design_levels = MatchLevels.options()
	design.cancelled.connect(func(): _show("league"))
	design.options.connect(func():
		_design = design.settings
		_show("league_options"))
	design.play.connect(func(settings: Dictionary):
		_design = settings
		_choose_teams("league", settings, int(settings.teams), func(teams: Array):
			var l := League.new()
			l.name = settings.name
			l.teams = teams
			l.plays = settings.plays
			l.win_points = settings.win_points
			l.computer_level = settings.computer_level
			l.human_level = settings.human_level
			l.levels = [int(settings.difficulty), int(settings.keeper_level)]
			l.make_fixtures()
			l.save()
			_show("league_table")))
	return design


## The teams for a custom league or cup, then the page of them (CompPages), whose START calls `start` with them. already: back
## from that page, [the teams, those drawn at random].
func _choose_teams(kind: String, settings: Dictionary, want: int, start: Callable, already := []) -> void:
	var picker := _team_picker()
	picker.want = want
	if kind == "league":
		picker.grow_to = League.MAX_TEAMS
	if _modern():
		picker.title = "Choose %d teams" % want
		picker.setup("", String(settings.name).capitalize())
	else:
		picker.setup("national.tms:" if kind == "league" else "", settings.name)
	if not already.is_empty():
		picker.restore(already[0], already[1])
	picker.cancelled.connect(func(): _show(kind + "_design"))
	picker.picked_many.connect(func(teams: Array):
		var drawn: Dictionary = picker.drawn
		for spec in drawn.keys():
			if not teams.any(func(t): return t.spec == spec):
				drawn.erase(spec)
		_pages.choose_from(kind, teams, drawn, func(): _choose_teams(kind, settings, want, start, [_pages.teams, _pages.drawn]), start))
	_replace(picker)


# ---- the Cup (cup.gd; the original's Cup Competition, v2's rules) ----

## CUP: the original-style competition menu (the League's, titled CUP COMPETITION) or the modern
## one.
func _cup_menu() -> Control:
	var current := Cup.load_from()
	var saved := Cup.load_from(Cup.SAVED)
	if not _modern():
		var menu := LeagueMenu.new()
		menu.title = "CUP COMPETITION"
		menu.buttons = LeagueMenu.WITH_COUNTRY + [LeagueMenu.COUNTRY + ["A COUNTRY'S CUP"]]
		menu.chosen.connect(_cup_choice)
		return menu
	var m := ModernMenu.new()
	m.title = "Cup"
	m.subtitle = "Your own knockout cup"
	var describe := func(c: Cup) -> String:
		var w := c.winner()
		return "%s: %d teams, %s" % [String(c.name).capitalize(), c.teams.size(),
			("won by %s" % c.team_name(w).capitalize()) if w >= 0 else String(c.rounds[-1].name).capitalize() if not c.rounds.is_empty() else "not started"]
	var has_current := current != null and not current.teams.is_empty()
	m.items = [
		{"id": "continue", "text": "Continue", "detail": describe.call(current) if has_current else "No cup in progress", "primary": has_current, "enabled": has_current},
		{"id": "new", "text": "New competition", "detail": "Name it, choose the rounds and rules, then the teams", "primary": not has_current},
		{"id": "real", "text": "A country's cup", "detail": "The English Cup, the German Cup, the Spanish Cup ... as one of its clubs"},
		{"id": "restart", "text": "Restart", "detail": "The same teams, drawn again" if has_current else "No cup in progress", "enabled": has_current},
		{"id": "load", "text": "Load", "detail": ("Saved with SAVE: " + describe.call(saved)) if saved else "Nothing saved yet (SAVE on the cup screen)", "enabled": saved != null},
		{"id": "exit", "text": "Back"},
	]
	m.chosen.connect(_cup_choice)
	return m


func _cup_choice(id: String) -> void:
	var current := Cup.load_from()
	match id:
		"new":
			_cup_design = {}
			_show("cup_design")
		"real":
			_pages.begin("cup")
		"restart":
			if current:
				current.restart()
				current.save()
				_show("cup_table")
		"load":
			var saved := Cup.load_from(Cup.SAVED)
			if saved:
				saved.save()
				_show("cup_table")
		"continue":
			_show("cup_table" if current else "cup_design")
		_:
			_show("title")


func _cup_design_screen() -> Control:
	var design: Control
	if _modern():
		design = ModernDesignLeague.new()
		design.cup = true
		design.settings = ModernDesignLeague.cup_settings()
	else:
		design = DesignCup.new()
	if not _cup_design.is_empty():
		MatchLevels.follow(_cup_design, _design_levels)
		design.settings = _cup_design
	_design_levels = MatchLevels.options()
	design.cancelled.connect(func(): _show("cup"))
	design.options.connect(func():
		_cup_design = design.settings
		_show("cup_options"))
	design.play.connect(func(settings: Dictionary):
		_cup_design = settings
		var n := Cup.teams_for(int(settings.rounds))
		_choose_teams("cup", settings, n, func(teams: Array):
			var c := Cup.new()
			c.name = settings.name
			c.rounds_count = int(settings.rounds)
			c.stages = settings.stages.duplicate(true)
			c.computer_level = int(settings.computer_level)
			c.human_level = int(settings.human_level)
			c.levels = [int(settings.difficulty), int(settings.keeper_level)]
			c.teams = teams
			c.start()
			c.save()
			_show("cup_table")))
	return design


var _cup_round := -1   # the round shown (-1: the latest)


## A cup round as result cards (modern style): each match of each tie, then how a tie of more
## than one match was decided.
func _cup_round_cards(c: Cup, r: int) -> Array:
	var out := []
	if c.rounds.is_empty():
		return out
	for t in c.rounds[r].ties:
		var mine := bool(c.teams[t.a].human) or bool(c.teams[t.b].human)
		for m in t.matches:
			var from := out.size()
			out.append_array(MatchDetails.card_rows(c.team_name(m.home), c.team_name(m.away), int(m.hg), int(m.ag), bool(m.played),
				_time_note(bool(m.et), m.pens, String(m.kind)), m.get("details", {}), mine))
			if c.country == "":   # teams from anywhere: whose flag
				out[from].m.flags = [TeamCatalogue.home_of(c.teams[m.home].spec)[0], TeamCatalogue.home_of(c.teams[m.away].spec)[0]]
		if t.matches.size() > 1 and String(t.how) != "":
			out.append({"text": ("%s %s" % [c.team_name(t.winner), String(t.how)]) if int(t.winner) >= 0 else String(t.how), "small": true, "mine": mine})
	return out + c.bye_rows(r)
var _cup_note := ""

## The cup: a round's ties and results, the next match; PLAY (a human team's match, else a
## quick result), SKIP (quick results to the next human match or the round's end), SAVE, EXIT,
## and OTHER ROUND to look back.
func _cup_table() -> Control:
	var c := Cup.load_from()
	var list = _c26_list()
	if c == null or c.teams.is_empty():
		list.title = "CUP"
		list.rows = [{"text": "NO CUP IN PROGRESS: CHOOSE NEW COMPETITION"}]
		list.buttons = [["exit", "EXIT"]]
		list.chosen.connect(func(_id): _show("cup"))
		return list
	var shown := c.rounds.size() - 1 if _cup_round < 0 else clampi(_cup_round, 0, c.rounds.size() - 1)
	list.title = "%s: %s" % [String(c.name), String(c.rounds[shown].name)]
	list.rows = _cup_round_cards(c, shown) if _modern() else c.round_rows(shown)
	var at := c.next_match()
	var w := c.winner()
	var next_text := ""
	if w >= 0:
		next_text = "CUP COMPLETED: %s WIN THE CUP" % c.team_name(w)
	elif not at.is_empty():
		var m := c.match_at(at)
		next_text = "NEXT: %s V %s (%s)" % [c.team_name(m.home), c.team_name(m.away),
			{"match": "ONE MATCH", "leg1": "1ST LEG", "leg2": "2ND LEG"}.get(String(m.kind), "REPLAY")]
	list.footer = [next_text, _cup_note if _cup_note != "" else (("LAST: " + c.last_result) if c.last_result != "" else "")]
	if not _modern() and not c.last_details.is_empty():   # the modern cards show it in the list
		list.footer.append(MatchDetails.line(c.last_details).to_upper())
	_cup_note = ""
	if not at.is_empty():
		list.top_buttons = [["play", "PLAY" if c.human_in(at) else "PLAY (QUICK)"], ["skip", "SKIP"]]
	list.buttons = ([["round", "OTHER ROUND"]] if c.rounds.size() > 1 else []) + [["stats", "STATS"], ["save", "SAVE"], ["exit", "EXIT"]]
	list.chosen.connect(func(id: String):
		match id:
			"play":
				if c.human_in(at):
					_play_cup_match(c, at)
					return
				var r := c.quick(at, RandomNumberGenerator.new())
				c.record(at, int(r.hg), int(r.ag), bool(r.et), r.pens, {}, r.ft)
				c.save()
				_cup_round = -1
			"skip":
				# Quick results up to the next human team's match (or the cup's end).
				var guard := 0
				while guard < 300:
					guard += 1
					var a := c.next_match()
					if a.is_empty() or (c.human_in(a) and guard > 1):
						break
					var r := c.quick(a, RandomNumberGenerator.new())
					c.record(a, int(r.hg), int(r.ag), bool(r.et), r.pens, {}, r.ft)
				c.save()
				_cup_round = -1
			"round":
				_cup_round = (shown + 1) % c.rounds.size()
			"stats":
				_comp_stats_of = "cup"
				_comp_stats_view = 0
				_show("comp_stats")
				return
			"save":
				_cup_note = "SAVED: LOAD ON THE CUP MENU BRINGS IT BACK" if c.save(Cup.SAVED) else "NOT SAVED: THE FILE COULDN'T BE WRITTEN"
			_:
				_cup_round = -1
				_show("cup")
				return
		_show("cup_table"))
	return list


## A cup match with a human team: that team is side 0; the rule (extra time, penalties, away
## goals) goes to the match (match_view.gd), and the result comes back to Cup.record.
# ---- the League's and the Cup's results and players' tables (MatchDetails; owner, 6 Dec) ----

var _comp_stats_of := "league"   # "league" or "cup"
var _comp_stats_view := 0        # _COMP_VIEWS
const _COMP_VIEWS := [["results", "RESULTS"], ["scorers", "SCORERS"], ["yellow", "YELLOWS"], ["red", "REDS"], ["motm", "MOTM"]]


## Every played match with its scorers and minutes, cards and man of the match, newest first.
func _comp_results(comp) -> Array:
	var games := []   # [home name, hg, away name, ag, extra, details, human, stage, note]
	if comp is Tournament:
		for i in comp.fixtures.size():
			var tf: Dictionary = comp.fixtures[i]
			if tf.played:
				var extra: String = (" AET" if bool(tf.et) else "") + ((" (PENS %d-%d)" % [int(tf.pens[0]), int(tf.pens[1])]) if (tf.pens as Array).size() == 2 else "")
				games.append([comp.team_name(tf.home), int(tf.hg), comp.team_name(tf.away), int(tf.ag), "  %s%s" % [comp.stage_name(i), extra],
					tf.get("details", {}), comp.human_in(i), comp.stage_name(i), _time_note(bool(tf.et), tf.pens)])
	elif comp is League:
		for i in comp.fixtures.size():
			var f: Dictionary = comp.fixtures[i]
			if f.played:
				games.append([comp.team_name(f.home), int(f.home_goals), comp.team_name(f.away), int(f.away_goals), "",
					f.get("details", {}), comp.human_in(i), "", "FT"])
	else:
		for r in comp.rounds:
			for t in r.ties:
				for m in t.matches:
					if m.played:
						var extra: String = (" AET" if bool(m.et) else "") + ((" (PENS %d-%d)" % [int(m.pens[0]), int(m.pens[1])]) if (m.pens as Array).size() == 2 else "")
						games.append([comp.team_name(m.home), int(m.hg), comp.team_name(m.away), int(m.ag), "  %s%s" % [String(r.name), extra],
							m.get("details", {}), bool(comp.teams[m.home].human) or bool(comp.teams[m.away].human), String(r.name),
							_time_note(bool(m.et), m.pens, String(m.kind))])
	games.reverse()
	var rows := []
	if _modern():
		var stage := "-"
		for g in games:
			if String(g[7]) != stage and String(g[7]) != "":
				stage = String(g[7])
				rows.append({"text": stage.to_upper(), "heading": true})
			rows.append_array(MatchDetails.card_rows(String(g[0]), String(g[2]), g[1], g[3], true, String(g[8]), g[5], g[6]))
		return rows
	for g in games:
		rows.append({"text": "%s %d  %s %d%s" % [String(g[0]).to_upper(), g[1], String(g[2]).to_upper(), g[3], g[4]], "mine": g[6]})
		var d := MatchDetails.line(g[5])
		if d != "":
			rows.append({"text": "    " + d.to_upper(), "small": true, "mine": g[6]})
	return rows


## A result card's note under the score: "FT", "AET", "AET  ·  Pens 3-4", "1st leg  ·  FT" ...
func _time_note(et: bool, pens: Array, kind := "") -> String:
	var t := "AET" if et else "FT"
	if pens.size() == 2:
		t += "  ·  Pens %d-%d" % [int(pens[0]), int(pens[1])]
	var leg: String = {"leg1": "1st leg", "leg2": "2nd leg"}.get(kind, "Replay" if kind.begins_with("replay") else "")
	return (leg + "  ·  " + t) if leg != "" else t


## RESULTS (every match's scorers, minutes, cards, man of the match), then the players' tables:
## top scorers, yellow cards, red cards, man of the match awards.
func _comp_stats() -> Control:
	for a in OS.get_cmdline_user_args():   # screenshots
		if a.begins_with("--stats-of="):
			_comp_stats_of = a.substr(11)
		elif a.begins_with("--stats-view="):
			_comp_stats_view = int(a.substr(13))
	var comp = League.load_from() if _comp_stats_of == "league" else (Tournament.load_from() if _comp_stats_of == "intl" else Cup.load_from())
	if "--league-demo" in OS.get_cmdline_user_args():  # screenshots: a league in memory only
		var demo := League.new()
		for t in ["England", "Denmark", "Cyprus", "R.C.S.", "Italy", "Spain"]:
			demo.teams.append({"spec": "national.tms:" + t, "name": t, "human": t == "England"})
		demo.make_fixtures()
		var rr := RandomNumberGenerator.new()
		rr.seed = 4
		for k in 9:
			var q: Vector2i = demo.quick_result(k, rr)
			demo.record(k, q.x, q.y)
		comp = demo
	var list = _c26_list()
	var back: String = {"league": "league_table", "intl": "intl_table"}.get(_comp_stats_of, "cup_table")
	if comp == null:
		list.title = "NO COMPETITION"
		list.buttons = [["back", "BACK"]]
		list.chosen.connect(func(_id): _show(back))
		return list
	var view: Array = _COMP_VIEWS[_comp_stats_view]
	list.title = "%s: %s" % [String(comp.name).to_upper(), {"results": "RESULTS", "scorers": "TOP SCORERS", "yellow": "YELLOW CARDS",
		"red": "RED CARDS", "motm": "MAN OF THE MATCH AWARDS"}[view[0]]]
	if view[0] == "results":
		list.rows = _comp_results(comp)
	else:
		var i := 0
		for e in MatchDetails.leaders(comp.stats, view[0], 50):
			i += 1
			list.rows.append({"text": "%2d  %s  (%s)  %d" % [i, C26View.scorer_name(e.name).to_upper(), String(e.team).to_upper(), e.n],
				"rank": [i, C26Teams.nice_name(String(e.name)), C26Teams.nice_name(String(e.team)), e.n]})
	if list.rows.is_empty():
		list.rows = [{"text": "NOTHING YET: PLAY OR SKIP SOME MATCHES"}]
	list.footer = ["QUICK RESULTS' SCORERS AND CARDS ARE MADE UP FROM THE TEAM FILES"]
	list.top_buttons = _COMP_VIEWS.map(func(v): return [v[0], v[1]])
	list.set("picked", view[0])   # the modern list marks the view on show
	list.buttons = [["back", "BACK"]]
	list.chosen.connect(func(id: String):
		for k in _COMP_VIEWS.size():
			if _COMP_VIEWS[k][0] == id:
				_comp_stats_view = k
				_show("comp_stats")
				return
		_show(back))
	return list


# ---- International: the World Finals and the European Finals (Tournament; owner, 6 Dec) ----

var _intl_kind := "world"
var _intl_view := ""       # "groups" or "knockout"; "" follows the stage in play
var _intl_note := ""


func _intl_menu() -> Control:
	C26Bundled.import_if_needed()   # the national teams come with the bundled squads
	var t := Tournament.load_from()
	var missing: bool = Tournament.eligible("world").size() < 48
	if _modern():
		var screen = ModernIntl.new()
		screen.view = "menu"
		screen.tournament = t
		screen.note = _intl_note if _intl_note != "" else ("The national teams aren't imported: choose your OpenSWOS file on the 2026/27 menu" if missing else "")
		_intl_note = ""
		screen.chosen.connect(_intl_menu_choice)
		return screen
	var list = _c26_list()
	list.title = "INTERNATIONAL"
	list.rows = [{"text": "WORLD FINALS", "heading": true},
		{"text": "48 NATIONS IN 12 GROUPS OF 4: THE TOP TWO AND THE 8 BEST THIRDS GO THROUGH"},
		{"text": "ROUND OF 32, ROUND OF 16, QUARTER-FINALS, SEMI-FINALS, THIRD PLACE, FINAL"},
		{"text": "EUROPEAN FINALS", "heading": true},
		{"text": "24 NATIONS IN 6 GROUPS OF 4: THE TOP TWO AND THE 4 BEST THIRDS GO THROUGH"},
		{"text": "ROUND OF 16, QUARTER-FINALS, SEMI-FINALS, FINAL"},
		{"text": "AFRICAN FINALS", "heading": true},
		{"text": "24 NATIONS IN 6 GROUPS OF 4, AS THE EUROPEAN FINALS, WITH A MATCH FOR THIRD PLACE"},
		{"text": "NATIONS SERIES", "heading": true},
		{"text": "54 NATIONS IN FOUR LEAGUES, HOME AND AWAY: PLAY-OFFS TO GO UP OR STAY UP, AND LEAGUE A'S FINALS"}]
	if t:
		var next := t.next_index()
		list.rows.append({"text": "IN PROGRESS", "heading": true})
		list.rows.append({"text": "%s: %s" % [t.name, ("CHAMPIONS " + t.team_name(t.champion()).to_upper()) if t.completed() else ("NEXT " + t.fixture_text(next) if next >= 0 else "")], "mine": true})
	list.footer = [_intl_note if _intl_note != "" else ("THE NATIONAL TEAMS AREN'T IMPORTED: CHOOSE YOUR OPENSWOS FILE ON THE 2026/27 MENU" if missing
		else "CHOOSE A TOURNAMENT, THEN YOUR NATION"), "KNOCKOUT MATCHES GO TO EXTRA TIME AND PENALTIES"]
	_intl_note = ""
	list.buttons = [["world", "WORLD FINALS"], ["euro", "EUROPEAN FINALS"], ["africa", "AFRICAN FINALS"], ["nations", "NATIONS SERIES"]] + ([["continue", "CONTINUE"]] if t else []) + [["exit", "EXIT"]]
	list.chosen.connect(_intl_menu_choice)
	return list


func _intl_menu_choice(id: String) -> void:
	if Tournament.KINDS.has(id):
		if Tournament.eligible(id).size() < int(Tournament.KINDS[id].teams):
			_intl_note = "NOT ENOUGH NATIONAL TEAMS: IMPORT YOUR OPENSWOS FILE FIRST"
			_show("intl")
			return
		_intl_kind = id
		_start_levels = MatchLevels.options()
		_show("intl_pick")
	elif id == "continue":
		_intl_view = ""
		_show("intl_table")
	else:
		_show("title")


## The computer and keeper level of what is being started (MatchLevels; v2, 28 Dec), and its two buttons on the original-style
## lists: each press the next level. "level:0:2" is a modern page's drop-down (level 0, its third choice).
var _start_levels := MatchLevels.UNSET.duplicate()
var _level_lit := ""   # the level button just pressed: lit again on the page drawn anew

func _light_level(list) -> void:
	if list is C26List:
		list.start_button = _level_lit
	_level_lit = ""


func _level_buttons() -> Array:
	return [["level:0", "COMPUTER: %s" % String(MatchLevels.NAMES[_start_levels[0]]).to_upper()], ["level:1", "KEEPERS: %s" % String(MatchLevels.NAMES[_start_levels[1]]).to_upper()]]


func _level_pressed(id: String) -> bool:
	if not id.begins_with("level:"):
		return false
	var i := int(id.get_slice(":", 1))
	_level_lit = "level:%d" % i
	_start_levels[i] = int(id.get_slice(":", 2)) if id.count(":") > 1 else MatchLevels.harder(_start_levels[i])
	return true


## Starts the tournament with your nation (spec; "" to watch).
func _intl_start(kind: String, spec: String, levels: Array) -> void:
	var t := Tournament.create(kind, spec)
	t.levels = levels.duplicate()
	if not t.save():
		_intl_note = "NOT SAVED: THE FILE COULDN'T BE WRITTEN"
		_show("intl")
		return
	_intl_view = ""
	_show("intl_table")


## Choosing your nation: the tournament's teams first, then every other nation it may have (one
## of those takes the place of the weakest team of its confederation); or none, to watch.
func _intl_pick() -> Control:
	var kind := _intl_kind
	if _start_levels[0] < 0:
		_start_levels = MatchLevels.options()
	if _modern():
		var screen = ModernIntl.new()
		screen.view = "pick"
		screen.kind = kind
		screen.chosen.connect(func(id: String):
			if id.begins_with("nation:"):
				_intl_start(kind, id.substr(7), screen.levels)
			elif id == "watch":
				_intl_start(kind, "", screen.levels)
			else:
				_show("intl"))
		return screen
	var list = _c26_list()
	list.title = "%s: CHOOSE YOUR NATION" % Tournament.KINDS[kind].name
	var field := Tournament.default_field(kind)
	var specs := [""]
	list.rows = [{"text": "NO NATION: WATCH THE TOURNAMENT (EVERY MATCH A QUICK RESULT)"}, {"text": "IN THE TOURNAMENT", "heading": true}]
	specs.append("-")
	var sorted := field.duplicate()
	sorted.sort_custom(func(a, b): return String(a.name) < String(b.name))
	for n in sorted:
		list.rows.append({"text": "%s  (%s)" % [String(n.name).to_upper(), n.conf]})
		specs.append(n.spec)
	list.rows.append({"text": "OTHER NATIONS: REPLACE THE WEAKEST OF THEIR CONFEDERATION", "heading": true})
	specs.append("-")
	for n in Tournament.eligible(kind):
		if not field.any(func(f): return f.spec == n.spec):
			list.rows.append({"text": "%s  (%s)" % [String(n.name).to_upper(), n.conf]})
			specs.append(n.spec)
	list.selectable = true
	list.footer = ["%d NATIONS" % field.size(), "CHOOSE THE NATION YOU PLAY"]
	list.buttons = _level_buttons() + [["random", "RANDOM"], ["back", "BACK"]]
	_light_level(list)
	list.row_chosen.connect(func(r: int):
		if r < 0 or r >= specs.size() or specs[r] == "-":
			return
		_intl_start(kind, String(specs[r]), _start_levels))
	list.chosen.connect(func(id: String):
		if id == "random":
			var from := specs.filter(func(s): return s not in ["", "-"])
			_intl_start(kind, String(from[randi() % from.size()]), _start_levels)
		else:
			_show("intl_pick" if _level_pressed(id) else "intl"))
	return list


func _intl_table() -> Control:
	var t := Tournament.load_from()
	var list = _c26_list()
	if t == null:
		list.title = "INTERNATIONAL"
		list.rows = [{"text": "NO TOURNAMENT IN PROGRESS: CHOOSE ONE ON THE INTERNATIONAL PAGE"}]
		list.buttons = [["exit", "EXIT"]]
		list.chosen.connect(func(_id): _show("intl"))
		return list
	var next := t.next_index()
	var knockout_on := t.fixtures.any(func(f): return String(f.stage) != "group")
	var view := _intl_view if _intl_view != "" else ("knockout" if knockout_on else "groups")
	if t.kind == "nations" and next >= 0 and String(t.fixtures[next].stage) == "po" and _intl_view == "":
		view = "playoffs"
	if view == "playoffs" and (not _modern() or t.kind != "nations"):
		view = "knockout"   # the classic list has them all
	# "results" (owner, 12 Dec: "you can't see the scores in the menu easily or who scored"): every
	# match so far as result cards (score, scorers and minutes, cards, MOTM), for both styles.
	if _modern() and view != "results":
		var screen = ModernIntl.new()
		screen.view = "hub"
		screen.tournament = t
		screen.hub_view = view
		screen.note = _intl_note
		_intl_note = ""
		screen.chosen.connect(func(id: String):
			if id.begins_with("view:"):
				_intl_view = id.substr(5)
				_show("intl_table")
			else:
				_intl_table_action(t, id, view))
		return screen
	var mine := 0
	if view == "results":
		var heading := ""
		for i in t.fixtures.size():
			var f: Dictionary = t.fixtures[i]
			if not bool(f.played):
				continue
			var h := t.stage_name(i)
			if h != heading:
				heading = h
				list.rows.append({"text": h, "heading": true})
			var human := t.human_in(i)
			if human:
				mine = list.rows.size()
			list.rows.append_array(MatchDetails.card_rows(t.team_name(f.home), t.team_name(f.away), int(f.hg), int(f.ag), true,
				_time_note(bool(f.et), f.pens), f.get("details", {}), human))
		if list.rows.is_empty():
			list.rows = [{"text": "NO MATCHES PLAYED YET"}]
	elif view == "groups":
		list.table = true
		for g in t.groups.size():
			list.rows.append({"cells": ["", "GROUP " + t.group_name(g), "", "", "", "", "", "", ""], "heading": true})
			var rows := t.group_table(g)
			for k in rows.size():
				var r: Dictionary = rows[k]
				var human := bool(t.teams[r.team].human)
				if human:
					mine = list.rows.size()
				list.rows.append({"cells": [k + 1, t.team_name(r.team), r.p, r.w, r.d, r.l, r.gf, r.ga, r.pts], "mine": human,
					"zone": t.zone(g, k)})
	else:
		var stage := ""
		for i in t.fixtures.size():
			var f: Dictionary = t.fixtures[i]
			if String(f.stage) == "group":
				continue
			if t.stage_name(i) != stage:
				stage = t.stage_name(i)
				list.rows.append({"text": stage, "heading": true})
			var human := t.human_in(i)
			if human and (mine == 0 or not f.played):
				mine = list.rows.size()
			if _modern():
				list.rows.append_array(MatchDetails.card_rows(t.team_name(f.home), t.team_name(f.away), int(f.hg), int(f.ag), bool(f.played),
					_time_note(bool(f.et), f.pens), f.get("details", {}), human))
			elif f.played:
				list.rows.append({"text": "%s %d  %s %d%s%s" % [t.team_name(f.home).to_upper(), int(f.hg), t.team_name(f.away).to_upper(), int(f.ag),
					"  A.E.T." if bool(f.et) else "", ("  PENS %d-%d" % [int(f.pens[0]), int(f.pens[1])]) if (f.pens as Array).size() == 2 else ""], "mine": human})
				var d := MatchDetails.line(f.get("details", {}))
				if d != "":
					list.rows.append({"text": "    " + d.to_upper(), "small": true, "mine": human})
			else:
				list.rows.append({"text": "%s V %s" % [t.team_name(f.home).to_upper(), t.team_name(f.away).to_upper()], "mine": human})
		if list.rows.is_empty():
			list.rows = [{"text": "THE KNOCKOUT ROUNDS ARE DRAWN WHEN THE GROUPS ARE OVER"}]
	list.title = "%s: %s" % [t.name, view.to_upper()]
	var next_text := ""
	if t.completed():
		next_text = "%s ARE THE CHAMPIONS" % t.team_name(t.champion()).to_upper()
	elif next >= 0:
		next_text = "NEXT: " + t.fixture_text(next)
	var human_team: int = ModernIntl._human_team(t)
	if t.completed() and human_team >= 0 and t.move_text(human_team) != "":
		next_text += "  ·  YOU " + t.move_text(human_team).to_upper()
	var absent := t.absent_lines(human_team) if human_team >= 0 else []
	if not absent.is_empty():
		next_text += "  ·  " + "; ".join(absent)
	list.footer = [next_text, _intl_note if _intl_note != "" else (("LAST: " + t.last_result) if t.last_result != "" else ""),
		MatchDetails.line(t.last_details) if not t.last_details.is_empty() and not (_modern() and view == "knockout") else ""]
	_intl_note = ""
	if next >= 0:
		list.top_buttons = [["play", "PLAY" if t.human_in(next) else "PLAY (QUICK)"], ["skip", "SKIP"]]
	list.buttons = ["groups", "knockout", "results"].filter(func(v): return v != view).map(func(v): return ["view:" + v, String(v).to_upper()]) + ([["trophy", "TROPHY"]] if TrophyScreen.won(t) else []) + [["stats", "STATS"], ["exit", "EXIT"]]
	list.chosen.connect(func(id: String): _intl_table_action(t, id, view))
	list.ready.connect(func(): list.show_row(mine))
	return list


## The cup lifted after a final your nation won (the owner, 27 Dec; scripts/ui/trophy), and again from TROPHY on the tournament's page.
func _trophy_scene() -> Control:
	var t := Tournament.load_from()
	if not TrophyScreen.won(t):
		return _intl_table()
	var scene := TrophyScreen.new()
	scene.tournament = t
	scene.done.connect(func(): _show("intl_table"))
	return scene


func _intl_table_action(t: Tournament, id: String, view: String) -> void:
	match id:
		"trophy":
			_show("trophy")
			return
		"play":
			var at := t.next_index()
			if at >= 0 and t.human_in(at):
				_play_intl_match(t, at)
				return
			if at >= 0:
				var r := t.quick(at, RandomNumberGenerator.new())
				t.record(at, int(r.hg), int(r.ag), bool(r.et), r.pens, {}, r.ft)
				t.save()
			_intl_view = ""
		"skip":
			# Quick results up to your nation's next match (or the end).
			var guard := 0
			while guard < 300:
				guard += 1
				var a := t.next_index()
				if a < 0 or (t.human_in(a) and guard > 1):
					break
				var r := t.quick(a, RandomNumberGenerator.new())
				t.record(a, int(r.hg), int(r.ag), bool(r.et), r.pens, {}, r.ft)
			t.save()
			_intl_view = ""
		"view":
			_intl_view = "knockout" if view == "groups" else "groups"
		"view:groups", "view:knockout", "view:results", "view:playoffs":
			_intl_view = id.substr(5)
		"stats":
			_comp_stats_of = "intl"
			_comp_stats_view = 0
			_show("comp_stats")
			return
		_:
			_show("intl")
			return
	_show("intl_table")


## Your nation's match: your nation is side 0; knockout matches go to extra time and penalties
## (match_view.gd), and the result comes back to Tournament.record.
func _play_intl_match(t: Tournament, i: int) -> void:
	var f: Dictionary = t.fixtures[i]
	var swapped := not bool(t.teams[f.home].human)
	var human: Dictionary = t.teams[f.away] if swapped else t.teams[f.home]
	var other: Dictionary = t.teams[f.home] if swapped else t.teams[f.away]
	OriginalAssets.intl_match = i
	OriginalAssets.intl_swapped = swapped
	OriginalAssets.intl_away = swapped and not t.neutral(i)
	var table := MatchFlow.speeds()
	if table.size() == 5:
		OriginalAssets.side_speed[0] = int(table[clampi(t.human_level, 0, 4)])
		OriginalAssets.side_speed[1] = int(table[clampi(t.human_level if bool(other.human) else t.computer_level, 0, 4)])
	OriginalAssets.select_teams(human.spec, other.spec)
	# Injured and banned players sit this one out (Tournament._after_match).
	for side in 2:
		var ti := (int(f.away) if swapped else int(f.home)) if side == 0 else (int(f.home) if swapped else int(f.away))
		var why := t.unavailable(ti)
		OriginalAssets.unavailable[side] = why
		if not why.is_empty():
			BestLineup.leave_out(OriginalAssets.match_team_copy(side), why)
	_replace(_match_screen())


func _play_cup_match(c: Cup, at: Array) -> void:
	var m := c.match_at(at)
	var swapped := not bool(c.teams[m.home].human)
	var human: Dictionary = c.teams[m.away] if swapped else c.teams[m.home]
	var other: Dictionary = c.teams[m.home] if swapped else c.teams[m.away]
	OriginalAssets.cup_match = at
	OriginalAssets.cup_swapped = swapped
	var table := MatchFlow.speeds()
	if c.country != "":   # as a career's
		OriginalAssets.side_speed = _career_speeds()
	elif table.size() == 5:
		OriginalAssets.side_speed[0] = int(table[clampi(c.human_level, 0, 4)])
		OriginalAssets.side_speed[1] = int(table[clampi(c.human_level if bool(other.human) else c.computer_level, 0, 4)])
	OriginalAssets.select_teams(human.spec, other.spec)
	_replace(_match_screen())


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
	if table.league.country != "" and table.league.next_human() >= 0 and table.league.finish_round(RandomNumberGenerator.new()) > 0:
		table.league.save()   # the others' matches of the round just played
	table.buttons = _league_buttons(table.league)
	if _modern():
		return _modern_league_table(table.league, "")
	table.chosen.connect(_table_choice)
	return table


## The modern league table: the table (the human teams tinted), the next match and the last
## result, PLAY (a human team's match; otherwise a quick result, as SKIP), SKIP, SAVE, EXIT.
## `club`: the Goal! career's club (its table), or "" for the League.
var _league_note := ""
func _modern_league_table(l: League, club: String) -> Control:
	var list = ModernList.new()
	list.title = String(l.name).capitalize() if l.name != "" else "League"
	list.table = true
	var mine := 0
	var rows := l.table()
	for i in rows.size():
		var r: Dictionary = rows[i]
		var team: Dictionary = l.teams[r.team]
		var own: bool = team.spec == club if club != "" else bool(team.human)
		list.rows.append({"cells": [i + 1, String(team.name), r.p, r.w, r.d, r.l, r.gf, r.ga, r.pts], "mine": own, "form": r.form, "zone": l.zone(i)})
		if own:
			mine = i
	var next := l.next_index()
	if l.country != "" and next >= 0:
		var on := l.next_human() if l.next_human() >= 0 else next
		list.subtitle = "Season %d  ·  Next: %s v %s" % [l.season, String(l.teams[l.fixtures[on].home].name), String(l.teams[l.fixtures[on].away].name)]
	elif l.teams.is_empty():
		list.subtitle = "No league in progress: choose New competition on the League menu"
	elif next < 0:
		list.subtitle = "League completed: %s are the champions" % String(l.teams[rows[0].team].name)
	else:
		list.subtitle = "Next: %s v %s%s" % [String(l.teams[l.fixtures[next].home].name), String(l.teams[l.fixtures[next].away].name),
			"" if club != "" or l.human_in(next) else "  (two computer teams: a quick result)"]
	if club == "":
		list.footer = [("Last result: " + l.last_result) if l.last_result != "" else "No matches played yet",
			MatchDetails.line(l.last_details) if not l.last_details.is_empty() else "",
			_league_note if _league_note != "" else "PLAY: your next match. SKIP: a quick result for it, and for the others' matches that day" if l.country != "" else "Human teams' matches are played; SKIP gives the next match a quick result"]
		_league_note = ""
		var extra := _league_buttons(l).filter(func(b): return b[0] in ["rest", "mine", "end"]).map(func(b): return [b[0], b[3]])
		list.top_buttons = ([["play", "PLAY"]] if next >= 0 else []) + extra
		list.buttons = ([["skip", "SKIP"]] if next >= 0 else []) + [["stats", "STATS"], ["save", "SAVE"], ["exit", "EXIT"]]
		list.chosen.connect(_table_choice)
	list.ready.connect(func(): list.show_row(mine))
	return list


## The table's buttons as the original style has them, with v2's: REST OF SEASON and SEASON'S END in a country's league, TO MY MATCH
## in a chosen one while computer teams' matches come first.
func _league_buttons(l: League) -> Array:
	var extra := []
	var next := l.next_index()
	if l.country != "":
		extra = [["rest", -1, Rect2(), "REST OF SEASON"]] if next >= 0 else [["end", -1, Rect2(), "SEASON'S END"]]
	elif next >= 0 and l.next_human() > next:
		extra = [["mine", -1, Rect2(), "TO MY MATCH"]]
	if extra.is_empty():
		return LeagueTable.BUTTONS
	var out: Array = LeagueTable.BUTTONS.duplicate(true)
	out.insert(2, extra[0])
	var widths := [32, 32, 74, 38, 34, 32]
	var x := 29
	for i in out.size():
		out[i][2] = Rect2(x, 207, widths[i], 10)
		x += widths[i] + 6
	return out


func _table_choice(id: String) -> void:
	var l := League.load_from()
	if l == null or l.teams.is_empty():
		_show("league")
		return
	var next := l.next_index()
	match id:
		"play", "skip":
			if next < 0:
				return
			var yours := l.next_human()
			if l.country != "" and yours >= 0:
				l.play_to(yours if id == "play" else yours + 1, RandomNumberGenerator.new())
				l.save()
				if id == "play":
					_play_league_match(l, yours)
				else:
					_show("league_table")
				return
			if id == "play" and l.human_in(next):
				_play_league_match(l, next)
				return
			var r := l.quick_result(next, RandomNumberGenerator.new())
			l.record(next, r.x, r.y)
			l.save()
			_show("league_table")
		"mine", "rest":   # v2 (28 Dec): on to your next match, or to the season's end
			l.play_to(l.next_human() if id == "mine" else -1, RandomNumberGenerator.new())
			l.save()
			_show("league_table")
		"end":
			_show("league_end")
		"stats":
			_comp_stats_of = "league"
			_comp_stats_view = 0
			_show("comp_stats")
		"save":
			_league_note = "Saved: LOAD on the League menu brings it back" if l.save(League.SAVED) else "Not saved: the file couldn't be written"
			_show("league_table")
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
	if l.country != "":   # v2: a country's league, as a career's
		OriginalAssets.side_speed = _career_speeds()
	elif table.size() == 5:
		OriginalAssets.side_speed[0] = int(table[clampi(l.human_level, 0, 4)])
		OriginalAssets.side_speed[1] = int(table[clampi(l.human_level if bool(other.human) else l.computer_level, 0, 4)])
	OriginalAssets.select_teams(human.spec, other.spec)
	_replace(_match_screen())


## v2 career mode (career.gd). CAREER on the main menu: a career in progress offers NEW
## CAREER / CONTINUE / EXIT (the league menu's look); otherwise straight to choosing a club.
func _career_menu() -> Control:
	if _modern():
		var m := ModernMenu.new()
		m.title = "Career"
		m.subtitle = "Manage a club season after season"
		var c26 := C26Career.current(C26Career.slot)
		var old := Career.load_from()
		m.items = [
			{"id": "c26", "text": "2026/27 season", "primary": true,
				"detail": ("Your career: %s, %s, %s" % [c26.name_of(c26.club).capitalize(), c26.season.s.label, C26Calendar.today(c26).capitalize()]) if c26
					else "England's four divisions, the cups and the transfer market"},
			{"id": "continue", "text": "Continue Goal! career", "enabled": old != null,
				"detail": ("%s, %s" % [old.club_name().capitalize(), old.season_text().capitalize()]) if old else "No Goal! career yet"},
			{"id": "new", "text": "New Goal! career", "detail": "The original's 1992 leagues, with promotion and relegation"},
			{"id": "exit", "text": "Back"},
		]
		m.chosen.connect(func(id: String):
			var dest := {"new": "career_new", "continue": "career" if Career.exists() else "career_new", "c26": "c26_menu"}
			_show(dest.get(id, "title")))
		return m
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
	picker.FILES = Teams.all_files(Teams.DISK_FILES, true)  # the Goal! career is built on the disk's leagues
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
	if _modern():
		return _career_hub_modern()
	var hub := CareerHub.new()
	hub.career = Career.load_from()
	hub.chosen.connect(func(id: String): _career_choice(hub.career, id, hub.queue_redraw))
	return hub


## PLAY / SKIP / NEXT SEASON / TABLE / EXIT on the career hub (both styles); refresh redraws it.
func _career_choice(c: Career, id: String, refresh: Callable) -> void:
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
			refresh.call()
	elif id == "skip":
		c.skip(rng)
		c.save()
		refresh.call()
	elif id == "next":
		c.next_season()
		c.save()
		refresh.call()
	elif id == "table":
		_career_division = c.division()
		_show("career_table")
	else:
		_show("title")


## The Goal! career hub in the modern style (a ModernList page, like the 2026/27 career's):
## the same facts as the original-style hub (amiga/career_hub.gd) and the same buttons.
func _career_hub_modern() -> Control:
	var hub = ModernList.new()
	var c := Career.load_from()
	if c == null:
		hub.title = "CAREER"
		hub.rows = [{"text": "NO CAREER SAVED"}]
		hub.buttons = [["exit", "EXIT"]]
		hub.chosen.connect(func(_id): _show("title"))
		return hub
	var l := c.league()
	hub.title = c.club_name()
	var row: Dictionary = {}
	for r in l.table():
		if l.teams[r.team].spec == c.club:
			row = r
	hub.rows.append({"text": "%s  %s" % [c.season_text(), l.name], "heading": true})
	hub.rows.append({"text": "POSITION %s   PLAYED %d   POINTS %d" % [Career.ordinal(c.position()), row.get("p", 0), row.get("pts", 0)], "mine": true})
	if c.over():
		var st := c.standings()
		hub.rows.append({"text": "%s FINAL" % c.season_text(), "heading": true})
		for d in c.divisions.size():
			hub.rows.append({"text": "%s CHAMPIONS: %s" % [c.division_names[d], c.name_of(st.champions[d])]})
		if not st.up.is_empty():
			hub.rows.append({"text": "PROMOTED: " + ", ".join(st.up.map(func(s): return c.name_of(s)))})
			hub.rows.append({"text": "RELEGATED: " + ", ".join(st.down.map(func(s): return c.name_of(s)))})
		hub.rows.append({"text": "%s FINISHED %s IN %s" % [c.club_name(), Career.ordinal(c.position()), c.division_names[c.division()]], "mine": true})
		var outcome := c.outcome(st)
		if outcome != "":
			hub.rows.append({"text": outcome, "mine": true})
		hub.top_buttons = [["next", "NEXT SEASON"]]
	else:
		hub.rows.append({"text": "NEXT MATCHES", "heading": true})
		for f in c.upcoming(CareerHub.ROWS):
			hub.rows.append({"text": "%s  %s" % ["H" if f.home else "A", f.opponent]})
		for i in range(l.fixtures.size() - 1, -1, -1):
			var f: Dictionary = l.fixtures[i]
			if f.played and l.human_in(i):
				hub.rows.append({"text": "LAST RESULT", "heading": true})
				hub.rows.append({"text": "%s %d %s %d" % [l.team_name(f.home), f.home_goals, l.team_name(f.away), f.away_goals]})
				break
		hub.top_buttons = [["play", "PLAY"], ["skip", "SKIP"]]
	if not c.history.is_empty():
		var h: Dictionary = c.history[-1]
		var text := "LAST SEASON: %s IN %s" % [Career.ordinal(h.position), c.division_names[h.division]]
		if h.outcome != "":
			text += ", " + h.outcome
		hub.rows.append({"text": text})
	hub.buttons = [["table", "TABLE"], ["exit", "EXIT"]]
	hub.chosen.connect(func(id: String): _career_choice(c, id, func(): _show("career")))
	return hub


## The division tables: the club's division first, OTHER DIVISION switches.
var _career_division := 0
func _career_table() -> Control:
	var table := LeagueTable.new()
	var c := Career.load_from()
	if c == null:
		return _career_hub()
	_career_division = clampi(_career_division, 0, c.divisions.size() - 1)
	if _modern():
		var list = _modern_league_table(c.divisions[_career_division], c.club)
		list.buttons = ([["division", "OTHER DIVISION"]] if c.divisions.size() > 1 else []) + [["exit", "EXIT"]]
		list.chosen.connect(func(id: String):
			if id == "division":
				_career_division = (_career_division + 1) % c.divisions.size()
				_show("career_table")
			else:
				_show("career"))
		return list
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
	# v2 career: both sides at the career level (Options > Rules; the owner, 8 Dec: "on career mode
	# you can't choose the level"; SEMI-PRO by default), so a league or single match played
	# before doesn't carry its speeds over.
	OriginalAssets.side_speed = _career_speeds()
	OriginalAssets.select_teams(c.club, l.teams[f.home if swapped else f.away].spec)
	_replace(_match_screen())


## The original match screen: toss, referee, pitch, wind, then hold fire to start.
func _match_screen() -> Control:
	# A new match: the referee is picked afresh and the wind starts calm (the original's Options
	# Wind default is Off, $e65e; v2 has no Wind option yet).
	OriginalAssets.match_referee = int(Settings.get_value("match", "referee"))  # Options: -1 RANDOM
	OriginalAssets.match_wind = Vector2i.ZERO
	if Settings.get_value("match", "pitch") == "random":
		OriginalAssets.pitch_surface = AmigaMatchScreen.SURFACES[randi() % 4]  # RANDOM: the original's four
	if Settings.get_value("match", "wind"):
		OriginalAssets.match_wind = AmigaMatchScreen.roll_wind()  # $150dc: rolled at match setup
	var args := OS.get_cmdline_user_args()
	if "--match-screen=wind" in args or "--match-screen=half" in args:  # screenshots
		OriginalAssets.match_wind = Vector2i(-4 * 0x3d70 - 100, 2 * 0x3d70 + 100)  # shows 2▼ 4◄
	var screen := (ModernMatchScreen.new() if _modern() else AmigaMatchScreen.new()) as AmigaMatchScreen
	screen.toss_winner = randi() % 2
	screen.can_advise = bool(Settings.get_value("match", "assistant")) and not Lan.active() and not OriginalAssets.home_computer and not OriginalAssets.away_human and OriginalAssets.practice == ""
	screen.locked = OriginalAssets.competition() and not Settings.get_value("match", "choose_in_competitions")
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
			report.attendance = Stadiums.attendance(OriginalAssets.side_team(0), OriginalAssets.side_team(1))
			report.stats = {"corners": [0, 1], "throw_ins": [0, 2], "goal_kicks": [1, 6], "percentage": [54, 46]}
			# --report-page=1 (ratings) or 2 (the first player's figures): made-up ratings for
			# each side's eleven and a substitute, for screenshots (17 Dec).
			for a in args:
				if a.begins_with("--report-page="):
					var page := int(a.get_slice("=", 1))
					for side in 2:
						var t := OriginalAssets.side_team(side)
						if t == null:
							continue
						report.players[side] = t.players
						report.team_names[side] = t.name
						var xi := t.lineup()
						for i in xi.size():
							var e := {"side": side, "name": String(xi[i].name).to_upper(), "rating": 8.4 - i * 0.2 - side * 0.7,
								"position": int(xi[i].position), "energy": 1.0 - i * 0.04, "goals": 1 if i == 0 and side == 0 else 0, "touches": 30 - i,
								"on_ball": 1500 - i * 60, "on_ball_seconds": 810 - i * 30, "passes": 22 - i, "passes_ok": 18 - i,
								"shots": 3, "won": 4, "lost": 2, "keeper": i == 0, "saves": 3 if i == 0 else 0, "motm": i == 0 and side == 0}
							if i == 9:
								e["sub_off"] = 67
							if i in [6, 8, 9, 10]:   # goals, penalties and cards to look at
								e.merge({"goals": [2, 0, 5, 0, 1][i - 6], "penalties": [1, 0, 2, 0, 0][i - 6], "yellow": [0, 0, 1, 1, 1][i - 6], "red": i == 10, "own_goals": 1 if i == 9 else 0}, true)
							report.ratings.append(e)
						var bench := t.players.filter(func(p): return int(p.shirt) >= 12)
						if not bench.is_empty():
							report.ratings.append({"side": side, "name": String(bench[0].name).to_upper(), "rating": 6.6, "position": int(bench[0].position),
								"sub_on": 67, "touches": 6, "on_ball_seconds": 95, "passes": 4, "passes_ok": 3})
					report.ratings.sort_custom(func(x, y): return x.rating > y.rating)
					report.aggregate = "AGGREGATE 3-2"
					report.ready.connect(func():
						report._page = 1
						if page == 2:
							report._open(report.ratings[0])
						report.queue_redraw(), CONNECT_DEFERRED)
			screen.add_child(report), CONNECT_DEFERRED)
	if "--match-screen=half" in args:
		screen.state = screen.State.BREAK
		screen.score = [0, 7]
	screen.quit.connect(func():
		var page := OriginalAssets.leave_match()   # a competition's match stays to play
		_show("single" if page == "title" else page))
	screen.start_match.connect(func():
		OriginalAssets.toss_winner = screen.toss_winner
		OriginalAssets.match_referee = screen.referee
		OriginalAssets.match_wind = screen.wind
		var choice: String = screen.pitches[screen.surface]
		var on: Array = AmigaMatchScreen.pitch_of(choice)
		OriginalAssets.pitch_surface = on[0]
		OriginalAssets.evening = on[1]
		if "random" in screen.pitches:   # a single match: what was chosen, RANDOM and EVENING too, is there next time
			Settings.set_value("match", "pitch", "norm" if choice == "evening" else choice)
			Settings.set_value("match", "pitch_evening", choice == "evening")
		elif Settings.get_value("match", "pitch") != "random":
			Settings.set_value("match", "pitch", OriginalAssets.pitch_surface)
		get_tree().change_scene_to_file("res://scenes/match.tscn"))
	return screen


func _replace(screen: Control) -> void:
	if _screen:
		_screen.queue_free()
	_screen = screen
	ModernStyle.calm = false
	add_child(_screen)
	if _hold != null:
		move_child(_hold, -1)
	_animate(_screen)


# ---- Import and export: the one page for it (owner, 18 Dec: "too many areas to export and import
# data, it's confusing"; before, Import data, Export and import teams, and buttons in Options, the
# career menu, Edit Teams and the team editor) ----

var _data_message := ""
var _data_return := "title"


## EXPORT writes every team and player to a spreadsheet (TeamCsv); IMPORT takes any file the game
## knows and tells them apart by what is in them (_import_any). All kept on this computer (user://).
func _import_data() -> Control:
	C26Bundled.import_if_needed()
	var players := PlayerFile.count()
	var own := players > 0 and not TeamBase.active() and PlayerFile.enabled()
	var teams: int = Teams.pack().teams.size()
	var now := ("Ratings: your own file, %d players" % players if own else "Ratings: the ones that come with the game") \
		+ (". Your changes: %d team%s" % [teams, "" if teams == 1 else "s"] if teams > 0 else "")
	var items := [
		{"id": "import", "text": "Import", "primary": true, "detail": "Choose a file: teams.csv, a player ratings file, or the 2026/27 pack or squads (zip). The game works out which it is"},
		{"id": "export", "text": "Export", "detail": "Every team and player, with your changes, to " + TeamCsv.default_path()},
		{"id": "changes", "text": "Export only my changes", "detail": "What you have changed, to send to somebody: " + TeamCsv.changes_path()},
		{"id": "folder", "text": "Open the folder", "detail": TeamCsv.folder()},
		{"id": "exit", "text": "Back"},
	]
	var menu
	if _modern():
		var m := ModernMenu.new()
		m.title = "Import and export"
		m.subtitle = _data_message if _data_message != "" else now
		m.items = items
		menu = m
	else:
		menu = _c26_list()
		menu.title = "IMPORT AND EXPORT"
		menu.rows.append({"text": now.to_upper()})
		for it in items.filter(func(it): return String(it.id) != "exit"):
			menu.rows.append({"text": String(it.text).to_upper(), "heading": true})
			menu.rows.append({"text": String(it.detail).to_upper()})
		if _data_message != "":
			menu.rows.append({"text": "LAST", "heading": true})
			for line in _data_message.split("\n"):
				menu.rows.append({"text": line.to_upper()})
		menu.buttons = [["import", "IMPORT"], ["export", "EXPORT"], ["changes", "MY CHANGES"], ["folder", "FOLDER"], ["exit", "EXIT"]]
	menu.chosen.connect(func(id: String):
		match id:
			"import":
				_c26_pick_file("Choose the file to import", func(path: String):
					_data_message = _import_any(path)
					_show("import_data"), "*.csv, *.zip ; Spreadsheets and zips", TeamCsv.folder())
			"export":
				var r := TeamCsv.export_all(Teams.match_files())
				if r.ok:
					AlteredClubs.export_names(String(r.path).get_base_dir().path_join(AlteredClubs.NAMES_CSV))
				_data_message = ("Exported %d teams, %d players to %s" % [r.teams, r.players, r.path]) if r.ok else "Export failed: " + String(r.error)
				_show("import_data")
			"changes":
				var r := TeamCsv.export_changes(Teams.match_files())
				if not r.ok:
					_data_message = "Export failed: " + String(r.error)
				elif int(r.teams) == 0:
					_data_message = "You haven't changed any teams or players yet (Edit teams, or import a spreadsheet)"
				else:
					_data_message = "Exported your changes, %d player%s in %d team%s, to %s" % [r.players, "" if int(r.players) == 1 else "s", r.teams, "" if int(r.teams) == 1 else "s", r.path]
				_show("import_data")
			"folder":
				DirAccess.make_dir_recursive_absolute(TeamCsv.folder())
				if Settings.is_steam_deck() or OS.shell_open(TeamCsv.folder()) != OK:
					# Game Mode has no file manager to open: say where it is.
					_data_message = "The folder: " + TeamCsv.folder()
					_show("import_data")
			_:
				_data_message = ""
				_show(_data_return)
		pass)
	return menu


## Imports a file of any kind the game reads; what happened, in words.
func _import_any(path: String) -> String:
	if path.to_lower().ends_with(".zip"):
		if C26Pack.read(path).ok:
			var p := C26Pack.import(path)
			return ("2026/27 pack imported: %d clubs" % p.teams.size()) if p.ok else "Pack not imported: " + "; ".join(p.errors)
		var pack := C26Pack.load_pack(_c26_pack_id()) if _c26_pack_id() != "" else {}
		if pack.is_empty():
			return "Not imported: this isn't the 2026/27 pack, and squads need the pack first"
		var palette := Kits.palette(OriginalBinary.file("master.dex"))
		var r := C26Squads.import(path, pack, palette)
		if not r.ok:
			return "Not imported: " + "; ".join(r.errors)
		var w := C26Teams.import_world(path, palette)
		return "Squads imported: %d clubs%s%s" % [r.matched, ("; other countries: %d teams in %d lists" % [w.teams, w.lists]) if w.ok else "",
			("; not matched: " + ", ".join(r.unmatched)) if not r.unmatched.is_empty() else ""]
	var f := TeamCsv.open(path)
	if f == null:
		return "Can't open " + path.get_file()
	var columns := Array(f.get_csv_line(TeamCsv.separator(f))).map(func(c): return String(c).strip_edges().trim_prefix("\ufeff").to_lower())
	f.close()
	if "name" in columns and "yours" in columns:
		var n := AlteredClubs.import_names(path)
		return "%s: %d names of leagues, cups and grounds" % [path.get_file(), n.count] if n.ok else "Not imported: can't read " + path.get_file()
	if ["file", "team", "player"].all(func(c): return c in columns):
		var r := TeamCsv.import_file(path)
		if not r.ok:
			return "Not imported: " + "; ".join(r.errors)
		var beside := path.get_base_dir().path_join(AlteredClubs.NAMES_CSV)
		if FileAccess.file_exists(beside):   # your own names for the leagues, cups and grounds, with it
			AlteredClubs.import_names(beside)
		C26Europe.forget()
		return "%s: %d players read, %s%s" % [path.get_file(), r.rows, "%d team%s changed" % [r.teams, "" if int(r.teams) == 1 else "s"] if int(r.teams) > 0 else "nothing different from the game",
			("; problems: " + "; ".join(r.errors.slice(0, 4))) if not r.errors.is_empty() else ""]
	var r := PlayerFile.import(path)
	return ("Player ratings file imported: %d players, used in place of the game's own ratings (Options, Teams, turns it off)" % int(r.players)) if r.ok else "Not imported: " + String(r.error)


# ---- the 2026/27 career (scripts/career26, docs/CAREER_2026_PLAN.md E) ----

var _c26_message := ""          # the last import's outcome, on the 2026/27 menu
var _c26_division := 0          # club choice and tables: the division shown
var _c26_comp := 0              # cups: the competition shown
var _c26_results_turned := false
var _c26_day := -1              # results: the day shown (-1 the latest)


func _c26_pack_id() -> String:
	var ids := C26Pack.installed().keys()
	ids.sort()
	return ids[0] if not ids.is_empty() else ""


func _c26_screen(screen_name: String) -> Control:
	var c: C26Career = null
	if not screen_name in ["c26_menu", "c26_club", "c26_club_div", "c26_club_list", "c26_club_preview", "c26_club_ground"]:
		c = C26Career.current(C26Career.slot)
		if c == null:
			screen_name = "c26_menu"
	# Sacked, or out of work: the JOBS page until a club takes you on (C26Jobs); a summer's tournament is shown once.
	if c != null and screen_name == "c26":
		var lifted := C26Trophies.unseen(c)
		if lifted != "":
			C26Trophies.seen(c, lifted)
			_c26_trophy = lifted
			_c26_trophy_back = "c26"
			screen_name = "c26_trophy"
		elif C26Summers.unseen(c):
			screen_name = "c26_intl"
		elif c.club == "" or (C26Jobs.on() and String(c.jobs.get("sack", "")) != ""):
			screen_name = "c26_jobs"
		elif C26Tips.unseen(c):   # a new season: the bookmakers' predictions first (30 Dec)
			c.tips.seen = true
			_c26_tips_of = maxi(c.division_index(), 0)
			_c26_tips_back = "c26"
			screen_name = "c26_tips"
	elif c != null and c.club == "" and not screen_name in ["c26_jobs", "c26_intl", "c26_table", "c26_cups", "c26_results", "c26_history"]:
		screen_name = "c26_jobs"
	match screen_name:
		"c26_trophy":
			return _c26_trophy_scene(c)
		"c26_tips":
			return _c26_tips(c)
		"c26_jobs":
			return _c26_jobs(c)
		"c26_intl":
			return _c26_intl(c)
		"c26_club":
			return _c26_club()
		"c26_club_div":
			return _c26_club_div()
		"c26_club_list":
			return _c26_club_list()
		"c26_club_preview":
			return _c26_club_preview()
		"c26_club_ground":
			return _c26_club_ground()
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
		"c26_sell":
			return _c26_squad(c, true)
		"c26_team":
			return _c26_team(c)
		"c26_fixtures":
			return _c26_fixtures(c)
		"c26_ins_outs":
			return _c26_ins_outs(c)
		"c26_transfers":
			return _c26_transfers(c)
		"c26_filters":
			return _c26_filters(c)
		"c26_player":
			return _c26_player(c)
		"c26_clubs":
			return _c26_clubs(c)
		"c26_clubview":
			return _c26_clubview(c)
		"c26_scorers":
			return _c26_scorers(c)
		"c26_stats":
			return _c26_stats(c)
		"c26_seasons":
			return _c26_seasons(c)
		"c26_club_season":
			if _c26_club_stats_of == "":
				_c26_club_stats_of = c.club
			return _c26_club_season(c)
		"c26_news":
			return _c26_news(c)
		"c26_deals":
			return _c26_deals(c)
		"c26_wishlist":
			return _c26_wishlist(c)
		"c26_free":
			return _c26_free(c)
		"c26_freeplayer":
			return _c26_free_player(c)
		"c26_contracts":
			return _c26_contracts(c)
		"c26_assistant":
			return _c26_assistant(c)
		"c26_stadium":
			return _c26_stadium(c)
		"c26_ground":
			return _c26_ground(c)
		"c26_finances":
			return _c26_finances(c)
		"c26_money":
			return _c26_money(c)
		"c26_board":
			var b = _c26_list()
			b.title = "%s BOARD" % c.name_of(c.club)
			b.rows = C26Board.rows(c)
			c.save(C26Career.slot)
			b.buttons = [["finances", "FINANCES"], ["stadium", "STADIUM"], ["squad", "SQUAD"], ["transfers", "TRANSFERS"], ["exit", "BACK"]]
			b.chosen.connect(func(id: String):
				_c26_plan = ""
				_c26_sel = -1
				_c26_note = ""
				_c26_money_of = c.club
				_c26_money_back = "c26_board"
				_show("c26" if id == "exit" else "c26_" + id))
			return b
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
	var saved := C26Career.current(C26Career.slot)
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
	menu.buttons = [["new", "NEW"], ["continue", "CONTINUE"], ["data", "IMPORT"], ["exit", "EXIT"]]
	# The saved career's own levels, to change at any time (v2, 28 Dec; MatchLevels).
	menu.set("start_button", _level_lit)   # (the original-style list's)
	var its: Array = MatchLevels.resolve(saved.levels) if saved else []
	if saved:
		menu.top_buttons = [["cpu", "COMPUTER: %s" % String(MatchLevels.NAMES[its[0]]).to_upper()], ["keepers", "KEEPERS: %s" % String(MatchLevels.NAMES[its[1]]).to_upper()]]
	if not pack.is_empty():   # only while there's something missing (18 Dec: one place to import)
		menu.buttons = menu.buttons.filter(func(b): return b[0] != "data")
	if _modern():
		var m := ModernMenu.new()
		m.title = "Career 2026/27"
		m.subtitle = "  ·  ".join(_c26_message.split("
")) if _c26_message != "" else "England's four divisions or another country's leagues, the cups and the transfer market"
		m.items = [
			{"id": "continue", "text": "Continue", "primary": saved != null, "enabled": saved != null,
				"detail": ("%s, %s, %s" % [saved.name_of(saved.club).capitalize(), saved.season.s.label, C26Calendar.today(saved).capitalize()]) if saved else "No career saved yet"},
			{"id": "new", "text": "New career", "primary": saved == null and not pack.is_empty(), "enabled": not pack.is_empty() or not C26World.countries().is_empty(),
				"detail": "Choose a country, a league and a club (replaces the saved career)" if not pack.is_empty() else "Import the 2026/27 pack first"},
			{"id": "data", "text": "Import", "detail": "The 2026/27 pack and squads"},
			{"id": "exit", "text": "Back"},
		]
		if saved:
			m.items.insert(2, {"id": "cpu", "text": "Computer: %s" % MatchLevels.NAMES[its[0]], "detail": "Your saved career's matches: press to change"})
			m.items.insert(3, {"id": "keepers", "text": "Keepers: %s" % MatchLevels.NAMES[its[1]], "detail": "Both goalkeepers in your saved career's matches: press to change"})
		if not pack.is_empty():
			m.items = m.items.filter(func(it): return it.id != "data")
		for i in m.items.size():
			if m.items[i].id == _level_lit:
				m.start_focus = i
		menu.queue_free()
		menu = m
	_level_lit = ""
	menu.chosen.connect(func(id: String):
		match id:
			"data":
				_data_return = "c26_menu"
				_show("import_data")
			"new":
				if pack.is_empty() and C26World.countries().is_empty():
					_c26_message = "Import the pack or the squads first (Import)"
					_show("c26_menu")
				else:
					_start_levels = MatchLevels.options()
					_show("c26_club")
			"continue":
				_show("c26" if saved else "c26_menu")
			"cpu", "keepers":
				var i := 0 if id == "cpu" else 1
				saved.levels[i] = MatchLevels.harder(its[i])
				saved.save(C26Career.slot)
				_level_lit = id
				_show("c26_menu")
			_:
				_c26_message = ""
				_show("title")
		pass)  # (a lambda can't end on a match block)
	return menu


func _c26_pick_file(title: String, done: Callable, filter := "*.zip ; Zip files", folder := "") -> void:
	var d := FileDialog.new()
	d.title = title
	d.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.use_native_dialog = not Settings.is_steam_deck()   # the Deck's own (portal) dialog misbehaved in Game Mode (owner, 7 Dec)
	d.filters = PackedStringArray([filter])
	if folder != "" and DirAccess.dir_exists_absolute(folder):
		d.current_dir = folder
	d.file_selected.connect(func(path: String):
		d.queue_free()
		done.call(path))
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered_ratio(0.6)


## Choosing the club (v2, owner 6 Dec: "a better way to choose ... see a club's squad and its
## transfer budget before taking the job"): the country (England from the pack, the rest of
## Europe from the imported world file, C26World), its division, its clubs (strength in the
## division, squad value, budget), then the club's squad with TAKE THE JOB. A new career replaces
## the saved one only once the job is taken.
var _c26_country := "England"
var _c26_preview := ""


## The pack for a country: England's imported pack, else C26World's.
func _c26_country_pack(country: String) -> Dictionary:
	if country == "England":
		var pack := C26Pack.load_pack(_c26_pack_id()) if _c26_pack_id() != "" else {}
		if pack.is_empty():
			return {}
		var unplayed: Array = C26Career.default_rules().get("feeder", {}).get("divisions", [])
		pack = pack.duplicate()
		pack = C26Pyramid.pack(pack)   # the Non-League Premier, North and South
		if pack.get("pyramid", false):
			unplayed = []
		pack.shown = pack.divisions.filter(func(d): return not d.name in unplayed)
		return pack
	var w := C26World.pack_for(country)
	if not w.is_empty():
		w = C26Pyramid.pack(w)   # the divisions below (C26Lower)
		w.shown = w.divisions
	return w


## The squads a career in this pack would start with: the imported ones and the part-timers' (C26Pyramid).
func _c26_start_squads(pack: Dictionary) -> Dictionary:
	var out := C26Squads.at_start(pack)
	if pack.get("pyramid", false) or pack.get("lower", false):
		out = out.duplicate()
		out.merge(C26Pyramid.squads(pack, bool(Settings.get_value("teams", "career_edits"))))
	return out


## The money a club in this division of the pack starts with.
func _c26_start_money(pack: Dictionary, division: String, worth: int) -> int:
	for d in pack.get("divisions", []):
		if pack.get("pyramid", false) and d.name == division:
			return C26Market.start_money(worth, int(d.tier))
	return C26Market.start_money(worth, 1)


func _c26_club() -> Control:
	var list = _c26_list()
	list.title = "CHOOSE A COUNTRY"
	var countries := []
	if _c26_pack_id() != "":
		var pack := _c26_country_pack("England")
		countries.append(["England", pack.shown.size(), pack.teams.filter(func(t): return pack.shown.any(func(d): return d.name == t.division)).size()])
	for c in C26World.countries():
		var n := 0
		for d in c.divisions:
			for l in C26World._lists():
				if String(l.file) in d.files:
					n += (l.squads as Array).size()
		var below := C26Lower.groups(String(c.name)) if C26Pyramid.on() else []
		for g in below:
			n += (g.clubs as Array).size()
		countries.append([String(c.name), c.divisions.size() + below.size(), n])
	var modern := _c26_cols(list, [{"title": "COUNTRY", "w": 3.0}, {"title": "LEAGUES", "px": 130, "align": 1}, {"title": "CLUBS", "px": 110, "align": 1}])
	if not modern:
		list.rows.append({"text": "COUNTRY", "heading": true})
	for c in countries:
		list.rows.append({"text": "%s  ·  %s  ·  %d CLUBS" % [String(c[0]).to_upper(), "1 LEAGUE" if int(c[1]) == 1 else "%d DIVISIONS" % int(c[1]), int(c[2])],
			"mine": c[0] == _c26_country, "cells": [{"icon": NationFlags.texture(String(c[0])), "flag": true, "text": String(c[0]), "bold": true},
				{"text": str(int(c[1])), "dim": true}, {"text": str(int(c[2])), "dim": true}]})
	if C26World.countries().is_empty():
		list.footer = ["OTHER COUNTRIES: IMPORT THE OPENSWOS SQUADS (IMPORT)"]
	list.selectable = true
	list.buttons = [["exit", "EXIT"]]
	list.chosen.connect(func(_id): _show("c26_menu"))
	list.row_chosen.connect(func(i: int):
		i -= 0 if modern else 1
		if i >= 0 and i < countries.size():
			_c26_country = countries[i][0]
			_c26_division = 0
			_show("c26_club_list" if int(countries[i][1]) == 1 else "c26_club_div"))
	return list


func _c26_club_div() -> Control:
	var list = _c26_list()
	var pack := _c26_country_pack(_c26_country)
	list.title = _c26_country.to_upper()
	var shown: Array = pack.get("shown", [])
	var modern := _c26_cols(list, [{"title": "LEVEL", "px": 80, "align": 1}, {"title": "DIVISION", "w": 3.0}, {"title": "CLUBS", "px": 100, "align": 1},
		{"title": "STRONGEST", "w": 2.0}])
	if not modern:
		list.rows.append({"text": "DIVISION", "heading": true})
	var squads_d := _c26_start_squads(pack)
	for k in shown.size():
		var d = shown[k]
		var teams: Array = pack.teams.filter(func(t): return t.division == d.name)
		var best := ""
		var best_power := -1.0
		for t in teams:
			var pw := C26Squads.strength(squads_d[t.id]) if squads_d.has(t.id) else 0.0
			if pw > best_power:
				best_power = pw
				best = String(t.id)
		var best_name := ""
		for t in teams:
			if t.id == best:
				best_name = AlteredClubs.yours(String(t.name))
		list.rows.append({"text": "%s  ·  %d CLUBS" % [String(d.name).to_upper(), teams.size()],
			"cells": [{"text": str(int(d.get("tier", k + 1))), "dim": true}, {"text": String(d.name), "bold": true}, {"text": str(teams.size()), "dim": true},
				{"icon": _c26_shirt(squads_d.get(best, {})), "text": best_name, "dim": true}]})
	list.selectable = true
	list.buttons = [["exit", "BACK"]]
	list.chosen.connect(func(_id): _show("c26_club"))
	list.row_chosen.connect(func(i: int):
		i -= 0 if modern else 1
		if i >= 0 and i < shown.size():
			_c26_division = i
			_show("c26_club_list"))
	return list


func _c26_club_list() -> Control:
	var list = _c26_list()
	var pack := _c26_country_pack(_c26_country)
	var shown: Array = pack.get("shown", [])
	if shown.is_empty():
		list.title = "CHOOSE YOUR CLUB"
		list.buttons = [["exit", "BACK"]]
		list.chosen.connect(func(_id): _show("c26_club"))
		return list
	_c26_division = posmod(_c26_division, shown.size())
	var dname: String = shown[_c26_division].name
	var squads := _c26_start_squads(pack)
	var ids: Array = pack.teams.filter(func(t): return t.division == dname).map(func(t): return t.id)
	var names := {}
	for t in pack.teams:
		names[t.id] = AlteredClubs.yours(String(t.name)).to_upper()
	var power := {}
	for id in ids:
		power[id] = C26Squads.strength(squads[id]) if squads.has(id) else 0.0
	ids.sort_custom(func(a, b): return power[a] > power[b] if power[a] != power[b] else names[a] < names[b])
	list.title = "CHOOSE YOUR CLUB"
	var modern := _c26_cols(list, [{"title": "", "px": 44, "align": 1}, {"title": "CLUB", "w": 3.0}, {"title": "STRENGTH", "w": 2.0},
		{"title": "SQUAD VALUE", "px": 140, "align": 2}, {"title": "BUDGET", "px": 120, "align": 2}])
	if modern:
		list.subtitle = "%s  ·  STRONGEST FIRST" % dname
	else:
		list.rows.append({"text": "%s  ·  STRONGEST FIRST" % dname.to_upper(), "heading": true})
	var top_power := 0.0
	var low_power := INF
	for id in ids:
		top_power = maxf(top_power, float(power[id]))
		if float(power[id]) > 0.0:
			low_power = minf(low_power, float(power[id]))
	# The bars across the division's range (the weakest a fifth, the strongest full).
	var share := func(pw: float) -> float: return 0.2 + 0.8 * (pw - low_power) / maxf(top_power - low_power, 0.001)
	for k in ids.size():
		var id: String = ids[k]
		var real_name := names[id] as String
		for t in pack.teams:
			if t.id == id:
				real_name = AlteredClubs.yours(String(t.name))
		if squads.has(id):
			var value := C26Market.squad_value(squads[id])
			list.rows.append({"text": "%d  %s  ·  SQUAD %s  ·  BUDGET %s" % [k + 1, names[id], C26Market.money(value), C26Market.money(_c26_start_money(pack, dname, value))],
				"cells": [{"text": str(k + 1), "dim": true}, {"icon": _c26_shirt(squads[id]), "text": real_name, "bold": true},
					{"bar": share.call(float(power[id])), "colour": ModernList.rating_colour(int(62 + 26 * share.call(float(power[id]))))},
					{"text": C26Market.money(value), "dim": true}, {"text": C26Market.money(_c26_start_money(pack, dname, value))}]})
		else:
			list.rows.append({"text": "%d  %s  (NO SQUAD)" % [k + 1, names[id]], "cells": [str(k + 1), real_name, "", {"text": "NO SQUAD", "dim": true}, ""]})
	list.selectable = true
	list.footer = ["CHOOSE A CLUB TO SEE ITS SQUAD AND BUDGET"]
	list.buttons = [["random", "RANDOM CLUB"]] + ([["division", "OTHER DIVISION"]] if shown.size() > 1 else []) + [["exit", "BACK"]]
	if modern and shown.size() > 1:
		list.drops["division"] = {"options": shown.map(func(x): return String(x.name)), "current": _c26_division}
	list.chosen.connect(func(id: String):
		if id.begins_with("division:"):
			_c26_division = int(id.get_slice(":", 1))
			_show("c26_club_list")
		elif id == "division":
			_c26_division += 1
			_show("c26_club_list")
		elif id == "random":   # 28 Dec: one of these for you
			_c26_preview = ids[randi() % ids.size()]
			if _start_levels[0] < 0:
				_start_levels = MatchLevels.options()
			_show("c26_club_preview")
		else:
			_show("c26_club_div" if shown.size() > 1 else "c26_club"))
	list.row_chosen.connect(func(i: int):
		i -= 0 if modern else 1
		if i >= 0 and i < ids.size():
			_c26_preview = ids[i]
			if _start_levels[0] < 0:
				_start_levels = MatchLevels.options()
			_show("c26_club_preview"))
	return list


## Its ground (v2, the owner, 18 Dec).
func _c26_club_ground() -> Control:
	var list = _c26_list()
	var pack := _c26_country_pack(_c26_country)
	var name := _c26_preview
	for t in pack.get("teams", []):
		if t.id == _c26_preview:
			name = String(t.name)
	_c26_ground_title(list, AlteredClubs.yours(name), name)
	C26Pyramid.pack_grounds(pack)
	_c26_ground_rows(list, C26Squads.team_for(_c26_preview, name, _c26_start_squads(pack)))
	list.buttons = [["exit", "BACK"]]
	list.chosen.connect(func(_id: String): _show("c26_club_preview"))
	return list


## A club before taking the job: its budget, squad value and squad (first eleven first).
func _c26_club_preview() -> Control:
	var list = _c26_list()
	var pack := _c26_country_pack(_c26_country)
	var squads := _c26_start_squads(pack)
	var sq: Dictionary = squads.get(_c26_preview, {})
	var name := _c26_preview
	var division := ""
	var in_division := ""
	for t in pack.get("teams", []):
		if t.id == _c26_preview:
			name = AlteredClubs.yours(String(t.name)).to_upper()
			division = String(t.division).to_upper()
			in_division = String(t.division)
	list.title = name
	var value := C26Market.squad_value(sq) if not sq.is_empty() else 0
	var purse := C26Market.money(_c26_start_money(pack, in_division, value))
	# The eleven that would play (C26Market.best_eleven, as computer clubs pick; the owner, 13 Dec:
	# a 68 forward listed in Manchester Blue's eleven).
	if not sq.is_empty():
		sq = C26Market.best_eleven(sq, {})
	var modern := _c26_cols(list, _C26_PLAYER_COLS)
	if modern:
		list.subtitle = "%s  ·  BUDGET %s  ·  SQUAD VALUE %s" % [division.capitalize(), purse, C26Market.money(value)]
	else:
		list.rows.append({"text": "%s  ·  BUDGET %s  ·  SQUAD VALUE %s" % [division, purse, C26Market.money(value)], "heading": true})
	var players: Array = sq.get("players", [])
	_c26_shown = sq
	var order := range(players.size())
	order.sort_custom(func(a, b): return _c26_number(players[a], sq) < _c26_number(players[b], sq))
	for n in order.size():
		var i: int = order[n]
		if modern and n == 11:
			list.rows.append({"heading": true, "text": "SUBSTITUTES AND RESERVES", "cells": ["", "", "SUBSTITUTES AND RESERVES", "", ""]})
		list.rows.append({"who": PlayerFaces.who(players[i], _c26_shown), "text": _c26_player_line(players[i]), "cells": _c26_player_cells(players[i])})
	if players.is_empty():
		list.rows.append({"text": "NO SQUAD IMPORTED FOR THIS CLUB"})
	if _start_levels[0] < 0:
		_start_levels = MatchLevels.options()
	list.buttons = [["take", "TAKE THE JOB"], ["ground", "STADIUM"]] + _level_buttons() + [["exit", "BACK"]]
	_light_level(list)
	if modern:
		for i in 2:
			list.drops["level:%d" % i] = {"options": MatchLevels.NAMES.map(func(x): return "%s: %s" % [["Computer", "Keepers"][i], x]), "current": _start_levels[i]}
	list.chosen.connect(func(id: String):
		if _level_pressed(id):
			_show("c26_club_preview")
		elif id == "ground":
			_show("c26_club_ground")
		elif id == "take" and not pack.is_empty():
			var c := C26Career.start(pack, _c26_preview)
			c.levels = _start_levels.duplicate()
			c.save(C26Career.slot)
			_c26_day = -1
			_show("c26")
		else:
			_show("c26_club_list"))
	return list


## The manager's JOBS page (v2, the owner, 19 Dec; C26Jobs): your reputation, who wants you, the sack and the wait for a club.
func _c26_jobs(c: C26Career) -> Control:
	var list = _c26_list()
	list.title = "JOBS"
	list.rows = C26Jobs.rows(c)
	var gone: bool = String(c.jobs.get("sack", "")) != ""
	if gone:
		list.top_buttons = [["leave", "CLEAR YOUR DESK"]]
	else:
		for o in c.jobs.offers:
			list.top_buttons.append(["take:" + String(o.club), "JOIN %s" % c.name_of(String(o.club))])
		if c.club == "":
			list.top_buttons.append(["wait", "WAIT"])
		elif not c.jobs.offers.is_empty():
			list.top_buttons.append(["decline", "STAY WHERE YOU ARE"])
	list.buttons = [["exit", "EXIT"]] if gone else ([["table", "TABLES"], ["cups", "CUPS"], ["history", "HISTORY"], ["exit", "EXIT"]] if c.club == "" else [["exit", "BACK"]])
	list.chosen.connect(func(id: String):
		if id == "leave":
			C26Jobs.sacked(c)
		elif id == "wait":
			for day in 3:
				C26Jobs.wait(c)
				if not c.jobs.offers.is_empty():
					break
		elif id == "decline":
			c.jobs.offers = []
		elif id.begins_with("take:"):
			C26Jobs.take(c, id.substr(5))
		elif id in ["table", "cups", "history"]:
			_c26_cup_list = false
			_c26_division = 0
			_show("c26_" + id)
			return
		else:
			_show("c26_menu" if gone or c.club == "" else "c26")
			return
		c.save(C26Career.slot)
		_show("c26_jobs" if id == "decline" else "c26"))
	return list


## The summer's tournaments (v2, the owner, 19 Dec; C26Summers), the newest first.
var _c26_summer := 0
func _c26_intl(c: C26Career) -> Control:
	var list = _c26_list()
	var fresh := C26Summers.unseen(c)
	if fresh:   # the newest one not seen yet: one still being played may come after it in the list
		_c26_summer = 0
		while bool(c.tournaments[-1 - _c26_summer].get("seen", true)):
			_c26_summer += 1
	if c.tournaments.is_empty():
		list.title = "INTERNATIONALS"
		list.rows = [{"text": "THE FIRST TOURNAMENT COMES AFTER THIS SEASON OR THE NEXT"}]
	else:
		var t: Dictionary = c.tournaments[-1 - posmod(_c26_summer, c.tournaments.size())]
		list.title = String(t.name)
		list.rows = t.rows
	for x in c.tournaments:
		x.seen = true
	c.save(C26Career.slot)
	list.buttons = ([["other", "OTHER TOURNAMENT"]] if c.tournaments.size() > 1 else []) + [["exit", "CONTINUE" if fresh else "BACK"]]
	list.chosen.connect(func(id: String):
		if id == "other":
			_c26_summer += 1
			_show("c26_intl")
		else:
			_c26_summer = 0
			_show("c26"))
	return list


## The hub: the season and day, the club's place, today's match, the next ones and the last
## result; PLAY (the real match) or QUICK (a quick result), CONTINUE (days without a match for
## the club go by), NEXT SEASON at the end; TABLES, CUPS, RESULTS, HISTORY, EXIT.
func _c26_hub(c: C26Career) -> Control:
	var hub = _c26_list()
	if _modern():   # v2 (owner, 13 Dec): the hub drawn as the World Finals's is (ModernCareerHub)
		hub = ModernCareerHub.new()
		hub.career = c
	hub.title = c.name_of(c.club)
	var m := c.pending()
	c.save(C26Career.slot)  # the day's draws
	var s := c.season.s
	hub.rows.append({"text": "%s  %s" % [s.label, C26Calendar.today(c)], "heading": true})
	var di := c.division_index()
	if di >= 0:
		var tb := c.season.table(di)
		for i in tb.size():
			if tb[i].team == c.club:
				hub.rows.append({"text": "%s: %s OF %d, %d PTS FROM %d" % [String(s.divisions[di].name).to_upper(),
					C26View.ordinal(i + 1), tb.size(), tb[i].pts, tb[i].p]})
	hub.rows.append({"text": "BUDGET %s.  %s" % [C26Market.money(c.budget), C26Market.window_text(c)]})
	if C26Board.news(c) != "":
		hub.rows.append({"text": C26Board.news(c)})
	if C26Jobs.news(c) != "":
		hub.rows.append({"text": C26Jobs.news(c), "mine": true})
	for t in C26Jobs.rumours(c):
		hub.rows.append({"text": t})
	if C26Contracts.news(c) != "":
		hub.rows.append({"text": C26Contracts.news(c), "mine": true})
	if C26Ballon.news(c) != "":
		hub.rows.append({"text": C26Ballon.news(c)})
	for t in C26Boards.news(c):
		hub.rows.append({"text": t})
	for t in C26View.summer_lines(c):
		hub.rows.append({"text": t, "mine": true})
	var offer: Dictionary = c.offers[0] if not c.offers.is_empty() else {}
	var counter := _c26_counter_for(c, offer)
	if _c26_hub_note != "":
		hub.rows.append({"text": _c26_hub_note, "mine": true})
		_c26_hub_note = ""
	if not offer.is_empty():
		hub.rows.append({"text": "OFFER", "heading": true})
		hub.rows.append({"text": C26Deals.offer_text(c, offer), "mine": true})
		if C26Deals.on() and not offer.has("loan"):
			var mine_i := C26Deals._mine(c, String(offer.player))
			if mine_i >= 0:
				var p0: Dictionary = C26Market.squad(c, c.club).players[mine_i]
				hub.rows.append({"text": "HE'S WORTH %s  ·  ASK FOR %s, OR CHANGE ASK FOR ANOTHER PRICE" % [C26Market.money(C26Deals.worth(c, p0)), C26Market.money(counter)]})
		elif C26Deals.on() and float(offer.get("share", 1.0)) < 1.0:
			hub.rows.append({"text": "ASK FOR MORE: THEY MAY COME BACK PAYING MORE OF HIS WAGES, OR GO ELSEWHERE"})
	for t in C26Youth.news(c):
		hub.rows.append({"text": t, "mine": true})
	var watching := C26Deals.watch_news(c)
	if not watching.is_empty():
		hub.rows.append({"text": "INTEREST IN YOUR PLAYERS", "heading": true})
		for t in watching:
			hub.rows.append({"text": t})
	var answers := c.replies.filter(func(b): return int(b.day) >= int(s.day) - 1)
	if not answers.is_empty():
		hub.rows.append({"text": "YOUR BIDS", "heading": true})
		for b in answers:
			hub.rows.append({"text": String(b.text), "mine": true})
	var agreed := C26Contracts.answered(c)
	if not agreed.is_empty():
		hub.rows.append({"text": "YOUR CONTRACT OFFERS", "heading": true})
		for t in agreed:
			hub.rows.append({"text": t, "mine": true})
	for t in C26Winter.news(c) + C26Nations.news(c):
		hub.rows.append({"text": t, "mine": true})
	var banned: Dictionary = c.suspensions.get(c.club, {})
	for name in banned:
		hub.rows.append({"text": "SUSPENDED: %s, MISSES %d MATCH%s" % [name, int(banned[name]), "" if int(banned[name]) == 1 else "ES"]})
	for name in c.unhappy:
		hub.rows.append({"text": "UNHAPPY: %s %s" % [name, String(c.unhappy[name])], "mine": true})
	var hurt: Dictionary = c.injuries.get(c.club, {})
	for name in hurt:
		hub.rows.append({"text": "INJURED: %s, OUT FOR %d MATCH%s" % [name, int(hurt[name]), "" if int(hurt[name]) == 1 else "ES"]})
	var weary: Array = C26Market.squad(c, c.club).get("players", []).filter(func(p): return int(p.shirt) >= 1 and int(p.shirt) <= 11 and C26Fitness.energy(c, c.club, p, c.pending()) < 0.85) if not c.pending().is_empty() else []
	if not weary.is_empty():
		hub.rows.append({"text": "STILL TIRED FROM THE LAST MATCH: %s%s" % [", ".join(weary.slice(0, 4).map(func(p): return String(p.name).to_upper())), " AND %d MORE" % (weary.size() - 4) if weary.size() > 4 else ""]})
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
				hub.rows.append({"text": "%s  %s  %s  (%s)" % [C26View.date(c, f), "H" if f.home else "A", f.opponent, f.comp]})
	var deals := c.transfers.filter(func(t): return t.season == s.label and int(t.day) >= int(s.day) - 3)
	if not deals.is_empty():
		hub.rows.append({"text": "LATEST DEALS", "heading": true})
		for t in deals.slice(maxi(deals.size() - 3, 0)):
			hub.rows.append({"text": C26View.deal_line(c, t), "mine": t.from == c.club or t.to == c.club})
	var last := C26View.club_last(c)
	if not last.is_empty():
		hub.rows.append({"text": "LAST RESULT", "heading": true})
		hub.rows.append({"text": C26View.score_line(c, last) + "  (%s)" % last.comp})
		var d := C26View.details_line(last)
		if d != "":
			hub.rows.append({"text": d, "small": true})
	if not offer.is_empty():
		hub.top_buttons = [["accept", "ACCEPT OFFER"], ["reject", "TURN IT DOWN"]]
		if C26Deals.on() and not offer.has("loan") and C26Deals._mine(c, String(offer.player)) >= 0:
			hub.top_buttons = [["accept", "ACCEPT OFFER"], ["ask_more", "ASK FOR %s" % C26Market.money(counter)], ["ask_up", "CHANGE ASK"], ["reject", "TURN IT DOWN"]]
		elif C26Deals.on() and offer.has("loan") and float(offer.get("share", 1.0)) < 1.0:
			hub.top_buttons = [["accept", "ACCEPT OFFER"], ["ask_more", "ASK FOR MORE"], ["reject", "TURN IT DOWN"]]
	elif finished:
		hub.top_buttons = [["next", "NEXT SEASON"]]
	elif m.is_empty():
		hub.top_buttons = [["continue", "CONTINUE"]]
	else:
		hub.top_buttons = [["play", "PLAY MATCH"], ["quick", "QUICK RESULT"]]
	hub.buttons = [["squad", "SQUAD"], ["transfers", "TRANSFERS"], ["table", "TABLES"], ["cups", "CUPS"], ["results", "RESULTS"],
		["stats", "STATS"], ["stadium", "STADIUM"], ["history", "HISTORY"], ["exit", "EXIT"]]
	hub.buttons.insert(7, ["finances", "FINANCES"])
	if C26Board.on():
		hub.buttons.insert(7, ["board", "BOARD"])
	if C26Jobs.on():
		hub.buttons.insert(hub.buttons.size() - 1, ["jobs", "JOBS"])
	if not c.tournaments.is_empty():
		hub.buttons.insert(hub.buttons.size() - 1, ["intl", "NATIONS"])
	if not _modern() and hub.top_buttons.size() < 4:   # the modern page has it below
		hub.top_buttons.append(["news", "NEWS"])
	elif _modern():   # and a button by TRANSFERS (the owner, 1 Jan 2027: the panel's SEE ALL was easy to miss)
		hub.buttons.insert(2, ["news", "NEWS"])
	hub.chosen.connect(func(id: String):
		match id:
			"news":
				_c26_news_of = -1
				_show("c26_news")
				return
			"play":
				_play_c26_match(c, m)
				return
			"quick":
				c.quick_player(m)
			"accept", "reject":
				if id == "accept" and C26Market.only_keeper(c, String(offer.player)):
					_c26_hub_note = C26Market.ONLY_KEEPER
					_show("c26")
					return
				C26Market.answer_offer(c, id == "accept")
				_c26_counter = 0
			"ask_up":   # up a step; past twice his worth (and twice their bid) back to just over their bid
				var i := C26Deals._mine(c, String(offer.player))
				if i >= 0:
					var p0: Dictionary = C26Market.squad(c, c.club).players[i]
					var up := C26Deals.stepped(c, p0, counter, true)
					_c26_counter = up if up <= maxi(C26Deals.worth(c, p0), int(offer.fee)) * 2 else C26Deals.stepped(c, p0, int(offer.fee), true)
				_show("c26")
				return
			"ask_more":
				var r := C26Deals.ask_more(c, counter)
				_c26_counter = 0
				_c26_hub_note = String(r.text)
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
				_c26_cup_list = false
				_show("c26_cups")
				return
			"results":
				_c26_day = -1
				_show("c26_results")
				return
			"history", "fixtures":
				_show("c26_" + id)
				return
			"board":
				_show("c26_board")
				return
			"finances":
				_c26_open_finances(c.club, "c26")
				return
			"jobs", "intl":
				_show("c26_" + id)
				return
			"stadium":
				_c26_plan = ""
				_show("c26_stadium")
				return
			"stats":
				_c26_stats_div = maxi(c.division_index(), 0)
				_c26_club_stats_season = 0
				_show("c26_stats")
				return
			"squad", "transfers":
				_c26_sel = -1
				_c26_note = ""
				_c26_div = maxi(c.division_index(), 0)
				_c26_search = ""
				_c26_typing = false
				_show("c26_" + id)
				return
			_:
				_show("c26_menu")
				return
		c.save(C26Career.slot)
		_show("c26"))
	return hub


## A club's finances (v2, the owner, 24 Dec; C26Books): its accounts, what its board and manager decided, and three graphs.
var _c26_money_of := ""
var _c26_money_graph := 0
var _c26_money_back := "c26"
var _c26_money_div := 0
var _c26_money_sort := 0
func _c26_open_finances(id: String, back: String) -> void:
	_c26_money_of = id
	_c26_money_back = back
	_show("c26_finances")


func _c26_finances(c: C26Career) -> Control:
	var list = _c26_list()
	var id := _c26_money_of if _c26_money_of != "" else c.club
	list.title = "%s FINANCES" % c.name_of(id)
	list.rows = C26Books.rows(c, id)
	if "chart" in list:
		_c26_money_graph = posmod(_c26_money_graph, C26Books.GRAPHS.size())
		list.chart = C26Books.chart(c, id, _c26_money_graph)
		list.top_buttons.append(["graph", "OTHER GRAPH"])
		list.drops["graph"] = {"options": C26Books.GRAPHS.map(func(x): return String(x).capitalize()), "current": _c26_money_graph}
	list.buttons = [["league", "ALL CLUBS"], ["squad", "SQUAD"], ["season", "SEASON"], ["ground", "STADIUM"], ["exit", "BACK"]]
	if id == c.club and C26Board.on():
		list.buttons.insert(1, ["board", "BOARD"])
	list.chosen.connect(func(b: String):
		if b.begins_with("graph"):
			_c26_money_graph = int(b.get_slice(":", 1)) if b.contains(":") else _c26_money_graph + 1
			_show("c26_finances")
			return
		match b:
			"league":
				for i in c.season.s.divisions.size():
					if c.season.s.divisions[i].teams.has(id):
						_c26_money_div = i
				_show("c26_money")
			"board":
				_show("c26_board")
			"squad":
				if id == c.club:
					_c26_sel = -1
					_show("c26_squad")
				else:
					_c26_open_club(id, "c26_clubs")
			"season":
				_c26_club_stats_of = id
				_c26_club_stats_season = 0
				_c26_club_stats_back = "c26_finances"
				_show("c26_club_season")
			"ground":
				_c26_plan = ""
				_c26_club_shown = id
				_c26_ground_id = id
				_show("c26_stadium" if id == c.club else "c26_ground")
			_:
				_show(_c26_money_back)
		pass)
	return list


## A whole division's money, a club to a row; choose one to see its finances.
const _C26_MONEY_SORTS := ["IN TABLE ORDER", "MOST MONEY", "HIGHEST WAGES", "MOST FROM TRANSFERS", "MOST MADE"]
func _c26_money(c: C26Career) -> Control:
	var list = _c26_list()
	var divs: Array = c.season.s.divisions
	_c26_money_div = posmod(_c26_money_div, divs.size())
	_c26_money_sort = posmod(_c26_money_sort, _C26_MONEY_SORTS.size())
	list.title = "%s FINANCES" % String(divs[_c26_money_div].name).to_upper()
	_c26_cols(list, [{"title": "", "px": 44, "align": 1}, {"title": "CLUB", "w": 2.2}, {"title": "MONEY NOW", "px": 130, "align": 2}, {"title": "WAGES A WEEK", "px": 140, "align": 2},
		{"title": "SPONSORS A WEEK", "px": 160, "align": 2}, {"title": "TRANSFERS", "px": 130, "align": 2}, {"title": "MADE OR LOST", "px": 140, "align": 2}])
	var clubs := C26Books.league(c, _c26_money_div, _c26_money_sort)
	var signed := func(v: int) -> String: return C26Books.signed(v, true)
	for e in clubs:
		list.rows.append({"text": "%d  %s  MONEY %s  WAGES %s  TRANSFERS %s  %s %s" % [e.place, c.name_of(e.id), C26Market.money(e.now), C26Market.money(e.wages), signed.call(e.players), "MADE" if e.made >= 0 else "LOST", C26Market.money(absi(e.made))],
			"mine": e.id == c.club, "cells": [{"text": str(e.place), "dim": true}, {"text": c.club_name(e.id), "icon": _c26_shirt(C26Market.squad(c, e.id)), "bold": true}, C26Books.signed(e.now), C26Market.money(e.wages),
				C26Market.money(e.sponsors), signed.call(e.players), signed.call(e.made)]})
	list.selectable = true
	list.footer = ["CHOOSE A CLUB TO SEE ITS FINANCES.  MADE OR LOST: THIS SEASON, THE OWNERS' MONEY NOT COUNTED"]
	list.top_buttons = [["div", "OTHER DIVISION"], ["sort", "OTHER ORDER"]]
	if list is ModernList:
		list.drops["div"] = {"options": divs.map(func(d): return String(d.name)), "current": _c26_money_div}
		list.drops["sort"] = {"options": _C26_MONEY_SORTS.map(func(x): return String(x).capitalize()), "current": _c26_money_sort}
	list.buttons = [["mine", "YOUR FINANCES"], ["exit", "BACK"]] if c.club != "" else [["exit", "BACK"]]
	_c26_at_row(list, "c26_money")
	list.row_chosen.connect(func(r: int):
		if r < clubs.size():
			_c26_rows["c26_money"] = r
			_c26_open_finances(String(clubs[r].id), "c26_money"))
	list.chosen.connect(func(b: String):
		if b.begins_with("div"):
			_c26_money_div = int(b.get_slice(":", 1)) if b.contains(":") else _c26_money_div + 1
			_c26_rows.erase("c26_money")
			_show("c26_money")
		elif b.begins_with("sort"):
			_c26_money_sort = int(b.get_slice(":", 1)) if b.contains(":") else _c26_money_sort + 1
			_c26_rows.erase("c26_money")
			_show("c26_money")
		elif b == "mine":
			_c26_open_finances(c.club, "c26")
		else:
			_show("c26"))
	return list


## Another club's ground (v2, the owner, 18 Dec), from its page.
var _c26_ground_id := ""
func _c26_ground(c: C26Career) -> Control:
	var list = _c26_list()
	var name := c.name_of(_c26_ground_id)
	_c26_ground_title(list, name, c.game_name(_c26_ground_id))
	C26Pyramid.grounds(c)
	_c26_ground_rows(list, C26Squads.team_for(_c26_ground_id, c.game_name(_c26_ground_id), C26Market.one_squad(c, _c26_ground_id)), c, _c26_ground_id)
	list.buttons = [["exit", "BACK"]]
	list.chosen.connect(func(_id: String): _show("c26_clubview"))
	return list


## The ground's own name over the club's, where it is known (StadiumNames).
func _c26_ground_title(list: Control, club: String, known: String) -> void:   # known: the game's own name for the club
	var ground := StadiumNames.of(known)
	if ground == "":
		list.title = "%s STADIUM" % club.to_upper()
	elif "subtitle" in list:
		list.title = ground
		list.subtitle = club
	else:
		list.title = "%s, %s" % [ground.to_upper(), club.to_upper()]


func _c26_ground_rows(list: Control, team: TeamFile.Team, c: C26Career = null, id := "") -> void:
	if team == null:
		return
	var extra := int(C26Stadium._ground(c, id).get("extra", 0)) if c != null else 0   # what they have built (C26Boards)
	var seats := Stadiums.seats_of(team) + extra
	var listed := Stadiums.listed_seats(team) > 0
	if "picture" in list:
		list.picture = StadiumPicture.for_team(team) if extra <= 0 else StadiumPicture.for_team(team, C26Stadium.jobs(c, id), "", extra, C26Stadium.base(c, id))
	list.rows.append({"text": "THE GROUND", "heading": true})
	list.rows.append({"text": "CAPACITY %s%s SEATS" % ["" if listed else "ABOUT ", C26View.thousands(seats)]})
	list.rows.append({"text": "USUAL CROWD ABOUT %s" % C26View.thousands(int(seats * Stadiums.usual_share(seats, PlayerRating.team_overall(team)) / 100.0) * 100)})
	if extra > 0:
		list.rows.append({"text": "%s OF THEM BUILT SINCE THE CAREER BEGAN" % C26View.thousands(extra)})
	if c != null and C26Stadium.building(c, id) > 0:
		list.rows.append({"text": "BUILDING %s MORE, OPEN NEXT SEASON" % C26View.thousands(C26Stadium.building(c, id))})


## The 2026/27 career's STADIUM page (v2, the owner, 18 Dec; C26Stadium): the ground now, the jobs on
## offer with their cost, and a second press to agree to one.
var _c26_plan := ""
func _c26_stadium(c: C26Career) -> Control:
	var list = _c26_list()
	_c26_ground_title(list, c.name_of(c.club), c.game_name(c.club))
	C26Pyramid.grounds(c)
	var now := C26Stadium.capacity(c)
	var building := int(c.stadium.get("building", 0))
	# The job chosen, as it would look when done (owner, 23 Dec: "does it show what the next upgrade might look like?").
	var seen := C26Stadium.plans(c).filter(func(p): return p.id == _c26_plan) if building <= 0 else []
	if "picture" in list and not seen.is_empty():
		list.picture = StadiumPicture.for_team(C26Squads.team_for(c.club, c.game_name(c.club), C26Market.one_squad(c, c.club)), C26Stadium.jobs(c) + [_c26_plan], "", int(c.stadium.get("extra", 0)) + int(seen[0].seats), C26Stadium.base(c))
		list.picture_note = "How it would look: %s seats. Orange: what you'd have built" % C26View.thousands(now + int(seen[0].seats))
	elif "picture" in list:
		list.picture = StadiumPicture.for_team(C26Squads.team_for(c.club, c.game_name(c.club), C26Market.one_squad(c, c.club)), C26Stadium.jobs(c), C26Stadium.job(c), int(c.stadium.get("extra", 0)), C26Stadium.base(c))
		list.picture_note = "Orange: what you have built" if not C26Stadium.jobs(c).is_empty() else ""
		if building > 0:
			list.picture_note += ("  ·  " if list.picture_note != "" else "") + "The crane: opens next season"
	list.rows.append({"text": "THE GROUND", "heading": true})
	list.rows.append({"text": "CAPACITY %s SEATS" % C26View.thousands(now)})
	list.rows.append({"text": "USUAL CROWD ABOUT %s" % C26View.thousands(int(now * Stadiums.usual_share(now, C26Stadium.overall(c)) / 100.0) * 100)})
	if int(c.stadium.get("extra", 0)) > 0:
		list.rows.append({"text": "SEATS YOU BUILT: %s" % C26View.thousands(int(c.stadium.extra))})
		list.rows.append({"small": true, "text": "They take about %s a home match" % C26Market.money(C26Stadium.gate(c))})
	if not C26Stadium.led(c).is_empty():
		list.rows.append({"text": "LED BOARDS ON %d SIDE%s" % [C26Stadium.led(c).size(), "" if C26Stadium.led(c).size() == 1 else "S"]})
	if bool(c.stadium.get("heat", false)):
		list.rows.append({"text": "A HEATED PITCH"})
	if C26Stadium.extras_earn(c) > 0:
		list.rows.append({"small": true, "text": "Advertisers and guests pay about %s a home match" % C26Market.money(C26Stadium.extras_earn(c))})
	if int(c.stadium.get("earned", 0)) > 0:
		list.rows.append({"text": "ALL YOUR WORK HAS EARNED %s THIS SEASON" % C26Market.money(int(c.stadium.earned))})
	list.rows.append({"text": "BUDGET %s" % C26Market.money(c.budget)})
	list.rows.append({"text": "BUILDING WORK", "heading": true})
	if building > 0:
		list.rows.append({"text": "%s NEW SEATS ARE BEING BUILT" % C26View.thousands(building), "mine": true})
		list.rows.append({"small": true, "text": "They open next season"})
	else:
		for p in C26Stadium.plans(c):
			var enough := c.budget >= int(p.cost)
			var no := C26Board.ground_refusal(c, int(p.cost)) if enough else "TOO DEAR"
			enough = no == ""
			list.rows.append({"text": "%s: %s SEATS, %s" % [p.text, C26View.thousands(int(p.seats)), C26Market.money(int(p.cost))], "mine": p.id == _c26_plan})
			if enough:
				list.rows.append({"small": true, "text": "Should bring in about %s more a home match" % C26Market.money(int(p.earns))})
			else:
				list.rows.append({"small": true, "text": "Too dear for the budget" if no == "TOO DEAR" else "The board say no: %s" % no.to_lower()})
			list.top_buttons.append([p.id, ("AGREE: %s" % C26Market.money(int(p.cost)) if enough else "AS IT IS NOW") if p.id == _c26_plan else "SEE: " + String(p.text)])
	if not C26Stadium.extras(c).is_empty():
		list.rows.append({"text": "READY FOR THE NEXT HOME MATCH", "heading": true})
	for p in C26Stadium.extras(c):
		var no := C26Board.ground_refusal(c, int(p.cost), false) if c.budget >= int(p.cost) else "TOO DEAR"
		list.rows.append({"text": "%s: %s" % [p.text, C26Market.money(int(p.cost))], "mine": p.id == _c26_plan})
		list.rows.append({"small": true, "text": ("Should bring in about %s more a home match" % C26Market.money(int(p.earns))) + ("; snow won't settle on it" if p.id == "heat" else "")
			if no == "" else ("Too dear for the budget" if no == "TOO DEAR" else "The board say no: %s" % no.to_lower())})
		if no == "":
			list.top_buttons.append([p.id, "AGREE: %s" % C26Market.money(int(p.cost)) if p.id == _c26_plan else String(p.text)])
	list.footer = ["Choose a job to see how it would look. Paid at once from the budget; new seats open next season: bigger crowds, more noise and more money at home matches"]
	list.buttons = [["exit", "BACK"]]
	list.chosen.connect(func(id: String):
		if id == "exit":
			_c26_plan = ""
			_show("c26")
			return
		if id == _c26_plan:
			if not C26Stadium.build(c, id):   # nothing if the board say no
				C26Stadium.fit(c, id)
			_c26_plan = ""
			c.save(C26Career.slot)
		else:
			_c26_plan = id
		_show("c26_stadium"))
	return list


func _c26_table(c: C26Career) -> Control:
	var s := c.season.s
	var abroad: Array = s.get("abroad", [])
	_c26_division = posmod(_c26_division, s.divisions.size() + abroad.size())
	if _c26_division >= s.divisions.size():
		return _c26_abroad_table(c, _c26_division - s.divisions.size())
	var d: Dictionary = s.divisions[_c26_division]
	var list = _c26_list()
	list.title = String(d.name).to_upper()
	list.table = true
	var tb := c.season.table(_c26_division)
	var mine := 0
	for i in tb.size():
		var r: Dictionary = tb[i]
		var zone := "up" if i + 1 in d.up else ("playoff" if i + 1 in d.playoff else ("down" if i + 1 in d.down else ""))
		list.rows.append({"cells": [i + 1, c.name_of(r.team), r.p, r.w, r.d, r.l, r.gf, r.ga, r.pts], "mine": r.team == c.club, "zone": zone, "form": r.form})
		if r.team == c.club:
			mine = i
	list.footer = ["GREEN UP, GOLD PLAY-OFFS, RED DOWN"]
	list.buttons = [["division", "OTHER DIVISION"], ["tips", "PREDICTIONS"], ["scorers", "TOP SCORERS"], ["form", "IN FORM"]] + ([["graph", "YOUR SEASON GRAPH"]] if c.club != "" else []) + ([["trophy", "TROPHY"]] if C26Trophies.won(c, "league:" + String(d.name)) else []) + [["exit", "EXIT"]]
	if list is ModernList:   # a drop-down of the divisions (owner, 13 Dec)
		list.drops["division"] = {"options": _c26_table_names(s), "current": _c26_division}
	list.ready.connect(func(): list.show_row(mine))
	list.chosen.connect(_c26_table_chosen)
	return list


## The tables' drop-down: the career's divisions, then the leagues abroad (C26Europe.add_leagues).
func _c26_table_names(s: Dictionary) -> Array:
	var out: Array = s.divisions.map(func(x): return String(x.name))
	for lg in s.get("abroad", []):
		out.append("%s (%s)" % [String(lg.name), String(lg.country)] if not String(lg.name).begins_with(String(lg.country)) else String(lg.name))
	return out


func _c26_table_chosen(id: String) -> void:
	if id.begins_with("division:"):
		_c26_division = int(id.get_slice(":", 1))
		_show("c26_table")
	elif id == "division":
		_c26_division += 1
		_show("c26_table")
	elif id == "tips":
		_c26_tips_of = _c26_division
		_c26_tips_back = "c26_table"
		_show("c26_tips")
	elif id == "trophy":
		_c26_lift("league:" + String(C26Career.current(C26Career.slot).season.s.divisions[_c26_division].name), "c26_table")
	elif id == "scorers" or id == "form":   # of the league shown (owner, 23 Dec)
		var c := C26Career.current(C26Career.slot)
		var own: int = c.season.s.divisions.size()
		_c26_lists_back = "c26_table"
		if id == "form":
			_c26_stats_view = _C26_STATS_VIEWS.find("IN FORM")
			_c26_stats_div = _c26_division
			_show("c26_stats")
		else:
			_c26_scorer_comp = _c26_division if _c26_division < own else _c26_division + c.season.s.cups.keys().filter(func(x): return x != "CS").size()
			_show("c26_scorers")
	elif id == "graph":   # owner, 22 Dec: "where is the graph for the clubs league position over the season?"
		var c := C26Career.current(C26Career.slot)
		if c != null:
			_c26_club_stats_of = c.club
			_c26_club_stats_season = 0
			_c26_club_stats_back = "c26_table"
			_show("c26_club_season")
	else:
		_show("c26")


## The bookmakers' predictions for the season (C26Tips; the owner, 30 Dec): the divisions, then the cups. Shown once as a season
## begins, and from the tables all season, with the place each club is in now beside its tip.
var _c26_tips_of := 0
var _c26_tips_back := "c26"
func _c26_tips(c: C26Career) -> Control:
	var s := c.season.s
	var cups := C26Tips.cups(c)
	_c26_tips_of = posmod(_c26_tips_of, s.divisions.size() + cups.size())
	var list = _c26_list()
	var names: Array = s.divisions.map(func(d): return String(d.name)) + cups.map(func(id): return C26View.competition_name(c, id).capitalize())
	list.title = "%s PREDICTIONS %s" % [String(names[_c26_tips_of]).to_upper(), s.label]
	if _c26_tips_of < s.divisions.size():
		var d: Dictionary = s.divisions[_c26_tips_of]
		var top: bool = d.up.is_empty()
		var rows := C26Tips.league_rows(c, _c26_tips_of)
		var begun := rows.any(func(r): return int(r.get("now", 0)) > 0)
		_c26_cols(list, [{"title": "TIP", "px": 50, "align": 1}, {"title": "CLUB", "w": 3.0}, {"title": "TO WIN IT", "px": 130, "align": 1},
			{"title": "TOP FOUR" if top else "TO GO UP", "px": 130, "align": 1}, {"title": "TO GO DOWN", "px": 130, "align": 1}] + ([{"title": "PLACE NOW", "px": 110, "align": 1}] if begun else []))
		for r in rows:
			if r.has("heading"):
				list.rows.append({"text": r.heading, "heading": true})
				continue
			var said := [C26Tips.odds(r.win), C26Tips.odds(r.up), C26Tips.odds(r.down)]
			list.rows.append({"text": "%d  %s   WIN %s   %s %s   DOWN %s%s" % [r.place, c.name_of(r.id), said[0], "TOP 4" if top else "UP", said[1], said[2], "   NOW %s" % C26View.ordinal(r.now) if r.now > 0 else ""],
				"mine": r.id == c.club, "zone": r.zone, "cells": [{"text": str(r.place), "dim": true}, {"text": c.club_name(r.id), "icon": _c26_shirt(C26Market.squad(c, r.id)), "bold": true}]
				+ said + ([C26View.ordinal(r.now).to_lower() if r.now > 0 else ""] if begun else [])})
	else:
		var id: String = cups[_c26_tips_of - s.divisions.size()]
		var tips := C26Tips.cup(c, id)
		_c26_cols(list, [{"title": "", "px": 50, "align": 1}, {"title": "CLUB", "w": 3.0}, {"title": "TO WIN IT", "px": 160, "align": 1}])
		list.rows.append({"text": "THE FAVOURITES", "heading": true})
		for i in tips.size():
			var mine: bool = tips[i].id == c.club
			if i >= C26Tips.FAVOURITES and not mine:
				continue
			var said := C26Tips.odds(tips[i].win) if tips[i].win > 0.0 else "OVER %d/1" % C26Tips.ODDS[-1][0]
			if i >= C26Tips.FAVOURITES:
				list.rows.append({"text": "YOU", "heading": true})
			list.rows.append({"text": "%d  %s   %s" % [i + 1, c.name_of(tips[i].id), said], "mine": mine,
				"cells": [{"text": str(i + 1), "dim": true}, {"text": c.club_name(tips[i].id), "icon": _c26_shirt(C26Market.squad(c, tips[i].id)), "bold": true}, said]})
	var yours := C26Tips.yours(c)
	list.footer = ([yours] if yours != "" else []) + ["THE BOOKMAKERS' ODDS AS THE SEASON BEGAN: 1/2 IS LIKELY, 50/1 IS NOT" if int(c.tips.day) <= 1 else "THE BOOKMAKERS' ODDS FROM %s, FROM THE SQUADS AS THEY WERE THEN" % C26Calendar.text(s, int(c.tips.day))]
	list.buttons = [["other", "OTHER COMPETITION"], ["exit", "CONTINUE" if _c26_tips_back == "c26" else "BACK"]]
	if list is ModernList:
		list.drops["other"] = {"options": names, "current": _c26_tips_of}
		list._focus_button = 1   # straight on with the season
	list.chosen.connect(func(id: String):
		if id.begins_with("other"):
			_c26_tips_of = int(id.get_slice(":", 1)) if id.contains(":") else _c26_tips_of + 1
			_show("c26_tips")
		else:
			_show(_c26_tips_back))
	c.save(C26Career.slot)
	return list


## Another country's top league (owner, 13 Dec), played on quick results alongside the career.
func _c26_abroad_table(c: C26Career, i: int) -> Control:
	var s := c.season.s
	var lg: Dictionary = s.abroad[i]
	var list = _c26_list()
	list.title = String(lg.name).to_upper()
	list.table = true
	var tb := c.season.abroad_table(i)
	for k in tb.size():
		var r: Dictionary = tb[k]
		var europe := "up" if k < 4 else ""
		list.rows.append({"cells": [k + 1, c.name_of(String(r.team)).to_upper(), r.p, r.w, r.d, r.l, r.gf, r.ga, r.pts],
			"mine": false, "zone": europe, "form": r.form})
	list.footer = ["%s: QUICK RESULTS, GREEN THE TOP FOUR" % String(lg.country).to_upper()]
	list.buttons = [["division", "OTHER DIVISION"], ["scorers", "TOP SCORERS"], ["form", "IN FORM"], ["exit", "EXIT"]]
	if list is ModernList:
		list.drops["division"] = {"options": _c26_table_names(s), "current": _c26_division}
	list.chosen.connect(_c26_table_chosen)
	return list


var _c26_cup_list := false   # the cups screen as a list (LIST) rather than the draw (ModernCup)

## The cup lifted in a career (C26Trophies): after the match that won it, and again from TROPHY on the cups' and tables' pages.
var _c26_trophy := ""
var _c26_trophy_back := "c26"
func _c26_trophy_scene(c: C26Career) -> Control:
	var scene := TrophyScreen.new()
	scene.show = C26Trophies.scene(c, _c26_trophy)
	scene.done.connect(func(): _show(_c26_trophy_back))
	return scene


func _c26_lift(id: String, back: String) -> void:
	_c26_trophy = id
	_c26_trophy_back = back
	_show("c26_trophy")


func _c26_cups(c: C26Career) -> Control:
	var comps := C26View.competitions(c)
	if not comps.is_empty():
		_c26_comp = posmod(_c26_comp, comps.size())
		var cid: String = comps[_c26_comp]
		# v2 (owner, 13 Dec): the cups drawn as the World Finals's hub is (modern style).
		if _modern() and not _c26_cup_list and not cid.begins_with("po:"):
			var view := ModernCup.new()
			view.career = c
			view.cup_id = cid
			view.chosen.connect(func(id: String):
				if id == "other":
					_c26_comp += 1
				elif id == "list":
					_c26_cup_list = true
				elif id == "trophy":
					_c26_lift(cid, "c26_cups")
					return
				_show("c26_cups" if id in ["other", "list"] else "c26"))
			return view
	var list = _c26_list()
	var draw_view := _modern() and not comps.is_empty() and not String(comps[_c26_comp]).begins_with("po:")
	var got: bool = not comps.is_empty() and C26Trophies.won(c, comps[_c26_comp])
	list.buttons = ([["draw", "DRAW"]] if draw_view else []) + ([["trophy", "TROPHY"]] if got else []) + [["other", "OTHER"], ["exit", "EXIT"]]
	list.chosen.connect(func(id: String):
		if id == "trophy":
			_c26_lift(comps[_c26_comp], "c26_cups")
		elif id == "other":
			_c26_comp += 1
			_show("c26_cups")
		elif id == "draw":
			_c26_cup_list = false
			_show("c26_cups")
		else:
			_show("c26"))
	if comps.is_empty():
		list.title = "CUPS"
		return list
	list.title = C26View.competition_name(c, comps[_c26_comp])
	list.rows = C26View.competition_rows(c, comps[_c26_comp])
	# Open at the latest round drawn.
	var at := 0
	for i in list.rows.size():
		if list.rows[i].get("heading", false) and i + 1 < list.rows.size() and not String(list.rows[i + 1].text).begins_with("NOT DRAWN"):
			at = i
	list.ready.connect(func(): list.show_row(at + 2))
	return list


## All the club's season (owner, 23 Dec: "so you can see all your fixtures and cup games coming"): what's been played with its score,
## what's to come, and the cup rounds not drawn yet while the club is in them.
func _c26_fixtures(c: C26Career) -> Control:
	var list = _c26_list()
	list.title = "%s FIXTURES" % c.name_of(c.club)
	_c26_cols(list, [{"title": "DATE", "px": 120}, {"title": "COMPETITION", "w": 2.0}, {"title": "", "px": 60, "align": 1}, {"title": "OPPONENT", "w": 2.0}, {"title": "RESULT", "px": 150, "align": 1}])
	var all := C26View.fixtures(c, c.club) + C26View.cups_ahead(c)
	all.sort_custom(func(a, b): return a.day < b.day or (a.day == b.day and int(C26Calendar.CUP_DAYS.get(a.cup, 0)) < int(C26Calendar.CUP_DAYS.get(b.cup, 0))))
	var next := -1
	for f in all:
		var date := C26View.date(c, f)
		if f.has("sure"):
			var say := "TO BE DRAWN" if f.sure else "IF YOU GET THROUGH"
			list.rows.append({"text": "%s  %s  %s" % [date, f.comp, say], "cells": [{"text": date, "dim": true}, {"text": String(f.comp), "dim": true}, "", {"text": say, "dim": true}, ""]})
			continue
		var home: bool = f.home == c.club
		var other: String = f.away if home else f.home
		var result := ""
		var colour := ModernStyle.TEXT
		if f.played:
			var ours := int(f.hg if home else f.ag)
			var theirs := int(f.ag if home else f.hg)
			var letter := "W" if ours > theirs else ("L" if ours < theirs else "D")
			result = "%s %d-%d" % [letter, ours, theirs]
			if bool(f.et):
				result += " AET"
			if (f.pens as Array).size() == 2:
				result += " (%d-%dP)" % [int(f.pens[0 if home else 1]), int(f.pens[1 if home else 0])]
			colour = {"W": Color8(0x5f, 0xc8, 0x6a), "D": ModernStyle.DIM, "L": Color8(0xe0, 0x6f, 0x5f)}[letter]
		elif next < 0:
			next = list.rows.size()
		list.rows.append({"text": "%s  %s  %s  (%s)%s" % [date, "H" if home else "A", c.name_of(other), f.comp, "  " + result if result != "" else ""], "mine": next == list.rows.size(),
			"cells": [date, {"text": String(f.comp), "dim": true}, {"text": "H" if home else "A", "dim": true}, {"text": c.name_of(other), "icon": _c26_shirt(C26Market.squad(c, other)), "bold": true}, {"text": result, "colour": colour}]})
	if list.rows.is_empty():
		list.rows.append({"text": "NO MATCHES"})
	list.footer = ["YOUR SCORE FIRST. THE NEXT MATCH IS MARKED"]
	list.buttons = [["results", "RESULTS"], ["cups", "CUPS"], ["table", "TABLE"], ["exit", "EXIT"]]
	list.ready.connect(func(): list.show_row(maxi(next, 0)))
	list.chosen.connect(func(id: String):
		_c26_day = -1
		_c26_cup_list = false
		_c26_division = maxi(c.division_index(), 0)
		_show("c26" if id == "exit" else "c26_" + id))
	return list


## One competition's results (the owner, 2 Jan 2027: "a horrible long list, have a drop down to select the league"), your own division's to
## begin with; in the modern style a line each, and the highlighted one's scorers, cards, man of the match and crowd in a panel.
var _c26_results_of := ""       # C26View.result_groups' group; "all"

func _c26_results(c: C26Career) -> Control:
	var groups := [{"group": "all", "name": "All competitions"}] + C26View.result_groups(c)
	var at := -1
	for i in groups.size():
		if groups[i].group == _c26_results_of:
			at = i
	if at < 0:
		at = maxi(c.division_index(), 0) + 1
	_c26_results_of = groups[at].group
	var group: String = "" if at == 0 else String(groups[at].group)
	var days := C26View.result_days(c, group)
	var list = _c26_list()
	list.top_buttons = [["league", "OTHER LEAGUE"]]
	if list is ModernList:
		list.drops["league"] = {"options": groups.map(func(g): return String(g.name)), "current": at}
		list.columns = [{"title": "", "w": 1.5, "align": 2}, {"title": "", "px": 70, "align": 1}, {"title": "", "w": 1.5}, {"title": "", "w": 3.0}]
		list.compact = true
		list.details = not days.is_empty()
		list.selectable = not days.is_empty()
	else:
		list.start_button = "league" if _c26_results_turned else ""
	_c26_results_turned = false
	list.buttons = [["prev", "PREVIOUS"], ["next", "NEXT"], ["fixtures", "FIXTURES"], ["exit", "EXIT"]]
	if days.is_empty():
		list.title = "RESULTS" if at == 0 else "RESULTS: " + String(groups[at].name).to_upper()
		list.rows = [{"text": "NO RESULTS YET"}]
	else:
		var i := days.size() - 1
		while _c26_day >= 0 and i > 0 and days[i] > _c26_day:   # the day shown, or the last before it with this competition's results
			i -= 1
		_c26_day = days[i]
		list.title = "RESULTS  " + C26Calendar.text(c.season.s, _c26_day)
		list.rows = C26View.day_rows(c, _c26_day, group, list is ModernList)
	list.chosen.connect(func(id: String):
		if id.begins_with("league"):
			_c26_results_of = groups[int(id.get_slice(":", 1)) if id.contains(":") else (at + 1) % groups.size()].group
			_c26_results_turned = true
			_show("c26_results")
			return
		if id == "fixtures":
			_show("c26_fixtures")
			return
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
## Both sides' speed settings for a career match: the career level (option match/career_level).
func _career_speeds() -> Array:
	var table := MatchFlow.speeds()
	var level := clampi(int(Settings.get_value("match", "career_level")), 0, 4)
	var speed := int(table[level]) if table.size() == 5 else OriginalAssets.DEFAULT_SPEED
	return [speed, speed]


func _play_c26_match(c: C26Career, m: Dictionary) -> void:
	c.match_setup(m)
	c.save(C26Career.slot)
	OriginalAssets.c26_country = c.country()
	var squads := C26Market.all_squads(c)  # the career's own squads (transfers, line-up)
	var other: String = m.away if m.home == c.club else m.home
	if squads.has(other):
		squads[other] = C26Boards.lift_squad(c, other, squads[other])
	OriginalAssets.c26_match = m
	OriginalAssets.c26_swapped = m.away == c.club
	OriginalAssets.c26_televised = Stadiums.televised(c, String(m.home))
	OriginalAssets.league_fixture = -1
	OriginalAssets.career_match = false
	OriginalAssets.side_speed = _career_speeds()
	OriginalAssets.select_teams("c26:" + c.club, "c26:" + other)
	OriginalAssets.match_team = [C26Squads.team_for(c.club, c.game_name(c.club), squads), C26Squads.team_for(other, c.game_name(other), squads)]
	Stadiums.bonus = {OriginalAssets.match_team[0].name: [C26Stadium.base(c), int(c.stadium.get("extra", 0)), Stadiums.rebuilt(C26Stadium.jobs(c)), C26Stadium.jobs(c)]}
	var theirs := int(C26Stadium._ground(c, other).get("extra", 0))
	if theirs > 0:   # what they have built (C26Boards)
		Stadiums.bonus[OriginalAssets.match_team[1].name] = [C26Stadium.base(c, other), theirs, Stadiums.rebuilt(C26Stadium.jobs(c, other)), C26Stadium.jobs(c, other)]
	var own_ground: bool = m.home == c.club
	OriginalAssets.c26_led = C26Stadium.led(c) if own_ground else []
	OriginalAssets.c26_heated = own_ground and C26Stadium.heated(c)
	C26Pyramid.grounds(c)
	for k in 2:
		var id: String = c.club if k == 0 else other
		var why := {}
		for name in c.unavailable(id):
			why[String(name).to_upper()] = c.why_out(id, String(name))
		OriginalAssets.unavailable[k] = why
	OriginalAssets.start_energy = C26Fitness.for_match(c, m, other)
	var referee := C26Referees.of(c, m)   # the career's referee for this match (13 Dec)
	if referee >= 0:
		OriginalAssets.match_referee = referee
	var screen := _match_screen()
	if Settings.get_value("match", "career_pitches"):
		# By the month and the country (7 Dec); the match screen still lets the player change it.
		OriginalAssets.pitch_surface = c.pitch_for(m, int(c.season.s.day))   # read by the screen as it opens
		var windy := c.windy_for(m, int(c.season.s.day))
		OriginalAssets.match_wind = AmigaMatchScreen.roll_wind() if windy else Vector2i.ZERO
		if windy:
			while OriginalAssets.match_wind == Vector2i.ZERO:
				OriginalAssets.match_wind = AmigaMatchScreen.roll_wind()
	_replace(screen)



## Options > Display > Menu style: "modern" (v2's, ModernStyle) or "original" (the Amiga screens).
func _modern() -> bool:
	return AmigaScreen.modern()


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


## v2 (owner, 13 Dec: "these menus are horrible"): the modern lists' columns (ModernList.columns);
## the original style keeps its one-line rows.
func _c26_cols(list, cols: Array) -> bool:
	if list is ModernList:
		list.columns = cols
		return true
	return false


## A club's shirt for the lists (null without the disks' kit pictures).
func _c26_shirt(sq: Dictionary) -> Texture2D:
	return ModernStyle.kit_icon(C26Squads.to_team(sq)) if not sq.is_empty() else null


const _C26_PLAYER_COLS := [{"title": "NO", "px": 44, "align": 1}, {"title": "POS", "px": 50, "align": 1}, {"title": "PLAYER", "w": 3.6},
	{"title": "OVR", "px": 60, "align": 1}, {"title": "VALUE", "px": 110, "align": 2}]


## A player's cells for _C26_PLAYER_COLS (then any extra cells).
## A career player's number as the squad screens show it: by position (BestLineup.number_of, 18 Dec);
## _c26_shown: the squad whose list is being made.
var _c26_shown := {}
## The captain's mark after p's name in that list (Captains).
var _c26_captain := [{}, "", -1]   # [the squad, his name, the frame it was worked out in: shirts change]
func _c26_armband(p: Dictionary) -> String:
	if not is_same(_c26_captain[0], _c26_shown) or int(_c26_captain[2]) != Engine.get_process_frames():
		_c26_captain = [_c26_shown, Captains.in_squad(_c26_shown), Engine.get_process_frames()]
	return Captains.MARK if _c26_captain[1] != "" and String(p.name) == _c26_captain[1] and int(p.shirt) >= 1 and int(p.shirt) <= 11 else ""


func _c26_number(p: Dictionary, sq: Dictionary) -> int:
	if sq.is_empty():
		return int(p.shirt)
	return BestLineup.number_of(int(p.shirt), int(sq.get("tactic", 2)))


func _c26_player_cells(p: Dictionary, extra := []) -> Array:
	return [{"text": str(_c26_number(p, _c26_shown)) if int(p.shirt) <= 11 else "-", "dim": true}, {"pos": _C26_POS[clampi(int(p.position), 0, 3)]},
		{"text": String(p.name), "mark": _c26_armband(p), "bold": true, "who": PlayerFaces.who(p, _c26_shown)}, {"rating": PlayerRating.of_dict(p)}, {"text": C26Market.money(C26Market.value(p)), "dim": true}] + extra


func _c26_player_line(p: Dictionary, extra := "") -> String:
	var rating := PlayerRating.of_dict(p)
	return "%s  %s  %s  OVERALL %d  %s%s" % [str(_c26_number(p, _c26_shown)) if int(p.shirt) <= 11 else "-", _C26_POS[clampi(int(p.position), 0, 3)],
		String(p.name) + _c26_armband(p), rating, C26Market.money(C26Market.value(p)), extra]


## The club's squad: the first eleven (shirts 1-11) and the rest. Two pages (owner, 23 Dec):
## SQUAD: choose a player to see his skills, figures and seasons; TEAM & TACTICS to set the team up. `selling`, TRANSFERS > YOUR SQUAD:
## choose a player to sell, list, lend or keep him.
func _c26_squad(c: C26Career, selling := false) -> Control:
	var here := "c26_sell" if selling else "c26_squad"
	var list = _c26_list()
	var sq := C26Market.squad(c, c.club)
	var players: Array = sq.get("players", [])
	_c26_shown = sq
	var order := range(players.size())
	order.sort_custom(func(a, b): return _c26_number(players[a], sq) < _c26_number(players[b], sq))
	var map := []   # row -> player index (-1 headings)
	list.title = "%s %s" % [c.name_of(c.club), "SQUAD: SELL OR LOAN" if selling else "SQUAD"]
	var signed := C26Contracts.has(c)
	_c26_cols(list, _C26_PLAYER_COLS + [{"title": "MATCHES", "px": 74, "align": 1}, {"title": "GOALS", "px": 56, "align": 1}, {"title": "AVERAGE", "px": 76, "align": 1}]
		+ ([{"title": "CONTRACT", "px": 90, "align": 1}] if signed else []) + [{"title": "STATUS", "w": 2.6}])
	# 21 Dec (owner: "it's not easy to see who are the starting 11 and who are included as the subs"): the eleven, those on
	# the bench (MatchFlow.BENCH, from shirt 12) and the rest, each under its own heading with its own colour.
	var figures := {}
	for x in C26Stats.club_players(c, c.club):
		figures[x.name] = x
	var group := -1
	var bench := _c26_bench(players)
	var cup_men := C26Winter.away(c, c.club)
	for i in order:
		var part := 0 if int(players[i].shirt) >= 1 and int(players[i].shirt) <= 11 else (1 if bench.has(i) else 2)
		if part != group:
			group = part
			list.rows.append({"text": ["STARTING ELEVEN", "SUBSTITUTES ON THE BENCH", "RESERVES, NOT IN THE MATCH SQUAD"][part], "heading": true})
			map.append(-1)
		var out := c.injured_for(c.club, String(players[i].name))
		var ban := c.suspended_for(c.club, String(players[i].name))
		var tags := (("  INJURED %d" % out) if out > 0 else "") + (("  SUSPENDED %d" % ban) if ban > 0 else "") + ("  AFRICAN FINALS" if cup_men.has(String(players[i].name)) else "") + C26Fitness.tag(c, players[i], c.pending())
		if C26Moves.on_loan(players[i]):
			tags += "  ON LOAN"
		var young := C26Youth.is_youth(players[i])
		if young:
			tags += "  UNDER 21"
		if c.unhappy.has(String(players[i].name)):
			tags += "  UNHAPPY"
		var listed := C26Deals.listing(c, String(players[i].name))
		var watched := C26Deals.watch_tag(c, String(players[i].name)) if listed.is_empty() else ""
		if watched != "":
			tags += "  " + watched
		if C26Deals.on() and not young and C26Deals.is_kept(c, String(players[i].name)):
			tags += "  NOT FOR SALE"
		if not listed.is_empty():
			tags += "  FOR LOAN" if bool(listed.get("loan", false)) else "  FOR SALE %s" % C26Market.money(int(listed.price))
		var ends := []
		if signed:
			var last := C26Contracts.ending(c, players[i])
			ends = [{"text": "" if C26Moves.on_loan(players[i]) else str(int(players[i].get("until", c.year + 1))), "dim": not last, "colour": Color8(0xe0, 0x6f, 0x5f) if last else ModernStyle.DIM}]
			if last and not _modern():
				tags += "  CONTRACT ENDS"
		var fig: Dictionary = figures.get(String(players[i].name), {})
		var played := [{"text": str(fig.apps), "dim": true}, {"text": str(fig.goals), "dim": true}, _c26_avg_cell(int(fig.avg))] if not fig.is_empty() else [{"text": "-", "dim": true}, {"text": "-", "dim": true}, {"text": "-", "dim": true}]
		list.rows.append({"who": PlayerFaces.who(players[i], _c26_shown), "text": _c26_player_line(players[i], ("  AVG %s" % C26Stats.avg_text(int(fig.avg)) if not fig.is_empty() else "") + tags), "mine": i == _c26_sel, "zone": ["up", "playoff", ""][part],
			"cells": _c26_player_cells(players[i], played + ends + [{"text": tags.strip_edges().replace("  ", ", "), "colour": Color8(0xe0, 0x6f, 0x5f)}])})
		map.append(i)
	list.selectable = true
	list.footer = ["%s  ·  %s" % [C26Board.budget_text(c), C26Market.window_text(c)],
		_c26_note if _c26_note != "" else _c26_squad_hint(c, players, selling)]
	# Without the transfer talks (C26Deals) his page has nothing to sell him with: choose him, then SELL or LOAN OUT.
	var at_once := selling and not C26Deals.on()
	if selling:
		list.buttons = ([["sell", "SELL"], ["loan_out", "LOAN OUT"], ["info", "PLAYER"]] if at_once else []) + [["ins_outs", "IN AND OUT"], ["squad", "SQUAD"], ["exit", "BACK"]]
	else:
		list.buttons = [["team", "TEAM & TACTICS"]] + ([["assistant", "ASSISTANT"]] if C26Training.reports() else []) + ([["contracts", "CONTRACTS"]] if signed else []) + [["ratings", "RATINGS"], ["ins_outs", "IN AND OUT"], ["transfers", "TRANSFERS"], ["exit", "EXIT"]]
	list.row_chosen.connect(func(r: int):
		var i: int = map[r]
		if i < 0:
			return
		if at_once:
			_c26_sel = -1 if _c26_sel == i else i
			_c26_note = ""
			_show(here)
		else:
			_c26_sel = -1
			_c26_open_player(c, c.club, i, here))
	list.chosen.connect(func(id: String):
		var i := _c26_sel
		_c26_sel = -1
		_c26_note = ""
		match id:
			"sell", "loan_out", "info":
				if i < 0:
					_c26_note = "CHOOSE A PLAYER FIRST"
				elif id == "info":
					_c26_open_player(c, c.club, i, here)
					return
				elif id == "sell":
					var r := C26Market.sell(c, i)
					_c26_note = ("%s SOLD TO %s FOR %s" % [r.name, c.name_of(r.buyer), C26Market.money(r.fee)]) if r.ok else String(r.error)
					c.save(C26Career.slot)
				else:
					var r := C26Moves.loan_out(c, i, "jan" if C26Market.window_of(int(c.season.s.day)) == 0 else "end")
					_c26_note = ("%s ON LOAN TO %s" % [r.name, c.name_of(r.club)]) if r.ok else String(r.error)
					c.save(C26Career.slot)
				_show(here)
			"ratings":
				_c26_stats_view = 0
				_show("c26_stats")
			"ins_outs":
				_c26_moves_back = here
				_show("c26_ins_outs")
			"team", "squad", "transfers", "contracts", "assistant":
				_show("c26_" + id)
			_:
				_show("c26_transfers" if selling else "c26")
		pass)
	return list


## The assistant's report on your players (C26Training; the owner, 1 Jan 2027), from SQUAD: choose a player to see him, or make all the
## changes he'd make to the eleven.
func _c26_assistant(c: C26Career) -> Control:
	var list = _c26_list()
	list.title = "ASSISTANT'S REPORT"
	list.rows = C26Training.report(c)
	if C26Training.due(c):
		C26Training.seen(c)
		c.save(C26Career.slot)
	var who: Array = list.rows.map(func(r): return int(r.get("player", -1)))
	list.selectable = who.any(func(i): return i >= 0)
	list.footer = [_c26_note if _c26_note != "" else "CHOOSE A PLAYER TO SEE HIS SKILLS AND SEASONS"]
	_c26_note = ""
	if not C26Training.changes(c).is_empty():
		list.top_buttons = [["agree", "PUT THEM IN"]]
	list.buttons = [["team", "TEAM & TACTICS"], ["exit", "BACK"]]
	list.row_chosen.connect(func(r: int):
		if r < who.size() and who[r] >= 0:
			_c26_open_player(c, c.club, who[r], "c26_assistant"))
	list.chosen.connect(func(id: String):
		match id:
			"agree":
				var n := C26Training.agree(c)
				c.save(C26Career.slot)
				_c26_note = "DONE: %d CHANGE%s TO YOUR ELEVEN" % [n, "" if n == 1 else "S"]
				_show("c26_assistant")
			"team":
				_show("c26_team")
			_:
				_show("c26_squad")
		pass)
	return list


## The career's TEAM & TACTICS (from SQUAD; owner, 23 Dec): PICK/VIEW TEAMS' own page on the career's squad, kept in the career, so every
## match starts with it.
func _c26_team(c: C26Career) -> Control:
	var sq := C26Market.squad(c, c.club)
	if sq.is_empty():
		return _c26_squad(c)
	var page: Control = load("res://scripts/ui/modern/modern_squad_screen.gd" if _modern() else "res://scripts/ui/amiga/squad_screen.gd").new()
	page.own = C26Squads.named(C26Squads.to_team(sq))
	page.own_spec = "c26:" + c.club
	page.side_name = String(c.season.s.label)
	for name in c.unavailable(c.club):
		page.own_out[String(name).to_upper()] = c.why_out(c.club, String(name))
	page.changed.connect(func():
		C26Market.set_team(c, page.own)
		c.save(C26Career.slot))
	page.closed.connect(func(): _show("c26_squad"))
	return page


## Who has come and gone (owner, 22 Dec: "in career mode show players in and out easily"): a season's moves at your club, those in and
## those out, with the money. From SQUAD and TRANSFERS.
var _c26_moves_season := 0        # 0 this season, 1 the one before ...
var _c26_moves_back := "c26_squad"
func _c26_ins_outs(c: C26Career) -> Control:
	var list = _c26_list()
	var seasons := [String(c.season.s.label)]
	for k in range(c.transfers.size() - 1, -1, -1):
		var t: Dictionary = c.transfers[k]
		if not String(t.season) in seasons and (C26Jobs.was_mine(c, t.to, t.season, int(t.day)) or C26Jobs.was_mine(c, t.from, t.season, int(t.day))):
			seasons.append(String(t.season))
	_c26_moves_season = clampi(_c26_moves_season, 0, seasons.size() - 1)
	var label: String = seasons[_c26_moves_season]
	list.title = "PLAYERS IN AND OUT %s" % label
	var cols := _c26_cols(list, [{"title": "POS", "px": 50, "align": 1}, {"title": "PLAYER", "w": 2.0}, {"title": "OVR", "px": 60, "align": 1}, {"title": "CLUB", "w": 2.0}, {"title": "WHEN", "px": 110, "align": 1},
		{"title": "", "w": 1.3}, {"title": "FEE", "px": 120, "align": 2}])
	var picks := []      # row -> [club, name] now, for his page
	var totals := []
	for way in ["to", "from"]:
		var moves := c.transfers.filter(func(t): return String(t.season) == label and String(t[way]) != "" and C26Jobs.was_mine(c, t[way], t.season, int(t.day)))
		var sum := 0
		for t in moves:
			sum += int(t.get("fee", 0))
		totals.append(sum)
		list.rows.append({"text": "%s: %d  ·  %s" % ["IN" if way == "to" else "OUT", moves.size(), C26Market.money(sum)], "heading": true})
		picks.append(["", ""])
		for t in moves:
			var at := C26Moves.find(c, String(t.player))
			var p: Dictionary = C26Market.squad(c, at.club).players[at.index] if not at.is_empty() else {}
			var other := String(t["from" if way == "to" else "to"])
			var how := "LOAN " + String(t.loan) if t.has("loan") else ("FREE" if t.get("free", false) else "")
			if cols:
				list.rows.append({"zone": "up" if way == "to" else "down", "cells": [["G", "D", "M", "F"][clampi(int(p.position), 0, 3)] if not p.is_empty() else "", {"text": String(t.player), "bold": true},
					str(PlayerRating.of_dict(p)) if not p.is_empty() else "", c.name_of(other) if other != "" else "NO CLUB", "SUMMER" if C26Market.window_of(int(t.day)) == 0 else "JANUARY",
					{"text": how, "dim": true}, C26Market.money(int(t.get("fee", 0))) if int(t.get("fee", 0)) > 0 else "-"]})
			else:
				list.rows.append({"text": C26View.deal_line(c, t)})
			picks.append([String(at.get("club", "")), String(t.player)])
		if moves.is_empty():
			list.rows.append({"text": "NOBODY"})
			picks.append(["", ""])
	list.footer = ["SPENT %s  ·  RECEIVED %s  ·  %s %s" % [C26Market.money(totals[0]), C26Market.money(totals[1]), "NET SPEND" if totals[0] >= totals[1] else "NET PROFIT", C26Market.money(absi(totals[0] - totals[1]))],
		"CHOOSE A PLAYER TO SEE HIM"]
	list.selectable = true
	list.row_chosen.connect(func(r: int):
		if String(picks[r][0]) != "":
			_c26_open_player(c, picks[r][0], C26Moves.find(c, picks[r][1]).index, "c26_ins_outs"))
	list.buttons = ([["season", "OTHER SEASON"]] if seasons.size() > 1 else []) + [["exit", "BACK"]]
	if _modern() and seasons.size() > 1:
		list.drops["season"] = {"options": seasons, "current": _c26_moves_season}
	list.chosen.connect(func(id: String):
		if id.begins_with("season"):
			_c26_moves_season = int(id.get_slice(":", 1)) if ":" in id else (_c26_moves_season + 1) % seasons.size()
			_show("c26_ins_outs")
		else:
			_c26_moves_season = 0
			_show(_c26_moves_back))
	return list


## The squad pages' second line.
func _c26_squad_hint(c: C26Career, players: Array, selling: bool) -> String:
	if not selling:
		return "CHOOSE A PLAYER TO SEE HIS SKILLS AND SEASONS, TEAM & TACTICS TO SET YOUR TEAM UP. TO SELL: TRANSFERS, YOUR SQUAD"
	if C26Deals.on():
		return "CHOOSE A PLAYER TO SELL HIM, LOAN HIM OUT OR KEEP HIM; ONE MARKED INTEREST TO SEE WHO'S WATCHING HIM"
	if _c26_sel < 0 or _c26_sel >= players.size():
		return "CHOOSE A PLAYER, THEN SELL OR LOAN OUT"
	return "%s: SELL, LOAN OUT, OR PLAYER TO SEE HIM" % String(players[_c26_sel].name)


## The squad's indexes on the bench: the first five shirts from 12, as MatchFlow.bench takes them (shirts can have gaps).
static func _c26_bench(players: Array) -> Array:
	var out := range(players.size()).filter(func(i): return int(players[i].shirt) >= 12)
	out.sort_custom(func(a, b): return int(players[a].shirt) < int(players[b].shirt))
	return out.slice(0, MatchFlow.BENCH)


## A player's seasons (the owner, 21 Dec: "each player should have stats history so you can see how they did over the
## seasons such as games played, goals, average rating"), his awards and his moves.
var _c26_seasons_of := ["", ""]   # club, name
var _c26_seasons_back := "c26_player"
func _c26_seasons(c: C26Career) -> Control:
	var list = _c26_list()
	var name := String(_c26_seasons_of[1])
	list.title = name
	var all := C26Stats.seasons(c, String(_c26_seasons_of[0]), name)
	var cols := _c26_cols(list, [{"title": "SEASON", "px": 110}, {"title": "CLUB", "w": 1.0}, {"title": "MATCHES", "px": 84, "align": 1}, {"title": "GOALS", "px": 70, "align": 1},
		{"title": "OWN GOALS", "px": 100, "align": 1}, {"title": "ASSISTS", "px": 80, "align": 1}, {"title": "TACKLES", "px": 84, "align": 1}, {"title": "CLEAN SHEETS", "px": 120, "align": 1}, {"title": "MOTM", "px": 64, "align": 1}, {"title": "AVERAGE", "px": 90, "align": 1}])
	var sum := {"apps": 0, "goals": 0, "own": 0, "assists": 0, "won": 0, "clean": 0, "motm": 0, "avg": 0}
	for x in all:
		for k in sum:
			sum[k] += maxi(int(x[k]), 0) * (int(x.apps) if k == "avg" else 1)
		_c26_season_row(c, list, cols, x)
	if all.is_empty():
		list.rows.append({"text": "NO MATCHES YET"})
	elif all.size() > 1:
		list.rows.append({"text": "ALL SEASONS", "heading": true})
		sum.avg = roundi(float(sum.avg) / maxi(sum.apps, 1))
		sum.season = "TOTAL"
		sum.club = ""
		_c26_season_row(c, list, cols, sum)
	list.rows.append_array(C26Stats.player_extras(c, name))
	if all.any(func(x): return int(x.assists) < 0):
		list.footer = ["-: NOT COUNTED IN SEASONS PLAYED BEFORE VERSION 1.3.14"]
	elif all.any(func(x): return int(x.own) < 0):
		list.footer = ["-: OWN GOALS WEREN'T COUNTED IN SEASONS PLAYED BEFORE VERSION 1.3.20"]
	list.buttons = [["exit", "BACK"]]
	list.chosen.connect(func(_id: String): _show(_c26_seasons_back))
	return list


func _c26_season_row(c: C26Career, list, cols: bool, x: Dictionary) -> void:
	if not cols:
		list.rows.append({"text": C26Stats.season_text(c, x) if String(x.club) != "" else "%d MATCHES, %d GOALS, %d ASSISTS, AVERAGE %s" % [x.apps, x.goals, x.assists, C26Stats.avg_text(x.avg)]})
		return
	var n := func(k): return {"text": str(int(x[k])) if int(x[k]) >= 0 else "-", "dim": int(x[k]) <= 0}
	list.rows.append({"cells": [{"text": String(x.season), "bold": true}, {"text": c.name_of(String(x.club)) if String(x.club) != "" else "", "icon": _c26_shirt(C26Market.squad(c, String(x.club))) if String(x.club) != "" else null},
		str(int(x.apps)), n.call("goals"), n.call("own"), n.call("assists"), n.call("won"), n.call("clean"), n.call("motm"), _c26_avg_cell(int(x.avg))]})


## A club's season with its places on a graph (the owner, 21 Dec); your own club's past seasons too.
var _c26_club_stats_of := ""
var _c26_club_stats_season := 0     # 0 this one, 1 the last, ...
var _c26_club_stats_back := "c26_clubview"
func _c26_club_season(c: C26Career) -> Control:
	var list = _c26_list()
	var id := _c26_club_stats_of
	_c26_club_season_rows(c, list, id)
	list.title = c.name_of(id)
	list.buttons = [["squad", "SQUAD"], ["table", "TABLE"], ["exit", "BACK"]]
	list.chosen.connect(func(b: String):
		if b.begins_with("season"):
			_c26_club_stats_season = int(b.get_slice(":", 1)) if b.contains(":") else _c26_club_stats_season + 1
			_show("c26_club_season")
		elif b == "squad":
			if id == c.club:
				_show("c26_squad")
			else:
				_c26_open_club(id, _c26_club_back)
		elif b == "table":
			for i in c.season.s.divisions.size() + c.season.s.get("abroad", []).size():
				var n: int = i - c.season.s.divisions.size()
				if (c.season.s.divisions[i] if n < 0 else c.season.s.abroad[n]).teams.has(id):
					_c26_division = i
			_show("c26_table")
		else:
			_show(_c26_club_stats_back))
	return list


func _c26_club_season_rows(c: C26Career, list, id: String) -> void:
	list.rows = C26ClubStats.rows(c, id)
	var seasons := [[String(c.season.s.label), C26ClubStats.chart(C26ClubStats.league(c, id), C26ClubStats.positions(c, id), "Place in the table, %s" % c.season.s.label)]]
	for i in range(c.history.size() - 1, -1, -1):
		var h: Dictionary = c.history[i]
		if h.has("club_line") and String(h.get("club_id", "")) == id:
			seasons.append([String(h.season), C26ClubStats.chart(h.club_line, h.club_line.line, "Place in the table, %s" % h.season)])
	_c26_club_stats_season = posmod(_c26_club_stats_season, seasons.size())
	var chart: Dictionary = seasons[_c26_club_stats_season][1]
	if "chart" in list:
		list.chart = chart
	elif not (chart.line as Array).is_empty():
		list.rows.append({"text": String(chart.title).to_upper(), "heading": true})
		for from in range(0, chart.line.size(), 12):
			list.rows.append({"text": "FROM MATCH %d:  %s" % [from + 1, "  ".join(chart.line.slice(from, from + 12).map(func(x): return str(x)))]})
	if seasons.size() > 1:
		list.top_buttons.append(["season", "OTHER SEASON"])
		if list is ModernList:
			list.drops["season"] = {"options": seasons.map(func(x): return x[0]), "current": _c26_club_stats_season}


var _c26_search := ""     # transfers and clubs: the search text
var _c26_typing := false   # the search is taking keys
var _c26_view := {}        # the player shown: {club, index, back}
var _c26_bid := 0          # the bid on the player screen
var _c26_years := 0        # and the contract offered with it, in years (0: the one he wants)
var _c26_ask := 0          # your own player's price before you list him (0: what he's worth)
var _c26_term := ""        # and how long a loan you'd let him go for ("": either, "jan", "end")
var _c26_counter := 0      # what you'd ask a club bidding for one of yours (0: a step over half way to his worth)
var _c26_hub_note := ""
var _c26_club_shown := ""  # the club shown on the club screen
var _c26_scorer_comp := 0         # top scorers: the competition shown
var _c26_stats_view := 0          # stats: the view shown (_C26_STATS_VIEWS)
var _c26_stats_div := 0           # stats: the division shown
var _c26_stats_pos := 0           # stats: the position shown (_C26_STATS_POS)
const _C26_STATS_POS := ["ALL POSITIONS", "GOALKEEPERS", "DEFENDERS", "MIDFIELDERS", "FORWARDS"]
const _C26_STATS_VIEWS := ["YOUR PLAYERS", "YOUR SEASON AND GRAPH", "IN FORM", "BEST THIS SEASON", "MONTHLY AWARDS", "SEASON AWARDS", "BALLON D'OR", "RECORDS", "MANAGER", "REFEREES"]


## The search button and its typing (C26List / ModernList typing): the screen is drawn again
## after each key.
func _c26_searching(list, screen: String) -> void:
	list.typing = _c26_typing
	list.search_text = _c26_search
	list.search_changed.connect(func(t: String):
		_c26_search = t
		_c26_typing = list.typing
		_c26_sel = -1
		_show(screen))


func _c26_search_label() -> String:
	if _c26_typing:
		return "SEARCH: %s_" % _c26_search
	return "SEARCH: %s" % (_c26_search if _c26_search != "" else "TYPE A NAME")


## Players for sale: every division or one (DIVISION), one position or all (POSITION), and a
## search by player or club name (SEARCH, then type); dearest first. Choose a player to see him
## and make a bid.
func _c26_transfers(c: C26Career) -> Control:
	var list = _c26_list()
	# The leagues abroad follow the divisions (C26Abroad).
	var divs: Array = c.season.s.divisions + C26Abroad.leagues(c).map(func(l): return {"name": String(l.label).to_upper()})
	if _c26_div >= divs.size():
		_c26_div = -1
	var sale := C26Market.for_sale(c, _c26_pos, _c26_div, _c26_search, _c26_filter_values())
	var may := C26Board.allowance(c)
	list.title = "TRANSFERS: %s" % ("ALL DIVISIONS" if _c26_div < 0 else String(divs[_c26_div].name).to_upper())
	# The skills asked for or sorted by (the first three) take the contract's and the value's places.
	var shown := _c26_skills_shown()
	var signed := C26Contracts.has(c) and shown.is_empty()
	_c26_cols(list, [{"title": "POS", "px": 50, "align": 1}, {"title": "PLAYER", "w": 3.2}, {"title": "OVR", "px": 60, "align": 1}, {"title": "AGE", "px": 56, "align": 1},
		{"title": "CLUB", "w": 2.2}] + ([{"title": "CONTRACT", "px": 110, "align": 1}] if signed else []) + (shown.map(func(k): return {"title": _C26_SKILLS[k], "px": 112, "align": 1}))
		+ ([{"title": "VALUE", "px": 110, "align": 2}] if shown.is_empty() else []) + [{"title": "ASKING", "px": 120, "align": 2}])
	var shirts := {}
	# Clubs of the name searched for come first: choose one to see its squad.
	var clubs := _c26_find_clubs(c, _c26_search, -1).slice(0, 8) if _c26_search.strip_edges().length() >= 2 else []
	for e in clubs:
		var blank := []
		blank.resize(shown.size() if not shown.is_empty() else (2 if signed else 1))
		blank.fill("")
		list.rows.append({"text": "CLUB: %s  (%s)" % [c.name_of(e[0]), String(e[1]).to_upper()],
			"cells": ["", {"text": c.club_name(e[0]), "icon": _c26_shirt(C26Market.squad(c, e[0])), "bold": true}, "", "", {"text": String(e[1]), "dim": true}] + blank + [{"text": "SEE SQUAD", "colour": ModernStyle.ACCENT}]})
	for e in sale.slice(0, 400):
		var club_id := String(e.club)
		if not shirts.has(club_id):
			shirts[club_id] = _c26_shirt(C26Market.squad(c, club_id))
		var p: Dictionary = e.player
		_c26_shown = C26Market.squad(c, String(e.club))
		var faces := PlayerFaces.who(p, _c26_shown)
		list.rows.append({"text": _c26_player_line(e.player, "  %s%s  ASKING %s" % [c.name_of(e.club), "".join(shown.map(func(k): return "  %s %d" % [_C26_SKILLS[k], C26Market.skill(p, k)] if k < (p.get("skills", []) as Array).size() else "")), C26Market.money(e.asking)]),
			"who": faces, "cells": [{"pos": _C26_POS[clampi(int(p.position), 0, 3)]}, {"text": String(p.name), "bold": true, "who": faces}, {"rating": PlayerRating.of_dict(p)}, {"text": str(C26Ages.age(p)) if C26Ages.age(p) > 0 else "", "dim": true},
				{"icon": shirts[club_id], "text": c.club_name(club_id), "dim": true}] + ([{"text": str(c.year + C26Contracts.years(c, p)), "dim": true}] if signed else [])
				+ shown.map(func(k): return {"text": str(C26Market.skill(p, k)) if k < (p.get("skills", []) as Array).size() else "", "bold": true})
				+ ([{"text": C26Market.money(C26Market.value(p)), "dim": true}] if shown.is_empty() else []) + [{"text": C26Market.money(e.asking), "colour": ModernStyle.ACCENT if int(e.asking) <= may else ModernStyle.TEXT}]})
	if sale.is_empty() and clubs.is_empty():
		list.rows.append({"text": "NOBODY FOUND"})
	elif sale.size() > 400:
		list.rows.append({"text": "AND %d MORE: SEARCH OR CHOOSE A POSITION" % (sale.size() - 400)})
	list.selectable = true
	var active := _c26_filters_active()
	list.footer = ["%s  ·  %s  ·  %d FOUND" % [C26Board.budget_text(c), C26Market.window_text(c), sale.size()],
		_c26_note if _c26_note != "" else (_c26_filter_summary() if active > 0 else "CHOOSE A PLAYER TO SEE ALL HIS SKILLS AND MAKE A BID, OR CLUBS TO LOOK THROUGH THE SQUADS")]
	list.top_buttons = [["position", "POSITION: " + ("ALL" if _c26_pos < 0 else _C26_POS[_c26_pos])],
		["division", "DIVISION: " + ("ALL" if _c26_div < 0 else str(_c26_div + 1))], ["search", _c26_search_label()],
		["filters", "SKILLS & FILTERS (%d)" % active if active > 0 else "SKILLS & FILTERS"], ["clubs", "VIEW CLUBS"]]
	list.buttons = ([["free", "FREE PLAYERS"]] if C26Contracts.has(c) else []) + [["wishlist", "WISH LIST (%d)" % c.wishlist.size()], ["squad", "YOUR SQUAD"], ["ins_outs", "IN AND OUT"], ["deals", "DEALS"], ["exit", "EXIT"]]
	if list is ModernList:   # drop-downs (owner, 13 Dec)
		list.drops["position"] = {"options": ["ALL POSITIONS", "GOALKEEPERS", "DEFENDERS", "MIDFIELDERS", "FORWARDS"], "current": _c26_pos + 1}
		list.drops["division"] = {"options": ["ALL DIVISIONS"] + divs.map(func(x): return String(x.name)), "current": _c26_div + 1}
	_c26_searching(list, "c26_transfers")
	list.row_chosen.connect(func(r: int):
		_c26_rows["c26_transfers"] = r
		if r < clubs.size():
			_c26_open_club(clubs[r][0], "c26_transfers")
			return
		r -= clubs.size()
		if r < sale.size() and r < 400:
			_c26_open_player(c, sale[r].club, int(sale[r].index), "c26_transfers"))
	_c26_at_row(list, "c26_transfers")
	list.chosen.connect(func(id: String):
		_c26_note = ""
		_c26_rows.erase("c26_transfers")
		if id.begins_with("position:"):
			_c26_pos = int(id.get_slice(":", 1)) - 1
			_show("c26_transfers")
			return
		if id.begins_with("division:"):
			_c26_div = int(id.get_slice(":", 1)) - 1
			_show("c26_transfers")
			return
		match id:
			"position":
				_c26_pos = _c26_pos + 1 if _c26_pos < 3 else -1
			"division":
				_c26_div = _c26_div + 1 if _c26_div + 1 < divs.size() else -1
			"search":
				_c26_typing = not _c26_typing
			"filters":
				_c26_typing = false
				_c26_sel = -1
				_show("c26_filters")
				return
			"clubs":
				_c26_typing = false
				_c26_search = ""
				_c26_rows.erase("c26_clubs")
				_show("c26_clubs")
				return
			"squad":
				_c26_sel = -1
				_show("c26_sell")
				return
			"deals", "free":
				_c26_typing = false
				_c26_sel = -1
				_c26_deals_of = -1
				_c26_deals_back = "c26_transfers"
				_show("c26_" + id)
				return
			"wishlist":
				_c26_typing = false
				_show("c26_wishlist")
				return
			_:
				_show("c26")
				return
		_show("c26_transfers"))
	return list


# ---- transfer filters (owner, 6 Dec: "filters to quickly find the player you want") ----

## Each filter's choices: [label, value] (value as C26Market.for_sale's filters take it).
const _C26_FILTERS := {
	"min_rating": ["MINIMUM RATING", [["ANY", 0], ["60+", 60], ["65+", 65], ["70+", 70], ["75+", 75], ["80+", 80], ["85+", 85], ["90+", 90]]],
	# The prices' labels are made by _c26_filter_label (in the chosen currency).
	"max_price": ["MAXIMUM PRICE", [["ANY", -1], ["WHAT I CAN SPEND", "budget"], ["", 1000000], ["", 2000000], ["", 5000000],
		["", 10000000], ["", 20000000], ["", 50000000], ["", 100000000], ["", 150000000]]],
	"available": ["CLUBS WILLING TO SELL", [["ALL PLAYERS", false], ["ONLY THOSE FOR SALE", true]]],
	"joins": ["WOULD JOIN YOU", [["ALL PLAYERS", false], ["ONLY THOSE WHO'D COME", true]]],
	"contract": ["CONTRACT", [["ANY", 0], ["ENDS THIS SUMMER", 1], ["2 YEARS OR LESS", 2]]],
	"eleven": ["PLAYING", [["ANY", 0], ["FIRST ELEVEN", 1], ["SUBSTITUTES AND RESERVES", 2]]],
	"max_age": ["AGE", [["ANY", 0], ["18 OR YOUNGER", 18], ["21 OR YOUNGER", 21], ["23 OR YOUNGER", 23], ["25 OR YOUNGER", 25], ["28 OR YOUNGER", 28], ["30 OR YOUNGER", 30], ["33 OR YOUNGER", 33]]],
	"sort": ["SORT BY", [["DEAREST FIRST", "dearest"], ["CHEAPEST FIRST", "cheapest"], ["BEST RATING", "rating"],
		["BEST VALUE FOR MONEY", "value"], ["NAME", "name"], ["YOUNGEST", "youngest"],
		["MOST PACE", "pace"], ["MOST STAMINA", "stamina"], ["MOST RESILIENCE", "resilience"], ["MOST AGGRESSION", "aggression"],
		["BEST PASSING", "passing"], ["BEST SHOOTING", "shooting"], ["BEST TACKLING", "tackling"], ["BEST KEEPING", "keeping"]]],
}
## v2 (owner, 20 Dec: "also search on any" of a player's skills): the least of each, in the numbers his page shows
## (C26Squads.RANGE: about 100 to 197).
const _C26_SKILLS := ["PACE", "STAMINA", "RESILIENCE", "AGGRESSION", "PASSING", "SHOOTING", "TACKLING", "KEEPING"]
const _C26_LEAST := [0, 120, 130, 140, 150, 160, 170, 180, 190]
var _c26_least := {}       # the skill's place in _C26_SKILLS -> at least this
var _c26_rows := {}        # screen -> the row last chosen there, for coming back to it


func _c26_at_row(list, screen: String) -> void:
	if list is ModernList:
		list.start_row = int(_c26_rows.get(screen, -1))


## The skills with a filter, then the one sorted by: three at most.
func _c26_skills_shown() -> Array:
	var out := _c26_least.keys()
	var by := C26Market.SKILLS.find(String(_c26_filter_values().sort))
	if by >= 0 and not by in out:
		out.push_front(by)
	return out.slice(0, 3)

const _C26_FILTER_ORDER := ["min_rating", "max_price", "available", "joins", "contract", "eleven", "max_age", "sort"]
var _c26_filter := {}      # filter key -> chosen choice index (0: the first, "any")


func _c26_filter_label(k: String, i: int) -> String:
	var choice: Array = _C26_FILTERS[k][1][i]
	return C26Market.money(int(choice[1])).to_upper() if String(choice[0]) == "" else String(choice[0])


func _c26_filter_values() -> Dictionary:
	var out := {}
	for k in _C26_FILTER_ORDER:
		out[k] = _C26_FILTERS[k][1][int(_c26_filter.get(k, 0))][1]
	out.skills = _c26_least
	return out


func _c26_filters_active() -> int:
	var n := _c26_least.size()
	for k in _C26_FILTER_ORDER:
		if int(_c26_filter.get(k, 0)) != 0:
			n += 1
	return n


## "RATING 80+  ·  UP TO £20M  ·  BEST RATING" for the transfers footer.
func _c26_filter_summary() -> String:
	var parts := []
	for k in _C26_FILTER_ORDER:
		var i := int(_c26_filter.get(k, 0))
		if i != 0:
			var label := _c26_filter_label(k, i)
			match k:
				"min_rating": label = "RATING " + label
				"max_price": label = "UP TO " + label if String(_C26_FILTERS[k][1][i][0]) == "" else label
				"sort": label = "SORTED: " + label
				"contract": label = "CONTRACT " + label
				"max_age": label = "AGE " + label
			parts.append(label)
	for k in _c26_least:
		parts.append("%s %d+" % [_C26_SKILLS[k], _c26_least[k]])
	return "  ·  ".join(parts)


## The filters page: choose a filter to step through its choices; CLEAR puts them all back. The skills come first.
func _c26_filters(c: C26Career) -> Control:
	var list = _c26_list()
	list.title = "SEARCH BY SKILL, PRICE AND MORE"
	var keys := []
	var line := func(name: String, says: String, set_: bool, key) -> void:
		list.rows.append({"text": "%s:  %s" % [name, says], "cells": [{"text": name}, {"text": says, "bold": set_, "colour": ModernStyle.ACCENT if set_ else ModernStyle.DIM}]})
		keys.append(key)
	_c26_cols(list, [{"title": "", "w": 1.0}, {"title": "", "w": 1.0}])
	for k in _C26_SKILLS.size():
		var v := int(_c26_least.get(k, 0))
		line.call(_C26_SKILLS[k], "ANY" if v == 0 else "%d OR MORE" % v, v > 0, k)
	for k in _C26_FILTER_ORDER:
		var i := int(_c26_filter.get(k, 0))
		line.call(_C26_FILTERS[k][0], _c26_filter_label(k, i), i > 0, k)
	var found := C26Market.for_sale(c, _c26_pos, _c26_div, _c26_search, _c26_filter_values()).size()
	list.selectable = true
	list.footer = ["%d PLAYERS FOUND" % found, "CHOOSE A LINE TO CHANGE IT. SKILLS GO FROM ABOUT 100 TO 200, AS ON A PLAYER'S PAGE"]
	list.buttons = [["clear", "CLEAR ALL"], ["done", "SHOW PLAYERS"]]
	_c26_at_row(list, "c26_filters")
	list.row_chosen.connect(func(r: int):
		if r < keys.size():
			if keys[r] is int:
				var next: int = _C26_LEAST[(_C26_LEAST.find(int(_c26_least.get(keys[r], 0))) + 1) % _C26_LEAST.size()]
				if next == 0: _c26_least.erase(keys[r])
				else: _c26_least[keys[r]] = next
			else:
				_c26_filter[keys[r]] = (int(_c26_filter.get(keys[r], 0)) + 1) % (_C26_FILTERS[keys[r]][1] as Array).size()
			_c26_rows["c26_filters"] = r
			_show("c26_filters"))
	list.chosen.connect(func(id: String):
		_c26_rows.erase("c26_filters")
		if id == "clear":
			_c26_filter = {}
			_c26_least = {}
			_show("c26_filters")
			return
		_c26_sel = -1
		_show("c26_transfers"))
	return list


var _c26_release := ""     # the player RELEASE has been chosen for once


## v2 (the owner, 19 Dec; C26Contracts): your players' contracts, the first to end first.
func _c26_contracts(c: C26Career) -> Control:
	var list = _c26_list()
	var players: Array = C26Market.squad(c, c.club).get("players", [])
	_c26_shown = C26Market.squad(c, c.club)
	list.title = "%s CONTRACTS" % c.name_of(c.club)
	var order := range(players.size()).filter(func(i): return not C26Moves.on_loan(players[i]))
	order.sort_custom(func(a, b): return int(players[a].get("until", 0)) < int(players[b].get("until", 0)) or (int(players[a].get("until", 0)) == int(players[b].get("until", 0)) and PlayerRating.of_dict(players[a]) > PlayerRating.of_dict(players[b])))
	var cols := _c26_cols(list, [{"title": "POS", "px": 50, "align": 1}, {"title": "PLAYER", "w": 2.4}, {"title": "OVR", "px": 60, "align": 1}, {"title": "AGE", "px": 60, "align": 1},
		{"title": "UNTIL", "px": 90, "align": 1}, {"title": "A WEEK", "px": 110, "align": 2}, {"title": "", "w": 2.6}])
	for i in order:
		var p: Dictionary = players[i]
		var last := C26Contracts.ending(c, p)
		var say := "ENDS THIS SUMMER" if last else ""
		if String(p.get("talked", "")) == String(c.season.s.label):
			say = "SIGNED THIS SEASON"
		elif C26Contracts.thinking(c, p):
			say = "THINKING ABOUT YOUR OFFER"
		elif C26Contracts.said_no(c, p):
			say = "SAID NO FOR NOW"
		var pay := C26Market.money(C26Contracts.wage(c, c.club, p))
		if cols:
			list.rows.append({"mine": last, "cells": [{"pos": _C26_POS[clampi(int(p.position), 0, 3)]}, {"text": String(p.name), "bold": true}, {"rating": PlayerRating.of_dict(p)},
				{"text": str(C26Ages.age(p)), "dim": true}, {"text": str(int(p.until)), "colour": Color8(0xe0, 0x6f, 0x5f) if last else ModernStyle.TEXT}, pay, {"text": say, "dim": true}]})
		else:
			list.rows.append({"text": "%d  %s  OVERALL %d  AGE %d  %s A WEEK  %s" % [int(p.until), String(p.name), PlayerRating.of_dict(p), C26Ages.age(p), pay, say], "mine": last})
	list.selectable = true
	var n := C26Contracts.ending_count(c)
	list.footer = ["WAGES %s A WEEK  ·  BUDGET %s" % [C26Market.money(C26Money.bill(c, c.club)), C26Market.money(c.budget)],
		_c26_note if _c26_note != "" else ("%d CONTRACT%s THIS SUMMER: CHOOSE A PLAYER TO OFFER HIM A NEW ONE" % [n, " ENDS" if n == 1 else "S END"] if n > 0 else "CHOOSE A PLAYER TO OFFER HIM A NEW CONTRACT")]
	if n > 0:
		list.top_buttons = [["all", "OFFER %d YEARS TO ALL WHOSE END" % C26Contracts.AUTO_YEARS]]
	list.buttons = [["squad", "SQUAD"], ["free", "FREE PLAYERS"], ["exit", "EXIT"]]
	list.row_chosen.connect(func(r: int):
		if r < order.size():
			_c26_open_player(c, c.club, order[r], "c26_contracts"))
	list.chosen.connect(func(id: String):
		_c26_note = ""
		if id == "all":
			var r := C26Contracts.offer_all(c)
			_c26_note = ("%d WILL THINK ABOUT IT AND ANSWER IN A FEW DAYS" % r[0]) if int(r[0]) > 0 else "NOBODY LEFT TO ASK FOR NOW"
			c.save(C26Career.slot)
			_show("c26_contracts")
			return
		_c26_sel = -1
		_show("c26" if id == "exit" else "c26_" + id))
	return list


## Players without a club (C26Contracts): they cost a signing-on fee and can join at any time.
func _c26_free(c: C26Career) -> Control:
	var list = _c26_list()
	list.title = "FREE PLAYERS"
	var search := _c26_search.strip_edges().to_upper()
	var rating := {}
	var order := []
	for i in c.free.size():
		var p: Dictionary = c.free[i]
		if (_c26_pos < 0 or int(p.position) == _c26_pos) and (search == "" or String(p.name).to_upper().contains(search)):
			order.append(i)
			rating[i] = PlayerRating.of_dict(p)
	var no := {}
	for i in order:
		no[i] = C26Contracts.free_refusal(c, c.free[i])
	order.sort_custom(func(a, b): return int(no[a] == "") > int(no[b] == "") or ((no[a] == "") == (no[b] == "") and (rating[a] > rating[b] or (rating[a] == rating[b] and a < b))))
	order = order.slice(0, 300)
	if _c26_sel >= c.free.size():
		_c26_sel = -1
	_c26_shown = {}
	var cols := _c26_cols(list, [{"title": "POS", "px": 50, "align": 1}, {"title": "PLAYER", "w": 2.2}, {"title": "OVR", "px": 60, "align": 1}, {"title": "AGE", "px": 60, "align": 1},
		{"title": "LAST CLUB", "w": 1.8}, {"title": "FEE", "px": 90, "align": 2}, {"title": "A WEEK", "px": 100, "align": 2}, {"title": "", "w": 2.2}])
	for i in order:
		var p: Dictionary = c.free[i]
		var from := String(p.get("freed", {}).get("from", ""))
		var was := c.club_name(from) if from != "" else ""
		var faces := _c26_free_who(c, p)
		var fee := C26Market.money(C26Contracts.signing_fee(c, c.club, p))
		var pay := C26Market.money(C26Contracts.wage(c, c.club, p))
		var say := "WOULD SIGN" if no[i] == "" else ("WANTS A BIGGER CLUB" if String(no[i]).contains("BIGGER CLUB") else "YOU CAN'T AFFORD HIM" if not String(no[i]).contains("SQUAD IS FULL") else "YOUR SQUAD IS FULL")
		if cols:
			list.rows.append({"mine": i == _c26_sel, "cells": [{"pos": _C26_POS[clampi(int(p.position), 0, 3)]}, {"text": String(p.name), "bold": true, "who": faces}, {"rating": rating[i]}, {"text": str(C26Ages.age(p)), "dim": true},
				{"text": was, "dim": true}, fee, pay, {"text": say, "colour": ModernStyle.ACCENT if no[i] == "" else ModernStyle.DIM}]})
		else:
			list.rows.append({"mine": i == _c26_sel, "who": faces, "text": "%s  %s  OVERALL %d  AGE %d  FEE %s  %s A WEEK  %s" % [_C26_POS[clampi(int(p.position), 0, 3)], String(p.name), rating[i], C26Ages.age(p), fee, pay, say]})
	if order.is_empty():
		list.rows.append({"text": "NOBODY WITHOUT A CLUB NOW: CONTRACTS END IN THE SUMMER"})
	list.selectable = not order.is_empty()
	list.footer = [C26Board.budget_text(c), _c26_note if _c26_note != "" else "THEY CAN JOIN AT ANY TIME. CHOOSE A PLAYER TO SEE HIS SKILLS AND SIGN HIM"]
	list.top_buttons.append(["position", "POSITION: " + ("ALL" if _c26_pos < 0 else _C26_POS[_c26_pos])])
	list.top_buttons.append(["search", _c26_search_label()])
	if list is ModernList:
		list.drops["position"] = {"options": ["ALL POSITIONS", "GOALKEEPERS", "DEFENDERS", "MIDFIELDERS", "FORWARDS"], "current": _c26_pos + 1}
	list.buttons = [["transfers", "TRANSFERS"], ["squad", "YOUR SQUAD"], ["exit", "EXIT"]]
	_c26_searching(list, "c26_free")
	list.row_chosen.connect(func(r: int):
		if r < order.size():
			_c26_sel = order[r]
			_c26_note = ""
			_c26_typing = false
			_c26_rows["c26_free"] = r
			_show("c26_freeplayer"))
	_c26_at_row(list, "c26_free")
	list.chosen.connect(func(id: String):
		_c26_note = ""
		_c26_rows.erase("c26_free")
		if id == "search":
			_c26_typing = not _c26_typing
			_show("c26_free")
			return
		if id.begins_with("position"):
			_c26_pos = int(id.get_slice(":", 1)) - 1 if id.contains(":") else (_c26_pos + 1 if _c26_pos < 3 else -1)
			_c26_sel = -1
			_show("c26_free")
			return
		_c26_sel = -1
		_c26_typing = false
		_show("c26" if id == "exit" else "c26_" + id))
	return list


## A free player's page: his skills, what he asks and how long to sign him for.
## A player without a club: his head as at his last club, in a white shirt.
func _c26_free_who(c: C26Career, p: Dictionary) -> Dictionary:
	var from := String(p.get("freed", {}).get("from", ""))
	return PlayerFaces.who(p, {"name": String(C26Market.squad(c, from).get("name", "")) if from != "" else ""})


func _c26_free_player(c: C26Career) -> Control:
	if _c26_sel < 0 or _c26_sel >= c.free.size():
		return _c26_free(c)
	var list = _c26_list()
	var p: Dictionary = c.free[_c26_sel]
	var from := String(p.get("freed", {}).get("from", ""))
	list.title = String(p.name)
	var faces := _c26_free_who(c, p)
	if list is ModernList:
		list.who = faces
	if String(faces.nation) != "":
		list.rows.append({"text": "FROM %s" % Nations.nice(String(faces.nation)).to_upper()})
	list.rows.append({"text": "FREE PLAYER  ·  %s%s" % [_C26_POSITIONS[clampi(int(p.position), 0, 3)], "  ·  LAST CLUB %s" % c.name_of(from) if from != "" else ""], "heading": true})
	list.rows.append({"text": "OVERALL %d  ·  AGE %d  ·  VALUE %s" % [PlayerRating.of_dict(p), C26Ages.age(p), C26Market.money(C26Market.value(p))]})
	list.rows.append({"text": "SIGNING-ON FEE %s  ·  WAGE %s A WEEK" % [C26Market.money(C26Contracts.signing_fee(c, c.club, p)), C26Market.money(C26Contracts.wage(c, c.club, p))]})
	_c26_skill_rows(list, p)
	var no := C26Contracts.free_refusal(c, p)
	list.footer = [C26Board.budget_text(c), _c26_note if _c26_note != "" else (no if no != "" else "HE WOULD SIGN: CHOOSE HOW LONG FOR")]
	for y in mini(C26Contracts.most_years(p), 3):
		list.top_buttons.append(["years:%d" % (y + 1), "SIGN HIM UNTIL %d" % (c.year + y + 1)])
	list.buttons = [["back", "BACK"]]
	list.chosen.connect(func(id: String):
		_c26_note = ""
		if id.begins_with("years:"):
			var r := C26Contracts.sign_free(c, _c26_sel, int(id.substr(6)))
			_c26_note = "%s SIGNS FOR YOU (SIGNING-ON FEE %s)" % [r.name, C26Market.money(int(r.fee))] if r.ok else String(r.error)
			if r.ok:
				_c26_sel = -1
				_c26_rows.erase("c26_free")
			c.save(C26Career.slot)
			_show("c26_free" if r.ok else "c26_freeplayer")
			return
		_c26_sel = -1
		_show("c26_free"))
	return list


## The club page, and where BACK on it goes.
func _c26_open_club(id: String, back: String) -> void:
	_c26_club_shown = id
	_c26_club_back = back
	_c26_typing = false
	_c26_note = ""
	_c26_rows.erase("c26_clubview")
	_show("c26_clubview")


var _c26_club_back := "c26_clubs"
var _c26_clubs_div := 0     # the clubs page: the division shown (-1 all), the leagues abroad after the career's own


## Clubs with `search` in their names: [[id, its division's or country's name]]. division: -1 all (abroad too, when searching).
func _c26_find_clubs(c: C26Career, search: String, division: int) -> Array:
	search = search.strip_edges().to_upper()
	var all: Array = c.season.s.divisions.map(func(d): return [String(d.name), d.teams])
	var own := all.size()
	all.append_array(C26Abroad.leagues(c).map(func(l): return [String(l.label), l.teams]))
	var out := []
	for i in all.size():
		if division >= 0 and i != division and search == "" or division < 0 and search == "" and i >= own:
			continue
		for id in all[i][1]:
			if search == "" or c.name_of(id).to_upper().contains(search):
				out.append([id, all[i][0]])
	return out


const _C26_POSITIONS := ["GOALKEEPER", "DEFENDER", "MIDFIELDER", "FORWARD"]


## A player's eight skills. Modern style: each a bar across its range in the career's players (C26Squads.RANGE), with no
## column titles, so the page's other lines stay as they are (owner, 13 Dec).
var _c26_until := 0       # the summer a new contract would run to (the original style's button)
func _c26_skill_rows(list, p: Dictionary) -> void:
	list.rows.append({"text": "SKILLS", "heading": true})
	var sk: Array = p.get("skills", [])
	var bars := _c26_cols(list, [{"title": "", "w": 1.0}, {"title": "", "w": 3.0}])
	for k in mini(sk.size(), _C26_SKILLS.size()):
		if bars:
			# Out of 200, in PLAYER STATISTICS' colours (the owner, 31 Dec: "pace bar looks odd": the scale began at 124, so 110 was a dot).
			var v := C26Market.skill(p, k)
			list.rows.append({"cells": [{"text": _C26_SKILLS[k], "dim": true}, {"bar": float(v) / TeamFile.SKILL_MAX, "text": str(v), "colour": ModernStyle.skill_colour(v)}]})
		else:
			list.rows.append({"text": "%s  %d" % [_C26_SKILLS[k], C26Market.skill(p, k)]})


func _c26_open_player(c: C26Career, club: String, index: int, back: String) -> void:
	_c26_release = ""
	_c26_view = {"club": club, "index": index, "back": back}
	_c26_typing = false
	_c26_note = ""
	var st := C26Market.stance(c, club, index)
	_c26_bid = int(st.asking)
	_c26_years = 0
	_c26_ask = 0
	_c26_term = ""
	_show("c26_player")


## What you'd ask the bidding club for: your choice, else his price if he's listed, else a fifth over their bid, at least what he's worth.
func _c26_counter_for(c: C26Career, offer: Dictionary) -> int:
	if offer.is_empty() or offer.has("loan"):
		return 0
	if _c26_counter > int(offer.fee):
		return _c26_counter
	var i := C26Deals._mine(c, String(offer.player))
	if i < 0:
		return 0
	var p: Dictionary = C26Market.squad(c, c.club).players[i]
	var l := C26Deals.listing(c, String(p.name))
	var want := int(l.price) if not l.is_empty() and int(l.price) > int(offer.fee) else maxi(C26Deals.worth(c, p), int(offer.fee * 1.2))
	return C26Deals._round(want)


## One player: his club, position, overall, value, skills, goals this season, injury, and what his
## club says. LOWER / HIGHER change the bid, OFFER makes it.
func _c26_player(c: C26Career) -> Control:
	var list = _c26_list()
	var club := String(_c26_view.get("club", ""))
	var sq := C26Market.squad(c, club)
	var players: Array = sq.get("players", [])
	var index := int(_c26_view.get("index", -1))
	var back := String(_c26_view.get("back", "c26_transfers"))
	if index < 0 or index >= players.size():
		_c26_note = ""
		return _c26_screen(back)
	var p: Dictionary = players[index]
	var mine := club == c.club
	var selling := mine and back != "c26_squad"   # from SQUAD: only to look at him (owner, 23 Dec)
	var st := C26Market.stance(c, club, index)
	list.title = String(p.name)
	var faces := PlayerFaces.who(p, C26Market.squad(c, club))
	if list is ModernList:
		list.who = faces
	list.rows.append({"text": "%s  ·  %s" % [c.name_of(club), ["GOALKEEPER", "DEFENDER", "MIDFIELDER", "FORWARD"][clampi(int(p.position), 0, 3)]], "heading": true})
	list.rows.append({"text": "OVERALL %d  ·  VALUE %s  ·  WAGE %s  ·  %s" % [PlayerRating.of_dict(p), C26Market.money(C26Market.value(p)),
		C26Market.wage_text(_c26_tiered(c, club, p)).to_upper(), "FIRST ELEVEN, SHIRT %d" % _c26_number(p, C26Market.squad(c, club)) if int(p.shirt) <= 11 else "SUBSTITUTE OR RESERVE"]})
	var country := Nations.nice(String(faces.nation)).to_upper() if String(faces.nation) != "" else ""
	if C26Ages.age(p) <= 0 and country != "":
		list.rows.append({"text": "FROM %s" % country})
	if C26Ages.age(p) > 0:
		list.rows.append({"text": ("FROM %s  ·  " % country if country != "" else "") + "AGE %s%d%s" % ["ABOUT " if p.get("age_guess", false) else "", C26Ages.age(p), "  ·  FROM THE YOUTH TEAM" if p.get("made_up", false) and not sq.get("made_up", false) else ""]})
	if mine and not selling and not C26Deals.watchers(c, String(p.name)).is_empty():   # from SQUAD too (owner, 24 Dec)
		list.rows.append({"text": C26Deals.watch_text(c, String(p.name)), "mine": true})
	_c26_skill_rows(list, p)   # first, so all are in sight (20 Dec; they were under his seasons and moves)
	list.rows.append({"text": "THIS SEASON", "heading": true})
	if C26Contracts.has(c) and not C26Moves.on_loan(p):
		var gone := C26Contracts.ending(c, p)
		list.rows.append({"text": C26Contracts.text(c, p) + ("" if not mine or not C26Contracts.contract_refusal(c, p, int(p.get("until", c.year)) + 1) == ""
			else "  ·  FOR A NEW ONE HE WANTS %d%% MORE THAN THE USUAL WAGE" % roundi(C26Contracts.rise(c, p) * 100.0)), "mine": gone})
		if mine and (C26Contracts.thinking(c, p) or C26Contracts.said_no(c, p)):
			list.rows.append({"text": C26Contracts.contract_refusal(c, p, int(p.until) + 1), "mine": true})
	var goals := 0
	for comp in c.season.s.get("scorers", {}):
		goals += int(c.season.s.scorers[comp].get("%s|%s" % [club, p.name], 0))
	var out := c.injured_for(club, String(p.name))
	var ban := c.suspended_for(club, String(p.name))
	var fig := C26Stats.club_players(c, club).filter(func(x): return x.name == String(p.name))
	if not fig.is_empty():
		list.rows.append({"text": "MATCHES %d  ·  AVERAGE RATING %s  ·  ASSISTS %d  ·  TACKLES WON %d%s" % [fig[0].apps, C26Stats.avg_text(fig[0].avg), fig[0].assists, fig[0].won,
			("  ·  MAN OF THE MATCH %d" % fig[0].motm) if fig[0].motm > 0 else ""], "mine": true})
	list.rows.append({"text": "GOALS THIS SEASON %d%s%s%s" % [goals, ("  ·  OWN GOALS %d" % int(fig[0].own)) if not fig.is_empty() and int(fig[0].own) > 0 else "", ("  ·  INJURED, OUT FOR %d MATCH%s" % [out, "" if out == 1 else "ES"]) if out > 0 else "",
		("  ·  SUSPENDED FOR %d MATCH%s" % [ban, "" if ban == 1 else "ES"]) if ban > 0 else ""]})
	if C26Winter.away(c, club).has(String(p.name)):
		list.rows.append({"text": "AWAY AT THE AFRICAN FINALS WITH %s" % String(C26Winter.away(c, club)[String(p.name)]).to_upper(), "mine": true})
	if C26Moves.on_loan(p):
		list.rows.append({"text": "ON LOAN FROM %s %s" % [c.name_of(String(p.loan.from)), "UNTIL JANUARY" if String(p.loan.until) == "jan" else "UNTIL THE END OF THE SEASON"], "mine": true})
	if mine and c.unhappy.has(String(p.name)):
		list.rows.append({"text": "UNHAPPY: HE %s" % String(c.unhappy[p.name]), "mine": true})
	var on_list := C26Deals.listing(c, String(p.name)) if mine else {}
	var young := mine and C26Youth.is_youth(p)
	if young:
		list.rows.append({"text": "WITH YOU FROM THE UNDER 21s UNTIL THE SEASON ENDS, OR FOR GOOD IF YOU KEEP HIM", "mine": true})
	if selling and not young and C26Deals.on() and not C26Moves.on_loan(p):
		list.rows.append({"text": "SELLING", "heading": true})
		list.rows.append({"text": C26Deals.watch_text(c, String(p.name)), "mine": not C26Deals.watchers(c, String(p.name)).is_empty()})
		if C26Deals.is_kept(c, String(p.name)):
			list.rows.append({"text": "LET CLUBS BID, OR PUT HIM ON A LIST, TO CHANGE THAT  ·  %s" % C26Deals.worth_text(c, p)})
		elif on_list.is_empty():
			var ask := _c26_ask if _c26_ask > 0 else C26Deals.first_price(p, c)
			list.rows.append({"text": "NOT ON THE TRANSFER OR LOAN LIST  ·  %s  ·  WE'D ASK %s" % [C26Deals.worth_text(c, p), C26Market.money(C26Deals.first_price(p, c))]})
			list.rows.append({"text": "YOUR PRICE IF YOU LIST HIM: %s  ·  %s" % [C26Market.money(ask), C26Deals.appeal_text(c, p, ask)], "mine": true})
			list.rows.append({"text": "A LOAN %s: CLUBS SAY WHAT THEY'D PAY OF HIS WAGES (%s A WEEK)" % [C26Deals.until_text(_c26_term), C26Market.money(C26Market.wage(p))]})
		elif bool(on_list.get("loan", false)):
			list.rows.append({"text": "ON THE LOAN LIST %s: CLUBS WHO'D PLAY HIM MAY ASK FOR HIM IN THE WINDOW, SAYING WHAT THEY'D PAY OF HIS WAGES" % C26Deals.until_text(String(on_list.get("until", ""))), "mine": true})
		else:
			list.rows.append({"text": "ON THE TRANSFER LIST: ASKING %s  ·  %s  ·  %s" % [C26Market.money(int(on_list.price)), C26Deals.worth_text(c, p),
				C26Deals.appeal_text(c, p, int(on_list.price))], "mine": true})
	var said := C26Deals.reply(c, String(p.name), club) if not mine else {}
	var sent := C26Deals.waiting(c, String(p.name)) if not mine else {}
	var asked := not mine and C26Approach.waiting(c, club, String(p.name))
	if asked:
		list.rows.append({"text": "YOU'VE ASKED %s ABOUT HIM: THEY'LL ANSWER IN A FEW DAYS" % c.name_of(club), "mine": true})
	if not sent.is_empty():
		list.rows.append({"text": "YOUR BID OF %s IS WITH %s: THEY'LL ANSWER AFTER TODAY'S MATCHES" % [C26Market.money(int(sent.fee)), c.name_of(club)], "mine": true})
	elif not said.is_empty():
		list.rows.append({"text": String(said.text), "mine": true})
	if not mine and C26Moves.wants_to_leave(c, club, p):
		list.rows.append({"text": "HE WANTS TO LEAVE %s" % c.name_of(club), "mine": true})
	if not mine and not C26Moves.on_loan(p):
		list.rows.append({"text": C26Moves.interest(c, club, p), "mine": C26Moves.keen(c, club, p)})
	if C26Moves.watched(c, String(p.name)):
		list.rows.append({"text": "ON YOUR WISH LIST"})
	list.rows.append_array(C26Stats.player_rows(c, club, String(p.name)))   # v2: his seasons and moves (13 Dec)
	if not mine:
		list.rows.append({"text": "THE CLUB", "heading": true})
		if st.for_sale:
			list.rows.append({"text": "ASKING %s%s" % [C26Market.money(int(st.asking)), " (A KEY PLAYER)" if st.star else ""]})
			if C26Contracts.has(c):   # 20 Dec: a man of 35 signs to the summer only, which nobody told you; you choose the length
				var wish := C26Contracts.wish(c, p, c.club)
				var n := _c26_years if _c26_years > 0 else wish
				var no := C26Contracts.term_refusal(c, p, c.club, n)
				list.rows.append({"text": "HIS AGENT ASKS FOR A %d-YEAR CONTRACT, TO %d, AT %s A WEEK%s" % [wish, c.year + wish, C26Market.money(C26Contracts.term_wage(c, p, c.club, wish)), "  ·  HE CAN BE GIVEN %d AT MOST" % C26Contracts.most_years(p) if C26Contracts.most_years(p) < 5 else ""], "mine": c.year + wish <= c.year + 1})
				list.rows.append({"text": "YOUR OFFER: %d YEAR%s, TO %d, AT %s A WEEK%s" % [n, "" if n == 1 else "S", c.year + n, C26Market.money(C26Contracts.term_wage(c, p, c.club, n)),
					("  ·  " + no) if no != "" else ("  (+%d%%)" % roundi((C26Contracts.term_pay(c, p, c.club, n) - 1.0) * 100.0) if C26Contracts.term_pay(c, p, c.club, n) > 1.0 else "")], "mine": no != ""})
		else:
			list.rows.append({"text": "NOT FOR SALE: " + String(st.reason)})
		var no_loan := C26Moves.loan_refusal(c, club, index)
		list.rows.append({"text": ("LOAN: %s TO JANUARY, %s TO THE END OF THE SEASON" % [C26Market.money(C26Moves.loan_fee(p, "jan")), C26Market.money(C26Moves.loan_fee(p, "end"))])
			if no_loan == "" else "NO LOAN: " + no_loan})
	list.footer = ["%s  ·  YOUR BID %s%s" % [C26Board.budget_text(c), C26Market.money(_c26_bid), "  ·  %d-YEAR CONTRACT" % (_c26_years if _c26_years > 0 else C26Contracts.wish(c, p, c.club)) if C26Contracts.has(c) else ""] if not mine and st.for_sale
		else "BUDGET %s  ·  %s" % [C26Market.money(c.budget), C26Market.window_text(c)],
		_c26_note if _c26_note != "" else (String(sent.get("text", "YOUR BID IS WITH THEM: THEY'LL ANSWER AFTER TODAY'S MATCHES")) if not sent.is_empty()
			else (String(said.text) if not said.is_empty() else ("LOWER OR RAISE YOUR BID, THEN OFFER" if not mine and st.for_sale
			else ("ASKING %s FOR HIM (WORTH %s): %s" % [C26Market.money(int(on_list.price)), C26Market.money(C26Deals.worth(c, p)), C26Deals.appeal_text(c, p, int(on_list.price))] if not on_list.is_empty() and not bool(on_list.get("loan", false))
			else ("ON THE LOAN LIST %s" % C26Deals.until_text(String(on_list.get("until", ""))) if not on_list.is_empty() else ("WORTH %s  ·  YOUR PRICE %s: %s  ·  THEN TRANSFER LIST" % [C26Market.money(C26Deals.worth(c, p)),
				C26Market.money(_c26_ask if _c26_ask > 0 else C26Deals.first_price(p, c)), C26Deals.appeal_text(c, p, _c26_ask if _c26_ask > 0 else C26Deals.first_price(p, c))] if selling and C26Deals.on() and not C26Moves.on_loan(p) else ("TO SELL HIM OR LOAN HIM OUT: TRANSFERS, YOUR SQUAD" if mine and not selling else "")))))))]
	if not mine and st.for_sale:
		list.top_buttons = [["lower", "LOWER BID"], ["higher", "RAISE BID"]]
		if C26Contracts.has(c):
			list.top_buttons.append_array([["shorter", "FEWER YEARS"], ["longer", "MORE YEARS"]])
		list.buttons = [["offer", "OFFER"], ["club", "HIS CLUB"], ["back", "BACK"]]
	else:
		list.buttons = [["club", "HIS CLUB"], ["back", "BACK"]]
	if not mine and st.for_sale and int(said.get("wanted", 0)) > 0 and sent.is_empty():
		list.buttons.insert(1, ["their_price", "PAY %s" % C26Market.money(int(said.wanted))])
	var ends := []   # the summers a new contract could run to
	if young:
		list.top_buttons = [["youth_keep", "KEEP IN THE SQUAD"], ["youth_back", "BACK TO THE UNDER 21s"]]
	if selling and not young and C26Deals.on() and not C26Moves.on_loan(p):
		if not bool(on_list.get("loan", false)):
			list.top_buttons.append_array([["price_down", "LOWER PRICE"], ["price_up", "RAISE PRICE"]])
		list.top_buttons.append(["list_sale", "TAKE OFF THE LIST" if not on_list.is_empty() and not bool(on_list.get("loan", false)) else "TRANSFER LIST"])
		if on_list.is_empty() or bool(on_list.get("loan", false)):
			list.top_buttons.append(["loan_term", "LOAN: " + {"": "EITHER", "jan": "TO JANUARY", "end": "TO MAY"}[String(on_list.get("until", _c26_term))]])
		list.top_buttons.append(["keep", "LET CLUBS BID" if C26Deals.is_kept(c, String(p.name)) else "NOT FOR SALE"])
		list.top_buttons.append(["list_loan", "OFF THE LOAN LIST" if bool(on_list.get("loan", false)) else "LOAN LIST"])
	if selling and not young and C26Contracts.has(c) and not C26Moves.on_loan(p):
		# One choice of how long (the owner, 31 Dec: a button for each year was too small to read, "maybe a dropdown is better").
		ends = range(maxi(int(p.get("until", c.year)) + 1, c.year + 2), c.year + 1 + C26Contracts.most_years(p) + 1).filter(func(y): return y - c.year <= 5 and C26Contracts.contract_refusal(c, p, y) == "")
		if not ends.is_empty():
			_c26_until = clampi(_c26_until, ends[0], ends[-1])
			if list is ModernList:
				list.top_buttons.append(["contract", "NEW CONTRACT"])
				list.drops["contract"] = {"options": ["NEW CONTRACT"] + ends.map(func(y): return "OFFER HIM %d YEARS, TO %d" % [y - c.year, y]), "current": 0}
			else:
				list.top_buttons.append_array([["until", "TO %d" % _c26_until], ["sign", "CONTRACT"]])
		list.buttons.insert(0, ["release", "YES, LET HIM GO" if _c26_release == String(p.name) else "RELEASE HIM"])
	# v2 (13 Dec): loans and the wish list.
	if not mine and C26Moves.loan_refusal(c, club, index) == "":
		if C26Market.window_of(int(c.season.s.day)) == 0:
			list.top_buttons.append(["loan_jan", "LOAN TO JAN"])
		list.top_buttons.append(["loan_end", "LOAN TO MAY"])
	if not mine:
		if C26Approach.refusal(c, club, index) == "":
			list.buttons.insert(list.buttons.size() - 1, ["ask", "ASK HIS CLUB"])
		list.buttons.insert(list.buttons.size() - 1, ["watch", "UNWATCH" if C26Moves.watched(c, String(p.name)) else "WATCH"])
	list.buttons.insert(list.buttons.size() - 1, ["seasons", "HISTORY"])
	if mine and not selling:   # a second press can't sign or sell anyone: contracts are under CONTRACTS
		list.buttons = [["seasons", "HISTORY"], ["back", "BACK"]]
	var step := maxi(int(int(st.asking) / 20000) * 1000, 10000 if int(st.asking) >= 100000 else 1000)
	list.chosen.connect(func(id: String):
		if id == "youth_keep" or id == "youth_back":
			_c26_note = String((C26Youth.keep(c, index) if id == "youth_keep" else C26Youth.send_back(c, index)).text)
			c.save(C26Career.slot)
			if id == "youth_back":
				_c26_sel = -1
			_show("c26_player" if id == "youth_keep" else back)
			return
		if id == "seasons":
			_c26_seasons_of = [club, String(p.name)]
			_c26_seasons_back = "c26_player"
			_show("c26_seasons")
			return
		if id == "until":   # the original style's: a button that goes round the years
			_c26_until = ends[(ends.find(_c26_until) + 1) % ends.size()]
			_show("c26_player")
			return
		if id == "sign" or (id.begins_with("contract:") and int(id.get_slice(":", 1)) > 0):
			var r := C26Contracts.offer(c, index, _c26_until if id == "sign" else int(ends[int(id.get_slice(":", 1)) - 1]))
			_c26_note = String(r.text if r.ok else r.error)
			c.save(C26Career.slot)
			_show("c26_player")
			return
		if id == "release":
			if _c26_release != String(p.name):
				_c26_release = String(p.name)
				_c26_note = "PAYING HIM OFF COSTS %s: CHOOSE AGAIN IF YOU'RE SURE" % C26Market.money(C26Contracts.release_cost(c, p))
				_show("c26_player")
				return
			_c26_release = ""
			var r := C26Contracts.release(c, index)
			_c26_note = "%s HAS LEFT (%s)" % [r.name, C26Market.money(int(r.cost))] if r.ok else String(r.error)
			c.save(C26Career.slot)
			_show(back if r.ok else "c26_player")
			return
		_c26_release = ""
		match id:
			"lower":
				_c26_bid = maxi(_c26_bid - step, step)
				_c26_note = ""
			"higher":
				_c26_bid = mini(_c26_bid + step, maxi(c.budget, step))
				_c26_note = ""
			"shorter", "longer":
				var n := (_c26_years if _c26_years > 0 else C26Contracts.wish(c, p, c.club)) + (1 if id == "longer" else -1)
				_c26_years = clampi(n, 1, C26Contracts.most_years(p))
				_c26_note = ""
			"price_down", "price_up":
				if on_list.is_empty():
					_c26_ask = C26Deals.stepped(c, p, _c26_ask if _c26_ask > 0 else C26Deals.first_price(p, c), id == "price_up")
				else:
					C26Deals.change_price(c, String(p.name), id == "price_up")
					c.save(C26Career.slot)
				_c26_note = ""
			"loan_term":
				if bool(on_list.get("loan", false)):
					on_list.until = C26Deals.next_term(c, String(on_list.get("until", "")))
					c.save(C26Career.slot)
				else:
					_c26_term = C26Deals.next_term(c, _c26_term)
				_c26_note = ""
			"list_sale", "list_loan":
				_c26_note = String(C26Deals.toggle_list(c, index, id == "list_loan", _c26_ask if _c26_ask > 0 else -1, _c26_term).text)
				c.save(C26Career.slot)
			"keep":
				_c26_note = String(C26Deals.keep(c, String(p.name)).text)
				c.save(C26Career.slot)
			"their_price":
				var r := C26Deals.pay_their_price(c, String(p.name), club)
				_c26_note = String(r.text)
				c.save(C26Career.slot)
				if r.ok:
					_show(back if back != "c26_clubview" else "c26_transfers")
					return
			"offer" when C26Deals.on():
				var r := C26Deals.send(c, club, index, _c26_bid, _c26_years if _c26_years > 0 else -1)
				_c26_note = String(r.text)
				c.save(C26Career.slot)
				if r.get("done", false):
					_show(back if back != "c26_clubview" else "c26_transfers")
					return
			"offer":
				var r := C26Market.bid(c, club, index, _c26_bid, _c26_years if _c26_years > 0 else -1)
				if r.ok:
					_c26_note = "%s SIGNED FROM %s FOR %s" % [r.name, c.name_of(club), C26Market.money(r.fee)]
					c.save(C26Career.slot)
					_show(back if back != "c26_clubview" else "c26_transfers")
					return
				_c26_note = String(r.error)
			"club":
				_c26_open_club(club, back if back != "c26_clubview" else _c26_club_back)
				return
			"loan_jan", "loan_end":
				var r := C26Moves.loan_in(c, club, index, "jan" if id == "loan_jan" else "end")
				if r.ok:
					_c26_note = "%s JOINS ON LOAN FROM %s (%s)" % [r.name, c.name_of(club), C26Market.money(r.fee)]
					c.save(C26Career.slot)
					_show(back if back != "c26_clubview" else "c26_transfers")
					return
				_c26_note = String(r.error)
			"ask":   # would they talk about him? (owner, 23 Dec)
				_c26_note = String(C26Approach.send(c, club, index).text)
				c.save(C26Career.slot)
			"watch":
				var on := C26Moves.toggle_watch(c, String(p.name))
				_c26_note = "%s %s YOUR WISH LIST" % [p.name, "ADDED TO" if on else "TAKEN OFF"]
				c.save(C26Career.slot)
			_:
				_c26_note = ""
				_show(back)
				return
		_show("c26_player"))
	return list


## The clubs, a division or a league abroad at a time (SEARCH looks through them all), and what their squads are worth. Not their
## budgets (owner, 22 Dec: "we wouldn't know what another teams budget is").
func _c26_clubs(c: C26Career) -> Control:
	var list = _c26_list()
	var names: Array = c.season.s.divisions.map(func(d): return String(d.name)) + C26Abroad.leagues(c).map(func(l): return String(l.label).to_upper())
	if _c26_clubs_div >= names.size():
		_c26_clubs_div = 0
	list.title = "CLUBS: %s" % ("ALL" if _c26_search.strip_edges() != "" or _c26_clubs_div < 0 else String(names[_c26_clubs_div]).to_upper())
	var ids := _c26_find_clubs(c, _c26_search, _c26_clubs_div)
	var cols := _c26_cols(list, [{"title": "CLUB", "w": 3.0}, {"title": "DIVISION", "w": 2.2}, {"title": "SQUAD VALUE", "px": 150, "align": 2}])
	for e in ids:
		var sq := C26Market.squad(c, e[0])
		if cols:
			list.rows.append({"cells": [{"text": c.name_of(e[0]), "icon": _c26_shirt(sq), "bold": true}, {"text": String(e[1]), "dim": true},
				C26Market.money(C26Market.squad_value(sq))], "mine": e[0] == c.club})
			continue
		list.rows.append({"text": "%s  ·  %s  ·  SQUAD %s" % [c.name_of(e[0]), e[1].to_upper(),
			C26Market.money(C26Market.squad_value(sq))], "mine": e[0] == c.club})
	if ids.is_empty():
		list.rows.append({"text": "NO CLUB FOUND"})
	list.selectable = true
	list.footer = ["YOUR BUDGET %s" % C26Market.money(c.budget), "CHOOSE A CLUB TO SEE ITS PLAYERS"]
	list.top_buttons = [["division", "DIVISION: " + ("ALL" if _c26_clubs_div < 0 else str(_c26_clubs_div + 1))], ["search", _c26_search_label().replace("A NAME", "A CLUB")]]
	if list is ModernList:
		list.drops["division"] = {"options": ["ALL DIVISIONS"] + names, "current": _c26_clubs_div + 1}
	list.buttons = [["players", "PLAYERS"], ["exit", "EXIT"]]
	_c26_searching(list, "c26_clubs")
	_c26_at_row(list, "c26_clubs")
	list.row_chosen.connect(func(r: int):
		if r < ids.size():
			_c26_rows["c26_clubs"] = r
			_c26_open_club(ids[r][0], "c26_clubs"))
	list.chosen.connect(func(id: String):
		_c26_rows.erase("c26_clubs")
		if id.begins_with("division"):
			_c26_clubs_div = int(id.get_slice(":", 1)) - 1 if id.contains(":") else (_c26_clubs_div + 1 if _c26_clubs_div + 1 < names.size() else -1)
			_c26_search = ""
			_show("c26_clubs")
			return
		match id:
			"search":
				_c26_typing = not _c26_typing
				_show("c26_clubs")
			"players":
				_c26_typing = false
				_c26_search = ""
				_show("c26_transfers")
			_:
				_show("c26")
		pass)
	return list


## One club: squad value (your own: the budget too), and its squad (first eleven first); choose a player to see him.
func _c26_clubview(c: C26Career) -> Control:
	var list = _c26_list()
	var id := _c26_club_shown
	var sq := C26Market.squad(c, id)
	if id != c.club and not sq.is_empty():
		sq = C26Market.best_eleven(sq, {})   # as they line up
	var players: Array = sq.get("players", [])
	_c26_shown = sq
	var order := range(players.size())
	order.sort_custom(func(a, b): return _c26_number(players[a], sq) < _c26_number(players[b], sq))
	list.title = c.name_of(id)
	_c26_cols(list, _C26_PLAYER_COLS + [{"title": "AGE", "px": 56, "align": 1}, {"title": "ASKING", "px": 130, "align": 2}, {"title": "STATUS", "w": 1.4}])
	var map := [-1]
	var cup_men := C26Winter.away(c, id)
	list.rows.append({"text": ("BUDGET %s  ·  " % C26Market.money(c.budget) if id == c.club else "") + "SQUAD VALUE %s" % C26Market.money(C26Market.squad_value(sq)), "heading": true})
	for i in order:
		var out := c.injured_for(id, String(players[i].name))
		var ban := c.suspended_for(id, String(players[i].name))
		var tags_c := (("  INJURED %d" % out) if out > 0 else "") + (("  SUSPENDED %d" % ban) if ban > 0 else "") + ("  AFRICAN FINALS" if cup_men.has(String(players[i].name)) else "")
		var st := C26Market.stance(c, id, i) if id != c.club else {}
		var price := "" if st.is_empty() else (C26Market.money(int(st.asking)) if st.for_sale else "NOT FOR SALE")
		list.rows.append({"who": PlayerFaces.who(players[i], _c26_shown), "text": _c26_player_line(players[i], ("  " + price if price != "" else "") + tags_c),
			"cells": _c26_player_cells(players[i], [{"text": str(C26Ages.age(players[i])) if C26Ages.age(players[i]) > 0 else "", "dim": true}, {"text": price, "dim": not st.get("for_sale", false)}, {"text": tags_c.strip_edges().replace("  ", ", "), "colour": Color8(0xe0, 0x6f, 0x5f)}])})
		map.append(i)
	if players.is_empty():
		list.rows.append({"text": "NO SQUAD IMPORTED FOR THIS CLUB"})
	list.selectable = true
	list.footer = ["YOUR BUDGET %s  ·  %s" % [C26Market.money(c.budget), C26Market.window_text(c)], "CHOOSE A PLAYER TO SEE ALL HIS SKILLS AND MAKE A BID"]
	list.buttons = [["back", "BACK"], ["clubs", "CLUBS"], ["players", "ALL PLAYERS"], ["season", "SEASON"], ["finances", "FINANCES"], ["ground", "STADIUM"], ["exit", "EXIT"]]
	_c26_at_row(list, "c26_clubview")
	list.row_chosen.connect(func(r: int):
		if r < map.size() and int(map[r]) >= 0:
			_c26_rows["c26_clubview"] = r
			_c26_open_player(c, id, int(map[r]), "c26_clubview"))
	list.chosen.connect(func(b: String):
		match b:
			"back":
				_show(_c26_club_back)
			"clubs":
				_show("c26_clubs")
			"players":
				_show("c26_transfers")
			"season":
				_c26_club_stats_of = id
				_c26_club_stats_season = 0
				_c26_club_stats_back = "c26_clubview"
				_show("c26_club_season")
			"finances":
				_c26_open_finances(id, "c26_clubview")
			"ground":
				_c26_ground_id = id
				_show("c26_stadium" if id == c.club else "c26_ground")
			_:
				_show("c26")
		pass)
	return list


## Top scorers in each league and cup this season (OTHER COMPETITION).
## This season's transfers, the latest first (C26Market: the player's and the computer clubs').
## v2 (owner, 13 Dec): "a player wish list so you can track players you want": each watched
## player wherever he is now, with his club's terms and whether he wants to leave.
func _c26_wishlist(c: C26Career) -> Control:
	var list = _c26_list()
	list.title = "WISH LIST"
	var found := []
	for name in c.wishlist:
		var at := C26Moves.find(c, String(name))
		if at.is_empty():
			list.rows.append({"text": "%s  ·  %s" % [name, "WITHOUT A CLUB: SEE FREE PLAYERS" if C26Contracts.find(c, String(name)) >= 0 else "NOT AT ANY CLUB IN THE LEAGUES NOW"]})
			found.append({})
			continue
		var p: Dictionary = C26Market.squad(c, at.club).players[at.index]
		var st := C26Market.stance(c, at.club, int(at.index))
		var note := ("ASKING %s" % C26Market.money(int(st.asking))) if st.for_sale else "NOT FOR SALE"
		if at.club == c.club:
			note = "AT YOUR CLUB"
		elif C26Moves.wants_to_leave(c, at.club, p):
			note += ", WANTS TO LEAVE"
		if C26Approach.waiting(c, String(at.club), String(p.name)):
			note = "ASKED: NO ANSWER YET"
		elif int(C26Approach.answer(c, String(at.club), String(p.name)).get("wanted", 0)) > 0:
			note = "THEY'LL TALK: %s" % C26Market.money(int(C26Approach.answer(c, String(at.club), String(p.name)).wanted))
		_c26_shown = C26Market.squad(c, String(at.club))
		list.rows.append({"text": _c26_player_line(p, "  %s  %s" % [c.name_of(at.club), note]), "mine": at.club == c.club, "who": PlayerFaces.who(p, _c26_shown),
			"cells": [{"pos": _C26_POS[clampi(int(p.position), 0, 3)]}, {"text": String(p.name), "mark": _c26_armband(p), "bold": true, "who": PlayerFaces.who(p, _c26_shown)}, {"rating": PlayerRating.of_dict(p)},
				{"icon": _c26_shirt(C26Market.squad(c, at.club)), "text": c.club_name(String(at.club)), "dim": true},
				{"text": note, "colour": ModernStyle.ACCENT if st.for_sale and at.club != c.club else ModernStyle.DIM}]})
		found.append(at)
	if c.wishlist.is_empty():
		list.rows.append({"text": "NOBODY YET: CHOOSE WATCH ON A PLAYER'S PAGE"})
	list.selectable = not c.wishlist.is_empty()
	list.footer = ["BUDGET %s  ·  %s" % [C26Market.money(c.budget), C26Market.window_text(c)]]
	list.buttons = [["back", "TRANSFERS"], ["exit", "EXIT"]]
	list.row_chosen.connect(func(r: int):
		if r < found.size() and not (found[r] as Dictionary).is_empty():
			_c26_open_player(c, found[r].club, int(found[r].index), "c26_wishlist"))
	list.chosen.connect(func(id: String):
		_show("c26_transfers" if id == "back" else "c26"))
	return list


## The news of every division and league (C26News; the owner, 1 Jan 2027), all together or one at a time, from the career page's
## NEWS panel; and the same choice on DEALS. -1: all.
var _c26_news_of := -1
var _c26_deals_of := -1
var _c26_deals_back := "c26_transfers"
func _c26_news(c: C26Career) -> Control:
	var list = _c26_list()
	var leagues := C26News.leagues(c)
	_c26_news_of = clampi(_c26_news_of, -1, leagues.size() - 1)
	list.title = "NEWS: %s" % ("ALL DIVISIONS" if _c26_news_of < 0 else String(leagues[_c26_news_of].name).to_upper())
	list.rows = C26News.rows(c, {} if _c26_news_of < 0 else leagues[_c26_news_of])
	_c26_league_choice(list, leagues, _c26_news_of)
	list.buttons = [["deals", "DEALS"], ["exit", "EXIT"]]
	list.chosen.connect(func(id: String):
		if id.begins_with("league"):
			_c26_news_of = _c26_league_chosen(id, _c26_news_of, leagues.size())
			_show("c26_news")
		elif id == "deals":
			_c26_deals_of = _c26_news_of
			_c26_deals_back = "c26_news"
			_show("c26_deals")
		else:
			_show("c26"))
	return list


## The choice of league: a drop-down, or in the original style a button that goes on to the next.
func _c26_league_choice(list, leagues: Array, at: int) -> void:
	list.top_buttons = [["league", "OTHER DIVISION"]]
	if list is ModernList:
		list.drops["league"] = {"options": ["ALL DIVISIONS"] + leagues.map(func(l): return String(l.name)), "current": at + 1}
	else:
		list.start_button = "league"


func _c26_league_chosen(id: String, at: int, n: int) -> int:
	return int(id.get_slice(":", 1)) - 1 if id.contains(":") else (at + 2) % (n + 1) - 1


func _c26_deals(c: C26Career) -> Control:
	var list = _c26_list()
	list.title = "DEALS %s" % c.season.s.label
	var leagues := C26News.leagues(c)
	_c26_deals_of = clampi(_c26_deals_of, -1, leagues.size() - 1)
	if _c26_deals_of >= 0:
		list.title += ": " + String(leagues[_c26_deals_of].name).to_upper()
	var deals := C26News.deals(c, null if _c26_deals_of < 0 else leagues[_c26_deals_of].teams)
	var cols := _c26_cols(list, [{"title": "DATE", "px": 120}, {"title": "PLAYER", "w": 2.4}, {"title": "FROM", "w": 2.2},
		{"title": "TO", "w": 2.2}, {"title": "FEE", "px": 140, "align": 2}])
	for t in deals:
		if cols:
			var fee := int(t.get("fee", 0))
			list.rows.append({"cells": [{"text": C26Calendar.text(c.season.s, int(t.day)), "dim": true}, {"text": String(t.get("player", "")), "bold": true},
				{"text": c.name_of(String(t.from)), "icon": _c26_shirt(C26Market.squad(c, String(t.from)))},
				{"text": c.name_of(String(t.to)), "icon": _c26_shirt(C26Market.squad(c, String(t.to)))},
				{"text": ("LOAN %s " % String(t.loan) if t.has("loan") else "") + (C26Market.money(fee) if fee > 0 else "FREE")}],
				"mine": t.from == c.club or t.to == c.club})
			continue
		list.rows.append({"text": "%s  %s" % [C26Calendar.text(c.season.s, int(t.day)), C26View.deal_line(c, t)], "mine": t.from == c.club or t.to == c.club})
	if deals.is_empty():
		list.rows.append({"text": "NO DEALS YET THIS SEASON"})
	list.footer = [C26Market.window_text(c)]
	_c26_league_choice(list, leagues, _c26_deals_of)
	list.buttons = [["back", {"c26_news": "NEWS", "c26_stats": "STATS"}.get(_c26_deals_back, "TRANSFERS")], ["exit", "EXIT"]]
	list.chosen.connect(func(id: String):
		if id.begins_with("league"):
			_c26_deals_of = _c26_league_chosen(id, _c26_deals_of, leagues.size())
			_show("c26_deals")
			return
		_show(_c26_deals_back if id == "back" else "c26"))
	return list


## v2 (owner, 13 Dec): the career's stats (C26Stats): who's in form (best average match
## rating), the monthly and season awards, records, and your record as manager.
func _c26_stats(c: C26Career) -> Control:
	var list = _c26_list()
	var s := c.season.s
	_c26_stats_view = posmod(_c26_stats_view, _C26_STATS_VIEWS.size())
	var view: String = _C26_STATS_VIEWS[_c26_stats_view]
	var div_names: Array = _c26_table_names(s) if view != "MONTHLY AWARDS" else s.divisions.map(func(x): return String(x.name))   # the leagues abroad too (owner, 23 Dec)
	_c26_stats_div = posmod(_c26_stats_div, div_names.size())
	var far: int = _c26_stats_div - s.divisions.size()   # 0 and up: a league abroad
	if far >= 0:
		C26Stats.abroad(c, far, 99)
	var played: Dictionary = s.divisions[_c26_stats_div] if far < 0 else s.abroad[far]
	var dname := String(played.name) if far < 0 else String(div_names[_c26_stats_div])
	var by_div := view in ["IN FORM", "BEST THIS SEASON", "MONTHLY AWARDS"]
	list.title = "%s%s" % [view, (": " + dname.to_upper()) if by_div else ""]
	var by_pos := view in ["YOUR PLAYERS", "IN FORM", "BEST THIS SEASON"]
	var picks := []   # row -> [club, name], for the player's page
	var cols := by_pos and _c26_cols(list, [{"title": "", "px": 40, "align": 1}, {"title": "", "px": 40, "align": 1}, {"title": "PLAYER", "w": 2.4}]
		+ ([] if view == "YOUR PLAYERS" else [{"title": "CLUB", "w": 2.2}]) + [{"title": "AVERAGE", "px": 84, "align": 1},
		{"title": "LAST %d" % C26Stats.RECENT, "px": 70, "align": 1}, {"title": "MATCHES", "px": 78, "align": 1}, {"title": "GOALS", "px": 60, "align": 1},
		{"title": "ASSISTS", "px": 72, "align": 1}, {"title": "TACKLES", "px": 76, "align": 1}] + ([{"title": "PASSES", "px": 70, "align": 1}, {"title": "CLEAN SHEETS", "px": 116, "align": 1}, {"title": "OWN GOALS", "px": 96, "align": 1}] if view == "YOUR PLAYERS" else []) + [{"title": "MOTM", "px": 60, "align": 1}])
	match view:
		"YOUR PLAYERS":   # the owner, 21 Dec: "you should be able to see players average ratings too so you can see who are the best and worst"
			list.title = "%s PLAYERS" % c.name_of(c.club)
			var mine := C26Stats.club_players(c, c.club).filter(func(x): return _c26_stats_pos == 0 or int(x.pos) == _c26_stats_pos - 1)
			# Two good afternoons aren't the best average of the season: those who have played little come after.
			var most: int = mine.map(func(x): return int(x.apps)).max() if not mine.is_empty() else 0
			var few := mine.filter(func(x): return int(x.apps) * 5 < most)
			_c26_rated_rows(c, list, cols, mine.filter(func(x): return not few.has(x)), picks, true)
			if not few.is_empty():
				list.rows.append({"text": "PLAYED ONLY A FEW MATCHES", "heading": true})
				picks.append(["", ""])
				_c26_rated_rows(c, list, cols, few, picks, true)
			if mine.is_empty():
				list.rows.append({"text": "NO MATCHES YET"})
		"YOUR SEASON AND GRAPH":
			_c26_club_season_rows(c, list, c.club)
			list.title = "%s SEASON" % c.name_of(c.club)
		"BALLON D'OR":
			var years := C26Ballon.shown(c)
			var bcols := _c26_cols(list, [{"title": "", "px": 44, "align": 1}, {"title": "PLAYER", "w": 1.3}, {"title": "CLUB", "w": 1.3}, {"title": "AVERAGE", "px": 84, "align": 1},
				{"title": "GOALS", "px": 60, "align": 1}, {"title": "ASSISTS", "px": 72, "align": 1}, {"title": "", "w": 2.4}])
			for i in range(years.size() - 1, -1, -1):
				list.rows.append({"text": "BALLON D'OR %d: SEASON %s" % [int(years[i].year), years[i].season], "heading": true})
				for k in years[i].list.size():
					var x: Dictionary = years[i].list[k]
					if bcols:
						list.rows.append({"cells": [{"text": str(k + 1), "dim": true}, {"text": String(x.name), "bold": k == 0, "colour": ModernCareerHub.GOLD if k == 0 else ModernStyle.TEXT}, {"text": c.name_of(String(x.club)), "icon": _c26_shirt(C26Market.squad(c, String(x.club)))},
							_c26_avg_cell(int(x.avg)), str(int(x.goals)), str(int(x.assists)), {"text": ", ".join(x.why), "dim": true}], "mine": String(x.club) == c.club})
					else:
						list.rows.append({"text": "%d  %s  %s  AVERAGE %s, %d GOALS, %d ASSISTS" % [k + 1, x.name, c.name_of(String(x.club)), C26Stats.avg_text(int(x.avg)), int(x.goals), int(x.assists)], "mine": String(x.club) == c.club})
			if years.is_empty():
				list.rows.append({"text": "THE WORLD'S BEST PLAYER, NAMED EACH OCTOBER FOR THE SEASON BEFORE. THE FIRST IS IN OCTOBER %d" % (int(c.ballon[0].year) if not c.ballon.is_empty() else c.year + 1)})
		"IN FORM":
			var top := C26Stats.form(c, dname if far < 0 else "", 30, C26Stats.FORM_APPS, true, _c26_stats_pos - 1, far)
			_c26_rated_rows(c, list, cols, top, picks)
			if top.is_empty():
				list.rows.append({"text": "PLAYERS SHOW HERE AFTER %d MATCHES" % C26Stats.FORM_APPS})
		"BEST THIS SEASON":
			var need := maxi(roundi(played.rounds.filter(func(r): return r.matches.any(func(x): return bool(x.get("played", false)))).size() * C26Stats.MIN_SHARE), C26Stats.FORM_APPS)
			var best := C26Stats.form(c, dname if far < 0 else "", 30, need, false, _c26_stats_pos - 1, far)
			_c26_rated_rows(c, list, cols, best, picks)
			if best.is_empty():
				list.rows.append({"text": "NO MATCHES YET"})
		"MONTHLY AWARDS":
			list.rows = C26Stats.month_rows(c, _c26_stats_div)
		"SEASON AWARDS":
			list.rows = C26Stats.season_award_rows(c)
		"RECORDS":
			list.rows = C26Stats.records_rows(c)
		"MANAGER":
			list.rows = C26Stats.manager_rows(c)
		"REFEREES":   # the owner, 13 Dec: who gives more red or yellow cards
			var refs := C26Referees.rows(c)
			var rcols := _c26_cols(list, [{"title": "REFEREE", "w": 2.0}, {"title": "CARDS", "px": 100, "align": 1}, {"title": "FOULS", "px": 80, "align": 1}, {"title": "MATCHES", "px": 100, "align": 1},
				{"title": "YELLOW", "px": 90, "align": 1}, {"title": "RED", "px": 70, "align": 1}, {"title": "A MATCH", "px": 110, "align": 1},
				{"title": "CAREER", "px": 100, "align": 1}, {"title": "YELLOW", "px": 90, "align": 1}, {"title": "RED", "px": 70, "align": 1}])
			for e in refs:
				var se: Array = e.season
				var ca: Array = e.career
				var avg := "%.1f Y  %.2f R" % [float(e.yellow_avg), float(e.red_avg)] if int(se[0]) > 0 else ""
				if rcols:
					list.rows.append({"cells": [{"text": String(e.name), "bold": true}, String(e.style), ("%d%%" % int(e.gives)) if int(e.gives) >= 0 else "", str(int(se[0])),
						{"text": str(int(se[1])), "colour": Color8(0xf0, 0xd0, 0x40)}, {"text": str(int(se[2])), "colour": Color8(0xe0, 0x50, 0x40)},
						{"text": avg, "dim": true}, str(int(ca[0])), str(int(ca[1])), str(int(ca[2]))]})
				else:
					list.rows.append({"text": "%s  %s  THIS SEASON %d MATCHES, %d YELLOW, %d RED  ·  CAREER %d, %d, %d" % [e.name, e.style,
						int(se[0]), int(se[1]), int(se[2]), int(ca[0]), int(ca[1]), int(ca[2])]})
			if refs.is_empty():
				list.rows.append({"text": "NO MATCHES YET"})
	list.footer = {"IN FORM": ["THE BEST AVERAGE MATCH RATING (OUT OF 10) OVER THE LAST %d MATCHES  ·  CHOOSE A PLAYER TO WATCH HIM OR ASK HIS CLUB" % C26Stats.RECENT], "YOUR PLAYERS": ["BEST AVERAGE MATCH RATING (OUT OF 10) FIRST, EVERY COMPETITION  ·  CHOOSE A PLAYER FOR HIS HISTORY"],
		"BEST THIS SEASON": ["CHOOSE A PLAYER TO WATCH HIM, ASK HIS CLUB ABOUT HIM OR SEE HIS HISTORY"], "REFEREES": ["CARDS: HOW STRICT HE IS WITH THEM  ·  FOULS: HOW MANY IN 100 HE GIVES"]}.get(view, [])
	if not picks.is_empty():
		list.selectable = true
		list.row_chosen.connect(func(r: int):
			if r < picks.size() and String(picks[r][1]) != "":
				_c26_open_named(c, String(picks[r][0]), String(picks[r][1]), "c26_stats"))
	list.top_buttons = [["view", "OTHER VIEW"]] + ([["div", "OTHER DIVISION"]] if by_div else []) + ([["pos", "POSITION"]] if by_pos else []) + list.top_buttons + [["scorers", "TOP SCORERS"], ["deals", "DEALS"]]
	list.buttons = [["exit", "EXIT"]]
	if list is ModernList:   # drop-downs (owner, 13 Dec)
		list.drops["view"] = {"options": _C26_STATS_VIEWS, "current": _c26_stats_view}
		if by_pos:
			list.drops["pos"] = {"options": _C26_STATS_POS, "current": _c26_stats_pos}
		if by_div:
			list.drops["div"] = {"options": div_names, "current": _c26_stats_div}
	list.chosen.connect(func(id: String):
		if id.begins_with("view:"):
			_c26_stats_view = int(id.get_slice(":", 1))
			_show("c26_stats")
			return
		if id.begins_with("div:"):
			_c26_stats_div = int(id.get_slice(":", 1))
			_show("c26_stats")
			return
		if id.begins_with("pos"):
			_c26_stats_pos = int(id.get_slice(":", 1)) if id.contains(":") else (_c26_stats_pos + 1) % _C26_STATS_POS.size()
			_show("c26_stats")
			return
		if id.begins_with("season"):
			_c26_club_stats_season = int(id.get_slice(":", 1)) if id.contains(":") else _c26_club_stats_season + 1
			_show("c26_stats")
			return
		match id:
			"view":
				_c26_stats_view += 1
			"div":
				_c26_stats_div += 1
			"scorers":
				_c26_scorer_comp = maxi(c.division_index(), 0)
				_c26_lists_back = "c26_stats"
				_show("c26_scorers")
				return
			"deals":
				_c26_deals_of = -1
				_c26_deals_back = "c26_stats"
				_show("c26_deals")
				return
			_:
				var back := _c26_lists_back if _c26_lists_back == "c26_table" else "c26"
				_c26_lists_back = "c26"
				_show(back)
				return
		_show("c26_stats"))
	return list


## A player from the lists of form and scorers: his page, to watch him or ask his club about him; yours, or one who can't be found, his
## seasons (owner, 23 Dec).
var _c26_lists_back := "c26"   # where TOP SCORERS and IN FORM go back to
func _c26_open_named(c: C26Career, club: String, name: String, back: String) -> void:
	var players: Array = C26Market.squad(c, club).get("players", []) if club != c.club and c.club != "" and C26Market._tier_of(c, club) < 9 else []
	for i in players.size():
		if String(players[i].name) == name:
			_c26_open_player(c, club, i, back)
			return
	_c26_seasons_of = [club, name]
	_c26_seasons_back = back
	_show("c26_seasons")


## The rows of the players' ratings (C26Stats._item's), best first; picks: each row's [club, name].
func _c26_rated_rows(c: C26Career, list, cols: bool, items: Array, picks: Array, own := false) -> void:
	for i in items.size():
		var e: Dictionary = items[i]
		picks.append([e.club, e.name])
		if not cols:
			list.rows.append({"text": "%d  %s%s  AVERAGE %s  ·  LAST %d %s  ·  %d MATCHES, %d GOALS, %d ASSISTS, %d TACKLES%s" % [i + 1, e.name, "" if own else "  " + c.name_of(e.club), C26Stats.avg_text(e.avg),
				C26Stats.RECENT, C26Stats.avg_text(e.recent), e.apps, e.goals, e.assists, e.won, (("  ·  OWN GOALS %d" % e.own) if e.own > 0 else "") + (("  ·  MOTM %d" % e.motm) if e.motm > 0 else "")], "mine": e.club == c.club and not own})
			continue
		var n := func(k): return {"text": str(int(e[k])), "dim": int(e[k]) == 0}
		list.rows.append({"cells": [{"text": str(i + 1), "dim": true}, {"pos": _C26_POS[e.pos]} if e.pos >= 0 else "", {"text": String(e.name), "bold": true}]
			+ ([] if own else [{"text": c.name_of(e.club), "icon": _c26_shirt(C26Market.squad(c, e.club))}])
			+ [_c26_avg_cell(e.avg), {"text": C26Stats.avg_text(e.recent), "dim": true}, str(e.apps), n.call("goals"), n.call("assists"), n.call("won")]
			+ ([n.call("passes"), n.call("clean"), n.call("own")] if own else []) + [n.call("motm")], "mine": e.club == c.club and not own})


## An average match rating (tenths) as a coloured box, on the overall's scale (6.0 = 60 ...).
func _c26_avg_cell(tenths: int) -> Dictionary:
	return {"text": C26Stats.avg_text(tenths), "bold": true, "colour": ModernList.rating_colour(50 + (tenths - 60) * 3)}


func _c26_scorers(c: C26Career) -> Control:
	var list = _c26_list()
	var comps := []
	for d in c.season.s.divisions:
		comps.append(String(d.name))
	for id in c.season.s.cups:
		if id != "CS":
			comps.append(String(c.season.s.cups[id].name))
	var own := comps.size()
	comps.append_array(_c26_table_names(c.season.s).slice(c.season.s.divisions.size()))   # the leagues abroad (owner, 23 Dec)
	_c26_scorer_comp = posmod(_c26_scorer_comp, comps.size())
	var comp: String = comps[_c26_scorer_comp]
	list.title = "TOP SCORERS: %s" % comp.to_upper()
	if _c26_scorer_comp >= own:
		C26Stats.abroad(c, _c26_scorer_comp - own, 99)
	var top := c.top_scorers(comp, 30) if _c26_scorer_comp < own else C26Stats.abroad_scorers(c, _c26_scorer_comp - own)
	var cols := _c26_cols(list, [{"title": "", "px": 44, "align": 1}, {"title": "PLAYER", "w": 2.6}, {"title": "CLUB", "w": 2.6}, {"title": "GOALS", "px": 100, "align": 1}])
	for i in top.size():
		if cols:
			list.rows.append({"cells": [{"text": str(i + 1), "dim": true}, {"text": String(top[i].name), "bold": true},
				{"text": c.name_of(top[i].club), "icon": _c26_shirt(C26Market.squad(c, top[i].club))}, {"text": str(int(top[i].goals)), "bold": true}],
				"mine": top[i].club == c.club})
		else:
			list.rows.append({"text": "%d  %s  %s  %d" % [i + 1, top[i].name, c.name_of(top[i].club), int(top[i].goals)], "mine": top[i].club == c.club})
	if top.is_empty():
		list.rows.append({"text": "NO GOALS YET"})
	else:
		list.selectable = true
		list.row_chosen.connect(func(r: int):
			if r < top.size():
				_c26_open_named(c, String(top[r].club), String(top[r].name), "c26_scorers"))
	list.footer = ["CHOOSE A PLAYER TO WATCH HIM, ASK HIS CLUB ABOUT HIM OR SEE HIS HISTORY"]
	list.top_buttons = [["next", "OTHER COMPETITION"]]
	list.buttons = [["exit", "BACK" if _c26_lists_back != "c26" else "EXIT"]]
	if list is ModernList:
		list.drops["next"] = {"options": comps, "current": _c26_scorer_comp}
	list.chosen.connect(func(id: String):
		if id.begins_with("next:"):
			_c26_scorer_comp = int(id.get_slice(":", 1))
			_show("c26_scorers")
		elif id == "next":
			_c26_scorer_comp += 1
			_show("c26_scorers")
		else:
			var back := _c26_lists_back
			_c26_lists_back = "c26"
			_show(back))
	return list


## A career player's fields with his club's division this season (1 the top; a club outside the
## played divisions as tier 1), for the wage: lower divisions pay less (owner, 8 Dec).
func _c26_tiered(c: C26Career, club: String, p: Dictionary) -> Dictionary:
	var d := p.duplicate()
	d.tier = 1
	for di in c.season.s.divisions.size():
		if club in c.season.s.divisions[di].teams:
			d.tier = int(c.season.s.divisions[di].get("tier", di + 1))
	return d
