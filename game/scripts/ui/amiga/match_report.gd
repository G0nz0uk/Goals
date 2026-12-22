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
## v2 (owner, 7 Dec): the crowd (Stadiums.attendance), shown in the title box; 0 shows nothing.
var attendance := 0
## v2 (17 Dec): a second leg's "AGGREGATE 3-2" (MatchFlow.aggregate_text), in the title box.
var aggregate := ""
## v2 (owner, 8 Dec: "can the match report show all player ratings based on how they performed
## in the game?"): MatchFlow.player_ratings(), [{side, name, rating, goals}]; when there are
## any, fire on the figures goes on to a second page, each side's players with their ratings
## (the man of the match starred), and fire there goes on.
var ratings: Array = []
## v2 (owner, 11 Dec: "if you click on one it shows even more stats"): on the ratings page a
## player is chosen with the pointer (or, in the modern style, the stick: -1 is CONTINUE) and
## page 2 shows his figures (MatchFlow.player_stats); fire there goes back.
var _page := 0
var _sel := -1
var _hover_row := -1
var _row_hits: Array = []     # [Rect2, rating entry] as drawn
var _detail: Dictionary = {}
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


## Where a side goes, 0 left or 1 right: the home team first (OriginalAssets.first_side).
static func _place(side: int) -> int:
	return absi(side - OriginalAssets.first_side())


func _word(i: int, fallback: String) -> String:
	return _words[i].strip_edges().to_upper() if i < _words.size() and _words[i].strip_edges() != "" else fallback


func draw_screen() -> void:
	if _page == 1:
		_draw_ratings()
		return
	if _page == 2:
		_draw_detail()
		return
	panel(Rect2(30, 31, 273, 190), GREY)
	_raised(TITLE, GREY)
	if aggregate != "":
		label(TITLE, aggregate + ("   ATTENDANCE %s" % _thousands(attendance) if attendance > 0 else ""), GoalFont.Style.SMALL_SILVER)
	elif attendance > 0:
		label(TITLE, "ATTENDANCE %s" % _thousands(attendance), GoalFont.Style.SMALL_SILVER)
	for side in 2:
		if _kits[side]:
			draw_texture(_kits[side], KIT_AT[_place(side)])
		_inset(NAME_BOX[_place(side)], BLACK)
		label(NAME_BOX[_place(side)], names[side], GoalFont.Style.SMALL_SILVER, _kit_colour[side] * 1.3)
		_inset(SCORE_BOX[_place(side)], BEST_BOX if int(score[side]) > int(score[1 - side]) else BLACK)
		label(SCORE_BOX[_place(side)], str(score[side]), GoalFont.Style.SMALL_ORANGE)
		_inset(SCORERS[_place(side)], BLACK)
		label(SCORERS[_place(side)].grow(-3), scorers[side], GoalFont.Style.SMALL_SILVER)
	for g in GROUPS:
		_raised(g, GREY)
	for r in ROWS.size():
		var y: float = ROW_Y[r]
		var key: String = ROWS[r][1]
		var values: Array = stats.get(key, ["-", "-"])
		var better := better_side(key, values)
		for side in 2:
			var box := Rect2(34, y, 43, 7) if _place(side) == 0 else Rect2(258, y, 42, 7)
			_inset(box, BEST_BOX if better == side else BLACK)
			label(Rect2(box.position, Vector2(box.size.x, 8)), str(values[side]), GoalFont.Style.SMALL_ORANGE if better == side and modern() else GoalFont.Style.SMALL_SILVER, BEST_TEXT if better == side else Color.WHITE)
		if r != 0 and r != 7:
			fill_rect(Rect2(80, y - 1, 174, 1), DARK)
		label(Rect2(80, y, 174, 8), _word(ROWS[r][0], key.to_upper()), GoalFont.Style.SMALL_SILVER)
	# The modern style: CONTINUE, the only choice, is highlighted (no ball; fire or A goes on).
	_continue_button(_word(0, "CONTINUE"), _hover or modern())


