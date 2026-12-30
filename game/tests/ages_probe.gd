extends SceneTree
## The 2026/27 career's ages, wages, squads and repeat moves (C26Ages, C26Money, C26Market.settled),
## the owner, 19 Dec: "fix all those!". Needs the imported squads, else it says it was skipped.

var checks := 0
var failures := 0

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("ok    " if ok else "FAIL  ") + what)


func _clubs(c: C26Career) -> Array:
	var out := []
	for d in c.season.s.divisions:
		out.append_array(d.teams)
	return out


func _players(c: C26Career) -> int:
	var n := 0
	for id in C26Ages._clubs(c):
		n += C26Market.squad(c, id).players.size()
	return n


## Nobody better in his position is left out of a computer club's eleven.
func _best(c: C26Career) -> bool:
	for id in C26Ages._clubs(c):
		if id == c.club:
			continue
		var players: Array = C26Market.squad(c, id).players
		for pos in 4:
			var low := 99
			var high := 0
			for p in players:
				if int(p.position) == pos and int(p.shirt) <= 11:
					low = mini(low, PlayerRating.of_dict(p))
				elif int(p.position) == pos:
					high = maxi(high, PlayerRating.of_dict(p))
			if low < 99 and high > low:
				return false
	return true


func _init() -> void:
	var real := Settings.PATH
	Settings.PATH = "user://ages_probe.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))   # left by a run that was stopped
	Settings.reread()
	C26Bundled.import_if_needed()
	var ids := C26Pack.installed().keys()
	ids.sort()
	var pack := C26Pack.load_pack(ids[0]) if not ids.is_empty() else {}
	var squads := C26Squads.load_squads(String(pack.get("id", ""))) if not pack.is_empty() else {}
	if squads.size() < 40:
		print("AGES: no 2026/27 squads, skipped")
		quit()
		return
	var club: String = pack.teams.filter(func(t): return t.name == "Kent White")[0].id
	Settings.set_value("teams", "contracts", false)   # nobody leaves but by age: contracts_probe.gd has the rest
	Settings.set_value("teams", "non_league", false)   # the Non-League Premier as a pool; with it played: pyramid_probe.gd
	var c := C26Career.start(pack, club, 5, squads)

	# The elevens, and squads for everyone.
	check(_best(c), "every other club's first eleven is its best")
	var feeder: Array = c.season.s.feeder
	check(not feeder.is_empty() and feeder.all(func(id): return C26Market.squad(c, id).get("players", []).size() == 21), "the Non-League Premier's clubs have squads")
	var made: Dictionary = C26Market.squad(c, feeder[0])
	print("  %s, managed by %s: %s" % [made.name, made.manager, ", ".join(made.players.filter(func(p): return int(p.shirt) <= 11).map(func(p): return "%s %d" % [p.name, PlayerRating.of_dict(p)]))])
	var names := {}
	var twice := 0
	for id in feeder:
		for p in C26Market.squad(c, id).players:
			twice += int(names.has(p.name))
			names[p.name] = true
	check(twice == 0, "no made-up name is used twice")
	var low: float = feeder.map(func(id): return C26Moves.eleven_average(C26Market.squad(c, id))).reduce(func(a, b): return a + b) / feeder.size()
	var two: Array = c.season.s.divisions[-1].teams
	var l2: float = two.map(func(id): return C26Moves.eleven_average(C26Market.squad(c, id))).reduce(func(a, b): return a + b) / two.size()
	check(low < l2 and low > l2 - 8.0, "they are a step below the last division (%.1f, %.1f)" % [low, l2])
	check(_clubs(c).all(func(id): return C26Market.squad(c, id).players.all(func(p): return C26Ages.age(p) >= 15 and C26Ages.age(p) <= 46)), "every player has an age")

	# A player changes clubs once a season at most.
	var seller := ""
	var index := -1
	for id in two:
		for i in C26Market.squad(c, id).players.size():
			if seller == "" and C26Market.stance(c, id, i).for_sale:
				seller = id
				index = i
	c.budget = 100000000
	var b := C26Market.buy(c, seller, index, 100000)
	var mine: Array = C26Market.squad(c, c.club).players
	check(b.ok and C26Market.settled(c, mine[-1]) and not C26Market.sell(c, mine.size() - 1).ok, "someone just bought can't be sold this season")
	c.offers = [{"season": c.season.s.label, "day": 0, "club": two[0], "player": b.name, "fee": 1000000, "replace": 0}]
	check(C26Market.answer_offer(c, true).is_empty(), "nor go for an offer")

	# Wages.
	c = C26Career.start(pack, club, 5, squads)
	var top: String = c.season.s.divisions[0].teams[0]
	var bill := C26Money.bill(c, club)
	var paid := C26Money.sponsors(c, club)
	check(bill > 10000 and paid > 0 and paid < bill and C26Money.sponsors(c, top) > 10 * paid, "wages of %s a week, sponsors %s; far more in the top division" % [C26Market.money(bill), C26Market.money(paid)])
	var had := c.budget
	C26Money.pay(c, 10)
	C26Money.pay(c, 10)
	check(c.budget == had - 10 * (bill - paid), "ten weeks' wages are paid, once")
	check(C26Money.to_come(c, club) == 42 * (bill - paid), "42 more to come")
	check(C26Money.prize(3, 24, 24) == 0 and C26Money.prize(3, 1, 24) == 23 * C26Money.PLACE[2], "prize money is for the place")
	c.budgets[top] = 1000
	C26Money.pay(c, 52)
	check(_clubs(c).all(func(id): return id == club or C26Market.budget_of(c, id) >= 0), "no computer club goes below nothing")
	c.budget = -500000
	check(C26Board.allowance(c) == 0 and C26Board.news(c).contains("WE OWE"), "a club in debt can't buy (%s)" % C26Board.news(c))
	Settings.set_value("teams", "wages", false)
	var off := C26Career.start(pack, club, 5, squads)
	had = off.budget
	C26Money.pay(off, 52)
	check(off.budget == had and C26Money.prize(3, 24, 24) == C26Market.season_income(3, 24, 24), "Wages OFF: as before")
	Settings.set_value("teams", "wages", true)

	# One player's summers.
	var young := {"name": "A.YOUNG", "position": 2, "born": C26Market.SEASON_YEAR - 18, "overall": 60, "skills": [150, 150, 150, 150, 150, 150, 150, 20]}
	var was := PlayerRating.of_dict(young)
	var value := C26Market.value(young)
	C26Ages.shift(young, 4, true)
	check(C26Ages.age(young) == 19 and PlayerRating.of_dict(young) == was + 4 and C26Market.value(young) > value and int(young.skills[4]) > 150, "four points better: his rating, skills and value")
	var r := RandomNumberGenerator.new()
	r.seed = 1
	var up := 0
	var down := 0
	var out := 0
	for i in 300:
		up += C26Ages.change(young, 18, false, 60.0, r)
		down += C26Ages.change({"name": "OLD", "position": 2, "overall": 70}, 35, false, 70.0, r)
		out += int(C26Ages.retires({"name": "OLD", "position": 2, "born": C26Market.SEASON_YEAR - 36}, r))
	check(up > 300 and down < -300, "the young get better, the old worse (%.1f, %.1f a summer)" % [up / 300.0, down / 300.0])
	check(out > 90 and out < 180 and not C26Ages.retires({"name": "X", "position": 2, "born": C26Market.SEASON_YEAR - 30}, r), "about half retire at 36, none at 30")

	check(PlayerAges.born("VIOREL VAN DINS", 23) == 1991 and PlayerAges.born("NOBODY AT ALL", 23) == 0, "real birth years: Van Dins 1991")
	# Not playing (owner, 19 Dec).
	var sits := 0
	var plays := 0
	for i in 300:
		plays += C26Ages.change({"name": "MID", "position": 2, "overall": 70}, 27, true, 70.0, r)
		sits += C26Ages.change({"name": "MID", "position": 2, "overall": 70}, 27, false, 70.0, r, true)
	check(sits < plays - 200, "he gets worse without games (%.1f a summer, %.1f with them)" % [sits / 300.0, plays / 300.0])
	c = C26Career.start(pack, club, 5, squads)
	c.season.s.pstats = {}
	var own: Array = C26Market.squad(c, club).players
	var before := {}
	for p in own:
		before[p.name] = [PlayerRating.of_dict(p), C26Market.value(p)]
		if int(p.shirt) <= 11:
			c.season.s.pstats["%s|%s" % [club, p.name]] = {"a": 20, "g": 0, "r": 1300}
	C26Ages.january(c)
	var fell := own.filter(func(p): return PlayerRating.of_dict(p) < before[p.name][0])
	check(fell.size() > 0 and fell.size() == c.rusty.players.size() and fell.all(func(p): return int(p.shirt) > 11 and C26Market.value(p) < before[p.name][1]),
		"January: %d who hadn't played lost a point and some value, nobody who had" % fell.size())
	c.season.s.day = 24
	check(String(C26View.summer_lines(c)[0]).begins_with("NOT PLAYING"), "and the news says so (%s)" % C26View.summer_lines(c)[0])

	# Two seasons.
	c = C26Career.start(pack, club, 5, squads)
	var n := _players(c)
	var ages := 0.0
	for season in 2:
		c.simulate_season()
		c.next_season()
	var risen: Array = c.summer.better
	check(not risen.is_empty() and risen.all(func(e): return int(e[2]) > int(e[1])) and C26View.summer_lines(c).any(func(t): return String(t).begins_with("IMPROVED: ")), "the news says who improved (%d)" % risen.size())
	check(_players(c) == n + int(c.abroad.net), "each who retires is replaced (%d players)" % n)
	check(_best(c), "the elevens are still the best")
	var moved := {}
	var again := 0
	for t in c.transfers:
		if not t.has("loan"):
			var key := "%s|%s|%s" % [t.season, t.player, t.from]
			again += int(moved.has(key))
			moved["%s|%s|%s" % [t.season, t.player, t.to]] = true
	check(again == 0 and c.transfers.size() > 50, "nobody was bought twice in a season (%d deals)" % c.transfers.size())
	var back := C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(C26Money.bill(back, club) == C26Money.bill(c, club) and int(back.wages.weeks) == int(c.wages.weeks) and C26Ages._clubs(back).size() == C26Ages._clubs(c).size(), "saved and loaded")

	# A career saved before all this.
	c = C26Career.start(pack, club, 5, squads)
	c.advance()
	var d: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	for k in ["wages", "sponsors", "summer"]:
		d.erase(k)
	d.squads = {club: d.squads[club]}
	var old := C26Career.from_dict(d)
	check(_best(old) and C26Ages._clubs(old).size() == C26Ages._clubs(c).size() and old.budget == c.budget, "an older career gets the squads and elevens, its money as it was")
	old.simulate_season()
	old.next_season()
	check(old.year == 2027 and old.history.size() == 1, "and plays on")

	# Off.
	Settings.set_value("teams", "ageing", false)
	c = C26Career.start(pack, club, 5, squads)
	var p0: Dictionary = C26Market.squad(c, top).players[0].duplicate(true)
	C26Ages.summer(c)
	check(C26Market.squad(c, top).players[0] == p0, "Players age OFF: nobody changes")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.PATH = real
	Settings.reread()
	print("AGES: %d checks, %d failures" % [checks, failures])
	quit()
