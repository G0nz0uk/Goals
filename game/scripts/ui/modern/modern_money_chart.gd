class_name ModernMoneyChart
extends RefCounted
## v2 (owner, 24 Dec: finance pages with graphs): a club's money, drawn in ModernList's graph card (C26Books.chart). Three kinds:
##  - cash: the club's money week by week, one line;
##  - flow: where it came from and where it went, a bar each way from the middle;
##  - years: money in beside money out for each season.
## Blue is money in and orange money out (told apart by the colour-blind too); every figure is also in the rows beside it.

const INTO := Color8(0x4a, 0x90, 0xd9)
const SPENT := Color8(0xd9, 0x8a, 0x1f)
const SURFACE := Color8(0x0a, 0x17, 0x10)
const GRID := Color(1, 1, 1, 0.08)
const ZERO := Color(1, 1, 1, 0.3)


static func draw(ci: CanvasItem, card: Rect2, d: Dictionary, u: float, mouse: Vector2) -> void:
	ModernStyle.box(ci, card, ModernStyle.CARD, 14 * u, ModernStyle.CARD_EDGE, 1.0)
	ModernStyle.text(ci, Rect2(card.position.x + 20 * u, card.position.y + 14 * u, card.size.x - 40 * u, 28 * u), String(d.get("title", "")), 19 * u, ModernStyle.TEXT, 0)
	match String(d.kind):
		"cash":
			_cash(ci, card, d, u, mouse)
		"flow":
			_flow(ci, card, d, u)
		"years":
			_years(ci, card, d, u, mouse)


## Round steps for an axis from low to high (nothing always on it): [first, last, step].
static func axis(low: float, high: float) -> Array:
	low = minf(low, 0.0)
	high = maxf(high, 0.0)
	var span := maxf(high - low, 1000.0)
	var ten := pow(10.0, floorf(log(span / 4.0) / log(10.0)))
	var step := ten * 10.0
	for k in [1.0, 2.0, 2.5, 5.0]:
		if span / (ten * k) <= 5.0:
			step = ten * k
			break
	var first := floorf(low / step) * step
	return [first, maxf(ceilf(high / step) * step, first + step), step]


static func _grid(ci: CanvasItem, card: Rect2, p: Rect2, a: Array, u: float) -> void:
	var n := roundi((a[1] - a[0]) / a[2])
	for i in n + 1:
		var v: float = a[0] + a[2] * i
		var y := _y(p, a, v)
		ci.draw_line(Vector2(p.position.x, y), Vector2(p.end.x, y), ZERO if absf(v) < 1.0 else GRID, maxf(u, 1.0))
		ModernStyle.text(ci, Rect2(card.position.x + 6 * u, y - 10 * u, p.position.x - card.position.x - 14 * u, 20 * u), C26Books.signed(int(v)), 13 * u, ModernStyle.DIM, 2)


static func _y(p: Rect2, a: Array, v: float) -> float:
	return p.end.y - p.size.y * (v - a[0]) / maxf(a[1] - a[0], 1.0)


static func _tip(ci: CanvasItem, card: Rect2, at: Vector2, lines: Array, u: float) -> void:
	var w := 210 * u
	var h := (10 + 22 * lines.size()) * u
	var y := at.y - h - 12 * u
	if y < card.position.y + 44 * u:
		y = at.y + 14 * u
	var tip := Rect2(clampf(at.x - w / 2.0, card.position.x + 6 * u, card.end.x - w - 6 * u), minf(y, card.end.y - h - 6 * u), w, h)
	ModernStyle.box(ci, tip, Color8(0x0c, 0x1c, 0x14), 6 * u, ModernStyle.ACCENT, 1.0)
	for i in lines.size():
		ModernStyle.text(ci, Rect2(tip.position.x, tip.position.y + (5 + 22 * i) * u, w, 22 * u), lines[i], 15 * u, ModernStyle.TEXT, 1)


static func _cash(ci: CanvasItem, card: Rect2, d: Dictionary, u: float, mouse: Vector2) -> void:
	var p := card.grow_individual(-74 * u, -58 * u, -30 * u, -50 * u)
	var line: Array = d.line
	var money := line.map(func(x): return float(x[1]))
	var a := axis(money.min(), money.max())
	_grid(ci, card, p, a, u)
	var weeks := float(maxi(int(d.weeks), 1))
	for k in [0, 13, 26, 39, 52]:
		ModernStyle.text(ci, Rect2(p.position.x + p.size.x * k / weeks - 40 * u, p.end.y + 8 * u, 80 * u, 20 * u), str(k), 14 * u, ModernStyle.DIM, 1)
	ModernStyle.text(ci, Rect2(p.position.x, p.end.y + 26 * u, p.size.x, 18 * u), "Weeks of the season", 13 * u, ModernStyle.DIM, 1)
	var points := PackedVector2Array()
	for x in line:
		points.append(Vector2(p.position.x + p.size.x * float(x[0]) / weeks, _y(p, a, float(x[1]))))
	if points.size() > 1:
		ci.draw_polyline(points, ModernStyle.ACCENT, maxf(2.5 * u, 2.0), true)
	var at := points.size() - 1
	var over := p.grow(20 * u).has_point(mouse)
	if over:
		for i in points.size():
			if absf(points[i].x - mouse.x) < absf(points[at].x - mouse.x):
				at = i
		ci.draw_line(Vector2(points[at].x, p.position.y), Vector2(points[at].x, p.end.y), Color(1, 1, 1, 0.25), maxf(u, 1.0))
	ci.draw_circle(points[at], 7 * u, SURFACE)
	ci.draw_circle(points[at], 5 * u, ModernStyle.ACCENT)
	if over:
		_tip(ci, card, points[at], ["Week %d: %s" % [int(line[at][0]), C26Books.signed(int(line[at][1]))]], u)
	else:   # the money now, clear of the line behind it
		var room := points[at].x + 90 * u < card.end.x
		ModernStyle.text(ci, Rect2(points[at].x + 12 * u if room else points[at].x - 60 * u, points[at].y - (12 if room else 34) * u, 90 * u, 24 * u), C26Books.signed(int(line[at][1])), 17 * u, ModernStyle.TEXT, 0)


