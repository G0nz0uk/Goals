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
## v2 (owner, 13 Dec: "these menus are horrible", the career's one-line lists): a table of any
## columns. Each {title, w (share of the width) or px (fixed, at 1x), align 0 left 1 centre 2
## right}; each row's "cells" one per column: a String, or a Dictionary with "text" (and
## "colour", "dim", "bold"), "pos" (a position badge: G D M F), "rating" (a coloured chip),
## "icon" (a texture before the text: a shirt or a flag), "who" (PlayerFaces.who: his head and his country's flag before the
## text) or "bar" (0-1, a strength bar).
var columns: Array = []
## v2 (owner, 13 Dec: "make this a drop down selection" for OTHER DIVISION): a button whose id
## is a key here opens a list of its options over the page; choosing one emits chosen("id:n").
## {id: {options: [String], current: int}}; the button shows the current option.
var drops := {}
var _drop := ""            # the open drop-down's button id
var _drop_focus := 0
var _drop_hover := -1
var selectable := false
## v2 (the owner, 2 Jan 2027, the results page: "condensed ... highlight the result and see scorers, motm, red or yellow cards"): smaller
## rows, and a panel under them about the row the highlight is on, for rows with "m" (C26View.day_rows).
var compact := false
var details := false
const DETAILS_H := 106.0
var _details := Rect2()
var _shown := -1
var footer: Array = []
## v2 (owner, 18 Dec): a picture beside the rows (a club's ground, StadiumPicture), with a line under it.
var picture: Texture2D = null
var picture_note := ""
var who := {}   # v2 (owner, 24 Dec): the player the page is about (PlayerFaces.who), his head at the right of the title
var chart := {}   # v2 (owner, 21 Dec): a club's places through the season in the picture's spot (ModernChart)
var _mouse := Vector2(-1, -1)
var _picture := Rect2()
var buttons: Array = []
var top_buttons: Array = []
var picked := ""            # v2: the top button of the view on show (drawn in the accent; the rest plain)
var scroll := 0
var start_row := -1         # v2 (20 Dec): the row the highlight starts on (back from a player's page: where he was)

var _hover_button := -1
var _focus_button := 0
var _hover_row := -1
var _focus_row := -1
var _last_row := -1         # the row the highlight left for the buttons
var _faces: Array = []     # [[id, Rect2, text, primary, the size of its row's words]]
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
	_born = ModernStyle.clock() - (10.0 if start_row >= 0 else 0.0)   # coming back to a row: in place at once
	grab_focus.call_deferred()
	if selectable:
		_focus_row = _next_choosable(-1, 1)
		if start_row >= 0 and start_row < rows.size() and not rows[start_row].get("heading", false):
			_focus_row = start_row
			show_row(start_row)
	for i in top_buttons.size():
		if top_buttons[i][0] == picked:
			_focus_button = i
	if not _start.is_empty():
		_return_to(_start)
	queue_redraw()


## Where the highlight is, for a page drawn again after a choice or come back to (main.gd): the button's id, the row and how far
## the list is scrolled.
var _start := {}
func place() -> Dictionary:
	return {"id": String(_faces[_focus_button][0]) if _focus_button < _faces.size() else "", "row": _focus_row, "last": _last_row, "scroll": scroll, "title": title}


func go_to(where: Dictionary) -> void:
	_start = where


func _return_to(where: Dictionary) -> void:
	_layout()
	for i in _faces.size():
		if String(_faces[i][0]) == String(where.get("id", "")):
			_focus_button = i
	var same: bool = String(where.get("title", "")) == title
	var far := clampi(int(where.get("scroll", 0)), 0, maxi(rows.size() - visible_rows(), 0)) if same else 0
	if not selectable:
		if same and _want_row < 0:
			scroll = far
		return
	if start_row >= 0:
		return
	var row := int(where.get("row", -1))
	if row < 0:   # it was on a button
		_last_row = clampi(int(where.get("last", -1)), -1, rows.size() - 1) if same else -1
		_focus_row = -1
		scroll = far
	elif same and not rows.is_empty():
		row = mini(row, rows.size() - 1)
		_focus_row = row if not rows[row].get("heading", false) else _next_choosable(row, -1)
		scroll = far


## Redraw while the screen's items slide in (ModernStyle.enter), so they finish in place without
## waiting for input (seen in a screenshot, 13 Dec: the buttons stopped 24 px low).
func _process(_delta: float) -> void:
	if ModernStyle.animated() and ModernStyle.clock() - _born < 1.5:
		queue_redraw()


## Something beside the rows: a picture or a graph.
func _beside() -> bool:
	return picture != null or not chart.is_empty()


