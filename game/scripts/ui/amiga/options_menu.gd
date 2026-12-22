extends AmigaScreen
## GOAL! OPTIONS, rebuilt from the recording (reference/session2 frames 128-224, measured with
## tools/winuae/measure_screen.py): a $159 blue panel with $8CF edges, the title bar, twelve rows
## (a label box on the left, the choices on the right as $351 green buttons with $896 tops)
## and SAVE SETUP / LOAD SETUP / CLEAR DISK / EXIT along the bottom. The chosen value in each
## row is in the orange font, the others in the blue-silver one. Words from text.eng (Options).
##
## What each row does in v2:
##  - PITCH, DURATION, WIND, VIEW: v2's own settings (RANDOM pitch picks one per match).
##  - SCALE: AUTO = zoomed out for goal kicks and penalties (match_view.gd); ZOOMED IN / OUT set the zoom.
##  - SCANNER: OFF hides the radar; AUTO moves it away from the ball at corners and throw-ins
##    and back afterwards (traced, match_view.gd _radar_at); FIXED leaves it in its corner.
##  - REFEREE: RANDOM or one of the sixteen (cycles; the match screen starts with it).
##  - KEEPER LEVEL, COMPUTER LEVEL: used in play as the original does (GoalSimulation.set_levels).
##  - SINGLE MATCH: NORMAL, EXTRA TIME, PENALTIES (extra time, then a shoot-out), as the
##    original (MatchFlow.extra); single matches only.
##  - REPLAYS: AUTO shows each goal's replay, AUTO+SAVE also saves it, OFF none.
##    This SR build shows HARD / MEDIUM / EASY for the computer level too (text.eng also has
##    NOVICE ... ACE).
##  - CROWD FX: turns v2's crowd atmosphere on and off (scripts/audio/crowd_atmosphere.gd).
##  - SAVE SETUP / LOAD SETUP: save or reload v2's settings file. EXIT goes back to the main menu.
##  - v2: CLEAR DISK (nothing to clear in v2: no setup disk) is MODERN, which switches back to the
##    modern menus (owner, 5 Dec: chose the original menus here and couldn't find the way back).

signal back
signal restyle   # MODERN: main.gd shows this screen again in the modern style

const BLUE := Color8(0x11, 0x55, 0x99)       # $159
const BLUE_HI := Color8(0x88, 0xcc, 0xff)    # $8CF
const SHADE := Color8(0x11, 0x33, 0x00)      # $130
const GREEN := Color8(0x33, 0x55, 0x11)      # $351
const GREEN_HI := Color8(0x88, 0x99, 0x66)   # $896
const UNSELECTED := Color(0.62, 0.8, 1.0)    # blue-silver text of unchosen values

const PANEL_R := Rect2(9, 31, 302, 189)
const TITLE_R := Rect2(12, 34, 297, 10)
const BOTTOM := [Rect2(15, 198, 70, 17), Rect2(88, 198, 70, 17), Rect2(161, 198, 70, 17), Rect2(234, 198, 70, 17)]
const BOTTOM_IDS := ["save", "load", "clear", "exit"]
## Rows: label text index, setting key, choice text indices, choice values, top y, height.
const ROWS := [
	[1, "pitch", [2, 3, 4, 5, 6], ["norm", "wet", "muddy", "wembl", "random"], 48, 17],
	[7, "length", [8, 9, 10, 11, 12], [0, 1, 2, 3, 4], 66, 9],
	[13, "wind", [14, 15], [true, false], 78, 8],
	[16, "keeper_level", [17, 18, 19], [0, 1, 2], 90, 9],
	[20, "computer_level", [17, 18, 19], [0, 1, 2], 101, 9],
	[49, "single_match", [50, 51, 52], ["normal", "extra_time", "penalties"], 112, 9],
	[26, "replays", [27, 28, 29], ["auto", "auto_save", "off"], 124, 8],
	[30, "view", [31, 32], ["vertical", "horizontal"], 135, 9],
	[33, "scale", [34, 35, 36], ["auto", "in", "out"], 147, 8],
	[37, "scanner", [38, 39, 40], ["auto", "fixed", "off"], 158, 9],
	[41, "crowd", [42, 43], [true, false], 170, 8],
	[44, "referee", [], [], 181, 9],
]

