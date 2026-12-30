extends Control
## The modern style's DESIGN LEAGUE (owner, 5 Dec: "make the menus look even better"): the
## league's name (typed), then the original's five settings as rows with < > (number of teams,
## times each pair meets, points for a win, the computer's and the human teams' levels NOVICE ...
## ACE), the matches each team plays, and CHOOSE TEAMS. Same settings, limits and signals as the
## original-style screen (amiga/design_league.gd).

signal play(settings: Dictionary)
signal options
signal cancelled

const LEVELS := ["Novice", "Amateur", "Semi-Pro", "Pro", "Ace"]
const ROWS := [["teams", "Number of teams"], ["plays", "Times each pair meets"], ["win_points", "Points for a win"],
	["computer_level", "Computer teams' level"], ["human_level", "Human teams' level"],
	["difficulty", "Computer difficulty"], ["keeper_level", "Keeper level"]]   # the last two: v2, 28 Dec (MatchLevels)
const LIMITS := {"teams": [2, League.MAX_TEAMS], "plays": [1, 4], "win_points": [1, 5], "computer_level": [0, 4], "human_level": [0, 4],
	"difficulty": [0, 2], "keeper_level": [0, 2]}

var settings := {"name": "THE GOAL! LEAGUE", "teams": 4, "plays": 2, "win_points": 3, "computer_level": 0, "human_level": 2,
	"difficulty": MatchLevels.options()[0], "keeper_level": MatchLevels.options()[1]}

## v2: DESIGN CUP (cup = true; the original's words, text.eng DesignCup): rounds, then the legs,
## extra time and penalties of the stage shown (pre-semi, semi, final), and the levels. Settings:
## {name, rounds, stage (shown), stages: Cup.stages, computer_level, human_level}.
var cup := false
const CUP_ROWS := [["rounds", "Rounds"], ["stage", "Rules for"], ["legs", "Legs"], ["extra_time", "Extra time"],
	["penalties", "Penalties"], ["computer_level", "Computer teams' level"], ["human_level", "Human teams' level"],
	["difficulty", "Computer difficulty"], ["keeper_level", "Keeper level"]]
const STAGES := ["early", "semi", "final"]
const STAGE_NAMES := ["Rounds before the semis", "Semi-finals", "Final"]


static func cup_settings() -> Dictionary:
	return {"name": "THE GOAL! CUP", "rounds": 3, "stage": 0, "stages": Cup.new().stages.duplicate(true), "computer_level": 0, "human_level": 2,
		"difficulty": MatchLevels.options()[0], "keeper_level": MatchLevels.options()[1]}


func _rows() -> Array:
	return CUP_ROWS if cup else ROWS


func _get_v(key: String) -> int:
	if cup and key in ["legs", "extra_time", "penalties"]:
		return int(settings.stages[STAGES[int(settings.stage)]][key])
	return int(settings[key])


func _set_v(key: String, v: int) -> void:
	if cup and key in ["legs", "extra_time", "penalties"]:
		var st: Dictionary = settings.stages[STAGES[int(settings.stage)]]
		st[key] = (v == 1) if key == "extra_time" else v
	else:
		settings[key] = v


func _limit(key: String) -> Array:
	if not cup:
		return LIMITS[key]
	return {"rounds": [1, Cup.MAX_ROUNDS], "stage": [0, 2], "legs": [0, 2], "extra_time": [0, 1], "penalties": [0, 2],
		"computer_level": [0, 4], "human_level": [0, 4], "difficulty": [0, 2], "keeper_level": [0, 2]}[key]


func _text(key: String, v: int) -> String:
	match key:
		"computer_level", "human_level": return LEVELS[v]
		"difficulty", "keeper_level": return MatchLevels.NAMES[v]
		"rounds": return "%d  (%d teams)" % [v, Cup.teams_for(v)]
		"stage": return STAGE_NAMES[v]
		"legs": return ["One match", "Two (aggregate)", "Two (away goals)"][v]
		"extra_time": return ["No", "Yes"][v]
		"penalties": return ["No (replay)", "Yes", "Only in a replay"][v]
	return str(v)

var _u := 1.0
var _areas: Array = []
var _hover := ""
var _focus := 1                   # 0 name, 1-5 rows, 6 buttons
var _button := 2                  # 0 back, 1 options, 2 choose teams
var _typing := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	resized.connect(queue_redraw)
	grab_focus.call_deferred()


