class_name BreakPage
extends Control
## v2 (owner, 19 Dec: "you should be able to change tactics and players at half time and show a heatmap of where both
## teams have been playing"): two pages from the half-time screen. CHANGES: the side's eleven with their energy and
## rating so far, the bench beside them and the tactic below; choose a man, then who comes on for him, or a team-mate he
## changes places with (29 Dec). HEATMAP (full
## time too): both teams' maps side by side. Both work with the mouse, the keys and a pad.

signal done

var mode := "changes"
var flow: MatchFlow
var model: GoalSimulation
var sides := [0]                       # whose changes: player 1's, and player 2's if there are two
var set_tactic := Callable()           # (side, tactic)
var tactics := [2, 2]
var backdrop := Color(0, 0, 0, 0.8)
var side := 0
var _look := -1                        # the tactic pointed at with the mouse, shown before it is chosen
var _off := -1                         # the slot chosen, to go off or change places
var _shape_at := Rect2()               # the tactic's picture
var _areas: Array = []                 # [Rect2, id] as laid out
var _at := ""                          # the one chosen
var _said := ""
var _ratings := {}
var _maps: Array = [null, null]
var _age := 0.0
var _u := 1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_mode = FOCUS_ALL
	texture_filter = TEXTURE_FILTER_NEAREST
	side = sides[0]
	for r in flow.player_ratings():
		_ratings["%d|%s" % [int(r.side), String(r.name)]] = float(r.rating)
	if mode == "heatmap":
		for s in 2:
			var img: Image = flow.heat.picture(s)
			img.resize(img.get_width() * 12, img.get_height() * 12, Image.INTERPOLATE_CUBIC)
			_maps[s] = ImageTexture.create_from_image(img)
	_at = "done" if mode == "heatmap" else "on1"
	grab_focus.call_deferred()


func _process(delta: float) -> void:
	_age += delta
	if ModernStyle.animated():
		queue_redraw()


func _eleven() -> Array:
	return flow.on_pitch[side]


## Who has which of tactic ti's roles, as the match plays it (MatchFlow.seats).
func _seats(ti: int) -> Array:
	return flow.seats_in(side, ti, int(tactics[side]))


## The eleven as listed: the keeper, then by where they play now, from the defence up.
func _order() -> Array:
	var at := _seats(int(tactics[side]))
	var out := range(mini(_eleven().size(), 11))
	var place := func(slot: int) -> int: return 0 if slot == 0 else BestLineup.number_of(int(at[slot - 1]) + 2, int(tactics[side]))
	out.sort_custom(func(a, b): return place.call(a) < place.call(b))
	return out


func _can_go(slot: int) -> bool:
	return slot > 0 and flow.substitutions and flow.subs_left(side) > 0 and not flow.sent_off(side).has(slot) and not flow.bench(side).is_empty()


func _lay_out() -> void:
	_u = ModernStyle.unit(size)
	var u := _u
	_areas = []
	var cx := size.x / 2.0
	_areas.append([Rect2(cx - 130 * u, size.y - 74 * u, 260 * u, 50 * u), "done"])
	if mode == "heatmap":
		return
	var top := 150 * u
	var row := minf((size.y - top - 170 * u) / 11.0, 38 * u)
	# Three columns (22 Dec): the eleven, the bench and a picture of the tactic.
	var high := size.y - top - 176 * u
	var pw := high * 912.0 / 1392.0
	var gap := 20 * u
	var wide := minf((size.x - pw - 80 * u - gap * 2.0) / 2.0, 560 * u)
	var x0 := (size.x - wide * 2.0 - gap * 2.0 - pw) / 2.0
	_shape_at = Rect2(x0 + wide * 2.0 + gap * 2.0, top, pw, high)
	var order := _order()
	for i in order.size():
		_areas.append([Rect2(x0, top + i * row, wide, row - 4 * u), "on%d" % order[i]])
	var bench := flow.bench(side)
	for i in bench.size():
		_areas.append([Rect2(x0 + wide + gap, top + i * row, wide, row - 4 * u), "in%d" % i])
	var ty := size.y - 136 * u
	var tw := 290 * u if TacticList.choices().size() < 6 else minf(570 * u, size.x / 2.0 - 40 * u)   # nine with v2's own (22 Dec)
	_areas.append([Rect2(cx - tw, ty, tw * 2.0, 46 * u), "tactic"])
	_areas.append([Rect2(cx + 150 * u, size.y - 74 * u, 240 * u, 50 * u), "edit"])
	if sides.size() > 1:
		_areas.append([Rect2(size.x - 330 * u, 34 * u, 290 * u, 46 * u), "side"])


