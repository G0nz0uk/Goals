extends RefCounted
## v2 (the owner, 28 Dec: "make some of the very small grounds with trees have grounds with many more trees and different types,
## colours and sizes too, like the ground is on the side of a forest"). The wood round some non-league grounds (Stadiums.village
## "wood"), for v2_stands.gd: the trees seen from above, lit from the top left like the players, and where they stand.
## Four kinds of wood: broad-leaved, mixed, pines and autumn. Picture only; every look and size is v2's own.
const Wear := preload("res://scripts/match/v2_pitch.gd")
const Season := preload("res://scripts/match/v2_season.gd")

## kind: [its shape, its colours from the shade to the light].
const KINDS := {
	"oak": ["round", [0x1a3a16, 0x2a5420, 0x3e722c, 0x5c9440]],
	"elm": ["round", [0x24421a, 0x3a6226, 0x567f34, 0x7ca048]],
	"ash": ["round", [0x1c4424, 0x2c6034, 0x427e46, 0x62a05c]],
	"lime": ["round", [0x3a5a1c, 0x567c2a, 0x789c3c, 0xa0bc58]],
	"copper": ["round", [0x34161e, 0x50222a, 0x70343a, 0x94504e]],
	"birch": ["airy", [0x4a6428, 0x6e8a3c, 0x94ac54, 0xbccc7c]],
	"hawthorn": ["airy", [0x4a6a3c, 0x7c9c6c, 0xc4d4ba, 0xf2f2ea]],
	"gold": ["round", [0x7a4a10, 0xa86c18, 0xd09428, 0xecbc4c]],
	"orange": ["round", [0x6e2c10, 0x9c4418, 0xc86424, 0xe88c40]],
	"red": ["airy", [0x5a1614, 0x862420, 0xb03a2c, 0xd05c40]],
	"pine": ["pointed", [0x0e2a20, 0x16402e, 0x24583e, 0x3c7654]],
	"spruce": ["pointed", [0x18352f, 0x285049, 0x416e62, 0x67917f]],
	"larch": ["pointed", [0x2c4a1c, 0x446a2a, 0x648a3c, 0x88aa58]],
}
## Each wood's trees, out of 100.
const WOODS := {
	"broad": {"oak": 24, "elm": 18, "ash": 18, "lime": 12, "birch": 12, "copper": 6, "hawthorn": 4, "pine": 6},
	"mixed": {"oak": 14, "elm": 10, "ash": 12, "lime": 8, "birch": 12, "copper": 4, "pine": 20, "spruce": 10, "larch": 10},
	"pines": {"pine": 42, "spruce": 18, "larch": 14, "birch": 14, "oak": 6, "ash": 6},
	"autumn": {"gold": 20, "orange": 18, "red": 12, "oak": 14, "elm": 10, "lime": 8, "copper": 4, "pine": 14},
}
const SIZES := [9, 13, 18, 24, 31]      # px, half across: a sapling to a giant
const FLOOR := [0x3c4424, 0x2e3a1e, 0x4a4628, 0x363018]     # moss, ferns, old leaves, earth
const FLOOR_SPRING := [0x466026, 0x385220, 0x52602e, 0x403c1e]
const FLOOR_WINTER := [0x443c2a, 0x363020, 0x54442c, 0x2c261c]
const FLOOR_AUTUMN := [0x5a4a24, 0x4a3c1e, 0x7c5426, 0x3c3018]

static var _kept := {}


static func floor_colour(x: int, y: int, wood: String, snow: bool) -> int:
	var luck := Wear.hsh(x, y) % 100
	if snow:
		return [0xe4eaf0, 0xd4dce6, 0xeef2f6][luck % 3] if luck < 92 else 0x8a8678
	var tones: Array = {"spring": FLOOR_SPRING, "summer": FLOOR, "autumn": FLOOR_AUTUMN, "winter": FLOOR_WINTER}[Season.now]
	if Season.now == "spring" and Wear.hsh(x / 26, y / 26) % 3 == 0 and luck % 5 < 2:      # bluebells
		return 0x6a6ed0 if luck % 2 else 0x5056b4
	return tones[0 if luck < 40 else (1 if luck < 70 else (2 if luck < 88 else 3))]