func _layout() -> void:
	_u = ModernStyle.unit(size)
	var w := minf(size.x - 80 * _u, (1100 if not _beside() else 1260) * _u)
	var x := (size.x - w) / 2.0
	var top := 110 * _u
	var bar_h := 64 * _u
	# v2 (13 Dec): the view's own choices (top_buttons: position, division, search ...) in a bar
	# under the title, the actions along the bottom (nine in one row were too small to read).
	var tool_h := 50 * _u if not top_buttons.is_empty() else 0.0
	top += tool_h
	var bottom := size.y - 40 * _u - bar_h - (24 * _u * footer.size() if not footer.is_empty() else 0.0)
	_card = Rect2(x, top, w, bottom - top - (16 if not details else 6) * _u)
	_details = Rect2()
	if details:
		_card.size.y -= (DETAILS_H + 8) * _u
		_details = Rect2(x, _card.end.y + 8 * _u, w, DETAILS_H * _u)
	_picture = Rect2()
	if _beside():
		_card.size.x = w * 0.46
		_picture = Rect2(_card.end.x + 16 * _u, top, w - _card.size.x - 16 * _u, _card.size.y)
	# Result cards get taller rows and bigger text (owner, 13 Dec: World Finals scores "too small").
	_row_h = (42 if rows.any(func(r): return r is Dictionary and r.has("card")) else 23.5 if compact else 34.0) * _u
	_faces = []
	var all: Array = []
	var gap := 12 * _u
	if not top_buttons.is_empty():
		var tops := ModernStyle.row(top_buttons.map(_label), w, gap, _u, 240 * _u)
		var at := x
		for i in top_buttons.size():
			_faces.append([top_buttons[i][0], Rect2(at, 104 * _u, tops.widths[i], 42 * _u), top_buttons[i][1], true, tops.px])
			at += tops.widths[i] + gap
	for b in buttons:
		all.append([b[0], b[1], false])
	var row := ModernStyle.row(all.map(_label), w, gap, _u, 220 * _u)
	var bx: float = (size.x - row.widths.reduce(func(a, b): return a + b, 0.0) - gap * (all.size() - 1)) / 2.0
	for i in all.size():
		_faces.append([all[i][0], Rect2(bx, size.y - 40 * _u - bar_h + 8 * _u, row.widths[i], bar_h - 16 * _u), all[i][1], all[i][2], row.px])
		bx += row.widths[i] + gap
	if not _faces.is_empty():   # the bar above the rows and the one below: one size for both
		var px: float = _faces.map(func(f): return f[4]).min()
		for f in _faces:
			f[4] = px
	_focus_button = clampi(_focus_button, 0, maxi(_faces.size() - 1, 0))


## What a button says ([id, text ...]): a drop-down's choice, or its own words.
func _label(b: Array) -> String:
	if not drops.has(b[0]):
		return _nice(String(b[1]), true)
	var dd: Dictionary = drops[b[0]]
	return _nice(String(dd.options[clampi(int(dd.get("current", 0)), 0, (dd.options as Array).size() - 1)]) + "  ▾", true)


func _headed() -> bool:
	return table or columns.any(func(c): return String(c.get("title", "")) != "")


func visible_rows() -> int:
	var head := _row_h if _headed() else 0.0
	return maxi(int((_card.size.y - 16 * _u - head) / _row_h), 1)


func _rows_top() -> float:
	return _card.position.y + 8 * _u + (_row_h if _headed() else 0.0)


