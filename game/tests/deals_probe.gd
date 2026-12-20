extends SceneTree
## Transfer talks (C26Deals; the owner, 20 Dec): your players listed for sale or loan draw bids over the window, turned-down
## clubs may come back with more, too dear draws nobody; your bids are answered the next day, with a price you can pay.
##   godot --headless --path game --script res://tests/deals_probe.gd
var checks := 0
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
	var seen := {"bids": 0, "loans": 0, "back": 0, "sold": 0, "lent": 0, "dear": 0, "under": 0}
	for seed in [3, 5, 8]:
		var c := C26Career.start(pack, id_of.call("Brentford"), seed, squads)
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
		C26Deals.toggle_list(c, _reserves(c)[0], false)
		c.save("deals")
		var again := C26Career.load_slot("deals")
		check(again.listed.size() == c.listed.size() and again.listed.size() > 0, "the lists are saved")
	print("DEALS: %s" % [seen])
	check(seen.bids >= 6 and seen.under >= 3 and seen.back >= 1 and seen.sold >= 1, "bids came in, under the price, and came back")
	check(seen.lent >= 1, "a loan asked for and made")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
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
		var paid := C26Deals.pay_their_price(c, name)
		check(paid.ok and C26Moves.find(c, name).club == c.club and cash - c.budget == int(said.wanted), "paid their price: %s" % paid.text)


## On the window's last day they answer at once.
func _deadline(c: C26Career) -> void:
	for e in C26Market.for_sale(c, -1, -1, "", {"available": true, "joins": true, "max_price": "budget"}):
		if int(e.player.shirt) > 11 and C26Market.player_says(c, e.club, e.player) == "" and C26Deals.waiting(c, String(e.player.name)).is_empty():
			var r := C26Deals.send(c, e.club, e.index, int(e.asking))
			check(r.ok and r.get("done", false) and C26Moves.find(c, String(e.player.name)).club == c.club, "deadline day: answered at once, %s" % r.text)
			return
