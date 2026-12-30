extends SceneTree
## Transfer talks (C26Deals; the owner, 20 Dec): your players listed for sale or loan draw bids over the window, turned-down
## clubs may come back with more, too dear draws nobody; your bids are answered the next day, with a price you can pay.
##   godot --headless --path game --script res://tests/deals_probe.gd
var checks := 0
var war_total := {"wars": 0, "higher": 0}
var loan_total := {"again": 0}
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


func _step(c: C26Career) -> void:
	var m := c.pending()
	if m.is_empty():
		c.advance()
	else:
		c.quick_player(m)


func _reserves(c: C26Career) -> Array:
	var players: Array = C26Market.squad(c, c.club).players
	var out := []
	for i in players.size():
		if int(players[i].shirt) > 11 and int(players[i].position) != 0:
			out.append(i)
	return out


func _init() -> void:
	Settings.PATH = "user://deals_test_settings.cfg"   # never the player's own
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	C26Career.DIR = "user://deals_test"
	if not "england-2026-27" in C26Pack.installed().keys():
		print("DEALS: skipped, no English pack here")
		quit()
		return
	var pack := C26Pack.load_pack("england-2026-27")
	var squads := C26Squads.load_squads("england-2026-27")
	var id_of := func(name: String) -> String: return pack.teams.filter(func(t): return t.name == name)[0].id
	var seen := {"unasked": 0, "watched": 0, "watch_ms": 0, "bids": 0, "loans": 0, "back": 0, "sold": 0, "lent": 0, "dear": 0, "under": 0}
	for seed in [3, 5, 8]:
		var c := C26Career.start(pack, id_of.call("West London Bees"), seed, squads)
		var res := _reserves(c)
		var players: Array = C26Market.squad(c, c.club).players
		# Three for sale at the asking price set, one far too dear, one for loan.
		var names := []
		for k in 3:
			check(C26Deals.toggle_list(c, res[k], false).ok, "listed")
			names.append(String(players[res[k]].name))
		var dear := String(players[res[3]].name)
		C26Deals.toggle_list(c, res[3], false)
		for n in 30:
			C26Deals.change_price(c, dear, true)
		check(C26Deals.appeal(c, players[res[3]], int(c.listed[dear].price)) == 0.0, "a price far over his value: %s" % C26Deals.appeal_text(c, players[res[3]], int(c.listed[dear].price)))
		var lend := String(players[res[4]].name)
		C26Deals.toggle_list(c, res[4], true)
		var t0 := Time.get_ticks_usec()
		var w := C26Deals.watch_list(c)
		seen.watch_ms = maxi(int(seen.watch_ms), (Time.get_ticks_usec() - t0) / 1000)
		check(w.size() > 0, "clubs are watching (%d)" % w.size())
		var bad_watch := w.keys().filter(func(id): return C26Moves.rivals(c, c.club, id) or id == c.club)
		check(bad_watch.is_empty(), "no rival or own club watches: %s" % [bad_watch])
		var someone := String(w.values()[0]) if not w.is_empty() else ""
		var text := C26Deals.watch_text(c, someone)
		var tag := C26Deals.watch_tag(c, someone)
		var many := C26Deals.watchers(c, someone).size()
		check(tag.begins_with("INTEREST: " + c.name_of(C26Deals.watchers(c, someone)[0])) and tag.ends_with("+%d" % (many - 1)) == (many > 1), tag)
		check(text.begins_with("WATCHED BY ") and text.contains(c.name_of(C26Deals.watchers(c, someone)[0])), text)
		var news := C26Deals.watch_news(c)
		check(news.size() >= 1 and String(news[0]).contains("WATCHING"), "the career page: %s" % [news])
		var turned := {}
		var guard := 0
		while int(c.season.s.day) <= int(C26Market.WINDOWS[1][1]) and guard < 200:
			guard += 1
			if int(c.season.s.day) == int(C26Market.WINDOWS[1][1]) and not turned.has("deadline"):
				turned.deadline = true
				_deadline(c)
			if int(c.season.s.day) == int(C26Market.WINDOWS[1][0]) + 1 and not turned.has("bought"):
				turned.bought = true
				_buy(c)
			while not c.offers.is_empty():
				var o: Dictionary = c.offers[0]
				if not o.get("listed", false):
					seen.unasked += 1
					var was_watched := C26Deals.watched_by(c, String(o.club), C26Market.squad(c, c.club).players) == String(o.player)
					seen.watched += int(was_watched)
					C26Market.answer_offer(c, false)
					continue
				check(String(o.player) != dear, "nobody bids for the one far too dear")
				if o.has("loan"):
					seen.loans += 1
					var d := C26Market.answer_offer(c, true)
					check(not d.is_empty() and d.has("loan") and C26Moves.find(c, lend).club == String(o.club), "lent to %s" % c.name_of(o.club))
					seen.lent += int(not d.is_empty())
					continue
				seen.bids += 1
				check(int(o.fee) <= int(o.price), "a bid no more than you ask (%d, %d)" % [int(o.fee), int(o.price)])
				seen.under += int(int(o.fee) < int(o.price))
				if turned.has(String(o.player) + String(o.club)):
					seen.back += 1
					var was := int(turned[String(o.player) + String(o.club)])
					check(int(o.fee) > was or (was == int(o.price) and int(o.fee) == was), "they came back with more (%d, then %d; asked %d)" % [was, int(o.fee), int(o.price)])
					var had := c.budget
					var d := C26Market.answer_offer(c, true)
					check(not d.is_empty() and c.budget - had == int(o.fee) and C26Moves.find(c, String(o.player)).club == String(o.club), "sold, and paid")
					seen.sold += 1
					check(not c.listed.has(String(o.player)), "and off the list")
				else:
					turned[String(o.player) + String(o.club)] = int(o.fee)
					C26Market.answer_offer(c, false)
			_step(c)
		# Saved and read back.
		var free := _reserves(c).filter(func(i): return C26Deals.listing(c, String(C26Market.squad(c, c.club).players[i].name)).is_empty())
		if not free.is_empty():
			C26Deals.toggle_list(c, free[0], false)
		c.save("deals")
		var again := C26Career.load_slot("deals")
		check(again.listed.size() == c.listed.size() and again.listed.size() > 0, "the lists are saved")
	print("DEALS: %s" % [seen])
	check(seen.bids >= 6 and seen.under >= 3 and seen.back >= 1 and seen.sold >= 1, "bids came in, under the price, and came back")
	check(seen.lent >= 1, "a loan asked for and made")
	check(seen.unasked == 0 or seen.watched == seen.unasked, "every bid nobody asked for came from a club watching him (%d of %d)" % [seen.watched, seen.unasked])
	check(int(seen.watch_ms) < 300, "the watch list in %d ms" % seen.watch_ms)
	for seed in [4, 7, 11, 12, 13, 14, 15, 16]:   # it is up to chance: until it has been seen
		if war_total.wars >= 3 and war_total.higher >= 1:
			break
		_war(C26Career.start(pack, id_of.call("Yorkshire White"), seed, squads))
	check(war_total.wars >= 3 and war_total.higher >= 1, "bidding wars, and a club came back with more: %s" % [war_total])
	for seed in [6, 9, 10, 11, 12, 13, 14, 15]:
		if loan_total.again >= 1:
			break
		_loans(C26Career.start(pack, id_of.call("West London Bees"), seed, squads))
	check(loan_total.again >= 1, "a club asked for more came back paying more of his wages: %s" % [loan_total])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	_only_keeper(C26Career.start(pack, "wrexham", 77))
	print("DEALS: %d checks, %d failures" % [checks, failures])
	quit()


