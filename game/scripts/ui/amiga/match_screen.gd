extends AmigaScreen
## The match screen between Single Match and kick-off, rebuilt from the recording
## (reference/session1 frames 316-420, measured with tools/winuae/measure_screen.py).
## Two states, as in the original:
##  - TOSS: "PLAYER 1 WINS TOSS. DIRECTION OF PLAY:" with arrows, PICK/VIEW TEAMS between two
##    side buttons, REFEREE / PITCH / WIND, and CONTINUE.
##  - FIRE: "PRESS FIRE TO START" with JOYSTICK 1 and COMPUTER below. The player holds fire
##    until the line under their button fills with their team colour (the original's
##    auto-fire warning in text.eng InGameMessages describes this).
##  - BREAK (half time, full time): the same screen with HALF TIME in the middle slot, the
##    score, the match's referee/pitch/wind (display only) and CONTINUE / MATCH REPORT / QUIT
##    (session 4 frame 10800). Full time (session 6 frames 12200-12235) has FULL TIME in the
##    middle slot and only CONTINUE and MATCH REPORT, in the same places; QUIT's slot is empty.
## Kits, names in kit colour and scores frame the screen in every state.
## Strings come from text.eng (MatchState, InGameMessages, SingleMatch, Options).
##
## REFEREE opens SELECT REFEREE (session 4 frame 944): the 16 names in two columns and RANDOM.
## WIND flips between NONE and a random wind on each click (session 4 frames 888-932), shown as
## a number with an up/down arrow and a number with a left/right arrow ("2▼ 4◄").
##
## v2 limits (see NOTES.md): the referee and wind are shown but don't change play yet
## (wind: the ball would take it as A5-$184c/-$1848 via $9e3c); ends are fixed, so the toss
## winner's arrows show v2's direction.
## PICK/VIEW TEAMS opens the squad screen (squad_screen.gd) for side 1; the side buttons either
## side of it open each side's team (v2's reading of them, unverified).

signal start_match
signal quit
signal report          # BREAK: MATCH REPORT
signal resume          # BREAK: CONTINUE
signal heatmap         # BREAK, v2 (owner, 19 Dec): where both teams have played
signal assistant       # BREAK, v2 (owner, 22 Dec): the assistant's advice
signal scores          # BREAK, v2 (owner, 22 Dec): the career's other matches at half time
signal changes         # BREAK, v2: substitutions and the tactic at half time

const GREY := Color8(0x55, 0x55, 0x55)       # $555 panel and fields
const EDGE := Color8(0xaa, 0xbb, 0xaa)       # $ABA bevel light
const FIELD := Color8(0x44, 0x55, 0x88)      # $458 button face
const FIELD_HI := Color8(0x77, 0x88, 0xcc)   # $78C button top
const ORANGE := Color8(0xff, 0xaa, 0x44)     # direction arrows
const SURFACES := ["norm", "wet", "muddy", "wembl", "snow", "dry", "plastic"]  # v2's last three (V2Surfaces)
const SquadScreen := preload("res://scripts/ui/amiga/squad_screen.gd")
## Hold time to fill the fire line. Unverified: not measured (4 frames a second in the footage).
const FILL_SECONDS := 0.5

