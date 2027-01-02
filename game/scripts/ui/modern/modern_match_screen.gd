extends "res://scripts/ui/amiga/match_screen.gd"
## The match screen in the modern style (Options > Display > Menu style), laid out for a wide
## window like the other modern pages (owner's list: the screens still in the original's 4:3
## layout). Everything it does is the original screen's (amiga/match_screen.gd, which this
## extends): the toss and direction of play, PICK/VIEW TEAMS, REFEREE (SELECT REFEREE), PITCH,
## WIND, CONTINUE, PRESS FIRE TO START (hold fire until the line fills), and at half and full
## time CONTINUE / MATCH REPORT / QUIT. Only the drawing and the hit areas are new: keys and the
## pad move a highlight between the fields (the original's order) instead of the ball pointer,
## and the mouse clicks them directly. Words come from text.eng as on the original screen.

var _rects := {}       # id -> Rect2 in window pixels, laid out by _lay_out()
var _u := 1.0
var _row_px := 20.0    # the break's buttons' words, all one size


func _ready() -> void:
	super._ready()
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## No ball pointer: input goes straight to _gui_input (the original screen's handling).
func _input(_event: InputEvent) -> void:
	pass


func to_amiga(p: Vector2) -> Vector2:
	return p


func _layout() -> void:
	k = 1.0
	origin = Vector2.ZERO


func _process(delta: float) -> void:
	if state != State.FIRE:
		return
	var before := fill
	fill = clampf(fill + (delta if _holding else -delta * 2.0) / FILL_SECONDS, 0.0, 1.0)
	if fill != before:
		queue_redraw()
	if fill >= 1.0:
		set_process(false)
		start_match.emit()


func _areas() -> Array:
	_lay_out()
	var ids: Array
	if picking:
		ids = range(referees.size()).map(func(i): return "ref%d" % i) + ["ref_random"]
	elif state == State.FIRE:
		ids = ["fire"]
	elif state == State.BREAK:
		ids = _break_ids()
	else:
		ids = ["side%d" % _place(0), "pick", "side%d" % _place(1), "continue"] if locked else ["side%d" % _place(0), "pick", "side%d" % _place(1), "referee", "pitch_left", "pitch", "pitch_right", "wind", "continue"]
	if state == State.TOSS and not picking and can_advise:
		ids.insert(ids.size() - 1, "assistant")
	var out := []
	for id in ids:
		if _rects.has(id):
			out.append([_rects[id], {"pitch_left": "pitch", "pitch_right": "pitch"}.get(id, id)])
	return out


## Pitch arrows step the surface back and forward (the original's up/down arrow field).
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and state == State.TOSS and not picking and not locked:
		_lay_out()
		if _rects.get("pitch_left", Rect2()).has_point(event.position):
			_press("pitch", -1)
			accept_event()
			return
	super._gui_input(event)


func _team_name(side: int) -> String:
	var t := OriginalAssets.side_team(side)
	return AlteredClubs.team_name(t) if t else names[side]