func _draw() -> void:
	_u = ModernStyle.unit(size)
	var u := _u
	ModernStyle.page(self, size)
	_areas = []
	var m := 40 * u
	ModernStyle.text(self, Rect2(m, 30 * u, size.x - 2 * m, 46 * u), "Design Cup" if cup else "Design League", 36 * u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, Rect2(m, 74 * u, size.x - 2 * m, 24 * u), ("A knockout cup: choose the rounds and how ties are settled" if cup
		else ("Your own league of 2026/27 teams" if not Teams.disk_teams() else "Your own league")), 18 * u, ModernStyle.DIM, 0)
	draw_rect(Rect2(m, 102 * u, 64 * u, 3 * u), ModernStyle.ACCENT)
	var w := minf(size.x - 2 * m, 820 * u)
	var x := (size.x - w) / 2.0
	var rows := _rows()
	# Rows as tall as fit between the title and the note above the buttons (the Deck's 800 high,
	# 720 windows: the Cup's seven rows).
	var room := (size.y - 92 * u - 44 * u) - 120 * u - 152 * u + 6 * u
	var rh := clampf(room / rows.size() - 6 * u, 30 * u, 54 * u)
	var card := Rect2(x, 120 * u, w, (24 + 80 + 24 + 24) * u + rows.size() * (rh + 6 * u) - 6 * u)   # name, gap, rows
	ModernStyle.box(self, card, ModernStyle.CARD, 16 * u, ModernStyle.CARD_EDGE, 1.0)
	var inner := card.grow(-24 * u)
	# The name.
	ModernStyle.text(self, Rect2(inner.position.x, inner.position.y, inner.size.x, 24 * u), "CUP NAME" if cup else "LEAGUE NAME", 15 * u, ModernStyle.DIM, 0)
	var nr := Rect2(inner.position.x, inner.position.y + 28 * u, inner.size.x, 52 * u)
	ModernStyle.field(self, nr, String(settings.name).capitalize() if not _typing else String(settings.name), "Type a name", u, _typing or (_focus == 0 and has_focus()))
	if not _typing:
		ModernStyle.text(self, nr.grow_individual(0, 0, -20 * u, 0), "Click or fire to type", 13 * u, ModernStyle.DIM, 2)
	_areas.append(["name", nr])
	# The settings.
	var y := nr.end.y + 24 * u
	for i in rows.size():
		var key: String = rows[i][0]
		var value := _text(key, _get_v(key))
		var r := Rect2(inner.position.x, y + i * (rh + 6 * u), inner.size.x, rh)
		var id := "row%d" % i
		var arrows := ModernStyle.stepper(self, r, rows[i][1], value, u, _focus == i + 1 and has_focus() and not _typing, _hover.trim_prefix(id + ":"))
		_areas.append([id + ":left", arrows[0]])
		_areas.append([id + ":right", arrows[1]])
		_areas.append([id, r])
	var note := ""
	if cup:
		note = "%d teams: %s" % [Cup.teams_for(int(settings.rounds)), ", ".join(range(int(settings.rounds)).map(func(r): return Cup.round_name(r, int(settings.rounds)).capitalize()))]
	else:
		var per := League.matches_per_team(settings.teams, settings.plays)
		note = "Each team plays %d matches, %d in all" % [per, per * int(settings.teams) / 2]
	ModernStyle.text(self, Rect2(inner.position.x, card.end.y + 8 * u, inner.size.x, 30 * u), note, 17 * u, ModernStyle.DIM, 1)
	# Buttons.
	var bw := 220 * u
	var bh := 54 * u
	var by := size.y - 92 * u
	var total := bw * 3 + 24 * u * 2
	var bx := (size.x - total) / 2.0
	var names := [["back", "BACK", false], ["options", "OPTIONS", false], ["play", "CHOOSE TEAMS", true]]
	for i in 3:
		var r := Rect2(bx + i * (bw + 24 * u), by, bw, bh)
		ModernStyle.button(self, r, names[i][1], u, _hover == names[i][0] or (_focus == _rows().size() + 1 and _button == i and has_focus()), names[i][2])
		_areas.append([names[i][0], r])


func _hit(p: Vector2) -> String:
	for a in _areas:
		if (a[1] as Rect2).has_point(p):
			return a[0]
	return ""


func _step(i: int, d: int) -> void:
	var key: String = _rows()[i][0]
	var lim := _limit(key)
	if key in MatchLevels.KEYS:
		d = -d   # 0 is hard: right is harder, as NOVICE to ACE
	_set_v(key, clampi(_get_v(key) + d, lim[0], lim[1]))


func _press(id: String) -> void:
	_typing = id == "name"
	if id.begins_with("row"):
		var i := int(id.get_slice(":", 0).trim_prefix("row"))
		_focus = i + 1
		if id.ends_with(":left"):
			_step(i, -1)
		elif id.ends_with(":right"):
			_step(i, 1)
	match id:
		"name": _focus = 0
		"back": cancelled.emit()
		"options": options.emit()
		"play": play.emit(settings)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _typing and event is InputEventKey and event.pressed:
		if event.keycode == KEY_BACKSPACE:
			settings.name = String(settings.name).left(-1)
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_TAB]:
			_typing = false
		elif event.unicode >= 32 and event.unicode < 127 and String(settings.name).length() < 24:
			settings.name = String(settings.name) + char(event.unicode).to_upper()
		queue_redraw()
		accept_event()
		return
	if event is InputEventMouseMotion:
		var h := _hit(event.position)
		if h != _hover:
			_hover = h
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var h := _hit(event.position)
		_typing = false
		if h != "":
			_press(h)
		queue_redraw()
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		if _focus == 0:
			_press("name")
		elif _focus == _rows().size() + 1:
			_press(["back", "options", "play"][_button])
		else:
			_focus = _rows().size() + 1
			_button = 2
		queue_redraw()
		accept_event()
	elif event.is_action_pressed("ui_cancel"):
		cancelled.emit()
		accept_event()
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		_focus = clampi(_focus + (1 if event.is_action_pressed("ui_down") else -1), 0, _rows().size() + 1)
		_hover = ""
		queue_redraw()
		accept_event()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var d := 1 if event.is_action_pressed("ui_right") else -1
		if _focus >= 1 and _focus <= _rows().size():
			_step(_focus - 1, d)
		elif _focus == _rows().size() + 1:
			_button = clampi(_button + d, 0, 2)
		_hover = ""
		queue_redraw()
		accept_event()
