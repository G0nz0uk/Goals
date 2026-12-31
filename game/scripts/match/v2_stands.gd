extends RefCounted
## v2 (owner, 19 Dec: "i just saw fans behind the goal, we need this on all stadiums"; "the corners you would
## never have the fans like that ... it would curve and join up with the other stand"; "some stadiums can also
## not have corners as this is an upgrade"; and, for the English Cup's non-league clubs, "a very small stadium":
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
const Forest := preload("res://scripts/match/v2_forest.gd")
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
	return tile[(y % 128) * 128 + x % 128] if not is_village or lawn.has_point(Vector2i(x, y)) else rough(x, y)


## Grass that isn't the pitch's: no mowing stripes (the owner, 31 Dec: "stripy pitches carry on outside the pitch into the stands area or
## woods and should not"). The stripes stop at a non-league ground's rail (lawn).
func rough(x: int, y: int) -> int:
	return plain[(y % 128) * 128 + x % 128]
var plain := PackedInt32Array()
var lawn := Rect2i()


## tile without its stripes: the darker one (64 px of the 128) twice over, the second time moved along so that it doesn't repeat so soon.
## A pitch with no stripes is left as it is.
const STRIPE_SHOWS := 5.0      # how much lighter (of 255) one half is than the other
func _make_plain() -> void:
	plain = tile.duplicate()
	var light := PackedFloat32Array()      # each line across the stripes
	light.resize(128)
	for y in 128:
		for x in 128:
			var c := tile[y * 128 + x]
			light[x if hz else y] += ((c >> 16 & 255) + (c >> 8 & 255) + (c & 255)) / 384.0
	var best := INF
	var most := -INF
	var from := 0
	for s in 128:
		var sum := 0.0
		for i in 64:
			sum += light[(s + i) % 128] / 64.0
		most = maxf(most, sum)
		if sum < best:
			best = sum
			from = s
	if most - best < STRIPE_SHOWS:
		return
	for y in 128:
		for x in 128:
			var across := x if hz else y
			var along := ((y if hz else x) + (across / 64) * 37) % 128
			var line := (from + across % 64) % 128
			plain[y * 128 + x] = tile[along * 128 + line] if hz else tile[line * 128 + along]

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
	# A plain piece of the pitch, for grass anywhere else: each pixel where it falls in the picture's own 128 px, so that Wembley's and the
	# dry pitch's stripes go on over the lines (the owner, 29 Dec: "pitch patterns don't line up when over the lines": they were 16 px out).
	var from := Vector2i(400, 500) + off if not hz else Vector2i(500, 400) + off
	tile.resize(128 * 128)
	for y in 128:
		for x in 128:
			tile[(from.y + y) % 128 * 128 + (from.x + x) % 128] = at(from.x + x, from.y + y)
	_make_plain()
	var rail_at_ends := Vector2i(RAIL + BEHIND, RAIL) if hz else Vector2i(RAIL, RAIL + BEHIND)
	lawn = field().grow_individual(rail_at_ends.x, rail_at_ends.y, rail_at_ends.x, rail_at_ends.y)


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

## Everything past the lines back to grass, striped as the pitch is as far as the rail.
func clear() -> void:
	var inner := field().grow(3)      # with the lines
	var pitch_only := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d).get_region(inner)
	var all := _tiled(func(x: int, y: int): return plain[y * 128 + x], Rect2i(0, 0, w, h), null)
	_tiled(func(x: int, y: int): return grass(x + lawn.position.x, y + lawn.position.y), lawn, all)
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
	fenced = back == "fence"
	outside(96 if back == "cars" else 124)
	for side in 4:
		rail(side)


# ---- past the fence ----

## What's round a non-league ground (owner, 19 Dec: "in the grey areas put some carparks or small buildings for changing
## rooms, trees and bushes"): stretches of parked cars, brick buildings, and grass with trees or bushes, in an order of the
## club's own (place). from: px out where the grey begins. The trees and buildings are small pictures made once.
var place := 0
var bushes := 0             # in the meadow (V2Country, tests)
var outside_count := {"cars": 0, "building": 0, "trees": 0, "bushes": 0}
var wood := ""             # the wood round it (v2_forest.gd WOODS), or none
var wood_trees := []       # [kind, size, look] of each of its trees
var wood_at := PackedVector2Array()   # and where they stand (world px, the field's corner at 0, 0), for the falling leaves
const Season := preload("res://scripts/match/v2_season.gd")
var way_at := PackedVector2Array()   # places on the paths out and in the car parks, for somebody to stand (v2_hidden.gd)
const WAY := 56                 # px: the way out through a wood, its verges with it
const Country := preload("res://scripts/match/v2_country.gd")
var trail := PackedVector2Array()      # the dog walkers' path, a place every 5 px, from the pitch (v2_country.gd)
var trail_open := [false, false]       # whether each end of it is off the picture
var hill_at := Vector2.ZERO
var bench_at := Rect2i()               # (tests)
## Where a path comes through the fence ("this looks wrong", the owner of a path that stopped on it): a gap, two posts and a gate. hinge 0: it
## is shut (the owner, 29 Dec: "maybe close this"), the dog walkers' path to it; -1 or 1: swung right back against the fence on that post, for the fans' way home
## ("odd placed ... door": open at a right angle it lay across the path).
var fenced := false
var gate_at := []            # [side, v, hinge]
var peep_at := []            # [side, v, his feet from the pitch, the way he looks]: a hole in the fence (_break_fence)
const GATE := 14             # px, half its width
func gate(side: int, mid: int, ground: Array, hinge := 1) -> void:
	if not fenced:
		return
	gate_at.append([side, mid, hinge])
	for u in range(106, 134):
		for v in range(-GATE - 32, GATE + 33):
			var far := v * hinge - GATE      # along the open gate from its hinge
			var p := spot(side, u, mid + v)
			if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
				continue
			var c := -1
			if u < 126 and absi(v) < GATE:                           # the path, all the way across
				c = ground[Wear.hsh(p.x, p.y) % 4]
				if absi(v) > GATE - 3 and Wear.noise(p.x, p.y, 5.0, 3) > 0.5: c = grass(p.x, p.y)
				if _snowy(): c = mix(c, 0xe4ecf4, 0.5)
			elif u >= 109 and u < 127 and absi(v) >= GATE and absi(v) < GATE + 5:           # the posts
				var top := u < 123
				c = 0xb08a58 if top and absi(v) < GATE + 3 else 0x5c4228
				if _snowy() and top: c = 0xf0f4f8
				if u in [109, 126] or absi(v) == GATE + 4: c = 0x34241a
			if hinge == 0 and u >= 113 and u < 122 and absi(v) < GATE:      # shut
				c = 0xa87e4c if u < 119 else 0x7c5830
				if posmod(v + GATE, 7) == 0 or u in [113, 121]: c = 0x34241a
				if u in [116, 117] and v in [10, 11]: c = 0xc8ccd0      # the latch
				if _snowy() and u in [114, 115]: c = 0xf0f4f8
			elif u >= 127 and u < 132 and far >= 2 and far < 30:      # the gate, from above
				c = 0xa07848 if u < 130 else 0x7c5830
				if far % 7 == 2 or u in [127, 131] or far == 29: c = 0x34241a
				if _snowy() and u in [128, 129]: c = 0xf0f4f8
			elif u >= 132 and far >= 3 and far < 31:
				c = mix(at(p.x, p.y), 0x101018, 0.35)
			if c >= 0:
				put(p.x, p.y, c)


