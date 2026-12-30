extends RefCounted
## The country round a small ground that isn't in a wood (the owner, 28 Dec: "make the wooded areas more interesting to look at and a hill
## bit or a some dog walking routes people use. maybe a more wooded area than the other areas"): one side thick with trees, the rest
## meadow with a few; a trodden path along the wood with a branch over a hill to the ground, and people walking their dogs on it.
## V2Stands.outside calls make(); the walkers are by the clock alone, as the birds, and never reach the simulation.
const Wear := preload("res://scripts/match/v2_pitch.gd")
const Season := preload("res://scripts/match/v2_season.gd")
const Forest := preload("res://scripts/match/v2_forest.gd")
const WIDE := 6.5            # px, half across the path


## s: the V2Stands; lots and up as in outside(). Returns nothing: draws the ground, adds the trees to up, and leaves s.trail (pitch px).
static func make(s, lots: Array, up: Array, from: int) -> void:
	var luck := Wear.hsh(s.place % 9749, 29)
	var green := func(lot: Array) -> bool: return lot[3] in ["trees", "bushes"]
	var shut := []            # rectangles no path or hill goes over
	var parked := {}
	for lot in lots:
		if not green.call(lot):
			shut.append(s._lot_rect(lot[0], from - 4, 260, lot[1] - 6, lot[1] + lot[2] + 6))
			parked[lot[0]] = true
	var longs: Array = [2, 3] if s.hz else [0, 1]
	var ends: Array = [0, 1] if s.hz else [2, 3]
	var could := (longs + ends).filter(func(q): return not parked.has(q))
	if could.is_empty():
		could = ends
	var thick: int = could[0] if s.is_long(could[0]) else could[luck % could.size()]
	var open := func(p: Vector2) -> bool: return shut.all(func(r): return not (r as Rect2i).has_point(Vector2i(p)))

	# The path: along the thick side from one edge of the picture to the other, and a branch round by a neighbouring side to the ground.
	var out := func(v: int) -> int: return from + 54 + int(sin(v / 97.0 + luck % 6) * 17.0 + sin(v / 41.0) * 5.0)
	var main := []
	for v in range(-24, s.along(thick) + 24, 5):
		main.append(Vector2(s.spot(thick, out.call(v), v)))
	var beside: Array = ends if s.is_long(thick) else longs
	var next: int = beside[(luck >> 6) % 2]
	if parked.has(next) and not parked.has(beside[1 - beside.find(next)]):
		next = beside[1 - beside.find(next)]
	var axis := func(p: Vector2) -> float: return p.y if next < 2 else p.x      # along that side
	var nearest := Vector2.INF
	for p: Vector2 in main:      # where the branch leaves the main path: as far out as it runs
		var q := Vector2(s.spot(next, from + 50, int(axis.call(p))))
		if nearest == Vector2.INF or p.distance_to(q) < nearest.distance_to(Vector2(s.spot(next, from + 50, int(axis.call(nearest))))):
			nearest = p
	var v0 := int(axis.call(nearest))
	var goal := int(s.along(next) / 2) + (80 if v0 < s.along(next) / 2 else -80)
	var branch := [nearest]
	var steps := absi(goal - v0) / 5
	for i in range(1, steps):
		var v := v0 + (goal - v0) * i / steps
		var u := from + 48 + int(sin(i / 13.0) * 14.0)
		u = int(lerpf(u, from + 26, smoothstep(0.8, 1.0, i / float(steps))))
		branch.append(Vector2(s.spot(next, u, v)).lerp(nearest, 1.0 - smoothstep(0.0, 0.12, i / float(steps))))

	for u in range(from + 24, 87, -4):      # and straight in, through a gate if there's a fence, to the walk round the pitch
		branch.append(Vector2(s.spot(next, u, goal)))

	_meadow(s, lots, green, from)
	var top := Vector2(s.spot(next, from + 50, (v0 + goal) / 2))
	var hill := Vector2(165, 74) if next >= 2 else Vector2(74, 165)
	_hill(s, top, hill, open, next, from)
	s.hill_at = top
	for run in [main, branch]:
		var good := []      # its longest stretch, for the walkers; past a car park it goes on (the owner's picture, 29 Dec: a gate with no path to it)
		var stretch := []
		for p: Vector2 in run:
			if open.call(p):
				stretch.append(p)
				_trodden(s, p)
			else:
				stretch = []
			if stretch.size() > good.size():
				good = stretch
		if good.size() > s.trail.size():
			s.trail = PackedVector2Array(good.map(func(p): return p - Vector2(s.field().position)))
			s.trail_open = [good[0], good[-1]].map(func(p): return not Rect2(-10, -2, s.w + 20, s.h + 20).has_point(p))      # off the picture there

	if open.call(Vector2(s.spot(next, from + 10, goal))):
		s.gate(next, goal, [0x94805c, 0x867250, 0xa08c68, 0x8c7856], 0)
	# Trees: thick on that side, a scatter on the others, none on the path or the hill's top.
	var ways := main + branch
	var growing := up.size()
	var stood := []      # [where, how wide], for the bushes to keep off
	for lot in lots:
		if not green.call(lot):
			continue
		var full: bool = lot[0] == thick
		var seed: int = s.place % 9973 + lot[0] * 977 + lot[1]
		var trees := Forest.plant("mixed" if full else "broad", lot[2], from, 236, seed)
		if full:      # and more in the gaps
			for q in Forest.plant("mixed", lot[2], from, 236, seed + 5003):
				if int(q[3]) < 4 and trees.all(func(o): return Vector2(o[0] - q[0], o[1] - q[1]).length() > (Forest.SIZES[o[3]] + Forest.SIZES[q[3]]) * 0.55):
					trees.append(q)
		for q in trees:
			var pick := Wear.hsh(q[0] * 7 + lot[1], q[1] + lot[0] * 41)
			var size: int = q[3]
			if not full:      # in clumps, with open grass between
				if Wear.noise(q[0] + lot[1], q[1] + lot[0] * 300, 74.0, 19) < 0.47 or pick % 100 < 22:
					continue
				size = mini(size, 3)
			var r := float(Forest.SIZES[size])
			var at := Vector2(s.spot(lot[0], q[1], lot[1] + q[0]))
			if ((at - top) / hill).length() < 0.75 or ways.any(func(p): return absf(p.x - at.x) < 40.0 and p.distance_to(at) < r * 0.85 + WIDE):
				continue
			s.wood_trees.append([q[2], size, q[4]])
			up.append([0, [q[2], size, q[4]], Vector2i(at)])
			stood.append([at, r])
		if not full:
			_bushes(s, lot, from, stood, ways, top, hill, up)
	if Rect2(30, 30, s.w - 60, s.h - 60).has_point(top):
		# By the path at the top of the hill, on the side away from the pitch and facing it, clear of the path all along (the owner, 29 Dec:
		# "odd placed bench": it stood on the path's edge, side-on to it). At the bottom of the picture it is above the path, its front to us.
		var bench := _bench(s._snowy()) if next >= 2 else _bench_side(s._snowy(), next == 0)
		var mid := Vector2i(top)
		var way: int = [-1, 1, -1, -1][next]
		var edge := -INF
		for p: Vector2 in ways:
			if absf(p.y - top.y if next < 2 else p.x - top.x) < 22.0 and p.distance_to(top) < 60.0:
				edge = maxf(edge, (p.x if next < 2 else p.y) * way)
		if edge > -INF:
			var off := int(edge * way) + way * int(WIDE + 5.0 + (bench.get_width() if next < 2 else bench.get_height()) / 2.0)
			mid = Vector2i(off, mid.y) if next < 2 else Vector2i(mid.x, off)
		var at := mid - bench.get_size() / 2
		var room := Rect2i(at, bench.get_size()).grow(4)
		if [room.position, room.end, Vector2i(room.end.x, room.position.y), Vector2i(room.position.x, room.end.y)].all(func(q): return open.call(Vector2(q))):      # not in a car park
			for i in range(up.size() - 1, growing - 1, -1):      # no bush over it
				if up[i][1] is Image and Rect2i(up[i][2], up[i][1].get_size()).intersects(room):
					up.remove_at(i)
					s.bushes -= 1
			up.append([at.y + 10, bench, at])
			s.bench_at = Rect2i(at, bench.get_size())


