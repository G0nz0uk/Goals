extends RefCounted
## v2 dugouts (owner, 6 Dec: "a dugout with the managers, coaches and substitutes"). Not in the
## original. Presentation only: nothing here touches the simulation. Option match/dugouts.
##
## Two dugouts on the tunnel's touchline (the left one in the first half's simulation pixels, as
## the walk-out: MatchFlow._tunnel_side keeps them in the same place on the screen when the ends
## change), one either side of halfway, between the touchline and the advertising boards (34 px
## out): see draw(); the manager and two coaches walk about in front of each (staff(); MatchView draws
## them with the player sprites, the manager in a dark suit, the coaches in the club's training tops). The first dugout (nearer the top of the screen in the first half) is
## side 0's. Sizes and places are v2's choices.

const HALFWAY := 696.0
const NEAR := 120.0             # px from halfway to the dugout's near end
const OUT := Vector2(-47.0, -16.0)   # from the touchline: back wall to front edge (the boards are 34-47 out, measured 7 Dec)
const FLOOR := Color(0.16, 0.17, 0.19)
const WALL := Color(0.62, 0.64, 0.68)
const FRAME := Color(0.92, 0.94, 0.97)
const SHADOW := Color(0.0, 0.12, 0.0, 0.22)

## Each dugout's [from, to] along the touchline (simulation y), side 0's first.
func span(side: int) -> Vector2:
	return Vector2(HALFWAY - NEAR - length(), HALFWAY - NEAR) if side == 0 else Vector2(HALFWAY + NEAR, HALFWAY + NEAR + length())


## Draws both dugouts (before the players). to_drawn: first-half simulation pixels to drawn
## pixels (MatchView._world_fixed). kits: [[main, second] per side] (empty: grey).
## draw_sub(side, seat, feet, cheering) draws a substitute.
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


## v2 (andre, 18 Dec: "the dugouts need to be better too, plus have some coaches standing with the managers
## pointing at players as if shouting", and "big stadiums should have amazing dugouts, small clubs not so").
## grade, by the ground's size (v2_ground.gd's level; MatchView sets it): 0 a big ground: long, a glossy canopy in
## the club's colour with a lit edge and the club's badge, padded seats for nine, a carpet in front; 1 a middling one:
## a ribbed canopy and seven seats; 2 a small one: a short block-built shelter with a rusty tin roof and five on a
## plank, one coach. Drawn in whole pixels. v2's look.
var grade := 1
const LENGTHS := [128.0, 100.0, 66.0]
const SEATS_IN := [9, 7, 5]
const STAFF_IN := [3, 3, 2]
const RUST := [Color8(0x8a, 0x4a, 0x22), Color8(0x6e, 0x3a, 0x1c), Color8(0xa0, 0x60, 0x2e)]


## v2 (andre, 18 Dec: "normally there wouldn't be advertising behind the dugouts so you can make them slightly
## wider"): the boards are left out behind each dugout, GAP px past its ends, with the pitch's own grass (the strip
## just inside the touchline) in their place, and the dugout reaches back PAD px further (its roof).
const PAD := 5
const GAP := 15.0
const BOARDS := Vector2(-51.0, -31.0)   # from the touchline: the boards, as measured on the picture
func clear_boards(ci: CanvasItem, to_drawn: Callable, pitch: Texture2D, offset: Vector2) -> void:
	for side in 2:
		var s := span(side)
		var wide := BOARDS.y - BOARDS.x
		var at := Rect2(to_drawn.call(Vector2(BOARDS.x, s.x - GAP)), Vector2.ZERO).expand(to_drawn.call(Vector2(BOARDS.y, s.y + GAP)))
		var from := Rect2(to_drawn.call(Vector2(4.0, s.x - GAP)), Vector2.ZERO).expand(to_drawn.call(Vector2(4.0 + wide, s.y + GAP)))
		ci.draw_texture_rect_region(pitch, at, Rect2(from.position - offset, from.size))


func length() -> float:
	return LENGTHS[grade]


func staff_count() -> int:
	return STAFF_IN[grade]