func outside(from: int) -> void:
	var lots := []          # [side, v, length, what]
	var hut_side := 2 if hz else 0
	var door := _door()
	var filler := "forest" if wood != "" else "bushes"
	var open_end := (0 if hz else 2) + place % 2 if wood != "" else -1      # a wood is all round but by the changing hut and at some of one end
	for side in 4:
		if club_house:      # its car park up one side of the club house, meadow and trees all round the rest
			var last := along(side) if is_long(side) else ends_of(side).y + from
			var first := 0 if is_long(side) else ends_of(side).x - from
			if side == hut_side:
				lots.append([side, 0, door - LONG_YARD, "park"])
				lots.append([side, door - LONG_YARD, LONG_YARD * 2, "yard"])
				first = door + LONG_YARD
			lots.append([side, first, last - first, "trees"])
			continue
		var line := ends_of(side)
		var past := maxi(from, 100)      # no gap at the corner
		var v := 0 if is_long(side) else line.x - past      # the corners are the long sides'
		var end := along(side) if is_long(side) else line.y + past
		var last := ""
		var n := 0
		if wood != "" and side != hut_side and side != open_end:
			# The fans' way home through the trees (the owner, 28 Dec: "remember to keep a path for the fans to leave using and a small
			# carpar can show on some, filled up"), on most grounds with a full car park beside it.
			var mine := Wear.hsh(place % 9973 + side * 53, 41)
			var bays := 26 * (5 + (mine >> 7) % 4) + 8 if mine % 10 < 6 else 0
			var to := v + (end - v - WAY - bays) * (30 + (mine >> 11) % 41) / 100
			lots.append([side, v, to - v, "forest"])
			if bays > 0 and (mine >> 4) % 2 == 0:
				lots.append([side, to, bays, "park"])
				to += bays
			lots.append([side, to, WAY, "way"])
			to += WAY
			if bays > 0 and (mine >> 4) % 2 == 1:
				lots.append([side, to, bays, "park"])
				to += bays
			lots.append([side, to, end - to, "forest"])
			continue
		while v < end - 40:
			var luck := Wear.hsh(place % 9973 + n * 31, side * 101 + 7)
			var what: String = ["cars", "trees", "cars", "building", "trees", "bushes", "cars", "trees"][luck % 8]
			if what == last:
				what = {"cars": "trees", "trees": "building", "building": "bushes", "bushes": "cars"}[what]
			if wood != "" and (what in ["trees", "bushes"] or n % 2 == 0 or v + 260 > end):      # and in it here, but for the odd car park and clubhouse
				what = "forest"
			var long: int = {"forest": 170 + (luck >> 4) % 160, "cars": 26 * (5 + (luck >> 4) % 6) + 8, "trees": 120 + (luck >> 4) % 130, "building": 150 + (luck >> 4) % 50, "bushes": 90 + (luck >> 4) % 70}[what]
			if wood != "" and end - v - long < 60:      # no strip left over at the end
				long = end - v
			long = mini(long, end - v)
			if side == hut_side and v < door + YARD and v + long > door - YARD:
				if v < door - YARD - 60:                       # up to the changing rooms, then on from past them
					long = door - YARD - v
				else:
					if v < door - YARD:
						lots.append([side, v, door - YARD - v, filler])
					lots.append([side, door - YARD, YARD * 2, "yard"])
					v = door + YARD
					continue
			if what == "building" and long < 130:
				what = "bushes"
			lots.append([side, v, long, what])
			v += long
			last = what
			n += 1
		if v < end:      # no bare tarmac left over ("any grey left over add trees", the owner, 28 Dec)
			lots.append([side, v, end - v, filler])
	_one_car_park(lots)
	# The grass, with ragged edges; then the cars; then what stands up, the far ones first.
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)
	var green := func(i: int, side: int, v: int) -> bool:   # the stretch beside is grass too
		return i >= 0 and i < lots.size() and lots[i][0] == side and lots[i][3] in ["trees", "bushes", "forest", "way", "yard"] and (lots[i][1] == v or lots[i][1] + lots[i][2] == v)
	for i in lots.size():
		var lot: Array = lots[i]
		# (a side's first and last meet the next side's grass at the corner)
		lot.append(i == 0 or lots[i - 1][0] != lot[0] or green.call(i - 1, lot[0], lot[1]))
		lot.append(i == lots.size() - 1 or lots[i + 1][0] != lot[0] or green.call(i + 1, lot[0], lot[1] + lot[2]))
		if lot[3] in ["trees", "bushes"] or lot[3] == "yard" and wood == "":
			var r := _lot_rect(lot[0], from, 250, lot[1], lot[1] + lot[2])
			_tiled(func(x: int, y: int): return grass(x + r.position.x, y + r.position.y), r, img)
		elif lot[3] in ["forest", "way", "yard"]:
			_tiled(func(x: int, y: int): return Forest.floor_colour(x, y, wood, _snowy()), _lot_rect(lot[0], from, 250, lot[1], lot[1] + lot[2]), img)
	d = img.get_data()
	var up := []            # [y to sort by, picture, place]
	var heated := []        # the club houses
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
			"forest":
				for v in range(v0, v1):      # its edge along the ground: grass, in and out
					for u in range(from, from + 4 + int(Wear.noise(v, side * 300, 11.0, 5) * 9.0)):
						var p := spot(side, u, v)
						if p.x >= 0 and p.y >= 0 and p.x < w and p.y < h:
							put(p.x, p.y, mix(grass(p.x, p.y), 0x24401a, 0.3))
				for q in Forest.plant(wood, v1 - v0, from, 236, place % 9973 + side * 977 + v0):
					wood_trees.append([q[2], q[3], q[4]])
					up.append([0, [q[2], q[3], q[4]], spot(side, q[1], v0 + q[0])])
			"yard":      # trees behind the changing rooms, which hut() draws over this, and a few beside them
				if club_house:
					pass      # paved, with the cafe's tables (_club_house)
				elif wood != "":
					for q in Forest.plant(wood, v1 - v0, from, 236, place % 9973 + side * 977 + v0):
						if q[1] > HUT_BACK + 6 or q[0] < 12 or q[0] > v1 - v0 - 12:
							wood_trees.append([q[2], q[3], q[4]])
							up.append([0, [q[2], q[3], q[4]], spot(side, q[1], v0 + q[0])])
				else:
					for a in range(v0 + 14, v1 - 8, 26):
						for b in range(HUT_BACK + 16, 236, 28):
							var luck := Wear.hsh(a + place % 997, b * 5 + side)
							if luck % 100 < 85:
								var pic := _plant((luck >> 7) % 100 < 65, (luck >> 14) % 9)
								var p := spot(side, b + (luck >> 9) % 9 - 4, a + (luck >> 12) % 11 - 5)
								up.append([p.y, pic, p - pic.get_size() / 2])
			"way":
				var mid := (v0 + v1) / 2.0
				for v in range(v0, v1):
					for u in range(88, 250):
						var bow := mid + sin((u - 88) / 26.0 + place % 7) * minf((u - 88) * 0.08, 7.0)
						var off := absf(v - bow) + (Wear.noise(u, v + side * 300, 7.0, 3) - 0.5) * 6.0
						var p := spot(side, u, v)
						if off < 13.0:
							var c: int = [0x8c8474, 0x7e7668, 0x989082, 0x857c6c][Wear.hsh(p.x, p.y) % 4]
							put(p.x, p.y, mix(c, 0xe4ecf4, 0.45) if _snowy() else (mix(c, 0x5c5648, 0.4) if Wear.noise(p.x, p.y, 16.0, 5) > 0.72 else c))
						elif off < 21.0 and u >= from:
							put(p.x, p.y, mix(grass(p.x, p.y), 0x24401a, 0.3 if not _snowy() else 0.0))
				gate(side, int(mid + sin((118 - 88) / 26.0 + place % 7) * minf((118 - 88) * 0.08, 7.0)), [0x8c8474, 0x7e7668, 0x989082, 0x857c6c])
				for u in [118, 150, 184]:
					_standing(spot(side, u, int(mid)))
			"park":      # two rows, nose to nose across a lane, every bay taken but for the way out
				_driven_on(side, v0, v1, from)
				var out := _way_out(side, v0, v1, from)
				var taken := _services(up, side, v0, v1, [from + 7, from + 92])
				for v in range(v0 + 4, v1 - 1, 26):
					for row in [from + 7, from + 92]:
						if row == from + 92 and v == out + 26:
							continue
						for u in range(row, row + 45):
							sput(side, u, v, 0xb8b8b4)
						if v + 26 < v1 and Vector2i(row, v) not in taken and not (row == from + 92 and v == out):
							car(side, row + 1, v + 4, Wear.hsh(v + place % 991 + row, side))
				for v in range(v0 + 20, v1 - 10, 52):
					_standing(spot(side, from + 72, v))
			"building":
				var kind: int = houses[_built % houses.size()]
				_built += 1
				var long := mini(lot[2] - 50, [104, 120, 92, 66][kind])
				var mid := (v0 + v1) / 2
				var r := _lot_rect(side, from + 14, from + [72, 66, 68, 56][kind], mid - long / 2, mid + long / 2)
				up.append([r.end.y, _building(r.size, Wear.hsh(v0 + place % 983, side), kind), r.position])
				if kind < 2:
					heated.append(r)
				if kind == 1:
					_tables(up, r)
				for e in [mid - long / 2 - 13, mid + long / 2 + 13]:
					for b in 3:
						var luck := Wear.hsh(e + place % 997, b * 5 + side)
						if luck % 100 < 75:
							var pic := _plant(false, (luck >> 14) % 9)
							var p := spot(side, from + 22 + b * 17, e)
							up.append([p.y, pic, p - pic.get_size() / 2])
	if wood == "":
		Country.make(self, lots, up, from)
	_break_fence(lots)
	_clear_gates(up)
	_struck(up)
	Forest.make(wood_trees, _snowy())
	for q in up:
		if q[1] is Array:      # a tree of the wood: where its foot is, then its picture
			var r: int = Forest.SIZES[q[1][1]]
			q[0] = q[2].y
			wood_at.append(Vector2(q[2] - field().position))      # in the order of wood_trees
			q[1] = Forest.picture(q[1][0], q[1][1], q[1][2], _snowy())
			q[2] -= Vector2i(r + 2, r + 2)
	up.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[2].x < b[2].x))
	img = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)
	for q in up:
		img.blend_rect(q[1], Rect2i(Vector2i.ZERO, q[1].get_size()), q[2])
	d = img.get_data()
	_grown = up if club_house else []
	for r: Rect2i in heated:
		_flue(r.position + Vector2i(r.size.x * 5 / 8, (r.size.y - 13) / 4))
	_derelict(lots, from)