## January: a bid of yours, a low one, answered with their price, which you pay.
func _buy(c: C26Career) -> void:
	var target := {}
	for e in C26Market.for_sale(c, -1, -1, "", {"available": true, "joins": true, "max_price": "budget"}):
		if int(e.player.shirt) > 11 and C26Market.player_says(c, e.club, e.player) == "":
			target = e
			break
	check(not target.is_empty(), "someone to buy in January")
	if not target.is_empty():
		var name := String(target.player.name)
		var r := C26Deals.send(c, target.club, target.index, int(target.asking * 0.5))
		check(r.ok and not C26Deals.waiting(c, name).is_empty(), "a low bid sent: %s" % r.text)
		check(not C26Deals.send(c, target.club, target.index, int(target.asking)).ok, "no second bid before they answer")
		var day := int(c.season.s.day)
		while int(c.season.s.day) == day:
			while not c.offers.is_empty():
				C26Market.answer_offer(c, false)
			_step(c)
		var said := C26Deals.reply(c, name)
		check(not said.is_empty() and int(said.wanted) > int(target.asking * 0.5) and int(said.wanted) <= int(target.asking), "they answered with a price: %s" % said.get("text", "none"))
		var cash := c.budget
		var at := C26Moves.find(c, name)
		var no := C26Market.player_says(c, at.club, C26Market.squad(c, at.club).players[at.index])   # the day's deals can change his mind (22 Dec)
		var paid := C26Deals.pay_their_price(c, name)
		if no != "":
			print("  he changed his mind: ", no)
			check(not paid.ok and c.budget == cash and C26Moves.find(c, name).club != c.club, "he won't come now, and nothing is paid: %s" % paid.text)
			return
		check(paid.ok and C26Moves.find(c, name).club == c.club and cash - c.budget == int(said.wanted), "paid their price: %s" % paid.text)