const TITLE := Rect2(69, 37, 179, 27)
const KIT_AT := [Vector2(35, 40), Vector2(255, 40)]
const NAME_BOX := [Rect2(33, 73, 114, 12), Rect2(169, 73, 114, 12)]
const SCORE_BOX := [Rect2(33, 90, 37, 25), Rect2(245, 90, 37, 25)]
const MIDDLE := Rect2(75, 89, 165, 28)
const SIDE_B := [Rect2(78, 93, 19, 19), Rect2(218, 93, 19, 19)]
const PICK_B := Rect2(100, 94, 114, 17)
const REFEREE_F := Rect2(124, 122, 179, 13)
const PITCH_ARROWS := Rect2(124, 140, 28, 13)
const PITCH_F := Rect2(155, 140, 148, 13)
const WIND_F := Rect2(124, 157, 179, 14)
const TOSS_BAR := Rect2(17, 177, 287, 18)
const DIRECTION := Rect2(178, 180, 122, 12)
const CONTINUE_B := Rect2(116, 203, 84, 11)
const FIRE_B := [Rect2(59, 192, 92, 14), Rect2(172, 192, 92, 14)]
const FIRE_LINE := Rect2(56, 213, 97, 5)
## BREAK buttons (session 4 frame 10800): $458 faces, $78C top and $ADD left, 3 pixels each.
const BREAK_B := [Rect2(26, 193, 79, 20), Rect2(122, 193, 80, 20), Rect2(219, 193, 79, 20), Rect2(26, 224, 79, 14), Rect2(122, 224, 80, 14), Rect2(219, 224, 79, 14), Rect2(122, 243, 80, 11)]
const BREAK_IDS := ["resume", "report", "quit", "heatmap", "changes", "assistant", "scores"]   # the last four v2's, under the others
var can_score := false             # BREAK: LATEST SCORES is there (half time in a career's match with others on the day)
var can_change := false             # BREAK: TEAM CHANGES is there (half time, not in LAN or computer games)
var can_heat := false
var can_advise := false            # the assistant's advice: at half time, and before the match (ADVICE_B)
const ADVICE_B := Rect2(214, 203, 84, 11)

## SELECT REFEREE, measured from session 4 frame 944.
const BLUE := Color8(0x11, 0x55, 0x99)       # $159
const BLUE_HI := Color8(0x88, 0xcc, 0xff)    # $8CF
const BLUE_LO := Color8(0x11, 0x33, 0x00)    # $130
const REF_TITLE := Rect2(12, 35, 297, 11)
const REF_ROWS := [58, 73, 89, 104, 119, 134, 150, 165]
const REF_X := [29, 172]
const REF_RANDOM := Rect2(102, 181, 120, 8)
## Wind display divisor ($15d3a): each part shows |wind / $3d70| (0-6).
const WIND_UNIT := 0x3d70

enum State { TOSS, FIRE, BREAK }

var state := State.TOSS
var toss_winner := 0
var names := ["PLAYER 1", "COMPUTER"]
var referees: Array = []
var referee := 0
var surface := 0                 # in pitches
## The pitches to choose from: SURFACES, and in a single match RANDOM (any of them, now and then in the evening) and EVENING (a normal
## pitch under floodlights) too (owner, 22 Dec: "when choosing the pitch on a single game add random and evening").
var pitches: Array = SURFACES.duplicate()
var fill := 0.0
var picking := false             # SELECT REFEREE is open
## v2 (owner, 7 Dec): in a league, cup, tournament or career match the competition sets the
## referee, pitch and wind; they are shown but can't be changed (Options: match/choose_in_competitions).
var locked := false
var wind := Vector2i.ZERO        # A5-$60fe/-$60fa, 16.16 fixed; x + right, y + down; zero = NONE
var score := [0, 0]
var break_text := "HALF TIME"    # BREAK: the middle slot
var full_time := false           # BREAK: no QUIT button
var aggregate := ""              # v2 (17 Dec), a second leg: "AGGREGATE 3-2" (MatchFlow.aggregate_text)
var motm := ""                   # v2, full time: "MAN OF THE MATCH: NAME (8.4)" (MatchFlow.player_ratings)
var tip := {}                    # v2, before a match: the bookmakers' prediction (C26Tips.for_match), {} none
var _text := {}
var _kits: Array = [null, null]
var _kit_colour: Array = [Color.WHITE, Color.WHITE]
var _hover := ""
var _holding := false
## Full time: CONTINUE has been pressed and the result is being kept (MatchView._finish).
var saving := false:
	set(on):
		saving = on
		queue_redraw()


## Back from the report or the heatmap: CONTINUE is what fire does next (owner, 23 Dec: "at the end of the game the continue would not
## work": the highlight stayed on MATCH REPORT, so each press opened that again).
func back_to_continue() -> void:
	_hover = "resume"
	_move_pointer((BREAK_B[0] as Rect2).get_center())
	queue_redraw()
	grab_focus()


