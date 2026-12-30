extends Control
## The game's first scene. The original's tables are read from the player's disks when the match
## scripts first load (OriginalBinary, static initialisers), so on a first run nothing that uses
## them may load until the disks are in: main.tscn loads them all, so the import comes first here.
## (19 Dec: until then every table stayed empty after a first import, until the game was restarted.)
## Before that, whether the game is open already (one_copy.gd).

const MAIN := "res://scenes/main.tscn"
const OneCopy := preload("res://scripts/ui/one_copy.gd")


func _ready() -> void:
	if OneCopy.wanted():
		var copy := OneCopy.new()
		get_tree().root.add_child.call_deferred(copy)      # stays while the game runs
		await copy.ready
		if not await copy.alone():
			_ask(copy)
			return
	_begin()


func _begin() -> void:
	if GameData.ready_to_play():
		_go.call_deferred()
		return
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var importer: Control = load("res://scripts/ui/import_screen.gd").new()
	importer.imported.connect(_go, CONNECT_DEFERRED)
	add_child(importer)


func _go() -> void:
	get_tree().change_scene_to_file(MAIN)


## The game is open already: close that one, or this one. Plain controls, as the menus' own can't load before the disks are in.
func _ask(copy: Node) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var u := maxf(get_viewport_rect().size.y / 720.0, 0.6)
	var page := ColorRect.new()
	page.color = Color8(0x10, 0x18, 0x28)
	page.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(page)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	page.add_child(middle)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", int(18 * u))
	middle.add_child(box)
	var line := func(text: String, size: int) -> Label:
		var l := Label.new()
		l.text = text
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", int(size * u))
		box.add_child(l)
		return l
	line.call("Goals! is already open", 34)
	var note: Label = line.call("Two at once would both follow your pad and save over each other.\nA match being played in the other one is lost if you close it. Everything else is saved.", 18)
	var button := func(text: String) -> Button:
		var b := Button.new()
		b.text = text
		b.custom_minimum_size = Vector2(460, 56) * u
		b.add_theme_font_size_override("font_size", int(20 * u))
		box.add_child(b)
		return b
	var here: Button = button.call("Close the other one and play here")
	var leave: Button = button.call("Close this one")
	leave.pressed.connect(func(): get_tree().quit())
	here.pressed.connect(func():
		here.disabled = true
		leave.disabled = true
		note.text = "Closing the other one ..."
		if await copy.close_other():
			page.queue_free()
			_begin()
		else:
			note.text = "The other one didn't close. Close it yourself (on the Steam Deck: the Steam button, then Exit game),\nthen start Goals! again."
			leave.disabled = false
			leave.grab_focus())
	leave.grab_focus()