## At about half the fenced grounds some boards of the fence are gone, and somebody stands in the hole watching for nothing (the owner,
## 29 Dec: "the odd broken fence with someone standing inside as if they are watching the game for free"). Where no seats are in his way.
const HOLED := 50
const HOLE := 13             # px, half its width
func _break_fence(lots: Array) -> void:
	var luck := Wear.hsh(place % 9677, 83)
	if not fenced or (luck >> 9) % 100 >= HOLED:
		return
	var could := []
	for side in 4:
		var line := ends_of(side)
		for v in range(line.x + 24, line.y - 24, 11):
			if not club_house and v > line.x + 38 and v < line.y - 38:
				continue      # the seats
			if club_house and side == (3 if hz else 1) and absi(v - _door()) < 130:
				continue      # the little stand
			if gate_at.any(func(g): return g[0] == side and absi(g[1] - v) < 70):
				continue
			if lots.any(func(q): return q[0] == side and q[3] in ["trees", "bushes", "forest"] and v - 30 > q[1] and v + 30 < q[1] + q[2]):
				could.append([side, v])
	if could.is_empty():
		return
	var side: int = could[luck % could.size()][0]
	var mid: int = could[luck % could.size()][1]
	for u in range(103, 130):
		for v in range(-HOLE - 5, HOLE + 6):
			var ragged := HOLE - 3 + Wear.hsh((u + 200) / 3, mid + int(v > 0)) % 6      # the ends of the boards, snapped
			if absi(v) >= ragged:
				continue
			var p := spot(side, u, mid + v)
			if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
				continue
			var c := grass(p.x, p.y)
			if absf(v) + Wear.noise(p.x, p.y, 5.0, 7) * 6.0 < 10.0 and not _snowy():      # trodden
				c = mix(c, [0x94805c, 0x867250][Wear.hsh(p.x, p.y) % 2], 0.6)
			if absi(v) >= ragged - 1 and u >= 109 and u < 126: c = 0x34241a
			put(p.x, p.y, c)
	for board in [[131, -12, 1], [141, 2, -1]]:      # two of them on the grass outside
		for k in 17:
			for across in 4:
				var p := spot(side, board[0] + across + k * board[2] / 5, mid + board[1] + k - 4)
				if p.x >= 0 and p.y >= 0 and p.x < w and p.y < h:
					put(p.x, p.y, 0x34241a if across == 3 or k in [0, 16] else (0xe8eef4 if _snowy() and across == 1 else 0x8a6438))
	var feet := Vector2(spot(side, 115, mid + (7 if side < 2 else 0)) - field().position) + (Vector2(0, 5) if side >= 2 else Vector2.ZERO)
	peep_at.append([side, mid, feet, ["right", "left", "front", "back"][side]])


## No bush or tree over a gate, open or folded back (the owner's picture, 29 Dec).
func _clear_gates(up: Array) -> void:
	for g in gate_at + peep_at.map(func(q): return [q[0], q[1], 0]):
		var gap := _lot_rect(g[0], 106, 136, g[1] - GATE - 5, g[1] + GATE + 6)
		var leaf := _lot_rect(g[0], 106, 136, g[1] + (GATE if g[2] > 0 else -GATE - 33), g[1] + (GATE + 33 if g[2] > 0 else -GATE))
		var tree := wood_trees.size()      # in the order they are in up
		for i in range(up.size() - 1, -1, -1):
			var q: Array = up[i]
			var room: Rect2i
			if q[1] is Array:
				tree -= 1
				room = Rect2i(q[2], Vector2i.ZERO).grow(Forest.SIZES[q[1][1]])
			elif q[1].get_width() < 45 and q[1].get_height() < 45:
				room = Rect2i(q[2], q[1].get_size())
			else:
				continue      # a building
			if room.intersects(gap) or room.intersects(leaf):
				if q[1] is Array:
					wood_trees.remove_at(tree)
				up.remove_at(i)


## In about two woods in five ("not all grounds should have the dead tree though") one tree dead, struck by lightning (v2_dead_tree.gd), and the small ones close round it gone.
const STRUCK := 40
const DeadTree := preload("res://scripts/match/v2_dead_tree.gd")
var dead_at := Vector2i(-1, -1)      # its foot; from the pitch, and its luck, for who comes to it
var dead_from := Vector2.ZERO
var dead_luck := 0
func _struck(up: Array) -> void:
	var inside := Rect2i(0, 0, w, h).grow(-38)
	var could := up.filter(func(q): return q[1] is Array and q[1][1] == 3 and inside.has_point(q[2]))
	var luck := Wear.hsh(place % 9791, 61)
	if could.is_empty() or (luck >> 9) % 100 >= STRUCK:
		return

	dead_at = could[luck % could.size()][2]
	dead_from = Vector2(dead_at - field().position)
	dead_luck = luck
	var kept := up.filter(func(q): return not (q[1] is Array) or Vector2(q[2] - dead_at).length() > [30, 34, 38, 40, 44][q[1][1]])
	up.assign(kept)
	wood_trees.assign(kept.filter(func(q): return q[1] is Array).map(func(q): return q[1]))
	up.append([dead_at.y + 6, DeadTree.picture(luck, _snowy()), dead_at - Vector2i.ONE * DeadTree.WIDE / 2])