func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	grab_focus.call_deferred()
	var gt := GameText.decode(OriginalBinary.file("text.eng"))
	for s in ["MatchState", "InGameMessages", "SingleMatch", "Options", "PickRef"]:
		_text[s] = gt.sections.get(s, PackedStringArray())
	names = [_t("SingleMatch", 8, "Player 1").to_upper(), _t("SingleMatch", 7, "Computer").to_upper()]
	referees = RefereeNames.named(Referees.decode(OriginalBinary.file("master.dex")), OriginalAssets.referee_country())   # local names (22 Dec)
	# The original's default referee is Random; a match already under way keeps its referee.
	referee = OriginalAssets.match_referee if OriginalAssets.match_referee >= 0 \
		else randi() % maxi(referees.size(), 1)
	wind = OriginalAssets.match_wind
	if not OriginalAssets.competition() and OriginalAssets.practice == "":
		pitches = SURFACES + (["random"] if Settings.get_value("match", "original_look") else ["random", "evening"])
	var last := str(Settings.get_value("match", "pitch"))
	surface = maxi(pitches.find("evening" if last == "norm" and Settings.get_value("match", "pitch_evening") else (last if last == "random" else OriginalAssets.surface())), 0)
	if surface == 0 and OriginalAssets.surface() != "norm":
		surface = maxi(pitches.find(OriginalAssets.surface()), 0)
	if state != State.BREAK:
		tip = C26Tips.for_match()
	var pal := Kits.palette(OriginalBinary.file("master.dex"))
	for side in 2:
		var kit := OriginalAssets.side_kit(side)
		if kit.is_empty() or pal.size() != Kits.COLOURS:
			continue
		_kit_colour[side] = pal[kit.main & 15].colour
		var img := Kits.icon(OriginalBinary.file("kit%dico.iff" % (mini(kit.style, 5) + 1)),
			pal[kit.main & 15].colour, pal[kit.second & 15].colour)
		if img:
			# The icon's background colour (its corner) is see-through, as on the original screen.
			var bg := img.get_pixel(0, 0)
			for y in img.get_height():
				for x in img.get_width():
					if img.get_pixel(x, y) == bg:
						img.set_pixel(x, y, Color(0, 0, 0, 0))
			_kits[side] = ImageTexture.create_from_image(img)


## Where a side goes: 0 the left, 1 the right (the home team first, OriginalAssets.first_side; its own opposite too).
static func _place(side: int) -> int:
	return absi(side - OriginalAssets.first_side())


func _t(section: String, i: int, fallback: String) -> String:
	var s: PackedStringArray = _text.get(section, PackedStringArray())
	return s[i].strip_edges() if i < s.size() and s[i].strip_edges() != "" else fallback


func _process(delta: float) -> void:
	super._process(delta)
	if state != State.FIRE:
		return
	var before := fill
	fill = clampf(fill + (delta if _holding else -delta * 2.0) / FILL_SECONDS, 0.0, 1.0)
	if fill != before:
		queue_redraw()
	if fill >= 1.0:
		set_process(false)
		start_match.emit()