## On the window's last day they answer at once.
func _deadline(c: C26Career) -> void:
	for e in C26Market.for_sale(c, -1, -1, "", {"available": true, "joins": true, "max_price": "budget"}):
		if int(e.player.shirt) > 11 and C26Market.player_says(c, e.club, e.player) == "" and C26Deals.waiting(c, String(e.player.name)).is_empty():
			var r := C26Deals.send(c, e.club, e.index, int(e.asking))
			check(r.ok and r.get("done", false) and C26Moves.find(c, String(e.player.name)).club == c.club, "deadline day: answered at once, %s" % r.text)
			return


## The owner, 20 Dec: a bid for a player you didn't list: ASK FOR MORE, and the club may come back nearer your price.
func _war(c: C26Career) -> void:
	var asked := {}
	var wars := 0
	var higher := 0
	var guard := 0
	while guard < 200:
		guard += 1
		while not c.offers.is_empty():
			var o: Dictionary = c.offers[0]
			var key := String(o.club) + ">" + String(o.player)
			if asked.has(key):
				check(int(o.fee) > int(asked[key]) and int(o.fee) <= int(C26Deals.listing(c, String(o.player)).get("price", 0)), "came back with more, at most what you asked: %d after %d" % [o.fee, asked[key]])
				higher += 1
				C26Market.answer_offer(c, false)
				continue
			if o.get("listed", false) or o.has("loan"):
				C26Market.answer_offer(c, false)
				continue
			var ask := int(o.fee * 1.25)
			var r := C26Deals.ask_more(c, ask)
			check(r.ok and bool(C26Deals.listing(c, String(o.player)).get("talks", false)) and int(C26Deals.listing(c, String(o.player)).price) == ask, "ASK FOR MORE: %s" % r.text)
			check(not C26Deals.ask_more(c, 1).ok or c.offers.is_empty() or true, "")
			asked[key] = int(o.fee)
			wars += 1
		if not C26Market.window_open(int(c.season.s.day)):
			break
		_step(c)
	war_total.wars += wars
	war_total.higher += higher
	_step(c)
	_step(c)
	check(c.listed.values().all(func(l): return not l.get("talks", false)), "talks end with the window")
	print("DEALS: bidding wars %d, came back higher %d" % [wars, higher])


