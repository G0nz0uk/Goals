extends "res://scripts/ui/amiga/team_sheet_screen.gd"
## The team sheet before kick-off in the modern style: both starting elevens side by side as
## cards (kit, team, tactic; shirt number, name and position for each player), over the match
## as the original-style sheet is. Everything else is TeamSheetScreen's (fire goes on).

const POSITIONS := ["G", "D", "M", "F"]


func _draw() -> void:
	if backdrop.a >= 1.0:
		ModernStyle.page(self, size)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), backdrop)
	var u := ModernStyle.unit(size)
	var m := 40 * u
	var cx := size.x / 2.0
	var cw := minf((size.x - 2 * m - 80 * u) / 2.0, 480 * u)
	var top := 40 * u
	var h := size.y - top - 100 * u
	for side in 2:
		var r := Rect2(cx - 40 * u - cw if side == OriginalAssets.first_side() else cx + 40 * u, top, cw, h)
		_card(r, side, u)
	draw_circle(Vector2(cx, top + 50 * u), 28 * u, ModernStyle.ACCENT)
	ModernStyle.text(self, Rect2(cx - 28 * u, top + 22 * u, 56 * u, 56 * u), "V", 26 * u, ModernStyle.DARK_TEXT, 1)
	ModernStyle.text(self, Rect2(0, size.y - 80 * u, size.x, 40 * u), "PRESS FIRE", 24 * u, ModernStyle.ACCENT, 1)


func _card(r: Rect2, side: int, u: float) -> void:
	ModernStyle.box(self, r, ModernStyle.CARD, 16 * u, ModernStyle.CARD_EDGE, 1.0 * u)
	var t: TeamFile.Team = _teams[side]
	var kit_size := 56 * u
	if _kits[side]:
		draw_texture_rect(_kits[side], Rect2(r.position.x + 20 * u, r.position.y + 16 * u, kit_size, kit_size), false)
	var tx := r.position.x + 20 * u + kit_size + 14 * u
	var badge := 70 * u if t else 0.0   # v2 (owner, 8 Dec): the team's overall in a badge
	ModernStyle.text(self, Rect2(tx, r.position.y + 18 * u, r.end.x - tx - 30 * u - badge, 30 * u), AlteredClubs.team_name(t) if t else "", 26 * u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, Rect2(tx, r.position.y + 48 * u, r.end.x - tx - 30 * u - badge, 22 * u),
		("HOME" if side == OriginalAssets.home_side() else "AWAY") + "  ·  " + _tactics[side] + ("  ·  Manager: " + t.manager.capitalize() if t and t.manager.strip_edges() != "" else ""), 15 * u, ModernStyle.DIM, 0)
	if t:
		PlayerFaces.team_badge(self, Vector2(r.end.x - 20 * u - badge / 2.0, r.position.y + 44 * u), badge, PlayerRating.team_overall(t))
	draw_rect(Rect2(r.position.x + 20 * u, r.position.y + 86 * u, r.size.x - 40 * u, 1 * u), ModernStyle.CARD_EDGE)
	if t == null:
		return
	var xi := BestLineup.by_number(t).slice(0, 11)
	var row_h := minf((r.size.y - 110 * u) / 11.0, 44 * u)
	for i in xi.size():
		var y := r.position.y + 98 * u + i * row_h
		var row := Rect2(r.position.x + 12 * u, y, r.size.x - 24 * u, row_h - 4 * u)
		if i % 2 == 0:
			ModernStyle.box(self, row, ModernStyle.ROW, 6 * u)
		ModernStyle.text(self, Rect2(row.position.x + 8 * u, y, 36 * u, row.size.y), str(BestLineup.number(xi[i], t)), 19 * u, ModernStyle.ACCENT, 2)
		# v2 (owner, 8 Dec): his head, then the name and, at 85 and over, his rating star.
		var hh := minf(row.size.y * 0.9, 34 * u)
		var hw := hh * 16.0 / 13.0
		var head := PlayerFaces.head(xi[i], PlayerFaces.keeper_shirt(side) if xi[i].shirt == 1 else _shirts[side], t.name, side)
		if head:
			draw_texture_rect(head, Rect2(row.position.x + 52 * u, row.get_center().y - hh / 2.0, hw, hh), false)
		var nx := row.position.x + 60 * u + hw
		# v2 (owner, 8 Dec): his flag after his head when his country is known.
		var nation := Nations.name_of(xi[i])
		if nation != "":
			var fh := minf(row.size.y * 0.5, 18 * u)
			Nations.draw_flag(self, Rect2(nx, row.get_center().y - fh / 2.0, fh * 1.5, fh), nation)
			nx += fh * 1.5 + 8 * u
		var room := row.end.x - 100 * u - nx - 24 * u
		var name: String = xi[i].name.to_upper() + Captains.mark(xi[i], t)
		ModernStyle.text(self, Rect2(nx, y, room, row.size.y), name, 19 * u, ModernStyle.TEXT, 0)
		var size := int(19 * u)
		while ModernStyle.font().get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room and size > 8:
			size -= 1
		var w := minf(ModernStyle.font().get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, room)
		PlayerFaces.star(self, Vector2(nx + w + 14 * u, row.get_center().y), 9 * u, PlayerRating.of(xi[i]), Time.get_ticks_msec() / 1000.0)
		ModernStyle.text(self, Rect2(row.end.x - 92 * u, y, 40 * u, row.size.y), str(PlayerRating.of(xi[i])), 17 * u, ModernStyle.ACCENT, 1)   # overall (owner, 7 Dec)
		ModernStyle.text(self, Rect2(row.end.x - 44 * u, y, 36 * u, row.size.y), POSITIONS[clampi(xi[i].position, 0, 3)], 16 * u, ModernStyle.DIM, 1)
