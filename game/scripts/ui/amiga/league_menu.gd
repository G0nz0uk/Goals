extends AmigaScreen
## THE GOAL! LEAGUE menu, rebuilt from the recording (reference/session3 frame 575, measured
## with tools/winuae/measure_screen.py): a $159 blue panel with $026/$6AD edges, the title bar,
## NEW COMPETITION / RESTART / LOAD / CONTINUE / EXIT as $456 buttons with $9AB tops and $8CF
## left edges. Words from text.eng (LeagueCup).
## v2: CONTINUE carries on with the current league (kept between sessions), RESTART plays it
## again from the first fixture, LOAD reads the league saved with SAVE on the table screen.

signal chosen(id: String)

const BLUE := Color8(0x11, 0x55, 0x99)       # $159
const NAVY := Color8(0x00, 0x22, 0x66)       # $026
const SKY := Color8(0x66, 0xaa, 0xdd)        # $6AD
const PALE := Color8(0x88, 0xcc, 0xff)       # $8CF
const TOP := Color8(0x99, 0xaa, 0xbb)        # $9AB
const SLATE := Color8(0x44, 0x55, 0x66)      # $456
const BUTTONS := [
	["new", 2, Rect2(50, 81, 101, 19)], ["restart", 3, Rect2(179, 82, 101, 19)],
	["load", 45, Rect2(50, 120, 101, 19)], ["continue", 5, Rect2(179, 120, 101, 19)],
	["exit", 4, Rect2(89, 157, 156, 14)],
]

## v2 (28 Dec): with a sixth beside EXIT, a country's own league or cup (CountryComps); its words follow.
const WITH_COUNTRY := [
	["new", 2, Rect2(50, 81, 101, 19)], ["restart", 3, Rect2(179, 82, 101, 19)],
	["load", 45, Rect2(50, 120, 101, 19)], ["continue", 5, Rect2(179, 120, 101, 19)],
	["exit", 4, Rect2(50, 154, 101, 19)],
]
const COUNTRY := ["real", -1, Rect2(179, 154, 101, 19)]

var title := "THE GOAL! LEAGUE"
## The buttons [id, text.eng LeagueCup word (-1: none), face, own text]; career mode
## (v2) sets its own.
var buttons: Array = BUTTONS
var _words := PackedStringArray()
var _hover := 0


func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	grab_focus.call_deferred()
	_words = GameText.decode(OriginalBinary.file("text.eng")).sections.get("LeagueCup", PackedStringArray())


func _w(i: int, fallback: String) -> String:
	return _words[i].strip_edges().to_upper() if i >= 0 and i < _words.size() else fallback


func draw_screen() -> void:
	fill_rect(Rect2(21, 47, 287, 160), NAVY)
	fill_rect(Rect2(22, 47, 284, 3), SKY)
	fill_rect(Rect2(21, 47, 4, 159), PALE)
	fill_rect(Rect2(25, 50, 279, 14), BLUE)
	label(Rect2(25, 51, 279, 14), title, GoalFont.Style.BIG_SILVER, Color(0.75, 0.9, 1.0))
	fill_rect(Rect2(22, 66, 285, 121), BLUE)
	for y in [69, 179]:
		fill_rect(Rect2(25, y, 278, 2), NAVY)
		fill_rect(Rect2(25, y + 2, 278, 1), SKY)
	fill_rect(Rect2(22, 187, 284, 3), SKY)
	fill_rect(Rect2(22, 190, 285, 16), BLUE)
	for i in buttons.size():
		var face: Rect2 = buttons[i][2]
		_button(face, i == _hover)
		label(face.grow_individual(0, 0, 0, 2), fit_lines(_w(buttons[i][1], buttons[i][3] if buttons[i].size() > 3 else buttons[i][0].to_upper()), face.size.x - 4))


func _button(face: Rect2, lit: bool) -> void:
	fill_rect(Rect2(face.position + Vector2(4, 4), face.size + Vector2(3, 3)), BLACK)
	fill_rect(face.grow(3), NAVY)
	fill_rect(Rect2(face.position - Vector2(3, 3), Vector2(face.size.x + 3, 3)), TOP)
	fill_rect(Rect2(face.position - Vector2(3, 2), Vector2(3, face.size.y + 2)), PALE)
	fill_rect(face, SLATE.lightened(0.2) if lit else SLATE)


func _gui_input(event: InputEvent) -> void:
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
	else:
		for action in ["ui_up", "ui_down", "ui_left", "ui_right"]:
			if event.is_action_pressed(action):
				var order := {"ui_left": -1, "ui_right": 1, "ui_up": -2, "ui_down": 2}
				_hover = clampi(_hover + int(order[action]), 0, buttons.size() - 1)
				queue_redraw()
				accept_event()
				return


func _hit(p: Vector2) -> int:
	for i in buttons.size():
		if (buttons[i][2] as Rect2).grow(3).has_point(p):
			return i
	return -1


## The pointer rolls to the button chosen by keys or pad (AmigaScreen).
func focus_rect() -> Rect2:
	return buttons[_hover][2] if _hover >= 0 and _hover < buttons.size() else Rect2()
