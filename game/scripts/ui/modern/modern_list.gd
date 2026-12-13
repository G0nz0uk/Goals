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
var picked := ""            # v2: the top button of the view on show (drawn in the accent; the rest plain)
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
	for i in top_buttons.size():
		if top_buttons[i][0] == picked:
			_focus_button = i
	queue_redraw()


func _layout() -> void:
	_u = ModernStyle.unit(size)
	var w := minf(size.x - 80 * _u, 1100 * _u)
	var x := (size.x - w) / 2.0
	var top := 110 * _u
	var bar_h := 64 * _u
	var bottom := size.y - 40 * _u - bar_h - (24 * _u * footer.size() if not footer.is_empty() else 0.0)
	_card = Rect2(x, top, w, bottom - top - 16 * _u)
	# Result cards get taller rows and bigger text (andre, 13 Dec: World Cup scores "too small").
	_row_h = (42 if rows.any(func(r): return r is Dictionary and r.has("card")) else 34) * _u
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
		while scroll > 0 and rows[scroll].has("card") and not rows[scroll].get("first", false):
			scroll -= 1   # a result card's top, not its middle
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
		if _form_width() > 0:
			ModernStyle.text(self, Rect2(cols[8].x + cols[8].y, hy, _form_width(), _row_h), "FORM", 15 * _u, ModernStyle.DIM, 1)
	var n := visible_rows()
	for i in mini(n, rows.size() - scroll):
		var k := i + scroll
		var row: Dictionary = rows[k]
		var r := Rect2(inner.position.x - 6 * _u, _rows_top() + i * _row_h, inner.size.x + 12 * _u, _row_h - 3 * _u)
		# v2 animation: the rows ripple in from the left as the page opens.
		draw_set_transform(Vector2((1.0 - ModernStyle.enter(i, _born)) * -28 * _u, 0))
		var heading: bool = row.get("heading", false)
		if row.has("card"):
			_draw_card_row(row, r)
			continue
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
			if row.has("form"):
				_draw_form(row.form, Rect2(cols[8].x + cols[8].y, r.position.y, _form_width(), r.size.y))
		elif row.has("rank"):  # a players' table: position, name, team, number
			var rk: Array = row.rank
			var inn := r.grow_individual(-12 * _u, 0, -12 * _u, 0)
			ModernStyle.text(self, Rect2(inn.position.x, inn.position.y, 40 * _u, inn.size.y), str(rk[0]), 17 * _u, ModernStyle.DIM, 2)
			ModernStyle.text(self, Rect2(inn.position.x + 60 * _u, inn.position.y, inn.size.x * 0.45, inn.size.y), String(rk[1]), 18 * _u, ModernStyle.TEXT, 0)
			ModernStyle.text(self, Rect2(inn.position.x + 70 * _u + inn.size.x * 0.45, inn.position.y, inn.size.x * 0.4, inn.size.y), String(rk[2]), 17 * _u, ModernStyle.DIM, 0)
			ModernStyle.text(self, Rect2(inn.end.x - 70 * _u, inn.position.y, 70 * _u, inn.size.y), str(rk[3]), 20 * _u, ModernStyle.ACCENT, 2)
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
		ModernStyle.button(self, f[1], _nice(String(f[2]), true), _u, lit, f[3] and (picked == "" or f[0] == picked))
		draw_set_transform(Vector2.ZERO)
		if lit:
			glow_to = f[1]
	# The highlight glides between the buttons.
	if glow_to.size != Vector2.ZERO and ModernStyle.animated():
		_glow = ModernStyle.glide(_glow, glow_to)
		ModernStyle.box(self, _glow.grow(4 * _u), Color(0, 0, 0, 0), 11 * _u, Color(ModernStyle.ACCENT, 0.5), 2 * _u)


