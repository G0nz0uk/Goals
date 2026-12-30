class_name C26Deals
extends RefCounted
## v2 (owner, 20 Dec): "when I highlighted a player and clicked sell or loan out they instantly went to another club this would
## not happen in real life ... you would put them up for loan or sell and then wait during the transfer window if another team
## wants them, it could take weeks or not happen at all as other teams are not interested as they are too expensive. when you
## put them up for sale you should be able to see what they are worth and what you want for them so higher or lower. some clubs
## will be lower and you can deny it and they then might come back with a better bid close to what you want ... the same works
## if I bid for a player too."
##
## Your players: SELL puts one on the transfer list at an asking price you set (his value x LIST_FIRST to begin with), LOAN OUT on
## the loan list. On each window day a listed player draws a bid with chance INTEREST, less the dearer he is over his value (none
## at NOBODY times it); a bid is DOWN_LOW to DOWN_HIGH of his value, never over your price. Turned down, the club comes back a day
## or two later (BACK_CHANCE, less when its bid was far off) with more, nearer your price, up to ROUNDS bids, or gives up. A loan
## list draws requests from clubs he'd play for. Offers wait in C26Career.offers, one for each player at most, with the computer clubs' own bids.
##
## Your bids: sent, the club answers after the day's matches (at once on the window's last day): C26Market.bid's answer. Turned down for
## the fee, they name what they'd take (between your bid and their asking price, never under their least); ACCEPT THEIR PRICE
## takes it at once. Loans in stay as they were. Option teams/negotiation (off: deals at once, as before). v2's figures.
const LIST_FIRST := 1.1
const INTEREST := 0.5
const NOBODY := 1.6
const DOWN_LOW := 0.7
const DOWN_HIGH := 1.0
const BACK_CHANCE := 0.65
const ROUNDS := 3
const LOAN_INTEREST := 0.4
## v2 (owner, 20 Dec, after trying 1.3.12: "you should recommend a value and I should be able to set it ... if someone bids for a
## player not up for sale you can have a bidding war with them ... loans ... they should pay the wages or some of them or none at
## all so that should be bid on"): what a borrowing club pays of his wages (p.loan.share; C26Money._sum), and how likely it is
## to come back paying more when you ask (ASK_MORE_LOAN).
const SHARES := [0.0, 0.5, 1.0]
const ASK_MORE_LOAN := 0.55


static func on() -> bool:
	return bool(Settings.get_value("teams", "negotiation"))


static func _r(c: C26Career, what: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["deals", what, c.season.s.label, int(c.season.s.day), str(c.rng.seed)])
	return r


static func _round(fee: float) -> int:
	var step := 100000 if fee >= 1000000.0 else (10000 if fee >= 50000.0 else 1000)
	return maxi(int(fee / step) * step, step)


static func _mine(c: C26Career, name: String) -> int:
	var players: Array = C26Market.squad(c, c.club).get("players", [])
	for i in players.size():
		if String(players[i].name) == name:
			return i
	return -1


# ---- your players, listed ----

static func listing(c: C26Career, name: String) -> Dictionary:
	return c.listed.get(name, {})


## Not for sale at any price (owner, 22 Dec: "I should have the option to block any bids on my players and set to not for sale at any
## price"): no club bids for him or asks to borrow him, and those watching him look elsewhere, until you say otherwise.
static func is_kept(c: C26Career, name: String) -> bool:
	return name in c.kept


const YOUTH_FIRST := "HE'S FROM THE UNDER 21s: KEEP HIM IN THE SQUAD FIRST"
static func _is_youth(c: C26Career, name: String) -> bool:
	var i := _mine(c, name)
	return i >= 0 and C26Youth.is_youth(C26Market.squad(c, c.club).players[i])


