extends RefCounted
## The one dead tree in a wood round a small ground (the owner, 28 Dec: "add 1 dead tree in the forest too, as if it was once struck by
## lightning"): seen from above as the others are, its branches bare, its trunk split in two with one half burnt black, and a
## limb torn off beside it. Our own drawing, the same each time.

const Season := preload("res://scripts/match/v2_season.gd")
const WIDE := 92
static func picture(luck: int, snow: bool) -> Image:
	var img := Image.create_empty(WIDE, WIDE, false, Image.FORMAT_RGBA8)
	var mid := Vector2(WIDE, WIDE) / 2.0
	var limbs := []      # [from, to, how thick, burnt]
	for i in 7:
		var a := i * TAU / 7.0 + _luck(luck, i) * 0.5
		var burnt := cos(a - 0.6) > 0.1
		_limb(limbs, mid + Vector2.from_angle(a) * 3.0, a, (15.0 if burnt else 21.0) + _luck(luck, i + 20) * 5.0, 3.4, burnt, 0 if not burnt else 1, luck + i * 41)
	# The limb on the ground, clear of the rest.
	_limb(limbs, mid + Vector2(16, 30), -0.35, 15.0, 2.8, true, 1, luck + 500)
	for q in limbs:      # shadows first
		_line(img, q[0] + Vector2(5, 6), q[1] + Vector2(5, 6), q[2], Color(0.04, 0.04, 0.08, 0.4), Color(0, 0, 0, 0))
	for y in range(-13, 14):      # the scorched ground
		for x in range(-13, 14):
			var off := Vector2(x, y).length() + _luck(luck + x * 31, y) * 5.0
			if off < 12.0 and not snow:
				img.set_pixelv(Vector2i(mid) + Vector2i(x, y), Color(0.05, 0.04, 0.04, 0.55))
	for q in limbs:
		_line(img, q[0], q[1], q[2] + 2.0, Color8(0x1c, 0x18, 0x1a), Color(0, 0, 0, 0))
	for q in limbs:
		var c := Color8(0x3a, 0x34, 0x34) if q[3] else Color8(0x9c, 0x92, 0x84)
		var light := Color8(0x5a, 0x50, 0x4c) if q[3] else Color8(0xc8, 0xc0, 0xb0)
		_line(img, q[0], q[1], q[2], c, Color8(0xec, 0xf2, 0xf8) if snow and q[2] > 1.4 else light)
	# "One branch still might have some life" (the owner, 28 Dec): a few green leaves near the end of the first pale one.
	var green := mid + _branch(luck, _alive(luck)) * 0.8
	for i in 26:
		var at := green + Vector2.from_angle(_luck(luck, i + 300) * TAU) * _luck(luck, i + 340) * 9.0
		var c: int = [0x3e722c, 0x5c9440, 0x7ca048, 0x2a5420][i % 4]
		if Season.now == "autumn":
			c = [0xc86424, 0xd09428, 0x9c4418, 0xb87820][i % 4]
		if snow or Season.now == "winter":
			if i % 2: continue
			c = [0x5a6a34, 0x7a7a3c][i / 2 % 2]
		for q in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			var p: Vector2i = Vector2i(at) + q
			if Rect2i(1, 1, WIDE - 2, WIDE - 2).has_point(p):
				img.set_pixelv(p, Color8(c >> 16, c >> 8 & 255, c & 255) if q != Vector2i(0, 1) else Color8(0x24, 0x44, 0x1c))
	for y in range(-7, 8):        # the trunk's broken top: pale wood, black on one side, the split between
		for x in range(-7, 8):
			var off := Vector2(x, y).length() + _luck(luck + x * 7, y + 90) * 1.6
			if off < 7.0:
				var split := x * 0.83 + y * 0.56 + sin(y * 1.3) * 1.2
				var c := 0xd8b880 if split < -1.2 else (0x0a080a if split < 1.2 else 0x2c2624)
				if split < -1.2 and int(off) % 2: c = 0xb08c58
				if off > 5.6: c = 0x4a4038 if split < 0 else 0x141012
				img.set_pixelv(Vector2i(mid) + Vector2i(x, y), Color8(c >> 16, c >> 8 & 255, c & 255))
	return img