## Bushes in thickets between the trees, and the odd one by itself; none on the path, under a tree or round the bench.
static func _bushes(s, lot: Array, from: int, stood: Array, ways: Array, top: Vector2, hill: Vector2, up: Array) -> void:
	for a in range(8, int(lot[2]) - 6, 13):
		for b in range(from + 13, 238, 13):
			var luck := Wear.hsh(a + lot[1] + s.place % 9907, b * 3 + lot[0] * 733)
			var thicket := Wear.noise(a + lot[1], b + lot[0] * 300, 34.0, 53)
			if luck % 100 >= (68 if thicket > 0.57 else 5):
				continue
			var at := Vector2(s.spot(lot[0], b + (luck >> 8) % 9 - 4, lot[1] + a + (luck >> 12) % 9 - 4))
			if ((at - top) / hill).length() < 0.42 or stood.any(func(q): return at.distance_to(q[0]) < float(q[1]) + 5.0):
				continue
			if ways.any(func(p): return absf(p.x - at.x) < 20.0 and p.distance_to(at) < 11.0 + WIDE):
				continue
			var look := int(Wear.noise(at.x, at.y, 60.0, 59) * 2.99) * 3 + (luck >> 16) % 3      # neighbours mostly of one green
			var pic: Image = s._plant(false, look)
			up.append([int(at.y), pic, Vector2i(at) - pic.get_size() / 2])
			s.bushes += 1