## CONTINUE and BACK (owner, 18 Dec: "fully highlighted and not just the edge"): chosen, the whole
## button lights up: white with dark words as the modern menus' buttons, or the original
## style's blue turned light.
func _continue_button(words: String, lit: bool) -> void:
	if lit and modern():
		ModernStyle.box(self, CONTINUE_B.grow(3.0), Color(0, 0, 0, 0), 5.0, ModernStyle.ACCENT, 1.2)
		ModernStyle.box(self, CONTINUE_B.grow(1.0), ModernStyle.ACCENT_HOVER, 3.5)
		label(CONTINUE_B, words, GoalFont.Style.BIG_ORANGE, Color(0.08, 0.08, 0.14))
		return
	button(CONTINUE_B, false, FIELD_HI if lit else FIELD)
	fill_rect(Rect2(CONTINUE_B.position - Vector2(2, 2), Vector2(CONTINUE_B.size.x + 4, 2)), FIELD_HI)
	label(CONTINUE_B, words, GoalFont.Style.BIG_ORANGE)


## v2 (owner, 18 Dec: "highlight the best values so you can see what team did better"): which side
## did better in a row: 0, 1, or -1 (level, not counted, or a row that says nothing about who
## did better: throw-ins, goal kicks, penalties, substitutions). For fouls, cards and injuries
## fewer is better.
const MORE_IS_BETTER := ["corners", "saves", "shots", "percentage"]
const FEWER_IS_BETTER := ["fouls", "red_cards", "yellow_cards", "injuries"]
const BEST_BOX := Color8(0x14, 0x5a, 0x28)
const BEST_TEXT := Color(0.6, 1.0, 0.6)
static func better_side(key: String, values: Array) -> int:
	if values.size() != 2 or not (values[0] is int or values[0] is float) or not (values[1] is int or values[1] is float) or values[0] == values[1]:
		return -1
	if key in MORE_IS_BETTER:
		return 0 if values[0] > values[1] else 1
	if key in FEWER_IS_BETTER:
		return 0 if values[0] < values[1] else 1
	return -1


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
		var at := to_amiga(event.position)
		var over := CONTINUE_B.grow(2).has_point(at)
		var row := _row_at(at) if _page == 1 else -1
		if over != _hover or row != _hover_row:
			_hover = over
			_hover_row = row
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at := to_amiga(event.position)
		if _page == 2:
			_back()
		elif _page == 1 and _row_at(at) >= 0:
			_open(_row_hits[_row_at(at)][1])
		elif CONTINUE_B.grow(2).has_point(at):
			_next()


func _row_at(at: Vector2) -> int:
	for i in _row_hits.size():
		if (_row_hits[i][0] as Rect2).grow(0.5).has_point(at):
			return i
	return -1


func _open(entry: Dictionary) -> void:
	_detail = entry
	_page = 2
	_age = 0.0
	queue_redraw()


func _back() -> void:
	_page = 1
	_age = 0.0
	queue_redraw()


## Fire goes on wherever the pointer is: CONTINUE is the only choice. (owner, 8 Dec: "on the match
## report half time screen I can't select continue": in the modern style there is no pointer,
## and fire became a click where the hidden one was, off the button.) Fire is Enter or Space,
## K, or any pad button; Escape too.
var _age := 0.0


func fire_anywhere() -> bool:
	return _page == 0 or modern()


func _process(delta: float) -> void:
	super._process(delta)
	_age += delta


func _input(event: InputEvent) -> void:
	super._input(event)
	if not is_visible_in_tree() or _age < 0.3:
		return
	if _page == 1 and modern() and not event.is_echo():
		# The modern style: the stick picks a player (up and down the side, left and right across).
		var step := Vector2i.ZERO
		for a in [["ui_up", Vector2i(0, -1)], ["ui_down", Vector2i(0, 1)], ["ui_left", Vector2i(-1, 0)], ["ui_right", Vector2i(1, 0)]]:
			if event.is_action_pressed(a[0]):
				step = a[1]
		if step != Vector2i.ZERO:
			_move_sel(step)
			get_viewport().set_input_as_handled()
			return
	var back := event.is_action_pressed("ui_cancel") and not event.is_echo()
	var go := false
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		go = true
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_K:
		go = true
	elif event is InputEventJoypadButton and event.pressed and not event.is_action("ui_up") and not event.is_action("ui_down") \
			and not event.is_action("ui_left") and not event.is_action("ui_right"):
		go = true
	if _page == 2 and (go or back):
		get_viewport().set_input_as_handled()
		_back()
	elif _page == 1 and not modern() and go:
		return   # the pointer's click (AmigaScreen._click) chooses
	elif _page == 1 and go and _sel >= 0 and _sel < _row_hits.size():
		get_viewport().set_input_as_handled()
		_open(_row_hits[_sel][1])
	elif go or back:
		get_viewport().set_input_as_handled()
		_next()