func draw(ci: CanvasItem, to_drawn: Callable, kits: Array, draw_sub := Callable()) -> void:
	for side in 2:
		var s := span(side)
		_technical_area(ci, to_drawn, s)
		var kit: Array = kits[side] if side < kits.size() and (kits[side] as Array).size() == 2 else [Color(0.5, 0.5, 0.5), Color(0.3, 0.3, 0.3)]
		var main: Color = kit[0]
		var second: Color = kit[1]
		if main.get_luminance() > 0.8 and second.get_luminance() < 0.8:
			main = second   # a white club's canopy in its other colour, or it is lost against the boards
		var a: Vector2 = to_drawn.call(Vector2(OUT.x, s.x))
		var b: Vector2 = to_drawn.call(Vector2(OUT.y, s.y))
		var box := Rect2(a, Vector2.ZERO).expand(b)
		ci.draw_rect(Rect2(box.position + Vector2(3, -4), box.size), SHADOW)    # the sun's way (V2Goal.SUN)
		var px := func(u: float, v: float, du: float, dv: float, c: Color) -> void:   # from the back wall, along
			var p: Vector2 = to_drawn.call(Vector2(OUT.x + u, s.x + v))
			ci.draw_rect(Rect2(p, Vector2.ZERO).expand(to_drawn.call(Vector2(OUT.x + u + du, s.x + v + dv))), c)
		var deep := OUT.y - OUT.x
		var long := length()
		var seats: int = SEATS_IN[grade]
		var along: Vector2 = to_drawn.call(Vector2(0, 1)) - to_drawn.call(Vector2.ZERO)
		if absf(along.y) > absf(along.x):
			seats = int((long - 4.0) / 20.0)   # one above another on the screen: room for each whole player
		# The floor, and the step at the front.
		var concrete := Color8(0x6c, 0x6a, 0x64)
		px.call(0, 0, deep, long, FLOOR if grade < 2 else concrete.darkened(0.35))
		if grade == 0:
			px.call(deep, -1, 4, long + 2.0, main.darkened(0.45))                  # the carpet, edged
			px.call(deep + 3.0, -1, 1, long + 2.0, Color(1, 1, 1, 0.55))
		px.call(deep - 3.0, 2, 3, long - 4.0, FLOOR.lightened(0.18) if grade < 2 else concrete)
		var step := floorf((long - 6.0) / seats)
		var lead := floorf((long - step * seats) / 2.0)
		if grade == 2:
			px.call(PAD + 9, 3, 9, long - 6.0, Color8(0x3a, 0x26, 0x14))                 # the plank
			px.call(PAD + 11, 3, 5, long - 6.0, Color8(0x8a, 0x62, 0x38))
		for k in seats:
			var v := lead + step * k
			if grade < 2:
				px.call(PAD + 7, v + 0.0, 10, step - 1.0, Color8(0x10, 0x12, 0x18))        # the seat, a dark edge
				px.call(PAD + 7, v + 1.0, 9, step - 3.0, main.darkened(0.6))
				if grade == 0:
					px.call(PAD + 7, v + 1.0, 9, 1, main.darkened(0.25))                   # its piping
					px.call(PAD + 7, v + step - 3.0, 9, 1, main.darkened(0.25))
		if draw_sub.is_valid():
			_draw_subs(to_drawn, draw_sub, side, s.x, lead, step, seats)
		# The roof over the back of it.
		match grade:
			0:
				for k in PAD + 7:                                                     # rounded: light along its top
					var t := float(k) / (PAD + 6)
					px.call(k, 0, 1, long, main.darkened(0.55) if k == 0 else (main.lightened(0.55) if k == 3 else main.lightened(0.28 - absf(t - 0.25) * 0.5) if t < 0.7 else main.darkened((t - 0.65) * 1.1)))
				for k in range(1, seats):
					px.call(1, lead + step * k, PAD + 5, 1, Color(0, 0, 0, 0.16))
				var c := floorf(long / 2.0)
				px.call(2, c - 6.0, 8, 12, Color8(0x18, 0x18, 0x1c))                  # the badge
				px.call(3, c - 5.0, 6, 10, Color.WHITE)
				px.call(3, c - 2.0, 6, 4, second if second.get_luminance() < 0.8 else main)
				px.call(PAD + 7, 1, 1, long - 2.0, Color8(0xff, 0xf6, 0xc8))               # the lit edge
			1:
				px.call(0, 0, PAD + 6, long, main)
				px.call(0, 0, 1, long, main.darkened(0.5))
				px.call(2, 0, 2, long, main.lightened(0.35))
				px.call(PAD + 5, 0, 1, long, main.darkened(0.35))
				for k in range(1, seats):
					px.call(0, lead + step * k, PAD + 6, 1, main.darkened(0.35))
				px.call(PAD + 6, 1, 1, long - 2.0, Color(1, 1, 1, 0.45))
			_:
				for v in int(long):                                                  # tin sheets, rusting
					px.call(0, v, PAD + 7, 1, Color8(0x8a, 0x90, 0x9a) if v % 3 == 0 else Color8(0x6e, 0x74, 0x7e))
				for v in range(0, int(long), 2):
					for u in range(0, PAD + 7, 2):
						if _mix(v / 8 + side * 50, u / 4) % 100 < 45 and _mix(v + side * 99, u + 40) % 100 < 70:
							px.call(u, v, mini(2, PAD + 7 - u), 2, RUST[_mix(v, u + 80) % 3])
				px.call(PAD + 7, 0, 1, long, Color8(0x2c, 0x2a, 0x2a))
		# The end walls.
		for end in [0.0, long - 2.0]:
			px.call(0, end, deep - 2.0, 2, WALL if grade < 2 else concrete)
			px.call(0, end, deep - 2.0, 1, FRAME if grade < 2 else concrete.lightened(0.25))
		# On the grass beside it: the kit bag, and the bottles (a crate; a cool box too at a big ground).
		px.call(PAD + 7, -11, 5, 8, Color8(0x14, 0x14, 0x1a))
		px.call(PAD + 8, -10, 3, 6, main.darkened(0.15))
		px.call(PAD + 9, -10, 1, 6, Color(0.9, 0.9, 0.9))
		px.call(PAD + 8, long + 4.0, 5, 6, Color8(0x1c, 0x3c, 0x84))
		for k in 4:
			px.call(PAD + 9 + 2 * (k % 2), long + 5.0 + 2 * (k / 2), 1, 1, Color8(0xe8, 0xf4, 0xff))
		if grade == 0:
			px.call(PAD + 7, long + 12.0, 6, 7, Color8(0xd0, 0xd4, 0xdc))
			px.call(PAD + 8, long + 13.0, 4, 5, Color8(0xd0, 0x20, 0x28))