## In about two woods in five an old house, hardly to be seen (v2_ruin.gd): thinly over the treetops, and less by the clump.
const Ruin := preload("res://scripts/match/v2_ruin.gd")
const RUIN_SHOWS := 0.34
var ruin := Rect2i()        # where it is (tests), nothing: no house
func _derelict(lots: Array, from: int) -> void:
	var luck := Wear.hsh(place % 9851, 71)
	if wood == "" or luck % 100 >= 40:
		return
	var room := lots.filter(func(l): return l[3] == "forest" and l[2] > 190)
	if room.is_empty():
		return
	var lot: Array = room[(luck >> 7) % room.size()]
	var corner := spot(lot[0], from + 62, lot[1] + 95 + (luck >> 11) % (int(lot[2]) - 189)) - Vector2i(Ruin.WIDE, Ruin.HIGH) / 2
	corner = corner.clamp(Vector2i.ZERO, Vector2i(w - Ruin.WIDE, h - Ruin.HIGH))
	ruin = Rect2i(corner, Vector2i(Ruin.WIDE, Ruin.HIGH))
	var pic := Ruin.picture(luck, _snowy())
	for y in Ruin.HIGH:
		for x in Ruin.WIDE:
			var c := pic.get_pixel(x, y)
			if c.a > 0.5:
				var p := corner + Vector2i(x, y)
				var clump := Wear.noise(p.x, p.y, 13.0, 21)
				var was := at(p.x, p.y)      # it shows between the trees, and next to nothing of it through their lit tops
				var dark := 1.0 - ((was >> 16 & 255) + 2 * (was >> 8 & 255) + (was & 255)) / 1020.0
				put(p.x, p.y, mix(was, c.to_rgba32() >> 8, RUIN_SHOWS * clampf(clump * 2.2 - 0.25, 0.2, 1.0) * clampf((dark - 0.45) * 3.2, 0.22, 1.5)))


## A burger or ice cream van, toilets and bins in most car parks (v2_van.gd; the owner, 28 Dec), each in two bays of its own. The bays taken: [(row, v), ...].
const Van := preload("res://scripts/match/v2_van.gd")
var lanes := []             # down each car park, for people to walk: [from, to], and where they queue at a van (v2_people.gd)
var counters := PackedVector2Array()
var vans := []              # [what, where its picture is (px of the pitch), a number of its own]: who serves in them moves (MatchView)
var services := {}          # how many of each (tests)
func _services(up: Array, side: int, v0: int, v1: int, rows: Array) -> Array:
	var taken := []
	var bays := (v1 - v0 - 5) / 26
	var luck := Wear.hsh(place % 991 + v0, side * 29 + 3)
	var wanted := []
	if luck % 100 < 75:
		wanted.append("burger" if (luck >> 7) % 5 < 3 or Season.now == "winter" else "ice cream")      # (nobody sells ice cream in winter)
	if (luck >> 10) % 100 < 65:
		wanted.append("toilets")
	# In the row by the pitch, the whole of which is in the picture, either way round.
	var row: int = rows[0]
	if wanted.size() == 2 and (luck >> 4) % 2:
		wanted.reverse()
	if bays < 4:
		wanted = wanted.slice(0, 1 if bays >= 2 else 0)
	var bay := (luck >> 13) % maxi(bays - 1 - 2 * (wanted.size() - 1), 1)
	for i in wanted.size():
		if i == 1:
			bay += 2 + (luck >> 17) % (bays - 3 - bay)
		var v := v0 + 4 + bay * 26
		taken.append(Vector2i(row, v))
		taken.append(Vector2i(row, v + 26))
		var middle := spot(side, row + 22, v + 26)
		var pic := Van.picture(wanted[i], luck >> 5, _snowy())
		var at := middle - Vector2i(23, 20 if is_long(side) else 15)
		up.append([at.y + 28, pic, at])
		if wanted[i] != "toilets":
			vans.append([wanted[i], Vector2(at - field().position), luck >> 3])
			counters.append(Vector2(at - field().position) + Vector2(24, 43))
		var bin := Van.picture("bins", luck >> 3, _snowy())      # its bins below it, or beside it where there's no room below
		var bin_at := middle + (Vector2i(-20, 11) if is_long(side) else Vector2i(-10, 14))
		up.append([bin_at.y + 13, bin, bin_at])
		services[wanted[i]] = int(services.get(wanted[i], 0)) + 1
		services["bins"] = int(services.get("bins", 0)) + 1
	return taken


## "Small grounds would only have 1 burger or ice cream van", "and only 1 car park" (the owner, 28 Dec): of the places for one,
## the one with most room for a van and two rows of cars; trees or bushes grow in the others.
func _one_car_park(lots: Array) -> void:
	var best := -1
	var most := -1
	for i in lots.size():
		if lots[i][3] in ["cars", "park"]:
			var worth: int = mini(lots[i][2], 26 * 8 + 8) * 4 + Wear.hsh(place % 9767, i) % 200 + (1000 if is_long(lots[i][0]) else 0)      # (the ends' are cut short by the picture)
			if worth > most:
				most = worth
				best = i
	for i in lots.size():
		if i == best:
			lots[i][3] = "park"
		elif lots[i][3] in ["cars", "park"]:
			lots[i][3] = "forest" if wood != "" else ("bushes" if i > 0 and lots[i - 1][3] == "trees" else "trees")
	_buildings(lots, best)
	for lot in lots:
		var what: String = "cars" if lot[3] == "park" else lot[3]
		if outside_count.has(what):
			outside_count[what] += 1


## "You need to leave some tarmac in the carpark so the cars can get out" (the owner, 28 Dec): two bays of the far row left clear, a
## road through them from the lane to the edge of the picture, with a give-way line and an arrow; in snow the tracks of those who
## came and went. Returns where along the side it begins.
var exit_at := PackedVector2Array()      # down the middle of it, from the lane (tests)
func _way_out(side: int, v0: int, v1: int, from: int) -> int:
	var bays := (v1 - v0 - 5) / 26
	var v := v0 + 4 + 26 * (Wear.hsh(place % 977 + v0, side * 37 + 5) % maxi(bays - 1, 1))
	var mid := v + 26
	var whole := Rect2i(0, 0, w, h)
	for u in range(from + 72, 400, 4):
		var p := spot(side, u, mid)
		if whole.has_point(p):
			exit_at.append(Vector2(p))
	if _snowy():
		for rut in [[-17, 1], [-7, 1], [7, -1], [17, -1]]:
			for u in range(from + 92, 400):
				for b in 2:
					if Wear.noise(u, mid + rut[0] + b, 6.0, 9) > 0.27:
						_mark(side, u, mid + rut[0] + b + int(sin(u / 19.0 + rut[0]) * 1.5), 0x5c6068, 0.42)
			for k in 60:      # and round into the lane, one way or the other
				var a := k / 59.0 * PI / 2.0
				var y: float = mid + rut[0] - rut[1] * (1.0 - cos(a)) * 26.0
				for b in 2:
					if y > v0 + 3 and y < v1 - 3 and Wear.noise(k, int(y) + b, 5.0, 4) > 0.27:
						_mark(side, int(from + 92 - sin(a) * 26.0), int(y) + b, 0x5c6068, 0.4)
		return v
	for y in range(v + 3, v + 50):
		if (y - v) % 8 < 5:
			for u in 2:
				_mark(side, from + 92 + u, y, 0xd8d8d2, 0.75)
	for k in 20:      # the arrow, worn
		for y in range(-5, 6):
			if (k < 12 and absi(y) < 2) or (k >= 12 and absi(y) <= (19 - k) * 5 / 7):
				if Wear.hsh(k + v, y) % 100 < 80:
					_mark(side, from + 100 + k, mid + y, 0xd8d8d2, 0.6)
	return v


