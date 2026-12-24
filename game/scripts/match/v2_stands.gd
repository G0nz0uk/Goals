extends RefCounted
## v2 (owner, 19 Dec: "i just saw fans behind the goal, we need this on all stadiums"; "the corners you would
## never have the fans like that ... it would curve and join up with the other stand"; "some stadiums can also
## not have corners as this is an upgrade"; and, for the FA Cup's non-league clubs, "a very small stadium":
## no roofs, some sides without seats). Not in the original, whose picture ends a little past the goals:
## the picture is carried on EXT px past each goal and the stands behind the goals are drawn there.
##   league():  a roofed stand behind each goal, in the ground's own roof (v2_ground.gd), joined to the side
##              stands by a curved corner where the ground has one (Stadiums.parts), else open at the corner.
##   village(): a non-league ground: a rail, a path and low seated stands without roofs all round.
##              "best": seats down one side and behind a goal, steps behind the other; "little": one stand by
##              halfway and a car park.
##   pitch():   the worn patches and bumpy spots of v2_pitch.gd painted on the grass.
## Picture only: nothing here reaches the simulation. Every look and size is v2's own.
const Wear := preload("res://scripts/match/v2_pitch.gd")
const EXT := 124
const OUTER := {"long": 224, "end": 112 + EXT}
const SPECK := [0x34466e, 0x1e2840, 0x5c5e66, 0x2a3656]      # seats: MatchView's animated crowd sits here
const FE := 88                  # an end stand's front, px past the goal line (the boards are at 66-80)
const CORNER_BIG := 120.0       # the curve's radius at a big or middling ground, and at a small one
const CORNER_SMALL := 80.0
const STRIP := 14               # px, the dark strip along a side stand's front
const NO_CORNER := 40.0         # where the stands stop at an open corner
const NEW_SEATS := 16           # px deeper, an end stand the player has built

var d: PackedByteArray
var w := 0
var h := 0
var hz := false
var is_village := false
var tile := PackedInt32Array()
var seat_colour := 0xb03030   # the home club's, for a village ground's broken seats
var ground
var mask := PackedByteArray()   # whose fans sit on a pixel: 1 an end stand's, 2 a side stand's; 3 drawn here, nobody's (at a village ground: a broken or missing seat)
var end_seats := [0, 0]         # px deep, the end stands' seats: the top (or right) end, the other


func put(x: int, y: int, c: int) -> void:
	if x < 0 or y < 0 or x >= w or y >= h: return
	var o := (y * w + x) * 4
	d[o] = (c >> 16) & 255; d[o + 1] = (c >> 8) & 255; d[o + 2] = c & 255; d[o + 3] = 255
func at(x: int, y: int) -> int:
	var o := (y * w + x) * 4
	return d[o] << 16 | d[o + 1] << 8 | d[o + 2]
static func mix(a: int, b: int, t: float) -> int:
	var o := 0
	for s in [16, 8, 0]:
		o |= clampi(int(lerpf((a >> s) & 255, (b >> s) & 255, t)), 0, 255) << s
	return o
func grass(x: int, y: int) -> int:
	return tile[(y % 128) * 128 + x % 128]

## The picture with EXT more px past each goal.
func open(img: Image, horizontal: bool) -> void:
	hz = horizontal
	img.convert(Image.FORMAT_RGBA8)
	var off := Vector2i(EXT, 0) if hz else Vector2i(0, EXT)
	var big := Image.create_empty(img.get_width() + off.x * 2, img.get_height() + off.y * 2, false, Image.FORMAT_RGBA8)
	big.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), off)
	w = big.get_width()
	h = big.get_height()
	d = big.get_data()
	mask.resize(w * h)
	mask.fill(0)
	# A plain piece of the pitch, for grass anywhere else.
	var from := Vector2i(400, 500) + off if not hz else Vector2i(500, 400) + off
	tile.resize(128 * 128)
	for y in 128:
		for x in 128:
			tile[y * 128 + x] = at(from.x + x, from.y + y)


## The pitch itself on the picture (the sideways picture has less below it and to its right).
func field() -> Rect2i:
	return Rect2i(OUTER.end, OUTER.long, 1392, 912) if hz else Rect2i(OUTER.long, OUTER.end, 912, 1392)


## side: 0 left, 1 right, 2 top, 3 bottom of the picture. u: px out from the line, v: along.
func spot(side: int, u: int, v: int) -> Vector2i:
	var f := field()
	if is_village and not is_long(side):
		u += BEHIND
	match side:
		0: return Vector2i(f.position.x - 1 - u, v)
		1: return Vector2i(f.end.x + u, v)
		2: return Vector2i(v, f.position.y - 1 - u)
	return Vector2i(v, f.end.y + u)
func is_long(side: int) -> bool:
	return (side >= 2) == hz
func along(side: int) -> int:
	return h if side < 2 else w
## Where the pitch begins and ends along a side.
func ends_of(side: int) -> Vector2i:
	var f := field()
	return Vector2i(f.position.y, f.end.y) if side < 2 else Vector2i(f.position.x, f.end.x)
func sput(side: int, u: int, v: int, c: int) -> void:
	var p := spot(side, u, v); put(p.x, p.y, c)

## Everything past the lines back to grass.
func clear() -> void:
	var inner := field().grow(3)      # with the lines
	var pitch_only := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d).get_region(inner)
	var all := _tiled(func(x: int, y: int): return tile[y * 128 + x], Rect2i(0, 0, w, h), null)
	all.blit_rect(pitch_only, Rect2i(Vector2i.ZERO, inner.size), inner.position)
	d = all.get_data()


## r of the picture filled with a 128 px square of colour.call(x, y), on `on` (null: a new picture).
func _tiled(colour: Callable, r: Rect2i, on: Image) -> Image:
	var bit := PackedByteArray()
	bit.resize(128 * 128 * 4)
	for y in 128:
		for x in 128:
			var c: int = colour.call(x, y)
			var o := (y * 128 + x) * 4
			bit[o] = c >> 16
			bit[o + 1] = (c >> 8) & 255
			bit[o + 2] = c & 255
			bit[o + 3] = 255
	var one := Image.create_from_data(128, 128, false, Image.FORMAT_RGBA8, bit)
	var out := on if on != null else Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in range(r.position.y, r.end.y, 128):
		for x in range(r.position.x, r.end.x, 128):
			out.blit_rect(one, Rect2i(0, 0, mini(128, r.end.x - x), mini(128, r.end.y - y)), Vector2i(x, y))
	return out


