extends SceneTree
## The career's board (C26Board) and who'd join whom (C26Moves.move_refusal), the owner, 18 Dec.
## Prints PASS/FAIL lines and "BOARD: n checks, m failures".

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)


func _init() -> void:
	var pids := C26Pack.installed().keys()
	if pids.is_empty():
		print("BOARD: no 2026/27 pack installed, skipped")
		quit()
		return
	pids.sort()
	Settings.PATH = "user://board_probe_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))   # left by a run that was stopped
	Settings.reread()
	var pack := C26Pack.load_pack(pids[0])
	var squads := C26Squads.load_squads(pids[0])
	var divs: Array = C26Career.start(pack, "", 7, squads).season.s.divisions
	_dates(_fresh(pack, squads, divs[0].teams[0]))
	_money(pack, squads, divs)
	_players(pack, squads, divs)
	_seasons(pack, squads, divs)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	print("BOARD: %d checks, %d failures" % [checks, failures])
	quit()


func _fresh(pack: Dictionary, squads: Dictionary, club: String) -> C26Career:
	return C26Career.start(pack, club, 7, squads)


## The days as dates (C26Calendar), the season through, every club.
func _dates(c: C26Career) -> void:
	var s := c.season.s
	print("  first %s, last league day %s, windows to %s and %s-%s" % [C26Calendar.text(s, 1), C26Calendar.text(s, 46), C26Calendar.text(s, 3), C26Calendar.text(s, 24), C26Calendar.text(s, 28)])
	check(C26Calendar.text(s, 1) == "SAT 8 AUG" and C26Calendar.text(s, 4) == "TUE 25 AUG" and C26Calendar.text(s, 46) == "SAT 15 MAY", "dates: August to mid-May")
	check(int(C26Calendar.of(s, 24).month) == 1 and int(C26Calendar.of(s, 28).month) == 1, "the January window is in January")
	for y in range(2026, 2040):
		check(int(C26Calendar.date(y, 1).weekday) == 6 and int(C26Calendar.date(y, 1).month) == 8, "%d starts on a Saturday in August" % y)
	c.simulate_season()
	var by := {}
	for f in C26View.fixtures(c):
		for id in [f.home, f.away]:
			by.get_or_add(id, []).append([Time.get_unix_time_from_datetime_dict(C26Calendar.of(s, int(f.day), String(f.cup))), f])
	var clashes := []
	for id in by:
		for k in range(1, by[id].size()):
			if by[id][k][0] <= by[id][k - 1][0]:
				clashes.append("%s: %s %s, %s %s" % [c.name_of(id), by[id][k - 1][1].comp, C26View.date(c, by[id][k - 1][1]), by[id][k][1].comp, C26View.date(c, by[id][k][1])])
	check(clashes.is_empty(), "no club plays twice on a date: %s" % [clashes.slice(0, 6)])


func _money(pack: Dictionary, squads: Dictionary, divs: Array) -> void:
	var c := _fresh(pack, squads, divs[0].teams[0])
	check(C26Board.mood(c) == "steady" and C26Board.allowance(c) == int((c.budget - C26Money.to_come(c, c.club)) * 0.6 / 1000) * 1000, "a new job: 60% of the money left after the wages for players")
	var may := C26Board.allowance(c)
	check(C26Board.fee_refusal(c, may) == "" and C26Board.fee_refusal(c, may + 1000).contains("SELL PLAYERS"), "up to that and no further (%s)" % C26Board.fee_refusal(c, may + 1000))
	# Selling adds the fee.
	var bench := -1
	for i in C26Market.squad(c, c.club).players.size():
		if int(C26Market.squad(c, c.club).players[i].shirt) > 11:
			bench = i
	var s := C26Market.sell(c, bench)
	check(s.ok and C26Board.allowance(c) == may + int(s.get("fee", 0)), "a sale adds its fee (%s)" % [s])
	# Selling before anybody asks the board comes to the same.
	var d := _fresh(pack, squads, divs[0].teams[0])
	C26Market.sell(d, bench)
	check(C26Board.allowance(d) == C26Board.allowance(c), "whichever comes first")
	# The bid itself: refused by the board, with none of the club's patience used.
	var e: Dictionary = C26Market.for_sale(c, -1, 0, "", {"available": true})[0]
	c.budget = int(e.asking) + 1000
	c.board = {}
	var no := C26Market.bid(c, e.club, e.index, int(e.asking))
	check(not no.ok and String(no.error).begins_with("THE BOARD") and c.talks.is_empty(), "the board stop a bid for nearly all the money (%s)" % no.error)
	Settings.set_value("teams", "board", false)
	check(C26Board.allowance(c) == c.budget and not String(C26Market.bid(c, e.club, e.index, int(e.asking)).error).begins_with("THE BOARD"), "The board OFF: the whole budget")
	Settings.set_value("teams", "board", true)
	# Money low: sell first, and the sum named is enough.
	c = _fresh(pack, squads, divs[0].teams[0])
	c.budget = C26Board.low_line(c) - 1000
	c.board = {}   # as a window opens: they decide then
	var low := C26Board.fee_refusal(c, 1000000)
	check(C26Board.allowance(c) == 0 and low.contains("MONEY IS LOW") and C26Board.news(c).contains("LOW"), "low money: sell first (%s)" % low)
	check(C26Stadium.plans(c).all(func(p): return not C26Stadium.build(c, p.id)), "and no building")
	s = C26Market.sell(c, bench)
	check(s.ok and C26Board.allowance(c) == int(s.get("fee", 0)), "then the sale can be spent")
	# The ground.
	c = _fresh(pack, squads, divs[0].teams[0])
	check(C26Board.ground_limit(c) == 0 and C26Board.ground_refusal(c, 1000).contains("SEASON"), "no building in the first seasons, by the size of the ground")
	c.stadium["ordered"] = -int(C26Stadium.pace(c)[2])
	var limit := C26Board.ground_limit(c)
	check(limit > 0 and C26Board.ground_refusal(c, limit) == "" and C26Board.ground_refusal(c, limit + 1000) != "", "building up to %s" % C26Market.money(limit))
	c.board["last"] = "poor"
	check(C26Board.ground_refusal(c, 1000).contains("RESULTS"), "no building while they're unhappy")
	check(C26Board.judge(1, 1) == "good" and C26Board.judge(7, 10) == "good" and C26Board.judge(11, 10) == "steady" and C26Board.judge(14, 10) == "poor", "moods by place")
	# Old saves and the money saved with the career.
	var dict: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	var back := C26Career.from_dict(dict)
	check(C26Board.allowance(back) == C26Board.allowance(c) and C26Board.mood(back) == "poor", "saved and loaded")
	dict.erase("board")
	check(C26Board.allowance(C26Career.from_dict(dict)) > 0, "a career saved before the board carries on")