## The substitutes (andre, 18 Dec: "the subs can just look like the on field players side view"): the players' own
## sprites in the club's kit, facing the pitch (MatchView._draw_sub); up and jumping at their side's goal (cheer).
var cheer := -1            # the side that has just scored (MatchView), or -1


func _draw_subs(to_drawn: Callable, draw_sub: Callable, side: int, from: float, lead: float, step: float, seats: int) -> void:
	var along: Vector2 = to_drawn.call(Vector2(0, 1)) - to_drawn.call(Vector2.ZERO)
	var front := absf(along.x) > absf(along.y)
	var order := range(seats)
	if not front and along.y < 0.0:
		order.reverse()   # the nearer (lower on the screen) over the farther
	for k: int in order:
		var mid: float = from + lead + step * k + floorf(step / 2.0)
		var feet: Vector2 = to_drawn.call(Vector2(OUT.y + 2.0 if front else OUT.x + PAD + 17.0, mid))
		if not front:
			feet.y += 10.0
		draw_sub.call(side, k, feet.floor(), cheer == side)


## The manager and his coaches (staff_count() in all), worked out from the update number alone, so it needs no memory:
## every STAFF_TURN updates each walks to another place in his area (WALK px an update), then watches,
## points at one of his players and shouts, or throws his arms out.
const STAFF_TURN := 190
const WALK := 0.4
enum Arms { NONE, POINT, WIDE, UP }


