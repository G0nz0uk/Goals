extends AmigaScreen
## DESIGN LEAGUE, rebuilt from the recording (reference/session3 frames 600-650, measured with
## tools/winuae/measure_screen.py): a $676 panel, the title bar, LEAGUE NAME in a $458 box with
## the name on $A05 magenta, five rows (label, ◄, value on magenta, ►), "NUMBER OF MATCHES PER
## TEAM ✱ n" and PLAY / OPTIONS / CANCEL. Words from text.eng (DesignLeague, Options).
## v2: the name is typed on the keyboard when the name box is clicked; the team range is
## 2-20 and plays 1-4 (the original's limits aren't traced); points for a win 1-5.
## 28 Dec (the owner): DIFFICULTY and KEEPER LEVEL added (MatchLevels), so the rows are lower and closer than the recording's
## (it has five, 16 high at 86, 106, 126, 146 and 166).

signal play(settings: Dictionary)
signal options
signal cancelled

const GREEN_GREY := Color8(0x66, 0x77, 0x66)  # $676
const EDGE := Color8(0xaa, 0xbb, 0xaa)        # $ABA
const FIELD := Color8(0x44, 0x55, 0x88)       # $458
const FIELD_HI := Color8(0x77, 0x88, 0xcc)    # $78C
const MAGENTA := Color8(0xaa, 0x00, 0x55)     # $A05
const PINK := Color8(0xff, 0x55, 0x77)        # $F57
const ROW_Y := [85, 99, 113, 127, 141, 155, 169]
const BOTTOM := [Rect2(20, 200, 80, 13), Rect2(119, 200, 81, 13), Rect2(221, 200, 80, 13)]
const NAME_R := Rect2(22, 64, 277, 13)
const LEVELS := ["NOVICE", "AMATEUR", "SEMI-PRO", "PRO", "ACE"]

var settings := {"name": "THE GOAL! LEAGUE", "teams": 4, "plays": 2, "win_points": 3, "computer_level": 0, "human_level": 2,
	"difficulty": MatchLevels.options()[0], "keeper_level": MatchLevels.options()[1]}
var _words := PackedStringArray()
var _levels: Array = LEVELS.duplicate()
var _hover := "play"
var _typing := false


func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	grab_focus.call_deferred()
	var gt := GameText.decode(OriginalBinary.file("text.eng"))
	_words = gt.sections.get("DesignLeague", PackedStringArray())
	var opts: PackedStringArray = gt.sections.get("Options", PackedStringArray())
	if opts.size() > 25:
		_levels = [opts[21], opts[22], opts[23], opts[24], opts[25]].map(func(s): return s.strip_edges().to_upper())


func _w(i: int, fallback: String) -> String:
	return _words[i].strip_edges().to_upper() if i >= 0 and i < _words.size() else fallback


func _rows() -> Array:
	return [[4, "teams"], [5, "plays"], [6, "win_points"], [11, "computer_level"], [12, "human_level"],
		[-1, "difficulty"], [-1, "keeper_level"]]


func draw_screen() -> void:
	panel(Rect2(9, 31, 302, 189), GREEN_GREY)
	_raised(Rect2(18, 36, 284, 13), GREEN_GREY)
	label(Rect2(18, 36, 284, 14), _w(0, "DESIGN LEAGUE"))
	_raised(Rect2(17, 53, 287, 29), FIELD)
	label(Rect2(17, 53, 287, 11), _w(1, "LEAGUE NAME"), GoalFont.Style.BIG_SILVER)
	fill_rect(NAME_R.grow(1), BLACK)
	fill_rect(NAME_R, MAGENTA.lightened(0.15) if _hover == "name" else MAGENTA)
	fill_rect(Rect2(NAME_R.position.x - 1, NAME_R.end.y, NAME_R.size.x + 1, 1), PINK)
	label(NAME_R.grow_individual(0, 0, 0, 2), settings.name + ("_" if _typing else ""))
	var rows := _rows()
	for i in rows.size():
		var y: float = ROW_Y[i]
		_raised(Rect2(18, y, 151, 11), FIELD)
		label(Rect2(18, y, 151, 12), _w(rows[i][0], String(rows[i][1]).to_upper().replace("_", " ")), GoalFont.Style.SMALL_SILVER)
		_arrow(Rect2(177, y + 1, 19, 10), "left%d" % i, "<")
		fill_rect(Rect2(201, y, 75, 12), BLACK)
		fill_rect(Rect2(202, y + 1, 74, 11), MAGENTA)
		var key: String = rows[i][1]
		var v: int = settings[key]
		label(Rect2(202, y + 1, 74, 12), String(MatchLevels.NAMES[v]).to_upper() if key in MatchLevels.KEYS else (_levels[v] if key.ends_with("level") else str(v)), GoalFont.Style.SMALL_SILVER)
		_arrow(Rect2(281, y + 1, 19, 10), "right%d" % i, ">")
	label(Rect2(17, 186, 287, 9), "%s %d" % [_w(10, "NUMBER OF MATCHES PER TEAM").replace("\u0003", "").strip_edges().replace("  ", " "),
		League.matches_per_team(settings.teams, settings.plays)], GoalFont.Style.SMALL_SILVER)
	for i in BOTTOM.size():
		var id: String = ["play", "options", "cancel"][i]
		_arrow(BOTTOM[i], id, "")
		label(BOTTOM[i].grow_individual(0, 0, 0, 2), [_w(2, "PLAY"), _w(13, "OPTIONS"), _w(3, "CANCEL")][i], GoalFont.Style.BIG_SILVER)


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


