extends RefCounted
## v2 dugouts (owner, 6 Dec: "a dugout with the managers, coaches and substitutes"). Not in the
## original. Presentation only: nothing here touches the simulation. Option match/dugouts.
##
## Two dugouts on the tunnel's touchline (the left one in the first half's simulation pixels, as
## the walk-out: MatchFlow._tunnel_side keeps them in the same place on the screen when the ends
## change), one either side of halfway, between the touchline and the advertising boards (34 px
## out): a dark floor, a back wall and a see-through roof, with the substitutes sitting in a row
## inside in their team's colours (heads and shoulders under the roof), and the manager and a
## coach standing in front of each, facing the pitch (MatchView draws them with the player
## sprites in a dark suit). The first dugout (nearer the top of the screen in the first half) is
## side 0's. Sizes and places are v2's choices.

const HALFWAY := 696.0
const NEAR := 120.0             # px from halfway to the dugout's near end
const LENGTH := 100.0           # along the touchline
const OUT := Vector2(-31.0, -17.0)   # from the touchline: back wall to front edge (the boards are 34-47 out, measured 7 Dec)
const SEATS := 5
const FLOOR := Color(0.16, 0.17, 0.19)
const WALL := Color(0.62, 0.64, 0.68)
const ROOF := Color(0.80, 0.90, 1.0, 0.30)
const FRAME := Color(0.92, 0.94, 0.97)
const SHADOW := Color(0.0, 0.12, 0.0, 0.22)
const SKIN := [Color8(0xee, 0xaa, 0x88), Color8(0xdd, 0x99, 0x66), Color8(0xbb, 0x77, 0x44), Color8(0x88, 0x55, 0x33)]
const HAIR := [Color8(0, 0, 0), Color8(0x44, 0x22, 0x11), Color8(0x77, 0x44, 0x22), Color8(0xdd, 0xbb, 0x55)]

## Each dugout's [from, to] along the touchline (simulation y), side 0's first.
static func span(side: int) -> Vector2:
	return Vector2(HALFWAY - NEAR - LENGTH, HALFWAY - NEAR) if side == 0 else Vector2(HALFWAY + NEAR, HALFWAY + NEAR + LENGTH)


## Where a side's manager (0) and coach (1) stand, in the first half's simulation pixels.
static func staff_spot(side: int, who: int) -> Vector2:
	var s := span(side)
	var mid := (s.x + s.y) / 2.0
	return Vector2(-8.0 if who == 0 else -11.0, mid + (-14.0 if who == 0 else 22.0) * (1.0 if side == 0 else -1.0))


## Draws both dugouts (before the players). to_drawn: first-half simulation pixels to drawn
## pixels (MatchView._world_fixed). kits: [[main, second] per side] (empty: grey). The
## substitutes' look comes from their seat (skin and hair).
## The technical area in front of each dugout (andre, 13 Dec: "the managers and coaching staff in
## their dugouts/technical areas"): a dashed white line on the grass from the dugout's front to
## AREA_IN px from the touchline, AREA_WIDER px past the dugout at each end. v2's sizes.
const AREA_IN := -1.5
const AREA_WIDER := 12.0
const DASH := 3.0
const AREA_LINE := Color(1, 1, 1, 0.75)


func _technical_area(ci: CanvasItem, to_drawn: Callable, s: Vector2) -> void:
	var c := [Vector2(OUT.y, s.x - AREA_WIDER), Vector2(AREA_IN, s.x - AREA_WIDER), Vector2(AREA_IN, s.y + AREA_WIDER), Vector2(OUT.y, s.y + AREA_WIDER)]
	for k in 3:   # the three sides on the grass (the fourth is the dugout's front)
		var a: Vector2 = c[k]
		var b: Vector2 = c[k + 1]
		var n := maxi(int(a.distance_to(b) / (DASH * 2.0)), 1)
		for i in n:
			var t0 := float(i) / n
			var t1 := (float(i) + 0.5) / n
			ci.draw_line(to_drawn.call(a.lerp(b, t0)), to_drawn.call(a.lerp(b, t1)), AREA_LINE, 1.0)


func draw(ci: CanvasItem, to_drawn: Callable, kits: Array) -> void:
	for side in 2:
		var s := span(side)
		_technical_area(ci, to_drawn, s)
		var corners := [Vector2(OUT.x, s.x), Vector2(OUT.y, s.x), Vector2(OUT.y, s.y), Vector2(OUT.x, s.y)]
		var poly := PackedVector2Array()
		for c in corners:
			poly.append(to_drawn.call(c))
		var box := Rect2(poly[0], Vector2.ZERO)
		for p in poly:
			box = box.expand(p)
		ci.draw_rect(Rect2(box.position + Vector2(3, -4), box.size), SHADOW)    # the sun's way (V2Goal.SUN)
		ci.draw_rect(box, FLOOR)
		# The back wall: the strip along the side away from the pitch.
		var back := PackedVector2Array([to_drawn.call(Vector2(OUT.x, s.x)), to_drawn.call(Vector2(OUT.x + 3.0, s.x)),
			to_drawn.call(Vector2(OUT.x + 3.0, s.y)), to_drawn.call(Vector2(OUT.x, s.y))])
		ci.draw_colored_polygon(back, WALL)
		# The substitutes: heads and shoulders in a row on the bench.
		var kit: Array = kits[side] if side < kits.size() and (kits[side] as Array).size() == 2 else [Color(0.5, 0.5, 0.5), Color(0.3, 0.3, 0.3)]
		for k in SEATS:
			var y := s.x + (k + 0.5) * (s.y - s.x) / SEATS
			var at: Vector2 = to_drawn.call(Vector2(OUT.x + 7.0, y))
			var look := hash("sub:%d:%d" % [side, k]) & 0xffff
			ci.draw_circle(at + Vector2(0, 1.5), 2.6, kit[0])                 # shoulders
			ci.draw_circle(at + Vector2(0, 1.5), 1.2, kit[1])                 # collar
			ci.draw_circle(at, 1.6, SKIN[look % SKIN.size()])                 # head
			ci.draw_arc(at, 1.6, PI * 0.9, PI * 2.1, 6, HAIR[(look >> 4) % HAIR.size()], 1.2)
		# The see-through roof, its frame.
		ci.draw_colored_polygon(poly, ROOF)
		poly.append(poly[0])
		ci.draw_polyline(poly, FRAME, 1.0)