## Path, fence and what lies past it, all round. back: "fence", "cars", "wall".
const RAIL := 54
const BEHIND := 14              # px further out behind the goals: where the match stops a ball (MatchFlow._ball_at_stand)
const PAST := 124               # px out where the road or car park has no more edges
func surround(back: String) -> void:
	# The tarmac beyond, then the path and fence a stretch at a time, spread over the processor's cores.
	var lawn := field().grow_individual(PAST + BEHIND, PAST, PAST + BEHIND, PAST) if hz else field().grow_individual(PAST, PAST + BEHIND, PAST, PAST + BEHIND)
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)
	for r: Rect2i in [Rect2i(0, 0, w, lawn.position.y), Rect2i(0, lawn.end.y, w, h - lawn.end.y), Rect2i(0, lawn.position.y, lawn.position.x, lawn.size.y), Rect2i(lawn.end.x, lawn.position.y, w - lawn.end.x, lawn.size.y)]:
		_tiled(func(x: int, y: int): return _tarmac(x, y, back), r, img)
	d = img.get_data()
	var bits := []
	for side in 4:
		for v in range(0, along(side), 64):
			bits.append(Vector2i(side, v))
	var made := []
	made.resize(bits.size())
	var job := WorkerThreadPool.add_group_task(func(i: int): made[i] = _edge_piece(bits[i].x, bits[i].y, back), bits.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(job)
	for piece: PackedInt32Array in made:
		for k in range(0, piece.size(), 2):
			put(piece[k] % w, piece[k] / w, piece[k + 1])
	outside(96 if back == "cars" else 124)
	for side in 4:
		rail(side)


# ---- past the fence ----

## What's round a non-league ground (owner, 19 Dec: "in the grey areas put some carparks or small buildings for changing
## rooms, trees and bushes"): stretches of parked cars, brick buildings, and grass with trees or bushes, in an order of the
## club's own (place). from: px out where the grey begins. The trees and buildings are small pictures made once.
var place := 0
var outside_count := {"cars": 0, "building": 0, "trees": 0, "bushes": 0}
func outside(from: int) -> void:
	var lots := []          # [side, v, length, what]
	var hut_side := 2 if hz else 0
	var door := _door()
	for side in 4:
		var line := ends_of(side)
		var v := 0 if is_long(side) else line.x - 100      # the corners are the long sides'
		var end := along(side) if is_long(side) else line.y + 100
		var last := ""
		var n := 0
		while v < end - 40:
			var luck := Wear.hsh(place % 9973 + n * 31, side * 101 + 7)
			var what: String = ["cars", "trees", "cars", "building", "trees", "bushes", "cars", "trees"][luck % 8]
			if what == last:
				what = {"cars": "trees", "trees": "building", "building": "bushes", "bushes": "cars"}[what]
			var long: int = {"cars": 26 * (5 + (luck >> 4) % 6) + 8, "trees": 120 + (luck >> 4) % 130, "building": 150 + (luck >> 4) % 50, "bushes": 90 + (luck >> 4) % 70}[what]
			long = mini(long, end - v)
			if side == hut_side and v < door + HUT + 10 and v + long > door - HUT - 10:
				if v < door - HUT - 70:                       # up to the changing hut, then on from past it
					long = door - HUT - 10 - v
				else:
					v = door + HUT + 10
					continue
			if what == "building" and long < 130:
				what = "bushes"
			lots.append([side, v, long, what])
			outside_count[what] += 1
			v += long
			last = what
			n += 1
	# The grass, with ragged edges; then the cars; then what stands up, the far ones first.
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)
	var green := func(i: int, side: int, v: int) -> bool:   # the stretch beside is grass too
		return i >= 0 and i < lots.size() and lots[i][0] == side and lots[i][3] in ["trees", "bushes"] and (lots[i][1] == v or lots[i][1] + lots[i][2] == v)
	for i in lots.size():
		var lot: Array = lots[i]
		lot.append(green.call(i - 1, lot[0], lot[1]))
		lot.append(green.call(i + 1, lot[0], lot[1] + lot[2]))
		if lot[3] in ["trees", "bushes"]:
			var r := _lot_rect(lot[0], from, 250, lot[1], lot[1] + lot[2])
			_tiled(func(x: int, y: int): return tile[y * 128 + x], r, img)
	d = img.get_data()
	var up := []            # [y to sort by, picture, place]
	for lot in lots:
		var side: int = lot[0]
		var v0: int = lot[1]
		var v1: int = lot[1] + lot[2]
		match lot[3]:
			"trees", "bushes":
				for v in range(v0, v1):
					if (v < v0 + 10 and not lot[4]) or (v >= v1 - 10 and not lot[5]):
						for u in range(from, 250):
							var edge := int(Wear.noise(u, v0 + side * 400, 9.0, 8) * 8.0)
							var p := spot(side, u, v)
							if v < v0 + edge or v >= v1 - edge:
								put(p.x, p.y, _tarmac(p.x % 128, p.y % 128, "cars"))
							elif v == v0 + edge or v == v1 - edge - 1:
								put(p.x, p.y, mix(grass(p.x, p.y), 0x3c3c34, 0.45))
				var gap := 34 if lot[3] == "trees" else 20
				for a in range(v0 + gap / 2 + 4, v1 - gap / 2 - 2, gap):
					for b in range(from + 18, 232, gap):
						var luck := Wear.hsh(a + place % 997, b * 5 + side)
						if luck % 100 < (78 if lot[3] == "trees" else 62):
							var tree: bool = lot[3] == "trees" and (luck >> 7) % 100 < 72
							var pic := _plant(tree, (luck >> 14) % 9)
							var p := spot(side, b + (luck >> 9) % 11 - 2, a + (luck >> 12) % 13 - 6)
							up.append([p.y, pic, p - pic.get_size() / 2])
			"cars":
				for v in range(v0 + 4, v1 - 1, 26):
					for u in range(from + 7, from + 52):
						sput(side, u, v, 0xb8b8b4)
					if v + 26 < v1 and Wear.hsh(v + place % 991, side * 17) % 100 < 62:
						car(side, from + 8, v + 4, Wear.hsh(v + place % 991, side))
			"building":
				var long := mini(lot[2] - 50, 120)
				var mid := (v0 + v1) / 2
				var r := _lot_rect(side, from + 14, from + 72, mid - long / 2, mid + long / 2)
				up.append([r.end.y, _building(r.size, Wear.hsh(v0 + place % 983, side)), r.position])
				for e in [mid - long / 2 - 13, mid + long / 2 + 13]:
					for b in 3:
						var luck := Wear.hsh(e + place % 997, b * 5 + side)
						if luck % 100 < 75:
							var pic := _plant(false, (luck >> 14) % 9)
							var p := spot(side, from + 22 + b * 17, e)
							up.append([p.y, pic, p - pic.get_size() / 2])
	up.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[2].x < b[2].x))
	img = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)
	for q in up:
		img.blend_rect(q[1], Rect2i(Vector2i.ZERO, q[1].get_size()), q[2])
	d = img.get_data()


