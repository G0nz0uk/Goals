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
var _born := 0.0            # v2 animation (ModernStyle.enter, glide): when the menu opened
var _glow := Rect2()
var _ball: Texture2D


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
	_born = ModernStyle.clock()
	var img := Ilbm.decode(OriginalBinary.file("adiball.iff"))
	if img.ok():
		var image := img.to_image(true, 999)
		var key := image.get_pixel(0, 0)
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x, y).is_equal_approx(key):
					image.set_pixel(x, y, Color(0, 0, 0, 0))
		_ball = ImageTexture.create_from_image(image)
	grab_focus.call_deferred()


func _draw() -> void:
	var u := ModernStyle.unit(size)
	ModernStyle.page(self, size)
	var logo := ModernStyle.logo()
	var top := 60 * u
	if logo:
		var h := 150 * u
		var w := h * logo.get_width() / float(logo.get_height())
		# v2 animation: the logo drops in, then floats gently.
		var drop := (1.0 - ModernStyle.enter(0, _born - 0.1)) * -40 * u
		var float_y := sin(ModernStyle.clock() * 1.6) * 3 * u if ModernStyle.animated() else 0.0
		draw_texture_rect(logo, Rect2((size.x - w) / 2.0, top + drop + float_y, w, h), false, Color(1, 1, 1, ModernStyle.enter(0, _born - 0.1)))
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
	var lit_i := _hover if _hover >= 0 else _focus
	for i in _faces.size():
		var lit := i == lit_i
		# v2 animation: the buttons slide in one after another, from their own side.
		var p := ModernStyle.enter(i + 2, _born)
		var side := -1.0 if ITEMS[i][2] == 0 else 1.0
		draw_set_transform(Vector2(side * (1.0 - p) * 60 * u, 0))
		ModernStyle.button(self, _faces[i][1], _labels.get(_faces[i][0], ""), u, lit, lit)
		draw_set_transform(Vector2.ZERO)
	# The highlight glides to the chosen button.
	if lit_i >= 0 and lit_i < _faces.size() and ModernStyle.animated():
		_glow = ModernStyle.glide(_glow, _faces[lit_i][1])
		ModernStyle.box(self, _glow.grow(4 * u), Color(0, 0, 0, 0), 11 * u, Color(ModernStyle.ACCENT, 0.55), 2 * u)
	# Now and then a ball rolls along the bottom of the page.
	if _ball and ModernStyle.animated():
		var period := 16.0
		var t := fmod(ModernStyle.clock() - _born + 3.0, period)
		if t < 5.0:
			var d := 34 * u
			var x := -d + (size.x + 2 * d) * (t / 5.0)
			var bounce := absf(sin(t * 3.2)) * 18 * u * maxf(0.0, 1.0 - t / 4.0)
			var y := size.y - 70 * u - bounce
			draw_set_transform(Vector2(x, y), x / (d / 2.0), Vector2.ONE * (d / _ball.get_width()))
			draw_texture(_ball, -_ball.get_size() / 2.0)
			draw_set_transform(Vector2.ZERO)
			draw_circle(Vector2(x, size.y - 70 * u + d / 2.0), d * 0.35 * (1.0 - bounce / (40 * u)), Color(0, 0, 0, 0.25))
	ModernStyle.text(self, Rect2(0, size.y - 40 * u, size.x - 24 * u, 24 * u), GameData.TITLE.to_upper() + " " + GameData.version() + "  ·  A FAN-MADE PORT WRITTEN BY CLAUDE  ·  F10 EXTRAS", 14 * u, ModernStyle.DIM, 2)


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