func _rect(id: String) -> Rect2:
	for a in _areas:
		if a[1] == id:
			return a[0]
	return Rect2()


func _draw() -> void:
	_lay_out()
	var u := _u
	draw_rect(Rect2(Vector2.ZERO, size), Color(backdrop.r, backdrop.g, backdrop.b, maxf(backdrop.a, 0.82)))
	var t := OriginalAssets.side_team(side)
	var title := "Heatmap" if mode == "heatmap" else "Team changes: %s" % (AlteredClubs.team_name(t) if t else "")
	var left := flow.subs_left(side) if flow.substitutions else 0
	var sub := "Where each team's players have been, and had the ball most. Both attack up the page" if mode == "heatmap" else \
		(_said if _said != "" else (("Choose a team-mate to swap places with, or who comes on for him" if _can_go(_off) else "Choose a team-mate to swap places with") if _off >= 0 else
		("%d substitution%s left. Choose a player to swap places or take off, or change the tactic" % [left, "" if left == 1 else "s"] if left > 0 else "No substitutions left. You can still swap players' places or change the tactic")))
	ModernStyle.text(self, Rect2(40 * u, 26 * u, size.x - 80 * u, 46 * u), title, 34 * u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, Rect2(40 * u, 70 * u, size.x - 80 * u, 24 * u), sub, 18 * u, ModernStyle.ACCENT if _said != "" or _off >= 0 else ModernStyle.DIM, 0)
	draw_rect(Rect2(40 * u, 100 * u, 64 * u, 3 * u), ModernStyle.ACCENT)
	if mode == "heatmap":
		_draw_maps()
	else:
		_draw_team()
	ModernStyle.button(self, _rect("done"), "BACK", u, _at == "done", true)


