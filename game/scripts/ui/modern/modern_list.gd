extends Control
## The modern style's list screen (ModernStyle): the same use as the original-style c26_list.gd
## (title, text rows or a table, footer, buttons and top buttons, chosen / row_chosen), drawn at
## the window's resolution: a title bar, a card of rows that scrolls (wheel, arrows, the scroll
## bar), the player's club tinted, and a bar of buttons. Mouse with the normal cursor; keys and
## pad move a highlight over the buttons (left/right) and, for choosable rows, the rows (up/down).

signal chosen(id: String)
signal row_chosen(index: int)
## v2 typed search (2026/27 transfers): while `typing`, letters, digits and spaces go into
## search_text (Backspace deletes, Enter or Escape stops typing); search_changed after each change
## and on stopping.
signal search_changed(text: String)
var typing := false
var search_text := ""

const COLS := ["POS", "TEAM", "P", "W", "D", "L", "GF", "GA", "PTS"]

var title := ""
var subtitle := ""
var rows: Array = []
var table := false
var selectable := false
var footer: Array = []
var buttons: Array = []
var top_buttons: Array = []
var scroll := 0

var _hover_button := -1
var _focus_button := 0
var _hover_row := -1
var _focus_row := -1
var _faces: Array = []     # [[id, Rect2, text, primary]]
var _u := 1.0
var _card := Rect2()
var _row_h := 30.0
var _want_row := -1
var _born := 0.0            # v2 animation (ModernStyle.enter, glide)
var _glow := Rect2()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	resized.connect(queue_redraw)
	_born = ModernStyle.clock()
	grab_focus.call_deferred()
	if selectable:
		_focus_row = _next_choosable(-1, 1)
	queue_redraw()


func _layout() -> void:
	_u = ModernStyle.unit(size)
	var w := minf(size.x - 80 * _u, 1100 * _u)
	var x := (size.x - w) / 2.0
	var top := 110 * _u
	var bar_h := 64 * _u
	var bottom := size.y - 40 * _u - bar_h - (24 * _u * footer.size() if not footer.is_empty() else 0.0)
	_card = Rect2(x, top, w, bottom - top - 16 * _u)
	_row_h = 34 * _u
	_faces = []
	var all: Array = []
	for b in top_buttons:
		all.append([b[0], b[1], true])
	for b in buttons:
		all.append([b[0], b[1], false])
	var gap := 12 * _u
	var bw := minf(220 * _u, (w - gap * (all.size() - 1)) / maxf(all.size(), 1))
	var total := bw * all.size() + gap * (all.size() - 1)
	var bx := (size.x - total) / 2.0
	for i in all.size():
		_faces.append([all[i][0], Rect2(bx + i * (bw + gap), size.y - 40 * _u - bar_h + 8 * _u, bw, bar_h - 16 * _u), all[i][1], all[i][2]])
	_focus_button = clampi(_focus_button, 0, maxi(_faces.size() - 1, 0))


func visible_rows() -> int:
	var head := _row_h if table else 0.0
	return maxi(int((_card.size.y - 16 * _u - head) / _row_h), 1)


func _rows_top() -> float:
	return _card.position.y + 8 * _u + (_row_h if table else 0.0)


