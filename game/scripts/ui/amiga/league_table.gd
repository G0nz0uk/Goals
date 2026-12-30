extends AmigaScreen
## The league table, rebuilt from the recording (reference/session3 frames 725-875, measured
## with tools/winuae/measure_screen.py): a $159 panel with $026/$6AD edges, the league name,
## a header row POS / TEAM / P W D L GF GA PTS on $351 green, one row per team (position and
## figures in $6AD-edged blue boxes, the name on $456 grey; the human teams' names on black),
## a scroll bar with ▲/▼ on the right, the next fixture and the last result below, and
## PLAY / SKIP / SAVE / EXIT. Words from text.eng (LeagueCup).

signal chosen(id: String)

const BLUE := Color8(0x11, 0x55, 0x99)       # $159
const NAVY := Color8(0x00, 0x22, 0x66)       # $026
const SKY := Color8(0x66, 0xaa, 0xdd)        # $6AD
const PALE := Color8(0x88, 0xcc, 0xff)       # $8CF
const GREEN := Color8(0x33, 0x55, 0x11)      # $351
const GREEN_HI := Color8(0x55, 0x77, 0x55)   # $575
const SHADE := Color8(0x11, 0x33, 0x00)      # $130
const SLATE := Color8(0x44, 0x55, 0x66)      # $456
const TOP := Color8(0x99, 0xaa, 0xbb)        # $9AB
const COLS := [Rect2(29, 0, 17, 7), Rect2(49, 0, 101, 7), Rect2(152, 0, 17, 7), Rect2(172, 0, 17, 7),
	Rect2(192, 0, 17, 7), Rect2(212, 0, 17, 7), Rect2(232, 0, 17, 7), Rect2(252, 0, 17, 7), Rect2(272, 0, 17, 7)]
const HEADS := [8, 9, 10, 11, 12, 13, 14, 15, 16]
const KEYS := ["pos", "name", "p", "w", "d", "l", "gf", "ga", "pts"]
const VISIBLE := 13   # 28 Dec: the 14th ran into the next match's line
const ZONES := {"up": Color8(0x22, 0x77, 0x22), "down": Color8(0x88, 0x11, 0x11)}   # v2: a country's league, going up and down
const UP := Rect2(294, 50, 11, 10)
const DOWN := Rect2(294, 177, 11, 10)
## The original's four buttons, narrowed for v2's STATS (results, scorers and cards; owner, 6 Dec).
const BUTTONS := [["play", 17, Rect2(29, 207, 51, 10)], ["skip", 20, Rect2(85, 207, 51, 10)],
	["stats", -1, Rect2(141, 207, 51, 10), "STATS"], ["save", 18, Rect2(197, 207, 51, 10)], ["exit", 19, Rect2(253, 207, 50, 10)]]

var league: League
## The buttons [id, text.eng LeagueCup word (-1: none), face, own text]; career mode
## (v2) sets its own.
var buttons: Array = BUTTONS
var _words := PackedStringArray()
var _hover := 0
var _scroll := 0


func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	grab_focus.call_deferred()
	_words = GameText.decode(OriginalBinary.file("text.eng")).sections.get("LeagueCup", PackedStringArray())


func _w(i: int, fallback: String) -> String:
	return _words[i].strip_edges().to_upper() if i >= 0 and i < _words.size() else fallback


func _row_y(i: int) -> float:
	return 58.0 + roundf(i * 9.33)