func _draw_team() -> void:
	var u := _u
	var a := _rect("on0")
	ModernStyle.text(self, Rect2(a.position.x, a.position.y - 30 * u, a.size.x, 24 * u), "ON THE PITCH", 15 * u, ModernStyle.DIM, 0)
	ModernStyle.text(self, Rect2(a.position.x, a.position.y - 30 * u, a.size.x - 14 * u, 24 * u), "ENERGY      RATING", 13 * u, ModernStyle.DIM, 2)
	ModernStyle.text(self, Rect2(a.end.x + 20 * u, a.position.y - 30 * u, a.size.x, 24 * u), "SUBSTITUTES", 15 * u, ModernStyle.DIM, 0)
	var xi := _eleven()
	for i in mini(xi.size(), 11):
		_player(_rect("on%d" % i), xi[i], "on%d" % i, i)
	var bench := flow.bench(side)
	if bench.is_empty() or not flow.substitutions:
		ModernStyle.text(self, Rect2(a.end.x + 20 * u, a.position.y, a.size.x, 30 * u), "Nobody left on the bench" if flow.substitutions else "Substitutions are off in Options", 17 * u, ModernStyle.DIM, 0)
	for i in (bench.size() if flow.substitutions else 0):
		_player(_rect("in%d" % i), bench[i], "in%d" % i, -1)
	_draw_shape(_shape_at, _look if _look >= 0 else int(tactics[side]))
	var r := _rect("tactic")
	var lit := _at == "tactic"
	ModernStyle.box(self, r, ModernStyle.BUTTON_HOVER if lit else ModernStyle.BUTTON, 10 * u, ModernStyle.ACCENT if lit else Color(0, 0, 0, 0), 1.5 * u if lit else 0.0)
	ModernStyle.text(self, Rect2(r.position.x + 20 * u, r.position.y, 120 * u, r.size.y), "Tactic", 19 * u, ModernStyle.TEXT, 0)
	var list := TacticList.choices()
	var n := list.size()
	var w := (r.size.x - 150 * u) / n
	for i in n:
		var c := Rect2(r.position.x + 140 * u + i * w, r.position.y + 7 * u, w - 8 * u, r.size.y - 14 * u)
		var on: bool = int(list[i]) == int(tactics[side])
		ModernStyle.box(self, c, ModernStyle.ACCENT if on else Color(1, 1, 1, 0.05), 7 * u, ModernStyle.ACCENT if int(list[i]) == _look else Color(0, 0, 0, 0), 1.5 * u if int(list[i]) == _look else 0.0)
		ModernStyle.text(self, c, TacticList.short_name(int(list[i])), (17 if n < 6 else 16) * u, ModernStyle.DARK_TEXT if on else ModernStyle.TEXT, 1)
	ModernStyle.button(self, _rect("edit"), "MOVE PLAYERS", u, _at == "edit")
	if sides.size() > 1:
		ModernStyle.button(self, _rect("side"), "PLAYER %d'S TEAM" % (2 - side), u, _at == "side")


## The tactic as a picture (owner, 22 Dec: "you don't see a view of what the new tactics might look like"): each man's number where
## he plays with the ball in the middle and his side attacking, up the page, and a line to where he drops to when they have it.
const ATTACKING := 6           # TacticFile points: the ball in the middle, over halfway, nobody on it
const DEFENDING := 12 + 5      # the ball in the middle, in his own half, theirs
func _draw_shape(r: Rect2, ti: int) -> void:
	var u := _u
	ModernStyle.text(self, Rect2(r.position.x - 10 * u, r.position.y - 30 * u, r.size.x + 20 * u, 24 * u), TacticList.name_of(ti), 15 * u, ModernStyle.ACCENT, 1)
	_pitch(r)
	_lines(r)
	var at := func(p: Vector2) -> Vector2: return r.position + p / Vector2(TacticFile.PITCH) * r.size
	var roles := TacticList.roles(ti)
	var xi := _eleven()
	var seats := _seats(ti)   # not each man's own slot: the picture showed a midfielder in defence who wasn't there (29 Dec)
	var t := OriginalAssets.side_team(side)
	for pass_no in 2:   # the lines under all the numbers
		for slot in mini(xi.size(), roles.size() + 1):
			if flow.sent_off(side).has(slot):
				continue
			var spot: Vector2 = at.call(Vector2(456, 1345) if slot == 0 else roles[seats[slot - 1]][ATTACKING])
			if pass_no == 0:
				if slot > 0:
					var back: Vector2 = at.call(roles[seats[slot - 1]][DEFENDING])
					draw_line(spot, back, Color(1, 1, 1, 0.45), 1.5 * u, true)
					draw_circle(back, 3.5 * u, Color(1, 1, 1, 0.6))
				continue
			draw_circle(spot, 11 * u, Color(0, 0, 0, 0.55))
			draw_circle(spot, 10 * u, ModernStyle.ACCENT if slot == _off or _at == "on%d" % slot else Color.WHITE)
			ModernStyle.text(self, Rect2(spot - Vector2(10, 10) * u, Vector2(20, 20) * u), str(BestLineup.number(xi[slot], t) if t else xi[slot].shirt), 13 * u, Color(0.05, 0.1, 0.07), 1)
	ModernStyle.text(self, Rect2(r.position.x - 10 * u, r.end.y + 3 * u, r.size.x + 20 * u, 18 * u), "Line: where he goes without the ball", 12 * u, ModernStyle.DIM, 1)


