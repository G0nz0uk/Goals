extends "res://scripts/ui/amiga/squad_screen.gd"
## PICK/VIEW TEAMS in the modern style, laid out for a wide window. Everything it does is the
## original-style screen's (amiga/squad_screen.gd, which this extends): the squad in shirt
## order with the formation and the tactic, PICK PLAYERS (two clicks swap two players' shirts
## and roles), PLAYER STATISTICS (click a name on the squad, right-click or the pad's Y on PICK
## PLAYERS). Only the drawing and the hit areas are new; keys and the pad move a highlight.

const SKILL_NAMES := ["Pace", "Stamina", "Aggression", "Resilience", "Keeping", "Tackling", "Passing", "Shooting"]

var _rects := {}
var _order: Array = []
var _u := 1.0


func _ready() -> void:
	super._ready()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(_event: InputEvent) -> void:
	pass  # no ball pointer


func _process(_delta: float) -> void:
	queue_redraw()   # the stars of players rated 90 and over turn and glint


## v2 (owner, 8 Dec): a player's head (PlayerFaces) at the left of `r`, then his name, then his
## rating star when he is rated 85 or over. Returns nothing; the name is shrunk to fit as before.
func _named(r: Rect2, p: TeamFile.Player, px: float, colour: Color) -> void:
	var u := _u
	var hh := minf(r.size.y * 0.9, 34 * u)
	var hw := hh * 16.0 / 13.0
	var tex := PlayerFaces.head(p, PlayerFaces.keeper_shirt(side) if p.position == 0 else _shirt, team.name if team else "")
	if tex:
		draw_texture_rect(tex, Rect2(r.position.x, r.get_center().y - hh / 2.0, hw, hh), false)
	var nx := r.position.x + hw + 8 * u
	var overall := PlayerRating.of(p)
	var star := PlayerFaces.star_colour(overall).a > 0.0
	var room := r.end.x - nx - (px * 1.3 if star else 0.0)
	var name := p.name.to_upper() + Captains.mark(p, team)
	ModernStyle.text(self, Rect2(nx, r.position.y, room, r.size.y), name, px, colour, 0)
	if star:
		var f := ModernStyle.font()
		var size := int(px)
		while f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room and size > 8:
			size -= 1
		var w := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		PlayerFaces.star(self, Vector2(nx + minf(w, room) + px * 0.8, r.get_center().y), px * 0.45, overall, Time.get_ticks_msec() / 1000.0)


var _shirt_team: TeamFile.Team = null
var _shirt_cached := Color.WHITE
var _shirt: Color:
	get:
		if _shirt_team != team:
			_shirt_team = team
			_shirt_cached = PlayerFaces.shirt_of(team)
		return _shirt_cached


func to_amiga(p: Vector2) -> Vector2:
	return p


func _layout() -> void:
	k = 1.0
	origin = Vector2.ZERO


func _areas() -> Array:
	_lay_out()
	var out := []
	for id in _order:
		out.append([_rects[id], id])
	return out


