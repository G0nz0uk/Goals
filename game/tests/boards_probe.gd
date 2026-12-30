extends SceneTree
## The other clubs' boards (C26Boards, the owner, 24 Dec): careers in which they build, sell when money is short and change managers. Every
## club always has a manager or a job open; no name at two clubs; seats open a year after they're paid for; money short is really short;
## what is saved comes back; and with the option off nothing happens.
##   godot --headless --path game --script res://tests/boards_probe.gd -- <seed> <seasons> [country] [off] [idle] [dump=<file>]
## idle: the manager is out of work until somebody asks. dump: the save as text, for comparing versions. Prints "BOARDS: n checks, m failures".

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 25:
			print("FAIL ", what)


func _look(c: C26Career, on: bool) -> void:
	var b := c.boards
	if not on:
		check(b.get("news", []).is_empty() and b.get("open", {}).is_empty() and not b.has("short"), "the option off: nothing done")
		return
	var names := {}
	for d in c.season.s.divisions:
		for id in d.teams:
			if id == c.club:
				check(not b.get("open", {}).has(id), "your own job isn't open")
				continue
			var n := C26Boards.manager(c, id)
			if b.get("open", {}).has(id):
				check(n == "", "%s have a job open and %s in it" % [c.name_of(id), n])
				check(int(c.season.s.day) - int(b.open[id].day) <= C26Boards.OPEN + 1, "%s have looked too long" % c.name_of(id))
			elif n != "" and names.has(n) and not doubles.has(n):
				check(false, "%s manages %s and %s" % [n, c.name_of(names[n]), c.name_of(id)])
			names[n] = id
	for x in b.get("out", []):
		check(not names.has(x[0]) or doubles.has(x[0]), "%s is out of work and at %s" % [x[0], c.name_of(names.get(x[0], ""))])
	for id in b.get("lift", {}):
		check(id != c.club and int(b.lift[id]) > 0 and int(b.lift[id]) <= C26Boards.LIFTED, "%s's lift" % c.name_of(id))
	for id in b.get("short", {}):
		check(int(b.short[id]) > 0 and id != c.club, "%s are short of %s" % [c.name_of(id), b.short[id]])


