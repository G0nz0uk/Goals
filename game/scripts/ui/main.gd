extends Control
## Entry point: import the player's disks first, then the title menu.
## Screens: "import", "title", "teams", "browser". --screen=<name> opens one directly (tests).

const ImportScreen := preload("res://scripts/ui/import_screen.gd")
const AssetBrowser := preload("res://scripts/ui/asset_browser.gd")
const TeamSelect := preload("res://scripts/ui/team_select.gd")
const OptionsScreen := preload("res://scripts/ui/options_screen.gd")

var _screen: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Settings.apply()
	# Remembered choices become this session's defaults.
	OriginalAssets.pitch_surface = Settings.get_value("match", "pitch")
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
			options.back.connect(func(): _show("title"))
			_screen = options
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
		_:
			_screen = _title()
	# Title and team select use the original font; data screens keep the system font.
	if screen_name in ["title", "teams", "options", "replays"]:
		_screen.theme = GoalFont.menu_theme()
		_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_screen)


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
