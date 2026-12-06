extends Control
## The modern style's main menu (ModernStyle): the Goal! logo from the player's disk, then the
## same choices as the original's main menu (amiga/main_menu.gd, the game's own words from
## text.eng) in a column of large buttons, the career beside them, and v2's extras. Mouse with
## the normal cursor; up/down (keys, pad) move the highlight, fire chooses.

signal activated(id: String)

## [id, words (text.eng MainMenu), group]
const ITEMS := [
	["single", "Single Match", 0], ["league", "League", 0], ["cup", "Cup", 0], ["intl", "International", 0], ["career", "Career", 0],
	["practice", "Practice", 0], ["arcade", "Arcade Challenge", 0],
	["replays", "Action Replays", 1], ["edit", "Edit Teams", 1], ["options", "Options", 1],
	["extras", "Extras", 1],
]

var _labels := {}
var _faces: Array = []
var _focus := 0
var _hover := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	resized.connect(queue_redraw)
	var words: PackedStringArray = GameText.decode(OriginalBinary.file("text.eng")).sections.get("MainMenu", PackedStringArray())
	for it in ITEMS:
		var t: String = it[1]
		for w in words:
			if w.to_lower() == t.to_lower():
				t = w
		_labels[it[0]] = t.to_upper()
	grab_focus.call_deferred()


func _draw() -> void:
	var u := ModernStyle.unit(size)
	ModernStyle.page(self, size)
	var logo := ModernStyle.logo()
	var top := 60 * u
	if logo:
		var h := 150 * u
		var w := h * logo.get_width() / float(logo.get_height())
		draw_texture_rect(logo, Rect2((size.x - w) / 2.0, top, w, h), false)
		top += h + 30 * u
	# Two columns: play (left), the rest (right).
	var bw := 340 * u
	var bh := 52 * u
	var gap := 12 * u
	var cx := size.x / 2.0
	_faces = []
	var counts := [0, 0]
	for it in ITEMS:
		var g: int = it[2]
		var x := cx - bw - 12 * u if g == 0 else cx + 12 * u
		_faces.append([it[0], Rect2(x, top + counts[g] * (bh + gap), bw, bh)])
		counts[g] += 1
	for i in _faces.size():
		var lit := i == _hover or (_hover < 0 and i == _focus)
		ModernStyle.button(self, _faces[i][1], _labels.get(_faces[i][0], ""), u, lit, lit)
	ModernStyle.text(self, Rect2(0, size.y - 40 * u, size.x - 24 * u, 24 * u), "GOAL! V2  ·  F10 EXTRAS", 14 * u, ModernStyle.DIM, 2)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _hit(event.position)
		if h != _hover:
			_hover = h
			if h >= 0:
				_focus = h
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var h := _hit(event.position)
		if h >= 0:
			activated.emit(_faces[h][0])


func _unhandled_key_input(event: InputEvent) -> void:
	_keys(event)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_keys(event)


func _keys(event: InputEvent) -> void:
	if not is_visible_in_tree() or _faces.is_empty():
		return
	var n := _faces.size()
	var left := ITEMS.filter(func(it): return it[2] == 0).size()
	var handled := true
	if event.is_action_pressed("ui_down"):
		_focus = (_focus + 1) % n
	elif event.is_action_pressed("ui_up"):
		_focus = posmod(_focus - 1, n)
	elif event.is_action_pressed("ui_right") and _focus < left:
		_focus = mini(_focus + left, n - 1)
	elif event.is_action_pressed("ui_left") and _focus >= left:
		_focus = mini(_focus - left, left - 1)
	elif event.is_action_pressed("ui_accept"):
		activated.emit(_faces[_focus][0])
	else:
		handled = false
	if handled:
		_hover = -1
		get_viewport().set_input_as_handled()
		queue_redraw()


func _hit(p: Vector2) -> int:
	for i in _faces.size():
		if (_faces[i][1] as Rect2).has_point(p):
			return i
	return -1