## The modern style's choice on the ratings page: -1 CONTINUE, else a row of _row_hits.
func _move_sel(step: Vector2i) -> void:
	var sides := [[], []]
	for i in _row_hits.size():
		sides[int(_row_hits[i][1].side)].append(i)
	if _sel < 0:
		if step.y < 0 or step.x != 0:
			var side := _place(1 if step.x > 0 else 0)
			if not sides[side].is_empty():
				_sel = sides[side][-1] if step.y < 0 else sides[side][0]
	else:
		var side := int(_row_hits[_sel][1].side)
		var at: int = sides[side].find(_sel)
		if step.x != 0:
			var other: Array = sides[1 - side]
			if not other.is_empty() and (step.x > 0) == (_place(side) == 0):
				_sel = other[mini(at, other.size() - 1)]
		elif at + step.y < 0 or at + step.y >= sides[side].size():
			_sel = -1
		else:
			_sel = sides[side][at + step.y]
	queue_redraw()


## CONTINUE: the ratings page after the figures, then on.
func _next() -> void:
	if _page == 0 and not ratings.is_empty():
		_page = 1
		_sel = -1
		_age = 0.0
		queue_redraw()
		return
	done.emit()


func _draw_ratings() -> void:
	panel(Rect2(30, 31, 273, 190), GREY)
	_raised(TITLE, GREY)
	label(TITLE, "PLAYER RATINGS - CHOOSE ONE", GoalFont.Style.SMALL_SILVER)
	var best: Dictionary = ratings[0]
	for r in ratings:
		if bool(r.get("motm", false)):
			best = r
	_row_hits.clear()
	for side in 2:
		if _kits[side]:
			draw_texture(_kits[side], KIT_AT[_place(side)])
		var x := 34.0 if _place(side) == 0 else 300.0 - ROW_WIDE
		_inset(Rect2(x, 60, ROW_WIDE, 8), BLACK)
		label(Rect2(x, 60, ROW_WIDE, 8), names[side], GoalFont.Style.SMALL_SILVER, _kit_colour[side] * 1.3)
		var rows := ratings.filter(func(r): return int(r.side) == side)
		for i in mini(rows.size(), 14):
			var r: Dictionary = rows[i]
			var y := 72.0 + i * 8.5
			var hit := Rect2(x, y, ROW_WIDE, 7)
			_row_hits.append([hit, r])
			var chosen := (_row_hits.size() - 1 == _sel) if modern() else (_row_hits.size() - 1 == _hover_row)
			# 18 Dec: each side's best rating stands out (the list is in order of rating).
			_inset(hit, FIELD if chosen else (BEST_BOX if i == 0 else BLACK))
			if chosen and modern():
				ModernStyle.box(self, hit.grow(1.5), Color(0, 0, 0, 0), 2.0, ModernStyle.ACCENT, 1.0)
			# 17 Dec (owner: "add the players' faces and positions", "see who was subbed on or
			# off"): his head, G/D/M/F, the name, an arrow up (came on) or down (went off) with
			# the minute, and the rating.
			var face := _face(r)
			if face:
				draw_texture_rect(face, Rect2(x + 1, y, 8.6, 7), false)
			label(Rect2(x + 10, y, 9, 8), _position(r), GoalFont.Style.SMALL_SILVER)
			var starred: bool = r == best
			var sub := _sub_text(r)
			# 19 Dec (owner: "show the goal scorers here and if it was a penalty and any yellow or red cards too").
			var right := x + (ROW_WIDE - 36.0 if sub != "" else ROW_WIDE - 18.0)
			var name_w := right - _marks(r, right, y) - (x + 20.0)
			label(Rect2(x + 19, y, name_w, 8), ("*" if starred else "") + String(r.name), GoalFont.Style.SMALL_SILVER, Color.WHITE, false, true)
			if sub != "":
				label(Rect2(x + ROW_WIDE - 35.0, y, 16, 8), sub, GoalFont.Style.SMALL_ORANGE, _sub_colour(r), true)
			var v := float(r.rating)
			label(Rect2(x + ROW_WIDE - 17.0, y, 16, 8), "%.1f" % v, GoalFont.Style.SMALL_ORANGE, _rating_tint(v), true)
			# How much energy he had left (owner, 22 Dec), a bar along the foot of the row; full from MatchFlow.TIRED_FLOOR up.
			if r.has("energy"):
				var left := clampf((float(r.energy) - MatchFlow.TIRED_FLOOR) / (1.0 - MatchFlow.TIRED_FLOOR), 0.0, 1.0)
				draw_rect(Rect2(x + 19, y + 6.9, ENERGY_WIDE, 0.7), Color(0.25, 0.25, 0.25))
				draw_rect(Rect2(x + 19, y + 6.9, ENERGY_WIDE * left, 0.7), _energy_colour(left))
	if ratings.any(func(r): return r.has("energy")):
		draw_rect(Rect2(196, 198.5, 12, 1.2), _energy_colour(1.0))
		label(Rect2(210, 195, 60, 8), "ENERGY LEFT", GoalFont.Style.SMALL_SILVER, Color.WHITE, false, true)
	if ratings.any(func(r): return r.has("sub_on") or r.has("sub_off")):
		label(Rect2(38, 195, 34, 8), "# CAME ON", GoalFont.Style.SMALL_ORANGE, Color(0.5, 1.0, 0.5), false, true)
		label(Rect2(82, 195, 44, 8), "$ WENT OFF", GoalFont.Style.SMALL_ORANGE, Color(1.0, 0.5, 0.45), false, true)
	if ratings.any(func(r): return int(r.get("goals", 0)) + int(r.get("own_goals", 0)) + int(r.get("yellow", 0)) > 0 or bool(r.get("red", false))):
		# What the marks mean.
		_ball(Vector2(38, 206))
		label(Rect2(45, 205, 22, 8), "GOAL", GoalFont.Style.SMALL_SILVER, Color.WHITE, false, true)
		_ball(Vector2(70, 206))
		label(Rect2(76, 205, 46, 8), "P  PENALTY", GoalFont.Style.SMALL_SILVER, Color.WHITE, false, true)
		_card(Vector2(214, 206), YELLOW)
		_card(Vector2(220, 206), RED)
		label(Rect2(227, 205, 72, 8), "BOOKED, SENT OFF", GoalFont.Style.SMALL_SILVER, Color.WHITE, false, true)
	_continue_button(_word(0, "CONTINUE"), _sel < 0 if modern() else _hover)


