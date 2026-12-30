extends AmigaScreen
## "SINGLE MATCH", rebuilt from the recording (reference/session1 frames 240-310, measured with
## tools/winuae/measure_screen.py): a $676 panel, title bar, and per side a TEAM field, a J/C
## (joystick/computer) box, a NAME field and a SPEED box, then PLAY and QUIT.
## SPEED is Novice/Amateur/Semi-Pro/Pro/Ace (text.eng Options), i.e. the match-speed table
## 150/200/250/300/320 in master.dex, which sets each side's players' pace.

signal play
signal quit
signal pick_team(side: int)

const PANEL_C := Color8(0x66, 0x77, 0x66)    # $676
const FIELD := Color8(0x44, 0x55, 0x88)      # $458
const FIELD_HI := Color8(0x77, 0x88, 0xcc)   # $78C
const TEAM_F := [Rect2(54, 68, 164, 14), Rect2(54, 137, 164, 14)]
const NAME_F := [Rect2(54, 101, 164, 14), Rect2(54, 171, 164, 14)]
const JC_F := [Rect2(32, 84, 18, 15), Rect2(31, 154, 18, 15)]
const SPEED_F := [Rect2(223, 84, 75, 15), Rect2(223, 154, 75, 15)]
const PLAY_B := Rect2(30, 196, 111, 16)
const QUIT_B := Rect2(181, 196, 111, 16)
const SPEEDS := ["NOVICE", "AMATEUR", "SEMI-PRO", "PRO", "ACE"]

var teams := ["european.tms:Aberdeen", "european.tms:Aberdeen"]
var controllers := ["J", "C"]
var names := ["PLAYER 1", "COMPUTER"]
var speeds := [2, 2]
var _hover := ""


func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	grab_focus.call_deferred()


func draw_screen() -> void:
	panel(Rect2(9, 32, 302, 189), PANEL_C)
	panel(Rect2(20, 36, 283, 19), PANEL_C)
	label(Rect2(20, 36, 283, 19), "SINGLE MATCH")
	for side in 2:
		var top: float = TEAM_F[side].position.y
		label(Rect2(54, top - 11, 164, 10), "TEAM", GoalFont.Style.BIG_SILVER)
		label(Rect2(54, NAME_F[side].position.y - 11, 164, 10), "NAME", GoalFont.Style.BIG_SILVER)
		if side == 0:
			label(Rect2(223, 73, 75, 10), "SPEED", GoalFont.Style.BIG_SILVER)
		_field(TEAM_F[side], _team_name(side), "team%d" % side)
		_field(NAME_F[side], names[side], "name%d" % side)
		_field(JC_F[side], controllers[side], "jc%d" % side)
		_field(SPEED_F[side], SPEEDS[speeds[side]], "speed%d" % side)
	for b in [[PLAY_B, "PLAY", "play"], [QUIT_B, "QUIT", "quit"]]:
		button(b[0], false, FIELD.lightened(0.15) if _hover == b[2] else FIELD)
		fill_rect(Rect2(b[0].position - Vector2(2, 2), Vector2(b[0].size.x + 4, 2)), FIELD_HI)
		label(b[0], b[1], GoalFont.Style.BIG_SILVER)


func _field(r: Rect2, text: String, id: String) -> void:
	fill_rect(r.grow(1), DARK)
	fill_rect(Rect2(r.position.x - 1, r.end.y, r.size.x + 2, 1), Color8(0xaa, 0xbb, 0xaa))
	fill_rect(r, FIELD.lightened(0.12) if _hover == id else FIELD)
	label(r, text)


func _team_name(side: int) -> String:
	var t := Teams.find(teams[side])
	return t.name.to_upper() if t else "?"


func _areas() -> Array:
	var out := []
	for side in 2:
		out.append([TEAM_F[side], "team%d" % side])
		out.append([JC_F[side], "jc%d" % side])
		out.append([SPEED_F[side], "speed%d" % side])
	out.append([PLAY_B, "play"])
	out.append([QUIT_B, "quit"])
	return out


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var id := _hit(to_amiga(event.position))
		if id != _hover:
			_hover = id
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		var id := _hit(to_amiga(event.position))
		if id != "":
			_press(id, -1 if event.button_index == MOUSE_BUTTON_RIGHT else 1)
	elif event.is_action_pressed("ui_accept"):
		_press(_hover if _hover != "" else "play", 1)
		accept_event()
	elif event.is_action_pressed("ui_cancel"):
		quit.emit()
		accept_event()
	else:
		for action in ["ui_up", "ui_down", "ui_left", "ui_right"]:
			if event.is_action_pressed(action):
				_move(action)
				accept_event()
				return


func _hit(p: Vector2) -> String:
	for a in _areas():
		if (a[0] as Rect2).grow(2).has_point(p):
			return a[1]
	return ""


## Pad/keys: move between fields in screen order.
func _move(action: String) -> void:
	var order := ["team0", "jc0", "speed0", "team1", "jc1", "speed1", "play", "quit"]
	var i := order.find(_hover)
	match action:
		"ui_down", "ui_right": i += 1
		_: i -= 1
	_hover = order[posmod(i, order.size())]
	queue_redraw()


func _press(id: String, step: int) -> void:
	match id:
		"play": play.emit()
		"quit": quit.emit()
		"team0": pick_team.emit(0)
		"team1": pick_team.emit(1)
		"jc0":
			# v2: the home side J or C (C v C: a match to watch, GoalSimulation.set_home_computer).
			controllers[0] = "C" if controllers[0] == "J" else "J"
			names[0] = "PLAYER 1" if controllers[0] == "J" else "COMPUTER 1"
		"jc1":
			# v2 (owner, 7 Dec): the away side J, player 2 on the same computer
			# (OriginalAssets.away_human; GoalSimulation.player2).
			controllers[1] = "C" if controllers[1] == "J" else "J"
			names[1] = "PLAYER 2" if controllers[1] == "J" else "COMPUTER"
		"speed0", "speed1":
			var side := int(id.right(1))
			speeds[side] = posmod(speeds[side] + step, SPEEDS.size())
	queue_redraw()


## The pointer rolls to the button chosen by keys or pad (AmigaScreen).
func focus_rect() -> Rect2:
	for a in _areas():
		if a[1] == _hover:
			return a[0]
	return Rect2()
