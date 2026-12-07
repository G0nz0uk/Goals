extends AmigaScreen
## MATCH REPORT, rebuilt from the recording (reference/session4 frame 6600, measured with
## tools/winuae/measure_screen.py): kits, names in kit colour and the score along the top, twelve
## rows of figures for each side, each side's scorers along the bottom with CONTINUE between.
## Row names come from text.eng MatchReport, in the order the original shows them.
##
## v2 counts what its match flow knows: the score, corners, throw-ins, goal kicks, and
## percentage play (ticks with each side on the ball; the original's own measure is not
## traced). Rows v2 doesn't count yet show "-". Scorers: "NAME(goals)", two to a line.

signal done

const GREY := Color8(0x55, 0x55, 0x55)       # $555
const EDGE := Color8(0xaa, 0xbb, 0xaa)       # $ABA
const FIELD := Color8(0x44, 0x55, 0x88)      # $458
const FIELD_HI := Color8(0x77, 0x88, 0xcc)   # $78C

const KIT_AT := [Vector2(33, 34), Vector2(274, 34)]
const TITLE := Rect2(62, 38, 209, 11)
const NAME_BOX := [Rect2(34, 60, 111, 8), Rect2(189, 60, 111, 8)]
const SCORE_BOX := [Rect2(147, 60, 17, 8), Rect2(170, 60, 17, 8)]
const ROW_Y := [82, 90, 99, 108, 116, 125, 133, 143, 151, 160, 169, 177]
const GROUPS := [Rect2(80, 81, 174, 59), Rect2(80, 142, 174, 42)]
const SCORERS := [Rect2(34, 192, 106, 26), Rect2(194, 192, 106, 26)]
const CONTINUE_B := Rect2(142, 196, 48, 18)
## Rows as the original lists them: text.eng MatchReport index and stats key.
const ROWS := [[3, "corners"], [4, "throw_ins"], [5, "goal_kicks"], [6, "fouls"], [7, "penalties"],
	[8, "red_cards"], [9, "yellow_cards"], [11, "injuries"], [12, "substitutions"], [15, "saves"],
	[14, "shots"], [13, "percentage"]]

var names := ["PLAYER 1", "COMPUTER"]
var score := [0, 0]
## key -> [home, away]; a missing key shows "-" (not counted by v2).
var stats := {}
var scorers := ["", ""]
## v2 (andre, 7 Dec): the crowd (Stadiums.attendance), shown in the title box; 0 shows nothing.
var attendance := 0
var _words := PackedStringArray()
var _kits: Array = [null, null]
var _kit_colour: Array = [Color.WHITE, Color.WHITE]
var _hover := false


func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	grab_focus.call_deferred()
	_words = GameText.decode(OriginalBinary.file("text.eng")).sections.get("MatchReport", PackedStringArray())
	var pal := Kits.palette(OriginalBinary.file("master.dex"))
	for side in 2:
		var kit := OriginalAssets.side_kit(side)
		if kit.is_empty() or pal.size() != Kits.COLOURS:
			continue
		_kit_colour[side] = pal[kit.main & 15].colour
		var img := Kits.icon(OriginalBinary.file("kit%dico.iff" % (mini(kit.style, 5) + 1)),
			pal[kit.main & 15].colour, pal[kit.second & 15].colour)
		if img:
			var bg := img.get_pixel(0, 0)
			for y in img.get_height():
				for x in img.get_width():
					if img.get_pixel(x, y) == bg:
						img.set_pixel(x, y, Color(0, 0, 0, 0))
			_kits[side] = ImageTexture.create_from_image(img)


func _word(i: int, fallback: String) -> String:
	return _words[i].strip_edges().to_upper() if i < _words.size() and _words[i].strip_edges() != "" else fallback


func draw_screen() -> void:
	panel(Rect2(30, 31, 273, 190), GREY)
	_raised(TITLE, GREY)
	if attendance > 0:
		label(TITLE, "ATTENDANCE %s" % _thousands(attendance), GoalFont.Style.SMALL_SILVER)
	for side in 2:
		if _kits[side]:
			draw_texture(_kits[side], KIT_AT[side])
		_inset(NAME_BOX[side], BLACK)
		label(NAME_BOX[side], names[side], GoalFont.Style.SMALL_SILVER, _kit_colour[side] * 1.3)
		_inset(SCORE_BOX[side], BLACK)
		label(SCORE_BOX[side], str(score[side]), GoalFont.Style.SMALL_ORANGE)
		_inset(SCORERS[side], BLACK)
		label(SCORERS[side].grow(-3), scorers[side], GoalFont.Style.SMALL_SILVER)
	for g in GROUPS:
		_raised(g, GREY)
	for r in ROWS.size():
		var y: float = ROW_Y[r]
		var key: String = ROWS[r][1]
		var values: Array = stats.get(key, ["-", "-"])
		_inset(Rect2(34, y, 43, 7), BLACK)
		label(Rect2(34, y, 43, 8), str(values[0]), GoalFont.Style.SMALL_SILVER)
		_inset(Rect2(258, y, 42, 7), BLACK)
		label(Rect2(258, y, 42, 8), str(values[1]), GoalFont.Style.SMALL_SILVER)
		if r != 0 and r != 7:
			fill_rect(Rect2(80, y - 1, 174, 1), DARK)
		label(Rect2(80, y, 174, 8), _word(ROWS[r][0], key.to_upper()), GoalFont.Style.SMALL_SILVER)
	# The modern style: CONTINUE, the only choice, is highlighted (no ball; fire or A goes on).
	var lit := _hover or modern()
	button(CONTINUE_B, false, FIELD.lightened(0.15) if lit else FIELD)
	if modern() and lit:
		ModernStyle.box(self, CONTINUE_B.grow(1.5), Color(0, 0, 0, 0), 4.0, ModernStyle.ACCENT, 1.0)
	fill_rect(Rect2(CONTINUE_B.position - Vector2(2, 2), Vector2(CONTINUE_B.size.x + 4, 2)), FIELD_HI)
	label(CONTINUE_B, _word(0, "CONTINUE"), GoalFont.Style.BIG_ORANGE)


static func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func _inset(r: Rect2, fill_colour: Color) -> void:
	var o := r.grow(1)
	fill_rect(o, DARK)
	fill_rect(Rect2(o.position.x, o.end.y - 1, o.size.x, 1), EDGE)
	fill_rect(Rect2(o.end.x - 1, o.position.y, 1, o.size.y), EDGE)
	fill_rect(r, fill_colour)


func _raised(r: Rect2, fill_colour: Color) -> void:
	var o := r.grow(1)
	fill_rect(o, DARK)
	fill_rect(Rect2(o.position, Vector2(o.size.x - 1, 1)), EDGE)
	fill_rect(Rect2(o.position, Vector2(1, o.size.y - 1)), EDGE)
	fill_rect(r, fill_colour)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var over := CONTINUE_B.grow(2).has_point(to_amiga(event.position))
		if over != _hover:
			_hover = over
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if CONTINUE_B.grow(2).has_point(to_amiga(event.position)):
			done.emit()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		done.emit()
		accept_event()


## The pointer rolls to CONTINUE when keys or pad are used (AmigaScreen).
func focus_rect() -> Rect2:
	return CONTINUE_B


## The modern style: no ball; CONTINUE is highlighted instead.
func pad_pointer() -> bool:
	return not modern()
