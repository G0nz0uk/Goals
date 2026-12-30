extends Control
## The modern style's choice menu (owner, 5 Dec: "make the menus look even better"): a title,
## then the choices as wide cards, each with a line saying what it does or what is saved (the
## league in progress, the career's club and season). Used for the LEAGUE and CAREER menus in
## the modern menu style; the original-style menu (amiga/league_menu.gd) stays for ORIGINAL.
## Mouse, or up/down and fire; Escape chooses "exit".

signal chosen(id: String)

var title := ""
var subtitle := ""
## [{id, text, detail, primary (bool), enabled (bool, default true)}]
var items: Array = []

var _u := 1.0
var _faces: Array = []     # [[i, Rect2]]
var _focus := 0
var start_focus := 0        # the item lit when the menu opens (a toggle item re-shows the menu)
var _hover := -1
var _born := 0.0            # v2 animation (ModernStyle.enter, glide)
var _glow := Rect2()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	resized.connect(queue_redraw)
	_born = ModernStyle.clock()
	_focus = clampi(start_focus, 0, maxi(items.size() - 1, 0))
	while _focus < items.size() - 1 and not _enabled(_focus):
		_focus += 1
	grab_focus.call_deferred()


func _enabled(i: int) -> bool:
	return bool(items[i].get("enabled", true))


func _draw() -> void:
	_u = ModernStyle.unit(size)
	var u := _u
	ModernStyle.page(self, size)
	var m := 40 * u
	ModernStyle.text(self, Rect2(m, 30 * u, size.x - 2 * m, 46 * u), title, 36 * u, ModernStyle.TEXT, 0)
	if subtitle != "":
		ModernStyle.text(self, Rect2(m, 74 * u, size.x - 2 * m, 24 * u), subtitle, 18 * u, ModernStyle.DIM, 0)
	draw_rect(Rect2(m, 102 * u, 64 * u, 3 * u), ModernStyle.ACCENT)
	var w := minf(size.x - 2 * m, 760 * u)
	var gap := 14 * u if items.size() <= 5 else 10 * u
	var h := clampf((size.y - 160 * u) / maxf(items.size(), 1) - gap, 52 * u, 84 * u)
	var total := items.size() * (h + gap) - gap
	var y := maxf(130 * u, (size.y - total) / 2.0 + 20 * u)
	_faces = []
	var glow_to := Rect2()
	for i in items.size():
		var it: Dictionary = items[i]
		var r := Rect2((size.x - w) / 2.0, y + i * (h + gap), w, h)
		_faces.append([i, r])
		# v2 animation: the cards rise into place one after another.
		draw_set_transform(Vector2(0, (1.0 - ModernStyle.enter(i, _born)) * 36 * u))
		var on := _enabled(i)
		var lit := on and (i == _hover or (_hover < 0 and i == _focus and has_focus()))
		var primary: bool = it.get("primary", false) and on
		var fill := ModernStyle.CARD
		if primary:
			fill = ModernStyle.ACCENT_HOVER if lit else ModernStyle.ACCENT
		elif lit:
			fill = Color(0.12, 0.2, 0.15, 0.92)
		ModernStyle.box(self, r, fill, 14 * u, ModernStyle.ACCENT if lit and not primary else ModernStyle.CARD_EDGE, (2.0 if lit else 1.0) * u)
		var ink := ModernStyle.DARK_TEXT if primary else (ModernStyle.TEXT if on else Color(ModernStyle.DIM, 0.6))
		var detail := String(it.get("detail", ""))
		var k := h / (84 * u)   # smaller cards when there are many
		var text_r := Rect2(r.position.x + 28 * u, r.position.y + (12 * u * k if detail != "" else 0.0), r.size.x - 100 * u, (34 * u * k if detail != "" else r.size.y))
		ModernStyle.text(self, text_r, String(it.text), 24 * u * maxf(k, 0.85), ink, 0)
		if detail != "":
			ModernStyle.text(self, Rect2(text_r.position.x, r.position.y + 46 * u * k, text_r.size.x, 26 * u * k), detail, 16 * u * maxf(k, 0.9),
				Color(ModernStyle.DARK_TEXT, 0.75) if primary else Color(ModernStyle.DIM, 1.0 if on else 0.6), 0)
		if on:
			var nudge := sin(ModernStyle.clock() * 5.0) * 3 * u if lit and ModernStyle.animated() else 0.0
			ModernStyle._triangle(self, Vector2(r.end.x - 36 * u + nudge, r.get_center().y), 8 * u, 1, ink if lit or primary else Color(ink, 0.5))
		draw_set_transform(Vector2.ZERO)
		if lit:
			glow_to = r
	# The highlight glides to the chosen card.
	if glow_to.size != Vector2.ZERO and ModernStyle.animated():
		_glow = ModernStyle.glide(_glow, glow_to)
		ModernStyle.box(self, _glow.grow(4 * u), Color(0, 0, 0, 0), 17 * u, Color(ModernStyle.ACCENT, 0.45), 2 * u)


func _hit(p: Vector2) -> int:
	for f in _faces:
		if (f[1] as Rect2).has_point(p) and _enabled(f[0]):
			return f[0]
	return -1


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
			chosen.emit(items[h].id)
		accept_event()
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		var d := 1 if event.is_action_pressed("ui_down") else -1
		var i := _focus
		for k in items.size():
			i = posmod(i + d, items.size())
			if _enabled(i):
				break
		_focus = i
		_hover = -1
		queue_redraw()
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		if _focus < items.size() and _enabled(_focus):
			chosen.emit(items[_focus].id)
		accept_event()
	elif event.is_action_pressed("ui_cancel"):
		chosen.emit("exit")
		accept_event()