func _lay_out() -> void:
	_u = ModernStyle.unit(size)
	var u := _u
	_rects = {}
	_order = []
	var m := 40 * u
	var top := 118 * u
	var bottom := size.y - 40 * u
	match view:
		View.SQUAD:
			var lw := minf(size.x * 0.52, 680 * u)
			var left := Rect2(m, top, lw, bottom - top)
			_rects.list = left
			var rh := (left.size.y - 56 * u) / SQ_ROWS
			for i in mini(_squad.size(), SQ_ROWS):
				var id := "sq%d" % (i + _sq_top)
				_rects[id] = Rect2(left.position.x + 12 * u, left.position.y + 44 * u + i * rh, left.size.x - (24 if _squad.size() <= SQ_ROWS else 36) * u, rh - 3 * u)
				_order.append(id)
			var right := Rect2(left.end.x + 30 * u, top, size.x - m - left.end.x - 30 * u, bottom - top)
			_rects.side = right
			var pw := minf(right.size.x - 120 * u, 260 * u)
			var ph := minf(right.size.y - 306 * u, pw * 1.3)
			_rects.pitch = Rect2(right.get_center().x - pw / 2.0, right.position.y + 100 * u, pw, ph)
			var ty: float = (_rects.pitch as Rect2).end.y + 16 * u
			var aw := 40 * u
			_rects.tactic_l = Rect2(_rects.pitch.position.x - aw - 10 * u, ty, aw, aw)
			_rects.tactic_r = Rect2(_rects.pitch.end.x + 10 * u, ty, aw, aw)
			_rects.tactic = Rect2(_rects.pitch.position.x, ty, pw, aw)
			_rects.edit_tactic = Rect2(_rects.pitch.position.x, ty + aw + 8 * u, pw, 38 * u)
			var bw := (right.size.x - 60 * u) / 2.0
			_rects.pick = Rect2(right.position.x + 20 * u, right.end.y - 72 * u, bw, 52 * u)
			_rects.ok = Rect2(right.end.x - 20 * u - bw, right.end.y - 72 * u, bw, 52 * u)
			_order.append_array(["tactic_l", "tactic_r", "edit_tactic", "pick", "ok"])
		View.PICK:
			var area := Rect2(m, top, size.x - 2 * m, bottom - top - 80 * u)
			_rects.area = area
			var cw := (area.size.x - 40 * u) / 2.0
			var rh := (area.size.y - 52 * u) / _pick_rows()
			for i in _picks.size() if team else 0:
				var id := "pk%d" % i
				var at := _pick_row(i)
				_rects[id] = Rect2(area.position.x + 12 * u + at[0] * (cw + 16 * u), area.position.y + 42 * u + at[1] * rh, cw - 8 * u, rh - 3 * u)
				_order.append(id)
			_rects.pk_ok = Rect2(size.x - m - 220 * u, bottom - 60 * u, 220 * u, 52 * u)
			_rects.chosen = Rect2(m, bottom - 60 * u, size.x - 2 * m - 240 * u, 52 * u)
			_order.append("pk_ok")
		View.STATS:
			var cw := minf(size.x - 2 * m, 760 * u)
			_rects.card = Rect2(size.x / 2.0 - cw / 2.0, top, cw, bottom - top - 80 * u)
			var swap := _stats_from == View.SQUAD and _stats_player != null
			_rects.done = Rect2(size.x / 2.0 + (10 if swap else -120) * u, bottom - 60 * u, 240 * u, 52 * u)
			if swap:
				_rects.swap = Rect2(size.x / 2.0 - 250 * u, bottom - 60 * u, 240 * u, 52 * u)
				_order.append("swap")
			_order.append("done")


## v2 (owner, 21 Dec: "when picking your team it's not easy to see who are the starting 11 and who are included as the
## subs"): PICK PLAYERS has the starting eleven on the left, in the order they line up, with those on the bench
## (MatchFlow.BENCH) under them (22 Dec, the owner: "put the subs under the starting 11"), and on the right the rest; swapped players change places. [starters, bench, the rest] sizes.
var _parts := [0, 0, 0]


func _refresh() -> void:
	super._refresh()
	if team == null:
		return
	var by_shirt := _squad.filter(func(p): return p.shirt <= 11)
	var bench := _squad.filter(func(p): return p.shirt > 11)
	bench.sort_custom(func(a, b): return a.shirt < b.shirt)
	var on := bench.slice(0, MatchFlow.BENCH)
	var rest := _picks.filter(func(p): return not by_shirt.has(p) and not on.has(p))
	_picks = by_shirt + on + rest
	_parts = [by_shirt.size(), on.size(), rest.size()]


## A pick's row on its side of the page, headings counted: [column, row].
func _pick_row(i: int) -> Array:
	if i < _parts[0]:
		return [0, i + 1]
	if i < _parts[0] + _parts[1]:
		return [0, i + 2]
	return [1, i - _parts[0] - _parts[1] + 1]


func _pick_rows() -> int:
	return maxi(maxi(_parts[0] + _parts[1] + 2, _parts[2] + 1), 14)


## Left and right on PICK PLAYERS: to the row alongside.
func _move(action: String) -> void:
	if view != View.PICK or not _hover.begins_with("pk") or _hover == "pk_ok" or not action in ["ui_left", "ui_right"]:
		super._move(action)
		return
	_lay_out()
	var from: Rect2 = _rects.get(_hover, Rect2())
	var best := ""
	for id in _order:
		if String(id) == "pk_ok" or is_equal_approx((_rects[id] as Rect2).position.x, from.position.x):
			continue
		if best == "" or absf((_rects[id] as Rect2).position.y - from.position.y) < absf((_rects[best] as Rect2).position.y - from.position.y):
			best = id
	if best != "":
		_hover = best
	queue_redraw()


