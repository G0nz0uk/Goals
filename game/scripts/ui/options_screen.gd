extends Control
## The Options page, the only one in the modern menus (30 Dec; before, a page of quick ones and MORE OPTIONS had many of the
## same): what is on it comes from OptionsList. Changes apply and are saved at once. The pad and the keys have a page of their
## own (ModernControls), from the button under the groups.

signal back
signal controls
signal restyle   # the menu style was changed: main.gd shows the options again in the new style

const AmigaOptions := preload("res://scripts/ui/amiga/options_menu.gd")


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var root := _frame()
	for g in OptionsList.groups():
		var box := _section(root, g[0])
		for part in g[1]:
			_part(box, part[0])
			for o in part[1]:
				_option(box, o)
	_dim()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--options-group="):   # screenshots
			_last_group = int(a.get_slice("=", 1))
	_open(_last_group)
	(_tabs.get_child(_last_group) as Button).grab_focus.call_deferred()


## An option's row and its control.
func _option(box: Node, o: Dictionary) -> void:
	match String(o.get("row", "")):
		"graphics_pack": _graphics_pack(box, o)
		"make_pack": _make_pack(box, o)
		"slider": _slider(box, o)
		"songs": _menu_songs(box, o)
		_:
			var help := String(o.help)
			if not o.only.is_empty():
				help += " Only with %s." % o.only[2]
			var row := _row(box, o.name, help)
			_controls[o.at] = [_check(row, o) if not o.has("values") else _choice(row, o.words, nearest(o.values, value(o.at)), func(i): change(o.at, o.values[i])), row.get_parent(), o]


var _controls := {}    # "section/key" -> [its control, its row, the option]


static func value(at: String) -> Variant:
	var v = Settings.get_value(at.get_slice("/", 0), at.get_slice("/", 1))
	if v is float:   # a saved number may be 0.6000001, or 1.0 for a whole one
		return snappedf(v, 0.01)
	return v


## Which choice a setting is: for a number set some other way (the zoom, in a match), the nearest.
static func nearest(values: Array, now: Variant) -> int:
	var at := values.find(now)
	if at >= 0 or not (now is float or now is int):
		return at
	for i in values.size():
		if (values[i] is float or values[i] is int) and (at < 0 or absf(values[i] - now) < absf(values[at] - now)):
			at = i
	return at


## A choice: kept, and whatever else has to know told.
func change(at: String, v: Variant) -> void:
	match at:
		"match/pitch", "match/length":
			AmigaOptions.set_choice(at.get_slice("/", 1), v)   # for the next match as well
		_:
			Settings.set_value(at.get_slice("/", 0), at.get_slice("/", 1), v)
	match at:
		"teams/club_strengths", "teams/player_file":
			ClubStrength.reread()
		"display/fullscreen", "display/vsync", "display/max_fps":
			Settings.apply()
		"display/menu_size":
			get_window().content_scale_factor = Settings.menu_scale()
		"display/menu_style":
			restyle.emit()
			return
	_dim()


## The options that do nothing as things are set: greyed. They can still be changed.
func _dim() -> void:
	for at in _controls:
		var only: Array = _controls[at][2].get("only", [])
		(_controls[at][1] as Control).modulate.a = 1.0 if only.is_empty() or value(only[0]) in only[1] else 0.45


const COLUMN := 760             # the options' width; the scroll never goes sideways
const TABS := 250               # the groups' list
const CONTROL_WIDTH := 290      # every control in one column on the right


## The page (owner, 18 Dec: "the more option section is hard to read and find anything"; it was one scroll of
## some 110 options with their explanations): the groups down the left, one shown at a time; a search box
## over every group; a line of words for each option, and the explanation of the one in hand below.
var _tabs: VBoxContainer
var _sections: Array = []     # [{panel, box, name, rows: [{row, words}]}]
var _search: LineEdit
var _scroll: ScrollContainer
var _help: Label
var _none: Label
static var _last_group := 0   # come back to where you were