## Blocks bids for him, or lets them come again. Blocked, he comes off the lists and any offer for him is turned down. {ok, text}.
static func keep(c: C26Career, name: String) -> Dictionary:
	if _is_youth(c, name):
		return {"ok": false, "text": YOUTH_FIRST}
	if is_kept(c, name):
		c.kept.erase(name)
		return {"ok": true, "text": "CLUBS MAY BID FOR %s AGAIN" % name}
	var i := _mine(c, name)
	if i < 0 or C26Moves.on_loan(C26Market.squad(c, c.club).players[i]):
		return {"ok": false, "text": "HE ISN'T YOURS TO SELL"}
	c.kept.append(name)
	c.listed.erase(name)
	c.offers = c.offers.filter(func(o): return String(o.player) != name)
	return {"ok": true, "text": "%s IS NOT FOR SALE AT ANY PRICE: NO CLUB WILL BID" % name}


## What he'd fetch: his value, less for a contract near its end (C26Contracts.factor).
static func worth(c: C26Career, p: Dictionary) -> int:
	return _round(C26Market.value(p) * C26Contracts.factor(c, c.club, p))


static func worth_text(c: C26Career, p: Dictionary) -> String:
	var w := worth(c, p)
	return "WORTH %s" % C26Market.money(w) + ("" if w >= C26Market.value(p) else " WITH HIS CONTRACT NEAR ITS END (%s WITH A LONGER ONE)" % C26Market.money(C26Market.value(p)))


## The price recommended: what he's worth.
static func first_price(p: Dictionary, c: C26Career) -> int:
	return worth(c, p)


## Puts him on the list (loan: the loan list), or takes him off if he's on it. {ok, text}.
## price: your asking price (-1: what he's worth); until for a loan: "jan", "end" or "" for either.
static func toggle_list(c: C26Career, index: int, loan: bool, price := -1, until := "") -> Dictionary:
	var players: Array = C26Market.squad(c, c.club).get("players", [])
	if index < 0 or index >= players.size():
		return {"ok": false, "text": "CHOOSE A PLAYER FIRST"}
	var p: Dictionary = players[index]
	var name := String(p.name)
	var was := listing(c, name)
	if not was.is_empty() and bool(was.get("loan", false)) == loan:
		c.listed.erase(name)
		c.offers = c.offers.filter(func(o): return String(o.player) != name or not o.get("listed", false))
		return {"ok": true, "text": "%s IS OFF THE %s LIST" % [name, "LOAN" if loan else "TRANSFER"]}
	if C26Youth.is_youth(p):
		return {"ok": false, "text": YOUTH_FIRST}
	if C26Moves.on_loan(p):
		return {"ok": false, "text": "HE'S ON LOAN FROM %s" % c.name_of(String(p.loan.from))}
	if not loan and C26Market.settled(c, p):
		return {"ok": false, "text": "HE ONLY JOINED %s: SELL HIM NEXT %s, OR LEND HIM OUT" % ["THIS SEASON" if String(p.get("moved", "")) == String(c.season.s.label) else "LAST JANUARY", "JANUARY" if bool(p.get("moved_jan", false)) else "SUMMER"]}
	if C26Market.only_keeper(c, name):
		return {"ok": false, "text": C26Market.ONLY_KEEPER}
	if loan and int(p.shirt) >= 1 and int(p.shirt) <= 11:
		return {"ok": false, "text": "TAKE HIM OUT OF THE FIRST ELEVEN FIRST"}
	c.kept.erase(name)   # listed: for sale after all
	c.listed[name] = {"loan": loan, "price": 0 if loan else (price if price > 0 else first_price(p, c)), "rounds": {}}
	if loan and until != "":
		c.listed[name].until = until
	var when := "" if C26Market.window_open(int(c.season.s.day)) else ": CLUBS CAN BID WHEN THE WINDOW OPENS"
	if loan:
		return {"ok": true, "text": "%s IS ON THE LOAN LIST%s%s" % [name, " " + until_text(until) if until != "" else "", when]}
	return {"ok": true, "text": "%s IS ON THE TRANSFER LIST AT %s%s" % [name, C26Market.money(int(c.listed[name].price)), when]}


## Your asking price up or down a step (5% of his value).
static func change_price(c: C26Career, name: String, up: bool) -> void:
	var l := listing(c, name)
	var i := _mine(c, name)
	if l.is_empty() or bool(l.get("loan", false)) or i < 0:
		return
	l.price = stepped(c, C26Market.squad(c, c.club).players[i], int(l.price), up)


