extends AmigaScreen
## The 2026/27 career's screens (v2, not in the original), drawn like the league table
## (league_table.gd: the $159 panel with $026/$6AD edges, $351 green headings and buttons, rows
## in $6AD-edged boxes, the original fonts). One screen for all of them: a title, rows of text
## (headings on green, the player's club on black) or a table (POS TEAM P W D L GF GA PTS, the
## position box coloured by promotion, play-off or relegation place), a scroll bar, up to two
## footer lines and one or two rows of buttons. Rows can be chosen (club choice).

signal chosen(id: String)
signal row_chosen(index: int)
## v2 typed search (2026/27 transfers): while `typing`, letters, digits and spaces go into
## search_text (Backspace deletes, Enter or Escape stops typing); search_changed after each change
## and on stopping.
signal search_changed(text: String)
var typing := false
var search_text := ""

const BLUE := Color8(0x11, 0x55, 0x99)       # $159
const NAVY := Color8(0x00, 0x22, 0x66)       # $026
const SKY := Color8(0x66, 0xaa, 0xdd)        # $6AD
const PALE := Color8(0x88, 0xcc, 0xff)       # $8CF
const GREEN := Color8(0x33, 0x55, 0x11)      # $351
const GREEN_HI := Color8(0x55, 0x77, 0x55)   # $575
const SHADE := Color8(0x11, 0x33, 0x00)      # $130
const SLATE := Color8(0x44, 0x55, 0x66)      # $456
const TOP := Color8(0x99, 0xaa, 0xbb)        # $9AB
const SILVER := Color(0.75, 0.9, 1.0)
## Position box colours (v2): automatic promotion, play-offs, relegation.
const ZONES := {"up": Color8(0x22, 0x77, 0x22), "playoff": Color8(0x88, 0x66, 0x00), "down": Color8(0x88, 0x11, 0x11)}
const COLS := [Rect2(29, 0, 17, 7), Rect2(49, 0, 101, 7), Rect2(152, 0, 17, 7), Rect2(172, 0, 17, 7),
	Rect2(192, 0, 17, 7), Rect2(212, 0, 17, 7), Rect2(232, 0, 17, 7), Rect2(252, 0, 17, 7), Rect2(272, 0, 17, 7)]
const HEADS := ["POS", "TEAM", "P", "W", "D", "L", "GF", "GA", "PTS"]
const UP := Rect2(294, 50, 11, 10)
const DOWN := Rect2(294, 177, 11, 10)

var title := ""
## Text rows: [{text, heading, mine}]. Table rows (table = true): [{cells: [9 strings], mine, zone}].
var rows: Array = []
var table := false
var selectable := false       # rows can be clicked (row_chosen)
var footer: Array = []        # up to two lines under the rows (one row of buttons only)
## Buttons: [[id, text], ...]; a second row (two_rows) goes above the first.
var buttons: Array = []
var top_buttons: Array = []
var start_button := ""        # the one lit as the page opens (a button that draws its page again)
var scroll := 0
var _hover := 0
var _hover_row := -1
var _faces: Array = []        # [[id, Rect2, text]] laid out
var _squeeze := 1.0           # all their words'


func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	grab_focus.call_deferred()
	_lay_out()


func _lay_out() -> void:
	# All the words one size (the owner, 2 Jan 2027: "check this on all pages"; each button squeezed its own, TRANSFERS to a quarter), and a
	# row with too many goes over more lines, up from the bottom. Those beside the scroll bar stop short of it.
	_faces = []
	_squeeze = 1.0
	var y := 207.0
	for list: Array in [buttons, top_buttons]:
		if list.is_empty():
			y = minf(y, 193.0)
			continue
		var most := 1 if top_buttons.is_empty() and not footer.is_empty() else 3   # (the footer's place)
		var lines := []
		var squeeze := 0.0
		for n in range(1, most + 1):
			var each := ceili(float(list.size()) / n)
			var cut := range(0, list.size(), each).map(func(a): return list.slice(a, a + each))
			var s := 1.0
			for i in cut.size():
				s = minf(s, _line_squeeze(cut[i], _line_width(y - 14.0 * (cut.size() - 1 - i))))
			if s > squeeze + 0.05:
				lines = cut
				squeeze = s
			if squeeze >= 0.6:
				break
		_squeeze = minf(_squeeze, squeeze)
		var laid := []
		for i in lines.size():
			var at := y - 14.0 * (lines.size() - 1 - i)
			var wide := _line_width(at)
			var n: int = lines[i].size()
			var room := wide - 6.0 * (n - 1)
			var even := floorf(room / n)
			var needs: Array = lines[i].map(func(b): return words_width(String(b[1]), GoalFont.Style.SMALL_SILVER) * squeeze + 4.0)
			var more: float = (room - needs.reduce(func(a, b): return a + b, 0.0)) / n
			var x := 29.0
			for k in n:
				var w: float = even if needs.max() <= even else needs[k] + more
				laid.append([lines[i][k][0], Rect2(x, at, w, 10), lines[i][k][1]])
				x += w + 6.0
		_faces = laid + _faces
		y -= 14.0 * lines.size()
	for i in _faces.size():
		if _faces[i][0] == start_button:
			_hover = i
	start_button = ""
	_hover = clampi(_hover, 0, maxi(_faces.size() - 1, 0))