func _frame() -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	add_child(margin)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = SIZE_SHRINK_CENTER
	page.custom_minimum_size = Vector2(TABS + COLUMN + 20, 0)
	page.add_theme_constant_override("separation", 12)
	margin.add_child(page)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	page.add_child(top)
	var title := Label.new()
	title.text = "Options"
	title.theme_type_variation = "Title"
	title.custom_minimum_size = Vector2(TABS, 0)
	top.add_child(title)
	_search = LineEdit.new()
	_search.placeholder_text = "Search every option, such as keeper, wind or crowd"
	_search.clear_button_enabled = true
	_search.size_flags_horizontal = SIZE_EXPAND_FILL
	_search.size_flags_vertical = SIZE_SHRINK_CENTER
	_search.text_changed.connect(func(_t): _filter())
	top.add_child(_search)
	var middle := HBoxContainer.new()
	middle.size_flags_vertical = SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 20)
	page.add_child(middle)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(TABS, 0)
	middle.add_child(left)
	_tabs = VBoxContainer.new()
	_tabs.size_flags_vertical = SIZE_EXPAND_FILL
	_tabs.add_theme_constant_override("separation", 4)
	left.add_child(_tabs)
	var controls_button := Button.new()
	controls_button.text = "Controls"   # the pad and the keys
	controls_button.pressed.connect(func(): controls.emit())
	var feet := HBoxContainer.new()
	feet.add_theme_constant_override("separation", 6)
	left.add_child(feet)
	feet.add_child(controls_button)
	var back_button := Button.new()
	back_button.text = "Back"
	back_button.pressed.connect(func(): back.emit())
	feet.add_child(back_button)
	for b in [controls_button, back_button]:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll = ScrollContainer.new()
	_scroll.follow_focus = true  # pad / keys: the page scrolls to the focused option
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED  # never sideways
	_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	middle.add_child(right)
	right.add_child(_scroll)
	var root := VBoxContainer.new()
	root.size_flags_horizontal = SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 14)
	_scroll.add_child(root)
	_none = Label.new()
	_none.text = "Nothing found. Try another word."
	_none.visible = false
	root.add_child(_none)
	var foot := PanelContainer.new()
	right.add_child(foot)
	_help = Label.new()
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help.custom_minimum_size = Vector2(0, 74)   # three lines: the page doesn't jump about
	_help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_help.text = HINT
	foot.add_child(_help)
	return root


const HINT := "What the option you're on does is explained here. On a pad, L1 and R1 go to the group before or after."


## One group's options, the others put away.
func _open(i: int) -> void:
	_last_group = clampi(i, 0, _sections.size() - 1)
	if _search.text != "":
		_search.text = ""
	_filter()
	_help.text = HINT
	_scroll.scroll_vertical = 0


func _filter() -> void:
	var words := _search.text.strip_edges().to_lower().split(" ", false)
	var any := false
	for k in _sections.size():
		var sec: Dictionary = _sections[k]
		var shown := words.is_empty() and k == _last_group
		for r in sec.rows:
			var fits := words.is_empty() or Array(words).all(func(w): return String(r.words).contains(w))
			(r.row as Control).visible = fits
			shown = shown or (fits and not words.is_empty())
		for part in sec.parts:
			(part.label as Control).visible = part.rows.any(func(r): return r.visible)
		(sec.title as Control).visible = not words.is_empty()
		(sec.panel as Control).visible = shown
		any = any or shown
		(_tabs.get_child(k) as Button).set_pressed_no_signal(words.is_empty() and k == _last_group)
	_none.visible = not any
	# Pad and arrow keys: right from a group, or down from the search, to the first option showing; left
	# from an option back to its group. (Left to itself Godot found no way from a group lower down.)
	var first: Control = null
	for k in _sections.size():
		var tab: Control = _tabs.get_child(k)
		for c in (_sections[k].panel as Control).find_children("*", "Control", true, false):
			if not (c is BaseButton or c is Slider):
				continue
			c.focus_neighbor_left = c.get_path_to(tab)
			if first == null and c.is_visible_in_tree():
				first = c
	for from in _tabs.get_children() + [_search]:
		var path: NodePath = from.get_path_to(first) if first != null else NodePath()
		if from == _search:
			from.focus_neighbor_bottom = path
		else:
			from.focus_neighbor_right = path


## A group: its button on the left, and the panel its rows go in.
func _section(parent: Node, heading: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)
	var h := Label.new()
	h.text = heading
	h.theme_type_variation = "Title"
	h.visible = false   # its name is lit on the left; needed when a search shows several groups
	box.add_child(h)
	var i := _sections.size()
	_sections.append({"panel": panel, "box": box, "name": heading, "title": h, "rows": [], "parts": []})
	var tab := Button.new()
	tab.text = heading
	tab.toggle_mode = true
	tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
	tab.focus_entered.connect(func(): if _search.text == "": _open(i))
	tab.pressed.connect(func(): _open(i))
	_tabs.add_child(tab)
	return box