## Lighter and darker grass in soft drifts, and flowers. (Streaks of long grass and sheep's tracks round the hill were taken out again: the
## owner, 28 Dec, wasn't sure about them, "or just include more trees/bushes".)
static func _meadow(s, lots: Array, green: Callable, from: int) -> void:
	var snow: bool = s._snowy()
	for lot in lots:
		if not green.call(lot):
			continue
		var r: Rect2i = s._lot_rect(lot[0], from, 250, lot[1], lot[1] + lot[2])
		if not r.has_area():
			continue
		var rows := []
		rows.resize(r.size.y)
		var job := WorkerThreadPool.add_group_task(func(i: int): rows[i] = _meadow_row(s, r.position.y + i, r.position.x, r.end.x, snow), r.size.y, -1, true)
		WorkerThreadPool.wait_for_group_task_completion(job)
		for i in rows.size():
			var row: PackedInt32Array = rows[i]
			for k in row.size():
				if row[k] >= 0:
					s.put(r.position.x + k, r.position.y + i, row[k])


## One line of it, its colours, -1 where the grass stays as it is.
static func _meadow_row(s, y: int, x0: int, x1: int, snow: bool) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(x1 - x0)
	out.fill(-1)
	for x in range(x0, x1):
		var luck := Wear.hsh(x, y) % 1000
		if snow:
			if luck < 26 and Wear.noise(x, y, 52.0, 23) > 0.6: out[x - x0] = 0x8c8a6c      # stalks through the snow
			continue
		var drift := Wear.noise(x, y, 52.0, 23)
		var was: int = s.at(x, y)
		if (was >> 8 & 255) <= (was >> 16 & 255) + 12:      # the walk's gravel, not grass
			continue
		var c := Season.grass(was) if Season.now != "summer" else -1
		was = Season.grass(was)
		if drift > 0.56:
			c = s.mix(was, {"spring": 0x86c048, "summer": 0xa8a848, "autumn": 0xb09848, "winter": 0x9c8c5c}[Season.now], clampf((drift - 0.56) * 2.0, 0.0, 0.26))
		elif drift < 0.4:
			c = s.mix(was, 0x1e5a20, clampf((0.4 - drift) * 5.0, 0.0, 0.25))
		var bed := Wear.noise(x, y, 30.0, 31)
		match Season.now:      # flowers, daffodils and all in spring; fallen leaves in drifts in autumn
			"spring":
				if luck < 85 and bed > 0.58: c = [0xf4f4ec, 0xffe034, 0xffd028, 0xe8a0d0][Wear.hsh(x / 60, y / 60) % 4]
			"summer":
				if luck < 55 and bed > 0.66: c = [0xf4f4ec, 0xf0d040, 0xd84038, 0xb878c8][Wear.hsh(x / 60, y / 60) % 4]
			"autumn":
				if luck < (190 if bed > 0.6 else 14): c = [0xc86424, 0xd09428, 0x9c4418, 0xb03a2c][luck % 4]
			"winter":
				if luck < 60 and bed > 0.62: c = 0x5c4c30
		out[x - x0] = c
	return out