## The loan lengths you can ask for, in turn: either, to January (summer window only), to the season's end.
static func next_term(c: C26Career, until: String) -> String:
	var order := ["", "jan", "end"] if C26Market.window_of(int(c.season.s.day)) != 1 else ["", "end"]
	var i := order.find(until)
	return order[(i + 1) % order.size()]


static func until_text(until: String) -> String:
	return {"": "FOR HALF A SEASON OR A SEASON", "jan": "TO JANUARY", "end": "TO THE END OF THE SEASON"}.get(until, "")


## A price a step (5% of what he's worth) up or down.
static func stepped(c: C26Career, p: Dictionary, price: int, up: bool) -> int:
	var step := maxi(_round(worth(c, p) * 0.05), 1000)
	return maxi(price + (step if up else -step), step)


## Bids in talks (ASK FOR MORE on a bid for a player not listed) end with the window.
static func _close_talks(c: C26Career) -> void:
	for name in c.listed.keys():
		if bool(c.listed[name].get("talks", false)):
			c.listed.erase(name)
		else:
			c.listed[name].erase("asked")   # a new window, a fresh start


## You ask the club whose bid stands first for more: price for a sale. The bid is turned down; the club may come back with more,
## and others watching him may bid too (day()). {ok, text}.
static func ask_more(c: C26Career, price: int) -> Dictionary:
	if c.offers.is_empty():
		return {"ok": false, "text": "NO OFFER TO ANSWER"}
	var o: Dictionary = c.offers[0]
	var name := String(o.player)
	if o.has("loan"):
		return ask_more_loan(c)
	if price <= int(o.fee):
		return {"ok": false, "text": "ASK FOR MORE THAN THEY BID (%s)" % C26Market.money(int(o.fee))}
	c.offers.pop_front()
	var l := listing(c, name)
	if l.is_empty():
		l = {"loan": false, "price": price, "rounds": {}, "talks": true}
		c.listed[name] = l
	l.price = price
	o.price = price
	o.listed = true
	answer(c, o, false)
	return {"ok": true, "text": "YOU TOLD %s YOU WANT %s FOR %s" % [c.name_of(o.club), C26Market.money(price), name]}


## You ask the borrowing club to pay more of his wages. It may come back with that tomorrow, or go.
static func ask_more_loan(c: C26Career) -> Dictionary:
	var o: Dictionary = c.offers.pop_front()
	var name := String(o.player)
	var share := float(o.get("share", 1.0))
	var l := listing(c, name)
	if share >= 1.0 or l.is_empty():
		return {"ok": false, "text": "THEY ALREADY PAY ALL HIS WAGES"}
	l.asked = l.get("asked", []) + [String(o.club)]   # it won't come back with the same again
	var r := _r(c, "loanmore:%s:%s" % [o.club, name])
	if r.randf() < ASK_MORE_LOAN:
		l.back_loan = {"club": o.club, "until": o.loan, "share": minf(share + 0.5, 1.0), "day": int(c.season.s.day) + 1}
	return {"ok": true, "text": "YOU ASKED %s TO PAY MORE OF %s'S WAGES" % [c.name_of(o.club), name]}


## How likely a bid is today, 0 to 1, for the page: by price over value.
static func appeal(c: C26Career, p: Dictionary, price: int) -> float:
	var ratio := float(price) / maxf(float(C26Market.value(p)) * C26Contracts.factor(c, c.club, p), 1.0)
	return clampf((NOBODY - ratio) / (NOBODY - 1.0), 0.0, 1.3)


static func appeal_text(c: C26Career, p: Dictionary, price: int) -> String:
	var a := appeal(c, p, price)
	return "CLUBS WILL BE KEEN" if a > 1.0 else ("A FAIR PRICE" if a > 0.7 else ("ON THE DEAR SIDE" if a > 0.3 else ("TOO DEAR: FEW WILL BID" if a > 0.0 else "FAR TOO DEAR: NOBODY WILL BID")))