## A heading inside a group, over the options that follow it.
func _part(box: VBoxContainer, heading: String) -> void:
	var sec: Dictionary = _sections[-1]
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 0 if sec.parts.is_empty() else 14)
	pad.add_theme_constant_override("margin_bottom", 4)
	var l := Label.new()
	l.text = heading
	l.theme_type_variation = "Heading"
	pad.add_child(l)
	box.add_child(pad)
	sec.parts.append({"label": pad, "name": heading, "rows": []})


## A row: the option's name on the left; the caller adds the control on the right. Its explanation shows at
## the foot of the page while the row is under the mouse or its control is chosen.
func _row(parent: Node, name_text: String, note: String) -> HBoxContainer:
	var holder := PanelContainer.new()
	parent.add_child(holder)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	holder.add_child(row)
	var l := Label.new()
	l.text = name_text
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(l)
	var group := ""
	for sec in _sections:
		if sec.box == parent:
			group = sec.name
			sec.rows.append({"row": holder, "words": (name_text + " " + note + " " + group + " " + sec.parts[-1].name).to_lower()})
			sec.parts[-1].rows.append(holder)
			_paint(holder, false, sec.parts[-1].rows.size() % 2 == 1)
	var even: bool = holder.get_meta("even", false)
	var words := note.left(1).to_upper() + note.substr(1) if note != "" else ""
	var say := func(on: bool):
		_paint(holder, on, even)
		if on:
			_help.text = name_text + (". " + words + ("" if words.ends_with(".") else ".") if words != "" else ".")
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	holder.mouse_entered.connect(say.bind(true))
	holder.mouse_exited.connect(say.bind(false))
	row.child_entered_tree.connect(func(c):
		for control in [c] + c.find_children("*", "Control", true, false):
			if control is Control and control.focus_mode != Control.FOCUS_NONE:
				control.focus_entered.connect(say.bind(true))
				control.focus_exited.connect(say.bind(false))
				control.mouse_entered.connect(say.bind(true)))
	return row


func _paint(holder: PanelContainer, on: bool, even: bool) -> void:
	holder.set_meta("even", even)
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(1, 1, 1, 0.14) if on else Color(1, 1, 1, 0.05 if even else 0.0)
	flat.set_corner_radius_all(4)
	flat.content_margin_left = 10
	flat.content_margin_right = 6
	flat.content_margin_top = 4
	flat.content_margin_bottom = 4
	if on:
		flat.border_color = Color8(0xf2, 0xa5, 0x31)
		flat.border_width_left = 3
	holder.add_theme_stylebox_override("panel", flat)


## Graphics pack (GraphicsPack): None or a folder in user://packs/graphics.
func _graphics_pack(parent: Node, o: Dictionary) -> void:
	var packs := [""] + GraphicsPack.names()
	_choice(_row(parent, o.name, o.help), packs.map(func(n): return "None (the disks')" if n == "" else String(n)),
		packs.find(str(Settings.get_value("display", "graphics_pack"))),
		func(i): Settings.set_value("display", "graphics_pack", packs[i]); OriginalAssets.clear_images())


## MAKE A TEMPLATE writes the disks' images into a new folder to draw over, and OPEN FOLDER shows it.
func _make_pack(parent: Node, o: Dictionary) -> void:
	var row := _row(parent, o.name, o.help)
	var buttons := HBoxContainer.new()
	buttons.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
	buttons.size_flags_vertical = SIZE_SHRINK_BEGIN
	row.add_child(buttons)
	var make := Button.new()
	make.text = "Make a template"
	make.size_flags_horizontal = SIZE_EXPAND_FILL
	make.pressed.connect(func():
		var n := GraphicsPack.make_template()
		make.text = ("Made: " + n) if n != "" else "No disks imported"
		if n != "":
			OS.shell_open(ProjectSettings.globalize_path(GraphicsPack.root.path_join(n))))
	buttons.add_child(make)
	var open := Button.new()
	open.text = "Open folder"
	open.pressed.connect(func():
		DirAccess.make_dir_recursive_absolute(GraphicsPack.root)
		OS.shell_open(ProjectSettings.globalize_path(GraphicsPack.root)))
	buttons.add_child(open)