## Where everything goes for the window's size (base 1280 x 720).
func _lay_out() -> void:
	_u = ModernStyle.unit(size)
	var u := _u
	_rects = {}
	var m := 40 * u
	var cx := size.x / 2.0
	var cw := minf((size.x - 2 * m - 300 * u) / 2.0, 440 * u)
	var top := 130 * u
	_rects["card%d" % _place(0)] = Rect2(cx - 150 * u - cw, top, cw, 200 * u)
	_rects["card%d" % _place(1)] = Rect2(cx + 150 * u, top, cw, 200 * u)
	_rects.side0 = _rects.card0
	_rects.side1 = _rects.card1
	_rects.middle = Rect2(cx - 130 * u, top, 260 * u, 200 * u)
	_rects.pick = Rect2(cx - 120 * u, top + 140 * u, 240 * u, 48 * u)
	var rw := minf(size.x - 2 * m, 760 * u)
	var rx := cx - rw / 2.0
	var ry := top + 230 * u
	_rects.referee = Rect2(rx, ry, rw, 50 * u)
	_rects.pitch = Rect2(rx, ry + 60 * u, rw, 50 * u)
	_rects.wind = Rect2(rx, ry + 120 * u, rw, 50 * u)
	var aw := 36 * u
	_rects.pitch_left = Rect2(rx + rw - 300 * u, ry + 67 * u, aw, aw)
	_rects.pitch_right = Rect2(rx + rw - 8 * u - aw, ry + 67 * u, aw, aw)
	var by := size.y - 90 * u
	_rects.continue = Rect2(cx - 130 * u, by, 260 * u, 52 * u)
	_rects.fire = Rect2(cx - 250 * u, by - 10 * u, 240 * u, 60 * u)
	_rects.computer = Rect2(cx + 10 * u, by - 10 * u, 240 * u, 60 * u)
	# As wide as each word needs, the words all one size (the owner, 2 Jan 2027: QUIT and CONTINUE were bigger than LATEST SCORES).
	var ids := _break_ids()
	var gap := 14 * u
	var row := ModernStyle.row(ids.map(_break_word), size.x - 2 * m, gap, u, 240 * u)
	_row_px = row.px
	var bx: float = cx - (row.widths.reduce(func(a, b): return a + b, 0.0) + (ids.size() - 1) * gap) / 2.0
	for i in ids.size():
		_rects[ids[i]] = Rect2(bx, by, row.widths[i], 52 * u)
		bx += row.widths[i] + gap
	if state != State.BREAK:   # at half time it's one of the row
		_rects.assistant = Rect2(cx + 150 * u, by, 240 * u, 52 * u)
	# SELECT REFEREE: two columns of eight, RANDOM below.
	var pw := minf(size.x - 2 * m, 760 * u)
	var px := cx - pw / 2.0
	var colw := (pw - 60 * u) / 2.0
	for i in referees.size():
		_rects["ref%d" % i] = Rect2(px + 20 * u + (i / 8) * (colw + 20 * u), 150 * u + (i % 8) * 50 * u, colw, 42 * u)
	_rects.ref_random = Rect2(cx - 120 * u, 160 * u + 8 * 50 * u, 240 * u, 46 * u)


func _on(id: String) -> bool:
	# 13 Dec (owner: "the continue button at half times needs to be highlighted better"): with
	# nothing chosen yet, CONTINUE (what fire does) shows as the chosen button.
	# (The break's CONTINUE is "resume" in BREAK_IDS: comparing with "continue" never lit it.)
	return _hover == id or (_hover == "" and state == State.BREAK and id == "resume")


func _draw() -> void:
	_lay_out()
	if backdrop.a >= 1.0:
		ModernStyle.page(self, size)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), backdrop)
	var u := _u
	var m := 40 * u
	if picking:
		_draw_referee_list()
		return
	var title := _t("SingleMatch", 0, "Single Match")
	var sub := "Referee, pitch and wind, then continue"
	if state == State.BREAK:
		title = break_text.capitalize()
		sub = "Continue, or see how the match went" if full_time else "Continue, or see how the match is going" if not can_change else "Continue, see how the match is going, or make changes to your team"
	elif state == State.FIRE:
		sub = _t("InGameMessages", 34, "Press Fire To Start")
	ModernStyle.text(self, Rect2(m, 30 * u, size.x - 2 * m, 46 * u), title, 36 * u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, Rect2(m, 74 * u, size.x - 2 * m, 24 * u), sub, 18 * u, ModernStyle.DIM, 0)
	draw_rect(Rect2(m, 102 * u, 64 * u, 3 * u), ModernStyle.ACCENT)
	for side in 2:
		_draw_card(side)
	_draw_middle()
	_draw_tip()
	var choosing := state == State.TOSS and not locked
	_draw_setting("referee", _t("MatchState", 2, "Referee"), _referee_name(), choosing)
	_draw_setting("pitch", _t("MatchState", 3, "Pitch"), _surface_name(), choosing)
	_draw_setting("wind", _t("MatchState", 4, "Wind"), _wind_text(), choosing)
	match state:
		State.TOSS:
			_draw_toss_line()
			ModernStyle.button(self, _rects.continue, _t("MatchState", 0, "Continue").to_upper(), u, _on("continue"), true)
			if can_advise:
				ModernStyle.button(self, _rects.assistant, "ASSISTANT", u, _on("assistant"))
		State.FIRE:
			_draw_fire_buttons()
		State.BREAK:
			for id in _break_ids():
				ModernStyle.button(self, _rects[id], _break_word(id), u, _on(id), id == "resume", _row_px)


