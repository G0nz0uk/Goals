extends SceneTree
## The four seasons round the small grounds and the club house ground (v2_season.gd, V2Stands._club_house): each looks its own, the same
## every time, on the outside only; and which season a match has.
const Stands := preload("res://scripts/match/v2_stands.gd")
const Season := preload("res://scripts/match/v2_season.gd")
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


func made(look: String, wood: String, across: bool) -> Object:
	var s := Stands.new()
	var lawn := Image.create(1640 if across else 1360, 1360 if across else 1640, false, Image.FORMAT_RGBA8)
	lawn.fill(Color8(0x33, 0x99, 0x22))
	s.village(lawn, across, look, "Testham", wood)
	return s


func _init() -> void:
	for m in 12:
		check(Season.of_month(m + 1) == ["winter", "winter", "spring", "spring", "spring", "summer", "summer", "summer", "autumn", "autumn", "autumn", "winter"][m], "month %d is %s" % [m + 1, Season.of_month(m + 1)])
	check(Season.pick("norm", 10, "spring", 0) == "autumn", "a career goes by its date, whatever Options has")
	check(Season.pick("snow", 7, "summer", 1) == "winter", "snow is always winter")
	check(Season.pick("norm", 0, "spring", 2) == "spring", "the one chosen")
	var seen := {}
	for i in 40:
		seen[Season.pick("norm", 0, "random", hash(i))] = true
	check(seen.size() == 4, "by chance, all four %s" % [seen.keys()])
	Season.replay = "autumn"
	check(Season.pick("norm", 0, "spring", 0) == "autumn" and Season.pick("norm", 0, "spring", 0) == "spring", "a replay's own, once")
	for q in [["club", "", false], ["club", "", true], ["little", "", false], ["best", "mixed", false]]:
		var looks := {}
		var inside := {}
		for season in Season.ALL:
			Season.now = season
			var s = made(q[0], q[1], q[2])
			looks[hash(s.d)] = true
			var f: Rect2i = s.field()
			inside[hash(Image.create_from_data(s.w, s.h, false, Image.FORMAT_RGBA8, s.d).get_region(f).get_data())] = true
			check(s.outside_count.cars == 1 and s.vans.size() <= 1, "%s in %s: one car park, one van at most" % [q, season])
			check(season != "winter" or s.vans.all(func(v): return v[0] == "burger"), "%s: no ice cream in winter" % [q])
			if s.fenced:      # every path through the fence has a gate, and no fence across it
				check(not s.gate_at.is_empty(), "%s: a gate" % [q])
				for g in s.gate_at:
					var shut := 0
					for u in range(90, 126):
						for v in range(-6, 7):
							shut += int(s.at(s.spot(g[0], u, g[1] + v).x, s.spot(g[0], u, g[1] + v).y) in [0x7a5a38, 0x4a3420, 0x3c2a1a, 0x9c7a50, 0x5c4228])
					check(shut == 0, "%s: the way in is clear (%d)" % [q, shut])
			if season == "spring":
				check(hash(made(q[0], q[1], q[2]).d) == hash(s.d), "%s: the same every time" % [q])
			if q[0] == "club":
				var seats := 0
				for y in range(0, s.h, 2):
					for x in range(0, s.w, 2):
						seats += int(s.mask[y * s.w + x] != 0)
				check(seats > 2500 and s.houses.is_empty() and s.trail.size() > 60, "the club house ground: seats %d, a path %d, no other building" % [seats, s.trail.size()])
				check(s.rail_at.size() > 60 and s.rail_at.size() == s.rail_faces.size(), "places at the rail (%d)" % s.rail_at.size())
				var on := 0
				for p in s.rail_at:
					on += int(Rect2(0, 0, f.size.x, f.size.y).grow(50).has_point(p))
				check(on == 0, "nobody inside the rail (%d)" % on)
		check(looks.size() == 4 and inside.size() == 1, "%s: four seasons outside (%d), one pitch (%d)" % [q, looks.size(), inside.size()])
	Season.now = "summer"
	var kinds := {}
	for i in 300:
		var g: String = Stadiums.village("Club %d" % i).ground
		kinds[g] = int(kinds.get(g, 0)) + 1
	check(kinds.size() == 3 and kinds.club > 25 and kinds.club < 80, "three kinds of small ground %s" % [kinds])
	print("SEASONS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