func draw_screen() -> void:
	if picking:
		_draw_referees()
		return
	panel(Rect2(10, 31, 302, 190), GREY)
	_raised(TITLE, GREY, 2)
	if state == State.BREAK and aggregate != "":
		label(TITLE, aggregate, GoalFont.Style.SMALL_ORANGE)
	else:
		label(TITLE, _t("SingleMatch", 0, "Single Match").to_upper(), GoalFont.Style.SMALL_SILVER)
	for side in 2:
		if _kits[side]:
			draw_texture(_kits[side], KIT_AT[_place(side)])
		_inset(NAME_BOX[_place(side)], BLACK)
		# The original draws the name flat in the kit colour; the silver font is shaded, so lift it.
		label(NAME_BOX[_place(side)], names[side], GoalFont.Style.SMALL_SILVER, _kit_colour[side] * 1.3)
		var flag := TeamCatalogue.flag(OriginalAssets.side_home(side)[0])   # v2 (28 Dec): its country's, at the outer end
		if flag:
			var box: Rect2 = NAME_BOX[_place(side)]
			draw_texture_rect(flag, Rect2(box.position.x + 1 if _place(side) == 0 else box.end.x - 16, box.position.y + 1, 15, 10), false)
		_inset(SCORE_BOX[_place(side)], BLACK)
		label(SCORE_BOX[_place(side)], str(score[side]), GoalFont.Style.BIG_SILVER)
	_inset(MIDDLE, GREY)
	if state == State.BREAK:
		label(MIDDLE, break_text)
	elif state == State.TOSS:
		for side in 2:
			_raised(SIDE_B[side], _lit(GREY, "side%d" % _place(side)))
			var b: Rect2 = SIDE_B[side]
			draw_colored_polygon([b.position, Vector2(b.end.x, b.position.y), Vector2(b.position.x, b.end.y)], LIGHT)
			draw_colored_polygon([Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)], FIELD_HI)
		_raised(PICK_B, _lit(GREY, "pick"))
		label(PICK_B, "< %s >" % _t("MatchState", 15, "Pick/View Teams").to_upper(), GoalFont.Style.SMALL_SILVER)
	else:
		label(MIDDLE, _t("InGameMessages", 34, "Press Fire To Start").to_upper())
	_row(REFEREE_F.position.y, _t("MatchState", 2, "Referee"))
	_row(PITCH_F.position.y, _t("MatchState", 3, "Pitch"))
	_row(WIND_F.position.y + 1, _t("MatchState", 4, "Wind"))
	_raised(REFEREE_F, _lit(GREY, "referee"))
	label(REFEREE_F, _referee_name())
	_raised(PITCH_ARROWS, _lit(GREY, "pitch"))
	if not locked:
		_up_down(PITCH_ARROWS)
	_raised(PITCH_F, _lit(GREY, "pitch"))
	label(PITCH_F, _surface_name())
	_raised(WIND_F, _lit(GREY, "wind"))
	if wind != Vector2i.ZERO:
		_draw_wind()
	else:
		label(WIND_F, _t("MatchState", 14, "NONE").to_upper())
	match state:
		State.TOSS: _draw_toss()
		State.FIRE: _draw_fire()
		State.BREAK: _draw_break()
	if state == State.BREAK and motm != "":
		label(Rect2(10, 244, 302, 9), motm, GoalFont.Style.SMALL_ORANGE)  # v2: under the panel
	if state != State.BREAK and not tip.is_empty():
		label(Rect2(10, 232, 302, 9), tip_line().to_upper().replace("  ·  ", "  "), GoalFont.Style.SMALL_ORANGE)


## "Bookmakers predict 2 - 1  ·  Essex Blue 4/6  ·  Draw 11/4  ·  Devon Green 7/2", the home side first as on the screen.
func tip_line() -> String:
	var who := [0, 1].map(func(k):
		var side: int = k if OriginalAssets.home_side() == 0 else 1 - k
		var t := OriginalAssets.side_team(side)
		return AlteredClubs.team_name(t).to_upper() if t else String(names[side]))
	return "BOOKMAKERS PREDICT  %d - %d  ·  %s %s  ·  DRAW %s  ·  %s %s" % [tip.hg, tip.ag, who[0], C26Tips.odds(tip.home), C26Tips.odds(tip.draw), who[1], C26Tips.odds(tip.away)]


## The pitch's name: the original's from text.eng, v2's surfaces their own (V2Surfaces).
func _surface_name() -> String:
	var s: String = pitches[surface]
	if s in ["random", "evening"]:
		return s.to_upper()
	return V2Surfaces.NAMES[s] if V2Surfaces.is_v2(s) else _t("Options", 2 + surface, s).to_upper()


## The choice as a match uses it: [surface, in the evening].
static func pitch_of(choice: String) -> Array:
	match choice:
		"random": return [SURFACES[randi() % SURFACES.size()], randi() % 4 == 0]
		"evening": return ["norm", true]
	return [choice, false]