func _lot_rect(side: int, u0: int, u1: int, v0: int, v1: int) -> Rect2i:
	var a := spot(side, u0, v0)
	var b := spot(side, u1, v1 - 1)
	var r := Rect2i(mini(a.x, b.x), mini(a.y, b.y), absi(a.x - b.x) + 1, absi(a.y - b.y) + 1)
	return r.intersection(Rect2i(0, 0, w, h))


## Snow on the ground (the grass is nearly white): on the trees and roofs too.
func _snowy() -> bool:
	var c := tile[64 * 128 + 64]
	return (c >> 16) & 255 > 150 and c & 255 > 150


## A tree or bush from above, lit from the top left like the players: leaves in clumps, dark under the edge, its shadow to
## the bottom right. look: 0-8, three kinds of green in three shapes.
const LEAVES := [[0x16361a, 0x24522a, 0x35703a, 0x4f9048], [0x26401a, 0x3c5e24, 0x587e30, 0x7a9c42], [0x123020, 0x1c4630, 0x2a5e40, 0x427c56]]
static var _plants := {}
func _plant(tree: bool, look: int) -> Image:
	var key := [tree, look, _snowy()]
	if _plants.has(key):
		return _plants[key]
	var r := (15.0 + look % 3 * 2.5) if tree else (7.5 + look % 3 * 1.5)
	var size := int(r * 2.0) + 14
	var mid := Vector2(size, size) / 2.0 - Vector2(2, 2)
	var clumps := []
	var n := 9 if tree else 6
	for i in n:
		var turn := TAU * i / n + look
		clumps.append([mid + Vector2.from_angle(turn) * r * (0.58 if tree else 0.48), r * ((0.36 if tree else 0.46) + 0.1 * float(Wear.hsh(i, look) % 100) / 100.0)])
	for i in (4 if tree else 1):
		clumps.append([mid + Vector2.from_angle(TAU * i / 4.0 + look * 0.7) * r * (0.22 if tree else 0.0), r * (0.42 if tree else 0.6)])
	var greens: Array = LEAVES[look / 3]
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var p := Vector2(x, y)
			var inside := false
			var under := false
			var light := 0.0
			for c in clumps:             # the last clump over the others
				var q: Vector2 = p - c[0]
				if q.length() < c[1]:
					inside = true
					light = -(q.x + q.y) / (float(c[1]) * 1.6)
				if (q - Vector2(4, 5)).length() < c[1]:
					under = true
			if inside:
				var high := -((p - mid).x + (p - mid).y) / (r * 2.4)
				var v := light * 0.55 + high * 0.75 + (float(Wear.hsh(x / 2 + look * 9, y / 2) % 100) / 100.0 - 0.5) * 0.7
				var c: int = greens[3 if v > 0.5 else (2 if v > 0.05 else (1 if v > -0.45 else 0))]
				if key[2] and v > 0.0:
					c = 0xe4ecf4 if v > 0.3 else 0xb8c8d8
				img.set_pixel(x, y, Color8(c >> 16, (c >> 8) & 255, c & 255))
			elif under:
				img.set_pixel(x, y, Color(0, 0, 0, 0.35))
	_plants[key] = img
	return img


## A brick changing room or clubhouse: a pitched roof, and its front wall (towards the bottom of the screen) with a door
## and small windows.
func _building(size: Vector2i, luck: int) -> Image:
	var front := 13
	var tiles: int = [0x565c66, 0x8a4a38, 0x4c5a50, 0x6a5c50][luck % 4]
	var brick: int = [0x9a5440, 0xa8785a, 0xb8b0a0][(luck >> 3) % 3]
	var img := Image.create_empty(size.x + 6, size.y + 7, false, Image.FORMAT_RGBA8)
	var wide := size.x >= size.y
	var deep := size.y - front
	var snow := _snowy()
	for y in size.y + 7:
		for x in size.x + 6:
			var c := -1
			if x < size.x and y < deep:                     # the roof, its ridge the long way
				var across := y if wide else x
				var run := x if wide else y
				var half := (deep if wide else size.x) / 2
				c = mix(tiles, 0xffffff, 0.14) if across < half else mix(tiles, 0x000000, 0.16)
				if across % 5 == 4: c = mix(c, 0, 0.16)
				elif (run + across / 5 * 4) % 8 == 0: c = mix(c, 0, 0.1)
				if snow: c = 0xe8eef4 if across < half else 0xc8d4e0
				if absi(across - half) < 1: c = mix(tiles, 0xffffff, 0.35)
				if x == 0 or y == 0 or x == size.x - 1: c = mix(tiles, 0, 0.45)
				if y >= deep - 2: c = 0xd8d8d4 if y == deep - 2 else 0x8c8c88      # the gutter
			elif x > 0 and x < size.x - 1 and y >= deep and y < size.y:      # the front
				var k := y - deep
				c = mix(brick, 0, 0.18) if k % 3 == 2 or (x + (k / 3) % 2 * 3) % 6 == 0 else brick
				if k < 2: c = mix(c, 0, 0.35)
				var m := size.x / 2
				if absi(x - m) < 5 and k > 1: c = 0x2c4a6c if absi(x - m) < 4 else 0xe0e0dc
				elif absi(x - m) > 9 and x > 5 and x < size.x - 6 and (absi(x - m) - 10) % 18 < 10 and k in range(3, 9):
					c = 0xe0e0dc if (absi(x - m) - 10) % 18 in [0, 9] or k in [3, 8] else 0x2c3c4c
			if c >= 0:
				img.set_pixel(x, y, Color8(c >> 16, (c >> 8) & 255, c & 255))
			elif x > 5 and y > 6:
				img.set_pixel(x, y, Color(0, 0, 0, 0.35))
	return img