var _words := PackedStringArray()
var _referees: Array = []
var _hover := Vector2i(0, 0)        # row (12 = bottom buttons), choice


func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	grab_focus.call_deferred()
	_words = GameText.decode(OriginalBinary.file("text.eng")).sections.get("Options", PackedStringArray())
	_referees = Referees.decode(OriginalBinary.file("master.dex"))


func _w(i: int, fallback := "") -> String:
	return _words[i].strip_edges().to_upper() if i < _words.size() else fallback


## The setting behind a row, as the row's value.
static func value(key: String) -> Variant:
	match key:
		"scale":
			if Settings.get_value("match", "auto_zoom"):
				return "auto"
			return "out" if float(Settings.get_value("match", "zoom")) < 0.75 else "in"
		_:
			return Settings.get_value("match", key)


static func set_choice(key: String, v: Variant) -> void:
	match key:
		"scale":
			Settings.set_value("match", "auto_zoom", v == "auto")
			if v == "in":
				Settings.set_value("match", "zoom", 1.0)
			elif v == "out":
				Settings.set_value("match", "zoom", 0.5)
		_:
			Settings.set_value("match", key, v)
	if key == "pitch":
		Settings.set_value("match", "pitch_evening", false)   # EVENING is chosen on the match screen
	if key == "pitch" and v != "random":
		OriginalAssets.pitch_surface = v
	if key == "length":
		OriginalAssets.match_length_option = int(v)


## Choice rectangles of a row, measured (Amiga pixels).
func _choices(row: int) -> Array:
	var r: Array = ROWS[row]
	var y: float = r[4]
	var h: float = r[5]
	match (r[3] as Array).size():
		5:
			if r[1] == "pitch":
				return [Rect2(108, 48, 48, 7), Rect2(158, 48, 48, 7), Rect2(208, 48, 49, 7), Rect2(258, 48, 49, 7), Rect2(108, 57, 199, 7)]
			return [Rect2(108, y, 38, h), Rect2(148, y, 38, h), Rect2(187, y, 38, h), Rect2(227, y, 38, h), Rect2(268, y, 39, h)]
		3:
			return [Rect2(108, y, 64, h), Rect2(175, y, 65, h), Rect2(242, y, 65, h)]
		2:
			return [Rect2(108, y, 98, h), Rect2(208, y, 99, h)]
	return [Rect2(108, y, 199, h)]


func draw_screen() -> void:
	fill_rect(PANEL_R, BLUE_HI)
	fill_rect(PANEL_R.grow(-1), BLUE)
	fill_rect(Rect2(10, 32, 301, 15), SHADE)
	fill_rect(TITLE_R, BLUE)
	label(Rect2(12, 33, 297, 12), _w(0, "GOAL! OPTIONS"))
	for row in ROWS.size():
		var r: Array = ROWS[row]
		var box := Rect2(13, r[4], 91, r[5])
		_bevel(box, BLUE, BLUE_HI, SHADE)
		label(box.grow_individual(0, 0, 0, 3), _w(r[0]))
		var rects := _choices(row)
		var current = value(r[1])
		for i in rects.size():
			var face: Rect2 = rects[i]
			var hovered := _hover == Vector2i(row, i)
			_bevel(face, GREEN.lightened(0.15) if hovered else GREEN, GREEN_HI, BLACK)
			var text: String
			var chosen: bool
			if r[1] == "referee":
				var ref := int(Settings.get_value("match", "referee"))
				text = _w(6, "RANDOM") if ref < 0 or ref >= _referees.size() else String(_referees[ref].name).to_upper()
				chosen = true
			else:
				text = _w(r[2][i])
				chosen = current == r[3][i]
			label(face.grow_individual(0, 0, 0, 3), text, GoalFont.Style.BIG_ORANGE if chosen else GoalFont.Style.BIG_SILVER,
				Color.WHITE if chosen else UNSELECTED)
	fill_rect(Rect2(10, 194, 301, 25), BLUE_HI)
	fill_rect(Rect2(11, 195, 299, 23), BLUE)
	for i in BOTTOM.size():
		var face: Rect2 = BOTTOM[i]
		_bevel(face, GREEN.lightened(0.15) if _hover == Vector2i(ROWS.size(), i) else GREEN, GREEN_HI, BLACK, 2)
		label(face, "MODERN" if BOTTOM_IDS[i] == "clear" else _w(45 + i))