## Clubs that could take him: [id], best first for nothing in particular (the day's draw picks).
static func _takers(c: C26Career, p: Dictionary, fee: int, loan: bool) -> Array:
	var out := []
	var clubs := []
	for d in c.season.s.divisions:
		clubs.append_array(d.teams)
	if not loan:
		clubs.append_array(C26Abroad.clubs(c))
	var rating := PlayerRating.of_dict(p)
	for id in clubs:
		if id == c.club or C26Pyramid.amateur(c, id):
			continue
		var sq := C26Market.squad(c, id)
		if sq.get("players", []).is_empty() or sq.players.size() >= C26Market.MAX_SQUAD:
			continue
		if not loan and C26Market.budget_of(c, id) - C26Money.to_come(c, id) < fee:
			continue
		if C26Moves.rival_sale(c, c.club, id, p) != "" or C26Moves.move_refusal(c, c.club, id, p, true) != "":
			continue
		var level := C26Moves.eleven_average(sq)
		if rating < level - (4.0 if loan else 6.0) or (loan and rating > level + 8.0):
			continue   # no use to them (lent: a man far too good for them wouldn't go there)
		if sq.players.any(func(q): return String(q.name) == String(p.name)):
			continue
		out.append(id)
	return out


## The day's bids for listed players (C26Career._market_day, before the computer clubs' own).
static func day(c: C26Career) -> void:
	if not on() or c.club == "":
		return
	var d := int(c.season.s.day)
	_answers(c)
	if not C26Market.window_open(d):
		_close_talks(c)
		return
	var asked := c.offers.map(func(o): return String(o.player))
	var r := _r(c, "listed")
	var names: Array = c.listed.keys()
	names.sort()
	# A club that said it would come back, first.
	for name in names:
		var l: Dictionary = c.listed[name]
		var back: Dictionary = l.get("back", {})
		if not back.is_empty() and int(back.day) <= d:
			l.erase("back")
			var i := _mine(c, name)
			if i >= 0 and _takers(c, C26Market.squad(c, c.club).players[i], int(back.fee), false).has(String(back.club)):
				c.offers.append({"season": c.season.s.label, "day": d, "club": back.club, "player": name, "fee": int(back.fee), "replace": -1, "listed": true, "price": int(l.price)})
				asked.append(name)
		var more: Dictionary = l.get("back_loan", {})
		if not more.is_empty() and int(more.day) <= d:
			l.erase("back_loan")
			c.offers.append({"season": c.season.s.label, "day": d, "club": more.club, "player": name, "fee": 0, "replace": -1, "listed": true, "loan": more.until, "share": float(more.share)})
			asked.append(name)
	for name in names:
		if name in asked:
			continue   # one offer for him at a time
		var l: Dictionary = c.listed[name]
		var i := _mine(c, name)
		if i < 0:
			c.listed.erase(name)
			continue
		var p: Dictionary = C26Market.squad(c, c.club).players[i]
		if bool(l.get("loan", false)):
			if r.randf() >= LOAN_INTEREST:
				continue
			var takers := _takers(c, p, 0, true).filter(func(t): return not t in l.get("asked", []))
			if takers.is_empty():
				continue
			var until := "jan" if C26Market.window_of(d) == 0 and r.randf() < 0.4 else "end"
			if String(l.get("until", "")) == "end" or String(l.get("until", "")) == "jan" and C26Market.window_of(d) == 0:
				until = String(l.until)   # the length you asked for
			var id: String = takers[r.randi() % takers.size()]
			# What they'd pay of his wages: more for one who'd play a lot for them.
			var above := PlayerRating.of_dict(p) - C26Moves.eleven_average(C26Market.squad(c, id))
			var k := clampi(int(r.randi_range(0, 1) + (1 if above > 2.0 else 0) - (1 if above < -2.0 else 0)), 0, SHARES.size() - 1)
			c.offers.append({"season": c.season.s.label, "day": d, "club": id, "player": name, "fee": 0, "replace": -1, "listed": true, "loan": until, "share": float(SHARES[k])})
			continue
		if r.randf() >= INTEREST * minf(appeal(c, p, int(l.price)), 1.0):
			continue
		var worth := C26Market.value(p) * C26Contracts.factor(c, c.club, p)
		var fee := mini(_round(worth * r.randf_range(DOWN_LOW, DOWN_HIGH)), int(l.price))
		var takers := _takers(c, p, fee, false).filter(func(id): return not String(id) in (l.rounds as Dictionary) or int(l.rounds[id]) < ROUNDS)
		if takers.is_empty():
			continue
		var keen := takers.filter(func(t): return watch_list(c).get(t, "") == name)
		var id: String = keen[r.randi() % keen.size()] if not keen.is_empty() and r.randf() < 0.7 else takers[r.randi() % takers.size()]   # the clubs watching him first
		var last: Dictionary = l.get("last", {})
		if last.has(id):
			fee = mini(maxi(fee, _round(int(last[id]) * 1.08)), int(l.price))   # a club turned down before bids more, not less
		c.offers.append({"season": c.season.s.label, "day": d, "club": id, "player": name, "fee": fee, "replace": -1, "listed": true, "price": int(l.price)})