func _draw() -> void:
	_layout()
	if details:
		if _focus_row >= 0:
			_shown = _focus_row
		elif _shown < 0:   # the highlight came back to a button
			_shown = _last_row if _last_row >= 0 and _last_row < rows.size() else _next_choosable(-1, 1)
	if _want_row >= 0 and size.y > 0:
		scroll = clampi(_want_row - 2, 0, maxi(rows.size() - visible_rows(), 0))
		while scroll > 0 and rows[scroll].has("card") and not rows[scroll].get("first", false):
			scroll -= 1   # a result card's top, not its middle
		_want_row = -1
	ModernStyle.page(self, size)
	# Title bar.
	var wide := _card.size.x if not _beside() else _picture.end.x - _card.position.x
	ModernStyle.text(self, Rect2(_card.position.x, 22 * _u, wide, 44 * _u), title, 36 * _u, ModernStyle.TEXT, 0)
	if not who.is_empty():
		var head := PlayerFaces.of(who)
		var right := _card.position.x + wide
		if head:
			draw_texture_rect(head, Rect2(right - 96 * _u, 18 * _u, 96 * _u, 78 * _u), false)
			right -= 112 * _u
		if String(who.nation) != "":
			Nations.draw_flag(self, Rect2(right - 60 * _u, 38 * _u, 60 * _u, 40 * _u), String(who.nation))
	if subtitle != "":
		ModernStyle.text(self, Rect2(_card.position.x, 64 * _u, _card.size.x, 24 * _u), _nice(subtitle, false), 18 * _u, ModernStyle.DIM, 0)
	draw_rect(Rect2(_card.position.x, 94 * _u, 64 * _u, 3 * _u), ModernStyle.ACCENT)
	ModernStyle.box(self, _card, ModernStyle.CARD, 14 * _u, ModernStyle.CARD_EDGE, 1.0)
	if not chart.is_empty():
		ModernChart.draw(self, _picture, chart, _u, _mouse)
	elif picture != null:
		ModernStyle.box(self, _picture, ModernStyle.CARD, 14 * _u, ModernStyle.CARD_EDGE, 1.0)
		ModernStyle.fit(self, picture, _picture.grow_individual(-14 * _u, -14 * _u, -14 * _u, (-14 if picture_note == "" else -44) * _u))
		ModernStyle.text(self, Rect2(_picture.position.x + 14 * _u, _picture.end.y - 38 * _u, _picture.size.x - 28 * _u, 26 * _u), picture_note, 16 * _u, ModernStyle.DIM, 1)
	var inner := _card.grow_individual(-16 * _u, 0, -28 * _u, 0)
	var cols := _columns(inner)
	if table:
		var hy := _card.position.y + 8 * _u
		for c in COLS.size():
			ModernStyle.text(self, Rect2(cols[c].x, hy, cols[c].y, _row_h), COLS[c], 15 * _u, ModernStyle.DIM, 0 if c == 1 else 1)
		if _form_width() > 0:
			ModernStyle.text(self, Rect2(cols[8].x + cols[8].y, hy, _form_width(), _row_h), "FORM", 15 * _u, ModernStyle.DIM, 1)
	var spans := _spans(inner) if not columns.is_empty() else []
	if not spans.is_empty() and _headed():
		var hy := _card.position.y + 8 * _u
		for c in columns.size():
			ModernStyle.text(self, Rect2(spans[c].x, hy, spans[c].y, _row_h), String(columns[c].get("title", "")), 14 * _u, ModernStyle.DIM, int(columns[c].get("align", 0)))
		draw_rect(Rect2(inner.position.x - 6 * _u, hy + _row_h - 3 * _u, inner.size.x + 12 * _u, 1 * _u), Color(1, 1, 1, 0.1))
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
		elif selectable and k == _hover_row and k != _focus_row:
			ModernStyle.box(self, r, ModernStyle.ROW_HOVER, 6 * _u)
		elif k % 2 == 0:
			ModernStyle.box(self, r, ModernStyle.ROW, 6 * _u)
		if selectable and k == _focus_row:   # plain to see on a small screen, on your own rows too (20 Dec: a thin line, and none there)
			ModernStyle.box(self, r, Color(ModernStyle.ACCENT, 0.3), 6 * _u, ModernStyle.ACCENT, 3 * _u)
		if table:
			for c in COLS.size():
				var cell := Rect2(cols[c].x, r.position.y, cols[c].y, r.size.y)
				if c == 0 and ModernStyle.ZONES.has(row.get("zone", "")):
					draw_rect(Rect2(r.position.x, r.position.y + 5 * _u, 4 * _u, r.size.y - 10 * _u), ModernStyle.ZONES[row.zone])
				var bold := c == 8
				ModernStyle.text(self, cell, _nice(str(row.cells[c]), false) if c == 1 else str(row.cells[c]), (19 if bold else 18) * _u, ModernStyle.TEXT if c == 1 or bold else ModernStyle.DIM if c == 0 else ModernStyle.TEXT, 0 if c == 1 else 1)
			if row.has("form"):
				_draw_form(row.form, Rect2(cols[8].x + cols[8].y, r.position.y, _form_width(), r.size.y))
		elif not spans.is_empty() and row.has("cells"):
			if ModernStyle.ZONES.has(row.get("zone", "")):   # 21 Dec: a squad's first eleven and substitutes
				draw_rect(Rect2(r.position.x, r.position.y + 3 * _u, 5 * _u, r.size.y - 6 * _u), ModernStyle.ZONES[row.zone])
			for c in mini(columns.size(), (row.cells as Array).size()):
				_draw_cell(row.cells[c], Rect2(spans[c].x, r.position.y, spans[c].y, r.size.y), int(columns[c].get("align", 0)), heading)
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
	if details:
		_draw_details(rows[_shown].get("m", {}) if _shown >= 0 and _shown < rows.size() else {})
	# Scroll bar.
	if rows.size() > n:
		var track := Rect2(_card.end.x - 16 * _u, _card.position.y + 12 * _u, 5 * _u, _card.size.y - 24 * _u)
		ModernStyle.box(self, track, Color(1, 1, 1, 0.06), 3 * _u)
		var h := maxf(track.size.y * n / rows.size(), 24 * _u)
		var y := track.position.y + (track.size.y - h) * scroll / maxf(rows.size() - n, 1)
		ModernStyle.box(self, Rect2(track.position.x, y, track.size.x, h), Color(1, 1, 1, 0.35), 3 * _u)
	if not footer.is_empty() and ModernStyle._busy:   # over a stadium picture the words were lost on the pitch
		ModernStyle.box(self, Rect2(_card.position.x, _card.end.y + 8 * _u, wide, footer.size() * 24 * _u + 2 * _u), Color(0.03, 0.07, 0.08, 0.72), 8 * _u)
	for i in footer.size():
		ModernStyle.text(self, Rect2(_card.position.x, _card.end.y + 10 * _u + i * 24 * _u, wide, 22 * _u), _nice(String(footer[i]), false), 16 * _u, ModernStyle.DIM, 1)
	var glow_to := Rect2()
	for i in _faces.size():
		var f: Array = _faces[i]
		var lit := i == _hover_button or (has_focus() and i == _focus_button and _focus_row < 0)
		draw_set_transform(Vector2(0, (1.0 - ModernStyle.enter(i + 4, _born)) * 24 * _u))
		ModernStyle.button(self, f[1], _label([f[0], f[2]]), _u, lit, f[3] and f[0] == picked, f[4])
		draw_set_transform(Vector2.ZERO)
		if lit:
			glow_to = f[1]
	# The highlight glides between the buttons.
	if glow_to.size != Vector2.ZERO and ModernStyle.animated():
		_glow = ModernStyle.glide(_glow, glow_to)
		ModernStyle.box(self, _glow.grow(4 * _u), Color(0, 0, 0, 0), 11 * _u, Color(ModernStyle.ACCENT, 0.5), 2 * _u)
	if preload("res://scripts/ui/hold_repeat.gd").pad:
		ModernStyle.text(self, Rect2(_card.position.x, size.y - 34 * _u, wide, 22 * _u), "A  Choose    ·    B  Back" + ("    ·    LB / RB  Page up and down" if rows.size() > n else ""), 14 * _u, ModernStyle.DIM, 1)
	if _drop != "":
		_draw_drop()


