extends AmigaScreen
## DESIGN CUP in the original style (v2; owner, 5 Dec: "a cup option like the league"). The
## original had this screen (its words are in text.eng DesignCup: Design Cup, Cup Name, Rounds,
## Teams, Legs, Extra Time, Penalties, Pre-Semi, Semi, Final, No, Yes, If Replay, 1, 2, 2 AG,
## Computer Level, Human Level) but no recording of it has been measured: this layout is v2's,
## in DESIGN LEAGUE's colours (amiga/design_league.gd). The words suggest a grid: the three
## stages across, legs / extra time / penalties down; clicking a cell (or fire) changes it.
## Settings as modern_design_league.gd cup_settings().

signal play(settings: Dictionary)
signal options
signal cancelled

const GREEN_GREY := Color8(0x66, 0x77, 0x66)
const EDGE := Color8(0xaa, 0xbb, 0xaa)
const FIELD := Color8(0x44, 0x55, 0x88)
const FIELD_HI := Color8(0x77, 0x88, 0xcc)
const MAGENTA := Color8(0xaa, 0x00, 0x55)
const PINK := Color8(0xff, 0x55, 0x77)
const NAME_R := Rect2(22, 64, 277, 13)
const BOTTOM := [Rect2(20, 200, 80, 13), Rect2(119, 200, 81, 13), Rect2(221, 200, 80, 13)]
const COL_X := [120, 182, 244]       # the three stages' cells
const CELL_W := 58
const GRID_Y := 107                # the grid's first line, and the levels' (13 apart from 28 Dec, with two more of them)
const LEVELS_Y := {"cl": 147, "hl": 160, "df": 173, "kl": 186}
const STAGES := ["early", "semi", "final"]
const LEVELS := ["NOVICE", "AMATEUR", "SEMI-PRO", "PRO", "ACE"]

var settings := {"name": "THE GOAL! CUP", "rounds": 3, "stage": 0, "stages": Cup.new().stages.duplicate(true), "computer_level": 0, "human_level": 2,
	"difficulty": MatchLevels.options()[0], "keeper_level": MatchLevels.options()[1]}   # these two: MatchLevels (28 Dec)
var _words := PackedStringArray()
var _levels: Array = LEVELS.duplicate()
var _hover := "play"
var _typing := false


func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	grab_focus.call_deferred()
	var gt := GameText.decode(OriginalBinary.file("text.eng"))
	_words = gt.sections.get("DesignCup", PackedStringArray())
	var opts: PackedStringArray = gt.sections.get("Options", PackedStringArray())
	if opts.size() > 25:
		_levels = [opts[21], opts[22], opts[23], opts[24], opts[25]].map(func(s): return s.strip_edges().to_upper())


func _w(i: int, fallback: String) -> String:
	var t := _words[i].strip_edges().to_upper() if i < _words.size() else ""
	return t if t != "" and t != "-" else fallback


## Clickable areas: [Rect2, id] in keys-and-pad order.
func _areas() -> Array:
	var out := [[NAME_R, "name"], [Rect2(177, 85, 19, 10), "left_rounds"], [Rect2(281, 85, 19, 10), "right_rounds"]]
	for r in 3:
		for c in 3:
			out.append([Rect2(COL_X[c], GRID_Y + r * 13, CELL_W, 11), "cell%d%d" % [r, c]])
	for k in LEVELS_Y:
		out.append([Rect2(177, LEVELS_Y[k], 19, 10), "left_" + k])
		out.append([Rect2(281, LEVELS_Y[k], 19, 10), "right_" + k])
	for i in 3:
		out.append([BOTTOM[i], ["play", "options", "cancel"][i]])
	return out


func _cell_text(r: int, c: int) -> String:
	var st: Dictionary = settings.stages[STAGES[c]]
	match r:
		0: return [_w(17, "1"), _w(18, "2"), _w(19, "2 AG")][int(st.legs)]
		1: return _w(14, "YES") if bool(st.extra_time) else _w(13, "NO")
	return [_w(13, "NO"), _w(14, "YES"), _w(15, "IF REPLAY")][int(st.penalties)]


