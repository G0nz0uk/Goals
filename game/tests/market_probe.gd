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
	# Filters (owner, 6 Dec): rating, price, willing to sell, first eleven, sort.
	var all := C26Market.for_sale(c, -1, 0)
	var good := C26Market.for_sale(c, -1, 0, "", {"min_rating": 80})
	check(not good.is_empty() and good.size() < all.size() and good.all(func(e): return e.rating >= 80), "minimum rating filter (%d of %d)" % [good.size(), all.size()])
	var cheap := C26Market.for_sale(c, -1, 0, "", {"max_price": 5000000, "sort": "cheapest"})
	check(not cheap.is_empty() and cheap.all(func(e): return e.asking <= 5000000) and cheap[0].asking <= cheap[-1].asking, "maximum price, cheapest first")
	var afford := C26Market.for_sale(c, -1, 0, "", {"max_price": "budget"})
	check(afford.all(func(e): return e.asking <= c.budget), "within the budget")
	var willing := C26Market.for_sale(c, -1, 0, "", {"available": true})
	check(willing.size() < all.size() and willing.all(func(e): return C26Market.stance(c, e.club, e.index).for_sale), "only players their clubs will sell")
	var subs := C26Market.for_sale(c, -1, 0, "", {"eleven": 2})
	check(not subs.is_empty() and subs.all(func(e): return int(e.player.shirt) > 11 or int(e.player.shirt) < 1), "substitutes and reserves only")
	var best := C26Market.for_sale(c, -1, 0, "", {"sort": "rating"})
	check(best[0].rating >= best[-1].rating and best[0].rating == all.map(func(e): return e.rating).max(), "sorted by rating, best first")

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
	# Each result keeps its scorers with minutes and a man of the match (owner, 6 Dec).
	var played := C26View.fixtures(c).filter(func(f): return f.played)
	var with_squads := played.filter(func(f): return not c._eleven(f.home).is_empty() and not c._eleven(f.away).is_empty())
	var counts_ok := true
	var minutes_ok := true
	var added := 0
	var total_goals := 0
	for f in with_squads:
		var g: Array = f.goals
		if g.filter(func(e): return int(e[0]) == 0).size() != int(f.hg) or g.filter(func(e): return int(e[0]) == 1).size() != int(f.ag):
			counts_ok = false
		for e in g:
			total_goals += 1
			var mins := int(e[2])
			if mins < 1 or mins > (120 if f.et else 90) or (int(e[3]) > 0 and not mins in [45, 90, 105, 120]):
				minutes_ok = false
			if int(e[3]) > 0:
				added += 1
	check(with_squads.size() > 100 and counts_ok, "every result lists one scorer a goal (%d results)" % with_squads.size())
	check(minutes_ok, "goal minutes are 1-90 (1-120 after extra time), added time only at 45, 90, 105, 120")
	check(added > 0 and added < total_goals / 5, "some goals come in added time (%d of %d)" % [added, total_goals])
	check(with_squads.all(func(f): return f.motm.size() == 2), "every result has a man of the match")
	var sample: Dictionary = with_squads.filter(func(f): return int(f.hg) + int(f.ag) >= 2)[0]
	var line := C26View.details_line(sample)
	print("  ", C26View.score_line(c, sample), "
  ", line)
	check(line.contains("(") and line.contains("MOTM"), "a result shows its scorers with minutes and the man of the match")
	check(C26View.minute_text(90, 2) == "90+2" and C26View.scorer_name("HIRAM HANO") == "Hano" and C26View.scorer_name("R.CAMARIANI") == "Camariani"
		and C26View.scorer_name("VIOREL VAN DINS") == "Van Dins", "names and minutes are written as Hano(24), Suki(90+2)")
	var champions: String = c.season.table(0)[0].team
	var fa_winner := C26Career._cup_winner(c.season.s.cups["FA"])
	# Budgets just before the season's end (computer clubs spend during the season).
	for id in budgets_before:
		budgets_before[id] = C26Market.budget_of(c, id)
	var entry := c.next_season()
	check(entry.has("scorers") and not entry.scorers.is_empty(), "the season's history has its top scorers")
	check(c.injuries.is_empty(), "the summer heals everyone")
	# (Or they're at the most a club may keep over the summer.)
	check(C26Market.budget_of(c, champions) > int(budgets_before.get(champions, 0)) or C26Market.budget_of(c, champions) >= int(C26Market.squad_value(C26Market.squad(c, champions)) * C26Money.MOST_CASH * 0.95), "the champions get prize money")
	if fa_winner != "" and budgets_before.has(fa_winner):
		check(C26Market.budget_of(c, fa_winner) >= int(budgets_before[fa_winner]) + 5000000 or C26Market.budget_of(c, fa_winner) >= int(C26Market.squad_value(C26Market.squad(c, fa_winner)) * C26Money.MOST_CASH * 0.95), "the English Cup winners get the cup's prize")

	# Injured players are left out of the match squad.
	var sq3 := C26Market.squad(c, other)
	var star_name := String(sq3.players[C26Market.stars(sq3)[0]].name)
	c.injuries[other] = {star_name: 3}
	var ms := C26Market.match_squad(c, other)
	var still_in: bool = ms.players.any(func(p): return String(p.name) == star_name and int(p.shirt) >= 1 and int(p.shirt) <= 11)
	check(star_name != "" and not still_in, "an injured player sits out the match")
	check(float(c.match_strength()[other]) < float(c.strength[other]), "an injured side is weaker")

	# Saved and loaded.
	var d2 := C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(d2.budgets.size() == c.budgets.size() and d2.injuries.has(other), "budgets and injuries are saved")

	# Options "Career results" ORIGINAL (owner, 6 Dec): the original's formula (OriginalQuickResult)
	# for the matches nobody plays; a whole season still plays out to its end.
	var real_settings := Settings.PATH
	Settings.PATH = "user://market_probe_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))   # left by a run that was stopped
	Settings.reread()
	Settings.set_value("teams", "career_results", "original")
	var o := C26Career.start(pack, club, 11, squads)
	var f := o.figures_for(o.season.matches_on(1))
	check(f.size() >= 20 and f.values().all(func(v): return not v.is_empty()), "every club on a matchday has the original's figures (%d)" % f.size())
	o.simulate_season()
	var goals := 0
	var games := 0
	for rd in o.season.s.divisions[0].rounds:
		for m in rd.matches:
			goals += int(m.hg) + int(m.ag)
			games += 1
	var per_game := float(goals) / maxf(games, 1)
	check(o.season.finished() and games == 380, "a season with the original's results plays out (%d games)" % games)
	check(per_game > 0.5 and per_game < 6.0, "the original's results give %.2f goals a game" % per_game)
	print("original results: %.2f goals a game in the First Division, champions %s" % [per_game, o.name_of(o.season.table(0)[0].team)])
	Settings.set_value("teams", "career_results", "v2")
	check(o.figures_for(o.season.matches_on(1)).is_empty(), "v2 results need no figures")

	# Computer clubs trade among themselves in the windows (Settings teams/computer_transfers).
	var cpu: Array = o.transfers.filter(func(t): return t.from != o.club and t.to != o.club)
	var summer := cpu.filter(func(t): return int(t.day) <= 3).size()
	var january := cpu.filter(func(t): return int(t.day) >= 24 and int(t.day) <= 28).size()
	print("computer deals in a season: %d (summer %d, January %d)" % [cpu.size(), summer, january])
	check(summer > 0 and january > 0 and summer + january == cpu.size(), "computer clubs buy and sell in both windows, and only then")
	var sizes_ok := true
	for d in o.season.s.divisions:
		for id in d.teams:
			var n: int = C26Market.squad(o, id).get("players", []).size()
			if n > 0 and (n < C26Market.MIN_SQUAD or n > C26Market.MAX_SQUAD):
				sizes_ok = false
	check(sizes_ok, "squads stay between %d and %d players" % [C26Market.MIN_SQUAD, C26Market.MAX_SQUAD])
	var t0: Dictionary = cpu[0] if not cpu.is_empty() else {}
	check(not t0.is_empty() and C26Market.squad(o, t0.to).players.any(func(p): return String(p.name) == String(t0.player)) or cpu.size() > 1,
		"a bought player is in his new squad")
	check(not o.transfers.any(func(t): return (t.from == o.club or t.to == o.club)), "the player's club is left alone")
	var replay := C26Career.from_dict(JSON.parse_string(JSON.stringify(C26Career.start(pack, club, 11, squads).to_dict())))
	replay.run_to_next()
	var again := C26Career.start(pack, club, 11, squads)
	again.run_to_next()
	check(JSON.stringify(replay.transfers) == JSON.stringify(again.transfers), "the same deals from a saved career")
	Settings.set_value("teams", "computer_transfers", false)
	var none := C26Career.start(pack, club, 11, squads)
	none.run_to_next()
	check(none.transfers.all(func(t): return t.get("free", false)), "Computer transfers OFF: nobody is bought or sold (free players still find clubs)")

	# The team editor's and CSV edits start a new career (Settings teams/career_edits).
	var real_edits := Teams.EDITS
	Teams.EDITS = "user://market_probe_edits.json"
	Teams.reread()
	var team_def: Dictionary = pack.teams.filter(func(t): return t.id == other)[0]
	var key := C26Teams.file_for(team_def.division) + ":" + C26Teams.team_name(team_def, squads[other])
	Teams.pack().teams[key] = {"manager": "A. Tester", "players": {"0": {"name": "EDITED KEEPER", "skills": [200, 200, 200, 200, 200, 200, 200, 200]}}}
	var plain := C26Career.start(pack, club, 11, squads)
	var ed := C26Career.start(pack, club, 11, squads)   # career_edits is on by default
	check(Teams.find(key) != null and Teams.find(key).players[0].name == "EDITED KEEPER", "the edit is found under the club's list name")
	Settings.set_value("teams", "career_edits", false)
	plain = C26Career.start(pack, club, 11, squads)
	Settings.set_value("teams", "career_edits", true)
	var sq_ed := C26Market.squad(ed, other)
	check(String(sq_ed.players[0].name) == "EDITED KEEPER" and String(sq_ed.manager) == "A. Tester", "an edited club starts the career with its edits")
	check(String(C26Market.squad(plain, other).players[0].name) != "EDITED KEEPER", "Edited squads OFF: the imported squad")
	check(float(ed.strength[other]) > float(plain.strength[other]), "the edited skills raise the club's strength (%.1f from %.1f)" % [float(ed.strength[other]), float(plain.strength[other])])
	check(C26Squads.to_team(sq_ed).players[0].skills[0] == 200, "the match team has the edited skills")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Teams.EDITS))
	Teams.EDITS = real_edits
	Teams.reread()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.PATH = real_settings
	Settings.reread()
	# Offers for the player's players (C26Market.make_offer, 7 Dec): at a strong club, some club
	# bids within a few window days; accepting moves the player and pays the fee; turning it down
	# stops that club asking again for him this window.
	var strong: Array = c.season.s.divisions[0].teams.duplicate()
	strong.sort_custom(func(a, b): return c.strength[a] > c.strength[b])
	var oc: C26Career = C26Career.start(pack, strong[0], 1, squads)
	var offer := {}
	for seed in range(1, 60):
		oc.rng.seed = seed
		for day in 4:
			oc.season.s.day = day
			offer = C26Market.make_offer(oc)
			if not offer.is_empty():
				break
		if not offer.is_empty():
			break
	check(not offer.is_empty() and offer.club != oc.club and offer.fee > 0, "a club bids for one of the player's players (%s)" % [offer])
	if not offer.is_empty():
		check(C26Market.make_offer(oc).is_empty(), "one offer at a time")
		var copy := C26Career.from_dict(oc.to_dict().duplicate(true))
		var before := copy.budget
		var deal := C26Market.answer_offer(copy, true)
		var gone: bool = not C26Market.squad(copy, copy.club).players.any(func(p): return p.name == offer.player)
		var there: bool = C26Market.squad(copy, offer.club).players.any(func(p): return p.name == offer.player)
		check(not deal.is_empty() and gone and there and copy.budget == before + int(offer.fee), "accepted: he goes, the fee comes in")
		C26Market.answer_offer(oc, false)
		check(oc.offers.is_empty() and (oc.refused.values()[0] as Array).has("%s>%s" % [offer.club, offer.player]), "turned down: remembered for the window")
	print("MARKET: %d checks, %d failures" % [checks, failures])
	quit()
