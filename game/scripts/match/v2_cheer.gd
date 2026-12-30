extends RefCounted
## v2: the dugouts at their side's goal: the substitutes, the managers and the coaches clap, feet on the ground (owner, 22 Dec: "remove
## this coaching staff and manager celebrating as it looks really bad, maybe replace with clapping"; before that they jumped and threw
## their arms up). 27 Dec (the owner: "he has 2 pairs of arms", then "much better clapping ... use that on the pitch"): the standing sprite facing
## us with its own hanging arms taken off and bent ones in their place (poses). Everyone keeps his own time, worked out from his number and the update. Presentation only; v2's figures.

const STAND := 4                     # the sheet's cell: standing, facing us; his middle is its column 6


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


## Which of poses() for clap()'s answer.
static func pose(apart: float) -> int:
	return 3 if apart < 0.0 else [0, 1, 1, 2][clampi(int(apart), 0, 3)]


## The pictures of him from his player sheet, 16 x 24 as a cell: hands together, a little apart, apart, and resting (the sprite as it is).
## bare: short sleeves.
static func poses(sheet: Image, sleeve: Color, skin: Color, bare := false) -> Array:
	var rest := sheet.get_region(Rect2i((STAND % 20) * 16, (STAND / 20) * 24, 16, 24))
	rest.convert(Image.FORMAT_RGBA8)
	var body := rest.get_pixel(3, 9)
	var arm_colour := sleeve.lightened(0.17) if sleeve.get_luminance() < 0.35 else sleeve.darkened(0.16)
	var out := []
	for hand in [5, 4, 3]:
		var im: Image = rest.duplicate()
		var arm := [Vector2i(1, 7), Vector2i(1, 8), Vector2i(1, 9), Vector2i(1, 10), Vector2i(2, 9), Vector2i(2, 10), Vector2i(2, 11), Vector2i(3, 11), Vector2i(3, 10)]
		for x in range(4, hand + 1):
			arm.append(Vector2i(x, 10))
		for right in [false, true]:
			for y in range(7, 12):
				for x in 3:
					im.set_pixel(12 - x if right else x, y, body if x == 2 else Color(0, 0, 0, 0))
			for q: Vector2i in arm:
				im.set_pixel(12 - q.x if right else q.x, q.y, skin if bare and q.y > 9 else arm_colour)
			for q in [Vector2i(hand, 8), Vector2i(hand, 9), Vector2i(mini(hand + 1, 6), 8), Vector2i(mini(hand + 1, 6), 9)]:
				im.set_pixel(12 - q.x if right else q.x, q.y, skin)
		out.append(ImageTexture.create_from_image(im))
	out.append(ImageTexture.create_from_image(rest))
	return out