## "Too many buildings here plus they all look the same, they would all normally be near the carpark I think too" (the owner, 28
## Dec): one, now and then two, each next to the car park on its own side of the ground, and no two of a kind (_building).
var houses := []             # their kinds
const PLOT := 132
func _buildings(lots: Array, park: int) -> void:
	for lot in lots:
		if lot[3] == "building":
			lot[3] = "forest" if wood != "" else "trees"
	if park < 0 or club_house:
		return
	var luck := Wear.hsh(place % 9739, 83)
	var most := 2 if luck % 100 < 35 else 1
	var side: int = lots[park][0]
	for after in ([true, false] if (luck >> 8) % 2 else [false, true]):
		var i: int = park + (1 if after else -1)
		if houses.size() >= most or i < 0 or i >= lots.size() or lots[i][0] != side or lots[i][3] in ["yard", "way"] or lots[i][2] < PLOT:
			continue
		var kind: int = (luck >> 11) % 4 if houses.is_empty() else (houses[0] + 1 + (luck >> 15) % 3) % 4
		houses.append(kind)
		var lot: Array = lots[i]
		if lot[2] < PLOT + 50:
			lot[3] = "building"
		elif after:
			lots.insert(i, [side, lot[1], PLOT, "building"])
			lot[1] += PLOT
			lot[2] -= PLOT
		else:
			lot[2] -= PLOT
			lots.insert(park, [side, lot[1] + lot[2], PLOT, "building"])
			park += 1
	if houses.is_empty():      # no room beside it: the shed on four of its bays, or on what there is
		var lot: Array = lots[park]
		houses.append(3)
		for i in [park - 1, park + 1]:
			if i >= 0 and i < lots.size() and lots[i][0] == side and lots[i][3] not in ["yard", "way"] and lots[i][2] >= 90:
				lots[i][3] = "building"
				return
		if lot[2] >= 26 * 7 + 8:
			lot[2] -= 26 * 4
			lots.insert(park + 1, [side, lot[1] + lot[2], 26 * 4, "building"])
		else:
			houses.clear()


## What cars leave on a car park (the owner, 28 Dec: "add some tyre tracks in the car parks in the snow and in the none snow car
## parks add some blemishes to the tarmac or the odd small oil leak"). In snow: wheel tracks down the lane, and turning out of
## it into the bays. Else: squares dug up and filled in, cracks, worn places and a little oil.
func _driven_on(side: int, v0: int, v1: int, from: int) -> void:
	var luck := Wear.hsh(place % 983 + v0 * 3, side * 31 + 11)
	var ends := [spot(side, from + 70, v0 + 24), spot(side, from + 70, v1 - 12)]
	if ends.all(func(p): return Rect2i(0, 0, w, h).grow(-5).has_point(p)):      # not off the picture
		lanes.append(ends.map(func(p): return Vector2(p - field().position)))
	if _snowy():
		for v in range(v0 + 4, v1 - 4):
			for rut in [61, 67, 77, 83]:
				for u in 3:
					if Wear.noise(from + rut + u, v, 6.0, 9) > 0.3:
						_mark(side, from + rut + u + int(sin(v / 37.0 + luck % 7) * 2.0), v, 0x5c6068, 0.45)
		for v in range(v0 + 4, v1 - 27, 26):
			var r := Wear.hsh(v + luck % 997, 7)
			if r % 100 < 70:      # in or out of this bay: a quarter turn, two wheels wide
				var way: int = 1 if (r >> 7) % 2 else -1
				for wheel in [5.0, 15.0]:
					for k in 60:
						var a := k / 59.0 * PI / 2.0
						var big: float = 22.0 + (wheel - 5.0) * (1.0 if way > 0 else -1.0) * 0.8
						var u: float = from + 50.0 + sin(a) * big
						var y: float = v + (wheel if way > 0 else 20.0 - wheel) + way * (1.0 - cos(a)) * big
						if y > v0 + 3 and y < v1 - 3:
							for b in 2:
								if Wear.noise(int(u) + b, int(y), 5.0, 4) > 0.28:
									_mark(side, int(u) + b, int(y), 0x666a72, 0.3)
		return
	for i in 2 + (v1 - v0) / 90:
		var r := Wear.hsh(luck % 991 + i * 13, 5)
		var u0 := from + 8 + (r >> 3) % 110
		var a0 := v0 + 8 + (r >> 9) % maxi(v1 - v0 - 34, 1)
		match (r >> 17) % 5:
			0:      # dug up and filled in: newer, darker tarmac with a sealed edge
				var long := 14 + r % 17
				var wide := 9 + (r >> 5) % 10
				for u in wide:
					for v in long:
						if a0 + v < v1 - 2:
							_mark(side, u0 + u, a0 + v, 0x26282c, 0.55 if u in [0, wide - 1] or v in [0, long - 1] else 0.28)
			1, 2:      # a crack, wandering, with a branch
				for branch in 2:
					var u := float(u0)
					var v := float(a0 + branch * 9)
					var way := (r >> 6) % 628 / 100.0 + branch * 1.1
					for k in 34 - branch * 18:
						way += (Wear.hsh(k + r % 991, branch) % 100 - 50) / 90.0
						u += cos(way)
						v += sin(way)
						if u > from + 3 and v > v0 + 2 and v < v1 - 2:
							_mark(side, int(u), int(v), 0x1c1e22, 0.6)
			_:      # worn pale and stony
				for u in range(-13, 14):
					for v in range(-13, 14):
						var off := sqrt(u * u + v * v) + (Wear.noise(u0 + u, a0 + v, 5.0, 6) - 0.5) * 14.0
						if off < 10.0 and u0 + u > from + 2 and a0 + v > v0 + 2 and a0 + v < v1 - 2 and Wear.hsh(u0 + u, a0 + v) % 100 < 60:
							_mark(side, u0 + u, a0 + v, 0x9a9a98, 0.28)
	for i in (luck >> 5) % 3 + (1 if v1 - v0 > 200 else 0):      # oil: a dark spot, its drips and a little rainbow
		var r := Wear.hsh(luck % 977 + i * 29, 8)
		var u0 := from + 57 + (r >> 4) % 26
		var a0 := v0 + 10 + (r >> 10) % maxi(v1 - v0 - 20, 1)
		var size := 3.0 + (r >> 18) % 3
		for u in range(-8, 9):
			for v in range(-8, 9):
				var off := Vector2(u, v * 0.8).length() + (Wear.noise(u0 + u, a0 + v, 3.0, 2) - 0.5) * 4.0
				if off < size:
					_mark(side, u0 + u, a0 + v, 0x0e0e12, 0.7)
				elif off < size + 1.2:
					_mark(side, u0 + u, a0 + v, [0x6a4a8a, 0x3a7a80, 0x8a7a40][Wear.hsh(u, v + r % 97) % 3], 0.3)
		for k in 3:
			_mark(side, u0 + (r >> k) % 7 - 3, a0 + int(size) + 4 + k * 4, 0x121216, 0.6)


func _mark(side: int, u: int, v: int, c: int, much: float) -> void:
	var p := spot(side, u, v)
	if p.x >= 0 and p.y >= 0 and p.x < w and p.y < h:
		put(p.x, p.y, mix(at(p.x, p.y), c, much))


