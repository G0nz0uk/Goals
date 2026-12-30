extends RefCounted
## The odd person in the car parks and at the vans of the small grounds (the owner, 28 Dec: "add the odd person in the car park and
## by the burger van too, but it should be random and look like the crowd charactires"): as big as the crowd's fans, with their
## skins and hair (shaders/crowd.gdshader), the club's colours on about half of them and its scarf, coats and bobble hats in
## snow. Who is there is by a chance of its own each match. Picture only: nothing here reaches the simulation.

const SKINS := [0xf7c49e, 0xe8ab7d, 0xcc8f5c, 0xa66b40, 0x734729, 0x57331c]
const HAIRS := [0x211409, 0x5c3817, 0xd9a64d, 0xb34d1a, 0x999999]
const CLOTHES := [0x2c3448, 0x4a4e58, 0x7a5a3c, 0x3c5a44, 0x8a8c94, 0x6a2c34, 0x2e6a8a, 0xb8a888]
const LEGS := [0x24304c, 0x33415e, 0x2a2a2e, 0x5c5444]

## a hat or hair, h hair, s skin, k eyes, c top, d its shade, f scarf, t legs, n shoes
const FRONT := ["..........", "...aaa...", "..aaaaa..", "..hsssh..", "..ksssk..", "...sss...", "..fffff..", ".ccccccc.", ".ccccccc.", ".ccccccc.", ".dcccccd.", ".sdddd.s.", "..ttttt..", "..tt.tt..", "..nn.nn.."]
const BACK := ["..........", "...aaa...", "..aaaaa..", "..hhhhh..", "..hhhhh..", "...hhh...", "..fffff..", ".ccccccc.", ".ccccccc.", ".ccccccc.", ".dcccccd.", ".sdddd.s.", "..ttttt..", "..tt.tt..", "..nn.nn.."]

## Side on, facing right (29 Dec); the other way it is turned round.
const SIDE := ["..........", "...aaa...", "..aaaaa..", "..hhsss..", "..hhsks..", "...sss...", "...fff...", "..cccc...", "..cddc...", "..cddc...", "..cddc...", "..cdsc...", "..tttt...", "...tt....", "...nnn..."]
const STRIDE := [["..tttt...", ".tt..tt..", ".nn..nnn."], ["..tttt...", "...ttt...", "...nn.nn."]]


## Who is about: [{look, from, to, stays, pace, phase}], places in the pitch's px (their feet). lanes: [from, to] down each car
## park; counters: where somebody stands to be served. few: the crowd is thin.
static func pick(rng: RandomNumberGenerator, lanes: Array, counters: PackedVector2Array) -> Array:
	var out := []
	for lane: Array in lanes:
		var a: Vector2 = lane[0]
		var b: Vector2 = lane[1]
		for i in 2:
			if rng.randf() < (0.4 if i == 0 else 0.15):
				var from := a.lerp(b, rng.randf())
				var to := a.lerp(b, rng.randf())
				var beside := (b - a).normalized().orthogonal() * rng.randf_range(-9.0, 9.0)
				var still := rng.randf() < 0.35 or from.distance_to(to) < 24.0
				out.append(_one(rng, from + beside, from + beside if still else to + beside, ""))
	for at in counters:
		var n: int = [0, 1, 1, 2, 2, 3][rng.randi() % 6]
		for i in n:
			var there := at + Vector2(i * 11, (i % 2) * 3)
			out.append(_one(rng, there, there, "waits" if i > 0 or rng.randf() < 0.5 else "eats"))
	return out


## And round the rail at the club house ground: here and there one, two or three together, watching.
static func at_rail(rng: RandomNumberGenerator, places: PackedVector2Array, faces: Array) -> Array:
	var out := []
	for i in places.size():
		if rng.randf() < 0.16:
			for k in rng.randi_range(1, 3):
				var there := places[i] + Vector2(rng.randf_range(-3.0, 3.0) + k * 11, rng.randf_range(0.0, 3.0))
				if faces[i] in ["right", "left"]:      # along a side: one below the other
					there = places[i] + Vector2(rng.randf_range(0.0, 5.0), k * 13)
				out.append(_one(rng, there, there, "eats" if faces[i] == "front" and rng.randf() < 0.15 else String(faces[i])))
	return out


static func _one(rng: RandomNumberGenerator, from: Vector2, to: Vector2, doing: String) -> Dictionary:
	return {"look": rng.randi() & 0xffffff, "from": from, "to": to, "doing": doing, "pace": rng.randf_range(0.32, 0.5), "phase": rng.randi() % 5000}