func _draw_break() -> void:
	var words := ["Saving" if saving else _t("MatchState", 0, "Continue"), _t("MatchState", 5, "Match Report"), _t("MatchState", 1, "Quit")]
	words += ["Heatmap", "Team changes", "Assistant", "Scores"]
	var ids := _break_ids()
	var said := ids.map(func(id):
		var k := BREAK_IDS.find(id)
		var s := String(words[k]).to_upper()
		return [fit_lines(s, BREAK_B[k].size.x - 4) if k < 3 else s, BREAK_B[k].size.x])
	var squeeze := words_squeeze(said, GoalFont.Style.BIG_ORANGE)
	for i in _break_count():
		var face: Rect2 = BREAK_B[BREAK_IDS.find(_break_ids()[i])]
		var o := face.grow(3)
		fill_rect(Rect2(o.position + Vector2(2, 2), o.size), BLACK)
		fill_rect(o, DARK)
		fill_rect(Rect2(o.position, Vector2(o.size.x - 1, 3)), FIELD_HI)
		fill_rect(Rect2(o.position, Vector2(3, o.size.y - 1)), LIGHT)
		var lit: bool = _hover == _break_ids()[i] or (_hover == "" and i == 0)   # CONTINUE lit until another is chosen
		fill_rect(face, FIELD.lightened(0.15) if lit else FIELD)
		label(face, said[i][0], GoalFont.Style.BIG_ORANGE, Color.WHITE, false, false, squeeze)


func _break_count() -> int:
	return _break_ids().size()


## The break's buttons, in order along the row.
func _break_ids() -> Array:
	return ["resume", "report"] + (["heatmap"] if can_heat else []) + (["changes"] if can_change and not full_time else []) + (["assistant"] if can_advise and not full_time else []) + (["scores"] if can_score and not full_time else []) + ([] if full_time else ["quit"])


func _draw_toss() -> void:
	_inset(TOSS_BAR, GREY)
	var words := _t("MatchState", 7, "Wins Toss.~nDirection of play:").replace("~n", "\n").to_upper()
	label(Rect2(TOSS_BAR.position.x, TOSS_BAR.position.y, 157, TOSS_BAR.size.y),
		names[toss_winner] + " " + words, GoalFont.Style.SMALL_SILVER, Color.WHITE, true)
	_inset(DIRECTION, GREY)
	# v2's ends are fixed: home attacks up in the first half (tests score at the top goal).
	var up := toss_winner == 0
	for i in 4:
		var c := Vector2(214 + i * 17, DIRECTION.get_center().y)
		var tip := -5.0 if up else 5.0
		draw_colored_polygon([c + Vector2(0, tip), c + Vector2(-4, 0), c + Vector2(4, 0)], ORANGE)
		fill_rect(Rect2(c.x - 2, c.y + (0.0 if up else -3.0), 4, 3), ORANGE)
	_button(CONTINUE_B, "continue")
	label(CONTINUE_B, _t("MatchState", 0, "Continue").to_upper(), GoalFont.Style.SMALL_ORANGE)
	if can_advise:
		_button(ADVICE_B, "assistant")
		label(ADVICE_B, "ASSISTANT", GoalFont.Style.SMALL_ORANGE)


func _draw_fire() -> void:
	_button(FIRE_B[0], "fire")
	label(FIRE_B[0], _t("InGameMessages", 35, "Joystick 1").to_upper())
	_button(FIRE_B[1], "")
	label(FIRE_B[1], _t("InGameMessages", 37, "Computer").to_upper())
	if fill > 0.0:
		fill_rect(Rect2(FIRE_LINE.position, Vector2(roundf(FIRE_LINE.size.x * fill), FIRE_LINE.size.y)), _kit_colour[0])


## A label with a right-pointing arrow, right-aligned to the fields as in the original.
func _row(y: float, text: String) -> void:
	label(Rect2(20, y + 1, 80, 12), text.to_upper(), GoalFont.Style.BIG_SILVER, Color.WHITE, true)
	var c := Vector2(112, y + 7)
	draw_colored_polygon([c + Vector2(4, 0), c + Vector2(-1, -5), c + Vector2(-1, 5)], DARK)
	draw_colored_polygon([c + Vector2(3, -1), c + Vector2(-2, -6), c + Vector2(-2, 4)], LIGHT)
	fill_rect(Rect2(c.x - 6, c.y - 3, 5, 3), LIGHT)