func _bevel(r: Rect2, fill: Color, hi: Color, lo: Color, width := 1) -> void:
	fill_rect(r.grow(1), lo)
	fill_rect(Rect2(r.position - Vector2(1, 1), Vector2(r.size.x + 1, width)), hi)
	fill_rect(Rect2(r.position - Vector2(1, 1), Vector2(width, r.size.y + 1)), hi)
	fill_rect(r.grow_individual(-width + 1, -width + 1, 0, 0), fill)


func _hit(p: Vector2) -> Vector2i:
	for row in ROWS.size():
		var rects := _choices(row)
		for i in rects.size():
			if (rects[i] as Rect2).grow(1).has_point(p):
				return Vector2i(row, i)
	for i in BOTTOM.size():
		if (BOTTOM[i] as Rect2).grow(2).has_point(p):
			return Vector2i(ROWS.size(), i)
	return Vector2i(-1, -1)


func _press(at: Vector2i, step := 1) -> void:
	if at.x < 0:
		return
	if at.x == ROWS.size():
		match BOTTOM_IDS[at.y]:
			"save": Settings.cfg().save(Settings.PATH)
			"load":
				Settings.reread()
				OriginalAssets.pitch_surface = Settings.get_value("match", "pitch") if Settings.get_value("match", "pitch") != "random" else "norm"
			"clear":
				Settings.set_value("display", "menu_style", "modern")
				restyle.emit()
				return
			"exit": back.emit()
		queue_redraw()
		return
	var r: Array = ROWS[at.x]
	if r[1] == "referee":
		var ref := int(Settings.get_value("match", "referee")) + step
		if ref >= _referees.size():
			ref = -1
		elif ref < -1:
			ref = _referees.size() - 1
		Settings.set_value("match", "referee", ref)
	else:
		set_choice(r[1], r[3][at.y])
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _hit(to_amiga(event.position))
		if h.x >= 0 and h != _hover:
			_hover = h
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var h := _hit(to_amiga(event.position))
		if h.x >= 0:
			_hover = h
			_press(h, -1 if event.button_index == MOUSE_BUTTON_RIGHT else 1)
	elif event.is_action_pressed("ui_accept"):
		_press(_hover)
		accept_event()
	elif event.is_action_pressed("ui_cancel"):
		back.emit()
		accept_event()
	else:
		for action in ["ui_up", "ui_down", "ui_left", "ui_right"]:
			if event.is_action_pressed(action):
				_move(action)
				accept_event()
				return


## Pad/keys: up/down between rows, left/right between choices (choosing moves with fire).
func _move(action: String) -> void:
	var rows := ROWS.size() + 1
	if action in ["ui_up", "ui_down"]:
		var row := posmod(_hover.x + (1 if action == "ui_down" else -1), rows)
		var count: int = BOTTOM.size() if row == ROWS.size() else _choices(row).size()
		_hover = Vector2i(row, mini(_hover.y, count - 1))
	else:
		var count: int = BOTTOM.size() if _hover.x == ROWS.size() else _choices(_hover.x).size()
		_hover.y = posmod(_hover.y + (1 if action == "ui_right" else -1), count)
	queue_redraw()


## The pointer rolls to the choice made by keys or pad (AmigaScreen).
func focus_rect() -> Rect2:
	if _hover.x == ROWS.size() and _hover.y >= 0 and _hover.y < BOTTOM.size():
		return BOTTOM[_hover.y]
	if _hover.x >= 0 and _hover.x < ROWS.size():
		var rects := _choices(_hover.x)
		if _hover.y >= 0 and _hover.y < rects.size():
			return rects[_hover.y]
	return Rect2()