static func _tarmac(x: int, y: int, back: String) -> int:
	return mix(0x56585e if back == "cars" else 0x5a5c60, 0x4a4c52 if back == "cars" else 0x4c4e52, float(Wear.hsh(x, y) % 100) / 100.0)


func _edge_piece(side: int, v0: int, back: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	var line := ends_of(side)
	var less := BEHIND if is_long(side) else 0      # the other sides' rail is this much further out
	for v in range(v0, mini(v0 + 64, along(side))):
		var from := maxi(RAIL + 3, maxi(line.x - 1 - v, v - line.y) - less)    # mitred corners
		for u in range(from, PAST):
			var p := spot(side, u, v)
			var edge := int(Wear.noise(p.x, p.y, 7.0, 3) * 5.0)
			var c := -1
			if u < 92:          # a trodden path: gravel or old flags
				if u > 57 + edge / 2 and u < 90 - edge:
					c = [0x8c8474, 0x7e7668, 0x989082, 0x857c6c][Wear.hsh(p.x, p.y) % 4]
					if Wear.noise(p.x, p.y, 16.0, 5) > 0.72:
						c = mix(c, 0x5c5648, 0.4)
			elif back == "fence":
				var k := u - 112
				if k >= 0 and k < 12:
					c = 0x7a5a38 if v % 6 < 5 else 0x4a3420
					if k == 0: c = 0x3c2a1a
					if k == 11: c = 0x9c7a50
					if v % 48 < 3: c = 0x5c4228
				elif k > -5:
					c = mix(grass(p.x, p.y), 0x14300e, 0.45)
			elif u > 96 + edge:
				c = _tarmac(p.x % 128, p.y % 128, back)
			if c >= 0:
				out.append(p.y * w + p.x)
				out.append(c)
	return out


## A parked car from above, its bonnet towards the pitch or, three in ten, backed in (owner, 19 Dec: "make some of the cars look
## different and add the odd van or mini bus"): saloons, hatchbacks, estates, sports cars with a stripe, pick-ups, vans and
## minibuses, by luck r.
const PAINT := [0xb02c28, 0x2c4c94, 0xc8c8cc, 0x3a3c42, 0x2e6e4c, 0x8e9098, 0xd2b23c, 0x6a88a8, 0x7a2438, 0xe0e0dc, 0xc86a28, 0x1e2e50, 0xa89878, 0x4a8a96]
const VAN_PAINT := [0xe4e4e0, 0xe4e4e0, 0xe4e4e0, 0x3a5c94, 0xb8bcc0, 0xa83430]
const GLASS := 0x22303e
static func vehicle(r: int) -> String:
	var n := (r >> 5) % 100
	for q in [["van", 7], ["minibus", 11], ["pickup", 17], ["sports", 26], ["estate", 43], ["hatch", 66]]:
		if n < int(q[1]): return q[0]
	return "saloon"


func car(side: int, u0: int, v0: int, r: int) -> void:
	var kind := vehicle(r)
	var big := kind in ["van", "minibus"]
	var long: int = {"van": 45, "minibus": 52, "hatch": 34, "sports": 37, "estate": 42, "pickup": 43}.get(kind, 40)
	var wide := 21 if big else 19
	var paint: Array = VAN_PAINT if big else PAINT
	var c: int = paint[(r >> 12) % paint.size()]
	var backed := (r >> 17) % 10 < 3 and kind != "minibus"
	var end := long - 1
	var edge := wide - 1
	if big: v0 -= 1
	for u in long:
		for v in wide:
			if (u in [0, end] and (v < 2 or v > edge - 2)) or (u in [1, end - 1] and v in [0, edge]): continue
			var k := c
			var mid := v > 1 and v < edge - 1            # between the sides
			var flank := v in [1, 2, edge - 2, edge - 1]
			if u in [0, end] or v in [0, edge]: k = mix(c, 0, 0.55)
			elif u == 1 and v in [2, 3, edge - 3, edge - 2]: k = 0xf4ecc0
			elif u == end - 1 and v in [2, 3, edge - 3, edge - 2]: k = 0xa02820
			else:
				var shine := GLASS if v != 5 else 0x6a8298
				match kind:
					"van":                                    # a short bonnet, a windscreen, then plain roof with ribs
						if mid and u in [6, 7, 8, 9]: k = shine
						elif flank and u in [11, 12, 13, 14]: k = 0x2a3a48
						elif u == 16: k = mix(c, 0, 0.3)
						elif u > 16 and (u - 17) % 7 == 6 and mid: k = mix(c, 0, 0.12)
						elif v == 4: k = mix(c, 0xffffff, 0.35)
					"minibus":                                # windows down both sides, two roof hatches, a stripe
						if mid and u in [3, 4, 5, 6]: k = shine
						elif mid and u in [end - 4, end - 3]: k = GLASS
						elif flank and u > 8 and u < end - 5: k = 0x2a3a48 if (u - 9) % 8 < 6 else c
						elif v in [8, 9, 11, 12] and u > 8 and u < end - 6: k = seat_colour if c != seat_colour else 0xe4e4e0
						if u in range(16, 22) and v in range(7, 14) or u in range(32, 38) and v in range(7, 14):
							k = 0xb0b4b8 if u in [16, 21, 32, 37] or v in [7, 13] else 0x888c92
					"pickup":                                 # a cab, then an open bed
						if mid and u in [11, 12, 13]: k = shine
						elif flank and u in [15, 16, 17, 18]: k = 0x2a3a48
						elif mid and u in [20, 21]: k = GLASS
						elif u > 23 and u < end - 1 and v > 2 and v < edge - 2: k = 0x2c2c30 if u % 4 else 0x3c3c42
						elif v == 3: k = mix(c, 0xffffff, 0.35)
					_:
						var front: int = {"hatch": 9, "sports": 14}.get(kind, 11)
						var back: int = {"hatch": 29, "estate": 37, "sports": 27}.get(kind, 28)
						if mid and (u >= front and u < front + (3 if kind == "sports" else 4) or u >= back and u < back + (2 if kind != "saloon" else 3)): k = shine
						elif flank and u > front + 3 and u < back: k = 0x2a3a48 if kind != "estate" or (u - front) % 9 != 8 else c
						elif kind == "sports" and v in [8, 10]: k = 0xf0f0ec if c != 0xe0e0dc and c != 0xc8c8cc else 0x2c4c94
						elif kind == "estate" and v in [4, edge - 4] and u > front + 4 and u < back - 1: k = mix(c, 0, 0.45)   # roof rails
						elif v == 3: k = mix(c, 0xffffff, 0.35)
			sput(side, u0 + (end - u if backed else u), v0 + v, k)
	for u in range(2, long): for v in [wide, wide + 1]:
		var p := spot(side, u0 + u, v0 + v); put(p.x, p.y, mix(at(clampi(p.x, 0, w - 1), clampi(p.y, 0, h - 1)), 0, 0.35))

func rail(side: int) -> void:
	var line := ends_of(side)
	var far := RAIL + (BEHIND if is_long(side) else 0)
	for v in range(line.x - far, line.y + far):
		for u in 2:
			sput(side, RAIL + u, v, 0xf0f0ec if u == 0 else 0xb4b4b0)
			var p := spot(side, RAIL - 1 - u, v)
			put(p.x, p.y, mix(at(p.x, p.y), 0x0a2808, 0.4))
		if posmod(v - line.x, 24) < 3:
			for u in 5:
				sput(side, RAIL - 1 + u, v, 0xffffff if u < 4 else 0x9a9a96)

## A roofless stand: rows of seats from v0 to v1 along, speckled for the animated crowd. tatty: the odd seat is broken
## or gone (mask 3), bare steps in its place.
const DEAD := 9                 # in 100
func stand(side: int, v0: int, v1: int, rows: int, tatty := false, wall := 0x9a9a94) -> void:
	var u0 := RAIL + 8
	var row := 8 if rows > 1 else 12   # one row alone needs the room for its fans
	for v in range(v0, v1):
		var edge := v < v0 + 3 or v >= v1 - 3
		for u in range(u0 - 2, u0 + rows * row + 4):
			var k := u - u0
			var c: int
			if k < 0: c = 0xc4c4bc if k == -2 else 0x7c7c76
			elif k >= rows * row: c = 0x3c3c40 if k == rows * row + 3 else (0xc8c8c2 if k == rows * row else wall)
			elif edge: c = wall
			elif (v - v0) % 96 > 88: c = 0x8a8a84 if k % 4 else 0x66665f
			else:
				c = SPECK[Wear.hsh(u, v) % 4]
				var p := spot(side, u, v)
				mask[p.y * w + p.x] = 2 if is_long(side) else 1
				var place := (v - v0 - 3) / SEAT
				var luck := Wear.hsh(place * 7 + side, k / row + 31) % 100
				if tatty and luck < DEAD and (v0 + 3 + (place + 1) * SEAT) < v1 - 3:
					mask[p.y * w + p.x] = 3
					c = _dead_seat((v - v0 - 3) % SEAT, k % row, luck < DEAD / 2)
			sput(side, u, v, c)


## Where a seat was: the step and its two bolts, or (broken) the seat hanging off one of them.
const SEAT := 9                 # px along
func _dead_seat(a: int, b: int, broken: bool) -> int:
	var c := 0x2a2a30 if b > 0 else 0x45454f
	if broken and a > 0 and a < 8 and absi(b - 2 - a / 2) < 2:
		return mix(seat_colour, 0, 0.45 if b - 2 - a / 2 > 0 else 0.15)
	return 0x9a9aa0 if b == 4 and a in [2, 6] else c


## The players' way out: a brick changing hut with a dark doorway by halfway, its path, and a gap in the rail,
## where the original's tunnel is (the players come out of it and go back in: MatchFlow.tunnel_shade).
const HUT := 44                 # half its length
func _door() -> int:
	var line := ends_of(2 if hz else 0)
	return (line.x + line.y) / 2 + (5 if hz else -5)   # between the two lines of players
func hut(side: int) -> void:
	var m := _door()
	for v in range(-HUT, HUT):
		for u in range(8, 116):
			var p := spot(side, u, m + v)
			var c := at(p.x, p.y)
			if u < 70:          # the path from the pitch, through the rail
				if absi(v) < 24 and u > 14: c = [0x8c8474, 0x7e7668, 0x989082, 0x857c6c][Wear.hsh(p.x, p.y) % 4]
				elif absi(v) in [24, 25] and u > RAIL - 4: c = 0xe4e4e0 if absi(v) == 24 else 0x9a9a96
				else: continue
			elif u < 84:        # the front wall and the doorway
				c = 0x9a5440 if (v + (3 if (u / 3) % 2 else 0)) % 7 != 0 and u % 3 != 0 else 0x7c4232
				if absi(v) < 23: c = 0x14141a if absi(v) < 21 else 0xe0e0dc
				elif absi(v) in range(28, 38) and u in range(74, 81): c = 0x2c3c4c if absi(v) != 33 else 0xe0e0dc
			else:               # the roof, felt with a light edge
				c = [0x50545c, 0x484c54, 0x4c5058, 0x444850][Wear.hsh(p.x, p.y) % 4]
				if u < 87 or absi(v) > 41: c = 0xb8bac0
				elif (u - 84) % 9 == 0: c = 0x3a3e46
			put(p.x, p.y, c)


## A non-league ground, seats all round (owner, 19 Dec: "not have the standing people use this stand at the side and
## back"), in no more than a few rows and with no roofs. look: "best", or "little" ("just 1 or 2 rows and the odd
## broken or missing seat").
func village(img: Image, horizontal: bool, look: String, club := "") -> void:
	is_village = true
	place = absi(hash(club.to_upper() + " outside"))
	open(img, horizontal)
	clear()
	var A := 2 if hz else 0      # the dugouts' side
	var B := 3 if hz else 1
	var top := 1 if hz else 2
	var bottom := 0 if hz else 3
	var little := look == "little"
	var m := _door()
	var rows := [1, 2, 2, 1] if little else [4, 5, 4, 4]      # A, B, top, bottom
	surround("cars" if little else "fence")
	stand(A, ends_of(A).x + 60, m - HUT - 16, rows[0], little)
	stand(A, m + HUT + 16, ends_of(A).y - 60, rows[0], little)
	stand(B, ends_of(B).x + 60, ends_of(B).y - 60, rows[1], little)
	stand(top, ends_of(top).x + 60, ends_of(top).y - 60, rows[2], little)
	stand(bottom, ends_of(bottom).x + 60, ends_of(bottom).y - 60, rows[3], little)
	hut(A)


# ---- the league's grounds: stands behind the goals ----

func _roof_colour(t: int, run: int, deep: int, rusty: bool, tint: int) -> int:
	if t == 0:
		return 0x303038
	if t <= 2:
		return 0xd0d4dc if ground.roof_style != "white" else 0x40444c
	var c: int = ground.SHEET[run % 4]
	match ground.roof_style:
		"colour": c = mix(tint, c, 0.35)
		"white": c = 0xb4b8c0 if run % 18 < 2 else (0xeceef2 if run % 18 < 9 else 0xdcdfe5)
		_:
			if run % 96 < 2:
				c = 0x484c55
	c = ground._weather_roof(c, deep, run) if rusty else c
	return ground.snowed(c, deep, run) if ground.snow else c


## How a stand's rows of seats bend round its corners, for V2Crowd.band: which 0 and 1 the side stands, 2 and 3 those behind
## the goals; back: its front row is at the top of its band, `deep` high.
var angled := false
var corner_parts := {}
var corner_r := CORNER_BIG
var fronts := [0, 0]       # the side stands' (ground.fronts)
var depths := [0, 0]       # and their seats, px deep to the roof
func curve(which: int, back: bool, deep: int) -> Vector3:
	var r := corner_r
	var line := OUTER.end - 1 - (FE - r)          # where the curve's centre is, from the picture's edge past a goal
	var low := -1e6
	var high := 1e6
	var mid := 0.0
	if which < 2:
		var ends: Array = [[Stadiums.Part.NW, Stadiums.Part.SW], [Stadiums.Part.NE, Stadiums.Part.SE]][which]
		if corner_parts.has(ends[int(hz)]): low = line
		if corner_parts.has(ends[int(not hz)]): high = (w if hz else h) - 1 - line
		mid = fronts[which] + r - 1
	else:
		if corner_parts.has([Stadiums.Part.NW, Stadiums.Part.SW][which - 2]): low = fronts[0] + r - 1
		if corner_parts.has([Stadiums.Part.NE, Stadiums.Part.SE][which - 2]): high = (h if hz else w) - fronts[1] - r
		mid = line
	return Vector3(low, high, deep - 1 - mid if back else mid)


## The grass inside the stands, as the match draws it (world px, the field's corner at 0, 0), for the stand's shadow.
func grass_shape() -> PackedVector2Array:
	var wide := Vector2(1392, 912) if hz else Vector2(912, 1392)
	var side := [224.0 - fronts[0] - 3.0, 224.0 - fronts[1] - 3.0]      # out from the left (top) and right (bottom) touchlines
	var end := FE - 3.0
	var box := Rect2(-end, -side[0], wide.x + end * 2.0, wide.y + side[0] + side[1]) if hz else Rect2(-side[0], -end, wide.x + side[0] + side[1], wide.y + end * 2.0)
	# The corners in turn from the top left, clockwise on the screen.
	var P := Stadiums.Part
	var turns: Array = [P.SW, P.NW, P.NE, P.SE] if hz else [P.NW, P.NE, P.SE, P.SW]
	var out := PackedVector2Array()
	for i in 4:
		var joined: bool = corner_parts.has(turns[i])
		var r := corner_r if joined else NO_CORNER
		var at: Vector2 = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)][i]
		var mid: Vector2 = at + [Vector2(r, r), Vector2(-r, r), Vector2(-r, -r), Vector2(r, -r)][i]
		var cut := angled and joined
		for n in (2 if cut else 9):
			var a := PI + PI / 2.0 * i + ((PI / 8.0 + PI / 4.0 * n) if cut else PI / 2.0 * n / 8.0)
			out.append(mid + Vector2.from_angle(a) * (r / cos(PI / 8.0) if cut else r))
	return out


