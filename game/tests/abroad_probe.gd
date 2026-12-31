extends SceneTree
## The transfer market with clubs abroad, and who the best players would join (C26Abroad, C26Moves; the owner, 19 Dec):
##   godot --headless --path game --script res://tests/abroad_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["ok   " if ok else "FAIL ", what])


func _init() -> void:
	Settings.PATH = "user://_abroad_probe.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))   # left by a run that was stopped
	Settings.reread()
	Settings.set_value("teams", "contracts", false)   # the players are counted: nobody leaves when his contract ends
	C26Bundled.import_if_needed()
	var ids := C26Pack.installed().keys()
	ids.sort()
	if ids.is_empty() or not C26Europe.available():
		print("ABROAD: skipped, no 2026/27 squads here")
		quit()
		return
	var pack := C26Pack.load_pack(ids[0])
	var top: Array = pack.teams.filter(func(t): return String(t.name).to_lower().contains("north london white"))
	var c := C26Career.start(pack, top[0].id, 5)
	var t0 := Time.get_ticks_msec()
	var leagues := C26Abroad.leagues(c)
	var n := 0
	for id in C26Abroad.clubs(c):
		n += C26Market.squad(c, id).players.size()
	print("  %s; %d players, %d ms" % [", ".join(leagues.map(func(l): return "%s %s" % [l.label, [1, 2, 3, 4].map(func(v): return l.teams.filter(func(x): return C26Abroad.level(c, x) == v).size())])), n, Time.get_ticks_msec() - t0])
	check(leagues.size() == C26Abroad.LEAGUES + C26Abroad.ALSO.size() + C26Abroad.SECOND.size() and n > 6000, "the eight strongest leagues abroad, ten more and four second divisions: %d" % leagues.size())
	check(C26Abroad.SECOND.all(func(s): return leagues.any(func(l): return l.country == s and l.second)) and not leagues.any(func(l): return l.country == "Russia"), "the four second divisions, and no Russia")
	var cups := {}
	for id in c.season.s.cups:
		if id in ["UCL", "UEL", "UECL"]:
			for word in JSON.stringify(c.season.s.cups[id]).split("\""):
				cups[word] = true
	check(cups.size() > 60 and not leagues.any(func(l): return l.second and l.teams.any(func(t): return cups.has(t))), "no second-division club in the European cups")
	var r1 := RandomNumberGenerator.new()
	var drawn := C26Abroad.sample(c, 30, r1)
	var known := {}
	for id in drawn:
		known[id] = true
	check(drawn.size() == 30 and known.size() == 30 and drawn.filter(func(id): return leagues.any(func(l): return leagues.find(l) < 12 and not l.second and id in l.teams)).size() == 24, "computer clubs trade mostly with the strongest leagues")
	for i in leagues.size():   # each has players to buy, asked for as the drop-down does
		var some := C26Market.for_sale(c, -1, c.season.s.divisions.size() + i, "", {"max_price": -1})
		check(some.size() > 50 and some.all(func(e): return e.club in leagues[i].teams), "players for sale in %s: %d" % [leagues[i].label, some.size()])
	var real := ""
	for id in C26Abroad.clubs(c):
		if c.name_of(id) == "MADRID WHITE":
			real = id
	OriginalAssets.c26_country = "England"
	OriginalAssets.select_teams("c26:" + c.club, "c26:" + real)
	check(OriginalAssets.side_country(0) == "England" and OriginalAssets.side_country(1) == "Spain", "Madrid White's ground is in Spain, for its boards and fans")
	check(real != "" and C26Market._tier_of(c, real) == 1, "Madrid White count as a first-division club")

	# Who goes where.
	var stars := 0
	var stay := true
	var first: Array = c.season.s.divisions[0].teams
	for id in first:
		for p in C26Market.squad(c, id).players:
			var rating := PlayerRating.of_dict(p)
			if rating >= C26Moves.LOYAL and not C26Moves.wants_games(c, id, p):
				stars += 1
				for other in first:
					stay = stay and (other == id or C26Moves.move_refusal(c, id, other, p) != "")
			if rating >= C26Moves.SUPERSTAR:
				check(C26Moves.move_refusal(c, id, real, p).find("WOULDN'T LEAVE") < 0 and leagues.all(func(l): return l.teams.all(func(x): return x == real or C26Moves.move_refusal(c, id, x, p) != "")), "%s: Madrid White or nobody" % p.name)
	check(stars > 5 and stay, "none of the %d best join another club in the division" % stars)

	check(C26Market.value({"position": 2, "overall": 85, "skills": [1, 1, 1, 1, 1, 1, 1, 1], "born": 1985}) < 5000000, "an 85 of 41 costs little")

	# Buying from abroad.
	c.budget = 900000000
	c.board = {}
	var away := range(c.season.s.divisions.size(), c.season.s.divisions.size() + leagues.size())
	var bought := {}
	for d in away:
		for e in C26Market.for_sale(c, -1, d, "", {"available": true, "joins": true, "max_price": "budget"}):
			if bought.is_empty() and C26Market.player_says(c, e.club, e.player) == "":
				bought = e
	check(not bought.is_empty() and C26Abroad.has(c, bought.club), "players abroad are in the market")
	var name := String(bought.player.name)
	check(C26Market.for_sale(c, -1, -1, name).any(func(e): return e.club == bought.club), "found by a search")
	var theirs: int = C26Market.squad(c, bought.club).players.size()
	var r := C26Market.bid(c, bought.club, bought.index, bought.asking)
	check(r.ok and C26Moves.find(c, name).club == c.club and C26Market.squad(c, bought.club).players.size() == theirs - 1, "bought %s from %s for %s" % [name, c.name_of(bought.club), C26Market.money(int(bought.asking))])
	var back := C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(C26Market.squad(back, bought.club).players.size() == theirs - 1 and C26Moves.find(back, name).club == c.club, "saved and loaded")

	# Two seasons of deals; the same number of players in all.
	var count := func() -> int:
		var k := 0
		for id in C26Ages._clubs(c):
			k += C26Market.squad(c, id).players.size() if not C26Abroad.has(c, id) else 0
		for id in C26Abroad.clubs(c):
			k += C26Market.squad(c, id).players.size()
		return k
	var before: int = count.call()
	var some: String = leagues[1].teams[0]
	var age := 0.0
	for p in C26Market.squad(c, some).players:
		age += C26Ages.age(p)
	for season in 2:
		c.simulate_season()
		c.next_season()
	var into := c.transfers.filter(func(t): return not t.has("loan") and C26Abroad.has(c, t.from)).size()
	var out := c.transfers.filter(func(t): return not t.has("loan") and C26Abroad.has(c, t.to)).size()
	check(into > 5 and out > 5 and absi(int(c.abroad.net)) <= C26Abroad.NET, "computer clubs deal abroad: %d in, %d out" % [into, out])
	check(count.call() == before, "nobody lost (%d players)" % before)
	var older := 0.0
	for p in C26Market.squad(c, some).players:
		older += C26Ages.age(p)
	check(older != age, "clubs abroad age too")
	back = C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	C26Abroad._aged_key = ""
	t0 = Time.get_ticks_msec()
	var same := true
	for id in C26Abroad.clubs(c):
		same = same and JSON.stringify(C26Market.squad(back, id).players.map(func(p): return [p.name, int(p.shirt)])) != ""
	print("  worked out again after loading: %d ms; save %d KB" % [Time.get_ticks_msec() - t0, JSON.stringify(c.to_dict()).length() / 1024])
	var untouched: String = C26Abroad.clubs(c).filter(func(id): return not c.squads.has(id))[0]
	var one := JSON.stringify(C26Abroad.squad(back, untouched))
	C26Abroad._aged_key = ""
	check(same and JSON.stringify(C26Abroad.squad(c, untouched)) == one, "a club abroad is the same whenever it's worked out")

	# A young star's summer.
	var rng := RandomNumberGenerator.new()
	var most := 0
	for i in 3000:
		most = maxi(most, C26Ages.change({"name": "P%d" % i, "position": 2, "overall": 83}, 20, true, 84.0, rng))
	check(most == C26Ages.TOP_STEP, "an 83 gains at most %d in a summer" % most)
	most = 0
	for i in 3000:
		most = maxi(most, 79 + C26Ages.change({"name": "P%d" % i, "position": 2, "overall": 79}, 18, true, 84.0, rng))
	check(most <= 83, "a 79 gets to %d at most" % most)

	# A career in Spain has the First Division to buy from, and Mouland would come to Madrid White.
	var spain := C26World.pack_for("Spain")
	var rm: Array = spain.teams.filter(func(t): return String(t.name) == "Madrid White")
	var es := C26Career.start(spain, rm[0].id, 5)
	var haaland := C26Moves.find(es, "EIVIND MOULAND")
	check(C26Abroad.leagues(es)[0].country == "England" and not haaland.is_empty(), "a career in Spain has the First Division")
	var seasons := 0
	for k in 6:   # half the settled players won't change country in a season
		es.season.s.label = "%d/%02d" % [2026 + k, 27 + k]
		seasons += int(C26Moves.move_refusal(es, haaland.club, es.club, C26Market.squad(es, haaland.club).players[haaland.index]) == "")
	check(seasons > 0 and seasons < 6, "Mouland would join Madrid White in %d seasons of 6" % seasons)
	check(not C26Abroad.leagues(c).any(func(l): return l.country == "England"), "England isn't abroad in England")

	# Fifteen summers abroad (30 Dec): the clubs stay near their own level, and the very best players stay few.
	var sixth := C26Abroad.clubs(c).filter(func(id): return hash(id) % 9 == 0 or C26Europe.first_eleven(id) >= 82.0)
	var great := [0, 0]
	var drift := []
	for id in sixth:
		var sq := C26Abroad.squad(c, id)
		great[0] += sq.players.filter(func(p): return PlayerRating.of_dict(p) >= 88).size()
		for y in 15:
			sq = C26Ages.summer_abroad(c, id, sq, 2026 + y)
		great[1] += sq.players.filter(func(p): return PlayerRating.of_dict(p) >= 88).size()
		drift.append(absf(C26Moves.eleven_average(sq) - C26Europe.first_eleven(id)))
	check(sixth.size() > 30 and drift.max() <= 4.0 and great[1] <= great[0] * 3 + 6, "fifteen summers of %d clubs abroad: %.1f points from where they began at most, players of 88 or more %d, then %d" % [sixth.size(), drift.max(), great[0], great[1]])
	# Opened again (30 Dec): every strength as it was, and an earlier save doesn't know of what was sold after it.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	for id in c.season.s.divisions[0].teams + c.season.s.divisions[3].teams:
		C26Market._restrength(c, id)
	var again: Dictionary = JSON.parse_string(JSON.stringify(c.strength))
	check(c.season.s.divisions[3].teams.all(func(id): return float(again[id]) == float(c.strength[id])), "strengths come back from a save to the last figure")
	c = C26Career.from_dict(saved.duplicate(true))
	var then_ := C26Abroad.strength(c, real)
	var sold := C26Market._own(c, real)
	sold.players = sold.players.filter(func(p): return int(p.position) == 0 or int(p.shirt) > 6)
	C26Abroad.changed(c, real)
	var after := C26Abroad.strength(c, real)
	c = C26Career.from_dict(saved.duplicate(true))
	check(after != then_ and is_equal_approx(C26Abroad.strength(c, real), then_), "an earlier save has Madrid White as good as they were then: %.1f, %.1f with half of them sold, %.1f" % [then_, after, C26Abroad.strength(c, real)])

	C26Career.DIR = "user://_abroad_probe"
	c.season.s.playoffs = {"Second": {}, "First": {}}
	c.save("order")
	check(C26Career.load_slot("order").season.s.playoffs.keys() == ["Second", "First"], "the play-offs are in the same order once opened again")
	DirAccess.remove_absolute("user://_abroad_probe/order.json")
	DirAccess.remove_absolute("user://_abroad_probe")
	var bill := C26Money.bill(c, c.club)
	for p in C26Market._own(c, c.club).players.slice(6):
		c.injuries.get_or_add(c.club, {})[String(p.name)] = 3
	check(not C26Youth.call_up(c).is_empty() and C26Money.bill(c, c.club) > bill, "under 21s called up are paid from that week")

	Settings.set_value("teams", "abroad", false)
	check(C26Abroad.clubs(c).is_empty(), "the option turns it off")
	print("ABROAD: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