## How many options go in a column of the open drop-down: all, or for a list taller than the page (the leagues, 22 Dec) as many as
## fill the fewest columns evenly.
func _drop_rows() -> int:
	var n: int = (drops[_drop].options as Array).size()
	var fit := maxi(int((size.y - 60 * _u) / (40 * _u)), 1)
	return maxi(ceili(float(n) / ceili(float(n) / fit)), 1)


## The open drop-down: its options in a card above its button.
func _drop_rects() -> Array:
	var face: Rect2 = Rect2()
	for f in _faces:
		if f[0] == _drop:
			face = f[1]
	var opts: Array = drops[_drop].options
	var h := 40 * _u
	var rows := _drop_rows()
	var cols := maxi(ceili(float(opts.size()) / rows), 1)
	var one := maxf(face.size.x, 320 * _u) if cols == 1 else minf(300 * _u, (size.x - 40 * _u) / cols)
	var w := one * cols
	var top := maxf(face.position.y - 10 * _u - h * rows - 16 * _u, 20 * _u)
	var x := clampf(face.position.x + (face.size.x - w) / 2.0, 10 * _u, size.x - w - 10 * _u)
	var out := [Rect2(x, top, w, h * rows + 16 * _u)]
	for i in opts.size():
		@warning_ignore("integer_division")
		out.append(Rect2(x + 8 * _u + (i / rows) * one, top + 8 * _u + (i % rows) * h, one - 16 * _u, h - 4 * _u))
	return out


func _draw_drop() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
	var rs := _drop_rects()
	ModernStyle.box(self, rs[0], Color8(0x0c, 0x1c, 0x14), 12 * _u, ModernStyle.ACCENT, 1.5 * _u)
	var dd: Dictionary = drops[_drop]
	for i in (dd.options as Array).size():
		var r: Rect2 = rs[i + 1]
		var now := i == int(dd.get("current", 0))
		if i == _drop_focus or i == _drop_hover:
			ModernStyle.box(self, r, ModernStyle.ROW_HOVER, 6 * _u, ModernStyle.ACCENT if i == _drop_focus else Color(0, 0, 0, 0), 1.5 * _u)
		ModernStyle.text(self, r.grow_individual(-12 * _u, 0, -12 * _u, 0), _nice(String(dd.options[i]), false), 18 * _u,
			ModernStyle.ACCENT if now else ModernStyle.TEXT, 0)


func _press(id: String) -> void:
	if drops.has(id):
		_drop = id
		_drop_focus = int(drops[id].get("current", 0))
		_drop_hover = -1
		queue_redraw()
		return
	chosen.emit(id)


