extends SceneTree
## Grounds (18 Dec): adverts and their languages, the stand's shadow by size, a small ground's bumps,
## the career's new seats. No game files needed except for the career part (skipped without a pack).
##   godot --headless --path game --script res://tests/grounds_probe.gd

const Adverts := preload("res://scripts/match/v2_adverts.gd")
const Led := preload("res://scripts/match/v2_led_boards.gd")
const Weather := preload("res://scripts/match/v2_weather.gd")
const Wear := preload("res://scripts/match/v2_pitch.gd")
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


func _init() -> void:
	Settings.PATH = "user://grounds_test_settings.cfg"   # never the player's own
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))   # left by a run that was stopped
	Settings.reread()
	Settings.set_value("match", "best_eleven", true)
	check(Adverts.language("c26_w_spain_1.tms:Catalonia Blue") == "es" and Adverts.language("c26_w_italy_1.tms:Parania") == "it"
		and Adverts.language("c26_first_division.tms:North London Red") == "en" and Adverts.language("c26_w_european_nations_1of2.tms:France") == "fr"
		and Adverts.language("Spain") == "es", "the home ground's language")
	check(Adverts.language("Norway") == "no" and Adverts.language("Greece") == "el" and Adverts.language("Czechia") == "cs" and Adverts.language("Croatia") == "hr", "and the new ones'")
	var english := Led.ADS.map(func(a): return a.name) + Adverts.TOWN.map(func(a): return a.name)
	for lang in ["en"] + Adverts.MORE.keys():
		if lang != "en":
			check(Adverts.WELCOME.has(lang) and Adverts.local(lang).size() >= 13 and Adverts.local(lang).all(func(a): return not a.name in english), "%s: %d adverts of its own" % [lang, Adverts.local(lang).size()])
		var led = Led.new(lang)
		var turns := {}
		var round := 0
		for show in led._order:
			round += int(show.size() == 1)
			for a in show:
				if a is int:
					turns[a] = int(turns.get(a, 0)) + 1
		check(range(led.ads.size()).filter(func(i): return turns.has(i)).size() >= led.ads.size() - 1 and round >= 1, "%s: the adverts all have a turn and one goes all the way round" % lang)
		check(led._order.all(func(show): return show.size() != 2 or str(show[0]) != str(show[1])), "%s: no advert beside itself" % lang)
		for ad in led.ads + Adverts.TOWN:
			var text := String(ad.name) + String(ad.line)
			check(Led.clean(text) == text, "the boards' fonts have every letter of %s" % text)
			check(Color.hex(int(ad.bg[0]) << 8 | 0xff).get_luminance() > 0.04, "%s isn't on black" % ad.name)
	# A goal's net isn't taken for a board (it was on snow): a side's board and a goal below it.
	var pic := Image.create(1360, 200, false, Image.FORMAT_RGB8)
	pic.fill_rect(Rect2i(208, 34, 944, 14), Color8(0xcc, 0xcc, 0xee))
	pic.fill_rect(Rect2i(631, 66, 97, 13), Color8(0xcc, 0xcc, 0xee))
	var looked = Led.new("en")
	looked.find(pic)
	check(looked.boards.size() == 1 and looked.boards[0].rect == Rect2i(208, 34, 944, 14), "the net is no advertising board")
	# A snowy day's crowd (18 Dec): coats on everyone, hats on many; other days as they were.
	var Crowd := preload("res://scripts/match/v2_crowd.gd")
	var stand := Image.create(300, 200, false, Image.FORMAT_RGBA8)
	stand.fill(Color8(60, 20, 20))
	var all_of_it := PackedInt32Array(range(300 * 200))
	var counts := {}
	var plain_day := PackedByteArray()
	for cold in [false, true, false]:
		Crowd.winter = cold
		var made: Dictionary = Crowd.band(stand, all_of_it, Crowd.View.FRONT, [Color.RED, Color.WHITE], [Color.BLUE, Color.WHITE], Color.GRAY, 1.0, 5)
		var mat: ShaderMaterial = made.material
		check(bool(mat.get_shader_parameter("winter")) == cold, "the shader is told of the snow (%s)" % cold)
		var fans: Image = (mat.get_shader_parameter("fans_a") as Texture2D).get_image()
		var n := [0, 0, 0, 0]      # fans, bobble hats, caps, in a coat's or the club's colour
		for y in fans.get_height():
			for x in fans.get_width():
				var p := fans.get_pixel(x, y)
				if p.a8 & 3 != 2:
					continue
				n[0] += 1
				n[1] += 1 if p.a8 & 32 else 0
				n[2] += 1 if p.a8 & 128 else 0
				n[3] += 1 if Color(p, 1.0) in Crowd.COATS + [Color.RED, Color.WHITE] else 0
		counts[cold] = n
		if not cold:
			check(plain_day.is_empty() or plain_day == fans.get_data(), "a dry day's crowd isn't changed by a snowy one")
			plain_day = fans.get_data()
	check(counts[true][0] > 300 and counts[true][0] == counts[false][0], "as many fans in the snow %s" % [counts])
	check(counts[true][3] == counts[true][0] and counts[true][2] == 0, "all in coats, no caps")
	check(absf(counts[true][1] / float(counts[true][0]) - 0.45) < 0.08 and counts[false][1] < counts[true][1] / 2, "nearly half in bobble hats")
	# The fans' faces by country (v2_crowd_faces.gd).
	var Faces := preload("res://scripts/match/v2_crowd_faces.gd")
	for pair in [["c26_first_division.tms:North London Red", "west"], ["c26_w_spain_1.tms:Catalonia Blue", "west"], ["c26_w_italy_1.tms:Parania", "south"], ["c26_w_poland.tms:Radon", "europe"],
			["c26_w_african_nations_1of2.tms:Ghana", "africa"], ["c26_w_african_nations_1of2.tms:Egypt", "africa"], ["c26_w_south_american_nations.tms:Brazil", "south_america"],
			["c26_w_north_american_nations.tms:Jamaica", "caribbean"], ["c26_w_european_nations_1of2.tms:Norway", "europe"], ["c26_w_european_nations_1of2.tms:France", "west"], ["c26_w_asian_nations.tms:Japan", "east_asia"]]:
		check(Faces.of(pair[0]) == pair[1], "faces at %s: %s" % [pair[0], Faces.of(pair[0])])
	var seen := {}
	for mix in Faces.MIXES:
		check(Faces.MIXES[mix].reduce(func(a, b): return a + b) == 100, "%s adds up" % mix)
		seen[mix] = [0, 0, 0, 0, 0, 0]
		for n in 4000:
			seen[mix][Faces.pick(mix, hash(n) & 0x7fffffff).x] += 1
	check(seen.africa[0] + seen.africa[1] + seen.africa[2] + seen.africa[3] == 0, "in Africa every fan is black")
	check(seen.europe[0] + seen.europe[1] > 3600 and seen.west[3] + seen.west[4] + seen.west[5] > 400, "Europe mostly white, the west more mixed")
	check(seen.south_america[0] + seen.south_america[1] > 1200 and seen.south_america[4] + seen.south_america[5] > 800, "South America a mixture")
	# The shadow: shorter the smaller the ground, for any name.
	for seed in [3, 77, 1234, 99991]:
		var reach := []
		for level in 4:
			var w = Weather.new()
			w.ground_look(seed)
			w.ground_size(level, 2 if level == 0 else 1, seed)
			w.shadow = true
			for across in [false, true]:
				for gap in [false, true]:
					w.gap_end = gap
					var grass := Vector2(1440, 980) if across else Vector2(980, 1440)
					w.clip = PackedVector2Array([Vector2(-60, -80), Vector2(grass.x, -80), grass, Vector2(-60, grass.y)])
					var polys: Array = w.shadow_polygons(across)
					check(polys.size() == w.SOFT + 1, "one solid shadow with a soft edge, no steps")
					check(polys.all(func(q): return Array(q[0]).all(func(v): return v.x >= -60.1 and v.y >= -80.1 and v.x <= grass.x + 0.1 and v.y <= grass.y + 0.1)), "kept to the grass")
					# And over the fans of the stand that casts it (owner, 22 Dec: "the pitch has a shadow but not the crowd").
					w.seats = PackedVector2Array([Vector2(-150, -170), Vector2(grass.x + 90, -170), grass + Vector2(90, 90), Vector2(-150, grass.y + 90)])
					var fans: Array = w.crowd_polygons(across)
					var by_stand := Vector2(700, grass.y + 40) if across else Vector2(-100, 700)
					var opposite := Vector2(700, -120) if across else Vector2(grass.x + 40, 700)
					check(fans.any(func(q): return Geometry2D.is_point_in_polygon(by_stand, q[0])) and not fans.any(func(q): return Geometry2D.is_point_in_polygon(opposite, q[0])), "the shaded side's fans are in it, the other side's aren't")
					check(not fans.any(func(q): return Geometry2D.is_point_in_polygon(grass / 2.0, q[0]) or Geometry2D.is_point_in_polygon(Vector2(20, grass.y - 200), q[0])), "and the grass isn't shaded twice")
			reach.append(w.shadow_reach)
		check(reach[0] > reach[1] and reach[1] > reach[2] and reach[2] > reach[3], "smaller grounds cast shorter shadows (%s)" % [reach])
	# League clubs have proper pitches, however small the ground (owner, 19 Dec: "no league two should have bumpy pitches ... they
	# are not non league ... Gloucester Red did").
	for club in ["Gloucester Red", "Lancashire Red", "North London Amber", "Sussex Red", "Manchester Lions", "Harronese Town"]:
		OriginalAssets.select_teams("c26_fourth_division.tms:" + club, "c26_first_division.tms:North London Red")
		var t := OriginalAssets.side_team(0)
		if t != null and String(t.name).to_upper().begins_with(club.get_slice(" ", 0).to_upper()):
			check(not Stadiums.is_village(t), "%s isn't a non-league ground" % club)
			print("  league two: ", t.name)
	check(not ("small_ground_bumps" in FileAccess.get_file_as_string("res://scripts/data/settings.gd")), "no option for bumps at league grounds")
	# Bumps: the same ball over the same ground twice goes the same way, hops, and turns only a little.
	var ends := []
	for run in 2:
		var pitch = Wear.new()
		pitch.setup_worn("", "Testham", false, [45, 2])
		check(pitch.mud.count(0) == pitch.mud.size(), "no mud with the bumps")
		var hops := 0
		var most := 0.0
		for lane in 12:
			var ball := OriginalBallMotion.new()
			ball.position_fixed = Vector2i((100 + lane * 60) << 16, 1300 << 16)
			ball.velocity_fixed = Vector2i(0, -(4 << 16))
			for t in 300:
				ball.position_fixed += ball.velocity_fixed
				ball.vertical_velocity_fixed = 0
				pitch.after_tick(ball)
				hops += int(ball.vertical_velocity_fixed > 0)
			most = maxf(most, absf(rad_to_deg(Vector2(ball.velocity_fixed).angle_to(Vector2.UP))))
			ends.append(ball.position_fixed)
		if run == 0:
			print("  bumps: %d hops in 12 long passes, turned %.1f degrees at most" % [hops, most])
		check(hops >= 1 and hops < 12 * 20, "the odd bump: %d hops in 12 long passes" % hops)
		check(most < 15.0, "a pass isn't turned far (%.1f degrees at most)" % most)
	check(ends.slice(0, 12) == ends.slice(12), "the same every time")
	_sizes()
	_career()
	print("GROUNDS: %d checks, %d failures" % [checks, failures])
	DirAccess.remove_absolute(Settings.PATH)
	quit(1 if failures else 0)