const ROW_WIDE := 128.0     # the ratings' rows (111 before 19 Dec: room for the goals and cards)
const ENERGY_WIDE := 40.0
const YELLOW := Color8(0xff, 0xdc, 0x20)
const RED := Color8(0xf0, 0x28, 0x28)
const MARK_BALLS := 3       # up to this many goals are drawn as balls, more as a ball and a number


## A player's goals (a ball each, a penalty's with a P, an own goal's red with OG) and cards, in a row ending at
## `right`; returns how wide it is.
func _marks(r: Dictionary, right: float, y: float) -> float:
	var at := right
	if bool(r.get("red", false)):
		at -= 5.0
		_card(Vector2(at, y + 1), RED)
	if int(r.get("yellow", 0)) > 0:
		at -= 5.0
		_card(Vector2(at, y + 1), YELLOW)
	for k in int(r.get("own_goals", 0)):
		at -= 9.0
		label(Rect2(at, y, 9, 8), "OG", GoalFont.Style.SMALL_ORANGE, Color(1.0, 0.5, 0.45), false, true)
		at -= 6.0
		_ball(Vector2(at, y + 1))
	var pens := int(r.get("penalties", 0))
	var open := int(r.get("goals", 0)) - pens
	for group in [[pens, "P"], [open, ""]]:
		var n: int = group[0]
		for k in (n if n <= MARK_BALLS else 1):
			var words: String = ("%d" % n if n > MARK_BALLS else "") + String(group[1])
			if words != "":
				at -= 4.5 * words.length()
				label(Rect2(at, y, 4.5 * words.length() + 1.0, 8), words, GoalFont.Style.SMALL_ORANGE, Color.WHITE, false, true)
			at -= 6.0
			_ball(Vector2(at, y + 1))
	return right - at


static func _energy_colour(left: float) -> Color:
	return Color(0.3, 0.85, 0.3) if left > 0.6 else (Color(0.95, 0.8, 0.2) if left > 0.3 else Color(0.95, 0.3, 0.25))


func _ball(at: Vector2) -> void:
	var c := at + Vector2(2.5, 2.5)
	draw_circle(c, 2.9, Color(0, 0, 0, 0.8))
	draw_circle(c, 2.4, Color(0.97, 0.97, 0.97))
	draw_rect(Rect2(c - Vector2(0.8, 0.8), Vector2(1.6, 1.6)), Color(0.08, 0.08, 0.1))
	for a in 5:
		draw_rect(Rect2(c + Vector2.UP.rotated(a * TAU / 5.0) * 2.0 - Vector2(0.4, 0.4), Vector2(0.8, 0.8)), Color(0.08, 0.08, 0.1))