func _drop_pick(i: int) -> void:
	var id := _drop
	_drop = ""
	queue_redraw()
	if i >= 0:
		chosen.emit("%s:%d" % [id, i])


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
			for k in 2:   # v2 (28 Dec): whose flag, at the card's ends, where the teams come from anywhere
				var f: Texture2D = TeamCatalogue.flag(String(m.flags[k])) if m.has("flags") else null
				if f:
					draw_texture_rect(f, Rect2(r.position.x + 16 * _u if k == 0 else r.end.x - 52 * _u, y + (h - 24 * _u) / 2.0, 36 * _u, 24 * _u), false)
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


## The panel under the rows: the highlighted result's score, scorers, cards, man of the match and crowd.
func _draw_details(m: Dictionary) -> void:
	var r := _details
	ModernStyle.box(self, r, ModernStyle.CARD, 14 * _u, ModernStyle.CARD_EDGE, 1.0)
	if m.is_empty():
		return
	var d: Dictionary = m.details
	var mid := 120 * _u      # half the middle column
	var cx := r.get_center().x
	var left := Rect2(r.position.x + 16 * _u, r.position.y + 5 * _u, r.size.x / 2.0 - mid - 24 * _u, 30 * _u)
	var right := Rect2(cx + mid + 8 * _u, left.position.y, left.size.x, left.size.y)
	var centre := Rect2(cx - mid, left.position.y, mid * 2.0, left.size.y)
	ModernStyle.text(self, left, _nice(String(m.home), false), 22 * _u, ModernStyle.TEXT, 2)
	ModernStyle.text(self, right, _nice(String(m.away), false), 22 * _u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, centre, "%d - %d" % [m.hg, m.ag], 26 * _u, ModernStyle.TEXT, 1)
	var line := func(box: Rect2, at: float) -> Rect2: return Rect2(box.position.x, r.position.y + at * _u, box.size.x, 24 * _u)
	var motm: Array = d.get("motm", [])
	ModernStyle.text(self, line.call(centre, 34), String(m.note), 15 * _u, ModernStyle.ACCENT, 1)
	if motm.size() == 2:
		ModernStyle.text(self, line.call(centre, 56), "Man of the match: " + C26View.scorer_name(String(motm[1])), 16 * _u, ModernStyle.TEXT, 1)
	ModernStyle.text(self, line.call(centre, 78), "Crowd: " + C26View.thousands(int(m.crowd)), 16 * _u, ModernStyle.DIM, 1)
	for side in 2:
		var box: Rect2 = left if side == 0 else right
		ModernStyle.text(self, line.call(box, 34), MatchDetails.side_goals(d, side), 17 * _u, ModernStyle.TEXT, 2 if side == 0 else 0)
		var cards := (d.get("cards", []) as Array).filter(func(c): return int(c[0]) == side)
		for at in [56, 78]:   # a second line for a long list
			cards = cards.slice(_draw_bookings(cards, side, line.call(box, at)))


## A side's bookings in a row: a small yellow or red card, then "Rone 33'"; the home side's
## against the right edge of its half, the away side's from the left of its own. How many there was room for.
func _draw_bookings(items: Array, side: int, area: Rect2) -> int:
	var f := ModernStyle.font()
	var px := int(17 * _u)
	var pieces := []
	var total := 0.0
	for c in items:
		var t := "%s %d'" % [C26View.scorer_name(String(c[1])), int(c[2])]
		var w := 10 * _u + 6 * _u + f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if not pieces.is_empty() and total + w > area.size.x:
			break   # no room for more
		pieces.append([t, bool(c[3]), w])
		total += w + 16 * _u
	total = maxf(total - 16 * _u, 0.0)
	var x := maxf(area.end.x - total, area.position.x) if side == 0 else area.position.x
	for pc in pieces:
		var card := Rect2(x, area.get_center().y - 7 * _u, 10 * _u, 14 * _u)
		ModernStyle.box(self, card, Color8(0xe0, 0x3c, 0x3c) if pc[1] else Color8(0xf5, 0xd0, 0x2a), 2 * _u)
		ModernStyle.text(self, Rect2(x + 16 * _u, area.position.y, float(pc[2]) - 16 * _u + 2 * _u, area.size.y), String(pc[0]), 17 * _u, ModernStyle.DIM, 0)
		x += float(pc[2]) + 16 * _u
	return pieces.size()


## Words as the modern style shows them: headings and buttons in capitals, other rows in
## title case ("NORTH LONDON RED 2 NORTH LONDON AMBER 1" -> "North London Red 2 North London Amber 1"); abbreviations (FA, EFL, AET, AFC,
## H/A ...) stay in capitals, small words (of, v, from, pts ...) go lower case.
const KEEP := ["FA", "EFL", "AET", "LED", "AFC", "FC", "H", "A", "P", "MK", "QPR", "EFC", "II", "III"]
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
			# Each part after a full stop, hyphen or apostrophe too: "M.MARRANDEN" -> "M.Marranden".
			var out_core := ""
			var start := true
			for i in core.length():
				var ch: String = core[i]
				out_core += ch.to_upper() if start else ch.to_lower()
				# Not the end of a short form: "Won't", "He'd", but "O'Brien".
				start = ch in ".-'" and not (ch == "'" and core.substr(i + 1).to_upper() in ["T", "S", "D", "M", "LL", "RE", "VE"])
			core = out_core
		out.append(lead + (core if core != "D'Or" else "d'Or") + tail)
	return " ".join(out)


