class_name ModernChart
extends RefCounted
## v2 (owner, 21 Dec: "a graph to show your position as it goes throughout the season"): a club's place in the table after each
## match, first at the top, drawn beside a ModernList's rows (ModernList.chart). One line, so no key; the places that
## go up, play off or go down are faint bands with their names. The mouse shows any match's place.
## chart (C26ClubStats.chart): {title, line: [places], teams, rounds, up, playoff, down: [places]}.

const GRID := Color(1, 1, 1, 0.08)
const BANDS := [["up", "UP"], ["playoff", "PLAY-OFFS"], ["down", "DOWN"]]


## The plot inside the card.
static func plot(card: Rect2, u: float) -> Rect2:
	return card.grow_individual(-52 * u, -58 * u, -58 * u, -50 * u)


static func _at(p: Rect2, d: Dictionary, i: int) -> Vector2:
	var teams := maxi(int(d.teams), 2)
	var rounds := maxi(int(d.rounds), maxi((d.line as Array).size(), 2))
	return Vector2(p.position.x + p.size.x * i / float(rounds - 1), p.position.y + p.size.y * (int(d.line[i]) - 1) / float(teams - 1))


## The match under the mouse (its place in line), -1 for none.
static func near(card: Rect2, d: Dictionary, u: float, mouse: Vector2) -> int:
	var p := plot(card, u)
	var line: Array = d.get("line", [])
	if line.is_empty() or not p.grow(20 * u).has_point(mouse):
		return -1
	var best := 0
	for i in line.size():
		if absf(_at(p, d, i).x - mouse.x) < absf(_at(p, d, best).x - mouse.x):
			best = i
	return best


static func draw(ci: CanvasItem, card: Rect2, d: Dictionary, u: float, mouse := Vector2(-1, -1)) -> void:
	if d.has("kind"):   # a club's money (24 Dec)
		ModernMoneyChart.draw(ci, card, d, u, mouse)
		return
	ModernStyle.box(ci, card, ModernStyle.CARD, 14 * u, ModernStyle.CARD_EDGE, 1.0)
	ModernStyle.text(ci, Rect2(card.position.x + 20 * u, card.position.y + 14 * u, card.size.x - 40 * u, 28 * u), String(d.get("title", "")), 19 * u, ModernStyle.TEXT, 0)
	var p := plot(card, u)
	var teams := maxi(int(d.get("teams", 20)), 2)
	var line: Array = d.get("line", [])
	var step := p.size.y / float(teams - 1)
	for b in BANDS:
		var places: Array = d.get(b[0], [])
		if places.is_empty():
			continue
		var band := Rect2(p.position.x, p.position.y + (int(places.min()) - 1.5) * step, p.size.x, (int(places.max()) - int(places.min()) + 1) * step)
		ci.draw_rect(band, Color(ModernStyle.ZONES[b[0]], 0.2))
		# Its name at the end the line keeps clear of.
		var part := maxi(int(d.get("rounds", 0)) / 5, 1)
		var inside := func(k): return int(line[k]) in places
		var late := range(maxi(int(d.get("rounds", 0)) - part, 0), line.size()).any(inside)
		var early := range(mini(part, line.size())).any(inside)
		ModernStyle.text(ci, Rect2(band.position.x + 6 * u, band.position.y, band.size.x - 12 * u, minf(band.size.y, 18 * u)), String(b[1]), 12 * u, ModernStyle.DIM, 2 if not late else (0 if not early else 1))
	var marks := [1]
	for k in range(5, teams, 5):
		if teams - k >= 3:
			marks.append(k)
	marks.append(teams)
	for k in marks:
		var y: float = p.position.y + (k - 1) * step
		ci.draw_line(Vector2(p.position.x, y), Vector2(p.end.x, y), GRID, maxf(u, 1.0))
		ModernStyle.text(ci, Rect2(card.position.x + 6 * u, y - 10 * u, p.position.x - card.position.x - 16 * u, 20 * u), C26View.ordinal(k).to_lower(), 14 * u, ModernStyle.DIM, 2)
	var rounds := maxi(int(d.get("rounds", 0)), maxi(line.size(), 2))
	for k in [1, rounds / 2, rounds]:
		var x: float = p.position.x + p.size.x * (k - 1) / float(rounds - 1)
		ModernStyle.text(ci, Rect2(x - 40 * u, p.end.y + 8 * u, 80 * u, 20 * u), str(k), 14 * u, ModernStyle.DIM, 1)
	ModernStyle.text(ci, Rect2(p.position.x, p.end.y + 26 * u, p.size.x, 18 * u), "Matches played", 13 * u, ModernStyle.DIM, 1)
	if line.is_empty():
		ModernStyle.text(ci, p, "No league matches played yet", 17 * u, ModernStyle.DIM, 1)
		return
	var points := PackedVector2Array()
	for i in line.size():
		points.append(_at(p, d, i))
	if points.size() > 1:
		ci.draw_polyline(points, ModernStyle.ACCENT, maxf(2.5 * u, 2.0), true)
	var last := points[points.size() - 1]
	ci.draw_circle(last, 7 * u, Color8(0x0c, 0x1c, 0x14))
	ci.draw_circle(last, 5 * u, ModernStyle.ACCENT)
	var at := near(card, d, u, mouse)
	if at < 0 or at == line.size() - 1:
		ModernStyle.text(ci, Rect2(last.x + 10 * u, last.y - 12 * u, 50 * u, 24 * u), C26View.ordinal(int(line[-1])).to_lower(), 18 * u, ModernStyle.TEXT, 0)
	if at >= 0:
		var spot := points[at]
		ci.draw_line(Vector2(spot.x, p.position.y), Vector2(spot.x, p.end.y), Color(1, 1, 1, 0.25), maxf(u, 1.0))
		ci.draw_circle(spot, 7 * u, Color8(0x0c, 0x1c, 0x14))
		ci.draw_circle(spot, 5 * u, ModernStyle.TEXT)
		var w := 170 * u
		var tip := Rect2(clampf(spot.x - w / 2.0, card.position.x + 6 * u, card.end.x - w - 6 * u), spot.y - 42 * u if spot.y - 42 * u > card.position.y + 44 * u else spot.y + 14 * u, w, 30 * u)
		ModernStyle.box(ci, tip, Color8(0x0c, 0x1c, 0x14), 6 * u, ModernStyle.ACCENT, 1.0)
		ModernStyle.text(ci, tip, "After %d: %s" % [at + 1, C26View.ordinal(int(line[at])).to_lower()], 16 * u, ModernStyle.TEXT, 1)
