extends SceneTree
## Stands behind the goals, corners, non-league grounds and the ball on worn pitches (19 Dec; v2_stands.gd,
## v2_pitch.gd, Stadiums.parts). No game files needed.
##   godot --headless --path game --script res://tests/stands_probe.gd

const Pitch := preload("res://scripts/match/v2_pitch.gd")
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


## A firm pass along the ground over `pitch` (null: the normal pitch): [how far, how high, degrees turned].
func _roll(play: Array, pitch = null, from := Vector2i(456, 1200), way := Vector2i(0, -1), speed := 14) -> Array:
	var b := OriginalBallMotion.new()
	b.position_fixed = from * 65536
	b.velocity_fixed = way * (speed << 16)
	b.bounce_multiplier = play[0]
	b.friction_shift = play[1]
	var high := 0.0
	for t in 400:
		b.tick()
		if pitch != null:
			pitch.after_tick(b)
		high = maxf(high, b.height_fixed / 65536.0)
	var went := Vector2(b.position_fixed) / 65536.0 - Vector2(from)
	return [went.length(), high, rad_to_deg(absf(went.angle_to(Vector2(way))))]


func _bounce(play: Array) -> float:
	var b := OriginalBallMotion.new()
	b.bounce_multiplier = play[0]
	b.height_fixed = 40 << 16
	var up := false
	var top := 0.0
	for t in 200:
		b.tick()
		up = up or b.vertical_velocity_fixed > 0
		if up:
			top = maxf(top, b.height_fixed / 65536.0)
	return top


## The people on the path: nobody jumps, they come on and go off the picture where the path does, and the next is somebody else.
func walks(made, look: String) -> void:
	var C = made.Country
	var here := Rect2(-Vector2(made.field().position), Vector2(made.w, made.h))
	var seen := {"one": 0, "two": 0, "talk": 0, "bike": 0}
	for stream in 6:
		var who := {"seed": stream * 977 + 5, "start": 0, "bike": stream >= 4}
		var was := {}
		var looks := {}
		var jump := 0.0
		var popped := 0
		var askew := 0
		for upd in range(0, 60000, 2):
			var now: Dictionary = C.now(who, made.trail, made.trail_open, upd)
			if now.is_empty() != was.is_empty():      # just come or gone
				var at: Vector2 = (was if now.is_empty() else now).people[0][0]
				if upd > 0 and here.grow(-2.0).has_point(at):
					popped += 1
			if not now.is_empty():
				looks[now.people[0][3]] = true
				seen["bike" if now.bike else ("two" if now.people.size() == 2 else "one")] += 1
				seen.talk += int(now.people.size() == 2 and now.people[0][2] == 0)
				if now.people[0][2] > 0:      # walking: a dog faces the way his owner goes
					askew += now.dogs.filter(func(q): return q[5] != now.people[q[4]][1]).size()
				if not was.is_empty() and was.people[0][3] == now.people[0][3]:
					for k in now.people.size():
						jump = maxf(jump, now.people[k][0].distance_to(was.people[k][0]) / 2.0)
					for k in now.dogs.size():
						jump = maxf(jump, now.dogs[k][0].distance_to(was.dogs[k][0]) / 2.0)
			was = now
		check(jump < 2.6, "%s: nobody on the path jumps (%.2f px)" % [look, jump])
		check(askew == 0, "%s: the dogs face the way they walk (%d not)" % [look, askew])
		check(popped == 0, "%s: they come and go off the picture (%d not)" % [look, popped])
		if made.trail_open[0] or made.trail_open[1]:
			check(looks.size() > 2, "%s: somebody else each time (%d)" % [look, looks.size()])
	print("  %s: the path, open %s: %s" % [look, made.trail_open, seen])
	if made.trail_open[0] or made.trail_open[1]:
		check(seen.values().all(func(n): return n > 0), "%s: one alone, two together, two talking, a bike %s" % [look, seen])