func _line_width(y: float) -> float:
	return 274.0 if y >= 193.0 else 258.0


static func _line_squeeze(line: Array, wide: float) -> float:
	var words: float = line.reduce(func(sum, b): return sum + words_width(String(b[1]), GoalFont.Style.SMALL_SILVER), 0.0)
	return minf(1.0, (wide - 6.0 * (line.size() - 1) - 4.0 * line.size()) / maxf(words, 1.0))


func _first_y() -> float:
	return 58.0 if table else 49.0


func visible_rows() -> int:
	var bottom := 180.0 if top_buttons.size() > 0 else (171.0 if footer.size() > 0 else 190.0)   # the footer covered the last row (21 Dec)
	for f in _faces:
		bottom = minf(bottom, f[1].position.y - 13.0)
	return int((bottom - _first_y()) / 9.33) + 1


func _row_y(i: int) -> float:
	return _first_y() + roundf(i * 9.33)


func draw_screen() -> void:
	fill_rect(Rect2(22, 32, 288, 189), NAVY)
	fill_rect(Rect2(22, 32, 286, 3), SKY)
	fill_rect(Rect2(25, 35, 281, 9), BLUE)
	label(Rect2(25, 35, 281, 10), title)
	fill_rect(Rect2(23, 47, 286, 173), BLUE)
	fill_rect(Rect2(22, 47, 1, 173), PALE)
	if table:
		for c in COLS.size():
			var r: Rect2 = COLS[c]
			r.position.y = 48
			_box(r, GREEN, GREEN_HI, SHADE)
			label(r.grow_individual(0, 0, 0, 2), HEADS[c], GoalFont.Style.SMALL_SILVER)
	var n := visible_rows()
	for i in mini(n, rows.size() - scroll):
		var row: Dictionary = rows[i + scroll]
		var y := _row_y(i)
		if table:
			for c in COLS.size():
				var r: Rect2 = COLS[c]
				r.position.y = y
				if c == 1:
					_box(r, BLACK if row.get("mine", false) else SLATE, TOP, NAVY)
				elif c == 0 and ZONES.has(row.get("zone", "")):
					_box(r, ZONES[row.zone], SKY, NAVY)
				else:
					_box(r, BLUE, SKY, NAVY)
				label(r.grow_individual(0, 0, 0, 2), str(row.cells[c]), GoalFont.Style.SMALL_ORANGE)
		else:
			var r := Rect2(29, y, 262, 7)
			if row.get("heading", false):
				_box(r, GREEN, GREEN_HI, SHADE)
				label(r.grow_individual(0, 0, 0, 2), String(row.text), GoalFont.Style.SMALL_SILVER)
			else:
				var lit := selectable and i + scroll == _hover_row
				_box(r, BLACK if row.get("mine", false) else (SLATE.lightened(0.2) if lit else SLATE), TOP, NAVY)
				var x := r.position.x + 3
				if row.has("who"):   # v2 (owner, 24 Dec): his head and his country's flag (PlayerFaces.who)
					var head := PlayerFaces.of(row.who)
					if head:
						draw_texture_rect(head, Rect2(x, y - 0.5, 9.8, 8), false)
					if String(row.who.nation) != "":
						Nations.draw_flag(self, Rect2(x + 11, y + 0.5, 9, 6), String(row.who.nation))
					x += 22
				label(Rect2(x, r.position.y, r.end.x - x, r.size.y + 2), String(row.text).to_upper(),
					GoalFont.Style.SMALL_SILVER if row.get("small", false) else GoalFont.Style.SMALL_ORANGE, Color.WHITE, false, true)
	# Scroll bar.
	fill_rect(Rect2(292, 47, 16, 143), SKY)
	fill_rect(Rect2(293, 61, 13, 115), SLATE)
	if rows.size() > n:
		var h := maxf(115.0 * n / rows.size(), 6.0)
		var top := 61.0 + (115.0 - h) * scroll / maxf(rows.size() - n, 1)
		fill_rect(Rect2(294, top, 11, h), TOP)
	for b in [UP, DOWN]:
		_box(b, GREEN, GREEN_HI, SHADE)
	label(UP.grow_individual(0, 0, 0, 2), "#", GoalFont.Style.SMALL_ORANGE)
	label(DOWN.grow_individual(0, 0, 0, 2), "$", GoalFont.Style.SMALL_ORANGE)
	if top_buttons.is_empty():
		for i in mini(footer.size(), 2):
			label(Rect2(23, 183 + i * 11, 269, 9), String(footer[i]), GoalFont.Style.BIG_SILVER if i == 1 else GoalFont.Style.BIG_ORANGE,
				SILVER if i == 1 else Color.WHITE)
	for i in _faces.size():
		var face: Rect2 = _faces[i][1]
		fill_rect(Rect2(face.position - Vector2(2, 2), Vector2(face.size.x + 3, 13)), SHADE)
		fill_rect(Rect2(face.position - Vector2(1, 2), Vector2(face.size.x + 1, 2)), GREEN_HI)
		fill_rect(face, GREEN.lightened(0.15) if i == _hover else GREEN)
		label(face.grow_individual(0, 0, 0, 2), _faces[i][2], GoalFont.Style.SMALL_SILVER, Color.WHITE, false, false, _squeeze)