## The trees of a stretch `long` px along, from `near` to `far` px out: [[along, out, kind, size, look], ...]. Big ones first, then smaller
## ones in the gaps; their heads may touch and overlap a little, as in a wood.
static func plant(wood: String, long: int, near: int, far: int, seed: int) -> Array:
	var bag := []
	for kind: String in WOODS[wood]:
		for i in int(WOODS[wood][kind]):
			bag.append(kind)
	var out := []
	var cells := {}
	for q in [[4, 900], [3, 420], [2, 260], [1, 170], [0, 150]]:      # size, px of wood for each try
		var r: int = SIZES[q[0]]
		var span := far - near
		for i in long * span / int(q[1]):
			var a := Wear.hsh(seed + i * 7, q[0] * 131 + 3)
			var b := Wear.hsh(seed + i * 13, q[0] * 57 + 11)
			var at := Vector2i(a % long, near + b % span)
			if at.y < near + r * 6 / 10 or at.x < r / 2 or at.x > long - r / 2:
				continue
			var free := true
			for cx in range(at.x / 64 - 1, at.x / 64 + 2):
				for cy in range(at.y / 64 - 1, at.y / 64 + 2):
					for o in cells.get(Vector2i(cx, cy), []):
						if Vector2(at - o[0]).length() < (r + int(o[1])) * 0.74:
							free = false
			if not free:
				continue
			var cell := at / 64
			if not cells.has(cell):
				cells[cell] = []
			cells[cell].append([at, r])
			out.append([at.x, at.y, bag[(a >> 9) % bag.size()], q[0], (b >> 9) % 3])
	return out