## The tactic at a point on the tactic bar, or -1.
func _tactic_at(p: Vector2) -> int:
	var r := _rect("tactic")
	var list := TacticList.choices()
	if not r.has_point(p):
		return -1
	var i := int(floorf((p.x - r.position.x - 140 * _u) / ((r.size.x - 150 * _u) / list.size())))
	return int(list[i]) if i >= 0 and i < list.size() else -1


func _player(r: Rect2, p, id: String, slot: int) -> void:
	var u := _u
	var lit := _at == id
	var chosen := slot >= 0 and slot == _off
	ModernStyle.box(self, r, Color(ModernStyle.ACCENT, 0.3) if chosen else (ModernStyle.ROW_HOVER if lit else ModernStyle.ROW), 6 * u, ModernStyle.ACCENT if lit or chosen else Color(0, 0, 0, 0), 1.5 * u if lit or chosen else 0.0)
	var t := OriginalAssets.side_team(side)
	var off := slot >= 0 and flow.sent_off(side).has(slot)
	var ink := ModernStyle.DIM if off or slot == 0 else ModernStyle.TEXT
	ModernStyle.text(self, Rect2(r.position.x + 8 * u, r.position.y, 34 * u, r.size.y), str(BestLineup.number(p, t) if t else p.shirt), 17 * u, ModernStyle.ACCENT, 2)
	var hh := minf(r.size.y * 0.9, 30 * u)
	var head := PlayerFaces.head(p, PlayerFaces.keeper_shirt(side) if int(p.position) == 0 else PlayerFaces.side_shirt(side), t.name if t else "", side)
	if head:
		draw_texture_rect(head, Rect2(r.position.x + 50 * u, r.get_center().y - hh / 2.0, hh * 16.0 / 13.0, hh), false)
	ModernStyle.text(self, Rect2(r.position.x + 96 * u, r.position.y, 24 * u, r.size.y), ["G", "D", "M", "F"][clampi(int(p.position), 0, 3)], 16 * u, ModernStyle.DIM, 0)
	ModernStyle.text(self, Rect2(r.position.x + 122 * u, r.position.y, r.size.x - 300 * u, r.size.y), String(p.name).to_upper() + Captains.mark(p, t), 18 * u, ink, 0)
	ModernStyle.text(self, Rect2(r.end.x - 176 * u, r.position.y, 40 * u, r.size.y), str(PlayerRating.of(p)), 17 * u, ModernStyle.ACCENT, 1)
	if slot < 0:
		return
	var c: Dictionary = flow.condition(side, slot)
	if off or c.injured:
		ModernStyle.text(self, Rect2(r.end.x - 132 * u, r.position.y, 72 * u, r.size.y), "SENT OFF" if off else "INJURED", 12 * u, Color(1.0, 0.45, 0.4), 1)
	else:
		# Full at his best pace, empty at 0.6 of it, the lowest he can fall to (as the marks on the pitch).
		var e := clampf((float(c.energy) - 0.6) / 0.4, 0.0, 1.0)
		var bar := Rect2(r.end.x - 126 * u, r.get_center().y - 4 * u, 62 * u, 8 * u)
		ModernStyle.box(self, bar, Color(1, 1, 1, 0.12), 4 * u)
		ModernStyle.box(self, Rect2(bar.position, Vector2(maxf(bar.size.x * e, 4 * u), bar.size.y)), Color(0.9, 0.2, 0.1).lerp(Color(0.95, 0.85, 0.15), minf(e * 2.0, 1.0)).lerp(Color(0.25, 0.8, 0.35), maxf(e * 2.0 - 1.0, 0.0)), 4 * u)
	var v: float = _ratings.get("%d|%s" % [side, String(p.name).to_upper()], 0.0)
	if v > 0.0:
		ModernStyle.text(self, Rect2(r.end.x - 52 * u, r.position.y, 44 * u, r.size.y), "%.1f" % v, 17 * u, Color(0.5, 1.0, 0.5) if v >= 7.5 else (Color(1.0, 0.5, 0.45) if v < 5.5 else ModernStyle.TEXT), 1)