## A hill: grass lit on the slopes that face the light at the top left, dark on the others.
static func _hill(s, top: Vector2, size: Vector2, open: Callable, side: int, from: int) -> void:
	var edge := Vector2(s.spot(side, from + 8, 0))      # not over the walk round the pitch
	var snow: bool = s._snowy()
	for y in range(maxi(0, int(top.y - size.y)), mini(s.h, int(top.y + size.y) + 1)):
		for x in range(maxi(0, int(top.x - size.x)), mini(s.w, int(top.x + size.x) + 1)):
			if (side == 0 and x > edge.x) or (side == 1 and x < edge.x) or (side == 2 and y > edge.y) or (side == 3 and y < edge.y):
				continue
			var q := (Vector2(x, y) - top) / size
			var far := q.length() + (Wear.noise(x, y, 24.0, 37) - 0.5) * 0.12
			if far >= 1.0 or not open.call(Vector2(x, y)):
				continue
			var steep := 4.0 * far * (1.0 - far * far)               # of (1 - far²)²
			var gap: float = absf(x - edge.x) if side < 2 else absf(y - edge.y)      # it runs out before the walk
			steep *= smoothstep(0.0, 26.0, gap)
			var lit := -(q.normalized().x + q.normalized().y) * 0.7 * steep
			var c: int = s.at(x, y)
			if lit > 0.0:
				c = s.mix(c, 0xffffff if snow else 0xb4d868, minf(lit * 0.42, 0.55))
			else:
				c = s.mix(c, 0x6c7c9c if snow else 0x0c3414, minf(-lit * 0.5, 0.62))
			if far < 0.3:
				c = s.mix(c, 0xffffff if snow else 0xc4dc80, 0.16)
			s.put(x, y, c)


static func _trodden(s, at: Vector2) -> void:
	for y in range(-9, 10):
		for x in range(-9, 10):
			var p := Vector2i(at) + Vector2i(x, y)
			if p.x < 0 or p.y < 0 or p.x >= s.w or p.y >= s.h:
				continue
			var off := Vector2(x, y).length() + (Wear.noise(p.x, p.y, 6.0, 43) - 0.5) * 5.0
			if off < WIDE:
				var c: int = [0x94805c, 0x867250, 0xa08c68, 0x8c7856][Wear.hsh(p.x, p.y) % 4]
				if off > WIDE - 1.6 or Wear.noise(p.x, p.y, 11.0, 47) > 0.7: c = s.mix(c, 0x5c5434, 0.4)
				s.put(p.x, p.y, s.mix(c, 0xdce4ec, 0.6) if s._snowy() else c)


static func _bench(snow: bool) -> Image:
	var img := Image.create_empty(26, 14, false, Image.FORMAT_RGBA8)
	for y in 14:
		for x in 26:
			var c := -1
			if x < 24 and y in [0, 1, 3, 4]: c = 0x8a5c30 if y % 3 else 0xa87440
			if x < 24 and y in [6, 7, 8]: c = 0x9c6a38 if y != 8 else 0x5c3c1c
			if x in [2, 3, 20, 21] and y < 12: c = 0x34343a
			if snow and y in [0, 6] and x < 24: c = 0xf0f4f8
			if c >= 0: img.set_pixel(x, y, Color8(c >> 16, c >> 8 & 255, c & 255))
			elif y > 9: img.set_pixel(x, y, Color(0, 0, 0, 0.28))
	return img