## The smallest grounds (18 Dec): the listed ones under 6,000 seats, until a career builds them up.
func _sizes() -> void:
	for name in ["Lancashire Red", "Sussex Red", "Lancashire Coast", "Manchester Lions"]:
		var t := TeamFile.Team.new()
		t.name = name
		check(Stadiums.ground_level(t, Stadiums.capacity(name)) == 3, "%s: a tiny ground (%d seats)" % [name, Stadiums.capacity(name)])
		check(Stadiums.ground_level(t, 12000) == 1, "%s: a middling one once built up to 12,000" % name)


func _career() -> void:
	var pids := C26Pack.installed().keys()
	if pids.is_empty():
		print("  (no 2026/27 pack installed: the career part skipped)")
		return
	pids.sort()
	var pack := C26Pack.load_pack(pids[0])
	var squads := C26Squads.load_squads(pids[0])
	var c := C26Career.start(pack, "", 7, squads)
	var div: Dictionary = c.season.s.divisions.filter(func(d): return int(d.get("tier", 1)) <= 4)[-1]
	c = C26Career.start(pack, div.teams[0], 7, squads)
	var before := C26Stadium.capacity(c)
	check(before > 1000 and C26Stadium.gate(c) == 0, "a small club's ground: %d seats, no extra money yet" % before)
	c.budget = 0
	check(not C26Stadium.build(c, "stand"), "no building without the money")
	c.budget = 50000000
	check(C26Stadium.wait(c) == int(C26Stadium.pace(c)[1]), "no building before the board are ready")
	var small := C26Stadium.plans(c).map(func(p): return p.id)
	check(small.filter(func(id): return id.begins_with("side_")).size() == 4 and not "stand" in small, "a ground of one level goes a side at a time (%s)" % [small])
	c.stadium["ordered"] = -int(C26Stadium.pace(c)[2])
	var plan: Dictionary = C26Stadium.plans(c).filter(func(p): return p.id == "side_n")[0]
	check(int(plan.earns) > 0 and C26Stadium.build(c, "side_n") and c.budget == 50000000 - int(plan.cost) and C26Stadium.capacity(c) == before, "a new stand is paid for and not open yet")
	check(not C26Stadium.build(c, "side_s"), "one job at a time")
	c = C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	C26Stadium.new_season(c)
	check(C26Stadium.capacity(c) == before + int(plan.seats), "open next season, after saving and loading (%d seats)" % C26Stadium.capacity(c))
	check(C26Stadium.wait(c) == int(C26Stadium.pace(c)[2]) and not C26Stadium.build(c, "side_s"), "and then not at once")
	check(C26Stadium.plans(c).all(func(p): return p.id != "side_n"), "the other sides next")
	var money := c.budget
	c._on_result({"kind": "league", "ref": [0, 0, 0], "home": c.club, "away": div.teams[1]}, 1, 0)
	check(c.budget - money == C26Stadium.gate(c) and c.budget > money, "a home match earns %s from the new seats" % C26Market.money(c.budget - money))
	money = c.budget
	c._on_result({"kind": "league", "ref": [0, 0, 0], "home": div.teams[1], "away": c.club}, 1, 0)
	check(c.budget == money, "an away match doesn't")
	check(C26Stadium.seat_cost(1500) == 200 and C26Stadium.seat_cost(10000) == 1200 and C26Stadium.seat_cost(25000) == 4000 and C26Stadium.seat_cost(62850) == 11000, "a seat costs a big club far more")
	var years := float(plan.cost) / (C26Stadium.gate(c) * 23.0)
	_boards_and_heating(C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))))
	print("  %s: %d seats, a stand of %d for %s pays back in %.1f seasons" % [c.name_of(c.club), before, int(plan.seats), C26Market.money(int(plan.cost)), years])
	C26Pyramid.grounds(c)
	for d in c.season.s.divisions:
		for id in d.teams:
			var t := C26Squads.team_for(id, c.name_of(id), C26Market.all_squads(c))
			check(Stadiums.capacity(t.name) > 0 or Stadiums.is_village(t) or Stadiums.grown.has(t.name.to_upper()), "%s's ground is known in a match" % c.name_of(id))
	# Everyone in his own line in a career match, as far as the eleven's positions allow (18 Dec).
	var t0 := Time.get_ticks_msec()
	var out_of := 0
	var far := 0
	var sides := 0
	for d in c.season.s.divisions:
		for id in d.teams:
			var sq := C26Market.match_squad(c, id)
			var lines := BestLineup.lines_of(int(sq.get("tactic", 2)))
			sides += 1
			for p in sq.players:
				if int(p.shirt) >= 2 and int(p.shirt) <= 11:
					var gap := absi(clampi(int(p.position), 1, 3) - 1 - int(lines[int(p.shirt) - 2]))
					out_of += int(gap > 0)
					far += int(gap > 1)
	print("  career line-ups: %d sides, %d starters out of their line, %d two lines out (%d ms)" % [sides, out_of, far, Time.get_ticks_msec() - t0])
	check(out_of < sides / 4, "career players in their own lines (%d out)" % out_of)
	check(far == 0, "no career player two lines from his own")
	OriginalAssets.c26_match = {"home": c.club}
	var t := C26Squads.team_for(c.club, c.name_of(c.club), C26Market.all_squads(c))
	# The ground's picture (18 Dec): the jobs are remembered in order, shown as new or being built, and a
	# career from before they were written down is judged by its seats.
	check(C26Stadium.jobs(c) == ["side_n"] and C26Stadium.job(c) == "", "the stand is remembered (%s)" % [C26Stadium.jobs(c)])
	var old := C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	old.stadium.erase("jobs")
	old.stadium.erase("job")
	check(C26Stadium.jobs(old) == ["corner"], "an older career's stand is known by its seats (%s)" % [C26Stadium.jobs(old)])
	var pic := StadiumPicture.new()
	pic.setup("Testham", 9000, 2, Color.RED, ["corner", "stand"], "stand")
	check(pic.fresh.has(StadiumPicture.NW) and pic.fresh.has(StadiumPicture.N) and pic.work.has(StadiumPicture.S) and not pic.fresh.has(StadiumPicture.W), "new seats and building work in their places")
	# Levels of seats by size, and no small club or reserve side in a giant's ground (19 Dec).
	for q in [[80000, 0, 3], [60000, 0, 3], [59999, 0, 2], [35000, 0, 2], [34999, 1, 1], [12000, 1, 1], [9000, 2, 1], [4000, 3, 1]]:
		var sized = preload("res://scripts/match/v2_ground.gd").new()
		for club in ["Testham", "Otherton", "Third Town"]:
			sized.choose(club, q[1], Color.RED, q[0])
			check(sized.tiers == q[2], "%d seats: %d levels" % [q[0], q[2]])
	for name in ["Ingen Turna", "Ingen D'estanden", "Atletico Astoni", "Fortuna Bold", "Bromstrese Sporting"]:
		check(Stadiums.capacity(name) < 15000, "%s isn't given a bigger club's ground" % name)
	_every_ground()
	for name in ["Balan Fukury", "Milano Blue U23", "Lisbon Red B", "Swabia White II", "Aran U21", "Turin White NG"]:
		check(Stadiums.capacity(name) == Stadiums.RESERVE_SEATS, "%s: a reserve side's small ground" % name)
	for name in ["Milano Blue", "Milano Red", "Madrid Red", "Bilbao Red", "Madrid White", "Amsterdam Red", "Manchester Red", "North London Red"]:
		check(Stadiums.capacity(name) > 50000, "%s keeps its big one" % name)
	for look in 4:
		for done in [[], ["rebuild"]]:
			var one := StadiumPicture.new()
			one.setup("Testham", [60000, 20000, 8000, 4000][look], look, Color.RED, done, "")
			var match_ground = preload("res://scripts/match/v2_ground.gd").new()
			match_ground.choose("Testham", look, Color.RED, [60000, 20000, 8000, 4000][look])
			check(one.tiers == match_ground.tiers and one.ground.roof_style == match_ground.roof_style, "look %d: the match's levels and roof" % look)
			check(one.ground.weathered == (match_ground.weathered and done.is_empty()), "look %d: rust unless rebuilt" % look)
			var img := one.draw()
			check(img.get_width() > 300 and img.get_pixel(0, 0).a == 0.0, "look %d: drawn, clear round it" % look)
	Stadiums.bonus = {t.name: [C26Stadium.base(c), int(c.stadium.extra)]}
	check(int(Stadiums.crowd(t, null).capacity) == C26Stadium.capacity(c), "the match's crowd counts the new seats")
	OriginalAssets.c26_match = {}
	check(int(Stadiums.crowd(t, null).capacity) < C26Stadium.capacity(c), "and only in the career (%d of %d)" % [int(Stadiums.crowd(t, null).capacity), C26Stadium.capacity(c)])