## The rules one at a time.
func _rules(c: C26Career) -> void:
	C26Jobs._begin(c)
	var d: Dictionary = c.season.s.divisions[-1]
	var id: String = d.teams[0] if d.teams[0] != c.club else d.teams[1]
	# Money short: cheaper to you, nobody kept back, and a player goes.
	var k := -1
	var players: Array = C26Market.squad(c, id).players
	for i in players.size():
		if int(players[i].position) != 0 and int(players[i].shirt) > 11 and C26Market.stance(c, id, i).for_sale and int(C26Market.stance(c, id, i).asking) > 5000:
			k = i
	c.budgets[id] = 100000000
	var ask := int(C26Market.stance(c, id, k).asking) if k >= 0 else 0
	c.boards["short"] = {id: 1}
	check(not C26Boards.must_sell(c, id), "a club with money needn't sell")
	c.budgets[id] = -100000000
	check(C26Boards.must_sell(c, id), "one without must")
	if k >= 0:
		var now := int(C26Market.stance(c, id, k).asking)
		check(absi(now - int(ask * C26Boards.SALE)) <= 1000, "its price falls (%d, %d)" % [ask, now])
		var name := String(players[k].name)
		var listed := C26Market.for_sale(c, -1, c.season.s.divisions.size() - 1, name).filter(func(e): return e.club == id and String(e.player.name) == name)
		check(listed.size() == 1 and int(listed[0].asking) == now, "and the same on the list")
	c.budgets[id] = 0
	var had := players.size()
	var most := 0
	for p in players:
		most = maxi(most, C26Market.value(p))
	if C26Boards._sell_one(c, id, maxi(int(most / 4.0), 1000), {}):
		check(C26Market.squad(c, id).players.size() == had - 1 and int(c.budgets[id]) > 0 and C26Books.sums(c, id).left == 0, "he goes, and the money comes")
	# A job open, and you: asked only when you'd suit them.
	var bigger := C26Jobs._clubs(c).filter(func(x): return C26Jobs.size_of(c, x) > C26Jobs.size_of(c, c.club) + 5 and C26Jobs.size_of(c, x) < C26Jobs.size_of(c, c.club) + 25)
	c.jobs.rep = 100
	for mood in ["steady", "good"]:
		c.board["last"] = mood
		var asked := 0
		for x in bigger:
			var name := C26Boards.manager(c, x)
			C26Boards._leave_open(c, x, true)
			check(C26Boards.manager(c, x) == "" and (name == "" or c.boards.out[-1][0] == name), "%s without a manager" % c.name_of(x))
			c.jobs.offers = []
			C26Boards.ask_you(c)
			C26Boards.ask_you(c)
			asked += c.jobs.offers.size()
			if c.jobs.offers.is_empty() or mood == "steady":
				C26Boards._appoint(c, x, 1, false)
				check(C26Boards.manager(c, x) != "" and C26Boards.manager(c, x) != name and c.jobs.offers.is_empty(), "%s have a new one" % c.name_of(x))
		check(asked == 0 if mood == "steady" else ((asked > 0 and asked < bigger.size()) or bigger.size() < 8), "a %s board: %d of %d clubs ask you" % [mood, asked, bigger.size()])
	# The new man's lift: LIFTED matches, a little stronger, never yours, nor with the option off.
	var x: String = bigger[0]
	c.boards["open"] = {}
	C26Boards._leave_open(c, x, true)
	check(not C26Boards.lifted(c, x), "no lift without a manager")
	C26Boards._appoint(c, x, 2, false)
	var base := float(c._fit_strength()[x])
	var up := float(c.match_strength()[x]) / base
	var plain := C26Market.match_squad(c, x)
	var better := C26Boards.lift_squad(c, x, plain)
	check(up > 1.0 and up < 1.2 and c.strength[x] == base or not c.injuries.is_empty(), "stronger by %.3f, the club's own strength unchanged" % up)
	check(absf(C26Moves.eleven_average(better) - C26Moves.eleven_average(plain) - C26Boards.LIFT) < 0.6 and C26Moves.eleven_average(C26Market.match_squad(c, x)) == C26Moves.eleven_average(plain), "and its players in a match (%.1f, %.1f)" % [C26Moves.eleven_average(plain), C26Moves.eleven_average(better)])
	var r := RandomNumberGenerator.new()
	var points := [0, 0]
	for way in 2:
		r.seed = 9
		for n in 20000:
			var q := C26Season.quick(100.0 * (up if way == 1 else 1.0), 100.0, r, "", true)
			points[way] += 3 if int(q.hg) > int(q.ag) else int(int(q.hg) == int(q.ag))
	print("  a lift against an equal side: %.2f points a match, %.2f without" % [points[1] / 20000.0, points[0] / 20000.0])
	check(points[1] > points[0] and points[1] - points[0] < 20000 * 0.35, "a small lift")
	Settings.set_value("teams", "manager_lift", false)
	check(float(c.match_strength()[x]) == base and C26Boards.lift_squad(c, x, plain) == plain, "the option off: none")
	Settings.set_value("teams", "manager_lift", true)
	for n in C26Boards.LIFTED:
		check(C26Boards.lifted(c, x), "match %d" % n)
		C26Boards.played(c, x)
	check(not C26Boards.lifted(c, x) and float(c.match_strength()[x]) == base, "then it's over")
	# You go: your old club looks for somebody, the new one's man is out of work.
	var old := c.club
	var to: String = bigger[-1]
	C26Boards._part(c, "open").erase(to)
	C26Market._own(c, to)["manager"] = "A TEST MANAGER"
	c.jobs.offers = [{"club": to, "season": c.season.s.label, "window": 0, "why": ""}]
	C26Jobs.take(c, to)
	check(c.club == to and c.boards.open.has(old) and not c.boards.open.has(to) and c.boards.out[-1][0] == "A TEST MANAGER", "you change clubs")
	# A club's new stand: paid for, open a year on, yours if you go there, and in the match's crowd.
	if id == c.club:   # a small league: the club you have just joined
		print("  another club for the stand")
		id = d.teams.filter(func(t): return t != c.club and t != old)[0]
	var g: Dictionary = c.jobs.grounds.get_or_add(id, {})
	var seats := C26Stadium.capacity(c, id)
	g.merge({"building": 500, "job": "side_w", "ordered": 0, "jobs": []}, true)
	C26Boards._open_seats(c)
	check(C26Stadium.capacity(c, id) == seats + 500 and C26Stadium.jobs(c, id) == ["side_w"] and C26Stadium.building(c, id) == 0, "500 seats more")
	var money := C26Market.budget_of(c, id)
	C26Boards.home_match(c, id)
	check(C26Market.budget_of(c, id) - money == C26Stadium.gate(c, id) and C26Stadium.gate(c, id) >= 0, "they pay %d a match" % C26Stadium.gate(c, id))
	c.jobs.offers = [{"club": id, "season": c.season.s.label, "window": 0, "why": ""}]
	var theirs := C26Stadium.gate(c, id)
	C26Jobs.take(c, id)
	check(C26Stadium.capacity(c) == seats + 500 and C26Stadium.gate(c) == theirs, "and are yours when you go there")