## v2 (owner, 6 Dec: "show scores better", like a results page): one row of a result card
## (MatchDetails.card_rows). "score": home name, the score either side of a bar, away name;
## "goals": the time note (FT, AET ...) in the middle and each side's scorers under its name;
## "cards": each side's bookings (a yellow or red card and the minute), the man of the match in
## the middle.
func _draw_card_row(row: Dictionary, r: Rect2) -> void:
	var m: Dictionary = row.m
	var first: bool = row.get("first", false)
	var last: bool = row.get("last", false)
	var bg := r
	bg.size.y = _row_h - (3 * _u if last else 0.0)
	ModernStyle.box_part(self, bg, ModernStyle.MINE if row.get("mine", false) else Color(1, 1, 1, 0.05), 8 * _u, first, last)
	var cx := r.get_center().x
	var mid := 74 * _u      # half the middle column
	var y := r.position.y
	var h := _row_h - 3 * _u
	var d: Dictionary = m.details
	match String(row.card):
		"score":
			var big := 25 * _u
			ModernStyle.text(self, Rect2(r.position.x + 16 * _u, y, cx - mid - r.position.x - 16 * _u, h), C26Teams.nice_name(String(m.home)), big, ModernStyle.TEXT, 2)
			ModernStyle.text(self, Rect2(cx + mid, y, r.end.x - cx - mid - 16 * _u, h), C26Teams.nice_name(String(m.away)), big, ModernStyle.TEXT, 0)
			if bool(m.played):
				ModernStyle.text(self, Rect2(cx - mid + 8 * _u, y - 2 * _u, mid - 18 * _u, h + 4 * _u), str(m.hg), 36 * _u, ModernStyle.TEXT, 2)
				draw_rect(Rect2(cx - 1 * _u, y + 6 * _u, 2 * _u, h - 10 * _u), ModernStyle.DIM)
				ModernStyle.text(self, Rect2(cx + 10 * _u, y - 2 * _u, mid - 18 * _u, h + 4 * _u), str(m.ag), 36 * _u, ModernStyle.TEXT, 0)
			else:
				ModernStyle.text(self, Rect2(cx - mid, y, mid * 2, h), "v", 18 * _u, ModernStyle.DIM, 1)
		"goals":
			ModernStyle.text(self, Rect2(cx - mid, y, mid * 2, h), String(m.note), 17 * _u, ModernStyle.ACCENT, 1)
			ModernStyle.text(self, Rect2(r.position.x + 16 * _u, y, cx - mid - r.position.x - 24 * _u, h), MatchDetails.side_goals(d, 0), 19 * _u, ModernStyle.TEXT, 2)
			ModernStyle.text(self, Rect2(cx + mid + 8 * _u, y, r.end.x - cx - mid - 24 * _u, h), MatchDetails.side_goals(d, 1), 19 * _u, ModernStyle.TEXT, 0)
		"cards":
			var motm: Array = d.get("motm", [])
			if not motm.is_empty():
				ModernStyle.text(self, Rect2(cx - mid, y, mid * 2, h), "MOTM " + C26View.scorer_name(String(motm[1])), 16 * _u, ModernStyle.DIM, 1)
			for side in 2:
				var items := (d.get("cards", []) as Array).filter(func(c): return int(c[0]) == side)
				_draw_bookings(items, side, Rect2(r.position.x + 16 * _u, y, cx - mid - r.position.x - 24 * _u, h) if side == 0
					else Rect2(cx + mid + 8 * _u, y, r.end.x - cx - mid - 24 * _u, h))


## A side's bookings in a row: a small yellow or red card, then "Rice 33'"; the home side's
## against the right edge of its half, the away side's from the left of its own.
func _draw_bookings(items: Array, side: int, area: Rect2) -> void:
	var f := ModernStyle.font()
	var px := int(17 * _u)
	var pieces := []
	var total := 0.0
	for c in items:
		var t := "%s %d'" % [C26View.scorer_name(String(c[1])), int(c[2])]
		var w := 10 * _u + 6 * _u + f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		pieces.append([t, bool(c[3]), w])
		total += w + 16 * _u
	total = maxf(total - 16 * _u, 0.0)
	var x := maxf(area.end.x - total, area.position.x) if side == 0 else area.position.x
	for pc in pieces:
		if x + float(pc[2]) > area.end.x + 1 or x < area.position.x - 1:
			break   # no room for more
		var card := Rect2(x, area.get_center().y - 7 * _u, 10 * _u, 14 * _u)
		ModernStyle.box(self, card, Color8(0xe0, 0x3c, 0x3c) if pc[1] else Color8(0xf5, 0xd0, 0x2a), 2 * _u)
		ModernStyle.text(self, Rect2(x + 16 * _u, area.position.y, float(pc[2]) - 16 * _u + 2 * _u, area.size.y), String(pc[0]), 17 * _u, ModernStyle.DIM, 0)
		x += float(pc[2]) + 16 * _u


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
	var team := inner.size.x - narrow * 8 - _form_width()
	var out := [Vector2(inner.position.x, narrow), Vector2(inner.position.x + narrow, team)]
	for c in 7:
		out.append(Vector2(inner.position.x + narrow + team + c * narrow, narrow))
	return out


## v2 (andre, 13 Dec, as the BBC's table): the last five results after the points, oldest first,
## each a small box: W green, D grey, L red. Only for tables whose rows carry "form".
const FORM_COLOURS := {"W": Color8(0x1e, 0x8c, 0x2a), "D": Color8(0x6a, 0x6a, 0x6a), "L": Color8(0xd8, 0x2a, 0x4a)}


func _form_width() -> float:
	return 170 * _u if table and rows.any(func(r): return r is Dictionary and r.has("form")) else 0.0


func _draw_form(form: Array, area: Rect2) -> void:
	var box := minf(24 * _u, area.size.y - 6 * _u)
	var gap := 5 * _u
	var x := area.position.x + (area.size.x - (box + gap) * C26Table.FORM + gap) / 2.0
	for i in form.size():
		var b := Rect2(x + i * (box + gap), area.get_center().y - box / 2.0, box, box)
		ModernStyle.box(self, b, FORM_COLOURS.get(String(form[i]), ModernStyle.DIM), 3 * _u)
		ModernStyle.text(self, b, String(form[i]), 14 * _u, Color.WHITE, 1)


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