func _standing(p: Vector2i) -> void:
	if Rect2i(0, 0, w, h).grow(-18).has_point(p):      # not off the picture
		way_at.append(Vector2(p - field().position))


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
	var key := [tree, look, _snowy(), Season.now]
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
	if not _snowy() and Season.now != "summer":      # one in three an evergreen
		var to: int = {"spring": 0xa8dc50, "autumn": [0xc87c24, 0xa84420, 0x2a5e40][look / 3], "winter": 0x5c4830}[Season.now]
		if look / 3 < 2: greens = greens.map(func(c): return mix(c, to, {"spring": 0.2, "autumn": 0.6, "winter": 0.55}[Season.now]))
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
func _other_building(size: Vector2i, luck: int, kind: int) -> Image:
	var front: int = [0, 15, 14, 12][kind]
	var deep := size.y - front
	var img := Image.create_empty(size.x + 6, size.y + 7, false, Image.FORMAT_RGBA8)
	var snow := _snowy()
	var sign_ink: int = [0xb83028, 0x2c5a8a, 0x2e6e48][place % 3]
	var tin: int = [0x6e8a78, 0x8a9098, 0x5a7890][luck % 3]
	for y in size.y + 7:
		for x in size.x + 6:
			var c := -1
			var edge := mini(mini(x, size.x - 1 - x), mini(y, deep - 1 - y))      # from the roof's nearest edge
			var white := snow and Wear.noise(x, y, 9.0, luck % 50) > 0.24
			if x < size.x and y >= 0 and y < deep:
				match kind:
					1:      # felt, a parapet round it, a lantern of glass and two fans
						c = [0x6c6a66, 0x666460, 0x706e6a][Wear.hsh(x, y) % 3]
						if (x if size.x > size.y else y) % 24 == 0: c = mix(c, 0, 0.2)
						if white: c = 0xe4eaf2
						if edge < 3: c = 0xc4beb0 if edge < 2 else 0x46443f
						var mid := Vector2i(absi(x - size.x / 2), absi(y - deep / 2))
						if mid.x < 9 and mid.y < 7: c = 0xe0e0dc if mid.x == 8 or mid.y == 6 or mid.x % 5 == 0 else (0x9cc4d8 if y < deep / 2 else 0x6c98b4)
						for fan in [Vector2(11, 11), Vector2(size.x - 12, deep - 12)]:
							var off := Vector2(x, y).distance_to(fan)
							if off < 5.0: c = 0x9a9ea6 if off > 3.4 else (0x2a2c30 if (x + y) % 3 else 0x6a6e76)
					2:      # four slopes to a short ridge, the light on the top and left ones
						var side := 0 if edge == y else (1 if edge == x else (2 if edge == size.x - 1 - x else 3))
						c = mix(0x8a5a3c, [0xffffff, 0xffffff, 0x000000, 0x000000][side], [0.16, 0.07, 0.24, 0.12][side])
						if edge % 4 == 3: c = mix(c, 0, 0.2)
						elif ((x if side in [0, 3] else y) + edge / 4 * 3) % 7 == 0: c = mix(c, 0, 0.1)
						if white: c = [0xf0f4fa, 0xe8eef4, 0xc8d4e0, 0xd8e0ea][side]
						if edge == 0: c = 0xe8e4d8
						var inner := edge >= mini(size.x, deep) / 2 - 1
						if inner: c = 0x5e3a26
					3:      # corrugated sheets, some rusted, one newer
						var run := x if size.x >= size.y else y
						c = mix(tin, 0, [0.0, 0.1, 0.22, 0.1][run % 4])
						if Wear.noise(x, y, 8.0, 12 + luck % 40) > 0.62: c = mix(c, 0x8a4a22, 0.6)
						if run / 14 == 2 + luck % 2: c = mix(c, 0xffffff, 0.22)
						if white: c = 0xe4eaf2 if run % 4 != 2 else 0xced8e4
						if edge == 0: c = mix(tin, 0, 0.5)
			elif x > 0 and x < size.x - 1 and y >= deep and y < size.y:
				var k := y - deep
				match kind:
					1:      # its name board in the club's colours, then glass, and the doors
						c = 0xe4dcc8
						if k < 5: c = sign_ink if k > 0 else 0xf0ece0
						if k in [2, 3] and absi(x - size.x / 2) < size.x / 3 and (x * 5 / 3 + k) % 4 != 0: c = 0xf4f0e0
						if k in range(7, 13) and x % 11 > 1 and x > 4 and x < size.x - 5: c = 0x2c4254 if (x + k) % 11 > 2 else 0x6c90a8
						if k > 6 and absi(x - size.x / 2) < 5: c = 0x5a3420 if x != size.x / 2 else 0x20140c
					2:      # the veranda, white posts, the clock over its steps
						c = 0x3a2c24 if k > 2 else 0xe8e4d8
						if x % 10 < 2: c = 0xf0ece0
						elif k in [8, 11]: c = 0xd8d4c8
						if k > 6 and absi(x - size.x / 2) < 5: c = 0xa89c88 if k % 2 else 0x8c8070
						var off := Vector2(x - size.x / 2, k - 3).length()
						if off < 4.2: c = 0xf8f8f0 if off < 3.2 else 0x20201c
						if off < 3.0 and ((x == size.x / 2 and k <= 3) or (k == 3 and x > size.x / 2)): c = 0x20201c
					3:      # double doors, one ajar, and a small window
						c = mix(tin, 0, 0.3 if x % 3 else 0.42)
						if absi(x - size.x / 2) < 11 and k > 1:
							c = 0x3e6a48 if x % 5 else 0x2c4c34
							if x > size.x / 2 + 6: c = 0x0c0c10
			elif x >= 5 and y >= 6:      # its shadow
				img.set_pixel(x, y, Color(0.06, 0.06, 0.1, 0.4))
			if c >= 0:
				img.set_pixel(x, y, Color8(c >> 16, (c >> 8) & 255, c & 255))
	return img


var _built := 0
## Tables with parasols in front of the social club, the club's colours or a brewer's.
func _tables(up: Array, r: Rect2i, many := 3) -> void:
	for i in many:
		var at := Vector2i(r.position.x + 9 + i * maxi((r.size.x - 18) / (many - 1), 19), r.end.y + 13)
		var img := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
		var ink: int = [0xb83028, 0x2c5a8a, 0x2e6e48][place % 3]
		for y in 20:
			for x in 20:
				var off := Vector2(x - 8, y - 8)
				if off.length() < 7.6:
					var c := ink if int((off.angle() + PI) / (PI / 4.0)) % 2 else 0xf0ece0
					if off.length() > 6.7: c = mix(c, 0, 0.45)
					elif _snowy(): c = mix(c, 0xf0f4fa, 0.8)
					elif off.x + off.y > 5: c = mix(c, 0, 0.15)
					if off.length() < 1.2: c = 0x3a3a3a
					img.set_pixel(x, y, Color8(c >> 16, c >> 8 & 255, c & 255))
				elif (off - Vector2(3, 3)).length() < 7.6:
					img.set_pixel(x, y, Color(0.06, 0.06, 0.1, 0.4))
		up.append([at.y + 8, img, at - Vector2i(8, 8)])


## kind: 0 the clubhouse, a ridged roof; 1 the social club, flat with a sign; 2 the old pavilion, a hipped roof, a veranda and a
## clock; 3 the groundsman's tin shed.
func _building(size: Vector2i, luck: int, kind := 0) -> Image:
	if kind > 0:
		return _other_building(size, luck, kind)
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