func _players(pack: Dictionary, squads: Dictionary, divs: Array) -> void:
	for di in divs.size():
		var c := _fresh(pack, squads, divs[di].teams[0])
		var t0 := Time.get_ticks_msec()
		var all := C26Market.for_sale(c)
		var t1 := Time.get_ticks_msec()
		var come := C26Market.for_sale(c, -1, -1, "", {"joins": true})
		var t2 := Time.get_ticks_msec()
		var line := "  %s (%s, eleven %.0f):" % [c.name_of(c.club), divs[di].name, C26Moves.eleven_average(C26Market.squad(c, c.club))]
		for dj in divs.size():
			var of := all.filter(func(e): return e.club in divs[dj].teams)
			var yes := come.filter(func(e): return e.club in divs[dj].teams)
			var best := 0
			for e in yes:
				best = maxi(best, int(e.rating))
			line += "  %d/%d (best %d)" % [yes.size(), of.size(), best]
			check(yes.all(func(e): return e.rating - C26Moves.eleven_average(C26Market.squad(c, c.club)) <= 10.0), "nobody more than 10 above %s's eleven comes" % c.name_of(c.club))
			if int(divs[dj].get("tier", dj + 1)) < int(divs[di].get("tier", di + 1)):   # the North and South are level
				check(yes.size() < of.size() / 2, "most players %d up won't come down to %s" % [di - dj, c.name_of(c.club)])
			if dj == di - 1:
				check(not yes.is_empty(), "some from the division above %s would" % c.name_of(c.club))
		print(line, "  list %d ms, with who'd come %d ms" % [t1 - t0, t2 - t1])
	# One player, by how much he plays.
	var c := _fresh(pack, squads, divs[1].teams[0])
	c.season.s.day = 24
	var mine := C26Moves.eleven_average(C26Market.squad(c, c.club))
	var regular := 0
	var regular_no := 0
	var sub := 0
	var sub_yes := 0
	var far := 0
	for id in divs[0].teams:
		var players: Array = C26Market._own(c, id).players
		for p in players:
			c.season.s.get_or_add("pstats", {})["%s|%s" % [id, p.name]] = {"a": 20 if int(p.shirt) <= 11 else 2, "g": 0, "r": 1200, "mo": 0, "d": "", "m": {}}
		for p in players:
			var above := PlayerRating.of_dict(p) - mine
			var no := C26Moves.move_refusal(c, id, c.club, p)
			if above > 10.0:
				far += int(no == "")
			elif above > 0.0 and int(p.shirt) <= 11 and not C26Moves.wants_to_leave(c, id, p):
				regular += 1
				regular_no += int(no != "")
			elif above > 0.0 and int(p.shirt) > 11:
				sub += 1
				sub_yes += int(no == "")
	check(regular > 10 and regular_no == regular, "regulars better than your eleven stay up (%d of %d)" % [regular_no, regular])
	check(sub > 10 and sub_yes > sub / 2 and sub_yes < sub, "substitutes who hardly play may come down (%d of %d)" % [sub_yes, sub])
	check(far == 0, "nobody far too good comes down")
	# Yours too: a good substitute who never plays gets restless in January.
	var own: Array = C26Market._own(c, c.club).players
	for p in own:
		c.season.s.pstats["%s|%s" % [c.club, p.name]] = {"a": 20 if int(p.shirt) <= 11 else 0, "g": 0, "r": 1200, "mo": 0, "d": "", "m": {}}
	C26Moves.decide_unhappy(c)
	print("  restless at %s: %s" % [c.name_of(c.club), c.unhappy])


## Seasons go by with the board there: the moods come from the table, no errors.
func _seasons(pack: Dictionary, squads: Dictionary, divs: Array) -> void:
	var moods := {}
	for club in [divs[0].teams[3], divs[3].teams[5]]:
		var c := _fresh(pack, squads, club)
		for n in 2:
			c.simulate_season()
			var e := c.next_season()
			moods[c.board.last] = true
			check(C26Board.mood(c) == String(c.board.last) and C26Board.rows(c).size() > 8, "the summer starts with last season's mood")
			print("  %s: %s in %s, expected %d: %s.  %s, %s for players, %s for the ground" % [c.name_of(club), C26View.ordinal(int(e.club.position)), e.club.division, int(c.board.get("expected", 0)), c.board.last,
				C26Market.money(c.budget), C26Market.money(C26Board.allowance(c)), C26Market.money(C26Board.ground_limit(c))])
	check(not moods.is_empty(), "moods: %s" % [moods.keys()])
