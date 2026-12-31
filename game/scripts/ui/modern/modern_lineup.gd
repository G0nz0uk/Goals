extends "res://scripts/ui/amiga/lineup_screen.gd"
## A side's line-up on a pitch before kick-off (LineupScreen), in the modern style.


func _draw() -> void:
	if backdrop.a >= 1.0:
		ModernStyle.page(self, size)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), backdrop)
	var t: TeamFile.Team = _teams[side]
	if t == null:
		return
	var u := minf(size.x / 1280.0, size.y / 720.0)
	var o := (size - Vector2(1160, 676) * u) / 2.0
	var at := func(x: float, y: float, w: float, h: float) -> Rect2: return Rect2(o + Vector2(x, y) * u, Vector2(w, h) * u)
	var shirt: Color = _shirts[side]
	var band := shirt if shirt.get_luminance() < 0.75 else ModernStyle.CARD.lightened(0.12)
	band.a = 1.0
	var ink := Color.WHITE if band.get_luminance() < 0.5 else ModernStyle.DARK_TEXT
	ModernStyle.box(self, at.call(0, 0, 1160, 676), Color(ModernStyle.CARD, 0.97), 14 * u, ModernStyle.CARD_EDGE, 1.0 * u)
	ModernStyle.box(self, at.call(0, 0, 1160, 74), band, 14 * u)
	draw_rect(at.call(0, 74, 1160, 4), ModernStyle.ACCENT)
	if _kits[side]:
		draw_texture_rect(_kits[side], at.call(20, 11, 54, 52), false)
	ModernStyle.text(self, at.call(88, 8, 560, 58), AlteredClubs.team_name(t).to_upper(), 38 * u, ink, 0)
	ModernStyle.text(self, at.call(660, 12, 400, 28), match_name, 19 * u, ink, 2)
	ModernStyle.text(self, at.call(660, 38, 400, 26), _tactics[side], 17 * u, Color(ink, 0.8), 2)
	PlayerFaces.team_badge(self, at.call(1108, 38, 0, 0).position, 60 * u, PlayerRating.team_overall(t))
	var g: Rect2 = at.call(20, 94, 836, 566)
	_grass(g, u)
	for e in spots:
		_man(e, g, u, t)
	_beside(at, u, t)


func _grass(g: Rect2, u: float) -> void:
	for i in 9:
		draw_rect(Rect2(g.position.x, g.position.y + i * g.size.y / 9, g.size.x, g.size.y / 9 + 1), Color8(0x2f, 0x8c, 0x33) if i % 2 else Color8(0x29, 0x7e, 0x2d))
	var chalk := Color(1, 1, 1, 0.4)
	var c := g.get_center().x
	var top := g.position.y + 12 * u
	draw_polyline([Vector2(g.position.x + 12 * u, g.end.y), Vector2(g.position.x + 12 * u, top), Vector2(g.end.x - 12 * u, top), Vector2(g.end.x - 12 * u, g.end.y)], chalk, 2 * u)
	for b in [Vector2(210, 128), Vector2(100, 50)]:
		draw_rect(Rect2(c - b.x * u, top, b.x * 2 * u, b.y * u), chalk, false, 2 * u)
	draw_arc(Vector2(c, top + 88 * u), 76 * u, 0.56, PI - 0.56, 24, chalk, 2 * u)
	var half := g.end.y - 60 * u
	draw_line(Vector2(g.position.x + 12 * u, half), Vector2(g.end.x - 12 * u, half), chalk, 2 * u)
	draw_arc(Vector2(c, half), 76 * u, PI, TAU, 32, chalk, 2 * u)


func _man(e: Array, g: Rect2, u: float, t: TeamFile.Team) -> void:
	var p: TeamFile.Player = e[0]
	var feet := Vector2(g.position.x + e[1] * g.size.x, g.position.y + (80 + e[2] * 430) * u)
	var head := _head_of(p)
	if head:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		draw_texture_rect(head, Rect2(feet.x - 40 * u, feet.y - 65 * u, 80 * u, 65 * u), false)
	var leads := Captains.of(t) == p
	var text := "%d  %s%s" % [BestLineup.number(p, t), surname(p.name), Captains.mark(p, t)]
	var wide := clampf(ModernStyle.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * u)).x + 20 * u, 84 * u, 164 * u)
	var plate := Rect2(feet.x - wide / 2, feet.y, wide, 28 * u)
	plate.position.x = clampf(plate.position.x, g.position.x + 4 * u, g.end.x - wide - 4 * u)
	ModernStyle.box(self, plate, ModernStyle.ACCENT if leads else Color8(0x14, 0x1c, 0x2c), 5 * u, Color(1, 1, 1, 0.25), 1.0 * u)
	ModernStyle.text(self, plate.grow_individual(-8 * u, 0, -8 * u, 0), text, 18 * u, ModernStyle.DARK_TEXT if leads else Color.WHITE, 1)
	PlayerFaces.star(self, Vector2(feet.x + 38 * u, feet.y - 52 * u), 10 * u, PlayerRating.of(p), Time.get_ticks_msec() / 1000.0)


func _beside(at: Callable, u: float, t: TeamFile.Team) -> void:
	var x := 880.0
	var y := 96.0
	if t.manager.strip_edges() != "":
		ModernStyle.text(self, at.call(x, y, 260, 24), "Manager", 17 * u, ModernStyle.ACCENT, 0)
		var boss := manager_head()
		if boss:
			draw_texture_rect(boss, at.call(x, y + 28, 64, 52), false)
		ModernStyle.text(self, at.call(x + 76, y + 36, 184, 32), t.manager.to_upper(), 20 * u, ModernStyle.TEXT, 0)
		y += 98
	if not form.is_empty():
		ModernStyle.text(self, at.call(x, y, 260, 24), "Last results", 17 * u, ModernStyle.ACCENT, 0)
		for i in form.size():
			var b: Rect2 = at.call(x + i * 40, y + 28, 34, 32)
			ModernStyle.box(self, b, LETTERS[form[i]], 5 * u)
			ModernStyle.text(self, b, form[i], 18 * u, Color.WHITE, 1)
		y += 76
	ModernStyle.text(self, at.call(x, y, 260, 24), "Substitutes", 17 * u, ModernStyle.ACCENT, 0)
	y += 28
	var row := minf(32.0, (626.0 - y) / maxf(bench.size(), 1))
	for p in bench:
		ModernStyle.text(self, at.call(x, y, 34, row), str(BestLineup.number(p, t)), 17 * u, ModernStyle.DIM, 2)
		ModernStyle.text(self, at.call(x + 46, y, 214, row), surname(p.name), 18 * u, ModernStyle.TEXT, 0)
		draw_rect(at.call(x, y + row - 1, 260, 1), Color(1, 1, 1, 0.12))
		y += row
	ModernStyle.text(self, at.call(x, 634, 260, 26), "PRESS FIRE", 18 * u, ModernStyle.ACCENT, 1)