## The stands' seats from the grass to the roofs' edge (world px, as grass_shape), for the stand's shadow over the fans.
func seats_shape() -> PackedVector2Array:
	var wide := Vector2(1392, 912) if hz else Vector2(912, 1392)
	var P := Stadiums.Part
	var turns: Array = [P.SW, P.NW, P.NE, P.SE] if hz else [P.NW, P.NE, P.SE, P.SW]
	var out := PackedVector2Array()
	for i in 4:
		var right: bool = i == 1 or i == 2
		var low: bool = i >= 2
		var near := int(low if hz else right)                # the side stand here, and the end stand (_league_row's)
		var end := int(not right) if hz else int(low)
		var side_seats: float = depths[near]
		var joined: bool = corner_parts.has(turns[i])
		var r: float = corner_r if joined else NO_CORNER
		var side_mid: float = 224.0 - fronts[near] - r       # the curve's middle, out from the touchline and past the goal line
		var end_mid: float = FE - r
		var past := Vector2(end_mid, side_mid) if hz else Vector2(side_mid, end_mid)
		var mid := Vector2(wide.x + past.x if right else -past.x, wide.y + past.y if low else -past.y)
		for n in 9:
			var way := Vector2.from_angle(PI + PI / 2.0 * i + PI / 2.0 * n / 8.0)
			var t := absf(atan2(absf(way.x), absf(way.y)) if hz else atan2(absf(way.y), absf(way.x))) / (PI / 2.0)   # 0 the side's end of the curve, 1 the end stand's
			var deep := r + lerpf(side_seats, end_seats[end], t)
			var flat := way.abs()
			out.append(mid + way * deep / (maxf(maxf(flat.x, flat.y), (flat.x + flat.y) / 1.41421) if angled and joined else 1.0))
	return out


