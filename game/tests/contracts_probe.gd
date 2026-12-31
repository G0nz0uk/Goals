extends SceneTree
## Contracts (C26Contracts, 20 Dec): how long, what they do to the price, the summer's leavers, free players, your own
## offers and releases, many seasons of it, and a career without them as before.
##   godot --headless --path game --script res://tests/contracts_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


func _all(c: C26Career) -> Array:
	var out := []
	for id in C26Ages._clubs(c):
		for p in C26Market.squad(c, id).players:
			out.append([id, p])
	return out


func _init() -> void:
	Settings.PATH = "user://contracts_test_settings.cfg"   # never the player's own
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	C26Career.DIR = "user://contracts_test"
	if not "england-2026-27" in C26Pack.installed().keys():
		print("CONTRACTS: skipped, no English pack here")
		quit()
		return
	var pack := C26Pack.load_pack("england-2026-27")
	var squads := C26Squads.load_squads("england-2026-27")
	var club: String = pack.teams.filter(func(t): return t.name == "Humber Mariners")[0].id
	var c := C26Career.start(pack, club, 11, squads)
	var lengths := {}
	for e in _all(c):
		var n := C26Contracts.years(c, e[1])
		lengths[n] = int(lengths.get(n, 0)) + 1
		check(n >= 1 and n <= C26Contracts.most_years(e[1]), "%s: 1 to 5 years, fewer for an old man (%d)" % [e[1].name, n])
	check([1, 2, 3, 4, 5].all(func(n): return int(lengths.get(n, 0)) > 20), "all lengths: %s" % [lengths])
	check(c.free.size() == 12 * 7 and c.free.all(func(p): return not p.has("until")), "some free players at the start")
	# The price.
	var p: Dictionary = C26Market.squad(c, c.season.s.divisions[2].teams[0]).players[12].duplicate()
	var prices := []
	for n in [1, 2, 3, 4, 5]:
		p.until = c.year + n
		prices.append(C26Market.asking(p, C26Contracts.factor(c, c.season.s.divisions[2].teams[0], p)))
	check(prices[0] < prices[1] and prices[1] < prices[2] and prices[2] < prices[3] and prices[3] < prices[4], "more years, dearer: %s" % [prices])
	var day: int = c.season.s.day
	c.season.s.day = 25
	p.until = c.year + 3
	check(C26Contracts.factor(c, c.season.s.divisions[2].teams[0], p) > 1.2, "dearer in January")
	p.until = c.year + 1
	check(C26Contracts.factor(c, c.season.s.divisions[2].teams[0], p) < 0.5, "but cheap when he could soon go for nothing")
	var shut := 0
	var all := 0
	for id in c.season.s.divisions[1].teams:
		for q in C26Market.squad(c, id).players:
			if int(q.shirt) <= 11 and C26Contracts.years(c, q) > 1:
				all += 1
				shut += int(C26Contracts.january_refusal(c, id, q) != "")
	check(shut > all * 0.55 and shut < all, "most clubs won't sell their first team in mid-season: %d of %d" % [shut, all])
	c.season.s.day = day
	# Yours: a new contract.
	var mine: Array = C26Market._own(c, club).players
	var signed := 0
	for i in mine.size():
		var q: Dictionary = mine[i]
		var wage := C26Contracts.wage(c, club, q)
		var to := mini(int(q.until) + 1, c.year + 5)
		var had_until := int(q.until)
		var r := C26Contracts.offer(c, i, to)
		if not r.ok:
			check(String(r.error) != "", "or you're told why you can't")
			continue
		# He goes away to think about it (31 Dec), and answers on a match day.
		check(int(q.until) == had_until and C26Contracts.thinking(c, q) and int(q.thinking.due) - day in range(2, 5), "%s thinks about it first" % q.name)
		check(not C26Contracts.offer(c, i, to + 1).ok, "one offer at a time")
		C26Contracts.answers(c)
		check(C26Contracts.thinking(c, q), "no answer the same day")
		var kept: Dictionary = JSON.parse_string(JSON.stringify(q.thinking))   # as from a saved career
		q.thinking = kept
		c.season.s.day = int(kept.due)
		C26Contracts.answers(c)
		check(not q.has("thinking") and C26Contracts.answered(c).any(func(t): return t.contains(String(q.name).to_upper())), "%s answers, and the hub says so" % q.name)
		check(not C26Contracts.offer(c, i, to + 1).ok, "once a season")
		if int(q.until) == to:
			signed += 1
			check(C26Contracts.wage(c, club, q) >= wage and float(q.pay) >= 1.05, "%s: longer, and paid more" % q.name)
			check(int(r.wage) == C26Contracts.wage(c, club, q), "at the wage he was offered")
		else:
			check(int(q.until) == had_until and C26Contracts.said_no(c, q), "or he says no, and nothing changes")
			c.season.s.day = int(C26Market.WINDOWS[1][0])
			check(C26Contracts.contract_refusal(c, q, to) == "", "and can be asked again from January")
		c.season.s.day = day
	check(signed > mine.size() / 2, "most sign (%d of %d)" % [signed, mine.size()])
	# Asked again a season later he never takes less.
	for q in mine:
		if q.has("pay"):
			q.erase("talked")
			var pay := float(q.pay)
			q.pay = pay + 0.5
			q.erase("said_no")
			if C26Contracts.offer(c, mine.find(q), c.year + 5).ok:
				C26Contracts.answers(c, true)
				check(float(q.pay) >= pay + 0.5, "%s: no pay cut" % q.name)
			q.pay = pay
	# Letting one go.
	var n := mine.size()
	var name := String(mine[n - 1].name)
	var had := c.budget
	var cost := C26Contracts.release_cost(c, mine[n - 1])
	c.budget = maxi(c.budget, cost)
	had = c.budget
	check(C26Contracts.release(c, n - 1).ok and c.budget == had - cost and cost > 0 and C26Contracts.find(c, name) >= 0 and C26Market.squad(c, club).players.size() == n - 1, "a release costs part of his wages, and he is free")
	# A free player signs, the window shut too.
	c.season.s.day = 10
	var done := ""
	for i in c.free.size():
		if C26Contracts.free_refusal(c, c.free[i]) == "":
			var fee := C26Contracts.signing_fee(c, club, c.free[i])
			had = c.budget
			var r := C26Contracts.sign_free(c, i, 2)
			check(r.ok and c.budget == had - fee, "signed for his fee alone")
			done = String(r.name)
			break
	check(done != "" and C26Moves.find(c, done).club == club and C26Contracts.find(c, done) < 0, "and he is yours")
	var too_good := c.free.filter(func(q): return PlayerRating.of_dict(q) > C26Moves.eleven_average(C26Market.squad(c, club)) + 12)
	check(not too_good.is_empty() and C26Contracts.free_refusal(c, too_good[0]).contains("BIGGER CLUB"), "a much better one wants a bigger club")
	c.season.s.day = 0
	# Some real players share a name, in different clubs from the start.
	var shared := {}
	for e in _all(c):
		shared[String(e[1].name)] = int(shared.get(String(e[1].name), 0)) + 1
	# Seasons of it: the squads stay whole, nobody is in two places, the levels hold.
	var first := []
	var last := []
	for di in c.season.s.divisions.size():
		first.append(_level(c, di))
	for year in 5:
		c.simulate_season()
		# 20 Dec: full squads left Mouland (92) a whole season without a club.
		var idle := c.free.filter(func(q): return PlayerRating.of_dict(q) >= 80)
		check(idle.is_empty(), "nobody rated 80 goes a season without a club (%s)" % [idle.map(func(q): return q.name)])
		var ends := C26Contracts.ending_count(c)
		c.next_season()
		var names := {}
		for e in _all(c):
			names[String(e[1].name)] = int(names.get(String(e[1].name), 0)) + 1
			check(C26Contracts.years(c, e[1]) >= 1, "%s: nobody plays on without a contract" % e[1].name)
		for q in c.free:
			names[String(q.name)] = int(names.get(String(q.name), 0)) + 1
		var twice := names.keys().filter(func(x): return names[x] > int(shared.get(x, 1)))
		check(twice.is_empty(), "nobody twice (%s)" % [twice])
		var small := 99
		for id in C26Ages._clubs(c):
			var sq := C26Market.squad(c, id)
			small = mini(small, sq.players.size())
			var shirts := {}
			for q in sq.players:
				shirts[int(q.shirt)] = true
			check(range(1, 12).all(func(s): return shirts.has(s)) and sq.players.size() >= 16 and sq.players.size() <= 33, "%s: a whole eleven and 16 players (%d)" % [c.name_of(id), sq.players.size()])
			check(id == club or sq.players.filter(func(q): return int(q.position) == 0).size() >= 1, "%s: a keeper" % c.name_of(id))
		print("  %s: %d of yours ended, %d left; %d free; smallest squad %d" % [c.season.s.label, ends, c.summer.left.size(), c.free.size(), small])
		c = C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	for di in c.season.s.divisions.size():
		last.append(_level(c, di))
		check(absf(last[di] - first[di]) < 5.0, "%s: about as good as it was (%.1f, %.1f)" % [c.season.s.divisions[di].name, first[di], last[di]])
	check(c.transfers.any(func(t): return t.get("free", false)), "free transfers are in the list of deals")
	# Off, and careers from before: no contracts.
	Settings.set_value("teams", "contracts", false)
	var o := C26Career.start(pack, club, 11, squads)
	check(o.free.is_empty() and _all(o).all(func(e): return not e[1].has("until")) and C26Contracts.factor(o, club, C26Market.squad(o, club).players[0]) == 1.0, "off: none")
	Settings.set_value("teams", "contracts", true)
	o = C26Career.from_dict(JSON.parse_string(JSON.stringify(o.to_dict())))
	o.simulate_season()
	o.next_season()
	check(o.free.is_empty() and _all(o).all(func(e): return not e[1].has("until")), "and a career begun without them stays without them")
	# Another country's career has them too.
	for country in ["Spain"]:
		var w := C26World.pack_for(country)
		if w.is_empty():
			continue
		var f := C26Career.start(w, w.teams[0].id, 3)
		check(C26Contracts.has(f) and not C26Pyramid.has(f) and _all(f).all(func(e): return e[1].has("until")), "%s: contracts too" % country)
		f.simulate_season()
		check(f.next_season().errors.is_empty(), "%s: and a summer" % country)
	print("CONTRACTS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _level(c: C26Career, di: int) -> float:
	var x := 0.0
	for id in c.season.s.divisions[di].teams:
		x += C26Moves.eleven_average(C26Market.squad(c, id)) / c.season.s.divisions[di].teams.size()
	return x