func _on(id: String) -> bool:
	return _hover == id


func _draw() -> void:
	_lay_out()
	if backdrop.a >= 1.0:
		ModernStyle.page(self, size)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), backdrop)
	var u := _u
	var m := 40 * u
	var title: String = {View.SQUAD: "Team and Tactics" if own != null else "Pick/View Teams", View.PICK: "Pick Players", View.STATS: "Player Statistics"}[view]
	var sub: String = {View.SQUAD: (TacticList.name_of(team.default_tactic) + ": " + TacticList.says(team.default_tactic).to_lower()) if team and TacticList.says(team.default_tactic) != "" else ("%s: kept for every match of your career" if own != null else "%s: the squad, the formation and the tactic for this match") % (AlteredClubs.team_name(team) if team else side_name),
		View.PICK: "Choose a player, then another to swap their places (right-click: his statistics)",
		View.STATS: "Skills from 0 to 200"}[view]
	ModernStyle.text(self, Rect2(m, 30 * u, size.x - 2 * m, 46 * u), title, 36 * u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, Rect2(m, 74 * u, size.x - 2 * m, 24 * u), sub, 18 * u, ModernStyle.DIM, 0)
	draw_rect(Rect2(m, 102 * u, 64 * u, 3 * u), ModernStyle.ACCENT)
	if team and view != View.STATS:   # v2 (owner, 8 Dec): the team's overall in a badge
		PlayerFaces.team_badge(self, Vector2(size.x - m - 40 * u, 64 * u), 80 * u, PlayerRating.team_overall(team))
	match view:
		View.SQUAD: _draw_squad_modern()
		View.PICK: _draw_pick_modern()
		View.STATS: _draw_stats_modern()