## Whether the stand at the sunny side ends in the open at its sunny end: the bottom left corner of the picture.
func sunny_gap() -> bool:
	return not corner_parts.has(Stadiums.Part.SE if hz else Stadiums.Part.SW)


## The curve's radius at the two ends of the stand that casts the shadow, the sunny (bottom left) one first; 0: an open corner.
func shadow_bends() -> Array:
	var P := Stadiums.Part
	return ([P.SE, P.NE] if hz else [P.SW, P.NW]).map(func(p): return corner_r if corner_parts.has(p) else 0.0)


## g: the ground (v2_ground.gd, after apply()); parts: what stands where (Stadiums.parts).
func league(img: Image, horizontal: bool, g, parts: Dictionary, p_style := "round") -> void:
	ground = g
	style = p_style
	angled = style == "angled"
	corner_r = CORNER_BIG if g.kind == g.Kind.STADIUM else CORNER_SMALL
	fronts = [g.fronts[0], g.fronts[1]]
	depths = [g.fronts[0] - g.roofs[0], g.fronts[1] - g.roofs[1]]
	for k in parts.corners:
		corner_parts[k] = true
	open(img, horizontal)
	# Every row or column past the goal lines on its own, spread over the processor's cores.
	var rows := []
	for y in h:
		if hz or y < OUTER.end + 40 or y >= h - OUTER.end - 40:
			rows.append(y)
	var made := []
	made.resize(rows.size())
	var seats := maxi(maxi(g.fronts[0] - g.roofs[0], g.fronts[1] - g.roofs[1]), 40)
	for e in 2:
		var part: int = Stadiums.Part.N if e == 0 else Stadiums.Part.S
		end_seats[e] = seats + (NEW_SEATS if parts.fresh.has(part) else 0)
	var job := WorkerThreadPool.add_group_task(func(i: int): made[i] = _league_row(rows[i], parts), rows.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(job)
	for i in rows.size():
		var y: int = rows[i]
		var out: PackedInt32Array = made[i]
		for k in range(0, out.size(), 2):
			var o: int = y * w + (out[k] >> 2)
			mask[o] = out[k] & 3
			var c := out[k + 1]
			o *= 4
			d[o] = c >> 16
			d[o + 1] = (c >> 8) & 255
			d[o + 2] = c & 255
			d[o + 3] = 255


## A ground's corners (owner, 19 Dec: "use a b and c, i like the curve and straight, most big clubs can use curve"), by the
## club's name: "round" (the curve with three flights of stairs), "open" (the curve with two) or "angled" (straight across).
static func corner_style(club: String, big: bool) -> String:
	for q in OS.get_cmdline_user_args():   # screenshots
		if q.begins_with("--corner="): return q.get_slice("=", 1)
	if club.to_upper() in Stadiums.CURVED: return "round"
	if club.to_upper() in Stadiums.STRAIGHT: return "angled"
	var luck := (hash(club.to_upper() + " corner style") & 0x7fffffff) % 100
	if luck < (15 if big else 45): return "angled"
	return "round" if luck % 2 == 0 else "open"


var style := "round"
## One row of the picture: [x * 4 + its mask, colour, ...] for each pixel changed.
func _league_row(y: int, parts: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	var big: bool = ground.kind == ground.Kind.STADIUM
	var tint: int = ground.club_colour.to_rgba32() >> 8
	var tiers: int = ground.tiers if big else 1
	var aw := h if hz else w
	var bw := w if hz else h
	var spans := [Vector2i(0, OUTER.end + 40), Vector2i(w - OUTER.end - 40, w)] if hz else [Vector2i(0, w)]
	for span: Vector2i in spans:
		for x in range(span.x, span.y):
			# across: px out from the nearer touchline; past: px past the nearer goal line.
			var a := y if hz else x
			var b := x if hz else y
			var near := 0 if a < aw / 2 else 1
			var across := (223 - a) if near == 0 else a - (aw - 224)
			var first_end := b < bw / 2
			var past: int = OUTER.end - 1 - b if first_end else b - (bw - OUTER.end)
			# The end: 0 the top of the upright view (the right of the view across), 1 the other.
			var end := int(first_end == hz)
			var corner: int = [[Stadiums.Part.NW, Stadiums.Part.SW], [Stadiums.Part.NE, Stadiums.Part.SE]][near][end]
			var joined: bool = parts.corners.has(corner)
			var r := (CORNER_BIG if big else CORNER_SMALL) if joined else NO_CORNER
			var qy := past - (FE - r)
			if qy <= 0.0:
				continue
			var qx: float = across - (float(224 - ground.fronts[near]) - r)
			if across < 0 and past < FE - 2:
				continue
			var k := 0.0
			var t := 1.0
			var run := a
			if qx <= 0.0:
				k = past - FE
			else:
				k = (maxf(maxf(qx, qy), (qx + qy) / 1.41421) if angled and joined else Vector2(qx, qy).length()) - r
				t = atan2(qy, qx) / (PI / 2.0)
				run = int(t * (PI / 2.0) * (r + 70.0)) + 1000
			# The dark strip along the front of a side stand goes on round its corner, narrower and fading into the end stand's
			# (owner, 22 Dec: "still seeing the right angle shadow ... should be curve"): copied from the straight beside it.
			if qx > 0.0 and k < -2.0:
				var kk := int(floor(k * lerpf(1.0, 1.9, t)))
				if kk >= -STRIP:
					var out_at: int = 224 - ground.fronts[near] + kk
					var along: int = int(FE - r) - 1 - int(t * PI / 2.0 * r) % 48
					var sa: int = 223 - out_at if near == 0 else aw - 224 + out_at
					var sb: int = OUTER.end - 1 - along if first_end else bw - OUTER.end + along
					var strip := at(sb, sa) if hz else at(sa, sb)
					out.append(x << 2 | 3)
					out.append(mix(strip, mix(grass(x, y), 0x0a2808, 0.35), smoothstep(0.55, 1.0, t)))
					continue
			if k < -9.0 or (qx > 0.0 and k < -2.0):
				if across > 63:
					out.append(x << 2)
					out.append(grass(x, y))
				continue
			var ki := int(floor(k))
			var c: int
			var who := 3
			if qx > 0.0 and not joined and ki >= 0:
				# An open corner: the stands' end walls, and tarmac between them.
				c = mix(0x5c5e64, 0x505258, float(Wear.hsh(x, y) % 100) / 100.0)
				var wall := minf(qx if past >= FE else 99.0, qy if across >= 224 - ground.fronts[near] else 99.0)
				if wall < 4.0:
					c = 0x303038 if wall < 1.0 else (0xb4b6bc if wall < 3.0 else 0x7c8088)
				elif wall < 10.0:
					c = mix(c, 0x101014, 0.4)
			elif ki < -2:
				c = mix(grass(x, y), 0x0a2808, 0.35)
			elif ki < 0:
				c = 0xd0d4dc if ki == -2 else 0x7c8088
			else:
				var side_seats: int = ground.fronts[near] - ground.roofs[near]
				var seats := int(lerpf(side_seats, end_seats[end], t))
				if ki < seats:
					# The corner's stairs, up from the pitch between its blocks; the straight's are the crowd shader's.
					var aisle := 99.0
					if qx > 0.0:
						for g: float in ([0.25, 0.5, 0.75] if style != "open" else [0.25, 0.75]):
							aisle = minf(aisle, absf(t - g) * PI / 2.0 * Vector2(qx, qy).length())
					c = SPECK[Wear.hsh(x, y) % 4]
					who = 1 if t > 0.5 else 2
					if aisle < 3.5:
						c = 0x74767e if ki % 5 == 0 else (0x303038 if aisle > 2.6 else 0x50525a)
						who = 3
					for q in range(1, tiers):
						var wall: int = ki - int(seats * (1.0 - float(ground.TIER_WALLS[tiers][q - 1])))
						if wall >= 0 and wall < 6:
							c = 0xd0d4dc if wall == 0 else (0x303038 if wall == 5 else tint)
							who = 3
				else:
					var fresh: bool = parts.fresh.has(corner if qx > 0.0 else (Stadiums.Part.N if end == 0 else Stadiums.Part.S))
					c = _roof_colour(ki - seats, run, ki, ground.weathered and not fresh, tint)
			out.append(x << 2 | who)
			out.append(c)
	return out


# ---- the grass ----

## The pitch's worn patches and bumpy spots (v2_pitch.gd, setup_worn), where they change the ball.
func pitch(wear) -> void:
	if wear.look == "":
		for s in wear.spots:          # bumpy spots alone
			var f := field().position
			var mid := Vector2i(f.x + 1391 - int(s[0].y), f.y + int(s[0].x)) if hz else f + Vector2i(s[0])
			var far := int(s[1]) + 1
			for y in range(mid.y - far, mid.y + far):
				for x in range(mid.x - far, mid.x + far):
					var c := _worn(x, y, wear)
					if c >= 0:
						put(x, y, c)
		return
	# How worn each place is, every 3 px, and the pixels between from those (the picture is 1.5 million).
	var area := field().grow(51)
	var small := Vector2i(area.size / 3) + Vector2i.ONE
	var parts := []
	parts.resize(small.y)
	var job := WorkerThreadPool.add_group_task(func(i: int): parts[i] = _wear_row(i, small.x, area, wear), small.y, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(job)
	var values := PackedFloat32Array()
	for row: PackedFloat32Array in parts:
		values.append_array(row)
	var map := Image.create_from_data(small.x, small.y, false, Image.FORMAT_RGF, values.to_byte_array())
	map.resize(small.x * 3, small.y * 3, Image.INTERPOLATE_BILINEAR)
	_map = map.get_data().to_float32_array()
	_map_w = small.x * 3
	_map_at = area.position
	var made := []
	made.resize(area.size.y)
	job = WorkerThreadPool.add_group_task(func(i: int): made[i] = _worn_row(area.position.y + i, area, wear), made.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(job)
	for piece: PackedInt32Array in made:
		for k in range(0, piece.size(), 2):
			var o := piece[k] * 4
			var c := piece[k + 1]
			d[o] = c >> 16
			d[o + 1] = (c >> 8) & 255
			d[o + 2] = c & 255
	_map.clear()


var _map := PackedFloat32Array()      # [how worn, how bare (dry pitches)] for each pixel of the pitch
var _map_w := 0
var _map_at := Vector2i.ZERO
func _field(x: int, y: int) -> Vector2:
	return Vector2(y - OUTER.long, 1391 - (x - OUTER.end)) if hz else Vector2(x - OUTER.long, y - OUTER.end)


func _wear_row(row: int, across: int, area: Rect2i, wear) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in across:
		var f := _field(area.position.x + i * 3 + 1, area.position.y + row * 3 + 1)
		out.append(Wear.worn(f, wear.look))
		out.append(Wear.bare(f, wear.look))
	return out


func _worn_row(y: int, area: Rect2i, wear) -> PackedInt32Array:
	var out := PackedInt32Array()
	var m := ((y - _map_at.y) * _map_w + area.position.x - _map_at.x) * 2
	var near: Array = wear.spots.filter(func(s): return hz or absf(y - OUTER.end - s[0].y) < s[1] + 1.0)
	for x in range(area.position.x, area.end.x):
		# Grass that isn't worn is left alone, but for the lines and the bumpy spots.
		if _map[m] > 0.08 or not near.is_empty() or d[(y * w + x) * 4] > 180:
			var c := _worn(x, y, wear, _map[m], _map[m + 1])
			if c >= 0:
				out.append(y * w + x)
				out.append(c)
		m += 2
	return out


const EARTH := [0x8a6a44, 0x7a5c3a, 0x98784e, 0x6e5232]
const MUD := [0x6b5339, 0x604933, 0x765c41, 0x594430]     # a little lighter (the owner chose, 19 Dec)
const BAKED := [0x836746, 0x785c40, 0x8c704e, 0x6e563b]   # the muddy pitch's patches on a dry day, dried hard
const STRAW := [0xa8a04c, 0x98923e, 0xb4ac5c, 0x8a8a3a]
## A worn pixel's colour, -1 to leave it. Only grass and the lines change, so on snow nothing does.
func _worn(x: int, y: int, wear, wr := 0.0, bare := 0.0) -> int:
	var c := at(x, y)
	var green: bool = ((c >> 8) & 255) > ((c >> 16) & 255) + 20 and ((c >> 8) & 255) > (c & 255) + 20
	var light: bool = (c >> 16) & 255 > 180
	if not green and not light:
		return -1
	var look: String = wear.look
	var gr := float(Wear.hsh(x, y) % 1000) / 1000.0
	if light:
		return mix(c, grass(x, y), 0.55) if look != "" and gr < 0.12 + maxf(wr, 0.0) * 0.6 else -1
	var was := c
	var m: float = wear.bump_at(_field(x, y))
	if m > 0.0:   # little tufts and hollows, only just to be seen (owner, 19 Dec)
		var e := Wear.noise(x, y, 7.0, 1) - Wear.noise(x + 2, y + 2, 7.0, 1)
		if absf(e) > 0.07:
			c = mix(c, 0xb8d870 if e < 0.0 else 0x103c10, 0.15 * minf(m * 2.2, 1.0))
	if look != "":
		var t := clampf((wr - 0.08) * 2.6, 0.0, 1.0)
		if look == "dry":
			if t * 0.85 > gr:
				c = mix(c, STRAW[Wear.hsh(x, y + 9) % 4], 0.75)
			if bare + (gr - 0.5) * 0.06 > 0.0:
				c = (MUD if wear.wet else EARTH)[Wear.hsh(x + 5, y) % 4]
		else:
			if t > 0.0 and t * 1.1 > gr * 0.8:
				c = mix(c, 0x8c8a40, 0.5)
			if t > 0.25 and (t - 0.25) * 1.5 > gr:
				c = (MUD if wear.wet else (BAKED if look in ["muddy", "busy"] else EARTH))[Wear.hsh(x + 5, y) % 4]
	return c if c != was else -1


func done() -> Image:
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)