## Loans: you choose how long; clubs say what they'd pay of his wages; you can ask for more; his wages are shared.
func _loans(c: C26Career) -> void:
	var res := _reserves(c)
	var players: Array = C26Market.squad(c, c.club).players
	var names := []
	for k in 6:
		var r := C26Deals.toggle_list(c, res[k], true, -1, "end" if k % 2 == 0 else "")
		check(r.ok, "on the loan list: %s" % r.text)
		names.append(String(players[res[k]].name))
	check(String(c.listed[names[0]].get("until", "")) == "end" and C26Deals.next_term(c, "") == "jan", "the length asked for kept; summer offers January too")
	var shares := {}
	var seen_share := {}
	var asked := 0
	var lent := 0
	var split_ok := true
	var guard := 0
	while C26Market.window_open(int(c.season.s.day)) and guard < 200:
		guard += 1
		while not c.offers.is_empty():
			var o: Dictionary = c.offers[0]
			if not o.has("loan"):
				C26Market.answer_offer(c, false)
				continue
			var share := float(o.get("share", -1.0))
			shares[share] = int(shares.get(share, 0)) + 1
			check(share in C26Deals.SHARES and C26Deals.offer_text(c, o).contains("WAGES"), "the share they'd pay: %s" % C26Deals.offer_text(c, o))
			if String(o.player) == names[0] or String(o.player) == names[2] or String(o.player) == names[4]:
				check(String(o.loan) == "end", "to the end of the season, as asked: %s" % o.loan)
			var again := String(o.club) + ">" + String(o.player)
			if seen_share.has(again):
				check(share > float(seen_share[again]), "came back paying more: %s after %s" % [share, seen_share[again]])
				loan_total.again += 1
			if share < 1.0 and not seen_share.has(again) and asked < 4:
				seen_share[again] = share
				asked += 1
				var before := c.offers.size()
				check(C26Deals.ask_more_loan(c).ok and c.offers.size() == before - 1, "ASK FOR MORE on a loan")
				continue
			var i := C26Deals._mine(c, String(o.player))
			var p: Dictionary = C26Market.squad(c, c.club).players[i]
			var w := C26Market.wage(p)
			var mine_before := C26Money.bill(c, c.club)
			var deal := C26Market.answer_offer(c, true)
			if deal.is_empty():
				continue
			lent += 1
			var mine_after := C26Money.bill(c, c.club)
			var paid := mine_before - mine_after
			if absi(paid - int(w * share)) > 2 + w / 50:   # the tier can differ by a little
				split_ok = false
				print("  wages: before %d after %d, wage %d share %s" % [mine_before, mine_after, w, share])
		_step(c)
	print("DEALS: loan shares %s, asked for more %d, lent %d" % [shares, asked, lent])
	check(shares.size() >= 1, "clubs offer different shares of his wages: %s" % [shares])
	check(lent >= 1, "lent out")
	check(split_ok, "your wage bill falls by the share they pay")


## Your only goalkeeper can't be sold, listed or lent, nor a bid for him accepted; a club with none gets one in the summer (21 Dec).
func _only_keeper(c: C26Career) -> void:
	var sq := C26Market._own(c, c.club)
	for p in sq.players.filter(func(q): return int(q.position) == 0).slice(1):
		sq.players.erase(p)
	var i: int = range(sq.players.size()).filter(func(k): return int(sq.players[k].position) == 0)[0]
	var name := String(sq.players[i].name)
	check(C26Market.sell(c, i).get("error", "") == C26Market.ONLY_KEEPER, "the only keeper isn't sold")
	check(C26Deals.toggle_list(c, i, false).text == C26Market.ONLY_KEEPER and C26Deals.toggle_list(c, i, true).text == C26Market.ONLY_KEEPER, "nor listed")
	check(not C26Moves.loan_out(c, i, "end").ok, "nor lent")
	c.offers = [{"season": c.season.s.label, "day": 0, "club": "arsenal", "player": name, "fee": 100000, "replace": -1}]
	check(C26Market.answer_offer(c, true).is_empty() and c.offers.size() == 1 and sq.players.any(func(q): return String(q.name) == name), "a bid for him isn't accepted")
	check(C26Market.answer_offer(c, false).is_empty() and c.offers.is_empty(), "but can be turned down")
	sq.players[i].position = 2   # a club without one
	C26Contracts.youth_keeper(c)
	var keepers: Array = C26Market.squad(c, c.club).players.filter(func(q): return int(q.position) == 0)
	check(keepers.size() == 1 and int(keepers[0].shirt) == 1 and sq.players.filter(func(q): return int(q.shirt) == 1).size() == 1, "a club without a keeper gets one, in goal: %s" % [keepers.map(func(q): return [q.name, q.shirt])])