## Every club in the squad files and the divisions below them (owner, 24 Dec: "stadiums need checking everywhere"): none over 100,000,
## nobody small with a giant's ground.
func _every_ground() -> void:
	check(Stadiums.capacity("Atletico Pordemillan") == 3500 and Stadiums.capacity("Glasgow Green") > 60000 and Stadiums.capacity("Eiran") < 10000, "Tordesillas, Glasgow Green and Eiran have their own grounds")
	check(Stadiums.capacity("Atletico Nowhere") == 0 and Stadiums.capacity("Basport Poristrians") == 0, "part of a name isn't enough")
	var biggest := {}
	for l in C26World._lists():
		var title := String(l.title).get_slice(" (", 0)
		var most := 100000
		if title.begins_with("Italy ") and int(title.get_slice(" ", 1)) > 5:
			most = 30000
		elif title in ["Andorra", "San Marino", "Gibraltar", "Liechtenstein", "Faroe Islands", "Malta", "Luxembourg", "Wales"]:
			most = 10000
		for t in C26Teams.teams(String(l.file)):
			var seats := Stadiums.seats_of(t)
			check(seats >= 200 and seats <= most, "%s (%s): %d seats" % [t.name, title, seats])
			if seats > int(biggest.get(title, [0])[0]):
				biggest[title] = [seats, t.name]
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/non_league.json")).countries
	for country in d:
		for l in d[country]:
			for n in l.names:
				var most := 32000 if int(l.tier) <= 4 else 10000
				check(Stadiums.capacity(String(n)) <= most, "%s (%s): %d seats" % [n, l.league, Stadiums.capacity(String(n))])
	if not biggest.is_empty():
		check(biggest["Spain 1"][1] == "Madrid White" and biggest["Germany 1"][1] == "Ruhr Yellow" and biggest["Scotland 1"][1] == "Glasgow Green" and biggest["Turkey 1"][1] == "Istanbul Red",
			"each country's biggest ground is the right club's %s" % [biggest])


