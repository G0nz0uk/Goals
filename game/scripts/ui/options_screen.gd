extends Control
## Options: display, match defaults, sound and controls. Changes apply and save immediately.

signal back

const KEY_ACTIONS := [["up", "Up"], ["down", "Down"], ["left", "Left"], ["right", "Right"], ["fire", "Fire"]]

var _waiting_key := ""          # action waiting for a key press
var _waiting_pad := false       # waiting for a pad button
var _key_buttons := {}
var _pad_label: Label
var _status: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true  # pad / keys: the page scrolls to the focused option
	scroll.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)
	add_child(scroll)
	var root := VBoxContainer.new()
	root.size_flags_horizontal = SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 8)
	scroll.add_child(root)
	_title(root, "Options")

	_title(root, "Display", 18)
	_check(root, "Fullscreen", "display", "fullscreen")
	_check(root, "V-sync (smooth frame pacing; off allows frame rates above the monitor's)", "display", "vsync")
	var fps_names := PackedStringArray()
	for f in Settings.FPS_CHOICES:
		fps_names.append("Unlimited" if f == 0 else "%d fps" % f)
	_choice(root, "Frame-rate cap", fps_names, Settings.FPS_CHOICES.find(int(Settings.get_value("display", "max_fps"))),
		func(i): Settings.set_value("display", "max_fps", Settings.FPS_CHOICES[i]); Settings.apply())

	_title(root, "Match", 18)
	_choice(root, "Clock", PackedStringArray(["Match time (0-90 minutes)", "Original (time left, real minutes)"]),
		1 if Settings.get_value("match", "clock") == "original" else 0,
		func(i): Settings.set_value("match", "clock", "original" if i == 1 else "match"))
	_choice(root, "View", PackedStringArray(["Vertical (original)", "Horizontal (pitch across the screen)"]),
		1 if Settings.get_value("match", "view") == "horizontal" else 0,
		func(i): Settings.set_value("match", "view", "horizontal" if i == 1 else "vertical"))
	var zooms := [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]
	var zoom_names := PackedStringArray()
	for z in zooms:
		zoom_names.append("%sx" % str(z))
	_choice(root, "Default zoom", zoom_names, maxi(0, zooms.find(float(Settings.get_value("match", "zoom")))),
		func(i): Settings.set_value("match", "zoom", zooms[i]))
	_choice(root, "Look", PackedStringArray(["Smooth (interpolated, sub-pixel)", "Original (whole pixels, 50 Hz)"]),
		1 if Settings.get_value("match", "original_look") else 0,
		func(i): Settings.set_value("match", "original_look", i == 1))
	var lengths := PackedStringArray()
	for n in MatchFlow.LENGTH_NAMES:
		lengths.append(n + " min")
	_choice(root, "Match length", lengths, int(Settings.get_value("match", "length")),
		func(i): Settings.set_value("match", "length", i))
	_choice(root, "Player selection", PackedStringArray(["Nearest to the ball (v2)", "Original (keeps your man within 60 px)"]),
		1 if Settings.get_value("match", "control") == "original" else 0,
		func(i): Settings.set_value("match", "control", "original" if i == 1 else "nearest"))
	_check(root, "Wind (each match starts with a random wind, as the original's Wind On)", "match", "wind")
	_check(root, "Referee and wind affect play (original; off: no wind, fixed foul threshold)", "match", "conditions_in_play")
	_check(root, "Zoom out for goal kicks and penalties (the original's Scale: Auto)", "match", "auto_zoom")
	_check(root, "Teams walk out and line up before each half (as the original)", "match", "walk_out")
	var radar_sizes := [1.0, 1.5, 2.0, 2.5]
	_choice(root, "Radar size (R or right-stick click in a match)", PackedStringArray(["1x (original)", "1.5x", "2x", "2.5x"]),
		maxi(0, radar_sizes.find(float(Settings.get_value("match", "radar_size")))),
		func(i): Settings.set_value("match", "radar_size", radar_sizes[i]))
	var alphas := [1.0, 0.8, 0.6, 0.4]
	_choice(root, "Half/full-time screen backdrop", PackedStringArray(["Black (original)", "Dark", "See-through", "Light"]),
		maxi(0, alphas.find(snappedf(float(Settings.get_value("match", "overlay_alpha")), 0.01))),
		func(i): Settings.set_value("match", "overlay_alpha", alphas[i]))
	_check(root, "Keepers wear white gloves (v2)", "match", "keeper_gloves")
	_check(root, "Varied skin, hair and eye colours, and blinking (v2; the original's players all look alike)", "match", "varied_looks")
	_check(root, "Show frames per second in matches", "match", "show_fps")

	_title(root, "Sound", 18)
	var vol_row := HBoxContainer.new()
	root.add_child(vol_row)
	var vl := Label.new()
	vl.text = "Volume"
	vl.custom_minimum_size = Vector2(220, 0)
	vol_row.add_child(vl)
	var vol := HSlider.new()
	vol.min_value = 0
	vol.max_value = 1
	vol.step = 0.05
	vol.value = float(Settings.get_value("sound", "volume"))
	vol.custom_minimum_size = Vector2(300, 0)
	vol.value_changed.connect(func(v): Settings.set_value("sound", "volume", v); Settings.apply())
	vol_row.add_child(vol)

	_title(root, "Controls", 18)
	var info := Label.new()
	info.text = "Built in: WASD or arrows to move, K or Space for fire. Add your own keys below (click, then press a key; Backspace clears)."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(info)
	for a in KEY_ACTIONS:
		var row := HBoxContainer.new()
		root.add_child(row)
		var l := Label.new()
		l.text = a[1]
		l.custom_minimum_size = Vector2(220, 0)
		row.add_child(l)
		var b := Button.new()
		b.custom_minimum_size = Vector2(300, 0)
		b.pressed.connect(func(): _waiting_key = a[0]; _waiting_pad = false; _refresh())
		row.add_child(b)
		_key_buttons[a[0]] = b
	var pad_row := HBoxContainer.new()
	root.add_child(pad_row)
	_pad_label = Label.new()
	_pad_label.custom_minimum_size = Vector2(520, 0)
	pad_row.add_child(_pad_label)
	var pad_button := Button.new()
	pad_button.text = "Set pad fire button"
	pad_button.pressed.connect(func(): _waiting_pad = true; _waiting_key = ""; _refresh())
	pad_row.add_child(pad_button)

	_status = Label.new()
	root.add_child(_status)
	var back_button := Button.new()
	back_button.text = "Back"
	back_button.pressed.connect(func(): back.emit())
	root.add_child(back_button)
	Input.joy_connection_changed.connect(func(_d, _c): _refresh())
	_refresh()


