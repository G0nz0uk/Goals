extends RefCounted
## v2 cheering figures (andre, 19 Dec: "the dugout celebration animation needs to be better, their arms just stay
## straight, it needs to all be random arms being thrust into the air and random jumps"): the substitutes and staff
## in the dugouts, the scorer's team-mates and the fans at the boards. Everyone keeps his own time: beat after beat he
## punches one arm or both, sweeps them up, pumps his fists, claps over his head or whirls an arm, with or without a
## jump. Worked out from his number and the update, so it needs no memory. Presentation only; v2's figures.

const SHOULDER := Vector2(3, -13)   # from the feet, to his right
const UPPER := 5.0                   # px of arm above and below the elbow


static func _mix(a: int, b: int) -> int:
	var h := (a * 73856093) ^ (b * 19349663) ^ 0x5bd1e995
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h ^ (h >> 15)


## {lift (px off the ground), left, right (hands, from the shoulders; x outwards), shout}.
static func pose(who: int, frame: int) -> Dictionary:
	var beat := 15 + _mix(who, 1) % 10
	var now := frame + _mix(who, 2) % 200
	var n := now / beat
	var u := float(now % beat) / beat
	var r := _mix(who * 31 + 7, n)
	var out := smoothstep(0.0, 0.28, u) * (1.0 - 0.75 * smoothstep(0.62, 1.0, u))   # thrust, hold, half back
	var ready := Vector2(1.0, -1.0)     # fists at his chest, elbows out
	var high := Vector2(1.0 + float((r >> 12) % 3), -9.0)
	var l := ready
	var t := ready
	match r % 8:
		0, 1:
			l = ready.lerp(high, out)
			t = ready.lerp(Vector2(high.x + 1.0, -8.5), out)
		2:
			l = ready.lerp(high, out)
			t = Vector2(2.0, 3.0)
		3:
			t = ready.lerp(high, out)
			l = Vector2(2.0, 3.0)
		4:                                # both swept out and up
			var a := lerpf(0.2, -1.4, smoothstep(0.0, 0.6, u))
			l = Vector2(cos(a), sin(a)) * 8.5
			t = l
		5:                                # fists pumped, twice a beat
			var p := absf(sin(u * TAU))
			l = Vector2(2.0, -1.0 - 6.0 * p)
			t = Vector2(2.0, -7.0 + 6.0 * p)
		6:                                # claps overhead
			var c := 0.5 + 0.5 * sin(u * TAU * 2.0)
			l = Vector2(-2.0 + 4.0 * c, -8.0)
			t = l
		7:                                # an arm whirled round
			var w := u * TAU * 1.5
			t = Vector2(2.0 + 3.5 * cos(w), -6.0 + 3.0 * sin(w))
			l = ready.lerp(Vector2(3.0, -6.0), out)
	var lift := 0.0
	if (r >> 4) % 10 < 7:
		var j := clampf((u - 0.12) / 0.6, 0.0, 1.0)
		lift = (3.0 + float((r >> 8) % 5)) * 4.0 * j * (1.0 - j)
	elif (r >> 4) % 10 == 7:              # two little hops
		lift = 3.0 * absf(sin(u * TAU))
	return {"lift": lift, "left": l, "right": t, "shout": (r >> 16) % 4 == 0}


## The arms over a standing sprite. feet: where he is drawn (his jump taken off already). bare: short sleeves.
## scarf: [two colours] held between his hands when both are up, or [].
static func draw(ci: CanvasItem, feet: Vector2, p: Dictionary, sleeve: Color, skin: Color, bare: bool, scarf := []) -> void:
	var f := feet.floor()
	var hands := []
	for side in [-1.0, 1.0]:
		var d: Vector2 = p.left if side < 0.0 else p.right
		var from := f + Vector2(SHOULDER.x * side - 1.0, SHOULDER.y)
		var to := from + Vector2(d.x * side, d.y)
		var reach := maxf(from.distance_to(to), 0.5)
		var across := Vector2(-(to - from).y, (to - from).x) / reach
		if across.x * side < 0.0:
			across = -across             # elbows out
		var elbow := (from + to) * 0.5 + across * sqrt(maxf(UPPER * UPPER - reach * reach * 0.25, 0.0)) * 0.6
		_limb(ci, from, elbow, sleeve)
		_limb(ci, elbow, to, skin if bare else sleeve.darkened(0.1))
		ci.draw_rect(Rect2(to.round(), Vector2(2, 2)), skin)
		hands.append(to.round())
	if scarf.size() == 2 and hands[0].y < f.y - 18.0 and hands[1].y < f.y - 18.0:
		var n := int(maxf(absf(hands[1].x - hands[0].x), 1.0))
		for k in n + 1:
			var q: Vector2 = hands[0].lerp(hands[1], float(k) / n).round()
			ci.draw_rect(Rect2(q + Vector2(0, 1 if k * 3 / (n + 1) == 1 else 0), Vector2(1, 3)), scarf[(k / 2) % 2])


static func _limb(ci: CanvasItem, a: Vector2, b: Vector2, c: Color) -> void:
	var n := int(maxf(maxf(absf(b.x - a.x), absf(b.y - a.y)), 1.0))
	for edge in 2:
		for k in n + 1:
			var q := a.lerp(b, float(k) / n).round()
			ci.draw_rect(Rect2(q + Vector2(0, 1 - edge), Vector2(2, 2)), c if edge == 1 else c.darkened(0.45))
