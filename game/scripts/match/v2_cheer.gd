extends RefCounted
## v2: the dugouts at their side's goal: the substitutes, the managers and the coaches clap, feet on the ground (owner, 22 Dec: "remove
## this coaching staff and manager celebrating as it looks really bad, maybe replace with clapping"; before that they jumped and threw
## their arms up). Everyone keeps his own time, worked out from his number and the update. Presentation only; v2's figures.

const SHOULDER := Vector2(3, -13)   # from the feet, to his right
const ELBOW := Vector2(1.5, 5)       # from the shoulder, outwards and down


static func _mix(a: int, b: int) -> int:
	var h := (a * 73856093) ^ (b * 19349663) ^ 0x5bd1e995
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h ^ (h >> 15)


## How far apart his hands are (px from the middle of his chest), or -1 as he rests, his arms the sprite's own. They meet about
## three times a second for a few seconds, then he stops a moment.
static func clap(who: int, frame: int) -> float:
	var beat := 15 + _mix(who, 1) % 5
	var claps := 9 + _mix(who, 3) % 5
	var now := frame + _mix(who, 2) % 200
	if now / beat % (claps + 3) >= claps:
		return -1.0
	return [3.0, 2.0, 0.0, 0.0, 1.0][now % beat * 5 / beat]


## The arms over a standing or sitting sprite, elbows down and hands up in front of his chest. feet: where he is drawn. bare: short sleeves.
static func draw(ci: CanvasItem, feet: Vector2, apart: float, sleeve: Color, skin: Color, bare: bool) -> void:
	if apart < 0.0:
		return
	var f := feet.floor()
	for side in [-1.0, 1.0]:
		var from := f + Vector2(SHOULDER.x * side - 1.0, SHOULDER.y)
		var elbow := from + Vector2(ELBOW.x * side, ELBOW.y)
		var to := f + Vector2(-1.0 + side * (1.0 + apart), SHOULDER.y + 2.0)
		_limb(ci, from, elbow, sleeve)
		_limb(ci, elbow, to, skin if bare else sleeve.lightened(0.12))
		ci.draw_rect(Rect2(to.round(), Vector2(2, 2)), skin)


static func _limb(ci: CanvasItem, a: Vector2, b: Vector2, c: Color) -> void:
	var n := int(maxf(maxf(absf(b.x - a.x), absf(b.y - a.y)), 1.0))
	for edge in 2:
		for k in n + 1:
			var q := a.lerp(b, float(k) / n).round()
			ci.draw_rect(Rect2(q + Vector2(0, 1 - edge), Vector2(2, 2)), c if edge == 1 else c.darkened(0.45))