## Branch i: from the trunk to about its fork. And which one is still alive: the first the fire didn't reach.
static func _branch(luck: int, i: int) -> Vector2:
	return Vector2.from_angle(i * TAU / 7.0 + _luck(luck, i) * 0.5) * 27.0
static func _alive(luck: int) -> int:
	for i in 7:
		if cos(_branch(luck, i).angle() - 0.6) <= 0.1:
			return i
	return 0


## Who is at the tree at this update (the owner, 28 Dec: "on the dead tree the odd scrirrle or wood pecker might [work] away on it"): a
## woodpecker flies in, hammers at the trunk in bursts and flies off; a squirrel runs in along one branch, stops, sits up and is
## gone along another; more often nobody. By the clock alone, as the birds: [[from the trunk, px up, "pecker"/"squirrel"/"chip",
## the way it faces (0-15), its pose], ...].
const TURN := 1500
const COMES := 110
static func visitors(luck: int, now: int) -> Array:
	var t := now + luck % TURN
	var age := t % TURN
	var mine := absi(hash(Vector2i(luck, t / TURN)))
	var who := mine % 100
	if who < 32:
		var side := Vector2.from_angle((mine >> 8) % 628 / 100.0)
		var stays := 620 + (mine >> 4) % 400
		var at := Vector2(-6, 3)
		if age < COMES or age >= COMES + stays and age < COMES * 2 + stays:
			var far := 1.0 - float(age) / COMES if age < COMES else float(age - COMES - stays) / COMES
			var way := side if age >= COMES else -side
			return [[at + side * far * far * 380.0, 40.0 * smoothstep(0.0, 0.5, far), "pecker", posmod(roundi(way.angle() / TAU * 16.0), 16), 2 + age / 4 % 2]]
		if age >= COMES + stays:
			return []
		var beat := age - COMES
		var hammering := beat % 120 > 40 and beat % 120 < 84
		var out := [[at, 0.0, "pecker", 14, 1 if hammering and beat / 3 % 2 else 0]]
		if hammering:
			for i in 2:
				var fly := (beat + i * 9) % 20
				out.append([at + Vector2(5, -3) + Vector2(2 - i * 5, 1.0) * fly * 0.35, sin(fly / 20.0 * PI) * 5.0, "chip", 0, i])
		return out
	if who < 66:
		var a := _branch(luck, mine % 7) * 1.25
		var b := _branch(luck, (mine + 2 + (mine >> 5) % 4) % 7) * 1.25
		var legs := [[a, a * 0.5, 34], [a * 0.5, a * 0.5, 130], [a * 0.5, Vector2.ZERO, 26], [Vector2.ZERO, Vector2.ZERO, 260], [Vector2.ZERO, b * 0.6, 30], [b * 0.6, b * 0.6, 170], [b * 0.6, b, 26]]
		var gone := age - 60
		if gone < 0:
			return []
		for leg in legs:
			if gone < int(leg[2]):
				var way: Vector2 = leg[1] - leg[0]
				var still := way.length() < 1.0
				if still:
					way = -a if leg[0] != b * 0.6 else b
				var pose := (2 + gone / 40 % 2) if still else gone / 5 % 2
				return [[(leg[0] as Vector2).lerp(leg[1], float(gone) / int(leg[2])), 0.0, "squirrel", posmod(roundi(way.angle() / TAU * 16.0), 16), pose]]
			gone -= int(leg[2])
	return []