## The player's own menu music (MenuMusic): ADD A SONG copies a file into the music folder; each song there with REMOVE.
var _songs: VBoxContainer
func _menu_songs(parent: Node, o: Dictionary) -> void:
	var row := _row(parent, o.name, o.help)
	var buttons := HBoxContainer.new()
	buttons.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
	buttons.size_flags_vertical = SIZE_SHRINK_BEGIN
	row.add_child(buttons)
	var add := Button.new()
	add.text = "Add a song"
	add.size_flags_horizontal = SIZE_EXPAND_FILL
	add.pressed.connect(_pick_songs)
	buttons.add_child(add)
	if not Settings.is_steam_deck():
		var open := Button.new()
		open.text = "Open folder"
		open.pressed.connect(func():
			DirAccess.make_dir_recursive_absolute(MenuMusic.folder)
			OS.shell_open(ProjectSettings.globalize_path(MenuMusic.folder)))
		buttons.add_child(open)
	_songs = VBoxContainer.new()
	_songs.add_theme_constant_override("separation", 0)
	parent.add_child(_songs)
	for sec in _sections:
		if sec.box == parent:
			sec.rows.append({"row": _songs, "words": "your own menu music songs sound"})
			sec.parts[-1].rows.append(_songs)
	_list_songs()


func _list_songs() -> void:
	for c in _songs.get_children():
		_songs.remove_child(c)
		c.queue_free()
	for name in MenuMusic.songs():
		var row := _row(_songs, "      " + String(name).get_basename(), "Remove takes it out of the game's music folder; your own file stays where it was")
		_paint(row.get_parent(), false, false)
		var b := Button.new()
		b.text = "Remove"
		b.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
		b.pressed.connect(func():
			MenuMusic.remove(name)
			_list_songs()
			_filter())
		row.add_child(b)


func _pick_songs() -> void:
	var d := FileDialog.new()
	d.title = "Choose your menu music"
	d.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.use_native_dialog = not Settings.is_steam_deck()
	d.filters = PackedStringArray(["*.wav,*.ogg,*.mp3 ; Music"])
	var music := OS.get_system_dir(OS.SYSTEM_DIR_MUSIC)
	if music != "" and DirAccess.dir_exists_absolute(music):
		d.current_dir = music
	d.files_selected.connect(func(paths: PackedStringArray):
		d.queue_free()
		add_songs(paths))
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered_ratio(0.7)


func add_songs(paths: PackedStringArray) -> void:
	var wrong := []
	for p in paths:
		var said := MenuMusic.add(p)
		if said != "":
			wrong.append(said)
	_list_songs()
	_filter()
	_help.text = ". ".join(wrong) + "." if not wrong.is_empty() else ("Added: it plays now if Menu music is on." if paths.size() == 1 else "%d songs added." % paths.size())


## A volume, 0 to 1, with its figure beside it.
func _slider(parent: Node, o: Dictionary) -> void:
	var section := String(o.at).get_slice("/", 0)
	var key := String(o.at).get_slice("/", 1)
	var both := HBoxContainer.new()
	both.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
	var vol := HSlider.new()
	vol.min_value = 0
	vol.max_value = 1
	vol.step = 0.05
	vol.value = float(Settings.get_value(section, key))
	vol.size_flags_horizontal = SIZE_EXPAND_FILL
	vol.size_flags_vertical = SIZE_SHRINK_CENTER
	both.add_child(vol)
	var figure := Label.new()
	figure.text = "%d%%" % roundi(vol.value * 100)
	figure.custom_minimum_size = Vector2(56, 0)
	figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	both.add_child(figure)
	vol.value_changed.connect(func(v):
		figure.text = "%d%%" % roundi(v * 100)
		Settings.set_value(section, key, v)
		Settings.apply())
	_row(parent, o.name, o.help).add_child(both)
	_controls[o.at] = [vol, both.get_parent().get_parent(), o]


func _check(row: Node, o: Dictionary) -> CheckBox:
	var c := CheckBox.new()
	var on := bool(value(o.at))
	c.text = "On" if on else "Off"
	c.button_pressed = on
	c.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
	c.size_flags_vertical = SIZE_SHRINK_CENTER
	c.toggled.connect(func(now): c.text = "On" if now else "Off"; change(o.at, now))
	row.add_child(c)
	return c


func _choice(row: Node, words: Array, selected: int, on_pick: Callable) -> OptionButton:
	var o := OptionButton.new()
	for w in words:
		o.add_item(w)
	o.select(maxi(selected, 0))
	o.fit_to_longest_item = false
	o.clip_text = true
	o.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
	o.size_flags_vertical = SIZE_SHRINK_CENTER
	o.item_selected.connect(on_pick)
	row.add_child(o)
	return o


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		var i := posmod(_last_group + (1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), _sections.size())
		_open(i)
		(_tabs.get_child(i) as Button).grab_focus()
		get_viewport().set_input_as_handled()