## Your answer to a listed player's offer (C26Market.answer_offer hands it on). Returns the deal, or {}.
static func answer(c: C26Career, o: Dictionary, accept: bool) -> Dictionary:
	var name := String(o.player)
	var l := listing(c, name)
	var i := _mine(c, name)
	if accept:
		if i < 0:
			return {}
		var deal := {}
		if o.has("loan"):
			deal = _lend(c, i, String(o.club), String(o.loan), int(o.fee), float(o.get("share", 1.0)))
		else:
			deal = C26Market._computer_move(c, c.club, name, String(o.club), int(o.fee))
		if not deal.is_empty():
			c.listed.erase(name)
		return deal
	if l.is_empty() or o.has("loan"):
		return {}
	var rounds: Dictionary = l.get("rounds", {})
	var n := int(rounds.get(String(o.club), 0)) + 1
	rounds[String(o.club)] = n
	l.rounds = rounds
	var last: Dictionary = l.get("last", {})
	last[String(o.club)] = int(o.fee)
	l.last = last
	var price := int(l.price)
	var close := float(o.fee) / maxf(float(price), 1.0)
	var r := _r(c, "back:%s:%s:%d" % [o.club, name, n])
	if n < ROUNDS and r.randf() < BACK_CHANCE * clampf(close * 1.2 - 0.2, 0.2, 1.0):
		var more := int(o.fee) + (price - int(o.fee)) * r.randf_range(0.35, 1.0)
		var when := int(c.season.s.day) + 1 + int(r.randf() < 0.4)
		if not C26Market.window_open(when):
			when = int(c.season.s.day) + 1   # before the window shuts
		l.back = {"club": o.club, "fee": mini(_round(more), price) if more < price * 0.97 else price, "day": when}
	return {}


## Lends him to that club (the loan list's answer).
static func _lend(c: C26Career, index: int, to: String, until: String, fee: int, share := 1.0) -> Dictionary:
	var mine := C26Market._own(c, c.club)
	if index < 0 or index >= mine.players.size() or mine.players.size() <= C26Market.MIN_SQUAD:
		return {}
	var p: Dictionary = mine.players[index]
	if int(p.shirt) >= 1 and int(p.shirt) <= 11:
		return {}
	mine.players.remove_at(index)
	var theirs := C26Market._own(c, to)
	p = p.duplicate(true)
	p.loan = {"from": c.club, "until": until, "share": share}
	p.shirt = C26Market._free_shirt(theirs)
	p.role = 1 if int(p.position) == 0 else 0
	p.name = C26Market.own_name(theirs, String(p.name))
	theirs.players.append(p)
	C26Market.add_budget(c, c.club, fee, "loans_in")
	C26Market.add_budget(c, to, -fee, "loans_out")
	C26Moves._moved(c, c.club, to, p, fee, until)
	return c.transfers[-1]


# ---- who's watching your players ----
## v2 (owner, 20 Dec: "if one of your players is creating interest from other teams as they might one day want to put in a bid,
## where can I see that?"): each club watches the one of your players it would bid for (C26Market.make_offer bids for him and
## nobody else): in the place of its weakest starter, at least BUY_GAIN better, the best gain for the money, a fee it could find,
## and he'd go. Clubs abroad count once their leagues are in (C26Europe). Worked out once a day.
static var _watch := {}
static var _watch_key := ""