func _draw_squad_modern() -> void:
	var u := _u
	var left: Rect2 = _rects.list
	ModernStyle.box(self, left, ModernStyle.CARD, 14 * u, ModernStyle.CARD_EDGE, 1.0)
	var hy := left.position.y + 12 * u
	var x0 := left.position.x + 12 * u
	var more := _squad.size() > SQ_ROWS
	var w := left.size.x - (36 if more else 24) * u
	if more:
		var track := Rect2(left.end.x - 16 * u, left.position.y + 44 * u, 6 * u, left.size.y - 60 * u)
		ModernStyle.box(self, track, Color(1, 1, 1, 0.08), 3 * u)
		ModernStyle.box(self, Rect2(track.position + Vector2(0, track.size.y * _sq_top / _squad.size()), Vector2(track.size.x, track.size.y * SQ_ROWS / _squad.size())), Color(1, 1, 1, 0.4), 3 * u)
	ModernStyle.text(self, Rect2(x0, hy, 50 * u, 24 * u), "No.", 15 * u, ModernStyle.DIM, 1)
	# Each player's flag before his name when his country is known (Nations; owner, 7 Dec).
	var flags := _squad.any(func(q): return Nations.name_of(q) != "")
	var nx := (96 if flags else 64) * u
	ModernStyle.text(self, Rect2(x0 + nx, hy, w - 200 * u, 24 * u), "Player", 15 * u, ModernStyle.DIM, 0)
	ModernStyle.text(self, Rect2(x0 + w - 130 * u, hy, 60 * u, 24 * u), "Pos", 15 * u, ModernStyle.DIM, 1)
	ModernStyle.text(self, Rect2(x0 + w - 66 * u, hy, 60 * u, 24 * u), "Ovr", 15 * u, ModernStyle.DIM, 1)
	for i in range(_sq_top, mini(_squad.size(), _sq_top + SQ_ROWS)):
		var id := "sq%d" % i
		var r: Rect2 = _rects[id]
		var p: TeamFile.Player = _squad[i]
		var bench := p.shirt > 11
		if i == 11 + MatchFlow.BENCH:   # and the reserves
			draw_rect(Rect2(r.position.x, r.position.y - 3 * u, r.size.x, 2 * u), ModernStyle.DIM)
		if i == 11:   # the bench starts here
			draw_rect(Rect2(r.position.x, r.position.y - 3 * u, r.size.x, 2 * u), ModernStyle.ZONES.playoff)
		if _on(id):
			ModernStyle.box(self, r, ModernStyle.ROW_HOVER, 6 * u, ModernStyle.ACCENT, 1.5 * u)
		elif i % 2 == 0:
			ModernStyle.box(self, r, ModernStyle.ROW, 6 * u)
		if i < 11 + MatchFlow.BENCH:
			draw_rect(Rect2(r.position.x, r.position.y + 3 * u, 5 * u, r.size.y - 6 * u), ModernStyle.ZONES.playoff if bench else ModernStyle.ZONES.up)
		var colour := ModernStyle.DIM if bench else ModernStyle.TEXT
		var px := r.size.y * 0.62
		ModernStyle.text(self, Rect2(r.position.x, r.position.y, 50 * u, r.size.y), str(BestLineup.number(p, team)) if not bench else ("SUB" if i < 11 + MatchFlow.BENCH else "RES"), px if not bench else px * 0.75, ModernStyle.ACCENT if i < 11 + MatchFlow.BENCH else ModernStyle.DIM, 1)
		if flags:
			var fh := minf(r.size.y * 0.5, 16 * u)
			Nations.draw_flag(self, Rect2(r.position.x + 60 * u, r.get_center().y - fh / 2.0, fh * 1.5, fh), Nations.name_of(p))
		_named(Rect2(r.position.x + nx, r.position.y, r.size.x - 200 * u - (nx - 64 * u), r.size.y), p, px, colour)
		ModernStyle.text(self, Rect2(r.end.x - 130 * u, r.position.y, 60 * u, r.size.y), _pos_letter(p), px * 0.9, ModernStyle.DIM, 1)
		ModernStyle.text(self, Rect2(r.end.x - 66 * u, r.position.y, 60 * u, r.size.y), str(PlayerRating.of(p)), px * 0.9, colour, 1)
	# The side: kit, name, formation, tactic, buttons.
	var right: Rect2 = _rects.side
	ModernStyle.box(self, right, ModernStyle.CARD, 14 * u, ModernStyle.CARD_EDGE, 1.0)
	var kit_size := 56 * u
	if _kit:
		draw_texture_rect(_kit, Rect2(right.position.x + 20 * u, right.position.y + 20 * u, kit_size, kit_size), false)
	var tx := right.position.x + 20 * u + kit_size + 14 * u
	ModernStyle.text(self, Rect2(tx, right.position.y + 20 * u, right.end.x - tx - 20 * u, 30 * u), AlteredClubs.team_name(team) if team else "", 24 * u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, Rect2(tx, right.position.y + 50 * u, right.end.x - tx - 20 * u, 22 * u), side_name, 15 * u, ModernStyle.DIM, 0)
	_draw_pitch_modern(_rects.pitch)
	for a in [["tactic_l", -1], ["tactic_r", 1]]:
		var ar: Rect2 = _rects[a[0]]
		ModernStyle.box(self, ar, ModernStyle.BUTTON_HOVER if _on(a[0]) else ModernStyle.BUTTON, ar.size.x / 2.0,
			ModernStyle.ACCENT if _on(a[0]) else Color(0, 0, 0, 0), 1.5 * u if _on(a[0]) else 0.0)
		ModernStyle._triangle(self, ar.get_center(), 7 * u, a[1], ModernStyle.TEXT)
	ModernStyle.text(self, _rects.tactic, TacticList.name_of(team.default_tactic) if team else "?", 24 * u, ModernStyle.TEXT, 1)
	ModernStyle.button(self, _rects.edit_tactic, "MOVE PLAYERS", u, _on("edit_tactic"))
	var words := [_t("SquadOptions", 25, "PICK PLAYERS"), _t("SquadOptions", 11, "OK")]
	var px := ModernStyle.same([[words[0], _rects.pick.size.x], [words[1], _rects.ok.size.x]], u)
	ModernStyle.button(self, _rects.pick, words[0], u, _on("pick"), false, px)
	ModernStyle.button(self, _rects.ok, words[1], u, _on("ok"), true, px)