## The bench end-on to us, along a path up the side: its back on the left, the seat to the right, or the other way round.
static func _bench_side(snow: bool, back_left: bool) -> Image:
	var img := Image.create_empty(14, 28, false, Image.FORMAT_RGBA8)
	for y in 28:
		for x in 14:
			var c := -1
			if y < 24 and x < 3: c = [0x5c3c1c, 0xa87440, 0x8a5c30][x]      # the back, from above
			elif y < 24 and x >= 4 and x < 11: c = 0x5c3c1c if x in [6, 9] else 0x9c6a38      # the seat's slats
			if y in [2, 21] and x < 11: c = 0x34343a      # the arms
			if y >= 24 and y < 27 and x in [1, 9]: c = 0x34343a      # the near legs
			if snow and y < 24 and x in [1, 5, 7, 8]: c = 0xf0f4f8
			var to := Vector2i(x if back_left else 13 - x, y)
			if c >= 0: img.set_pixelv(to, Color8(c >> 16, c >> 8 & 255, c & 255))
			elif y > 2 and (x < 13 if back_left else x > 1): img.set_pixelv(to, Color(0, 0, 0, 0.28))
	return img


# ---- the people on the path ----

const LEAD := 15.0
const BY := 6.5              # px, half the way between two who walk together
const STANDS := 420          # updates two of them stop to talk, or one while his dog sniffs about
const ROUND := 700           # updates, the last SNIFFS of them standing, for one alone
const SNIFFS := 130
const NOBODY := 700          # updates with nobody, at most, before the next
const EARLY := 0.28          # px an update, the slowest: how long the path can take
## Who uses the path this match: [{seed, start, bike}], a stream of its own each: somebody comes on at one end, goes off at the other and isn't
## seen again, and after a while somebody else comes (the owner, 29 Dec: "just goes left to right. Maybe they could just walk off the screen
## and not come back or a new walker comes on or both and you see them walking or standing together with their dogs. Have the odd old man on his bike").
static func walkers(rng: RandomNumberGenerator, bikes := true) -> Array:
	var out := []
	for i in [1, 2, 2, 3][rng.randi() % 4]:
		out.append({"seed": rng.randi() % 9973, "start": rng.randi() % 100000, "bike": false})
	if bikes:
		out.append({"seed": rng.randi() % 9973, "start": rng.randi() % 100000, "bike": true})
	return out