func _break_word(id: String) -> String:
	match id:
		"resume": return "SAVING..." if saving else _t("MatchState", 0, "Continue").to_upper()
		"report": return _t("MatchState", 5, "Match Report").to_upper()
		"quit": return _t("MatchState", 1, "Quit").to_upper()
	return {"heatmap": "HEATMAP", "assistant": "ASSISTANT", "changes": "TEAM CHANGES", "scores": "LATEST SCORES"}[id]


## The bookmakers' prediction (the owner, 2 Jan 2027: "have a bookies predicted scores before you play"), between the teams and the settings.
func _draw_tip() -> void:
	if tip.is_empty() or state == State.BREAK:
		return
	var u := _u
	var c: Rect2 = _rects.card0
	var r := Rect2(size.x / 2.0 - 430 * u, c.end.y + 3 * u, 860 * u, 25 * u)
	ModernStyle.box(self, r, Color(0.03, 0.07, 0.08, 0.72), 8 * u)
	ModernStyle.text(self, r.grow_individual(-10 * u, 0, -10 * u, 0), tip_line(), 17 * u, ModernStyle.ACCENT, 1)


func _draw_card(side: int) -> void:
	var u := _u
	var r: Rect2 = _rects["card%d" % side]
	var left := _place(side) == 0
	var lit := state == State.TOSS and _on("side%d" % side)
	ModernStyle.box(self, r, ModernStyle.CARD, 16 * u, ModernStyle.ACCENT if lit else ModernStyle.CARD_EDGE, (2.0 if lit else 1.0) * u)
	draw_rect(Rect2(r.position.x + 16 * u, r.position.y, r.size.x - 32 * u, 6 * u), _kit_colour[side])
	ModernStyle.text(self, Rect2(r.position.x + 20 * u, r.position.y + 18 * u, r.size.x - 40 * u, 22 * u),
		"HOME" if side == OriginalAssets.home_side() else "AWAY", 15 * u, ModernStyle.DIM, 0)
	var human := side == 0 and not OriginalAssets.home_computer
	ModernStyle.tag(self, Rect2(r.end.x - 20 * u - 130 * u, r.position.y + 16 * u, 130 * u, 26 * u), names[side], u,
		ModernStyle.ACCENT if human else Color(1, 1, 1, 0.12), ModernStyle.DARK_TEXT if human else ModernStyle.TEXT)
	var kit_size := 72 * u
	var kit_at := Vector2(r.position.x + 24 * u if left else r.end.x - 24 * u - kit_size, r.position.y + 56 * u)
	if _kits[side]:
		draw_texture_rect(_kits[side], Rect2(kit_at, Vector2(kit_size, kit_size)), false)
	var text_x := kit_at.x + kit_size + 16 * u if left else r.position.x + 24 * u
	var text_w := r.size.x - kit_size - 64 * u
	ModernStyle.text(self, Rect2(text_x, r.position.y + 60 * u, text_w, 34 * u), _team_name(side), 28 * u, ModernStyle.TEXT, 0 if left else 2)
	# The manager (owner, 18 Dec: "no manager listed"), giving way to the hint on the lit card.
	var t := OriginalAssets.side_team(side)
	if t and t.manager.strip_edges() != "" and not lit:
		ModernStyle.text(self, Rect2(text_x, r.position.y + 96 * u, text_w, 22 * u), "Manager: " + t.manager.capitalize(), 15 * u, ModernStyle.DIM, 0 if left else 2)
	ModernStyle.text(self, Rect2(text_x, r.position.y + 96 * u, text_w, 22 * u),
		"Click to view the team" if state == State.TOSS else "", 14 * u, Color(ModernStyle.DIM, 0.8 if lit else 0.0), 0 if left else 2)
	# Its country's flag and its league (28 Dec, the owner: "put the country flag for each team here as I have no idea who this team is").
	var home := OriginalAssets.side_home(side)
	var f := TeamCatalogue.flag(home[0])
	var fw := 0.0
	if f:
		fw = 36 * u
		draw_texture_rect(f, Rect2(text_x if left else text_x + text_w - 30 * u, r.position.y + 118 * u, 30 * u, 20 * u), false)
	ModernStyle.text(self, Rect2(text_x + (fw if left else 0.0), r.position.y + 117 * u, text_w - fw, 22 * u),
		" · ".join(home.filter(func(x): return x != "")), 15 * u, ModernStyle.TEXT, 0 if left else 2)
	ModernStyle.text(self, Rect2(r.position.x, r.position.y + 140 * u, r.size.x, 56 * u), str(score[side]), 48 * u, ModernStyle.TEXT, 1)


