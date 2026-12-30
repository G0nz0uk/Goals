extends SceneTree
## The owner's list of 23 December: asking a club about a player (C26Approach), the leagues abroad's scorers and form (C26Stats.abroad),
## LED boards in the top divisions (Stadiums.televised), how often the board agree to work on the ground (C26Stadium.pace), one shape
## in MOVE PLAYERS (TacticEditor). Prints "SCOUT: n checks, m failures".
##   godot --headless --path game --script res://tests/scout_probe.gd

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1


func _start(pack: Dictionary, name: String) -> C26Career:
	for t in pack.teams:
		if String(t.name).to_upper().contains(name):
			return C26Career.start(pack, String(t.id), 1)
	return null


func _on(c: C26Career, days: int) -> void:
	var to := int(c.season.s.day) + days
	while int(c.season.s.day) < to and not c.season.finished():
		var m := c.pending()
		if m.is_empty():
			c.advance()
		else:
			c.quick_player(m)


func _init() -> void:
	C26Career.DIR = "user://scout_none"
	var ids := C26Pack.installed().keys()
	ids.sort()
	if ids.is_empty():
		print("SCOUT: no 2026/27 pack imported, skipped")
		quit()
		return
	var pack := C26Pack.load_pack(ids[0])
	var c := _start(pack, "NORTH LONDON RED")
	_abroad(c)
	_asking(c)
	_boards(pack, c)
	_grounds(pack)
	_shape()
	print("SCOUT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func _abroad(c: C26Career) -> void:
	_on(c, 12)
	C26Stats.abroad(c, -1, 99)
	for i in c.season.s.abroad.size():
		var lg: Dictionary = c.season.s.abroad[i]
		var goals := 0
		for r in lg.rounds.slice(0, int(lg.get("counted", 0))):
			for m in r.matches:
				goals += int(m.hg) + int(m.ag)
		var scored := 0
		for x in C26Stats.abroad_scorers(c, i, 9999):
			scored += int(x.goals)
		check(int(lg.counted) > 4 and scored == goals and goals > 0, "%s: %d rounds, %d goals, all with a scorer (%d)" % [lg.name, lg.counted, goals, scored])
		var form := C26Stats.form(c, "", 30, C26Stats.FORM_APPS, true, -1, i)
		check(form.size() == 30 and form.all(func(x): return lg.teams.has(x.club)) and form[0].recent >= form[29].recent, "its form table: %s %d" % [form[0].name, form[0].recent])
	var top: Dictionary = C26Stats.abroad_scorers(c, 0, 1)[0]
	check(C26Stats.club_players(c, top.club).any(func(x): return x.name == top.name and x.goals >= top.goals), "%s on his own page too" % top.name)
	var first: Dictionary = c.season.s.abroad[0].stats.duplicate(true)
	c.season.s.abroad[0].erase("stats")
	c.season.s.abroad[0].erase("counted")
	C26Stats.abroad(c, 0, 99)
	var sum := func(t): return t.values().reduce(func(a, e): return a + int(e.g), 0)
	check(sum.call(c.season.s.abroad[0].stats) == sum.call(first), "a save from before catches up")
	check(c.season.s.pstats.keys().all(func(k): return not String(c.season.s.pstats[k].d) in c.season.s.abroad.map(func(l): return l.name)), "kept apart from the career's own")
	print("      save %d KB, of it these %d" % [JSON.stringify(c.to_dict()).length() / 1024, JSON.stringify(c.season.s.abroad.map(func(l): return l.stats)).length() / 1024])


func _asking(c: C26Career) -> void:
	var yes := []
	var no := []
	var turned := []
	var hard := []
	for l in C26Abroad.leagues(c).slice(0, 5):
		for id in l.teams:
			var players: Array = C26Market.squad(c, id).players
			for i in range(0, players.size(), 5):
				var st := C26Market.stance(c, id, i)
				var x := [id, String(players[i].name), st]
				if not st.for_sale and not st.get("soft", false):
					hard.append(x)
				(yes if st.for_sale else no).append(x)
	var asked: Array = yes.slice(0, 15) + no.slice(0, 60)
	var at := func(x): return C26Market.squad(c, x[0]).players.find_custom(func(p): return String(p.name) == x[1])
	var day := int(c.season.s.day)
	for x in asked:
		check(C26Approach.send(c, x[0], at.call(x)).ok, "asked") if x == asked[0] else C26Approach.send(c, x[0], at.call(x))
	check(not C26Approach.send(c, asked[0][0], at.call(asked[0])).ok, "not twice")
	C26Approach.day(c)
	check(c.asks.size() == asked.size() and c.answers.is_empty(), "nobody answers the same day")
	var d := JSON.parse_string(JSON.stringify(c.to_dict())) as Dictionary
	c.asks = d.asks   # as after a save
	for k in C26Approach.MOST:
		c.season.s.day = day + 1 + k
		C26Approach.day(c)
		if k == 0:
			check(c.answers.is_empty(), "nor the next")
	check(c.asks.is_empty() and c.answers.size() == asked.size(), "all in %d match days" % C26Approach.MOST)
	for x in asked:
		var a: Dictionary = c.answers[x[0] + "|" + x[1]]
		if x[2].for_sale:
			check(int(a.wanted) > 0 and int(a.wanted) <= int(x[2].asking), "yes: %s" % a.text) if x == asked[0] else null
			if int(a.wanted) <= 0:
				check(false, "a club that sells wouldn't talk: %s" % a.text)
		elif int(a.wanted) > 0:
			turned.append(x)
			check(x[2].get("soft", false) and int(a.wanted) > int(x[2].asking), "changed its mind: %s" % a.text)
			var st := C26Market.stance(c, x[0], at.call(x))
			check(st.for_sale and int(st.asking) == int(a.wanted), "and he's for sale at that")
	var softs := asked.filter(func(x): return x[2].get("soft", false)).size()
	check(not turned.is_empty() and turned.size() < softs, "%d of %d who wouldn't sell will talk after all; %d never would" % [turned.size(), softs, hard.size()])
	var refused: Array = asked.filter(func(x): return int(c.answers[x[0] + "|" + x[1]].wanted) == 0)
	check(not refused.is_empty() and C26Approach.refusal(c, refused[0][0], at.call(refused[0])) != "", "a no isn't asked again at once: %s" % c.answers[refused[0][0] + "|" + refused[0][1]].text)
	# Paying the price they named, in the window.
	c.season.s.day = 1
	c.replies = []
	c.budget = 900000000
	var bought := ""
	for x in asked.filter(func(q): return int(c.answers[q[0] + "|" + q[1]].wanted) > 0):
		var was := int(c.answers[x[0] + "|" + x[1]].wanted)
		var r := C26Deals.pay_their_price(c, x[1], x[0])
		if r.ok:
			bought = x[1]
			check(C26Market.squad(c, c.club).players.any(func(p): return String(p.name) == bought) and 900000000 - c.budget == was and not c.answers.has(x[0] + "|" + bought), "%s" % r.text)
			break
	check(bought != "", "one of them signs at the price named")
	var one: String = c.answers.keys()[0]
	c.answers[one].season = "2020/21"
	check(C26Approach.answer(c, one.get_slice("|", 0), one.get_slice("|", 1)).is_empty(), "last season's answers don't hold")


func _boards(pack: Dictionary, c: C26Career) -> void:
	for x in [["NORTH LONDON RED", true], ["DORSET RED", true], ["BIRMINGHAM BLUE", false], ["HUMBER MARINERS", false]]:
		for t in pack.teams:
			if String(t.name).to_upper().contains(x[0]):
				check(Stadiums.televised(c, String(t.id)) == x[1], "%s: LED boards by the league %s" % [t.name, x[1]])
				break
	for lg in c.season.s.abroad:
		check(Stadiums.televised(c, lg.teams[0]) == (String(lg.country) in C26Jobs.MAJOR), "%s: %s" % [lg.name, String(lg.country) in C26Jobs.MAJOR])
	var files := C26Teams.files().map(func(f): return f[0])
	check(Stadiums.TELEVISED.all(func(f): return f in files), "the five lists are there")
	var most := 0
	for f in Teams.match_files():
		for t in Teams.load_file(f[0]):
			most = maxi(most, Stadiums.seats_of(t))
	check(most <= C26Stadium.MOST and C26Stadium.MOST < 100000, "no ground over 100,000: the biggest %d, %d at most once built up" % [most, C26Stadium.MOST])


func _grounds(pack: Dictionary) -> void:
	var waits := []
	for name in ["HUMBER MARINERS", "BIRMINGHAM BLUE", "NORTH LONDON RED"]:
		var c := _start(pack, name)
		c.stadium.erase("ordered")
		c.stadium["since"] = c.history.size()
		waits.append(C26Stadium.wait(c))
		c.budget = 900000000
		if name == "NORTH LONDON RED":
			check(C26Board.ground_refusal(c, 1).contains("ALREADY A GOOD ONE"), C26Board.ground_refusal(c, 1))
			c.stadium["extra"] = 80000
			check(C26Stadium.plans(c).is_empty() and C26Stadium.capacity(c) > 100000 or C26Stadium.plans(c).is_empty(), "full: nothing on offer")
	check(waits == [0, 2, 6], "seasons before the first job, small to big: %s" % [waits])


func _shape() -> void:
	TacticList.PATH = "user://scout_tactics.json"
	TacticList._mine = null
	if TacticList.roles(2).size() != 10:
		return
	var e := TacticEditor.new()
	e.from = 2
	e._read(2)
	var was: Array = e.spots.without.duplicate()
	e._put("with8", e.spots.with[8] + Vector2(40, 60))
	check(e.one and e.spots.without[8] == was[8] + Vector2(40, 60) and range(8).all(func(i): return e.spots.without[i] == was[i]), "one shape: he moves in defence as well, nobody else does")
	e.press("shape")
	e._put("without8", Vector2(200, 1200))
	check(not e.one and e.spots.with[8] != Vector2(200, 1200), "both pitches: each its own")
	e.press("shape")
	e.press("shape")
	check(e.spots.without[8] == Vector2(200, 1200), "and back again, nothing lost")
	e.one = true
	TacticList.save_mine(TacticList.MINE, e.record())
	TacticList._mine = null
	check(bool(TacticList._record(TacticList.MINE).one), "kept as one shape")
	var old := e.record()
	old.erase("one")
	TacticList.save_mine(TacticList.MINE, old)
	check(not bool(TacticList._record(TacticList.MINE).one), "one made before today keeps its two pitches")
	e.free()
	DirAccess.remove_absolute(TacticList.PATH)