func draw_screen() -> void:
	panel(Rect2(9, 31, 302, 189), GREEN_GREY)
	_raised(Rect2(18, 36, 284, 13), GREEN_GREY)
	label(Rect2(18, 36, 284, 14), _w(0, "DESIGN CUP"))
	_raised(Rect2(17, 53, 287, 29), FIELD)
	label(Rect2(17, 53, 287, 11), _w(3, "CUP NAME"), GoalFont.Style.BIG_SILVER)
	fill_rect(NAME_R.grow(1), BLACK)
	fill_rect(NAME_R, MAGENTA.lightened(0.15) if _hover == "name" else MAGENTA)
	fill_rect(Rect2(NAME_R.position.x - 1, NAME_R.end.y, NAME_R.size.x + 1, 1), PINK)
	label(NAME_R.grow_individual(0, 0, 0, 2), String(settings.name) + ("_" if _typing else ""))
	# Rounds (and the teams they make).
	_stepper(85, _w(5, "ROUNDS"), "%d  (%d %s)" % [int(settings.rounds), Cup.teams_for(int(settings.rounds)), _w(6, "TEAMS")], "rounds")
	# The grid.
	for c in 3:
		label(Rect2(COL_X[c], 97, CELL_W, 9), [_w(10, "PRE-SEMI"), _w(11, "SEMI"), _w(12, "FINAL")][c], GoalFont.Style.SMALL_SILVER)
	for r in 3:
		var y := GRID_Y + r * 13
		_raised(Rect2(18, y, 96, 10), FIELD)
		label(Rect2(18, y, 96, 11), [_w(7, "LEGS"), _w(8, "EXTRA TIME"), _w(9, "PENALTIES")][r], GoalFont.Style.SMALL_SILVER)
		for c in 3:
			var cell := Rect2(COL_X[c], y, CELL_W, 10)
			fill_rect(cell.grow(1), BLACK)
			fill_rect(cell, MAGENTA.lightened(0.2) if _hover == "cell%d%d" % [r, c] else MAGENTA)
			label(cell.grow_individual(0, 0, 0, 1), _cell_text(r, c), GoalFont.Style.SMALL_SILVER)
	_stepper(LEVELS_Y.cl, _w(23, "COMPUTER LEVEL"), _levels[int(settings.computer_level)], "cl")
	_stepper(LEVELS_Y.hl, _w(24, "HUMAN LEVEL"), _levels[int(settings.human_level)], "hl")
	_stepper(LEVELS_Y.df, "DIFFICULTY", String(MatchLevels.NAMES[int(settings.difficulty)]).to_upper(), "df")
	_stepper(LEVELS_Y.kl, "KEEPER LEVEL", String(MatchLevels.NAMES[int(settings.keeper_level)]).to_upper(), "kl")
	for i in BOTTOM.size():
		var id: String = ["play", "options", "cancel"][i]
		_arrow(BOTTOM[i], id, "")
		label(BOTTOM[i].grow_individual(0, 0, 0, 2), [_w(1, "PLAY"), _w(4, "OPTIONS"), _w(2, "CANCEL")][i], GoalFont.Style.BIG_SILVER)


func _stepper(y: float, text: String, value: String, key: String) -> void:
	_raised(Rect2(18, y, 151, 10), FIELD)
	label(Rect2(18, y, 151, 11), text, GoalFont.Style.SMALL_SILVER)
	_arrow(Rect2(177, y, 19, 10), "left_" + key, "<")
	fill_rect(Rect2(201, y, 75, 11), BLACK)
	fill_rect(Rect2(202, y + 1, 74, 10), MAGENTA)
	label(Rect2(202, y + 1, 74, 11), value, GoalFont.Style.SMALL_SILVER)
	_arrow(Rect2(281, y, 19, 10), "right_" + key, ">")


func _arrow(face: Rect2, id: String, text: String) -> void:
	button(face, false, FIELD.lightened(0.15) if _hover == id else FIELD)
	fill_rect(Rect2(face.position - Vector2(2, 2), Vector2(face.size.x + 4, 2)), FIELD_HI)
	if text != "":
		label(face.grow_individual(0, 0, 0, 2), text, GoalFont.Style.BIG_SILVER)