static func _roll(side: int, who: int, turn: int, salt: int) -> float:
	return float(_mix(side * 7 + who, turn * 5 + salt) & 0xffff) / 65535.0


## Well spread numbers from two small ones (hash() of near-equal text gives near-equal numbers).
static func _mix(a: int, b: int) -> int:
	var h := (a * 73856093) ^ (b * 19349663) ^ 0x5bd1e995
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h ^ (h >> 15)


func _staff_place(side: int, who: int, turn: int) -> float:
	var s := span(side)
	var part := (s.y - s.x) / staff_count()
	return s.x + part * (who + 0.5) + (_roll(side, who, turn, 1) - 0.5) * (part - 10.0)


## {at (first-half pixels), walk (-1, 0, 1 along the touchline), step, arms, player (which of his to point at), shout}
func staff(side: int, who: int, frame: int) -> Dictionary:
	var now := frame + who * 67 + side * 31
	var turn := now / STAFF_TURN
	var into := now % STAFF_TURN
	var from := _staff_place(side, who, turn - 1)
	var to := _staff_place(side, who, turn)
	var y := move_toward(from, to, into * WALK)
	var out := {"at": Vector2([-7.0, -10.0, -9.0][who], y), "walk": 0, "step": into, "arms": Arms.NONE, "shout": false,
		"player": 1 + int(_roll(side, who, turn, 2) * 9.99)}
	if absf(to - y) > 0.1:
		out.walk = 1 if to > from else -1
		return out
	var r := _roll(side, who, turn, 3)
	if r < 0.6:
		out.arms = Arms.POINT
		out.shout = (into / 14) % 3 != 2
	elif r < 0.75:
		out.arms = Arms.WIDE
		out.shout = (into / 18) % 2 == 0
	return out


## The arms (and the shout) over a member of staff's sprite. feet: where he stands; way: to where he points,
## as drawn.
static func draw_arms(ci: CanvasItem, feet: Vector2, arms: int, way: Vector2, sleeve: Color, skin: Color, frame: int, shout: bool) -> void:
	var f := feet.floor()
	var dark := sleeve.darkened(0.5)
	var ways := []
	match arms:
		Arms.POINT:
			ways = [way.normalized() * (7.0 + (1.0 if (frame / 8) % 4 == 0 else 0.0))]   # a jab now and then
		Arms.WIDE:
			ways = [Vector2(-6, -2), Vector2(6, -2)]
		Arms.UP:
			var h := -8.0 - float((frame / 8) % 2)
			ways = [Vector2(-4, h), Vector2(4, h)]
	for w: Vector2 in ways:
		var from := f + Vector2(signf(roundf(w.x)) * 2.0 - 1.0, -12)
		var n := int(maxf(absf(w.x), absf(w.y)))
		for edge in 2:
			for k in n + 1:
				var p: Vector2 = (from + Vector2(w.x, w.y * 0.85) * float(k) / maxi(n, 1)).round()
				var hand := k >= n - 1
				if edge == 0:
					ci.draw_rect(Rect2(p + Vector2(0, 1), Vector2(2, 2)), dark)
				else:
					ci.draw_rect(Rect2(p, Vector2(2, 2)), skin if hand else sleeve)
	if shout:
		var d := way.normalized()
		var ahead := 1.0 if d.x >= 0.0 else -1.0   # from beside the mouth, up and away, clear of the arm
		var mouth := f + Vector2(5.0 * ahead - (1.0 if ahead < 0.0 else 0.0), -18)
		for tick in [[Vector2(1, 0), Vector2(2, 0)], [Vector2(1, -2), Vector2(2, -3)], [Vector2(-1, -4), Vector2(-1, -5)]]:
			for q: Vector2 in tick:
				ci.draw_rect(Rect2(mouth + Vector2(q.x * ahead, q.y), Vector2(1, 1)), Color.WHITE)