func _draw_maps() -> void:
	var u := _u
	var high := size.y - 260 * u
	var wide := high * 912.0 / 1392.0
	for s in 2:
		var r := Rect2(size.x / 2.0 + (-wide - 120 * u if s == OriginalAssets.first_side() else 120 * u), 142 * u, wide, high)
		var t := OriginalAssets.side_team(s)
		ModernStyle.text(self, Rect2(r.position.x - 60 * u, r.position.y - 32 * u, r.size.x + 120 * u, 26 * u), (AlteredClubs.team_name(t) if t else flow.names[s]).to_upper(), 20 * u, ModernStyle.TEXT, 1)
		_pitch(r)
		if _maps[s]:
			draw_texture_rect(_maps[s], r, false)
		_lines(r)
		var th: Array = flow.heat.thirds(s)
		var words := ["OWN THIRD", "MIDDLE", "ATTACK"]
		for k in 3:
			var c := Rect2(r.position.x + r.size.x * (-0.1 + 0.4 * k), r.end.y + 4 * u, r.size.x * 0.4, 20 * u)
			ModernStyle.text(self, c, "%s %d%%" % [words[k], roundi(float(th[k]) * 100.0)], 13 * u, ModernStyle.DIM, 1)
	var key := Rect2(size.x / 2.0 - 7 * u, 190 * u, 14 * u, high - 100 * u)
	var map = flow.heat
	for i in 40:
		draw_rect(Rect2(key.position.x, key.end.y - key.size.y * (i + 1) / 40.0, key.size.x, key.size.y / 40.0 + 0.5), Color(map.colour(float(i) / 39.0), 1.0))
	ModernStyle.text(self, Rect2(key.position.x - 50 * u, key.position.y - 24 * u, 114 * u, 20 * u), "MOST", 13 * u, ModernStyle.DIM, 1)
	ModernStyle.text(self, Rect2(key.position.x - 50 * u, key.end.y + 4 * u, 114 * u, 20 * u), "LEAST", 13 * u, ModernStyle.DIM, 1)


func _pitch(r: Rect2) -> void:
	for i in 12:
		draw_rect(Rect2(r.position.x, r.position.y + r.size.y * i / 12.0, r.size.x, r.size.y / 12.0 + 0.5), Color8(0x1f, 0x5a, 0x2c) if i % 2 else Color8(0x24, 0x66, 0x32))


func _lines(r: Rect2) -> void:
	var c := Color(1, 1, 1, 0.75)
	var w := 1.5 * _u
	draw_rect(r, c, false, w)
	draw_line(Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y), c, w)
	draw_arc(r.get_center(), r.size.x * 0.14, 0.0, TAU, 40, c, w)
	for end in [0, 1]:
		for box in [[0.6, 0.155], [0.27, 0.055]]:
			var b := Vector2(r.size.x * box[0], r.size.y * box[1])
			draw_rect(Rect2(Vector2(r.get_center().x - b.x / 2.0, r.position.y if end == 0 else r.end.y - b.y), b), c, false, w)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var look := _tactic_at(event.position)
		if look != _look:
			_look = look
			queue_redraw()
		for a in _areas:
			if (a[0] as Rect2).has_point(event.position) and _at != a[1]:
				_at = a[1]
				queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for a in _areas:
			if (a[0] as Rect2).has_point(event.position):
				_at = a[1]
				if a[1] == "tactic":
					if _tactic_at(event.position) >= 0:
						_tactic(_tactic_at(event.position))
				else:
					press(a[1])
				accept_event()
				return


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _age < 0.25:
		return
	if event is InputEventMouse:
		return
	var used := true
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if _off >= 0:
			_off = -1
			_said = ""
		else:
			done.emit()
	elif event.is_action_pressed("ui_accept") and not event.is_echo() or event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_K:
		press(_at)
	elif event.is_action_pressed("ui_left", true):
		move(Vector2(-1, 0))
	elif event.is_action_pressed("ui_right", true):
		move(Vector2(1, 0))
	elif event.is_action_pressed("ui_up"):
		move(Vector2(0, -1))
	elif event.is_action_pressed("ui_down"):
		move(Vector2(0, 1))
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()
		queue_redraw()