## club id -> the name of the player of yours it watches.
static func watch_list(c: C26Career) -> Dictionary:
	if c.club == "" or c.season == null:
		return {}
	var mine: Array = C26Market.squad(c, c.club).get("players", [])
	var key := "%s|%s|%d|%d|%d|%d|%s|%s" % [str(c.rng.seed), c.season.s.label, int(c.season.s.day), c.transfers.size(), mine.size(), c.budget, C26Europe._loaded, c.kept]
	if key == _watch_key:
		return _watch
	_watch_key = key
	_watch = {}
	if mine.size() <= C26Market.MIN_SQUAD:
		return _watch
	var clubs := []
	for d in c.season.s.divisions:
		clubs.append_array(d.teams)
	if C26Europe._loaded:
		clubs.append_array(C26Abroad.clubs(c))
	for id in clubs:
		if id == c.club or C26Pyramid.amateur(c, id):
			continue
		var name := watched_by(c, id, mine)
		if name != "":
			_watch[id] = name
	return _watch


## The player of yours a club would bid for, "" for none.
static func watched_by(c: C26Career, id: String, mine: Array) -> String:
	var sq := C26Market.squad(c, id)
	var players: Array = sq.get("players", [])
	if players.is_empty() or players.size() >= C26Market.MAX_SQUAD:
		return ""
	var weak := -1
	var weak_r := 1 << 30
	for i in players.size():
		var q: Dictionary = players[i]
		if int(q.shirt) >= 1 and int(q.shirt) <= 11 and PlayerRating.of_dict(q) < weak_r:
			weak_r = PlayerRating.of_dict(q)
			weak = i
	if weak < 0:
		return ""
	var pos := int(players[weak].position)
	var cash := (C26Market.budget_of(c, id) - C26Money.to_come(c, id)) * C26Market.BUY_SHARE
	var best := ""
	var best_score := 0.0
	for p in mine:
		if int(p.position) != pos or C26Moves.on_loan(p) or C26Market.settled(c, p) or is_kept(c, String(p.name)):
			continue
		var pr := PlayerRating.of_dict(p)
		if pr < weak_r + C26Market.BUY_GAIN:
			continue
		var first := int(p.shirt) >= 1 and int(p.shirt) <= 11
		var fee := C26Market.value(p) * (C26Market.OFFER_FIRST if first else 1.0) * C26Contracts.factor(c, c.club, p)
		if fee > cash or fee <= 0.0:
			continue
		var score := float(pr - weak_r) / sqrt(fee)
		if score > best_score and C26Moves.move_refusal(c, c.club, id, p) == "" and C26Moves.rival_sale(c, c.club, id, p) == "":
			best_score = score
			best = String(p.name)
	return best


## The clubs watching him: your country's first, the strongest first.
static func watchers(c: C26Career, name: String) -> Array:
	var w := watch_list(c)
	var out := w.keys().filter(func(id): return String(w[id]) == name)
	_order(c, out)
	return out


static func _order(c: C26Career, ids: Array) -> void:
	var home := {}
	for id in ids:
		home[id] = not C26Abroad.has(c, id)
	ids.sort_custom(func(a, b): return home[a] and not home[b] or (home[a] == home[b] and C26Abroad.strength(c, a) > C26Abroad.strength(c, b)))


## For the squad list (owner, 24 Dec: "it shows interest can we see who from?"): the first club and how many more, "" for none.
static func watch_tag(c: C26Career, name: String) -> String:
	var w := watchers(c, name)
	if w.is_empty():
		return ""
	return "INTEREST: %s%s" % [c.name_of(w[0]), " +%d" % (w.size() - 1) if w.size() > 1 else ""]


static func watch_text(c: C26Career, name: String) -> String:
	if is_kept(c, name):
		return "NOT FOR SALE AT ANY PRICE: NO CLUB WILL BID FOR HIM"
	var w := watchers(c, name)
	if w.is_empty():
		return "NO CLUB IS WATCHING HIM"
	var names: Array = w.slice(0, 3).map(func(id): return c.name_of(id))
	var more := w.size() - names.size()
	var said := ", ".join(names.slice(0, names.size() - 1)) + (" AND " if names.size() > 1 else "") + String(names[-1]) if more == 0 else ", ".join(names) + " AND %d MORE" % more
	return "WATCHED BY " + said