func _box(r: Rect2, fill: Color, hi: Color, lo: Color) -> void:
	fill_rect(r.grow(1), lo)
	fill_rect(Rect2(r.position - Vector2(1, 1), Vector2(r.size.x + 1, 1)), hi)
	fill_rect(Rect2(r.position - Vector2(1, 1), Vector2(1, r.size.y + 1)), hi)
	fill_rect(r, fill)


func scroll_by(d: int) -> void:
	scroll = clampi(scroll + d, 0, maxi(rows.size() - visible_rows(), 0))
	queue_redraw()


## Scrolls so row i shows (near the top).
func show_row(i: int) -> void:
	scroll = 0
	scroll_by(i - 2)


func _row_at(p: Vector2) -> int:
	if p.x < 28 or p.x > 292:
		return -1
	for i in mini(visible_rows(), rows.size() - scroll):
		var y := _row_y(i)
		if p.y >= y - 1 and p.y < y + 8:
			return i + scroll
	return -1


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
		var p := to_amiga(event.position)
		var h := _hit(p)
		if h >= 0 and h != _hover:
			_hover = h
			queue_redraw()
		if selectable:
			var r := _row_at(p)
			if r != _hover_row:
				_hover_row = r
				queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll_by(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			return
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		var p := to_amiga(event.position)
		if UP.grow(2).has_point(p):
			scroll_by(-1)
		elif DOWN.grow(2).has_point(p):
			scroll_by(1)
		elif _hit(p) >= 0:
			chosen.emit(_faces[_hit(p)][0])
		elif selectable and _row_at(p) >= 0 and not rows[_row_at(p)].get("heading", false):
			row_chosen.emit(_row_at(p))
	elif event.is_action_pressed("ui_accept") and not _faces.is_empty():
		chosen.emit(_faces[_hover][0])
		accept_event()
	elif event.is_action_pressed("ui_cancel"):
		chosen.emit("exit")
		accept_event()
	elif (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")) and not _faces.is_empty():
		_hover = posmod(_hover + (1 if event.is_action_pressed("ui_right") else -1), _faces.size())
		queue_redraw()
		accept_event()
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		scroll_by(1 if event.is_action_pressed("ui_down") else -1)
		accept_event()


func _hit(p: Vector2) -> int:
	for i in _faces.size():
		if (_faces[i][1] as Rect2).grow(2).has_point(p):
			return i
	return -1


## The pointer rolls to the button chosen by keys or pad (AmigaScreen).
func focus_rect() -> Rect2:
	return _faces[_hover][1] if _hover >= 0 and _hover < _faces.size() else Rect2()