func _areas() -> Array:
	var out := [[NAME_R, "name"]]
	for i in ROW_Y.size():
		out.append([Rect2(177, ROW_Y[i] + 1, 19, 10), "left%d" % i])
		out.append([Rect2(281, ROW_Y[i] + 1, 19, 10), "right%d" % i])
	for i in BOTTOM.size():
		out.append([BOTTOM[i], ["play", "options", "cancel"][i]])
	return out


func _hit(p: Vector2) -> String:
	for a in _areas():
		if (a[0] as Rect2).grow(2).has_point(p):
			return a[1]
	return ""


func _step(i: int, d: int) -> void:
	var key: String = _rows()[i][1]
	var limits := {"teams": [2, League.MAX_TEAMS], "plays": [1, 4], "win_points": [1, 5], "computer_level": [0, 4], "human_level": [0, 4],
		"difficulty": [0, 2], "keeper_level": [0, 2]}
	if key in MatchLevels.KEYS:
		d = -d   # 0 is hard: right is harder, as NOVICE to ACE
	settings[key] = clampi(int(settings[key]) + d, limits[key][0], limits[key][1])
	queue_redraw()


func _press(id: String) -> void:
	_typing = id == "name"
	if id.begins_with("left"):
		_step(int(id.trim_prefix("left")), -1)
	elif id.begins_with("right"):
		_step(int(id.trim_prefix("right")), 1)
	match id:
		"play": play.emit(settings)
		"options": options.emit()
		"cancel": cancelled.emit()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _typing and event is InputEventKey and event.pressed:
		if event.keycode == KEY_BACKSPACE:
			settings.name = settings.name.left(-1)
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			_typing = false
		elif event.unicode >= 32 and event.unicode < 127 and settings.name.length() < 24:
			settings.name += char(event.unicode).to_upper()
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


## Pad/keys: up/down between rows; left/right change a row's value or move along the buttons.
func _move(action: String) -> void:
	var order := ["name", "row0", "row1", "row2", "row3", "row4", "row5", "row6", "play"]
	var at := _hover
	if at.begins_with("left") or at.begins_with("right"):
		at = "row" + at.trim_prefix("left").trim_prefix("right")
	if at in ["options", "cancel"]:
		at = "play"
	if action in ["ui_left", "ui_right"]:
		if at.begins_with("row"):
			_step(int(at.trim_prefix("row")), -1 if action == "ui_left" else 1)
			_hover = ("left" if action == "ui_left" else "right") + at.trim_prefix("row")
		elif _hover in ["play", "options", "cancel"]:
			var b := ["play", "options", "cancel"]
			_hover = b[posmod(b.find(_hover) + (1 if action == "ui_right" else -1), 3)]
		queue_redraw()
		return
	var i := posmod(order.find(at) + (1 if action == "ui_down" else -1), order.size())
	_hover = order[i] if not order[i].begins_with("row") else "right" + order[i].trim_prefix("row")
	queue_redraw()


## The pointer rolls to the button chosen by keys or pad (AmigaScreen).
func focus_rect() -> Rect2:
	for a in _areas():
		if a[1] == _hover:
			return a[0]
	return Rect2()