## For the career page in and just before a window: who's watching whom, the best watched first (two at most).
static func watch_news(c: C26Career) -> Array:
	var d := int(c.season.s.day)
	var near := C26Market.window_open(d) or C26Market.window_open(d + 1) or C26Market.window_open(d + 2) or C26Market.window_open(d + 3)
	if not near or c.club == "":
		return []
	var w := watch_list(c)
	var by := {}
	for id in w:
		by[w[id]] = by.get(w[id], []) + [id]
	var names := by.keys()
	names.sort_custom(func(a, b): return by[a].size() > by[b].size() or (by[a].size() == by[b].size() and String(a) < String(b)))
	var out := []
	for name in names.slice(0, 2):
		var ids: Array = by[name]
		_order(c, ids)
		out.append("%s %s WATCHING %s" % [c.name_of(ids[0]), "ARE" if ids.size() == 1 else "AND %d MORE ARE" % (ids.size() - 1), String(name)])
	return out


# ---- your bids ----

static func waiting(c: C26Career, name: String) -> Dictionary:
	for b in c.bids:
		if String(b.player) == name:
			return b
	return {}


## The club's last word on him to you: {text, wanted, club} or {}.
static func reply(c: C26Career, name: String, club := "") -> Dictionary:   # club: two players can have one name
	for b in c.replies:
		if String(b.player) == name and (club == "" or String(b.club) == club):
			return b
	return C26Approach.answer(c, club, name)


## You bid for him. {ok, text}: sent (or at once on the window's last day), or why not.
static func send(c: C26Career, club: String, index: int, fee: int, years := -1) -> Dictionary:
	var players: Array = C26Market.squad(c, club).get("players", [])
	if index < 0 or index >= players.size():
		return {"ok": false, "text": "NO SUCH PLAYER"}
	var p: Dictionary = players[index]
	var name := String(p.name)
	var d := int(c.season.s.day)
	if not C26Market.window_open(d):
		return {"ok": false, "text": "THE TRANSFER WINDOW IS CLOSED"}
	if not waiting(c, name).is_empty():
		return {"ok": false, "text": "%s HAVEN'T ANSWERED YOUR LAST BID YET" % c.name_of(club)}
	var st := C26Market.stance(c, club, index)
	if not st.for_sale:
		return {"ok": false, "text": String(st.reason)}
	if fee > c.budget:
		return {"ok": false, "text": "NOT ENOUGH MONEY (%s NEEDED)" % C26Market.money(fee)}
	var board := C26Board.fee_refusal(c, fee)
	if board != "":
		return {"ok": false, "text": board}
	if years > 0 and C26Contracts.has(c) and C26Contracts.term_refusal(c, p, c.club, years) != "":
		return {"ok": false, "text": C26Contracts.term_refusal(c, p, c.club, years)}
	if C26Contracts.wage_refusal(c, p, fee, years) != "":
		return {"ok": false, "text": C26Contracts.wage_refusal(c, p, fee, years)}
	c.replies = c.replies.filter(func(b): return String(b.player) != name)
	var bid := {"club": club, "player": name, "fee": fee, "years": years, "day": d, "season": c.season.s.label}
	# They answer in the day's business (C26Career._market_day; the next day's if today's is done). Too late for a day after it
	# in the window, to pay a price they name: at once (20 Dec: five named prices came with the window shut).
	var answer_day := d + int(c.market_done == "%s:%d" % [c.season.s.label, d])
	if C26Market.window_open(answer_day + 1):
		c.bids.append(bid)
		return {"ok": true, "text": "BID OF %s SENT: %s WILL ANSWER AFTER TODAY'S MATCHES" % [C26Market.money(fee), c.name_of(club)]}
	var r := _answer_bid(c, bid)   # deadline day: they answer at once
	return {"ok": true, "text": String(r.text), "done": bool(r.get("done", false))}


