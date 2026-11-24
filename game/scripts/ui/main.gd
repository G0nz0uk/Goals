extends Control
## Entry point: import the player's disks first, then the title menu.
## Screens: "import", "title", "teams", "browser". --screen=<name> opens one directly (tests).

const ImportScreen := preload("res://scripts/ui/import_screen.gd")
const AssetBrowser := preload("res://scripts/ui/asset_browser.gd")
const TeamSelect := preload("res://scripts/ui/team_select.gd")

var _screen: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var start := "title"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screen="):
			start = a.substr(9)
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
	if screen_name in ["title", "teams"]:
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
			["Asset browser", func(): _show("browser")],
			["v1 research lab", func(): get_tree().change_scene_to_file("res://v1/play.tscn")],
			["Change game files", func(): GameData.forget(); _show("import")],
			["Quit", func(): get_tree().quit()]]:
		var b := Button.new()
		b.text = item[0]
		b.pressed.connect(item[1])
		box.add_child(b)
	return page