func _draw_middle() -> void:
	var u := _u
	var r: Rect2 = _rects.middle
	match state:
		State.BREAK:
			ModernStyle.text(self, Rect2(r.position.x, r.position.y + 40 * u, r.size.x, 40 * u), break_text, 30 * u, ModernStyle.ACCENT, 1)
			ModernStyle.text(self, Rect2(r.position.x, r.position.y + 100 * u, r.size.x, 60 * u), "%d - %d" % [score[_place(0)], score[_place(1)]], 44 * u, ModernStyle.TEXT, 1)
			if aggregate != "":   # v2 (17 Dec): a second leg's aggregate under the score
				ModernStyle.text(self, Rect2(r.position.x, r.position.y + 160 * u, r.size.x, 30 * u), aggregate, 20 * u, ModernStyle.ACCENT, 1)
			if motm != "":
				var w: Rect2 = _rects.wind
				var bar := Rect2(w.position.x, w.end.y + 16 * u, w.size.x, 44 * u)
				ModernStyle.box(self, bar, Color(ModernStyle.ACCENT, 0.15), 10 * u, ModernStyle.ACCENT, 1.0 * u)
				ModernStyle.text(self, bar, motm, 18 * u, ModernStyle.ACCENT, 1)
		State.FIRE:
			ModernStyle.text(self, Rect2(r.position.x, r.position.y + 60 * u, r.size.x, 60 * u),
				_t("InGameMessages", 34, "Press Fire To Start").to_upper(), 22 * u, ModernStyle.ACCENT, 1)
		_:
			var c := Vector2(r.get_center().x, r.position.y + 70 * u)
			draw_circle(c, 34 * u, ModernStyle.ACCENT)
			ModernStyle.text(self, Rect2(c.x - 34 * u, c.y - 34 * u, 68 * u, 68 * u), "V", 30 * u, ModernStyle.DARK_TEXT, 1)
			ModernStyle.button(self, _rects.pick, _t("MatchState", 15, "Pick/View Teams").to_upper(), u, _on("pick"))