func _raised(r: Rect2, fill: Color) -> void:
	var o := r.grow(1)
	fill_rect(o, DARK)
	fill_rect(Rect2(o.position, Vector2(o.size.x - 1, 1)), EDGE)
	fill_rect(Rect2(o.position, Vector2(1, o.size.y - 1)), EDGE)
	fill_rect(r, fill)


func _hit(p: Vector2) -> String:
	for a in _areas():
		if (a[0] as Rect2).grow(1).has_point(p):
			return a[1]
	return ""


func _change(id: String, d: int) -> void:
	var key := id.get_slice("_", 1)
	match key:
		"rounds": settings.rounds = clampi(int(settings.rounds) + d, 1, Cup.MAX_ROUNDS)
		"cl": settings.computer_level = clampi(int(settings.computer_level) + d, 0, 4)
		"hl": settings.human_level = clampi(int(settings.human_level) + d, 0, 4)
		"df": settings.difficulty = clampi(int(settings.difficulty) - d, 0, 2)   # 0 is hard: right is harder
		"kl": settings.keeper_level = clampi(int(settings.keeper_level) - d, 0, 2)
	queue_redraw()


func _cycle(id: String) -> void:
	var r := int(id[4])
	var c := int(id[5])
	var st: Dictionary = settings.stages[STAGES[c]]
	match r:
		0: st.legs = (int(st.legs) + 1) % 3
		1: st.extra_time = not bool(st.extra_time)
		2: st.penalties = (int(st.penalties) + 1) % 3
	queue_redraw()


func _press(id: String) -> void:
	_typing = id == "name"
	if id.begins_with("left_"):
		_change(id, -1)
	elif id.begins_with("right_"):
		_change(id, 1)
	elif id.begins_with("cell"):
		_cycle(id)
	match id:
		"play": play.emit(settings)
		"options": options.emit()
		"cancel": cancelled.emit()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _typing and event is InputEventKey and event.pressed:
		if event.keycode == KEY_BACKSPACE:
			settings.name = String(settings.name).left(-1)
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			_typing = false
		elif event.unicode >= 32 and event.unicode < 127 and String(settings.name).length() < 24:
			settings.name = String(settings.name) + char(event.unicode).to_upper()
		queue_redraw()
		accept_event()
		return
	if event is InputEventMouseMotion:
		var h := _hit(to_amiga(event.position))
		if h != "" and h != _hover:
			_hover = h
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var h := _hit(to_amiga(event.position))
		if h != "":
			_hover = h
			_press(h)
	elif event.is_action_pressed("ui_accept"):
		_press(_hover)
		accept_event()
	elif event.is_action_pressed("ui_cancel"):
		cancelled.emit()
		accept_event()
	else:
		for action in ["ui_up", "ui_down", "ui_left", "ui_right"]:
			if event.is_action_pressed(action):
				_move(action)
				accept_event()
				return


## Keys and pad: up/down through the lines, left/right along a line (a stepper's arrows change
## its value; the grid's cells and the buttons are stepped through).
func _move(action: String) -> void:
	var lines := [["name"], ["right_rounds"], ["cell00", "cell01", "cell02"], ["cell10", "cell11", "cell12"],
		["cell20", "cell21", "cell22"], ["right_cl"], ["right_hl"], ["right_df"], ["right_kl"], ["play", "options", "cancel"]]
	var li := 0
	var ci := 0
	for i in lines.size():
		for j in lines[i].size():
			var h := _hover.replace("left_", "right_")
			if lines[i][j] == h:
				li = i
				ci = j
	if action in ["ui_up", "ui_down"]:
		li = posmod(li + (1 if action == "ui_down" else -1), lines.size())
		_hover = lines[li][mini(ci, lines[li].size() - 1)]
	elif _hover.begins_with("left_") or _hover.begins_with("right_"):
		_change(_hover, -1 if action == "ui_left" else 1)
		_hover = ("left_" if action == "ui_left" else "right_") + _hover.get_slice("_", 1)
	else:
		var line: Array = lines[li]
		_hover = line[posmod(ci + (1 if action == "ui_right" else -1), line.size())]
	queue_redraw()


func focus_rect() -> Rect2:
	for a in _areas():
		if a[1] == _hover:
			return a[0]
	return Rect2()
