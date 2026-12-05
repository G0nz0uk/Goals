extends SceneTree
## The 2026/27 career's market additions (owner, 5 Dec): search, club budgets, bids and clubs
## that won't sell, prize money for league and cups, top scorers, injuries. Prints PASS/FAIL
## lines and "MARKET: n checks, m failures".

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
		print("MARKET: no 2026/27 pack installed, skipped")
		quit()
		return
	pids.sort()
	var pack := C26Pack.load_pack(pids[0])
	var squads := C26Squads.load_squads(pids[0])
	var c := C26Career.start(pack, "", 7, squads)
	var club: String = c.season.s.divisions[0].teams[c.season.s.divisions[0].teams.size() - 1]
	c = C26Career.start(pack, club, 7, squads)
	print("club ", c.name_of(club), " budget ", C26Market.money(c.budget))

	# Search: by club name and by player name.
	var other: String = c.season.s.divisions[0].teams[0] if c.season.s.divisions[0].teams[0] != club else c.season.s.divisions[0].teams[1]
	var by_club := C26Market.for_sale(c, -1, -1, c.name_of(other).left(5))
	check(not by_club.is_empty() and by_club.any(func(e): return e.club == other), "search by club name finds its players")
	var some: Dictionary = C26Market.squad(c, other).players[0]
	var by_name := C26Market.for_sale(c, -1, -1, String(some.name))
	check(by_name.any(func(e): return e.player.name == some.name), "search by player name")
	check(C26Market.for_sale(c, -1, -1, "ZZZQQQ").is_empty(), "search with no match is empty")

	# Every club has a budget.
	var all_budgets := true
	for d in c.season.s.divisions:
		for id in d.teams:
			if C26Market.budget_of(c, id) <= 0 and not C26Market.squad(c, id).is_empty():
				all_budgets = false
	check(all_budgets, "every club with a squad has a budget")

	# Bids: too low is turned down with the price; the asking price buys; stars of a stronger
	# club aren't for sale.
	c.budget = 2000000000
	var sold := false
	var refused_star := false
	var low_refused := false
	for d in c.season.s.divisions:
		for id in d.teams:
			if id == club:
				continue
			var sq := C26Market.squad(c, id)
			for i in sq.get("players", []).size():
				var st := C26Market.stance(c, id, i)
				if not st.for_sale and String(st.reason).contains("KEY PLAYER"):
					refused_star = true
				if st.for_sale and not sold and not low_refused:
					var r := C26Market.bid(c, id, i, 1000)
					low_refused = not r.ok and int(r.wanted) == int(st.asking)
			if low_refused and not sold:
				var sq2 := C26Market.squad(c, id)
				for i in sq2.players.size():
					var st2 := C26Market.stance(c, id, i)
					if st2.for_sale:
						var before := C26Market.budget_of(c, id)
						var r2 := C26Market.bid(c, id, i, int(st2.asking))
						sold = r2.ok
						check(r2.ok and C26Market.budget_of(c, id) == before + int(st2.asking), "the seller gets the fee")
						break
	check(low_refused, "a low bid is turned down with the asking price")
	check(sold, "a bid at the asking price buys")
	check(refused_star, "some stronger clubs won't sell their key players")

	# A season: scorers, injuries, prize money for every club.
	var budgets_before := {}
	for d in c.season.s.divisions:
		for id in d.teams:
			budgets_before[id] = C26Market.budget_of(c, id)
	var injured_seen := 0
	var guard := 0
	while not c.season.finished() and guard < 400:
		guard += 1
		var m := c.pending()
		if not m.is_empty():
			c.quick_player(m)
		else:
			c.advance()
		for id in c.injuries:
			injured_seen += c.injuries[id].size()
	var lead := c.top_scorers(String(c.season.s.divisions[0].name), 5)
	check(not lead.is_empty(), "the top division has top scorers")
	if not lead.is_empty():
		print("top scorer ", lead[0].name, " (", c.name_of(lead[0].club), ") ", lead[0].goals)
		check(int(lead[0].goals) >= 12 and int(lead[0].goals) <= 45, "the top scorer has a believable total (%d)" % int(lead[0].goals))
	for d in c.season.s.divisions:
		check(not c.top_scorers(String(d.name), 1).is_empty(), "top scorers in %s" % d.name)
	for id in c.season.s.cups:
		if id != "CS":
			check(not c.top_scorers(String(c.season.s.cups[id].name), 1).is_empty(), "top scorers in %s" % id)
	check(injured_seen > 0, "players get injured (%d injured-days seen)" % injured_seen)
	var champions: String = c.season.table(0)[0].team
	var fa_winner := C26Career._cup_winner(c.season.s.cups["FA"])
	var entry := c.next_season()
	check(entry.has("scorers") and not entry.scorers.is_empty(), "the season's history has its top scorers")
	check(c.injuries.is_empty(), "the summer heals everyone")
	check(C26Market.budget_of(c, champions) > int(budgets_before.get(champions, 0)), "the champions get prize money")
	if fa_winner != "" and budgets_before.has(fa_winner):
		check(C26Market.budget_of(c, fa_winner) >= int(budgets_before[fa_winner]) + 5000000, "the FA Cup winners get the cup's prize")

	# Injured players are left out of the match squad.
	var sq3 := C26Market.squad(c, other)
	var star_name := ""
	for p in sq3.players:
		if int(p.shirt) == 9:
			star_name = String(p.name)
	c.injuries[other] = {star_name: 3}
	var ms := C26Market.match_squad(c, other)
	var still_in: bool = ms.players.any(func(p): return String(p.name) == star_name and int(p.shirt) >= 1 and int(p.shirt) <= 11)
	check(star_name != "" and not still_in, "an injured player sits out the match")
	check(float(c.match_strength()[other]) < float(c.strength[other]), "an injured side is weaker")

	# Saved and loaded.
	var d2 := C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(d2.budgets.size() == c.budgets.size() and d2.injuries.has(other), "budgets and injuries are saved")
	print("MARKET: %d checks, %d failures" % [checks, failures])
	quit()