func _card(at: Vector2, c: Color) -> void:
	draw_rect(Rect2(at, Vector2(4, 5.4)), Color(0, 0, 0, 0.8))
	draw_rect(Rect2(at + Vector2(0.4, 0.4), Vector2(3.2, 4.6)), c)


## v2 (17 Dec): each side's players (MatchFlow.squads) and team names, for the heads.
var players: Array = [[], []]
var team_names := ["", ""]
var _faces := {}


func _player(r: Dictionary) -> TeamFile.Player:
	var side := int(r.get("side", 0))
	if side < players.size():
		for p in players[side]:
			if p is TeamFile.Player and String(p.name).to_upper() == String(r.get("name", "")):
				return p
	return null


func _face(r: Dictionary) -> Texture2D:
	var key := "%d|%s" % [int(r.get("side", 0)), String(r.get("name", ""))]
	if not _faces.has(key):
		var p := _player(r)
		var side := int(r.get("side", 0))
		_faces[key] = PlayerFaces.head(p, PlayerFaces.keeper_shirt(side) if p.position == 0 else _kit_colour[side], String(team_names[side]), side) if p else null
	return _faces[key]


static func _position(r: Dictionary) -> String:
	var i := int(r.get("position", -1))
	return TeamFile.POSITIONS[i] if i >= 0 and i < TeamFile.POSITIONS.size() else ""


const POSITION_WORDS := ["GOALKEEPER", "DEFENDER", "MIDFIELDER", "FORWARD"]


## "#67" came on in the 67th minute ('#' is the font's up arrow), "$67" went off ('$' down).
static func _sub_text(r: Dictionary) -> String:
	if r.has("sub_off"):
		return "$%d" % int(r.sub_off)
	if r.has("sub_on"):
		return "#%d" % int(r.sub_on)
	return ""


static func _sub_colour(r: Dictionary) -> Color:
	return Color(1.0, 0.5, 0.45) if r.has("sub_off") else Color(0.5, 1.0, 0.5)


static func _rating_tint(v: float) -> Color:
	return Color(0.5, 1.0, 0.5) if v >= 7.5 else (Color(1.0, 0.5, 0.45) if v < 5.5 else Color.WHITE)


## The pointer rolls to CONTINUE when keys or pad are used (AmigaScreen).
func focus_rect() -> Rect2:
	return CONTINUE_B


## The modern style: no ball; CONTINUE is highlighted instead.
func pad_pointer() -> bool:
	return not modern()