## Under snow (28 Dec): trodden and driven over, so the tarmac shows through it.
func _tarmac(x: int, y: int, back: String) -> int:
	if _snowy():
		var luck := Wear.hsh(x, y) % 100
		return mix(0xdfe6ee, 0x6a6e76, 0.5 if luck < 3 else 0.06 + luck / 900.0)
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
	# Snow on the roof, bonnet and boot (28 Dec), thin on the one in four that came late; the glass, sides and lights are clear.
	var snow := (0.4 if (r >> 21) % 4 == 0 else 0.88) if _snowy() else 0.0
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
			if snow > 0.0 and v > 1 and v < edge - 1 and u > 1 and u < end - 1 and k not in [GLASS, 0x6a8298, 0x2a3a48]:
				var lie := Wear.noise(u + r % 512, v + r % 311, 5.0, 6)
				if lie > (0.62 if snow < 0.5 else 0.16):
					k = mix(k, 0xf2f6fa if v < wide / 2 else 0xd4deea, snow)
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
## "Make this building a little bigger at the back as it's the home and away changing rooms" (the owner, 28 Dec): the two rooms, side
## by side behind the tunnel, under one long roof.
const ROOMS := 58               # half their length
const HUT_BACK := 166           # how far back they go
const YARD := 66                # half the plot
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
				if _snowy() and Wear.noise(p.x, p.y, 9.0, 3) > 0.17: c = 0xe4eaf2
			put(p.x, p.y, c)
	var tiles: int = [0x565c66, 0x7e4636, 0x4c5a50, 0x6a5c50][place % 4]
	var ridge := (110 + HUT_BACK) / 2
	for v in range(-ROOMS, ROOMS + 6):
		for u in range(110, HUT_BACK + 5):
			var p := spot(side, u, m + v)
			if v >= ROOMS or u >= HUT_BACK:      # its shadow
				if v > -ROOMS + 5:
					put(p.x, p.y, mix(at(p.x, p.y), 0x101018, 0.4))
				continue
			var far := absi(v)
			var c := mix(tiles, 0xffffff, 0.14) if u < ridge else mix(tiles, 0, 0.18)
			if (u - 110) % 5 == 4: c = mix(c, 0, 0.16)
			elif (v + ROOMS + (u - 110) / 5 * 4) % 8 == 0: c = mix(c, 0, 0.1)
			if _snowy() and Wear.noise(p.x, p.y, 9.0, 3) > 0.17:
				c = 0xe8eef4 if u < ridge else 0xc8d4e0
			if absi(u - ridge) < 1: c = mix(tiles, 0xffffff, 0.35)
			for sky in [18, 38]:                 # each room's skylights, and the showers' vent
				if far >= sky and far < sky + 10 and u >= 120 and u < 131:
					c = 0x9cc4d8 if (far - sky) + (u - 120) < 9 else 0x7098b0
					if far in [sky, sky + 9] or u in [120, 130]: c = 0xd8d8d4
			if far >= 27 and far < 34 and u >= 146 and u < 153:
				c = 0x2c3038 if far in range(28, 33) and u in range(147, 152) and u % 2 else 0xa8acb4
			if far < 2: c = 0x9a5440 if (u / 3) % 2 else 0x7c4232      # the wall between home and away
			if u < 112 or u >= HUT_BACK - 2 or far >= ROOMS - 2: c = 0xb8bac0 if u < 112 else 0x3c3e46
			put(p.x, p.y, c)


## The club house ground (the owner, 28 Dec, with a photograph of one: "2 small stands opposite, one is bigger with the club house, changing rooms
## and cafe in there and carpark. the odd fan will stand around the pitch"). The big stand: three rows of seats in front of the glass, a long
## pale roof with the sun's panels and roof lights, the players' way out in the middle, and the cafe's tables at its far end.
var club_house := false
var flues := PackedVector2Array()        # the tops of the club houses' heating pipes, from the pitch: they steam in winter (MatchView)
## A short metal pipe through the roof, its shadow beside it (the owner, 29 Dec: "a little steam pipe showing as if the heating is on").
func _flue(top: Vector2i) -> void:
	for y in 9:
		for x in 11:
			var p := top + Vector2i(x - 2, y - 2)
			var c := -1
			if x < 6 and y < 3: c = 0x3a3c40 if y == 1 and x in [2, 3] else (0xc8ccd2 if x < 5 else 0x8c9096)      # the cap
			elif x in range(1, 5) and y < 8: c = [0xd8dce0, 0xb4b8be, 0x90949a, 0x6c7076][x - 1]
			elif x < 6 and y == 8: c = 0x4c4e54
			elif y > 4 and x > 4: c = mix(at(p.x, p.y), 0x101018, 0.35)
			if c >= 0: put(p.x, p.y, c)
	flues.append(Vector2(top - field().position) + Vector2(1, -2))
var rail_at := PackedVector2Array()      # where somebody may stand and watch, from the pitch (v2_people.gd)
var rail_faces := []                     # and which way the pitch is from there: "right", "left", "front" (towards us) or "back"
const LONG := 270                # half its length
const LONG_YARD := 318
const ROOF := [100, 204]         # px out
## Its yard and tables are laid after the trees are drawn, so what hangs over them is drawn again on top, there only (the owner, 29 Dec:
## "this tree should be over the top of the umbrella": it was cut off straight at the paving).
var _grown := []            # the trees and bushes round it, as outside() drew them
func _overhang(img: Image, side: int) -> void:
	var m := _door()
	for yard: Rect2i in [_lot_rect(side, 90, 250, m + LONG, m + LONG_YARD), _lot_rect(side, 90, 250, m - LONG_YARD + 1, m - LONG + 1)]:
		for q in _grown:
			var part := Rect2i(q[2], q[1].get_size()).intersection(yard)
			if part.has_area():
				img.blend_rect(q[1], Rect2i(part.position - q[2], part.size), part.position)
	_grown = []


func _club_house(side: int) -> void:
	var m := _door()
	var trim := mix(seat_colour, 0xffffff, 0.06)
	var snow := _snowy()
	var walk := func(p: Vector2i) -> int:
		var c := mix([0xb0aca4, 0xa8a49c, 0xb6b2aa, 0xaaa69e][Wear.hsh(p.x, p.y) % 4], 0x8c8880, 0.45 if p.x % 24 == 0 or p.y % 24 == 0 else 0.0)
		return mix(c, 0xe4eaf0, 0.7) if snow else c
	for v in range(-LONG_YARD + 1, LONG_YARD):
		for u in range(14, 250):
			var p := spot(side, u, m + v)
			var far := absi(v)
			var c := -1
			if u < 88 and far <= 25:                   # out to the pitch, through the seats and the rail
				if far < 24: c = walk.call(p)
				elif u > RAIL - 4: c = 0xe4e4e0 if far == 24 else 0x9a9a96
			elif u >= 90 and far >= LONG:              # paved at both ends
				c = walk.call(p)
				if v < LONG + 11 and v > 0 and u > ROOF[0] + 6 and u < ROOF[1] + 8: c = mix(c, 0x101018, 0.35)
			elif u >= 88 and u < ROOF[0] and far < LONG:      # the front: glass between white frames, the doorway
				c = 0x3c6484 if (u + v + 1000) % 20 > 4 else 0x9cc8e0
				if posmod(v, 20) < 2 or u == 88: c = 0xe8ecf0
				if far < 21: c = 0x14141a
				elif far < 23: c = 0xe8ecf0
			elif u >= ROOF[0] and u < ROOF[1] and far < LONG:
				var edge: int = mini(mini(u - ROOF[0], ROOF[1] - 1 - u), LONG - 1 - far)
				var mid: int = (ROOF[0] + ROOF[1]) / 2
				c = 0xdce2e6 if u < mid else 0xccd2d8
				if snow: c = 0xeef2f8 if u < mid else 0xd8e0ea
				if posmod(v, 12) == 0: c = mix(c, 0, 0.12 if not snow else 0.05)
				if u == mid: c = 0xf4f6f8
				var off := posmod(v, 90)
				if u >= mid + 10 and u < mid + 41 and far > 50 and far < 236:      # the sun's panels
					c = 0xb0b8c4 if (u - mid - 10) % 15 == 0 or (far - 51) % 23 == 0 else (0x1c2c50 if (u + v + 1000) % 9 else 0x34487c)
					if snow and Wear.noise(p.x, p.y, 11.0, 3) > 0.35: c = 0xe0e6ee
				elif u >= ROOF[0] + 16 and u < ROOF[0] + 34 and off >= 34 and off < 56:      # roof lights
					c = 0xf0f4f6 if u in [ROOF[0] + 16, ROOF[0] + 33] or off in [34, 55] else (0xa4d0e4 if (u + v + 1000) % 18 < 9 else 0x80b0cc)
				if edge < 3: c = trim if edge < 2 else mix(trim, 0, 0.35)
			if c >= 0:
				put(p.x, p.y, c)
	var up := []
	# Six tables on the paving at that end, clear of the wall, the fence and the bushes beyond (the owner, 29 Dec: "move the umbrellas to the left a bit").
	if side < 2:
		for along in [15, 35]:
			var at := spot(side, 150, m + LONG + along)
			_tables(up, Rect2i(at.x - 31, at.y - 13, 62, 0))
	else:
		for row in [128, 156, 184]:
			var at := spot(side, row, m + LONG + 26)
			_tables(up, Rect2i(at.x - 19, at.y - 13, 38, 0), 2)
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)
	for q in up:
		img.blend_rect(q[1], Rect2i(Vector2i.ZERO, q[1].get_size()), q[2])
	_overhang(img, side)
	d = img.get_data()
	_flue(spot(side, (ROOF[0] + ROOF[1]) / 2 - 8, m + 34))