func _draw_setting(id: String, label: String, value: String, active: bool) -> void:
	var u := _u
	var r: Rect2 = _rects[id]
	var lit := active and _on(id)
	ModernStyle.box(self, r, ModernStyle.BUTTON_HOVER if lit else Color(1, 1, 1, 0.05), 10 * u, ModernStyle.ACCENT if lit else Color(0, 0, 0, 0), 1.5 * u if lit else 0.0)
	ModernStyle.text(self, Rect2(r.position.x + 20 * u, r.position.y, 200 * u, r.size.y), label.capitalize(), 19 * u, ModernStyle.TEXT, 0)
	var value_r := Rect2(r.end.x - 300 * u + 44 * u, r.position.y, 300 * u - 96 * u, r.size.y)
	if id == "pitch" and active:
		for a in [["pitch_left", -1], ["pitch_right", 1]]:
			var ar: Rect2 = _rects[a[0]]
			ModernStyle.box(self, ar, ModernStyle.BUTTON, ar.size.x / 2.0)
			ModernStyle._triangle(self, ar.get_center(), 6 * u, a[1], ModernStyle.TEXT)
	elif id == "referee":
		if active:
			ModernStyle.text(self, Rect2(r.position.x + 108 * u, r.position.y, 120 * u, r.size.y), "Click to choose", 14 * u, Color(ModernStyle.DIM, 0.8 if lit else 0.0), 0)
		# Owner, 22 Dec: "can we see refs attributes?": without opening the list.
		if referee >= 0 and referee < referees.size():
			ModernStyle.text(self, Rect2(r.position.x + 228 * u, r.position.y, 90 * u, r.size.y), "Gives fouls", 14 * u, ModernStyle.DIM, 0)
			_referee_stats(Rect2(r.position.x + 296 * u, r.position.y, 152 * u, r.size.y), referee)
	elif id == "wind" and active:
		ModernStyle.text(self, Rect2(r.position.x + 220 * u, r.position.y, r.size.x - 540 * u, r.size.y), "Click to change", 14 * u, Color(ModernStyle.DIM, 0.8 if lit else 0.0), 0)
	ModernStyle.text(self, value_r, value, 20 * u, ModernStyle.ACCENT if lit else ModernStyle.TEXT, 1)


## "2▼ 4◄" as the original shows it ($15d20), with arrows as characters; NONE when calm.
func _wind_text() -> String:
	if wind == Vector2i.ZERO:
		return _t("MatchState", 14, "NONE").to_upper()
	var qy := int(wind.y / WIND_UNIT)
	var qx := int(wind.x / WIND_UNIT)
	return "%d %s   %d %s" % [absi(qy), "▼" if qy >= 0 else "▲", absi(qx), "◄" if qx < 0 else "►"]


func _draw_toss_line() -> void:
	var u := _u
	var r: Rect2 = _rects.wind
	var y := r.end.y + 16 * u
	var words := _t("MatchState", 7, "Wins Toss.~nDirection of play:").replace("~n", " ").to_upper()
	var line := Rect2(r.position.x, y, r.size.x - 180 * u, 40 * u)
	ModernStyle.text(self, line, names[toss_winner] + " " + words, 17 * u, ModernStyle.DIM, 2)
	# v2's ends are fixed: home attacks up in the first half.
	var up := toss_winner == 0
	for i in 4:
		var c := Vector2(line.end.x + 30 * u + i * 36 * u, y + 20 * u)
		var tip := -12.0 * u if up else 12.0 * u
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, tip), c + Vector2(-9 * u, 0), c + Vector2(9 * u, 0)]), ModernStyle.ACCENT)
		draw_rect(Rect2(c.x - 4 * u, c.y + (0.0 if up else -8.0 * u), 8 * u, 8 * u), ModernStyle.ACCENT)