func draw_screen() -> void:
	fill_rect(Rect2(22, 32, 288, 189), NAVY)
	fill_rect(Rect2(22, 32, 286, 3), SKY)
	fill_rect(Rect2(25, 35, 281, 9), BLUE)
	label(Rect2(25, 35, 281, 10), league.name if league else "")
	fill_rect(Rect2(23, 47, 286, 173), BLUE)
	fill_rect(Rect2(22, 47, 1, 173), PALE)
	for c in COLS.size():
		var r: Rect2 = COLS[c]
		r.position.y = 48
		_box(r, GREEN, GREEN_HI, SHADE)
		label(r.grow_individual(0, 0, 0, 2), _w(HEADS[c], KEYS[c].to_upper()), GoalFont.Style.SMALL_SILVER)
	var rows := league.table() if league else []
	for i in mini(VISIBLE, rows.size() - _scroll):
		var row: Dictionary = rows[i + _scroll]
		var y := _row_y(i)
		var human: bool = league.teams[row.team].human
		for c in COLS.size():
			var r: Rect2 = COLS[c]
			r.position.y = y
			if c == 1:
				_box(r, BLACK if human else SLATE, TOP, NAVY)
			else:
				_box(r, ZONES.get(league.zone(i + _scroll), BLUE) if c == 0 else BLUE, SKY, NAVY)
			var text := str(i + _scroll + 1) if c == 0 else str(row[KEYS[c]])
			label(r.grow_individual(0, 0, 0, 2), text, GoalFont.Style.SMALL_ORANGE)
	# Scroll bar.
	fill_rect(Rect2(292, 47, 16, 143), SKY)
	fill_rect(Rect2(293, 61, 13, 115), SLATE)
	for b in [UP, DOWN]:
		_box(b, GREEN, GREEN_HI, SHADE)
	label(UP.grow_individual(0, 0, 0, 2), "#", GoalFont.Style.SMALL_ORANGE)
	label(DOWN.grow_individual(0, 0, 0, 2), "$", GoalFont.Style.SMALL_ORANGE)
	# Next fixture and the last result.
	if league:
		var next := league.next_human() if league.country != "" and league.next_human() >= 0 else league.next_index()
		var line := league.fixture_text(next) if next >= 0 else _w(23, "LEAGUE COMPLETED")
		label(Rect2(23, 183, 269, 9), line)
		label(Rect2(23, 194, 269, 9), league.last_result, GoalFont.Style.BIG_SILVER, Color(0.75, 0.9, 1.0))
	for i in buttons.size():
		var face: Rect2 = buttons[i][2]
		fill_rect(Rect2(face.position - Vector2(2, 2), Vector2(face.size.x + 3, 13)), SHADE)
		fill_rect(Rect2(face.position - Vector2(1, 2), Vector2(face.size.x + 1, 2)), GREEN_HI)
		fill_rect(face, GREEN.lightened(0.15) if i == _hover else GREEN)
		label(face.grow_individual(0, 0, 0, 2), _w(buttons[i][1], buttons[i][3] if buttons[i].size() > 3 else buttons[i][0].to_upper()), GoalFont.Style.SMALL_SILVER)


func _box(r: Rect2, fill: Color, hi: Color, lo: Color) -> void:
	fill_rect(r.grow(1), lo)
	fill_rect(Rect2(r.position - Vector2(1, 1), Vector2(r.size.x + 1, 1)), hi)
	fill_rect(Rect2(r.position - Vector2(1, 1), Vector2(1, r.size.y + 1)), hi)
	fill_rect(r, fill)


func _scroll_by(d: int) -> void:
	var rows := league.teams.size() if league else 0
	_scroll = clampi(_scroll + d, 0, maxi(rows - VISIBLE, 0))
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _hit(to_amiga(event.position))
		if h >= 0 and h != _hover:
			_hover = h
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll_by(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			return
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		var p := to_amiga(event.position)
		if UP.grow(2).has_point(p):
			_scroll_by(-1)
		elif DOWN.grow(2).has_point(p):
			_scroll_by(1)
		else:
			var h := _hit(p)
			if h >= 0:
				chosen.emit(buttons[h][0])
	elif event.is_action_pressed("ui_accept"):
		chosen.emit(buttons[_hover][0])
		accept_event()
	elif event.is_action_pressed("ui_cancel"):
		chosen.emit("exit")
		accept_event()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		_hover = posmod(_hover + (1 if event.is_action_pressed("ui_right") else -1), buttons.size())
		queue_redraw()
		accept_event()
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		_scroll_by(1 if event.is_action_pressed("ui_down") else -1)
		accept_event()


func _hit(p: Vector2) -> int:
	for i in buttons.size():
		if (buttons[i][2] as Rect2).grow(2).has_point(p):
			return i
	return -1


## The pointer rolls to the button chosen by keys or pad (AmigaScreen).
func focus_rect() -> Rect2:
	return buttons[_hover][2] if _hover >= 0 and _hover < buttons.size() else Rect2()