## Who is on it in one stream at n updates: {} for nobody, else {"people": [[feet, facing, step 0-2, look]], "dogs": [[feet, way (-1 or 1),
## step, which dog, its owner's place in people, facing]], "bike": whether he rides}. facing: "front" (to us), "back", "right" or "left".
## open: whether each end of the path is off the picture. One that isn't (a car park in the way) is where they turn round.
static func now(who: Dictionary, trail: PackedVector2Array, open: Array, n: int) -> Dictionary:
	var long := (trail.size() - 1) * 5.0
	var bike: bool = who.bike
	var through: bool = open[0] and open[1]
	var shut: bool = not open[0] and not open[1]      # nowhere to come from: always the same one, to and fro
	var way := long if through else long * 2.0        # there and back by the one way in
	var cycle := (int(way / 0.9) + NOBODY * 4) if bike else (int(way / EARLY * ROUND / (ROUND - SNIFFS)) + STANDS + NOBODY)
	var t: int = n + int(who.start)
	var turn := 0 if shut else t / cycle
	var gone_by := t if shut else t % cycle
	var luck := Wear.hsh(turn * 31 + 7, int(who.seed))
	if not shut and luck % 100 < (45 if bike else 12) or shut and bike:
		return {}      # nobody this time
	var pace := (0.95 + (luck >> 7) % 25 / 100.0) if bike else EARLY + (luck >> 7) % 15 / 100.0
	var two := not bike and (luck >> 12) % 100 < 45
	var from_far: bool = open[1] and (not open[0] or (luck >> 5) % 2 == 1)
	# How far they've gone: they stop once on the way, those with a dog alone every now and then too.
	var gone := 0.0
	var still := -1      # how long they've stood
	if bike:
		gone = pace * gone_by
	else:
		gone_by -= (luck >> 16) % NOBODY if not shut else 0
		if gone_by < 0:
			return {}
		var halt := int(way * (0.25 + (luck >> 3) % 50 / 100.0) / pace) if two and not shut else 1 << 40
		if gone_by >= halt and gone_by < halt + STANDS:
			still = gone_by - halt
			gone = pace * halt
		else:
			var walked := gone_by if gone_by < halt else gone_by - STANDS
			if two:
				gone = pace * walked
			else:
				var part := walked % ROUND
				gone = pace * (walked / ROUND * (ROUND - SNIFFS) + mini(part, ROUND - SNIFFS))
				if part > ROUND - SNIFFS:
					still = part - (ROUND - SNIFFS)
	if not shut and gone >= way:
		return {}      # off the picture
	var along := fposmod(gone, long * 2.0)
	var back := along > long
	var at := long * 2.0 - along if back else along
	var ahead := smoothstep(0.0, LEAD, minf(absf(along - long), minf(along, long * 2.0 - along))) if not through else 1.0      # the dog comes round him as he turns
	var on := (-1.0 if back else 1.0)
	if from_far:
		at = long - at
		on = -on
	var here := _along(trail, at)
	var heading := (_along(trail, minf(at + 15.0, long)) - _along(trail, maxf(at - 15.0, 0.0))).normalized() * on
	var facing := _facing(heading)
	if bike:
		return {"people": [[here, facing, 1 + t / 8 % 2, luck]], "dogs": [], "bike": true}
	var people := []
	var dogs := []
	var step := 0 if still >= 0 else 1 + t / 11 % 2
	var beside := heading.orthogonal()
	if absf(beside.x) > absf(beside.y) and beside.x < 0.0 or absf(beside.y) >= absf(beside.x) and beside.y < 0.0:
		beside = -beside
	for k in (2 if two else 1):
		var aside := beside * (BY * (k * 2 - 1)) if two else Vector2.ZERO
		var looks := _facing(-aside) if two and still >= 0 else ("front" if still >= 0 else facing)      # face to face
		people.append([here + aside, looks, step, Wear.hsh(luck, 41 + k)])
		if k == 1 and (luck >> 20) % 100 < 35:
			continue      # only one of them has a dog
		var lead := LEAD + sin(t / 60.0 + k * 2.0) * 3.0 + 8.0 * maxf(-heading.y, 0.0)      # clear of his head, going up the screen
		var dog := _along(trail, clampf(at + lead * on * ahead, 0.0, long)) + aside + Vector2(sin(t / 47.0 + k) * 3.0, 2)
		# Going up or down the screen he is seen from behind or in front; stopped there he sniffs about to one side, the same one all the while.
		var side_way := facing in ["right", "left"]
		var dog_way := (-1 if dog.x < people[k][0].x else 1) if side_way else ((luck >> (2 + k)) % 2 * 2 - 1)
		dogs.append([dog, dog_way, 2 + (t / 14 + k) % 2 if still >= 0 else (t / 7 + k) % 2, (luck >> (9 + k * 4)) % DOGS.size(), k, facing if still < 0 else ("right" if dog_way > 0 else "left")])
	return {"people": people, "dogs": dogs, "bike": false}


static func _facing(way: Vector2) -> String:
	if absf(way.x) > absf(way.y):
		return "right" if way.x > 0.0 else "left"
	return "back" if way.y < 0.0 else "front"