func _draw() -> void:
	_layout()
	if _want_row >= 0 and size.y > 0:
		scroll = clampi(_want_row - 2, 0, maxi(rows.size() - visible_rows(), 0))
		_want_row = -1
	ModernStyle.page(self, size)
	# Title bar.
	ModernStyle.text(self, Rect2(_card.position.x, 22 * _u, _card.size.x, 44 * _u), title, 36 * _u, ModernStyle.TEXT, 0)
	if subtitle != "":
		ModernStyle.text(self, Rect2(_card.position.x, 64 * _u, _card.size.x, 24 * _u), _nice(subtitle, false), 18 * _u, ModernStyle.DIM, 0)
	draw_rect(Rect2(_card.position.x, 94 * _u, 64 * _u, 3 * _u), ModernStyle.ACCENT)
	ModernStyle.box(self, _card, ModernStyle.CARD, 14 * _u, ModernStyle.CARD_EDGE, 1.0)
	var inner := _card.grow_individual(-16 * _u, 0, -28 * _u, 0)
	var cols := _columns(inner)
	if table:
		var hy := _card.position.y + 8 * _u
		for c in COLS.size():
			ModernStyle.text(self, Rect2(cols[c].x, hy, cols[c].y, _row_h), COLS[c], 15 * _u, ModernStyle.DIM, 0 if c == 1 else 1)
	var n := visible_rows()
	for i in mini(n, rows.size() - scroll):
		var k := i + scroll
		var row: Dictionary = rows[k]
		var r := Rect2(inner.position.x - 6 * _u, _rows_top() + i * _row_h, inner.size.x + 12 * _u, _row_h - 3 * _u)
		# v2 animation: the rows ripple in from the left as the page opens.
		draw_set_transform(Vector2((1.0 - ModernStyle.enter(i, _born)) * -28 * _u, 0))
		var heading: bool = row.get("heading", false)
		if heading:
			ModernStyle.box(self, r, ModernStyle.HEADING, 6 * _u)
		elif row.get("mine", false):
			ModernStyle.box(self, r, ModernStyle.MINE, 6 * _u)
		elif selectable and (k == _hover_row or k == _focus_row):
			ModernStyle.box(self, r, ModernStyle.ROW_HOVER, 6 * _u, ModernStyle.ACCENT if k == _focus_row else Color(0, 0, 0, 0), 1.5 * _u if k == _focus_row else 0.0)
		elif k % 2 == 0:
			ModernStyle.box(self, r, ModernStyle.ROW, 6 * _u)
		if table:
			for c in COLS.size():
				var cell := Rect2(cols[c].x, r.position.y, cols[c].y, r.size.y)
				if c == 0 and ModernStyle.ZONES.has(row.get("zone", "")):
					draw_rect(Rect2(r.position.x, r.position.y + 5 * _u, 4 * _u, r.size.y - 10 * _u), ModernStyle.ZONES[row.zone])
				var bold := c == 8
				ModernStyle.text(self, cell, _nice(str(row.cells[c]), false) if c == 1 else str(row.cells[c]), (19 if bold else 18) * _u, ModernStyle.TEXT if c == 1 or bold else ModernStyle.DIM if c == 0 else ModernStyle.TEXT, 0 if c == 1 else 1)
		elif row.get("small", false):  # a detail under the row above (a result's scorers)
			ModernStyle.text(self, r.grow_individual(-12 * _u, 0, -12 * _u, 0), String(row.text), 15 * _u, ModernStyle.DIM, 0)
		else:
			ModernStyle.text(self, r.grow_individual(-12 * _u, 0, -12 * _u, 0), _nice(String(row.text), heading), (17 if heading else 18) * _u,
				ModernStyle.TEXT if not heading else Color(1, 1, 1, 0.92), 0)
	draw_set_transform(Vector2.ZERO)
	# Scroll bar.
	if rows.size() > n:
		var track := Rect2(_card.end.x - 16 * _u, _card.position.y + 12 * _u, 5 * _u, _card.size.y - 24 * _u)
		ModernStyle.box(self, track, Color(1, 1, 1, 0.06), 3 * _u)
		var h := maxf(track.size.y * n / rows.size(), 24 * _u)
		var y := track.position.y + (track.size.y - h) * scroll / maxf(rows.size() - n, 1)
		ModernStyle.box(self, Rect2(track.position.x, y, track.size.x, h), Color(1, 1, 1, 0.35), 3 * _u)
	for i in footer.size():
		ModernStyle.text(self, Rect2(_card.position.x, _card.end.y + 10 * _u + i * 24 * _u, _card.size.x, 22 * _u), _nice(String(footer[i]), false), 16 * _u, ModernStyle.DIM, 1)
	var glow_to := Rect2()
	for i in _faces.size():
		var f: Array = _faces[i]
		var lit := i == _hover_button or (has_focus() and i == _focus_button and _focus_row < 0)
		draw_set_transform(Vector2(0, (1.0 - ModernStyle.enter(i + 4, _born)) * 24 * _u))
		ModernStyle.button(self, f[1], _nice(String(f[2]), true), _u, lit, f[3])
		draw_set_transform(Vector2.ZERO)
		if lit:
			glow_to = f[1]
	# The highlight glides between the buttons.
	if glow_to.size != Vector2.ZERO and ModernStyle.animated():
		_glow = ModernStyle.glide(_glow, glow_to)
		ModernStyle.box(self, _glow.grow(4 * _u), Color(0, 0, 0, 0), 11 * _u, Color(ModernStyle.ACCENT, 0.5), 2 * _u)


## Words as the modern style shows them: headings and buttons in capitals, other rows in
## title case ("ARSENAL 2 BARNET 1" -> "Arsenal 2 Barnet 1"); abbreviations (FA, EFL, AET, AFC,
## H/A ...) stay in capitals, small words (of, v, from, pts ...) go lower case.
const KEEP := ["FA", "EFL", "AET", "AFC", "FC", "H", "A", "P", "MK", "QPR", "EFC", "II", "III"]
const SMALL := ["OF", "V", "FROM", "AND", "IN", "AT", "PTS", "THE", "TO", "ON"]