## "2▼ 4◄" as $15d20 draws it: |y / $3d70| with ▲ if the quotient is negative else ▼, then
## |x / $3d70| with ◄ if negative else ►. (On a horizontal pitch the original turns the
## arrows a quarter; v2's screen uses the vertical arrows.)
func _draw_wind() -> void:
	var c := WIND_F.get_center()
	var qy := int(wind.y / WIND_UNIT)  # DIVS truncates towards zero
	var qx := int(wind.x / WIND_UNIT)
	for i in 2:
		var x := c.x - 22 + i * 26
		var value: int = absi(qy) if i == 0 else absi(qx)
		label(Rect2(x - 6, WIND_F.position.y, 10, WIND_F.size.y), str(value))
		var a := Vector2(x + 10, c.y)
		var pts: Array
		if i == 0:
			if qy >= 0:
				pts = [a + Vector2(-4, -2), a + Vector2(4, -2), a + Vector2(0, 3)]
			else:
				pts = [a + Vector2(-4, 2), a + Vector2(4, 2), a + Vector2(0, -3)]
		elif qx < 0:
			pts = [a + Vector2(3, -4), a + Vector2(3, 4), a + Vector2(-2, 0)]
		else:
			pts = [a + Vector2(-3, -4), a + Vector2(-3, 4), a + Vector2(2, 0)]
		draw_colored_polygon(PackedVector2Array(pts), ORANGE)


## The original's wind roll ($14f9a): each part is (random % 100 + random % 100 - 100) * 1000,
## so -100000..98000 in 16.16 fixed, most often near calm. (The original uses its own RNG at
## $21cc2; v2's screen uses Godot's, which only changes which wind comes up.)
static func roll_wind() -> Vector2i:
	return Vector2i(_wind_part(), _wind_part())


static func _wind_part() -> int:
	return (randi() % 100 + randi() % 100 - 100) * 1000


func _draw_referees() -> void:
	_blue_panel(Rect2(9, 32, 302, 16), REF_TITLE)
	label(REF_TITLE.grow(2), _t("PickRef", 0, "Select Referee").to_upper())
	_blue_panel(Rect2(9, 48, 302, 148), Rect2(10, 48, 300, 147))
	for i in referees.size():
		var r := _ref_rect(i)
		_blue_button(r, "ref%d" % i)
		label(r.grow(1), String(referees[i].name).to_upper(), GoalFont.Style.SMALL_ORANGE)
	_blue_button(REF_RANDOM, "ref_random")
	label(REF_RANDOM.grow(1), _t("PickRef", 1, "Random").to_upper(), GoalFont.Style.SMALL_ORANGE)
	_blue_panel(Rect2(9, 196, 302, 26), Rect2(12, 198, 296, 21))


func _ref_rect(i: int) -> Rect2:
	return Rect2(REF_X[i / 8], REF_ROWS[i % 8], 120, 8)


func _blue_panel(outer: Rect2, face: Rect2) -> void:
	fill_rect(outer, BLUE_LO)
	fill_rect(Rect2(outer.position, Vector2(outer.size.x - 1, 1)), BLUE_HI)
	fill_rect(Rect2(outer.position, Vector2(1, outer.size.y - 1)), BLUE_HI)
	fill_rect(face, BLUE)


func _blue_button(face: Rect2, id: String) -> void:
	var o := face.grow(1)
	fill_rect(Rect2(o.position + Vector2(1, 1), o.size + Vector2(1, 1)), BLACK)
	fill_rect(o, BLUE_LO)
	fill_rect(Rect2(o.position, Vector2(o.size.x - 1, 1)), BLUE_HI)
	fill_rect(Rect2(o.position, Vector2(1, o.size.y - 1)), BLUE_HI)
	fill_rect(face, BLUE.lightened(0.2) if _hover == id else BLUE)


func _up_down(r: Rect2) -> void:
	var c := r.get_center()
	draw_colored_polygon([c + Vector2(-5, -4), c + Vector2(-9, 2), c + Vector2(-1, 2)], ORANGE)
	draw_colored_polygon([c + Vector2(5, 4), c + Vector2(1, -2), c + Vector2(9, -2)], ORANGE)


func _referee_name() -> String:
	if referees.is_empty():
		return "?"
	return String(referees[referee].name).to_upper()


func _lit(fill_colour: Color, id: String) -> Color:
	return fill_colour.lightened(0.12) if _hover == id else fill_colour