func _draw_fire_buttons() -> void:
	var u := _u
	var f: Rect2 = _rects.fire
	ModernStyle.box(self, f, ModernStyle.BUTTON_HOVER if _holding else ModernStyle.BUTTON, 10 * u, ModernStyle.ACCENT, 2 * u)
	ModernStyle.text(self, Rect2(f.position.x, f.position.y, f.size.x, f.size.y - 10 * u), _t("InGameMessages", 35, "Joystick 1").to_upper(), 20 * u, ModernStyle.TEXT, 1)
	var line := Rect2(f.position.x + 12 * u, f.end.y - 12 * u, f.size.x - 24 * u, 6 * u)
	ModernStyle.box(self, line, Color(1, 1, 1, 0.1), 3 * u)
	if fill > 0.0:
		ModernStyle.box(self, Rect2(line.position, Vector2(line.size.x * fill, line.size.y)), _kit_colour[0], 3 * u)
	var c: Rect2 = _rects.computer
	ModernStyle.box(self, c, Color(1, 1, 1, 0.05), 10 * u)
	ModernStyle.text(self, c, _t("InGameMessages", 37, "Computer").to_upper(), 20 * u, ModernStyle.DIM, 1)
	ModernStyle.text(self, Rect2(f.position.x - 200 * u, f.end.y + 6 * u, f.size.x + c.size.x + 420 * u, 24 * u),
		"Hold fire until the line fills", 14 * u, ModernStyle.DIM, 1)


func _draw_referee_list() -> void:
	var u := _u
	var m := 40 * u
	ModernStyle.text(self, Rect2(m, 30 * u, size.x - 2 * m, 46 * u), _t("PickRef", 0, "Select Referee").capitalize(), 36 * u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, Rect2(m, 74 * u, size.x - 2 * m, 24 * u), "Each referee: how many fouls he gives, then how strict he is with yellow and red cards", 18 * u, ModernStyle.DIM, 0)
	draw_rect(Rect2(m, 102 * u, 64 * u, 3 * u), ModernStyle.ACCENT)
	for i in referees.size():
		var id := "ref%d" % i
		var r: Rect2 = _rects[id]
		var current := i == referee
		ModernStyle.box(self, r, ModernStyle.BUTTON_HOVER if _on(id) else ModernStyle.ROW, 8 * u,
			ModernStyle.ACCENT if _on(id) or current else Color(0, 0, 0, 0), 1.5 * u if _on(id) or current else 0.0)
		ModernStyle.text(self, r.grow_individual(-16 * u, 0, -170 * u, 0), String(referees[i].name).to_upper(), 18 * u,
			ModernStyle.ACCENT if current else ModernStyle.TEXT, 0)
		_referee_stats(Rect2(r.end.x - 164 * u, r.position.y, 152 * u, r.size.y), i)
	ModernStyle.button(self, _rects.ref_random, _t("PickRef", 1, "Random").to_upper(), u, _on("ref_random"), true)


## v2 (owner, 18 Dec: "where can you look at the referee stats and attributes?"): the disk's own
## figures for a referee (Referees): the share of fouls he gives, and his yellow and red cards
## against the sixteen referees' average (C26Referees.strictness), as a bar of one to five.
func _referee_stats(r: Rect2, i: int) -> void:
	var u := _u
	var strict := C26Referees.strictness(i)
	ModernStyle.text(self, Rect2(r.position.x, r.position.y, 54 * u, r.size.y), "%d%%" % clampi(int(referees[i].values[0]), 0, 100), 16 * u, ModernStyle.TEXT, 2)
	for k in 2:
		var n := clampi(roundi((strict.x if k == 0 else strict.y) * 2.5), 1, 5)
		for j in 5:
			var pip := Rect2(r.position.x + 70 * u + j * 16 * u, r.get_center().y + (-12 * u if k == 0 else 3 * u), 11 * u, 9 * u)
			draw_rect(pip, (Color8(0xf4, 0xd0, 0x2c) if k == 0 else Color8(0xd8, 0x30, 0x2c)) if j < n else Color(1, 1, 1, 0.1))


func focus_rect() -> Rect2:
	for a in _areas():
		if a[1] == _hover:
			return a[0]
	return Rect2()