## The small pictures of them, from above. Woodpecker: 0 clinging, 1 its beak in the wood, 2 and 3 flying; squirrel: 0 and 1 running,
## 2 and 3 sitting, its tail over one side or the other.
static var _small := {}
static func visitor_picture(what: String, way: int, pose: int) -> ImageTexture:
	var key := [what, way, pose]
	if _small.has(key):
		return _small[key]
	var img := Image.create_empty(23, 23, false, Image.FORMAT_RGBA8)
	var ahead := Vector2.from_angle(TAU * way / 16.0)
	for y in 23:
		for x in 23:
			var q := Vector2(x - 11, y - 11)
			var f := q.dot(ahead)
			var s := q.dot(ahead.orthogonal())
			var c := -1
			if what == "chip":
				if absi(x - 11) + absi(y - 11) < 1 + pose: c = 0xe8c890
			elif what == "pecker":
				var push := 1.6 if pose == 1 else 0.0
				var span := 8.0 if pose == 2 else (5.0 if pose == 3 else 2.7)
				if absf(s) <= span and absf(f + absf(s) * 0.25) < 2.4: c = 0xf0f0ec if absf(s) > 1.4 and absf(s) < 3.0 or int(absf(s) + f) % 3 == 0 and absf(s) > 3.0 else 0x18181e
				if f < -2.0 and f > -6.5 and absf(s) < 1.3: c = 0x18181e if f > -5.0 else 0xc82820
				if absf(s) < 1.7 and absf(f) < 3.4 and c < 0: c = 0x18181e
				if Vector2(f - 4.2 - push, s).length() < 1.9: c = 0xc82820 if f < 4.0 + push else (0xf0f0ec if absf(s) > 0.9 else 0x18181e)
				if f > 5.6 + push and f < 8.4 + push and absf(s) < 0.6: c = 0x54545c
			else:
				var stretch := [3.6, 2.8, 2.3, 2.3][pose] as float
				var tail := Vector2(f + stretch + 2.4, s - [0.6, -0.6, 2.4, -2.4][pose] * clampf((-f - 1.0) * 0.4, 0.0, 1.0))
				if (tail.x / 3.8) * (tail.x / 3.8) + (tail.y / 2.7) * (tail.y / 2.7) < 1.0: c = 0xf0d0a0 if tail.x < -2.2 or absf(tail.y) > 1.9 else (0xd88040 if (x + y) % 3 else 0xb8642c)
				if (f / stretch) * (f / stretch) + (s / 1.9) * (s / 1.9) < 1.0: c = 0x9c4c20 if absf(s) < 1.1 else 0x763818
				if Vector2(f - stretch - 0.6, s).length() < 1.7: c = 0xb45c28
				if absf(f - stretch + 0.6) < 0.7 and absf(absf(s) - 1.5) < 0.6: c = 0x3c1a0c
			if c >= 0:
				img.set_pixel(x, y, Color8(c >> 16, c >> 8 & 255, c & 255))
	if what != "chip":      # an outline, as the players have
		var plain := img.duplicate() as Image
		for y in range(1, 22):
			for x in range(1, 22):
				if plain.get_pixel(x, y).a < 0.5 and (plain.get_pixel(x - 1, y).a > 0.5 or plain.get_pixel(x + 1, y).a > 0.5 or plain.get_pixel(x, y - 1).a > 0.5 or plain.get_pixel(x, y + 1).a > 0.5):
					img.set_pixel(x, y, Color(0.07, 0.05, 0.07, 0.8))
	_small[key] = ImageTexture.create_from_image(img)
	return _small[key]


static func _limb(out: Array, from: Vector2, a: float, long: float, thick: float, burnt: bool, depth: int, luck: int) -> void:
	var bent := a + (_luck(luck, 3) - 0.5) * 0.7
	var mid := from + Vector2.from_angle(a) * long * 0.5
	var to := mid + Vector2.from_angle(bent) * long * 0.5
	out.append([from, mid, thick, burnt])
	out.append([mid, to, thick * 0.75, burnt])
	if depth >= 2 or long < 7.0:
		return
	for s in [-1, 1]:
		_limb(out, to if s > 0 else mid, bent + s * (0.45 + _luck(luck, 5 + s) * 0.5), long * 0.58, thick * 0.55, burnt, depth + 1, luck * 3 + s * 17)


static func _line(img: Image, a: Vector2, b: Vector2, thick: float, c: Color, light: Color) -> void:
	var r := thick / 2.0
	for y in range(int(minf(a.y, b.y) - r) - 1, int(maxf(a.y, b.y) + r) + 2):
		for x in range(int(minf(a.x, b.x) - r) - 1, int(maxf(a.x, b.x) + r) + 2):
			var p := Vector2(x, y)
			var near := Geometry2D.get_closest_point_to_segment(p, a, b)
			if p.distance_to(near) <= maxf(r, 0.6) and x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
				img.set_pixel(x, y, light if light.a > 0.0 and (p - near).dot(Vector2(-0.7, -0.7)) > r * 0.25 else c)


static func _luck(a: int, b: int) -> float:
	return float(absi(hash(Vector2i(a, b))) % 1000) / 1000.0
