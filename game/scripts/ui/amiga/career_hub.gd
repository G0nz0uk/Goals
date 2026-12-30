extends AmigaScreen
## v2 career hub (not in the original; career.gd). Drawn in the league screens' style (the
## $159 panel with $026/$6AD edges, $351 green header boxes, the original fonts): the club,
## the season and division, the club's place in the table, its next matches (H home, A away),
## its last result and last season, and PLAY / SKIP / TABLE / EXIT. When every fixture of the
## season is played it shows the season's end (champions, promoted, relegated) and NEXT SEASON.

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
const SILVER := Color(0.75, 0.9, 1.0)
const ROWS := 7
const PLAYING := [["play", Rect2(29, 207, 64, 10), "PLAY"], ["skip", Rect2(99, 207, 64, 10), "SKIP"],
	["table", Rect2(169, 207, 64, 10), "TABLE"], ["exit", Rect2(240, 207, 63, 10), "EXIT"]]
const SEASON_END := [["next", Rect2(29, 207, 134, 10), "NEXT SEASON"], ["table", Rect2(169, 207, 64, 10), "TABLE"],
	["exit", Rect2(240, 207, 63, 10), "EXIT"]]

var career: Career
var _hover := 0


func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	grab_focus.call_deferred()


func _buttons() -> Array:
	return SEASON_END if career and career.over() else PLAYING


func draw_screen() -> void:
	fill_rect(Rect2(22, 32, 288, 189), NAVY)
	fill_rect(Rect2(22, 32, 286, 3), SKY)
	fill_rect(Rect2(25, 35, 281, 9), BLUE)
	fill_rect(Rect2(23, 47, 286, 173), BLUE)
	fill_rect(Rect2(22, 47, 1, 173), PALE)
	if career == null:
		label(Rect2(25, 35, 281, 10), "CAREER")
		return
	var l := career.league()
	label(Rect2(25, 35, 281, 10), career.club_name())
	label(Rect2(25, 49, 281, 9), "%s  %s" % [career.season_text(), l.name], GoalFont.Style.SMALL_SILVER)
	var row: Dictionary = {}
	for r in l.table():
		if l.teams[r.team].spec == career.club:
			row = r
	label(Rect2(25, 59, 281, 9), "POSITION %s   PLAYED %d   POINTS %d" % [Career.ordinal(career.position()), row.get("p", 0), row.get("pts", 0)],
		GoalFont.Style.SMALL_ORANGE)
	if career.over():
		_draw_season_end()
	else:
		_draw_fixtures()
	if not career.history.is_empty():
		var h: Dictionary = career.history[-1]
		var text := "LAST SEASON: %s IN %s" % [Career.ordinal(h.position), career.division_names[h.division]]
		if h.outcome != "":
			text += ", " + h.outcome
		label(Rect2(25, 192, 281, 9), text, GoalFont.Style.SMALL_SILVER)
	var buttons := _buttons()
	for i in buttons.size():
		var face: Rect2 = buttons[i][1]
		fill_rect(Rect2(face.position - Vector2(2, 2), Vector2(face.size.x + 3, 13)), SHADE)
		fill_rect(Rect2(face.position - Vector2(1, 2), Vector2(face.size.x + 1, 2)), GREEN_HI)
		fill_rect(face, GREEN.lightened(0.15) if i == _hover else GREEN)
		label(face.grow_individual(0, 0, 0, 2), buttons[i][2], GoalFont.Style.SMALL_SILVER)


func _header(y: float, text: String) -> void:
	var r := Rect2(29, y, 274, 7)
	_box(r, GREEN, GREEN_HI, SHADE)
	label(r.grow_individual(0, 0, 0, 2), text, GoalFont.Style.SMALL_SILVER)


func _draw_fixtures() -> void:
	_header(72, "NEXT MATCHES")
	var next := career.upcoming(ROWS)
	for i in next.size():
		var y := 83.0 + i * 10
		var ha := Rect2(29, y, 17, 7)
		var team := Rect2(49, y, 254, 7)
		_box(ha, BLUE, SKY, NAVY)
		_box(team, BLACK if i == 0 else SLATE, TOP, NAVY)
		label(ha.grow_individual(0, 0, 0, 2), "H" if next[i].home else "A", GoalFont.Style.SMALL_ORANGE)
		label(team.grow_individual(0, 0, 0, 2), next[i].opponent, GoalFont.Style.SMALL_ORANGE)
	var last := _last_result()
	if last != "":
		label(Rect2(25, 160, 281, 9), "LAST RESULT", GoalFont.Style.SMALL_SILVER)
		label(Rect2(25, 170, 281, 9), last, GoalFont.Style.BIG_SILVER, SILVER)


func _draw_season_end() -> void:
	var st := career.standings()
	_header(72, "%s FINAL" % career.season_text())
	var lines: Array = []
	for d in career.divisions.size():
		lines.append(["%s CHAMPIONS: %s" % [career.division_names[d], career.name_of(st.champions[d])], GoalFont.Style.SMALL_ORANGE])
	if not st.up.is_empty():
		lines.append(["PROMOTED: " + ", ".join(st.up.map(func(s): return career.name_of(s))), GoalFont.Style.SMALL_SILVER])
		lines.append(["RELEGATED: " + ", ".join(st.down.map(func(s): return career.name_of(s))), GoalFont.Style.SMALL_SILVER])
	for i in lines.size():
		label(Rect2(25, 84 + i * 11, 281, 9), lines[i][0], lines[i][1])
	var outcome := career.outcome(st)
	var text := "%s FINISHED %s IN %s" % [career.club_name(), Career.ordinal(career.position()), career.division_names[career.division()]]
	label(Rect2(25, 150, 281, 9), text, GoalFont.Style.SMALL_ORANGE)
	if outcome != "":
		label(Rect2(25, 164, 281, 11), outcome, GoalFont.Style.BIG_SILVER, SILVER)


## The club's latest played match, "HOME 2 AWAY 1".
func _last_result() -> String:
	var l := career.league()
	for i in range(l.fixtures.size() - 1, -1, -1):
		var f: Dictionary = l.fixtures[i]
		if f.played and l.human_in(i):
			return "%s %d %s %d" % [l.team_name(f.home), f.home_goals, l.team_name(f.away), f.away_goals]
	return ""


func _box(r: Rect2, fill: Color, hi: Color, lo: Color) -> void:
	fill_rect(r.grow(1), lo)
	fill_rect(Rect2(r.position - Vector2(1, 1), Vector2(r.size.x + 1, 1)), hi)
	fill_rect(Rect2(r.position - Vector2(1, 1), Vector2(1, r.size.y + 1)), hi)
	fill_rect(r, fill)


func _gui_input(event: InputEvent) -> void:
	var buttons := _buttons()
	_hover = clampi(_hover, 0, buttons.size() - 1)
	if event is InputEventMouseMotion:
		var h := _hit(to_amiga(event.position))
		if h >= 0 and h != _hover:
			_hover = h
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var h := _hit(to_amiga(event.position))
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


func _hit(p: Vector2) -> int:
	var buttons := _buttons()
	for i in buttons.size():
		if (buttons[i][1] as Rect2).grow(2).has_point(p):
			return i
	return -1


## The pointer rolls to the button chosen by keys or pad (AmigaScreen).
func focus_rect() -> Rect2:
	var buttons := _buttons()
	return buttons[_hover][1] if _hover >= 0 and _hover < buttons.size() else Rect2()