## Makes the pictures of these [kind, size, look] that aren't kept yet, spread over the processor's cores.
static func make(wanted: Array, snow: bool) -> void:
	var todo := []
	for q in wanted:
		var key := [q[0], q[1], q[2], snow, Season.now]
		if not _kept.has(key) and not key in todo:
			todo.append(key)
	if todo.is_empty():
		return
	var made := []
	made.resize(todo.size())
	var job := WorkerThreadPool.add_group_task(func(i: int): made[i] = _draw(todo[i][0], todo[i][1], todo[i][2], snow), todo.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(job)
	for i in todo.size():
		_kept[todo[i]] = made[i]


## A tree's colours at this time of year (under snow as they always were). The gold, orange and red kinds are green till autumn, or in blossom in
## spring; the others turn in autumn, one in four keeping its green, and what leaves are left in winter are brown.
const GREENS := {"gold": "lime", "orange": "elm", "red": "ash"}
const PINK := [0x8a4a64, 0xb87090, 0xe0a0b8, 0xf8d8e2]
static func tones_in(kind: String, look: int, snow: bool) -> Array:
	var own: Array = KINDS[kind][1]
	if snow:
		return own
	var shift := func(from: Array, to: int, t: float) -> Array: return from.map(func(c): return Season.mix(c, to, t))
	if KINDS[kind][0] == "pointed":
		if kind == "larch" and Season.now in ["autumn", "winter"]:      # the one conifer that turns
			return [0x5c3c14, 0x86601c, 0xb08a30, 0xd2b050] if Season.now == "autumn" else [0x3c3024, 0x544432, 0x6e5c44, 0x88765a]
		return own
	match Season.now:
		"spring":
			if kind == "red" or kind == "copper" and look == 0: return PINK
			if kind == "hawthorn": return own
			return shift.call(KINDS[GREENS.get(kind, kind)][1], 0xb8e85c, 0.0 if kind == "copper" else 0.24)
		"summer":
			return KINDS[GREENS.get(kind, "ash" if kind == "hawthorn" else kind)][1]
		"autumn":
			if GREENS.has(kind) or kind == "copper": return own
			var turn := (hash(kind) % 4 + look) % 4
			return shift.call(own, 0x8a7a28, 0.3) if turn == 0 else KINDS[["gold", "orange", "red"][turn - 1]][1]
	return shift.call(KINDS[GREENS.get(kind, kind)][1], 0x6c4c2c, 0.62)


## The colours of one of a wood's trees, by luck, for the small picture of the ground (StadiumPicture).
static func tones(wood: String, luck: int) -> Array:
	var n := luck % 100
	for kind: String in WOODS[wood]:
		n -= int(WOODS[wood][kind])
		if n < 0:
			return KINDS[GREENS.get(kind, kind)][1]
	return KINDS.oak[1]


static func picture(kind: String, size: int, look: int, snow: bool) -> Image:
	var key := [kind, size, look, snow, Season.now]
	if not _kept.has(key):
		_kept[key] = _draw(kind, size, look, snow)
	return _kept[key]


## In winter some of the leafy ones have lost leaves ("during winter some trees will have less leaves too, not all trees though", the
## owner, 28 Dec): the share still on, 1 for most and for every evergreen.
const Limbs := preload("res://scripts/match/v2_dead_tree.gd")
static func leafy(kind: String, size: int, look: int, snow: bool) -> float:
	if KINDS[kind][0] == "pointed" or not snow and Season.now not in ["autumn", "winter"]:
		return 1.0
	if not snow:      # most are bare in a winter without snow, a few still on their way in autumn
		var n := Wear.hsh(hash(kind) % 9941 + size * 17, look * 7 + 5) % 100
		if Season.now == "autumn":
			return 0.42 if n < 16 else 1.0
		return 0.06 if n < 45 else (0.34 if n < 80 else 1.0)
	var luck := Wear.hsh(hash(kind) % 9941 + size * 17, look * 7 + 5) % 100
	return 0.1 if luck < 12 else (0.42 if luck < 36 else 1.0)


## One tree: its head, dark under the edge, and its shadow to the bottom right (longer the taller it is).
static func _draw(kind: String, size: int, look: int, snow: bool) -> Image:
	var shape: String = KINDS[kind][0]
	var tones: Array = tones_in(kind, look, snow)
	var r := float(SIZES[size]) * (1.0 + 0.05 * (look - 1))
	var shade := Vector2(3, 4) + Vector2(1, 1.2) * size
	var px := int(r * 2.0) + 6 + int(shade.y)
	var mid := Vector2(r + 2, r + 2)
	var seed := hash(kind) % 9973 + size * 31 + look * 7
	var clumps := []
	if shape != "pointed":
		var rings: Array = [[0.62, 7 + size * 2, 0.36], [0.3, 4 + size, 0.36], [0.0, 1, 0.4]] if shape == "round" else [[0.66, 7 + size, 0.27], [0.34, 5, 0.27], [0.0, 1, 0.26]]
		for ring in rings:
			for i in int(ring[1]):
				var luck := Wear.hsh(seed + i * 5, int(float(ring[0]) * 100.0) + look)
				var turn: float = TAU * (i + (luck % 60) / 100.0) / float(ring[1])
				clumps.append([mid + Vector2.from_angle(turn) * r * (float(ring[0]) + ((luck >> 7) % 17 - 8) / 100.0), r * (float(ring[2]) * (0.8 + ((luck >> 12) % 40) / 100.0))])
	var points := 9 + (seed % 3) + size
	var img := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	var on := leafy(kind, size, look, snow)
	if on < 1.0:      # its branches, which show between what leaves are left
		var limbs := []
		var many := 5 + size / 2
		for i in many:
			var a := (i + Limbs._luck(seed, i) * 0.6) * TAU / many
			Limbs._limb(limbs, mid, a, r * 0.62, 1.2 + size * 0.45, false, 0 if size > 1 else 1, seed + i * 43)
		for q in limbs:
			Limbs._line(img, q[0] + shade * 0.6, q[1] + shade * 0.6, q[2], Color(0, 0, 0, 0.3), Color(0, 0, 0, 0))
		for q in limbs:
			Limbs._line(img, q[0], q[1], q[2], Color8(0x4c, 0x3e, 0x34) if snow else Color8(0x74, 0x62, 0x52), (Color8(0xe4, 0xec, 0xf4) if snow else Color8(0xb4, 0xa2, 0x8c)) if q[2] > 1.3 else (Color8(0x7a, 0x6a, 0x5c) if snow else Color8(0x98, 0x86, 0x74)))
	for y in px:
		for x in px:
			if on < 1.0 and Wear.noise(x + seed % 97, y, 3.4, 6) > 0.26 + on * 0.55:
				continue
			var p := Vector2(x, y)
			var light := -9.0
			var under := false
			if shape == "pointed":      # branches out from the tip, in tiers one above another
				light = _needles(p - mid, r, points, look)
				under = light < -5.0 and _needles(p - mid - shade, r, points, look) > -5.0
			else:
				for c in clumps:        # the last clump over the others
					var q: Vector2 = p - c[0]
					if q.length_squared() < c[1] * c[1]:
						light = -(q.x + q.y) / (float(c[1]) * 1.6) * 0.6
					if (q - shade).length_squared() < c[1] * c[1]:
						under = true
			if light > -5.0:
				var v := light - ((p - mid).x + (p - mid).y) / (r * 2.4) * 0.7 + (float(Wear.hsh(x / 2 + seed, y / 2) % 100) / 100.0 - 0.5) * 0.6
				var c: int = tones[3 if v > 0.5 else (2 if v > 0.05 else (1 if v > -0.42 else 0))]
				if snow and v > 0.0:
					c = 0xe4ecf4 if v > 0.3 else 0xb8c8d8
				img.set_pixel(x, y, Color8(c >> 16, (c >> 8) & 255, c & 255))
			elif under:
				img.set_pixel(x, y, Color(0, 0, 0, 0.38))
	return img


## How light a conifer is here, -9 where it isn't.
static func _needles(q: Vector2, r: float, points: int, look: int) -> float:
	var far := q.length()
	if far >= r:
		return -9.0
	var turn := q.angle() + look * 0.4
	for tier in [0.42, 0.72, 1.0]:      # the top tier covers those below
		var edge: float = r * float(tier) * (0.74 + 0.26 * absf(cos((turn + float(tier) * 2.0) * points / 2.0)))
		if far < edge:
			return 0.5 - far / edge * 0.95 + (0.25 if tier < 0.5 else 0.0)
	return -9.0


## The leaves in the air or just come down at this update: [[where on the ground, colour, px up, its size as it turns over, how solid], ...].
## Each of so many leaves falls from one tree after another, swaying, and lies a while before it goes. By the clock alone, so a look
## at the same moment always shows the same ones. Conifers drop none. They blow in from the front of the wood towards the pitch (field),
## where they show: over the trees they can't be seen.
const LEAVES := 40              # at once, all round the ground
const LEAVES_AUTUMN := 120
const FRONT := 135.0           # px from the pitch: the front of the wood
const FALL := 190               # updates in the air
const LIE := 160                # and on the ground
static func leaves(wood: String, trees: Array, at: PackedVector2Array, now: int, visible: Rect2, field := Rect2(0, 0, 912, 1392)) -> Array:
	var out := []
	if trees.is_empty() or at.size() != trees.size():
		return out
	var many: int = mini({"autumn": LEAVES_AUTUMN, "winter": LEAVES / 4}.get(Season.now, LEAVES), trees.size())
	for i in many:
		var long := FALL + LIE + 30 + Wear.hsh(i, 5) % 240      # with a wait before its next
		var since := now + Wear.hsh(i, 9) % long
		var turn := since / long
		var age := since % long
		if age >= FALL + LIE:
			continue
		var luck := Wear.hsh(i * 31 + 7, turn)
		var n := luck % trees.size()
		for again in 5:      # one near the front, if it comes up
			if at[n].distance_to(at[n].clamp(field.position, field.end)) < FRONT and KINDS[trees[n][0]][0] != "pointed":
				break
			n = Wear.hsh(n + again, luck % 9973) % trees.size()
		if not visible.grow(130.0).has_point(at[n]) or KINDS[trees[n][0]][0] == "pointed":
			continue
		var r := float(SIZES[trees[n][1]])
		var angle := (luck >> 9) % 628 / 100.0
		var from := at[n] + Vector2.from_angle(angle) * r * 0.8
		var inward := (at[n].clamp(field.position, field.end) - at[n]).normalized()
		var drift := inward.rotated(((luck >> 5) % 120 - 60) / 60.0) * (30.0 + r + (luck >> 12) % 50)
		var fell := minf(float(age) / FALL, 1.0)
		var sway := sin(age * 0.07 + angle) * 7.0 * (1.0 - fell * 0.5) if age < FALL else sin(FALL * 0.07 + angle) * 3.5
		var place := from + drift * fell + Vector2(sway, 0)
		if not visible.has_point(place):
			continue
		var tones: Array = tones_in(trees[n][0], trees[n][2], false)
		var c: int = tones[2 + (luck >> 16) % 2]
		var face: int = (age / 9 + i) % 4 if age < FALL else i % 2      # flat on, edge on
		var solid := 1.0 if age < FALL + LIE - 40 else (FALL + LIE - age) / 40.0
		out.append([place, Color8(c >> 16, (c >> 8) & 255, c & 255), (16.0 + r) * (1.0 - fell), [Vector2(3, 2), Vector2(2, 2), Vector2(2, 1), Vector2(2, 3)][face], solid])
	return out


# ---- birds ----

## The odd bird (the owner, 28 Dec: "have the odd bird land in the tree or fly out"): it comes in along the wood, lands in a tree, sits
## a while and flies off again, then another tree has its turn. By the clock alone, as the leaves. Crows, wood pigeons and small brown
## birds. [[where on the ground below it, px up, the way it faces (0-15), its kind, its wings (0 open, 1 half, 2 folded)], ...].
const BIRDS := 14               # all round a small ground
const BIRDS_CORNERS := 5        # and in a league ground's corners
const FLIGHT := 170             # updates in, and out
const FAR := 520.0              # px it is seen coming from, and going to
const HIGH := 46.0
static func birds(trees: Array, at: PackedVector2Array, now: int, visible: Rect2, field: Rect2) -> Array:
	var out := []
	if trees.is_empty() or at.size() != trees.size():
		return out
	for i in (BIRDS if trees.size() > 300 else BIRDS_CORNERS):
		var sits := 260 + Wear.hsh(i, 21) % 500
		var long := FLIGHT * 2 + sits + 60 + Wear.hsh(i, 23) % 500
		var since := now + Wear.hsh(i, 25) % long
		var turn := since / long
		var age := since % long
		if age >= FLIGHT * 2 + sits:
			continue
		var luck := Wear.hsh(i * 37 + 3, turn)
		var n := luck % trees.size()
		for again in 5:      # a big tree near the front, if one comes up
			if int(trees[n][1]) >= 2 and at[n].distance_to(at[n].clamp(field.position, field.end)) < FRONT + 30.0:
				break
			n = Wear.hsh(n + again, luck % 9967) % trees.size()
		var home := at[n] - Vector2(2, 2)
		if not visible.grow(FAR).has_point(home):
			continue
		var kind := 0 if luck % 10 < 3 else (1 if luck % 10 < 6 else 2)
		var outward := (at[n] - at[n].clamp(field.position, field.end)).normalized()
		var flying := age < FLIGHT or age >= FLIGHT + sits
		if not flying:      # looking about now and then
			var look := Wear.hsh(luck % 9973 + (age - FLIGHT) / 70, 5) % 16
			if visible.has_point(home):
				out.append([home, 0.0, look, kind, 2])
			continue
		var leaving := age >= FLIGHT
		var t := float(age - FLIGHT - sits) / FLIGHT if leaving else 1.0 - float(age) / FLIGHT      # 0 at the tree, 1 far away
		var turned := (0.9 + (luck >> 8) % 60 / 100.0) * (1.0 if ((luck >> 15) % 2 == 0) != leaving else -1.0)
		var away := outward.rotated(turned) * FAR
		var bend := outward.rotated(turned * 0.3) * 90.0
		var way := func(q: float) -> Vector2: return home + away * q * q * 0.35 + away * q * 0.65 + bend * sin(q * PI) * 0.6
		var place: Vector2 = way.call(t)
		var step: Vector2 = way.call(minf(t + 0.02, 1.02)) - place
		if not leaving:
			step = -step
		var up := HIGH * smoothstep(0.0, 0.45, t)
		if not visible.has_point(place) and not visible.has_point(place - Vector2(0, up)):
			continue
		# It beats its wings hard as it leaves and to land, and glides in between.
		var beat := (age / 4 + i) % 4 if t < 0.25 or (age / 40 + i) % 3 != 0 else 0
		out.append([place, up, posmod(roundi(step.angle() / TAU * 16.0), 16), kind, [0, 1, 2, 1][beat]])
	return out


## [body, wings, a mark] and how big: a crow, a wood pigeon (a white bar on its wings), a small brown bird.
const FEATHERS := [[0x24242c, 0x16161c, 0x3c3c48, 1.0], [0x8c94a4, 0x6c7484, 0xe8ecf0, 0.95], [0x7c5a38, 0x5a4028, 0xa88458, 0.68]]
static var _birds := {}
static func bird_picture(kind: int, way: int, wings: int) -> ImageTexture:
	var key := kind * 100 + way * 4 + wings
	if _birds.has(key):
		return _birds[key]
	var big: float = FEATHERS[kind][3]
	var img := Image.create_empty(19, 19, false, Image.FORMAT_RGBA8)
	var ahead := Vector2.from_angle(TAU * way / 16.0)
	var span: float = [8.2, 5.4, 2.0][wings] * big
	for y in 19:
		for x in 19:
			var q := Vector2(x - 9, y - 9)
			var f := q.dot(ahead)
			var s := absf(q.dot(ahead.orthogonal()))
			var c := -1
			if s <= span and absf(f - 0.8 * big + s * 0.38) < lerpf(1.9, 0.8, s / 8.2) * big + 0.15:      # the wings, swept back
				c = FEATHERS[kind][1]
				if kind == 1 and s > span * 0.45 and s < span * 0.7 and wings < 2:
					c = FEATHERS[kind][2]
			if s < 0.7 + 0.35 * (-f - 3.0 * big) and f < -2.5 * big and f > -5.6 * big:      # its tail, fanned a little
				c = FEATHERS[kind][1]
			if (f / (3.7 * big)) * (f / (3.7 * big)) + (s / (1.5 * big)) * (s / (1.5 * big)) < 1.0:
				c = FEATHERS[kind][0]
			if Vector2(f - 3.7 * big, s).length() < 1.25 * big:      # its head
				c = FEATHERS[kind][2] if kind != 1 else 0x707a8c
			if c >= 0:
				img.set_pixel(x, y, Color8(c >> 16, (c >> 8) & 255, c & 255))
	_birds[key] = ImageTexture.create_from_image(img)
	return _birds[key]