var doubles := {}   # one name at two clubs as the career began
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var seed := int(a[0]) if a.size() > 0 else 1
	var seasons := int(a[1]) if a.size() > 1 else 1
	var country: String = a[2] if a.size() > 2 else "England"
	var on := not "off" in a
	Settings.PATH = "user://boards_%s_%d_%s.cfg" % [country, seed, on]
	DirAccess.remove_absolute(Settings.PATH)
	Settings.reread()
	Settings.set_value("teams", "other_boards", on)
	C26Career.DIR = "user://boards_%s_%d_%s" % [country, seed, on]
	C26Bundled.import_if_needed()
	if C26Pack.installed().is_empty():
		print("BOARDS: no 2026/27 pack imported, skipped")
		quit()
		return
	var pack := C26Pack.load_pack(C26Pack.installed().keys()[0]) if country == "England" else C26World.pack_for(country)
	var c := C26Career.start(pack, String(pack.teams[0].id), seed)
	var clubs := C26Jobs._clubs(c)
	c = C26Career.start(pack, clubs[clubs.size() / 2], seed)
	if on and country == "Scotland":   # clubs with no squads: nothing done to them (found by run_tests.gd)
		var none := C26Career.start(C26Pack.load_pack(C26Pack.installed().keys()[0]), "", seed)
		none.squads = {}
		none.pack_id = "no_such_pack"
		C26Boards._name_him(none, none.season.s.divisions[0].teams[0], "NOBODY")
		check(none.squads.is_empty(), "no half squad for a club without one")
	if on:
		_rules(C26Career.start(pack, clubs[clubs.size() / 2], seed))
	var seen := {}
	for id in c.clubs:
		var n := C26Boards.manager(c, id)
		if n != "" and seen.has(n):
			doubles[n] = true
		seen[n] = id
	if "idle" in a:
		C26Jobs.leave(c, "TEST")
	var asked := 0
	var ms := Time.get_ticks_msec()
	for y in seasons:
		var label := String(c.season.s.label)
		var shorts := {}
		var guard := 0
		while not c.season.finished() and guard < 1200:
			guard += 1
			if String(c.jobs.get("sack", "")) != "":
				C26Jobs.sacked(c)
			if c.club == "":
				C26Jobs.wait(c)
			else:
				var m := c.pending()
				if m.is_empty():
					c.advance()
				else:
					c.quick_player(m)
			for o in c.jobs.get("offers", []).filter(func(o): return o.has("open") and not o.has("seen")):
				o.seen = true
				asked += 1
				check(c.boards.open.has(o.club), "%s ask with their job open" % c.name_of(o.club))
			if c.club == "" and not c.jobs.offers.is_empty():
				C26Jobs.take(c, String(c.jobs.offers[0].club))
			for id in c.boards.get("short", {}):
				shorts[id] = true
			if guard % 8 == 0:
				_look(c, on)
			if guard == 90 and y == 0:
				c.save("boards")
				var back := C26Career.load_slot("boards")
				check(JSON.stringify(back.boards) == JSON.stringify(JSON.parse_string(JSON.stringify(c.boards))) and C26Jobs.rows(back).size() == C26Jobs.rows(c).size(), "saved and loaded")
		var before := {}
		for id in c.jobs.get("grounds", {}):
			before[id] = [C26Stadium.capacity(c, id), C26Stadium.building(c, id)]
		c.next_season()
		_look(c, on)
		var paid := {}
		var ground := 0
		for id in before:
			if id != c.club and C26Boards._playing(c, id):
				check(C26Stadium.capacity(c, id) == before[id][0] + before[id][1] and C26Stadium.capacity(c, id) <= C26Stadium.MOST, "%s's new seats are open (%s, %d)" % [c.name_of(id), before[id], C26Stadium.capacity(c, id)])
		for id in c.books.past:
			var e: Dictionary = c.books.past[id][-1]
			if String(e.s) != label:
				continue
			for x in e.get("did", []):
				var k: Array = paid.get_or_add(String(e.d), {}).get_or_add(String(x.what), [])
				k.append("%s %s" % [c.name_of(id), C26Books._decision(x, c)])
				check(C26Books._decision(x, c) != "", "a decision without words: %s" % x)
				if x.what == "ground":
					ground += 1
					check(int(e.k.get("building", 0)) <= -int(x.cost), "%s paid for the ground" % c.name_of(id))
		for d in paid:
			print("  %s %s: %s" % [label, d, ", ".join(paid[d].keys().map(func(k): return "%s %d" % [k, paid[d][k].size()]))])
			if y == 0:
				for k in paid[d]:
					for t in paid[d][k].slice(0, 3):
						print("      ", t)
		print("  %s: short of money %d clubs, jobs offered to you %d, %s" % [label, shorts.size(), asked, c.name_of(c.club) if c.club != "" else "out of work"])
	print("  %d ms" % (Time.get_ticks_msec() - ms))
	for t in a:
		if t.begins_with("dump="):
			var f := FileAccess.open(t.substr(5), FileAccess.WRITE)
			var d := c.to_dict()
			for k in d:
				f.store_line("%s %s" % [k, JSON.stringify(d[k], "", true)])
	for f in DirAccess.get_files_at(C26Career.DIR):
		DirAccess.remove_absolute(C26Career.DIR + "/" + f)
	DirAccess.remove_absolute(C26Career.DIR)
	DirAccess.remove_absolute(Settings.PATH)
	print("BOARDS: %d checks, %d failures" % [checks, failures])
	quit()
