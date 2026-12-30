extends RefCounted
## Somebody to spot (the owner, 28 Dec: hidden characters "in the stands for fun and random locations too"): now and then a
## traveller in a red and white striped jumper and bobble hat, his friend, a rival in yellow and black, a wizard or their dog
## turns up in a seat, in a car park or on a path through the trees. Our own small drawings and no names: not anybody else's
## pictures. Picture only, and by a chance of its own: nothing here reaches the simulation.

enum Who { TRAVELLER, FRIEND, RIVAL, WIZARD, DOG }
const CHANCE := [45, 25, 20, 20, 25]      # in 100 matches
const OUTSIDE := 40                       # in 100 of them are out of the stands, where there is anywhere

const COLOURS := {"r": 0xd42c28, "w": 0xf4f0e8, "b": 0x3460b0, "k": 0x1c1a20, "s": 0xf4c49c, "h": 0x6a3c1c, "y": 0xf0cc28, "n": 0x6c4424}
const LOOKS := [
	["....r....", "...www...", "..rrrrr..", "..hsssh..", "..kkskk..", "...sss...", ".rrrrrrr.", ".wwwwwww.", ".rrrrrrr.", ".wwwwwww.", ".srrrrrs.", "..bbbbb..", "..bb.bb..", "..bb.bb..", "..nn.nn.."],
	["....r....", "...www...", "..rrrrr..", ".hhsssh..", ".hkkskkh.", ".hhssshh.", ".rrrrrrr.", ".wwwwwww.", ".rrrrrrr.", ".wwwwwww.", ".sbbbbbs.", "..bbbbb..", "..rr.rr..", "..ww.ww..", "..nn.nn.."],
	["....k....", "...yyy...", "..kkkkk..", "..ksssk..", "..kkskk..", "...kkk...", ".yyyyyyy.", ".kkkkkkk.", ".yyyyyyy.", ".kkkkkkk.", ".syyyyys.", "..kkkkk..", "..kk.kk..", "..kk.kk..", "..nn.nn.."],
	["....b....", "...bbb...", "..bbbbb..", "..wsssw..", "..wkskw..", "..wwwww..", ".rrwwwrr.", ".rrwwwrr.", ".rrrwrrr.", ".rrrrrrr.", ".srrrrrs.", "..rrrrr..", "..rrrrr..", "..wwwww..", "..nn.nn.."],
	["..........", "..........", "..........", "..........", "..........", "..........", "..........", ".......r..", "......www.", "w.....kwkk", ".w....www.", ".rwrwrwr..", ".rwrwrwr..", ".w.w.w.w..", ".n.n.n.n.."],
]

## Who is about this match: [[who, 0-99 for where, whether out of the stands, a number to pick the place by], ...].
static func pick(rng: RandomNumberGenerator, everybody := false) -> Array:
	var out := []
	for who in CHANCE.size():
		var here: bool = rng.randi() % 100 < CHANCE[who]
		var outside: bool = rng.randi() % 100 < OUTSIDE or who == Who.DOG
		var n := rng.randi() & 0x7fffffff
		if here or everybody:
			out.append([who, outside, n])
	return out


## Out of the stands: him standing, or (wave) with an arm up; the dog wags its tail.
static var _made := {}
static func picture(who: int, wave: bool) -> ImageTexture:
	var key := who * 2 + int(wave)
	if _made.has(key):
		return _made[key]
	var rows: Array = LOOKS[who]
	var img := Image.create_empty(13, 18, false, Image.FORMAT_RGBA8)
	var dots := {}
	for y in rows.size():
		for x in String(rows[y]).length():
			if rows[y][x] != ".":
				dots[Vector2i(x + 1, y + 1)] = COLOURS[rows[y][x]]
	if wave and who == Who.DOG:
		dots.erase(Vector2i(1, 10))
		dots[Vector2i(3, 10)] = COLOURS.w
	elif wave:      # his right arm up
		dots.erase(Vector2i(8, 11))
		var sleeve: int = COLOURS["y" if who == Who.RIVAL else "r"]
		for q in [[9, 7, sleeve], [10, 6, sleeve], [10, 5, sleeve], [10, 4, COLOURS.s], [10, 3, COLOURS.s]]:
			dots[Vector2i(q[0], q[1])] = q[2]
	for p: Vector2i in dots:      # an outline, as the players have
		for by in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not dots.has(p + by):
				img.set_pixelv(p + by, Color8(0x18, 0x14, 0x1c))
	for p: Vector2i in dots:
		var c: int = dots[p]
		img.set_pixelv(p, Color8(c >> 16, (c >> 8) & 255, c & 255))
	_made[key] = ImageTexture.create_from_image(img)
	return _made[key]