## Field sunk into the panel: dark top/left, light bottom/right.
func _inset(r: Rect2, fill_colour: Color) -> void:
	var o := r.grow(1)
	fill_rect(o, DARK)
	fill_rect(Rect2(o.position.x, o.end.y - 1, o.size.x, 1), EDGE)
	fill_rect(Rect2(o.end.x - 1, o.position.y, 1, o.size.y), EDGE)
	fill_rect(r, fill_colour)


## Raised field: light top/left, dark bottom/right and a black drop shadow.
func _raised(r: Rect2, fill_colour: Color, bevel := 1) -> void:
	var o := r.grow(bevel)
	fill_rect(Rect2(o.position + Vector2(bevel, bevel), o.size), BLACK)
	fill_rect(o, DARK)
	fill_rect(Rect2(o.position, Vector2(o.size.x - 1, bevel)), EDGE)
	fill_rect(Rect2(o.position, Vector2(bevel, o.size.y - 1)), EDGE)
	fill_rect(r, fill_colour)


## Blue button as on Single Match: $458 face with a $78C top.
func _button(face: Rect2, id: String) -> void:
	button(face, false, FIELD.lightened(0.15) if id != "" and _hover == id else FIELD)
	fill_rect(Rect2(face.position - Vector2(2, 2), Vector2(face.size.x + 4, 2)), FIELD_HI)


func _areas() -> Array:
	if picking:
		var out := []
		for i in referees.size():
			out.append([_ref_rect(i), "ref%d" % i])
		out.append([REF_RANDOM, "ref_random"])
		return out
	if state == State.FIRE:
		return [[FIRE_B[0], "fire"]]
	if state == State.BREAK:
		var out := []
		for i in _break_count():
			out.append([BREAK_B[BREAK_IDS.find(_break_ids()[i])], _break_ids()[i]])
		return out
	if locked:
		return [[SIDE_B[0], "side%d" % _place(0)], [PICK_B, "pick"], [SIDE_B[1], "side%d" % _place(1)], [CONTINUE_B, "continue"]] + ([[ADVICE_B, "assistant"]] if can_advise else [])
	return [[SIDE_B[0], "side%d" % _place(0)], [PICK_B, "pick"], [SIDE_B[1], "side%d" % _place(1)], [REFEREE_F, "referee"], [PITCH_ARROWS, "pitch"], [PITCH_F, "pitch"],
		[WIND_F, "wind"], [CONTINUE_B, "continue"]] + ([[ADVICE_B, "assistant"]] if can_advise else [])


func _hit(p: Vector2) -> String:
	for a in _areas():
		if (a[0] as Rect2).grow(2).has_point(p):
			return a[1]
	return ""


## PRESS FIRE TO START: fire anywhere, as in the original.
func fire_anywhere() -> bool:
	return state == State.FIRE


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var id := _hit(to_amiga(event.position))
		if id != _hover:
			_hover = id
			queue_redraw()
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var id := _hit(to_amiga(event.position))
		if state == State.FIRE:
			_holding = event.pressed and id == "fire"
		elif event.pressed and id != "":
			_press(id, -1 if event.button_index == MOUSE_BUTTON_RIGHT else 1)
	elif event.is_action("ui_accept") and not event.is_echo():
		if state == State.FIRE:
			_holding = event.is_pressed()
		elif event.is_pressed():
			_press(_hover if _hover != "" else ("resume" if state == State.BREAK else "continue"), 1)
		accept_event()
	elif event.is_action_pressed("ui_cancel"):
		if picking:
			picking = false
			_hover = "referee"
			queue_redraw()
		else:
			quit.emit()
		accept_event()
	elif state == State.BREAK:
		for action in ["ui_left", "ui_right", "ui_up", "ui_down"]:
			if event.is_action_pressed(action):
				var i := _break_ids().find(_hover)
				i = (i + (1 if action in ["ui_right", "ui_down"] else -1)) if i >= 0 else 0
				_hover = _break_ids()[posmod(i, _break_count())]
				queue_redraw()
				accept_event()
				return
	elif state == State.TOSS or picking:
		for action in ["ui_up", "ui_down", "ui_left", "ui_right"]:
			if event.is_action_pressed(action):
				_move(action)
				accept_event()
				return