## Column x and width for the table.
## The columns' [x, width] across inner (fixed ones first, the rest shared by w).
func _spans(inner: Rect2) -> Array:
	var gap := 10 * _u
	var fixed := 0.0
	var weight := 0.0
	for col in columns:
		if col.has("px"):
			fixed += float(col.px) * _u
		else:
			weight += float(col.get("w", 1.0))
	var free := maxf(inner.size.x - fixed - gap * (columns.size() - 1) - 12 * _u, 0.0)
	var out := []
	var x := inner.position.x + 6 * _u
	for col in columns:
		var w: float = float(col.px) * _u if col.has("px") else free * float(col.get("w", 1.0)) / maxf(weight, 0.001)
		out.append(Vector2(x, w))
		x += w + gap
	return out


const POS_COLOURS := {"G": Color8(0xe8, 0xb4, 0x2c), "D": Color8(0x3a, 0x86, 0xd8), "M": Color8(0x2f, 0xaa, 0x5c), "F": Color8(0xd8, 0x44, 0x44)}


## A player's overall as a chip's colour: 85+ green, 78+ light green, 70+ amber, below red.
static func rating_colour(v: int) -> Color:
	if v >= 85:
		return Color8(0x2f, 0xaa, 0x5c)
	if v >= 78:
		return Color8(0x86, 0xb8, 0x3a)
	if v >= 70:
		return Color8(0xd8, 0x96, 0x2a)
	return Color8(0xc8, 0x4a, 0x3a)


func _draw_cell(cell, r: Rect2, align: int, heading: bool) -> void:
	var px := (16.0 if heading or compact else 18.0) * _u
	if not cell is Dictionary:
		ModernStyle.text(self, r, _nice(str(cell), false), px, Color(1, 1, 1, 0.92) if heading else ModernStyle.TEXT, align)
		return
	var d: Dictionary = cell
	if d.has("pos"):
		var p := String(d.pos)
		var b := Rect2(r.position.x + (r.size.x - 30 * _u) / 2.0 if align == 1 else r.position.x, r.position.y + (r.size.y - 22 * _u) / 2.0, 30 * _u, 22 * _u)
		ModernStyle.box(self, b, POS_COLOURS.get(p, Color(1, 1, 1, 0.2)), 5 * _u)
		ModernStyle.text(self, b, p, 14 * _u, ModernStyle.DARK_TEXT if p == "G" else Color.WHITE, 1)
		return
	if d.has("rating"):
		var v := int(d.rating)
		var w := 40 * _u
		var bx := r.position.x if align == 0 else (r.end.x - w if align == 2 else r.position.x + (r.size.x - w) / 2.0)
		var b := Rect2(bx, r.position.y + (r.size.y - 24 * _u) / 2.0, w, 24 * _u)
		ModernStyle.box(self, b, rating_colour(v), 6 * _u)
		ModernStyle.text(self, b, str(v), 15 * _u, Color.WHITE, 1)
		return
	var x := r.position.x
	if d.get("icon") is Texture2D:
		var tex: Texture2D = d.icon
		var ih := minf(r.size.y - 6 * _u, 26 * _u)
		var iw := ih * tex.get_width() / maxf(tex.get_height(), 1.0)
		if bool(d.get("flag", false)):
			iw = ih * 1.5
			ih = ih * 0.9
		var ir := Rect2(x, r.position.y + (r.size.y - ih) / 2.0, iw, ih)
		if bool(d.get("flag", false)):
			draw_rect(Rect2(ir.position + Vector2(2, 2) * _u, ir.size), Color(0, 0, 0, 0.35))
		draw_texture_rect(tex, ir, false)
		x += iw + 10 * _u
	if d.has("who"):
		var w: Dictionary = d.who
		var head := PlayerFaces.of(w)
		var hh := r.size.y - 2 * _u
		if head:
			draw_texture_rect(head, Rect2(x, r.position.y + 1 * _u, hh * 16.0 / 13.0, hh), false)
		x += hh * 16.0 / 13.0 + 6 * _u
		if String(w.nation) != "":
			Nations.draw_flag(self, Rect2(x, r.position.y + (r.size.y - 16 * _u) / 2.0, 24 * _u, 16 * _u), String(w.nation))
		x += 32 * _u   # the names in line, whether his country is known or not
	var tr := Rect2(x, r.position.y, r.end.x - x, r.size.y)
	if d.has("bar"):
		var f := clampf(float(d.bar), 0.0, 1.0)
		var bh := 8 * _u
		var bw := tr.size.x - (60 * _u if d.has("text") else 0.0)
		var br := Rect2(tr.position.x, tr.position.y + (tr.size.y - bh) / 2.0, bw, bh)
		ModernStyle.box(self, br, Color(1, 1, 1, 0.08), bh / 2.0)
		ModernStyle.box(self, Rect2(br.position, Vector2(maxf(br.size.x * f, bh), bh)), d.get("colour", ModernStyle.ACCENT), bh / 2.0)
		tr = Rect2(br.end.x + 8 * _u, tr.position.y, tr.end.x - br.end.x - 8 * _u, tr.size.y)
	if d.has("text"):
		var colour: Color = d.get("colour", ModernStyle.DIM if bool(d.get("dim", false)) else ModernStyle.TEXT) if not d.has("bar") else ModernStyle.TEXT
		var mark := String(d.get("mark", ""))     # the captain's (C): small, after the name, up to the next column's own space
		if mark != "":
			var f := ModernStyle.font()
			var mw := f.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * _u)).x
			tr.size.x = tr.size.x + 16 * _u - mw
			var nw := f.get_string_size(_nice(String(d.text), false), HORIZONTAL_ALIGNMENT_LEFT, -1, int(19 * _u)).x
			ModernStyle.text(self, Rect2(tr.position.x + minf(nw, tr.size.x), tr.position.y, mw + 1, tr.size.y), mark, 15 * _u, ModernStyle.ACCENT)
		ModernStyle.text(self, tr, _nice(String(d.text), false), (19 if bool(d.get("bold", false)) else 17 if bool(d.get("dim", false)) else 18) * _u * (16.0 / 18.0 if heading or compact else 1.0), colour, align)