## The nearest button that way; on the tactic, left and right change it.
func move(way: Vector2) -> void:
	_lay_out()
	if _at == "tactic" and way.x != 0.0:
		_tactic(TacticList.next(int(tactics[side]), int(way.x)))
		return
	var from := _rect(_at).get_center()
	var best := INF
	var to := _at
	for a in _areas:
		var d: Vector2 = (a[0] as Rect2).get_center() - from
		var along := d.dot(way)
		if a[1] == _at or along < 4.0:
			continue
		var score := along + absf(d.dot(Vector2(way.y, way.x))) * (3.0 if way.x != 0.0 else 0.6)
		if score < best:
			best = score
			to = a[1]
	_at = to


func press(id: String) -> void:
	queue_redraw()
	if id == "done":
		done.emit()
	elif id == "edit":
		var page := TacticEditor.new()   # the player's own tactics (23 Dec)
		page.from = int(tactics[side])
		page.team = OriginalAssets.side_team(side)
		var by_role := _eleven().duplicate()   # the editor lists the tactic's roles in order
		var seats := _seats(page.from)
		for slot in range(1, mini(by_role.size(), 11)):
			by_role[int(seats[slot - 1]) + 1] = _eleven()[slot]
		page.eleven = by_role
		visible = false
		get_parent().add_child(page)
		page.closed.connect(func(ti: int):
			page.queue_free()
			visible = true
			_age = 0.0
			grab_focus()
			if ti >= 0:
				_tactic(ti))
	elif id == "side":
		side = 1 - side
		_off = -1
		_said = ""
	elif id == "tactic":
		_tactic(TacticList.next(int(tactics[side]), 1))
	elif id.begins_with("on"):
		var slot := int(id.substr(2))
		if slot == 0:
			_said = "The goalkeeper stays where he is"
		elif _off == slot:
			_off = -1
			_said = ""
		elif _off >= 0:
			if flow.swap_places(model, side, _off, slot, int(tactics[side])):
				_said = "%s and %s have swapped places" % [String(_eleven()[_off].name).capitalize(), String(_eleven()[slot].name).capitalize()]
			_off = -1
		elif flow.sent_off(side).has(slot):
			_said = "He has been sent off"
		else:
			_off = slot
			_said = ""
	elif id.begins_with("in"):
		var bench := flow.bench(side)
		var i := int(id.substr(2))
		if _off < 0:
			_said = "Choose who goes off first"
		elif not _can_go(_off):
			_said = "No substitutions left" if flow.subs_left(side) == 0 else "He can't come on"
		elif i < bench.size():
			var off_name := String(flow.on_pitch[side][_off].name)
			var on_name := String(bench[i].name)
			if flow.substitute(model, side, _off, bench[i]):
				_said = "%s comes on for %s" % [on_name.capitalize(), off_name.capitalize()]
				_at = "on%d" % _off
			_off = -1


func _tactic(i: int) -> void:
	tactics[side] = i
	_look = -1
	if set_tactic.is_valid():
		set_tactic.call(side, i)
	_said = "Tactic: " + TacticList.name_of(i) + (": " + TacticList.says(i).to_lower() if TacticList.says(i) != "" else "")
	queue_redraw()