## The little one opposite: a roof in the club's colour over the back of its seats.
func _small_roof(side: int) -> void:
	var m := _door()
	var trim := mix(seat_colour, 0xffffff, 0.06)
	for v in range(-97, 104):
		for u in range(84, 122):
			var p := spot(side, u, m + v)
			var c := -1
			if u < 116 and v < 97:
				c = mix(trim, 0xffffff, [0.18, 0.1, 0.02, 0.1][posmod(v, 4)]) if u < 104 else mix(trim, 0, 0.1 + 0.1 * posmod(v, 2))
				if _snowy() and Wear.noise(p.x, p.y, 9.0, 3) > 0.2: c = 0xeaf0f6 if u < 104 else 0xccd8e4
				if u in [84, 115] or v in [-97, 96]: c = mix(trim, 0, 0.4)
			elif v > -91 and u > 88:
				c = mix(at(p.x, p.y), 0x101018, 0.35)
			if c >= 0:
				put(p.x, p.y, c)


## A non-league ground, seats all round (owner, 19 Dec: "not have the standing people use this stand at the side and
## back"), in no more than a few rows and with no roofs. look: "best", or "little" ("just 1 or 2 rows and the odd
## broken or missing seat").
func village(img: Image, horizontal: bool, look: String, club := "", p_wood := "") -> void:
	is_village = true
	place = absi(hash(club.to_upper() + " outside"))
	wood = p_wood
	open(img, horizontal)
	clear()
	var A := 2 if hz else 0      # the dugouts' side
	var B := 3 if hz else 1
	var top := 1 if hz else 2
	var bottom := 0 if hz else 3
	var little := look == "little"
	var m := _door()
	if look == "club":
		club_house = true
		surround("fence")
		stand(A, m - LONG, m - 26, 3)
		stand(A, m + 26, m + LONG, 3)
		stand(B, m - 92, m + 92, 3)
		_club_house(A)
		_small_roof(B)
		for side in 4:      # the odd one watching from the rail
			var line := ends_of(side)
			for v in range(line.x + 30, line.y - 30, 26):
				if side == A and absi(v - m) < LONG + 20 or side == B and absi(v - m) < 110:
					continue
				rail_at.append(Vector2(spot(side, RAIL + 13, v) - field().position))
				rail_faces.append(["right", "left", "front", "back"][side])
		return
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


## Trees in the open corners of a league ground (the owner, 28 Dec: "any stadiums higher up with tree improvements?"), where there was
## only tarmac: a little grass with trees on it, clear of the stands' end walls. p_wood: Stadiums.corner_wood.
func corner_trees(p_wood: String) -> void:
	wood = p_wood
	var aw := h if hz else w
	var bw := w if hz else h
	var up := []
	for near in 2:
		for end in 2:      # as _league_row's: 0 the top of the upright view, the right of the view across
			var part: int = [[Stadiums.Part.NW, Stadiums.Part.SW], [Stadiums.Part.NE, Stadiums.Part.SE]][near][end]
			if corner_parts.has(part):
				continue
			var a0: int = 224 - ground.fronts[near] - int(NO_CORNER)      # px out from the touchline, and past the goal line, where the corner begins
			var b0 := FE - int(NO_CORNER)
			var place_of := func(across: int, past: int) -> Vector2i:
				var a: int = 223 - across if near == 0 else aw - 224 + across
				var b: int = OUTER.end - 1 - past if (end == 0) != hz else bw - OUTER.end + past
				return Vector2i(b, a) if hz else Vector2i(a, b)
			# The way out through the trees, from the corner of the pitch to the road (the owner, 28 Dec: "remember to keep a path").
			var lane := func(across: float, past: float) -> float: return absf((across - a0) - (past - b0)) / 1.41421 + (Wear.noise(int(across), int(past), 9.0, 6) - 0.5) * 5.0
			for t in [70, 95]:
				if a0 + t < 218 and b0 + t < OUTER.end - 6:
					way_at.append(Vector2(place_of.call(a0 + t, b0 + t) - field().position))
			for across in range(a0 + 12, 224):
				for past in range(b0 + 12, OUTER.end):
					var ragged := Wear.noise(across + near * 300, past + end * 300, 9.0, 8) * 9.0
					if Vector2(across - a0, past - b0).length() > NO_CORNER + 6.0 + ragged and minf(across - a0, past - b0) > 12.0 + ragged:
						var p: Vector2i = place_of.call(across, past)
						if lane.call(across, past) < 8.5:
							var c: int = [0x8c8474, 0x7e7668, 0x989082, 0x857c6c][Wear.hsh(p.x, p.y) % 4]
							put(p.x, p.y, mix(c, 0xe4ecf4, 0.45) if _snowy() else c)
							continue
						put(p.x, p.y, Forest.floor_colour(p.x % 128, p.y % 128, wood, _snowy()) if Wear.noise(p.x, p.y, 14.0, 4) > 0.45 else (rough(p.x, p.y) if _snowy() else Season.grass(rough(p.x, p.y))))
			for q in Forest.plant(wood, 224 - a0, 0, OUTER.end - b0, hash(wood) % 9973 + near * 977 + end * 331 + int(ground.fronts[near])):
				var r: float = Forest.SIZES[q[3]] * 1.05
				if q[0] < r + 5.0 or q[1] < r + 5.0 or Vector2(q[0], q[1]).length() < NO_CORNER + r + 3.0 or absf(q[0] - q[1]) / 1.41421 < 7.0 + r * 0.4:
					continue      # over a stand, the pitch's surround or the path
				var tree := [q[2], q[3], q[4]]
				wood_trees.append(tree)
				up.append([tree, place_of.call(a0 + int(q[0]), b0 + int(q[1]))])
	Forest.make(wood_trees, _snowy())
	for q in up:
		wood_at.append(Vector2(q[1] - field().position))
	up.sort_custom(func(a, b): return a[1].y < b[1].y or (a[1].y == b[1].y and a[1].x < b[1].x))
	var img := done()
	for q in up:
		var pic := Forest.picture(q[0][0], q[0][1], q[0][2], _snowy())
		var r: int = Forest.SIZES[q[0][1]]
		img.blend_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), q[1] - Vector2i(r + 2, r + 2))
	d = img.get_data()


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