## A mown pitch's stripes, 64 px light and 64 dark as Wembley's, go on over the lines (29 Dec: they were 16 px out).
func stripes(across: bool, look: String) -> void:
	var made = preload("res://scripts/match/v2_stands.gd").new()
	var lawn := Image.create(1600 if across else 1360, 1312 if across else 1616, false, Image.FORMAT_RGBA8)
	for i in range(0, 1616, 64):
		lawn.fill_rect(Rect2i(i, 0, 64, 1616) if across else Rect2i(0, i, 1616, 64), Color8(0x33, 0x99, 0x22) if i / 64 % 2 else Color8(0x22, 0x77, 0x22))
	made.village(lawn, across, look, "Testham")
	var out := 0
	var grass := 0
	var f: Rect2i = made.field()
	for i in range(200, 800, 3):      # beside the pitch, 8 px in and 20 px out; the players' paved way isn't grass
		var inside: int = made.at(f.position.x + i, f.position.y + 8) if across else made.at(f.position.x + 8, f.position.y + i)
		var beyond: int = made.at(f.position.x + i, f.position.y - 20) if across else made.at(f.position.x - 20, f.position.y + i)
		if beyond in [0x339922, 0x227722]:
			grass += 1
			out += int(inside != beyond)
	# But not past the rail (the owner, 31 Dec): no line of the rough grass is lighter than another.
	var tones := {}
	for i in 256:
		tones[made.grass(f.position.x + i, f.position.y - 100) if across else made.grass(f.position.x - 100, f.position.y + i)] = true
	check(tones.size() == 1 and made.grass(f.position.x + 70, f.position.y - 30) != made.grass(f.position.x + 134, f.position.y - 30) if across else tones.size() == 1, "%s: no stripes past the rail (%d greens)" % [look, tones.size()])
	check(grass > 170 and out == 0, "%s: the stripes line up over the line (%d of %d places not)" % [look, out, grass])