func _columns(inner: Rect2) -> Array:
	var narrow := 52 * _u
	var team := inner.size.x - narrow * 8 - _form_width()
	var out := [Vector2(inner.position.x, narrow), Vector2(inner.position.x + narrow, team)]
	for c in 7:
		out.append(Vector2(inner.position.x + narrow + team + c * narrow, narrow))
	return out


## v2 (owner, 13 Dec, as the BBC's table): the last five results after the points, oldest first,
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


## The buttons of a bar: the one above the rows, or the one below.
func _bar(above: bool) -> Array:
	return range(top_buttons.size()) if above else range(top_buttons.size(), _faces.size())


## From the rows on to the bar above or below them: to the button it was last on, if it's in that bar, else the bar's first.
func _to_bar(above: bool) -> bool:
	var bar := _bar(above)
	if bar.is_empty():
		return false
	if _focus_row >= 0:
		_last_row = _focus_row
	_focus_row = -1
	if not _focus_button in bar:
		_focus_button = bar[0]
	return true


## From a bar back to the rows: where it was if that's in sight, else the nearest row in sight.
func _to_rows(d: int) -> void:
	var n := visible_rows()
	var row := _last_row
	if row < scroll or row >= scroll + n or row >= rows.size() or rows[row].get("heading", false):
		row = _next_choosable(scroll - 1, 1) if d > 0 else _next_choosable(mini(scroll + n, rows.size()), -1)
	if row >= 0 and row < rows.size() and not rows[row].get("heading", false):
		_focus_row = row


## A page of rows at a time, the highlight with it.
func _page(d: int) -> void:
	var n := visible_rows()
	scroll_by(n * d)
	if selectable and _focus_row >= 0:
		var to := clampi(_focus_row + n * d, 0, rows.size() - 1)
		if rows[to].get("heading", false):
			to = _next_choosable(to, d) if _next_choosable(to, d) != to else _next_choosable(to, -d)
		_focus_row = to
		scroll = clampi(scroll, maxi(to - n + 1, 0), to)


## Moves the focus to the nearest button in direction dir (on screen), favouring ones in line
## with the focused button. False when there is none that way.
func _step_focus(dir: Vector2) -> bool:
	if _faces.is_empty():
		return false
	_focus_button = clampi(_focus_button, 0, _faces.size() - 1)
	var from: Vector2 = (_faces[_focus_button][1] as Rect2).get_center()
	var best := -1
	var best_cost := INF
	for i in _faces.size():
		if i == _focus_button:
			continue
		var v: Vector2 = (_faces[i][1] as Rect2).get_center() - from
		var along := v.dot(dir)
		if along <= 4.0:
			continue
		var cost := along + 2.5 * absf(v.dot(Vector2(dir.y, dir.x)))
		if cost < best_cost:
			best_cost = cost
			best = i
	if best < 0:
		return false
	_focus_button = best
	_focus_row = -1
	return true