func _draw_pitch_modern(pr: Rect2) -> void:
	var u := _u
	ModernStyle.box(self, pr, Color(0.16, 0.45, 0.22), 8 * u)
	var line := Color(1, 1, 1, 0.35)
	var lw := 2 * u
	draw_rect(pr.grow(-8 * u), line, false, lw)
	draw_line(Vector2(pr.position.x + 8 * u, pr.get_center().y), Vector2(pr.end.x - 8 * u, pr.get_center().y), line, lw)
	draw_arc(pr.get_center(), pr.size.x * 0.14, 0, TAU, 32, line, lw)
	var box_w := pr.size.x * 0.5
	draw_rect(Rect2(pr.get_center().x - box_w / 2.0, pr.end.y - 8 * u - pr.size.y * 0.14, box_w, pr.size.y * 0.14), line, false, lw)
	draw_rect(Rect2(pr.get_center().x - box_w / 2.0, pr.position.y + 8 * u, box_w, pr.size.y * 0.14), line, false, lw)
	if team == null:
		return
	for p in team.lineup():
		var spot: Vector2
		if p.shirt >= 2 and p.shirt - 2 < _formation.size():
			var f: Vector2 = _spot(p.shirt - 2)
			spot = pr.position + Vector2(f.x / TacticFile.PITCH.x * pr.size.x, f.y / TacticFile.PITCH.y * pr.size.y)
		elif p.shirt == 1:
			spot = Vector2(pr.get_center().x, pr.end.y - 18 * u)
		else:
			continue
		draw_circle(spot, 14 * u, ModernStyle.ACCENT if p.shirt != 1 else Color(0.9, 0.9, 0.9))
		ModernStyle.text(self, Rect2(spot.x - 14 * u, spot.y - 14 * u, 28 * u, 28 * u), str(BestLineup.number(p, team)), 14 * u, ModernStyle.DARK_TEXT, 1)
	if ModernStyle.animated():
		var bf := _spot(-1)
		var bp := pr.position + Vector2(bf.x / TacticFile.PITCH.x * pr.size.x, bf.y / TacticFile.PITCH.y * pr.size.y)
		draw_circle(bp, 6 * u, Color.WHITE)
		draw_arc(bp, 6 * u, 0, TAU, 16, Color(0, 0, 0, 0.6), 1.5 * u)