func _title(parent: Node, text: String, size := 28) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	parent.add_child(l)


func _check(parent: Node, text: String, section: String, key: String) -> void:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = bool(Settings.get_value(section, key))
	c.toggled.connect(func(on): Settings.set_value(section, key, on); Settings.apply())
	parent.add_child(c)


func _choice(parent: Node, text: String, items: PackedStringArray, selected: int, on_pick: Callable) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(220, 0)
	row.add_child(l)
	var o := OptionButton.new()
	for it in items:
		o.add_item(it)
	o.select(clampi(selected, 0, items.size() - 1))
	o.item_selected.connect(on_pick)
	row.add_child(o)


func _refresh() -> void:
	for a in KEY_ACTIONS:
		var keys: Array = Settings.get_value("keys", a[0])
		var names := PackedStringArray()
		for k in keys:
			names.append(OS.get_keycode_string(int(k)))
		var b: Button = _key_buttons[a[0]]
		b.text = "Press a key…" if _waiting_key == a[0] else (", ".join(names) if not names.is_empty() else "(built-in only)")
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		_pad_label.text = "No gamepad connected."
	else:
		_pad_label.text = "Gamepad: %s, fire = button %d" % [Input.get_joy_name(pads[0]).left(40), Settings.pad_fire(pads[0]) + 1]
	if _waiting_pad:
		_pad_label.text = "Press the gamepad button to use as fire…"


func _input(event: InputEvent) -> void:
	if _waiting_key != "" and event is InputEventKey and event.pressed and not event.echo:
		var keys: Array = Settings.get_value("keys", _waiting_key).duplicate()
		if event.physical_keycode == KEY_BACKSPACE:
			keys.clear()
		elif event.physical_keycode != KEY_ESCAPE and not keys.has(event.physical_keycode):
			keys.append(event.physical_keycode)
		Settings.set_value("keys", _waiting_key, keys)
		_waiting_key = ""
		_refresh()
		get_viewport().set_input_as_handled()
	elif _waiting_pad and event is InputEventJoypadButton and event.pressed:
		Settings.set_pad_fire(event.device, event.button_index)
		_waiting_pad = false
		_status.text = "Fire set to button %d. Saved in %s (shared with the v1 lab)." % [event.button_index + 1, Settings.JOYSTICK]
		_refresh()
		get_viewport().set_input_as_handled()