## Pad/keys: up/down move between fields; left/right change the referee or pitch.
func _move(action: String) -> void:
	if picking:
		_move_referees(action)
		return
	if action in ["ui_left", "ui_right"] and _hover in ["pitch", "wind"] and not locked:
		_press(_hover, -1 if action == "ui_left" else 1)
		return
	var order := ["side%d" % _place(0), "pick", "side%d" % _place(1)] + ([] if locked else ["referee", "pitch", "wind"]) + (["assistant"] if can_advise else []) + ["continue"]
	var i := order.find(_hover)
	i = i + 1 if action in ["ui_down", "ui_right"] else (i - 1 if i >= 0 else order.size() - 1)
	_hover = order[posmod(i, order.size())]
	queue_redraw()


## SELECT REFEREE: up/down within a column, left/right between columns; RANDOM below.
func _move_referees(action: String) -> void:
	var n := referees.size()
	var i := n
	if _hover.begins_with("ref") and _hover != "ref_random":
		i = int(_hover.trim_prefix("ref"))
	match action:
		"ui_down":
			i = n if (i < n and i % 8 == 7) else (0 if i == n else i + 1)
		"ui_up":
			i = 7 if i == n else (n if i % 8 == 0 else i - 1)
		_:
			i = i if i == n else (i + 8) % 16
	_hover = "ref_random" if i >= n else "ref%d" % i
	queue_redraw()


## PICK/VIEW TEAMS on top of this screen; OK comes back here with everything else kept.
func _open_squad(side: int) -> void:
	var squad: SquadScreen = load("res://scripts/ui/modern/modern_squad_screen.gd").new() if AmigaScreen.modern() else SquadScreen.new()
	squad.side = side
	squad.side_name = names[side]
	add_child(squad)
	squad.closed.connect(func():
		squad.queue_free()
		grab_focus())


## The assistant before the match, for side 0 (player 1's).
func _open_advice() -> void:
	var mine := OriginalAssets.match_team_copy(0)
	var theirs := OriginalAssets.side_team(1)
	if mine == null or theirs == null:
		return
	var page := AssistantPage.new()
	page.advice = Assistant.before(mine, theirs)
	page.title = "Assistant: before the match"
	page.backdrop = Color(0.02, 0.05, 0.07, 1.0)
	page.set_tactic = func(i: int):   # as PICK/VIEW TEAMS changes it
		mine.default_tactic = i
		if Settings.get_value("match", "best_eleven"):
			BestLineup.reseat(mine)
		OriginalAssets.match_team_changed(0)
	add_child(page)
	page.done.connect(func():
		page.queue_free()
		grab_focus()
		queue_redraw())


func _press(id: String, step: int) -> void:
	if saving:
		return
	if picking and id.begins_with("ref"):
		if id == "ref_random":
			referee = randi() % maxi(referees.size(), 1)
		else:
			referee = int(id.trim_prefix("ref"))
		picking = false
		_hover = "referee"
		queue_redraw()
		return
	if state == State.BREAK:
		match id:
			"resume": resume.emit()
			"report": report.emit()
			"heatmap": heatmap.emit()
			"changes": changes.emit()
			"assistant": assistant.emit()
			"scores": scores.emit()
			"quit":
				if not full_time:
					quit.emit()
		return
	if locked and id in ["referee", "wind", "pitch"]:
		return  # set by the competition
	match id:
		"continue":
			state = State.FIRE
			_hover = "fire"
			fill = 0.0
		"referee":
			if not referees.is_empty():
				picking = true
				_hover = "ref%d" % referee
		"wind":
			# $1621e: a calm wind rolls a new one, any other wind goes back to NONE.
			wind = roll_wind() if wind == Vector2i.ZERO else Vector2i.ZERO
		"pitch":
			surface = posmod(surface + step, pitches.size())
		"pick", "side0":
			_open_squad(0)
		"side1":
			_open_squad(1)
		"assistant":
			_open_advice()
	queue_redraw()


## The pointer rolls to the button chosen by keys or pad (AmigaScreen).
func focus_rect() -> Rect2:
	for a in _areas():
		if a[1] == _hover:
			return a[0]
	return Rect2()