func _init() -> void:
	# Corners: most big grounds have them all, fewer of the smaller ones, a tiny one none; always the same.
	var shares := []
	for seats in [60000, 25000, 14000, 8000, 3000]:
		var all := 0
		var none := 0
		for i in 400:
			var c := Stadiums.corners("Club %d" % i, seats)
			all += int(c.size() == 4)
			none += int(c.is_empty())
			check(c == Stadiums.corners("CLUB %d" % i, seats), "the same corners every time")
		shares.append(all / 4)
		if seats == 60000:
			check(all > 340 and all < 400, "most big grounds have their corners, not all (%d in 400)" % all)
		if seats == 3000:
			check(none == 400, "a tiny ground has none")
	print("  grounds with all four corners, by size: %s in 100" % [shares])
	check(shares[0] > shares[1] and shares[1] > shares[2] and shares[2] > shares[3], "fewer the smaller")

	# Their shape: the curve at most big grounds, straight across at some, more of the smaller ones; always the same.
	var Made = load("res://scripts/match/v2_stands.gd")
	var shapes := {true: {}, false: {}}
	for big in [true, false]:
		for i in 400:
			var kind: String = Made.corner_style("Club %d" % i, big)
			check(kind == Made.corner_style("CLUB %d" % i, big), "the same shape every time")
			shapes[big][kind] = int(shapes[big].get(kind, 0)) + 1
		check(shapes[big].size() == 3, "all three shapes are used %s" % [shapes[big]])
	print("  corner shapes in 400: big %s, smaller %s" % [shapes[true], shapes[false]])
	for club in Stadiums.CURVED:
		check(Stadiums.corners(club, 61276).size() == 4 and Made.corner_style(club, true) == "round", "%s: four curved corners" % club)
	for club in Stadiums.STRAIGHT:
		check(Stadiums.corners(club, 40000).size() == 4 and Made.corner_style(club, true) == "angled", "%s: four straight corners" % club)
	check(shapes[true].angled < 90 and shapes[false].angled > shapes[true].angled, "most big grounds have the curve")
	# Rows round them: there and back again, and as on the straight before the bend.
	var Crowd = load("res://scripts/match/v2_crowd.gd")
	var bent := Vector3(300, 900, 267)
	for angled in [false, true]:
		for along in [100.0, 180.0, 250.0, 299.0, 300.0, 600.0, 950.0, 1000.0]:
			for row in [60.0, 100.0, 140.0]:
				var y: float = Crowd.bend(bent, angled, row, along)
				if absf(y - bent.z) >= Crowd.past(bent, along):   # this stand's side of the corner
					check(absf(Crowd.flat(bent, angled, y, along) - row) < 0.05, "a row at %d, %d bends and back (%s)" % [along, row, angled])
				if along >= 300 and along <= 900:
					check(y == row, "straight before the bend")

	# The career: corner jobs fill the open ones in turn, then build one up; a job under way isn't there yet.
	var bare := ""
	var full := ""
	for i in 400:
		var c := Stadiums.corners("Club %d" % i, 14000)
		if c.is_empty(): bare = "Club %d" % i
		if c.size() == 4: full = "Club %d" % i
	var p := Stadiums.parts(bare, 14000, ["corner", "stand"], "corner")
	check(p.corners.keys() == [Stadiums.Part.NW] and p.fresh.has(Stadiums.Part.N) and p.work.keys() == [Stadiums.Part.NE], "a corner built, a stand built, the next corner on the way %s" % p)
	check(Stadiums.parts(bare, 14000, ["corner", "corner", "corner", "corner"]).corners.size() == 4, "four jobs fill all four")
	p = Stadiums.parts(full, 14000, ["corner"])
	check(p.corners.size() == 4 and p.fresh.size() == 1, "a full ground's corner is built up")
	var pic := StadiumPicture.new()
	pic.setup(bare, 14000, 1, Color.RED, ["corner"], "corner", 14000)
	check(pic.deep[StadiumPicture.NW] > 0 and pic.deep[StadiumPicture.NE] > 0 and pic.deep[StadiumPicture.SE] == 0 and pic.deep[StadiumPicture.N] > 0, "the career's picture shows the same")
	check(pic.draw().get_width() > 300, "and draws")

	# The non-league grounds.
	var t := TeamFile.Team.new()
	t.name = "TESTHAM ROVERS"
	check(not Stadiums.is_village(t), "only a career's non-league clubs")
	Stadiums.non_league = {"TESTHAM ROVERS": "TESTHAM ROVERS", "KIDDERMINGTON MARRI": "KIDDERMINGTON MARRIANS"}
	check(Stadiums.is_village(t) and Stadiums.seats_of(t) >= 600 and Stadiums.seats_of(t) <= 2400, "a small one: %d seats" % Stadiums.seats_of(t))
	check(int(Stadiums.crowd(t, null).capacity) == Stadiums.seats_of(t), "and its crowd")
	var listed := TeamFile.Team.new()
	listed.name = "KIDDERMINGTON MARRI"
	check(Stadiums.listed_seats(listed) == 6444, "a listed ground is found by the whole name")
	var kinds := {}
	for i in 200:
		var v := Stadiums.village("Village %d" % i)
		kinds[v.ground + " " + v.pitch] = true
	check(kinds.size() == 11, "both grounds with all five pitches, and the club house one on grass")
	# About a third are at the edge of a wood (28 Dec), all four kinds; the same every time.
	var woods := {}
	for i in 600:
		var kind := Stadiums.wood("Village %d" % i)
		woods[kind] = int(woods.get(kind, 0)) + 1
		check(kind == Stadiums.wood("VILLAGE %d" % i), "the same wood every time")
	check(woods.size() == 5 and woods[""] > 340 and woods[""] < 460, "about one in three by a wood %s" % [woods])
	Stadiums.non_league = {}
	var parked := {}
	for i in 2000:
		var k: String = preload("res://scripts/match/v2_stands.gd").vehicle(preload("res://scripts/match/v2_pitch.gd").hsh(i, 3))
		parked[k] = int(parked.get(k, 0)) + 1
	check(parked.size() == 7 and parked.van + parked.minibus < 300, "cars of five kinds, the odd van and minibus %s" % [parked])
	# Seats all round both grounds, and some broken or gone only at the little one.
	for across in [false, true]:
		for look in ["best", "little"]:
			var made = preload("res://scripts/match/v2_stands.gd").new()
			var size := Vector2i(1600, 1312) if across else Vector2i(1360, 1616)
			var lawn := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
			lawn.fill(Color8(0x33, 0x99, 0x22))
			made.village(lawn, across, look, "Testham")
			check(made.outside_count.values().all(func(n): return n > 0), "%s: cars, a building, trees and bushes outside %s" % [look, made.outside_count])
			check(made.trail.size() > 60 and made.wood_at.size() == made.wood_trees.size(), "%s: a path for the dog walkers (%d places)" % [look, made.trail.size()])
			var trod := 0
			for g in made.gate_at:
				var hidden := 0
				for far in range(3, 28):      # the gate shut, or folded back, its boards lighter than anything growing
					var on: Vector2i = made.spot(g[0], 128, g[1] + g[2] * (made.GATE + far)) if g[2] != 0 else made.spot(g[0], 118, g[1] + far - 15)
					hidden += int(on.x >= 0 and on.y >= 0 and on.x < made.w and on.y < made.h and made.at(on.x, on.y) not in [0xa07848, 0xa87e4c, 0x34241a, 0xf0f4f8])
				check(hidden == 0, "%s: nothing grows over the gate (%d px)" % [look, hidden])
			for q in made.peep_at:      # the hole in the fence: somebody in it, no boards in front of him, away from the gate
				var boards := 0
				for u in range(104, 128):
					for v in range(-6, 7):
						var on: Vector2i = made.spot(q[0], u, q[1] + v)
						boards += int(made.at(on.x, on.y) in [0x7a5a38, 0x4a3420, 0x3c2a1a, 0x9c7a50, 0x5c4228])
				check(boards == 0 and made.gate_at.all(func(g): return g[0] != q[0] or absi(g[1] - q[1]) > 60), "%s: the hole in the fence is open (%d)" % [look, boards])
				check((q[2] + Vector2(made.field().position)).distance_to(Vector2(made.spot(q[0], 117, q[1]))) < 14.0, "%s: he stands in it" % [look])
			if made.bench_at.has_area():
				var seat := Rect2(made.bench_at)
				var on_path: int = Array(made.trail).filter(func(p): return seat.grow(5.0).has_point(p + Vector2(made.field().position))).size()
				check(on_path == 0, "%s: the bench stands clear of the path (%d places on it)" % [look, on_path])
			for q in made.trail:
				for i in made.wood_at.size():
					trod += int(q.distance_to(made.wood_at[i]) < 10.0)
			check(trod == 0, "%s: no trunk on it (%d)" % [look, trod])
			check(made.bushes > 40, "%s: bushes in the meadow (%d)" % [look, made.bushes])
			walks(made, look)
			stripes(across, look)
			check(made.outside_count.cars == 1 and made.lanes.size() <= 1 and made.vans.size() <= 1, "one car park, one van at most (%s, %d, %d)" % [made.outside_count, made.lanes.size(), made.vans.size()])
			# The burger or ice cream van and toilets, in bays of their own, with their bins (28 Dec).
			var was: int = made.place
			var spread := {}
			var sound := true
			for i in 400:
				made.place = i * 37
				made.services = {}
				var standing := []
				var bays: Array = made._services(standing, i % 4, 300, 300 + 26 * (5 + i % 4) + 8, [103, 188])
				var here := {}
				for bay in bays:
					here[bay] = true
					sound = sound and bay.y >= 304 and bay.y + 26 < 300 + 26 * (5 + i % 4) + 8
				sound = sound and here.size() == bays.size() and standing.size() == bays.size() and int(made.services.get("bins", 0)) == bays.size() / 2
				for what in made.services:
					spread[what] = int(spread.get(what, 0)) + int(made.services[what])
				spread["none"] = int(spread.get("none", 0)) + int(bays.is_empty())
			made.place = was
			check(sound, "vans and toilets each in bays of their own, with bins")
			check(spread.size() == 5 and spread.burger > spread["ice cream"] and spread.none > 15, "at most car parks, not all %s" % [spread])
			var seats := [0, 0, 0, 0]
			var dead := 0
			for side in 4:
				for v in range(0, made.along(side), 3):
					for u in range(60, 110):
						var at: Vector2i = made.spot(side, u, v)
						var who: int = made.mask[at.y * made.w + at.x]
						seats[side] += int(who == (2 if made.is_long(side) else 1))
						dead += int(who == 3)
			var all: int = seats[0] + seats[1] + seats[2] + seats[3]
			check(seats.min() > 1500, "%s: seats on all four sides %s" % [look, seats])
			check(dead == 0 if look == "best" else dead > all / 50 and dead < all / 5, "%s: %d of %d broken or gone" % [look, dead, all])

	# By a wood: hundreds of trees of many kinds, sizes and colours, none over the seats or the pitch.
	for across in [false, true]:
		for look in ["best", "little"]:
			for kind: String in Stadiums.WOODS:
				if (kind in ["broad", "autumn"]) != across:
					continue
				var two := []
				for again in 2:
					var made = preload("res://scripts/match/v2_stands.gd").new()
					var size := Vector2i(1600, 1312) if across else Vector2i(1360, 1616)
					var lawn := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
					lawn.fill(Color8(0x33, 0x99, 0x22))
					var clock := Time.get_ticks_msec()
					made.village(lawn, across, look, "Testham", kind)
					two.append(hash(made.d))
					if again == 0:
						var kinds_here := {}
						var sizes := {}
						for q in made.wood_trees:
							kinds_here[q[0]] = true
							sizes[q[1]] = true
						print("  %s, %s: %d trees, %d kinds, %d ms" % [look, kind, made.wood_trees.size(), kinds_here.size(), Time.get_ticks_msec() - clock])
						# The fans' way home: from the ring path to the edge of the picture with no tree's trunk on it.
						check(made.way_at.size() >= 2, "a way out through the wood (%d places)" % made.way_at.size())
						check(made.lanes.size() <= 1 and made.vans.size() <= 1, "%s, %s: one car park, one van at most (%d, %d)" % [look, kind, made.lanes.size(), made.vans.size()])
						check(Rect2i(0, 0, made.w, made.h).encloses(made.ruin), "the old house is in the picture")
						check(made.houses.size() <= 2 and made.outside_count.building == made.houses.size() and (made.houses.size() < 2 or made.houses[0] != made.houses[1]), "%s, %s: a building or two, not alike %s" % [look, kind, made.houses])
						check(made.wood_at.size() == made.wood_trees.size(), "%s, %s: as many trees as places" % [look, kind])
						var stuck := 0
						for q: Vector2 in made.exit_at:      # tarmac all the way
							var c: int = made.at(int(q.x), int(q.y))
							stuck += int(maxi(maxi(absi((c >> 16 & 255) - (c >> 8 & 255)), absi((c >> 8 & 255) - (c & 255))), absi((c >> 16 & 255) - (c & 255))) > 30)
						check(stuck == 0 and (made.lanes.is_empty() or made.exit_at.size() > 4), "%s, %s: the cars can get out (%d of %d places shut)" % [look, kind, stuck, made.exit_at.size()])
						var blocked := 0
						for spot_at in made.way_at:
							for trunk in made.wood_at:
								blocked += int(spot_at.distance_to(trunk) < 14.0)
						check(blocked == 0, "%s, %s: nothing in the way (%d)" % [look, kind, blocked])
						check(made.wood_trees.size() > 400 and kinds_here.size() >= 6 and sizes.size() == 5, "a real wood")
						var plain = preload("res://scripts/match/v2_stands.gd").new()
						lawn = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
						lawn.fill(Color8(0x33, 0x99, 0x22))
						plain.village(lawn, across, look, "Testham")
						var over := 0
						var f: Rect2i = made.field().grow(60)
						for y in range(0, made.h, 3):
							for x in range(0, made.w, 3):
								if (made.mask[y * made.w + x] != 0 or f.has_point(Vector2i(x, y))) and made.at(x, y) != plain.at(x, y):
									over += 1
						check(over == 0 and made.mask == plain.mask, "%s, %s: no tree over a seat or the pitch (%d)" % [look, kind, over])
				check(two[0] == two[1], "the same picture every time")

	# Somebody to spot: now and then, not every match; and his seat was a fan's.
	var Hidden := preload("res://scripts/match/v2_hidden.gd")
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var none := 0
	var seen := {}
	var twice := 0
	for i in 1000:
		var who := Hidden.pick(dice)
		none += int(who.is_empty())
		var once := {}
		for q in who:
			seen[q[0]] = int(seen.get(q[0], 0)) + 1
			once[q[0]] = true
		twice += int(once.size() != who.size())
	print("  somebody to spot: nobody in %d matches of 1000, each %s" % [none, seen])
	check(none > 100 and none < 400 and seen.size() == 5, "somebody in most matches, never the same")
	check(twice == 0, "never two of the same one in a match (the owner, 28 Dec)")
	var Seats := preload("res://scripts/match/v2_crowd.gd")
	for view in 4:
		var terrace := Image.create(120, 120, false, Image.FORMAT_RGBA8)
		terrace.fill(Color8(40, 40, 60))
		var row: Dictionary = Seats.band(terrace, PackedInt32Array(range(14400)), view, [Color.RED, Color.WHITE], [Color.BLUE, Color.WHITE], Color.GRAY, 0.9, 5)
		var spot := Seats.hide(row, 0, 1234)
		var sat_down := 0
		var now_there: Image = (row.material.get_shader_parameter("fans_a") as ImageTexture).get_image()
		for y in now_there.get_height():
			for x in now_there.get_width():
				sat_down += int(now_there.get_pixel(x, y).a8 & 3 == 3)
		check(sat_down == 1 and Rect2(0, 0, 120, 120).has_point(spot), "one of him, in the stand (%d at %s)" % [sat_down, spot])
		row.viewport.free()

	# Falling leaves: a few in a green wood, many more in autumn, the same ones for the same moment.
	var Forest := preload("res://scripts/match/v2_forest.gd")
	var falling := {}
	for kind in ["mixed", "autumn"]:
		var trees := []
		var at := PackedVector2Array()
		for q in Forest.plant(kind, 1600, 90, 230, 5):
			trees.append([q[2], q[3], q[4]])
			at.append(Vector2(q[0], -q[1]))
		var all := 0
		Forest.Season.now = "autumn" if kind == "autumn" else "summer"
		for now in range(0, 20000, 100):
			all += Forest.leaves(kind, trees, at, now, Rect2(0, -300, 1600, 400), Rect2(0, 0, 1600, 900)).size()
		falling[kind] = all / 200.0
		check(Forest.leaves(kind, trees, at, 777, Rect2(0, -300, 1600, 400)) == Forest.leaves(kind, trees, at, 777, Rect2(0, -300, 1600, 400)), "the same leaves at the same moment")
	print("  leaves at once along one side: %s" % [falling])
	# Birds: a few about, landing, sitting and leaving, never jumping from place to place.
	var trees := []
	var at := PackedVector2Array()
	for side in [0, 1700]:
		for q in Forest.plant("mixed", 1300, 90, 230, side):
			trees.append([q[2], q[3], q[4]])
			at.append(Vector2(-q[1] if side == 0 else 912 + q[1], q[0]))
	var everywhere := Rect2(-3000, -3000, 7000, 7000)
	var lawn_at := Rect2(0, 0, 912, 1392)
	var sat := 0
	var flew := 0
	var last := []
	var jumps := 0
	for now in 3000:
		var here := Forest.birds(trees, at, now, everywhere, lawn_at)
		for b in here:
			sat += int(b[1] == 0.0 and b[4] == 2)
			flew += int(b[1] > 0.0)
		if here.size() == last.size():
			for i in here.size():
				jumps += int(here[i][0].distance_to(last[i][0]) > 9.0)
		last = here
	print("  birds at once all round: %.1f sitting, %.1f flying" % [sat / 3000.0, flew / 3000.0])
	check(sat > 3000 and flew > 3000 and sat + flew < 3000 * 14, "the odd bird sits in a tree, the odd one flies")
	check(jumps < 10, "and they move smoothly (%d)" % jumps)
	Forest.Season.now = "summer"
	check(falling.mixed > 3 and falling.autumn > falling.mixed * 2.5, "the odd leaf, many in autumn")

	# The ball. The same firm pass on each surface.
	var normal := _roll([45, 2])
	var rain := _roll(Pitch.WET)
	var hard := _roll(Pitch.HARD)
	var soft := _roll(Pitch.SOFT)
	print("  a pass rolls: normal %.0f px, rain %.0f, hard earth %.0f, wet mud %.0f; bounces from 40 px: %.1f, %.1f, %.1f, %.1f" % [normal[0], rain[0], hard[0], soft[0],
		_bounce([45, 2]), _bounce(Pitch.WET), _bounce(Pitch.HARD), _bounce(Pitch.SOFT)])
	check(rain[0] > normal[0] * 1.3 and hard[0] > normal[0] * 1.3 and soft[0] < normal[0] * 0.7, "rain and hard earth quick, wet mud slow")
	check(_bounce(Pitch.WET) < _bounce([45, 2]) and _bounce(Pitch.HARD) > _bounce([45, 2]) and _bounce(Pitch.SOFT) < _bounce(Pitch.WET), "and their bounces")
	# Through the middle of a muddy pitch, dry and wet, the same both times and with the ends changed.
	var runs := {}
	for wet in [false, true]:
		for again in 2:
			var w = Pitch.new()
			w.setup_worn("muddy", "Testham", wet, Pitch.WET if wet else [45, 2], false)
			var r := _roll(w.base, w, Vector2i(456, 760))
			check(not runs.has(wet) or runs[wet] == r, "the same every time")
			runs[wet] = r
	print("  over the middle of the muddy pitch: dry %.0f px, wet %.0f" % [runs[false][0], runs[true][0]])
	check(runs[false][0] > normal[0] and runs[true][0] < normal[0], "hard when dry, slow when wet")
	var turned = Pitch.new()
	turned.setup_worn("muddy", "Testham", false, [45, 2], false)
	turned.swapped = true
	var b := OriginalBallMotion.new()
	b.position_fixed = Vector2i(456 << 16, (1391 - 30) << 16)
	turned.after_tick(b)
	check(b.friction_shift == Pitch.HARD[1], "the patches stay put when the sides change ends")
	# The bare share of each pitch, and a bump.
	for look in ["grass", "dry", "bare", "muddy", "busy"]:
		var n := 0
		for y in range(0, 1392, 12):
			for x in range(0, 912, 12):
				n += int(Pitch.earth(Vector2(x, y), look))
		print("  %s: %.0f%% bare" % [look, n * 100.0 / (116 * 76)])
		check(n > 10 and n < 116 * 76 / 2, "%s: some bare, mostly grass" % look)
	var ball_turns := []
	for i in 40:
		var w = Pitch.new()
		w.setup_worn("", "Ground %d" % i, false, [45, 2])
		check(w.spots.size() == 9 and w.spots.all(func(s): return s[1] < 19.0), "a few small spots")
		var s: Array = w.spots[0]
		ball_turns.append(_roll([45, 2], w, Vector2i(Vector2(s[0]) + Vector2(0, 45)), Vector2i(0, -1), 10))
	var plain: float = _roll([45, 2], null, Vector2i(456, 1200), Vector2i(0, -1), 10)[0]
	var far: float = ball_turns.reduce(func(m, r): return m + r[0], 0.0) / 40.0
	var high: float = ball_turns.reduce(func(m, r): return maxf(m, r[1]), 0.0)
	print("  over a bumpy spot: %.0f px (%.0f on smooth grass), hops %.1f px, turns %.1f degrees at most" % [far, plain, high, ball_turns.reduce(func(m, r): return maxf(m, r[2]), 0.0)])
	check(absf(far / plain - 1.0) < 0.25, "a bump hardly changes how far a pass goes")
	check(high > 0.3 and high < 4.0 and ball_turns.all(func(r): return r[2] < 5.0), "a small hop and a small turn")
	print("STANDS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