## Their answer to the bids waiting.
static func _answers(c: C26Career) -> void:
	var d := int(c.season.s.day)
	var keep := []
	c.replies = c.replies.filter(func(b): return String(b.season) == String(c.season.s.label) and C26Market.window_of(int(b.day)) == C26Market.window_of(d) and C26Market.window_open(d))
	for b in c.bids:
		if String(b.season) != String(c.season.s.label):
			continue
		if int(b.day) > d:
			keep.append(b)
			continue
		_answer_bid(c, b)
	c.bids = keep


static func _answer_bid(c: C26Career, b: Dictionary) -> Dictionary:
	var name := String(b.player)
	var club := String(b.club)
	var at := -1
	var players: Array = C26Market.squad(c, club).get("players", [])
	for i in players.size():
		if String(players[i].name) == name:
			at = i
	var out := {"club": club, "player": name, "season": c.season.s.label, "day": int(c.season.s.day), "wanted": 0, "fee": int(b.fee), "years": int(b.years)}
	if at < 0:
		var now := C26Moves.find(c, name)
		out.text = "%s HAS GONE TO %s" % [name, c.name_of(String(now.club)) if not now.is_empty() else "ANOTHER CLUB"]
	else:
		var st := C26Market.stance(c, club, at)
		var r := C26Market.bid(c, club, at, int(b.fee), int(b.years))
		if r.ok:
			out.text = "%s ACCEPTED: %s SIGNS FOR %s" % [c.name_of(club), name, C26Market.money(int(r.fee))]
			out.done = true
		elif int(r.get("wanted", 0)) > 0:
			var least := C26Market.minimum(c, club, at, int(st.asking))
			var meet := maxi(_round((int(b.fee) + int(st.asking)) / 2.0), least)
			out.wanted = mini(meet, int(st.asking))
			out.text = "%s TURNED DOWN %s FOR %s: THEY'D TAKE %s%s" % [c.name_of(club), C26Market.money(int(b.fee)), name, C26Market.money(int(out.wanted)),
				"" if not String(r.error).contains("PATIENCE") else " (THEIR PATIENCE IS RUNNING OUT)"]
		else:
			out.text = "%s: %s" % [name, String(r.error)]
	c.replies.append(out)
	return out


## You pay what they said they'd take. {ok, text}.
static func pay_their_price(c: C26Career, name: String, club := "") -> Dictionary:
	var b := reply(c, name, club)
	if b.is_empty() or int(b.wanted) <= 0:
		return {"ok": false, "text": "THEY HAVEN'T NAMED A PRICE"}
	var players: Array = C26Market.squad(c, String(b.club)).get("players", [])
	for i in players.size():
		if String(players[i].name) == name:
			var r := C26Market.buy_agreed(c, String(b.club), i, int(b.wanted), int(b.years))
			if r.ok:
				c.replies.erase(b)
				c.answers.erase("%s|%s" % [b.club, name])
				return {"ok": true, "text": "%s SIGNED FROM %s FOR %s" % [name, c.name_of(String(b.club)), C26Market.money(int(r.fee))]}
			return {"ok": false, "text": String(r.error)}
	return {"ok": false, "text": "%s HAS GONE ELSEWHERE" % name}


## An offer for one of your players, for the hub.
static func offer_text(c: C26Career, o: Dictionary) -> String:
	if o.has("loan"):
		var share := float(o.get("share", 1.0))
		var paid := "ALL HIS WAGES" if share >= 1.0 else ("HALF HIS WAGES" if share > 0.0 else "NONE OF HIS WAGES")
		return "%s WANT %s ON LOAN %s, PAYING %s%s" % [c.name_of(o.club), String(o.player), "TO JANUARY" if String(o.loan) == "jan" else "TO THE END OF THE SEASON", paid,
			", AND %s" % C26Market.money(int(o.fee)) if int(o.fee) > 0 else ""]
	if o.has("price"):
		return "%s BID %s FOR %s (YOU ASKED %s)" % [c.name_of(o.club), C26Market.money(int(o.fee)), String(o.player), C26Market.money(int(o.price))]
	return "%s BID %s FOR %s" % [c.name_of(o.club), C26Market.money(int(o.fee)), String(o.player)]


## For the hub: today's answers and offers.
static func news(c: C26Career) -> Array:
	return c.replies.filter(func(b): return int(b.day) == int(c.season.s.day)).map(func(b): return String(b.text))