## Page 2: one player's figures (MatchFlow.player_ratings entries; v2's own counting).
## 17 Dec (owner: "should look better"): his head, name, club, position and rating along the
## top; then his figures as tiles, three across.
func _draw_detail() -> void:
	var r := _detail
	var side := int(r.get("side", 0))
	panel(Rect2(30, 31, 273, 190), GREY)
	# The header: head, name, club and position; the rating on the right.
	_raised(Rect2(34, 35, 266, 42), GREY)
	var face := _face(r)
	_inset(Rect2(38, 39, 34, 34), BLACK)
	if face:
		draw_texture_rect(face, Rect2(40, 44, 30, 24.4), false)
	elif _kits[side]:
		draw_texture(_kits[side], Vector2(41, 42))
	label(Rect2(78, 38, 160, 12), String(r.get("name", "")), GoalFont.Style.BIG_ORANGE if modern() else GoalFont.Style.BIG_SILVER, Color.WHITE, false, true)
	label(Rect2(78, 51, 160, 9), names[side], GoalFont.Style.SMALL_ORANGE, _kit_colour[side] * 1.3, false, true)
	var pos := int(r.get("position", -1))
	var line: String = POSITION_WORDS[pos] if pos >= 0 and pos < POSITION_WORDS.size() else ""
	if r.has("sub_on"):
		line += ("  -  " if line != "" else "") + "ON %d MIN" % int(r.sub_on)
	if r.has("sub_off"):
		line += ("  -  " if line != "" else "") + "OFF %d MIN" % int(r.sub_off)
	label(Rect2(78, 62, 160, 9), line, GoalFont.Style.SMALL_SILVER, Color.WHITE, false, true)
	var v := float(r.get("rating", 0.0))
	var badge := Rect2(246, 39, 50, 22)
	_inset(badge, BLACK)
	label(badge, "%.1f" % v, GoalFont.Style.BIG_ORANGE, _rating_tint(v))
	if bool(r.get("motm", false)):
		label(Rect2(238, 63, 62, 9), "MAN OF THE MATCH", GoalFont.Style.SMALL_ORANGE)
	# The figures.
	var passes := int(r.get("passes", 0))
	var ok := int(r.get("passes_ok", 0))
	var on_ball := int(r.get("on_ball_seconds", int(r.get("on_ball", 0)) / 50))
	var tiles := []
	if bool(r.get("keeper", false)):
		tiles.append(["SAVES", str(int(r.get("saves", 0)))])
		tiles.append(["GOALS AGAINST", str(int(score[1 - side]))])
	else:
		tiles.append(["GOALS", str(int(r.get("goals", 0)))])
		tiles.append(["SHOTS", str(int(r.get("shots", 0)))])
	tiles.append(["ASSISTS", str(int(r.get("assists", 0)))])
	tiles.append(["MINUTES PLAYED", str(_minutes(r))])
	tiles.append(["TIME ON THE BALL", "%d:%02d" % [on_ball / 60, on_ball % 60]])
	tiles.append(["TIMES ON THE BALL", str(int(r.get("touches", 0)))])
	tiles.append(["PASSES COMPLETED", "%d / %d" % [ok, passes]])
	tiles.append(["WON THE BALL", str(int(r.get("won", 0)))])
	tiles.append(["LOST THE BALL", str(int(r.get("lost", 0)))])
	if int(r.get("penalties", 0)) > 0 and not bool(r.get("keeper", false)):
		tiles[0][1] += " (%d PEN)" % int(r.penalties)
	var cards_at := 291.0
	if bool(r.get("red", false)):
		_card(Vector2(cards_at - 60.0, 41), RED)
		cards_at -= 6.0
	if int(r.get("yellow", 0)) > 0:
		_card(Vector2(cards_at - 60.0, 41), YELLOW)
	if int(r.get("own_goals", 0)) > 0:
		tiles[0][1] += " (%d OG)" % int(r.own_goals)
	# 18 Dec (owner: "highlight the best values ... in the player stats too"): a figure that is the
	# best of all the players in the match is green.
	var figure := {"SAVES": func(o): return int(o.get("saves", 0)), "GOALS": func(o): return int(o.get("goals", 0)), "SHOTS": func(o): return int(o.get("shots", 0)),
		"TIME ON THE BALL": func(o): return int(o.get("on_ball_seconds", int(o.get("on_ball", 0)) / 50)), "TIMES ON THE BALL": func(o): return int(o.get("touches", 0)),
		"PASSES COMPLETED": func(o): return int(o.get("passes_ok", 0)), "WON THE BALL": func(o): return int(o.get("won", 0)),
		"ASSISTS": func(o): return int(o.get("assists", 0))}
	var any_best := false
	for i in tiles.size():
		var best: bool = figure.has(tiles[i][0]) and _is_best(r, figure[tiles[i][0]])
		any_best = any_best or best
		var t := Rect2(36 + (i % 3) * 89, 84 + (i / 3) * 34, 84, 29)
		_inset(t, BEST_BOX if best else BLACK)
		label(Rect2(t.position.x, t.position.y + 3, t.size.x, 12), tiles[i][1], GoalFont.Style.BIG_ORANGE)
		label(Rect2(t.position.x, t.position.y + 17, t.size.x, 9), tiles[i][0], GoalFont.Style.SMALL_ORANGE if best and modern() else GoalFont.Style.SMALL_SILVER, BEST_TEXT if best else Color.WHITE)
	if any_best:
		label(Rect2(196, 200, 104, 9), "GREEN: BEST IN THE MATCH", GoalFont.Style.SMALL_ORANGE if modern() else GoalFont.Style.SMALL_SILVER, BEST_TEXT, true)
	_continue_button("BACK", true)


## Whether a figure is the best of everyone in the match (ties count; nought never does).
func _is_best(r: Dictionary, value: Callable) -> bool:
	var v := float(value.call(r))
	return v > 0.0 and not ratings.any(func(o): return float(value.call(o)) > v)


## Minutes he played: from the minute he came on, to the minute he went off (90 a match, 120
## with extra time).
func _minutes(r: Dictionary) -> int:
	var end := match_minutes
	var on := int(r.get("sub_on", 0))
	var off := int(r.get("sub_off", end))
	return maxi(off - on, 0)


## The match's length in minutes (MatchView sets it: 120 after extra time).
var match_minutes := 90