static func _nice(s: String, caps: bool) -> String:
	if caps:
		return s.to_upper()
	if s != s.to_upper():
		return s   # already written in ordinary case (v2's newer screens)
	var out := []
	for w in s.split(" "):
		var lead := ""
		while w.length() > 0 and not (w[0].to_upper() != w[0].to_lower() or w[0].is_valid_int()):
			lead += w[0]
			w = w.substr(1)
		var core := w.rstrip(",:;)")
		var tail := w.substr(core.length())
		if core.to_upper() in KEEP:
			core = core.to_upper()
		elif core.to_upper() in SMALL and not out.is_empty():
			core = core.to_lower()
		elif core.length() > 0:
			# Each part after a full stop, hyphen or apostrophe too: "M.FERNANDES" -> "M.Fernandes".
			var out_core := ""
			var start := true
			for ch in core:
				out_core += ch.to_upper() if start else ch.to_lower()
				start = ch in ".-'"
			core = out_core
		out.append(lead + core + tail)
	return " ".join(out)


## Column x and width for the table.
func _columns(inner: Rect2) -> Array:
	var narrow := 52 * _u
	var team := inner.size.x - narrow * 8
	var out := [Vector2(inner.position.x, narrow), Vector2(inner.position.x + narrow, team)]
	for c in 7:
		out.append(Vector2(inner.position.x + narrow + team + c * narrow, narrow))
	return out


func scroll_by(d: int) -> void:
	scroll = clampi(scroll + d, 0, maxi(rows.size() - visible_rows(), 0))
	queue_redraw()


## Scrolls so row i shows near the top (once the screen has its size).
func show_row(i: int) -> void:
	_want_row = i
	queue_redraw()


func _row_at(p: Vector2) -> int:
	if not _card.has_point(p) or p.y < _rows_top():
		return -1
	var i := int((p.y - _rows_top()) / _row_h)
	return i + scroll if i < visible_rows() and i + scroll < rows.size() else -1


func _next_choosable(from: int, d: int) -> int:
	var i := from + d
	while i >= 0 and i < rows.size():
		if not rows[i].get("heading", false):
			return i
		i += d
	return from


func _gui_input(event: InputEvent) -> void:
	if typing and event is InputEventKey and event.pressed:
		if event.keycode == KEY_BACKSPACE:
			search_text = search_text.left(-1)
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			typing = false
		elif event.unicode >= 32 and search_text.length() < 24:
			search_text += char(event.unicode).to_upper()
		else:
			return
		accept_event()
		search_changed.emit(search_text)
		return
	if event is InputEventMouseMotion:
		var h := _hit(event.position)
		var r := _row_at(event.position) if selectable else -1
		if h != _hover_button or r != _hover_row:
			_hover_button = h
			_hover_row = r
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll_by(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var h := _hit(event.position)
			if h >= 0:
				chosen.emit(_faces[h][0])
			elif selectable:
				var r := _row_at(event.position)
				if r >= 0 and not rows[r].get("heading", false):
					row_chosen.emit(r)


func _unhandled_key_input(event: InputEvent) -> void:
	_keys(event)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_keys(event)


func _keys(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var handled := true
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		var d := 1 if event.is_action_pressed("ui_down") else -1
		if selectable and _focus_row >= 0:
			_focus_row = _next_choosable(_focus_row, d)
			if _focus_row < scroll or _focus_row >= scroll + visible_rows():
				scroll_by(d)
		elif selectable and d < 0:
			_focus_row = _next_choosable(rows.size(), -1)
			scroll = maxi(rows.size() - visible_rows(), 0)
		else:
			scroll_by(d * (1 if not table else 1))
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		_focus_row = -1
		_focus_button = posmod(_focus_button + (1 if event.is_action_pressed("ui_right") else -1), maxi(_faces.size(), 1))
	elif event.is_action_pressed("ui_page_down") or event.is_action_pressed("ui_page_up"):
		scroll_by(visible_rows() * (1 if event.is_action_pressed("ui_page_down") else -1))
	elif event.is_action_pressed("ui_accept"):
		if selectable and _focus_row >= 0:
			row_chosen.emit(_focus_row)
		elif not _faces.is_empty():
			chosen.emit(_faces[_focus_button][0])
	elif event.is_action_pressed("ui_cancel"):
		chosen.emit("exit")
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()
		queue_redraw()


func _hit(p: Vector2) -> int:
	for i in _faces.size():
		if (_faces[i][1] as Rect2).has_point(p):
			return i
	return -1