## LED boards a side at a time and a heated pitch at a small club, and all of them pay (owner, 23 Dec: "all upgrades bring in more revenue").
func _boards_and_heating(c: C26Career) -> void:
	c.budget = 50000000
	var had := C26Stadium.gate(c)
	for side in ["led_w", "led_e", "led_n", "led_s"]:
		var x: Dictionary = C26Stadium.extras(c)[0]
		var pays := C26Stadium.extras_earn(c)
		check(x.id == side and C26Stadium.fit(c, side) and C26Stadium.extras_earn(c) == pays + int(x.earns) and int(x.earns) > 0, "%s for %s, earning %s a match" % [side, C26Market.money(int(x.cost)), C26Market.money(int(x.earns))])
	check(C26Stadium.led(c) == ["w", "e", "n", "s"] and not C26Stadium.heated(c), "all four sides")
	check(C26Stadium.fit(c, "heat") and C26Stadium.heated(c) and C26Stadium.extras(c).is_empty() and not C26Stadium.fit(c, "heat"), "a heated pitch, once")
	c = C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	var money := c.budget
	C26Stadium.home_match(c)
	check(C26Stadium.led(c).size() == 4 and c.budget - money == had + C26Stadium.extras_earn(c), "kept with the career, and paid at a home match")
	# Every side, corner after corner, up to a ground of two levels: each job adds seats and money.
	var seen := {}
	for i in 60:
		c.stadium["ordered"] = -100
		c.budget = 500000000
		var plans := C26Stadium.plans(c)
		if plans.is_empty() or C26Stadium.capacity(c) >= Stadiums.LEVELS:
			break
		var before := [C26Stadium.capacity(c), C26Stadium.gate(c)]
		var p: Dictionary = plans[-1]
		check(C26Stadium.build(c, p.id), "%s built at %d seats" % [p.id, before[0]])
		C26Stadium.new_season(c)
		seen[p.id] = true
		check(C26Stadium.capacity(c) == before[0] + int(p.seats) and C26Stadium.gate(c) > before[1] - 1, "bigger and earning more")
	check(seen.has("side_w") and seen.has("side_e") and seen.has("side_n") and seen.has("side_s"), "every side has its turn (%s)" % [seen.keys()])
	check(C26Stadium.capacity(c) >= Stadiums.LEVELS and C26Stadium.plans(c).any(func(p): return p.id == "rebuild"), "then the big ground's jobs (%d seats)" % C26Stadium.capacity(c))
	check(Stadiums.rebuilt(["side_w", "side_e"]) and not Stadiums.rebuilt(["side_w"]), "both sides new: no rust")
	_weather()