func _gui_input(event: InputEvent) -> void:
	if _drop != "":
		if event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
			var rs := _drop_rects()
			var hit := -1
			for i in range(1, rs.size()):
				if (rs[i] as Rect2).has_point(event.position):
					hit = i - 1
			if event is InputEventMouseMotion:
				if hit != _drop_hover:
					_drop_hover = hit
					queue_redraw()
			else:
				if hit >= 0 or not (rs[0] as Rect2).has_point(event.position):
					_drop_pick(hit)
		accept_event()
		return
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
		if not chart.is_empty():
			_mouse = event.position
			queue_redraw()
		var h := _hit(event.position)
		var r := _row_at(event.position) if selectable else -1
		if h != _hover_button or r != _hover_row:
			_hover_button = h
			_hover_row = r
			if details and h < 0 and r >= 0 and not rows[r].get("heading", false):   # one highlight, and the panel is about it
				_focus_row = r
			if h >= 0:   # 13 Dec (owner: the league screen "weird" with the mouse): one highlight, where the pointer is
				_focus_button = h
				_focus_row = -1
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll_by(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var h := _hit(event.position)
			if h >= 0:
				_press(_faces[h][0])
			elif selectable:
				var r := _row_at(event.position)
				if r >= 0 and not rows[r].get("heading", false):
					if details:
						_focus_row = r
						queue_redraw()
					row_chosen.emit(r)


func _unhandled_key_input(event: InputEvent) -> void:
	_keys(event)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventAction:
		_keys(event)


func _keys(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var handled := true
	var page := 0
	if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		page = -1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else 1
	elif event.is_action_pressed("ui_page_down") or event.is_action_pressed("ui_page_up"):
		page = 1 if event.is_action_pressed("ui_page_down") else -1
	if _hover_button >= 0 or _hover_row >= 0:
		if page != 0 or ["ui_up", "ui_down", "ui_left", "ui_right"].any(func(a): return event.is_action_pressed(a)):
			_hover_button = -1   # one highlight, not the one under a still pointer too
			_hover_row = -1
	if _drop != "":
		var n: int = (drops[_drop].options as Array).size()
		if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
			_drop_focus = posmod(_drop_focus + (1 if event.is_action_pressed("ui_down") else -1), maxi(n, 1))
		elif (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")) and n > _drop_rows():   # to the next column
			var to := _drop_focus + (_drop_rows() if event.is_action_pressed("ui_right") else -_drop_rows())
			if to >= 0:
				_drop_focus = mini(to, n - 1)
		elif event.is_action_pressed("ui_accept"):
			_drop_pick(_drop_focus)
		elif event.is_action_pressed("ui_cancel"):
			_drop_pick(-1)
		else:
			handled = false
		if handled:
			get_viewport().set_input_as_handled()
			queue_redraw()
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		var d := 1 if event.is_action_pressed("ui_down") else -1
		var above := _focus_button < top_buttons.size()
		if selectable and _focus_row >= 0:
			var to := _next_choosable(_focus_row, d)
			if to != _focus_row:
				_focus_row = to
				scroll = clampi(scroll, maxi(to - visible_rows() + 1, 0), to)
			elif d < 0 and scroll > 0:
				scroll_by(d)   # a heading over the first row
			else:
				_to_bar(d < 0)   # past the first or last: on to the buttons there (20 Dec; it stopped)
		elif selectable and rows.any(func(r): return not r.get("heading", false)):
			if above == (d > 0):
				_to_rows(d)   # back to the row it left (it went to the last row of all)
		elif rows.size() > visible_rows() and scroll + d >= 0 and scroll + d <= rows.size() - visible_rows():
			scroll_by(d)
		else:
			_step_focus(Vector2(0, d))   # 13 Dec (owner, the league screen on the Deck): up and down move between the buttons
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var dx := 1 if event.is_action_pressed("ui_right") else -1
		if _focus_row >= 0:
			if not _to_bar(false):   # from a row to the buttons below; it doesn't pass any by
				_to_bar(true)
		elif not _faces.is_empty():
			var bar := _bar(_focus_button < top_buttons.size())   # along its own bar, round from end to end
			_focus_button = bar[posmod(bar.find(_focus_button) + dx, bar.size())]
	elif page != 0:
		_page(page)
	elif event.is_action_pressed("ui_accept"):
		if selectable and _focus_row >= 0:
			row_chosen.emit(_focus_row)
		elif not _faces.is_empty():
			_press(_faces[_focus_button][0])
	elif event.is_action_pressed("ui_cancel"):
		chosen.emit("exit")
	else:
		handled = false
	if handled and is_inside_tree():   # not when it left the page (WATCH, a match)
		get_viewport().set_input_as_handled()
		queue_redraw()


func _hit(p: Vector2) -> int:
	for i in _faces.size():
		if (_faces[i][1] as Rect2).has_point(p):
			return i
	return -1