func _draw_pick_modern() -> void:
	var u := _u
	var area: Rect2 = _rects.area
	ModernStyle.box(self, area, ModernStyle.CARD, 14 * u, ModernStyle.CARD_EDGE, 1.0)
	var cw := (area.size.x - 40 * u) / 2.0
	for col in 2:
		var x := area.position.x + 12 * u + col * (cw + 16 * u)
		ModernStyle.text(self, Rect2(x + 12 * u, area.position.y + 10 * u, cw - 200 * u, 24 * u), "Player", 15 * u, ModernStyle.DIM, 0)
		ModernStyle.text(self, Rect2(x + cw - 220 * u, area.position.y + 10 * u, 60 * u, 24 * u), "Ovr", 15 * u, ModernStyle.DIM, 1)
		ModernStyle.text(self, Rect2(x + cw - 150 * u, area.position.y + 10 * u, 60 * u, 24 * u), "Pos", 15 * u, ModernStyle.DIM, 1)
		ModernStyle.text(self, Rect2(x + cw - 80 * u, area.position.y + 10 * u, 60 * u, 24 * u), "Shirt", 15 * u, ModernStyle.DIM, 1)
	var rh := (area.size.y - 52 * u) / _pick_rows()
	for h in [["STARTING ELEVEN", 0, 0, ModernStyle.ZONES.up], ["SUBSTITUTES: ON THE BENCH", 0, _parts[0] + 1, ModernStyle.ZONES.playoff]] + ([["NOT IN THE SQUAD", 1, 0, ModernStyle.DIM]] if _parts[2] > 0 else []):
		var hr := Rect2(area.position.x + 12 * u + int(h[1]) * (cw + 16 * u), area.position.y + 42 * u + int(h[2]) * rh, cw - 8 * u, rh - 3 * u)
		ModernStyle.box(self, hr, Color(h[3], 0.28), 6 * u)
		ModernStyle.text(self, hr.grow_individual(-14 * u, 0, -14 * u, 0), String(h[0]), minf(rh * 0.55, 18 * u), ModernStyle.TEXT, 0)
	for i in _picks.size() if team else 0:
		var id := "pk%d" % i
		var r: Rect2 = _rects[id]
		var part := 0 if i < _parts[0] else (1 if i < _parts[0] + _parts[1] else 2)
		var p: TeamFile.Player = _picks[i]
		var chosen := p == _selected
		if chosen:
			ModernStyle.box(self, r, Color(ModernStyle.ACCENT, 0.3), 6 * u, ModernStyle.ACCENT, 2 * u)
		elif _on(id):
			ModernStyle.box(self, r, ModernStyle.ROW_HOVER, 6 * u, ModernStyle.ACCENT, 1.5 * u)
		elif i % 2 == 0:
			ModernStyle.box(self, r, ModernStyle.ROW, 6 * u)
		if part < 2:
			draw_rect(Rect2(r.position.x, r.position.y + 3 * u, 5 * u, r.size.y - 6 * u), ModernStyle.ZONES.up if part == 0 else ModernStyle.ZONES.playoff)
		var px := r.size.y * 0.6
		_named(Rect2(r.position.x + 12 * u, r.position.y, r.size.x - 240 * u, r.size.y), p, px, ModernStyle.TEXT if part < 2 else ModernStyle.DIM)
		ModernStyle.text(self, Rect2(r.end.x - 220 * u, r.position.y, 60 * u, r.size.y), str(PlayerRating.of(p)), px * 0.9, ModernStyle.TEXT, 1)   # overall (owner, 7 Dec)
		ModernStyle.text(self, Rect2(r.end.x - 150 * u, r.position.y, 60 * u, r.size.y), _pos_letter(p), px * 0.9, ModernStyle.DIM, 1)
		ModernStyle.text(self, Rect2(r.end.x - 80 * u, r.position.y, 60 * u, r.size.y), (str(BestLineup.number(p, team)) if part == 0 else ("SUB" if part == 1 else "-")), px * (1.0 if part != 1 else 0.8), ModernStyle.ACCENT if part < 2 else ModernStyle.DIM, 1)
		var out := _out()
		if out.has(p.name.to_upper()):   # a career match: suspended or injured, can't play
			ModernStyle.tag(self, Rect2(r.end.x - 330 * u, r.position.y + 4 * u, 104 * u, r.size.y - 8 * u), String(out[p.name.to_upper()]), u, Color8(0xc8, 0x3a, 0x3a))
	var c: Rect2 = _rects.chosen
	ModernStyle.box(self, c, Color(1, 1, 1, 0.05), 10 * u)
	ModernStyle.text(self, c.grow_individual(-16 * u, 0, -16 * u, 0),
		("Swap %s with ..." % _selected.name.to_upper()) if _selected else (refused.capitalize() + ": he can't play" if refused != "" else "Green: they start. Gold: on the bench. Choose two players to swap them"), 17 * u,
		ModernStyle.ACCENT if _selected else (Color8(0xe0, 0x6f, 0x5f) if refused != "" else ModernStyle.DIM), 0)
	ModernStyle.button(self, _rects.pk_ok, _t("SquadOptions", 11, "OK"), u, _on("pk_ok"), true)


## The statistics card's name, with the rating star after it.
func _named_big(r: Rect2, p: TeamFile.Player) -> void:
	var name := p.name.to_upper() + Captains.mark(p, team)
	ModernStyle.text(self, r, name, 28 * _u, ModernStyle.TEXT, 0)
	var overall := PlayerRating.of(p)
	var w := minf(ModernStyle.font().get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(28 * _u)).x, r.size.x)
	PlayerFaces.star(self, Vector2(r.position.x + w + 20 * _u, r.get_center().y), 13 * _u, overall, Time.get_ticks_msec() / 1000.0)