static func _flow(ci: CanvasItem, card: Rect2, d: Dictionary, u: float) -> void:
	var bars: Array = d.bars
	var p := card.grow_individual(-20 * u, -58 * u, -20 * u, -20 * u)
	if bars.is_empty():
		ModernStyle.text(ci, p, "Nothing paid in or out yet", 17 * u, ModernStyle.DIM, 1)
		return
	_key(ci, Vector2(p.position.x, p.position.y - 8 * u), u)
	p = p.grow_individual(0, -24 * u, 0, 0)
	var most := 1.0
	for b in bars:
		most = maxf(most, absf(float(b[1])))
	var row := minf(p.size.y / bars.size(), 52 * u)
	var room := 78 * u   # for the figure past a bar's end
	var middle := p.get_center().x
	var full := p.size.x / 2.0 - room
	ci.draw_line(Vector2(middle, p.position.y), Vector2(middle, p.position.y + row * bars.size()), ZERO, maxf(u, 1.0))
	for i in bars.size():
		var v := float(bars[i][1])
		var top := p.position.y + row * i
		var len := maxf(full * absf(v) / most, 2.0 * u)
		var thick := minf(row * 0.55, 20 * u)
		var y := top + (row - thick) / 2.0
		# Money in to the right of the middle, money out to the left; its name on the empty side.
		ModernStyle.box(ci, Rect2(middle + u if v > 0 else middle - u - len, y, len, thick), INTO if v > 0 else SPENT, 4 * u)
		ModernStyle.text(ci, Rect2(middle + len + 8 * u if v > 0 else middle - len - 8 * u - room, y, room, thick), C26Market.money(int(absf(v))), 14 * u, ModernStyle.TEXT, 0 if v > 0 else 2)
		ModernStyle.text(ci, Rect2(p.position.x if v > 0 else middle + 10 * u, y, p.size.x / 2.0 - 10 * u, thick), _words(String(bars[i][0])), 14 * u, ModernStyle.DIM, 2 if v > 0 else 0)


## "LED BOARDS AND GUESTS" as "LED boards and guests".
static func _words(t: String) -> String:
	return (t.left(1) + t.substr(1).to_lower()).replace("Led ", "LED ").replace("european", "European")


static func _key(ci: CanvasItem, at: Vector2, u: float) -> void:
	for k in [[0, INTO, "Money in"], [110, SPENT, "Money out"]]:
		ModernStyle.box(ci, Rect2(at.x + k[0] * u, at.y + 4 * u, 12 * u, 12 * u), k[1], 3 * u)
		ModernStyle.text(ci, Rect2(at.x + (k[0] + 18) * u, at.y, 90 * u, 20 * u), k[2], 14 * u, ModernStyle.DIM, 0)


static func _years(ci: CanvasItem, card: Rect2, d: Dictionary, u: float, mouse: Vector2) -> void:
	var p := card.grow_individual(-74 * u, -84 * u, -24 * u, -40 * u)
	var years: Array = d.years
	_key(ci, Vector2(card.position.x + 20 * u, card.position.y + 48 * u), u)
	var most := 1.0
	for y in years:
		most = maxf(most, maxf(float(y[1]), float(y[2])))
	var a := axis(0.0, most)
	_grid(ci, card, p, a, u)
	var one := p.size.x / years.size()
	var w := minf(one * 0.32, 24 * u)
	var over := -1
	for i in years.size():
		var x := p.position.x + one * (i + 0.5)
		for k in 2:
			var top := _y(p, a, float(years[i][1 + k]))
			if p.end.y - top >= 1.0:
				ModernStyle.box_part(ci, Rect2(x - w - u if k == 0 else x + u, top, w, p.end.y - top), INTO if k == 0 else SPENT, minf(4 * u, p.end.y - top), true, false)
		ModernStyle.text(ci, Rect2(x - one / 2.0, p.end.y + 8 * u, one, 20 * u), String(years[i][0]).right(5), 13 * u, ModernStyle.DIM, 1)
		if p.has_point(mouse) and absf(mouse.x - x) <= one / 2.0:
			over = i
	if over >= 0:
		var e: Array = years[over]
		_tip(ci, card, Vector2(p.position.x + one * (over + 0.5), _y(p, a, maxf(float(e[1]), float(e[2])))),
			[String(e[0]), "In %s, out %s" % [C26Market.money(int(e[1])), C26Market.money(int(e[2]))], "Ended with %s" % C26Books.signed(int(e[3]))], u)