func _weather() -> void:
	var W = preload("res://scripts/match/v2_weather.gd")
	var got := {}
	for seed in 400:
		for surface in ["norm", "wet", "snow", "thaw", "muddy"]:
			var w = W.new()
			w.setup(surface, true, true, seed, true)
			if w.changes():
				got[surface] = int(got.get(surface, 0)) + 1
			var last := -1.0
			for k in 51:
				var x: float = w.wetness(k / 50.0)
				if x < 0.0 or x > 1.0 or (last >= 0.0 and absf(x - last) > 0.4):
					check(false, "%s %d: the pitch gets wet and dries bit by bit" % [surface, seed])
				last = x
			if surface == "norm" and w.changes():
				check(w.wetness(0.0) == 0.0 and w.wetness((float(w._change.from) + float(w._change.to)) / 2.0 + 0.0) > 0.5, "a shower soaks it")
			if surface == "wet" and w.changes():
				check(w.wetness(0.0) == 1.0 and w.wetness(1.0) < 0.1, "a wet pitch dries once the rain stops (%s)" % w.wetness(1.0))
	check(got.values().all(func(n): return n > 70 and n < 150) and got.size() == 5, "the weather changes in about one match in four (%s of 400)" % got)
	# One side's LED boards: the others stay painted, in both views.
	for across in [false, true]:
		var size := Vector2i(1864, 1360) if across else Vector2i(1360, 1864)
		var at := {"w": [Rect2i(200, 1180, 1400, 14), true], "e": [Rect2i(200, 180, 1400, 14), true], "s": [Rect2i(180, 200, 14, 900), false], "n": [Rect2i(1660, 200, 14, 900), false]} if across \
			else {"w": [Rect2i(180, 200, 14, 1400), false], "e": [Rect2i(1160, 200, 14, 1400), false], "n": [Rect2i(200, 160, 900, 14), true], "s": [Rect2i(200, 1690, 900, 14), true]}
		for side in at:
			var leds = Led.new("en", 0)
			for k in at:
				leds.boards.append({"rect": at[k][0], "along_x": at[k][1]})
				leds._printed.append(at[k])
			leds.light([side], across, size)
			check(leds._printed.count(null) == 1 and leds._printed[at.keys().find(side)] == null, "%s side's boards lit (across: %s)" % [side, across])
	check(V2Surfaces.base("thaw") == "wet" and V2Surfaces.recolour(null, "thaw") == null, "a heated pitch plays wet")