func _draw_stats_modern() -> void:
	var u := _u
	var card: Rect2 = _rects.card
	ModernStyle.box(self, card, ModernStyle.CARD, 14 * u, ModernStyle.CARD_EDGE, 1.0)
	var p := _stats_player
	if p == null:
		return
	var x := card.position.x + 30 * u
	var w := card.size.x - 60 * u
	var y := card.position.y + 20 * u
	var nation := Nations.name_of(p)
	var name_x := x
	if nation != "":
		Nations.draw_flag(self, Rect2(x, y + 7 * u, 30 * u, 20 * u), nation)
		name_x += 42 * u
	var head := PlayerFaces.head(p, PlayerFaces.keeper_shirt(side) if p.position == 0 else _shirt, team.name if team else "")
	if head:
		draw_texture_rect(head, Rect2(card.end.x - 30 * u - 64 * u, card.position.y + 16 * u, 64 * u, 52 * u), false)
	_named_big(Rect2(name_x, y, w - (name_x - x) - 80 * u, 34 * u), p)
	var facts := ("%s   ·   " % Nations.nice(nation) if nation != "" else "") + "No. %s   ·   %s   ·   Overall %d   ·   Value %s   ·   Wage %s" % [str(BestLineup.number(p, team)) if p.shirt > 0 else "-",
		_t("SquadOptions", 21 + clampi(p.position, 0, 3), "?").capitalize(), PlayerRating.of(p), C26Market.money(PlayerRating.value_of(p)),
		C26Market.wage_text(PlayerRating.with_tier(PlayerRating.as_dict(p), team.name if team else ""))]
	ModernStyle.text(self, Rect2(x, y + 36 * u, w - 80 * u, 24 * u), facts, 17 * u, ModernStyle.DIM, 0)
	var rh := (card.size.y - 140 * u) / 8.0
	# v2 (owner, 6 Dec): each bar coloured from red (weak) to green (strong), and the player's two
	# best and two worst skills named underneath. An outfield player's keeping doesn't count.
	var keeper := p.position == 0
	var ranked := []
	for i in 8:
		var ry := y + 76 * u + i * rh
		var skill: int = ST_SKILLS[i]
		var value := (_pace(p) if skill == 0 else int(p.skills[skill])) if p.skills.size() == 8 else 0
		var skill_name := _t("EditPlayer", 5 + i, SKILL_NAMES[i]).capitalize()
		if keeper or i != 4:
			ranked.append([value, SKILL_NAMES[i]])
		var colour := ModernStyle.skill_colour(value) if keeper or i != 4 else ModernStyle.DIM
		ModernStyle.text(self, Rect2(x, ry, 180 * u, rh - 6 * u), skill_name, 18 * u, ModernStyle.TEXT if keeper or i != 4 else ModernStyle.DIM, 0)
		var bar := Rect2(x + 190 * u, ry + rh * 0.3, w - 270 * u, rh * 0.3)
		ModernStyle.box(self, bar, Color(1, 1, 1, 0.08), bar.size.y / 2.0)
		var f := clampf(float(value) / TeamFile.SKILL_MAX, 0.0, 1.0)
		if f > 0.0:
			ModernStyle.box(self, Rect2(bar.position, Vector2(maxf(bar.size.x * f, bar.size.y), bar.size.y)), colour, bar.size.y / 2.0)
		ModernStyle.text(self, Rect2(bar.end.x + 10 * u, ry, 60 * u, rh - 6 * u), str(value), 18 * u, colour, 2)
	ranked.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	if ranked.size() >= 4:
		var by := y + 76 * u + 8 * rh + 4 * u
		var half := w / 2.0
		# Strengths: the best two that are at least good (green); weaknesses: the worst two below that.
		var good := int(ModernStyle.SKILL_COLOURS[1][0])
		var best := ranked.slice(0, 2).filter(func(e): return int(e[0]) >= good).map(func(e): return e[1])
		var worst := ranked.slice(-2).filter(func(e): return int(e[0]) < good).map(func(e): return e[1])
		worst.reverse()
		ModernStyle.text(self, Rect2(x, by, half - 10 * u, 24 * u), ("Strengths: " + ", ".join(best)) if not best.is_empty() else "No real strengths",
			17 * u, ModernStyle.skill_colour(200), 0)
		ModernStyle.text(self, Rect2(x + half, by, half, 24 * u), ("Weaknesses: " + ", ".join(worst)) if not worst.is_empty() else "No real weaknesses",
			17 * u, ModernStyle.skill_colour(0) if not worst.is_empty() else ModernStyle.skill_colour(200), 2)
	if _rects.has("swap"):
		ModernStyle.button(self, _rects.swap, "SWAP HIM", u, _on("swap"))
	ModernStyle.button(self, _rects.done, _t("EditPlayer", 1, "DONE"), u, _on("done"), true)


func focus_rect() -> Rect2:
	return Rect2()
