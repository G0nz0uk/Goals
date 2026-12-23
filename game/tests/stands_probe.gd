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
	Stadiums.non_league = {"TESTHAM ROVERS": "TESTHAM ROVERS", "KIDDERMINSTER HARRI": "KIDDERMINSTER HARRIERS"}
	check(Stadiums.is_village(t) and Stadiums.seats_of(t) >= 600 and Stadiums.seats_of(t) <= 2400, "a small one: %d seats" % Stadiums.seats_of(t))
	check(int(Stadiums.crowd(t, null).capacity) == Stadiums.seats_of(t), "and its crowd")
	var listed := TeamFile.Team.new()
	listed.name = "KIDDERMINSTER HARRI"
	check(Stadiums.listed_seats(listed) == 6444, "a listed ground is found by the whole name")
	var kinds := {}
	for i in 200:
		var v := Stadiums.village("Village %d" % i)
		kinds[v.ground + " " + v.pitch] = true
	check(kinds.size() == 10, "both grounds with all five pitches")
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
