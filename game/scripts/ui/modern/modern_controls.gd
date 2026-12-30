extends Control
## The modern style's CONTROLS page (v2, the owner, 18 Dec: "controls options need to be a button down here next to
## the other buttons"): the pad with what each button does (PadPicture), the keys to move and fire with the
## player's own added to them, and the pad's fire button. Opened from the Options page
## (Settings "keys", set_pad_fire()).

signal back

const KEYS := [["up", "Up", "W or up arrow"], ["down", "Down", "S or down arrow"], ["left", "Left", "A or left arrow"],
	["right", "Right", "D or right arrow"], ["fire", "Fire", "Space or K"]]
const OTHERS := "L chip or lob   ·   J through ball (option)   ·   I bicycle kick (option)   ·   U substitutions   ·   Enter replay   ·   S save the replay   ·   1 2 3 its speed   ·   - = zoom   ·   R radar   ·   H view   ·   Esc leave"

var _u := 1.0
var _areas: Array = []          # [id, Rect2]
var _focus := "back"
var _hover := ""
var _waiting := ""              # the key being chosen, or "pad"
var _note := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	resized.connect(queue_redraw)
	Input.joy_connection_changed.connect(_pads_changed)
	grab_focus.call_deferred()


func _exit_tree() -> void:
	Input.joy_connection_changed.disconnect(_pads_changed)


func _pads_changed(_device: int, _on: bool) -> void:
	if _waiting == "pad":
		_waiting = ""
	queue_redraw()


func _draw() -> void:
	_u = ModernStyle.unit(size)
	var u := _u
	_areas = []
	ModernStyle.page(self, size)
	var m := 40 * u
	var pads := Input.get_connected_joypads()
	ModernStyle.text(self, Rect2(m, 22 * u, size.x - 2 * m, 44 * u), "Controls", 36 * u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, Rect2(m, 62 * u, size.x - 2 * m, 24 * u), "No pad connected: these are its buttons when you plug one in" if pads.is_empty() else "Pad: " + Input.get_joy_name(pads[0]).left(60), 18 * u, ModernStyle.DIM, 0)
	draw_rect(Rect2(m, 90 * u, 64 * u, 3 * u), ModernStyle.ACCENT)
	var card := Rect2(m, 102 * u, size.x - 2 * m, 372 * u)
	ModernStyle.box(self, card, ModernStyle.CARD, 14 * u, ModernStyle.CARD_EDGE, 1.0)
	PadPicture.draw(self, card.grow(-14 * u), JOY_BUTTON_A if pads.is_empty() else Settings.pad_fire(pads[0]) as JoyButton)
	# The keys.
	var gap := 12 * u
	var w := (card.size.x - gap * (KEYS.size() - 1)) / KEYS.size()
	for i in KEYS.size():
		var id: String = KEYS[i][0]
		var r := Rect2(m + i * (w + gap), 486 * u, w, 88 * u)
		var lit := _hover == id or (_focus == id and has_focus())
		ModernStyle.box(self, r, ModernStyle.CARD, 12 * u, ModernStyle.ACCENT if lit or _waiting == id else ModernStyle.CARD_EDGE, (2.0 if lit else 1.0) * u)
		ModernStyle.text(self, Rect2(r.position.x + 8 * u, r.position.y + 8 * u, w - 16 * u, 24 * u), KEYS[i][1], 18 * u, ModernStyle.ACCENT, 1)
		ModernStyle.text(self, Rect2(r.position.x + 8 * u, r.position.y + 32 * u, w - 16 * u, 22 * u), KEYS[i][2], 16 * u, ModernStyle.TEXT, 1)
		var names := PackedStringArray()
		for k in Settings.get_value("keys", id):
			names.append(OS.get_keycode_string(int(k)))
		ModernStyle.text(self, Rect2(r.position.x + 8 * u, r.position.y + 58 * u, w - 16 * u, 22 * u),
			"Press a key..." if _waiting == id else ("yours: " + ", ".join(names) if not names.is_empty() else "+ add your own key"), 14 * u,
			ModernStyle.ACCENT if _waiting == id else (ModernStyle.TEXT if not names.is_empty() else ModernStyle.DIM), 1)
		_areas.append([id, r])
	var line := OTHERS
	if _waiting == "pad":
		line = "Press the pad button to use as fire  (Esc: leave it as it is)"
	elif _waiting != "":
		line = "Press the key to add for %s  (Backspace: clear your keys, Esc: leave them)" % _waiting
	elif _note != "":
		line = _note
	ModernStyle.text(self, Rect2(m, 582 * u, size.x - 2 * m, 26 * u), line, 16 * u, ModernStyle.ACCENT if line != OTHERS else ModernStyle.DIM, 1)
	var bw := 260 * u
	var bh := 52 * u
	var by := size.y - 84 * u
	for b in [["pad", "SET FIRE BUTTON", Rect2(size.x / 2.0 - bw - 12 * u, by, bw, bh)], ["back", "BACK", Rect2(size.x / 2.0 + 12 * u, by, bw, bh)]]:
		ModernStyle.button(self, b[2], b[1], u, _hover == b[0] or (_focus == b[0] and has_focus()), b[0] == "back")
		_areas.append([b[0], b[2]])


func _press(id: String) -> void:
	_note = ""
	if id == "back":
		back.emit()
	elif id == "pad" and Input.get_connected_joypads().is_empty():
		_note = "Connect a pad first"
	elif id != "":
		_waiting = id
	queue_redraw()


## While a key or pad button is being chosen, it goes here first, before the menus see it.
func _input(event: InputEvent) -> void:
	if _waiting == "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if _waiting != "pad":
			var keys: Array = Settings.get_value("keys", _waiting).duplicate()
			if event.physical_keycode == KEY_BACKSPACE:
				keys.clear()
			elif event.physical_keycode != KEY_ESCAPE and not keys.has(event.physical_keycode):
				keys.append(event.physical_keycode)
			Settings.set_value("keys", _waiting, keys)
		if _waiting != "pad" or event.physical_keycode == KEY_ESCAPE:
			_waiting = ""
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton:
		if event.pressed:
			if _waiting == "pad":
				Settings.set_pad_fire(event.device, event.button_index)
				_note = "Fire button set"
			_waiting = ""
		get_viewport().set_input_as_handled()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _hit(event.position)
		if h != _hover:
			_hover = h
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_waiting = ""
		_press(_hit(event.position))
		accept_event()
	elif event.is_action_pressed("ui_cancel"):
		back.emit()
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		_press(_focus)
		accept_event()
	else:
		for a in ["ui_left", "ui_right", "ui_up", "ui_down"]:
			if event.is_action_pressed(a):
				_move(a)
				accept_event()
				return


func _move(action: String) -> void:
	var ids := KEYS.map(func(k): return k[0])
	var row := ids if _focus in ids else ["pad", "back"]
	var i := row.find(_focus)
	match action:
		"ui_left": _focus = row[maxi(i - 1, 0)]
		"ui_right": _focus = row[mini(i + 1, row.size() - 1)]
		"ui_up": _focus = ids[[1, 3][i]] if row.size() == 2 else _focus
		"ui_down": _focus = ("pad" if i < 2 else "back") if row.size() > 2 else _focus
	_hover = ""
	queue_redraw()


func _hit(p: Vector2) -> String:
	for a in _areas:
		if (a[1] as Rect2).has_point(p):
			return a[0]
	return ""