## The old man on his bike: a flat cap, white hair and a moustache, a tweed jacket. c cap, h hair, s skin, m moustache, k eye, j jacket,
## d its shade, t trousers, n shoes, r rubber, w spokes, f frame, b basket.
const RIDE := {
	"side": ["......cccc......", ".....ccccccc....", ".....hhsks......", ".....hhssmm.....", "......jjs.......", ".....jjjj.......", "....jjjjdjs.ff..", "....jjjj.dds....", "....djjt...f....", "...fftttt.ff....", ".rrr..ftt.frrr..", "r.w.rffttfr.w.r.", "rwwwrfnnffrwwwr.", "r.w.r..ff.r.w.r.", ".rrr.......rrr.."],
	"front": ["....ccc....", "...ccccc...", "...hssshh..", "...sksks...", "...smmms...", "..jjjjjjj..", ".jjjjjjjjj.", ".jdjjjjjdj.", "sfffffffffs", "...bbbbb...", "..tbdbdbt..", "..tbbbbbt..", "..t..f..t..", "..n..f..n..", ".....r.....", ".....w.....", ".....r....."],
	"back": ["....ccc....", "...ccccc...", "...hhhhh...", "...hhhhh...", "....hhh....", "..jjjjjjj..", ".jjjjjjjjj.", ".jdjjjjjdj.", ".sjjjjjjjs.", "..tjjjjjt..", "..ttffftt..", "..t..f..t..", "..t..r..t..", "..n..r..n..", ".....r.....", ".....w.....", ".....r....."]}
static var _bikes := {}
static func bike_picture(facing: String, step: int, look: int) -> ImageTexture:
	var key := [facing, step, look % 3]
	if _bikes.has(key):
		return _bikes[key]
	var rows: Array = RIDE["side" if facing in ["right", "left"] else facing]
	var wide := String(rows[0]).length()
	var inks := {"c": [0x6a5c48, 0x4c5058, 0x54603c][look % 3], "h": 0xe4e4e0, "s": 0xf0b890, "m": 0xf4f4f0, "k": 0x2a2018, "j": [0x7a6244, 0x5a6448, 0x646068][look % 3],
		"d": [0x584630, 0x404834, 0x48464c][look % 3], "t": 0x4a4238, "n": 0x1c1a1c, "r": 0x1a1a1e, "w": 0x9a9ea4, "f": [0x2a5a3c, 0x8a2428, 0x2c4478][look % 3], "b": 0xb08848}
	var dots := {}
	for y in rows.size():
		for x in String(rows[y]).length():
			var ink: String = rows[y][x]
			if ink != ".":
				dots[Vector2i(wide - 1 - x if facing == "left" else x, y) + Vector2i.ONE] = inks[ink]
	if facing in ["right", "left"]:
		if step == 2:      # the other pedal down
			for x in [5, 6, 7, 8]:
				var a := Vector2i((wide - 1 - x if facing == "left" else x) + 1, 13)
				if dots.get(a, 0) == inks.n:
					dots[a] = inks.f
					dots[a - Vector2i(0, 1)] = inks.n
	else:
		var foot := Vector2i((2 if step == 1 else 8) + 1, 14)
		dots.erase(foot)
		dots[foot - Vector2i(0, 1)] = inks.n
	var img := Image.create_empty(wide + 2, rows.size() + 2, false, Image.FORMAT_RGBA8)
	for p: Vector2i in dots:
		for by in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not dots.has(p + by):
				img.set_pixelv(p + by, Color8(0x18, 0x14, 0x1c))
	for p: Vector2i in dots:
		var c: int = dots[p]
		img.set_pixelv(p, Color8(c >> 16, c >> 8 & 255, c & 255))
	_bikes[key] = ImageTexture.create_from_image(img)
	return _bikes[key]


static func _along(trail: PackedVector2Array, far: float) -> Vector2:
	var i := clampi(int(far / 5.0), 0, trail.size() - 2)
	return trail[i].lerp(trail[i + 1], clampf(far / 5.0 - i, 0.0, 1.0))