## Where one is now and how he looks: [feet, picture]. n: updates gone.
static func now(who: Dictionary, n: int, club: Array, winter: bool) -> Array:
	var from: Vector2 = who.from
	var to: Vector2 = who.to
	var t: int = n + int(who.phase)
	var long := from.distance_to(to)
	if who.doing in ["right", "left"]:      # at the rail, watching the match
		return [from + Vector2(int(t % 260 < 8), 0), side_on(who.look, who.doing == "left", 0, club, winter)]
	if long < 1.0:
		var up: bool = who.doing in ["waits", "back"] or who.doing == "" and t / 400 % 3 == 0      # looking at the van; else out at us
		var arm := 1 if who.doing == "eats" and t % 170 < 45 else 0
		return [from + Vector2(int(t % 260 < 8), 0), picture(who.look, up, 0, club, winter, who.doing == "eats", arm)]
	var walk := int(long / float(who.pace))
	var wait := 220
	var at := t % (2 * (walk + wait))
	var back := at >= walk + wait
	if back:
		at -= walk + wait
	var gone := minf(at / float(walk), 1.0)
	var way := (to - from) * (-1.0 if back else 1.0)
	var step := 0 if gone >= 1.0 else 1 + at / 9 % 2
	return [(from.lerp(to, gone) if not back else to.lerp(from, gone)), picture(who.look, way.y < 0.0 and absf(way.y) > absf(way.x) and gone < 1.0, step, club, winter, false, 0)]


static func side_on(look: int, left: bool, step: int, club: Array, winter: bool) -> ImageTexture:
	return picture(look, false, step, club, winter, false, 0, -1 if left else 1)


static var _made := {}
## side: 0 to us or away (back), 1 side on facing right, -1 facing left.
static func picture(look: int, back: bool, step: int, club: Array, winter: bool, food: bool, arm: int, side := 0) -> ImageTexture:
	var key := [look, back, step, club, winter, food, arm, side]
	if _made.has(key):
		return _made[key]
	if _made.size() > 400:
		_made.clear()
	var fan := look % 100 < 50
	var one: int = club[0]
	var two: int = club[1]
	var top: int = one if fan else CLOTHES[(look >> 7) % CLOTHES.size()]
	var hair: int = HAIRS[(look >> 10) % HAIRS.size()]
	var woman := (look >> 13) % 10 < 4
	var hat := winter and (look >> 17) % 10 < 7 or (look >> 17) % 10 < 1
	var scarf := fan and (look >> 20) % 10 < 6 or winter and (look >> 20) % 10 < 8
	var skin: int = SKINS[[0, 0, 1, 1, 2, 3, 4, 5][(look >> 4) % 8]]
	if winter and not fan and (look >> 9) % 3 == 0:
		top = _mix(one, 0, 0.35)
	var inks := {"s": skin, "h": hair, "a": two if hat else hair, "c": top, "d": _mix(top, 0, 0.3), "f": two if scarf else top, "t": LEGS[(look >> 15) % 4], "n": 0x1c1a1c, "k": _mix(skin, 0, 0.75)}
	if hat and two == top:
		inks.a = one
	var dots := {}
	var rows: Array = SIDE if side != 0 else (BACK if back else FRONT)
	if side != 0 and step > 0:
		rows = SIDE.slice(0, 12) + STRIDE[step - 1]
	for y in rows.size():
		for x in String(rows[y]).length():
			if rows[y][x] != ".":
				dots[Vector2i(x + 1, y + 1)] = inks[rows[y][x]]
	if scarf and not back and side == 0:
		dots[Vector2i(4, 8)] = two
		dots[Vector2i(4, 9)] = _mix(two, 0xffffff, 0.4)
	if hat:
		dots[Vector2i(5, 1)] = one if inks.a != one else 0xf0f0ec
	if woman:      # long hair
		for y in [4, 5, 6, 7]:
			dots[Vector2i(2, y)] = hair
			if side == 0: dots[Vector2i(8, y)] = hair
	if winter and side == 0:     # gloves
		for x in [2, 8]:
			dots[Vector2i(x, 12)] = _mix(top, 0, 0.55)
	if step > 0 and side == 0:   # a foot off the ground, the other arm swung
		var foot := 3 if step == 1 else 6
		for x in 2:
			dots.erase(Vector2i(foot + x, 15))
			dots[Vector2i(foot + x, 14)] = inks.n
		dots.erase(Vector2i(8 if step == 1 else 2, 12))
	if food:
		var y := 6 if arm > 0 else 10
		dots[Vector2i(7, y)] = 0xe4a854 if look % 3 else 0xf4f4f0
		dots[Vector2i(8, y)] = 0xe4a854 if look % 3 else 0xf4f4f0
		dots[Vector2i(7, y + 1)] = 0x8a4a20 if look % 3 else 0x6a3c1c
		dots[Vector2i(8, y + 1)] = skin
	var img := Image.create_empty(13, 18, false, Image.FORMAT_RGBA8)
	if side < 0:
		var turned := {}
		for p: Vector2i in dots:
			turned[Vector2i(10 - p.x, p.y)] = dots[p]
		dots = turned
	for p: Vector2i in dots:      # an outline, as the players have
		for by in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not dots.has(p + by):
				img.set_pixelv(p + by, Color8(0x18, 0x14, 0x1c))
	for p: Vector2i in dots:
		var c: int = dots[p]
		img.set_pixelv(p, Color8(c >> 16, (c >> 8) & 255, c & 255))
	_made[key] = ImageTexture.create_from_image(img)
	return _made[key]


static func _mix(a: int, b: int, t: float) -> int:
	var o := 0
	for s in [16, 8, 0]:
		o |= int(lerpf((a >> s) & 255, (b >> s) & 255, t)) << s
	return o