## [coat, its shade, a mark]: a golden one, a black one, a brown and white one, a white one.
const DOGS := [[0xd8a24c, 0xa87430, 0xecc888], [0x2c2a30, 0x18161c, 0x5c5860], [0x8a5228, 0x5c3418, 0xf4f0e8], [0xf0ece4, 0xb8b4ac, 0x3c3834]]
const RUN := [["........cc.", "m.......cmk", "c......cccc", ".cccccccc..", ".cccmmccc..", ".dcccccdd..", ".d.d...d.d.", "d...d.d...d"], ["m.......cc.", "c.......cmk", ".c.....cccc", ".cccccccc..", ".cccmmccc..", ".dcccccdd..", "..dd...dd..", "..dd...dd.."]]
const SNIFF := [["m..........", "c..........", ".cccccc....", ".cccmmccc..", ".dccccccccc", ".dd...dd.cm", ".d.d..d.dck", ".d.d..d.d.."], [".m.........", "c..........", ".cccccc....", ".cccmmccc..", ".dccccccccc", ".dd...dd.cm", ".d.d..d.dck", ".d.d..d.d.."]]
## Coming towards us (his ears, eyes and nose, the tail behind) and going away (the tail wagging nearest us): the owner, 29 Dec, "the dog was
## walking sideways on the right side of the pitch when he should be walking forward". Two steps, the second the first turned over.
const TOWARDS := ["....m..", "...m...", "..ddd..", "..ccc..", "..ccc..", ".dcccd.", "ddcccdd", "dckckcd", "d.cmc.d", "..mkm..", "..ddd..", "..c.d..", "..c...."]
const AWAY := ["..ccc..", "ddcccdd", "d.ccc.d", "..ddd..", "..ccc..", ".ccccc.", ".ccccc.", ".ccmcc.", ".ccmcc.", ".dccmd.", ".d...d.", ".c...d.", ".c....."]
static var _made := {}
static func dog_picture(kind: int, way: int, step: int, facing := "") -> ImageTexture:
	if facing in ["front", "back"]:
		return _dog_ahead(kind, facing == "back", step % 2 == 1)
	var key := kind * 100 + step * 2 + int(way < 0)
	if _made.has(key):
		return _made[key]
	var rows: Array = RUN[step] if step < 2 else SNIFF[step - 2]
	var img := Image.create_empty(13, 10, false, Image.FORMAT_RGBA8)
	var dots := {}
	for y in rows.size():
		for x in String(rows[y]).length():
			var ink: String = rows[y][x]
			if ink != ".":
				dots[Vector2i(x + 1 if way > 0 else 11 - x, y + 1)] = {"c": DOGS[kind][0], "d": DOGS[kind][1], "m": DOGS[kind][2], "k": 0x141014}[ink]
	for p: Vector2i in dots:
		for by in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not dots.has(p + by):
				img.set_pixelv(p + by, Color8(0x18, 0x14, 0x1c))
	for p: Vector2i in dots:
		var c: int = dots[p]
		img.set_pixelv(p, Color8(c >> 16, c >> 8 & 255, c & 255))
	_made[key] = ImageTexture.create_from_image(img)
	return _made[key]


static func _dog_ahead(kind: int, away: bool, over: bool) -> ImageTexture:
	var key := -1 - (kind * 4 + int(away) * 2 + int(over))
	if _made.has(key):
		return _made[key]
	var rows: Array = AWAY if away else TOWARDS
	var img := Image.create_empty(9, 15, false, Image.FORMAT_RGBA8)
	var dots := {}
	for y in rows.size():
		for x in 7:
			var ink: String = rows[y][x]
			if ink != ".":
				dots[Vector2i(7 - x if over else x + 1, y + 1)] = {"c": DOGS[kind][0], "d": DOGS[kind][1], "m": DOGS[kind][2], "k": 0x141014}[ink]
	for p: Vector2i in dots:
		for by in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not dots.has(p + by):
				img.set_pixelv(p + by, Color8(0x18, 0x14, 0x1c))
	for p: Vector2i in dots:
		var c: int = dots[p]
		img.set_pixelv(p, Color8(c >> 16, c >> 8 & 255, c & 255))
	_made[key] = ImageTexture.create_from_image(img)
	return _made[key]
