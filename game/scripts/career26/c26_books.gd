class_name C26Books
extends RefCounted
## v2 (owner, 24 Dec: "each club in the game should have a finance page showing all their details and graphs ... it would be interesting to
## see how clubs are run and what decisions the manager and mainly boards make"): every club's accounts for the season. It only writes
## down what C26Money, C26Market, C26Stadium and the rest pay (C26Market.add_budget): no club has a pound more or less for it.
##
## C26Career.books: {now: {club: {o: money as the season began, k: {kind: pounds, out below nothing}, cash: [[week, money]], log: [the board's
## decisions]}}, past: {club: [{s: season, d: division, p: place, of: clubs, o, c: money at its end, k, w: wages a week, log and cash: your
## club's}]}, since: [season, week] in a career from before there were books}.
## o and the kinds always add up to the club's money (tests/finance_probe.gd).

const IN := [["sponsors", "SPONSORS AND TELEVISION"], ["prize", "PRIZE FOR THE LEAGUE PLACE"], ["cups", "DOMESTIC CUPS"], ["europe", "EUROPEAN CUPS"],
	["gates", "GATE MONEY"], ["adverts", "LED BOARDS AND GUESTS"], ["sales", "PLAYERS SOLD"], ["loans_in", "PLAYERS LENT OUT"], ["owner_in", "PUT IN BY THE OWNERS"]]
const OUT := [["wages", "WAGES"], ["buys", "PLAYERS BOUGHT"], ["loans_out", "PLAYERS BORROWED"], ["signing", "SIGNING FEES"], ["payoffs", "CONTRACTS PAID OFF"],
	["building", "WORK ON THE GROUND"], ["owner_out", "TAKEN OUT BY THE OWNERS"]]
const OTHER := ["other", "OTHER"]
const KEEP := 10      # seasons of other clubs' totals kept (your clubs' all are)
const EVERY := 4      # weeks between two points of another club's graph
const GRAPHS := ["MONEY THROUGH THE SEASON", "WHERE IT COMES FROM AND GOES", "SEASON BY SEASON"]


# ---- writing down ----

static func _now(c: C26Career) -> Dictionary:
	return c.books.get_or_add("now", {})


## The club's page of the book, opened with the money it has.
static func open(c: C26Career, id: String) -> Dictionary:
	var all := _now(c)
	if not all.has(id):
		all[id] = {"k": {}, "cash": [], "log": []}
	if not all[id].has("o") and (id == c.club or c.budgets.has(id)):
		all[id].o = _money(c, id)
	return all[id]


## A club's money, only looked at: C26Market.budget_of settles what a club has the first time it's asked, from its squad that day, and
## asking sooner than the game does changed careers (24 Dec, found by comparing them with the version before).
static func _money(c: C26Career, id: String) -> int:
	if id == c.club or c.budgets.has(id):
		return C26Market.budget_of(c, id)
	return C26Market.start_money(C26Market.squad_value(C26Market.squad(c, id)), C26Market._tier_of(c, id) if C26Pyramid.amateur(c, id) else 1)


## Money in (or out, below nothing), just before it moves.
static func note(c: C26Career, id: String, kind: String, amount: int) -> void:
	if amount == 0 or id == "":
		return
	C26Market.budget_of(c, id)   # it's about to change: settled now, as add_budget would
	var k: Dictionary = open(c, id).k
	k[kind] = int(k.get(kind, 0)) + amount


## After a week's wages: the club's money, for the graph.
static func mark(c: C26Career, id: String, week: int) -> void:
	var cash: Array = open(c, id).cash
	if cash.is_empty() or id == c.club or week - int(cash[-1][0]) >= EVERY:
		cash.append([week, _money(c, id)])


static func decided(c: C26Career, id: String, what: Dictionary) -> void:
	what["day"] = int(c.season.s.day)
	open(c, id).log.append(what)


## A window opens: what each computer club has for players once its wages are kept back, as C26Market.computer_deals works it out.
static func window(c: C26Career) -> void:
	var day := int(c.season.s.day)
	var w := C26Market.window_of(day)
	var key := "%s:%d" % [c.season.s.label, w]
	if w < 0 or String(c.books.get("window", "")) == key:
		return
	c.books["window"] = key
	for d in c.season.s.divisions:
		for id in d.teams:
			if id != c.club:
				var keep := C26Money.to_come(c, id)
				decided(c, id, {"what": "window", "w": w, "keep": keep, "may": 0 if C26Pyramid.amateur(c, id) else maxi(int((_money(c, id) - keep) * C26Market.BUY_SHARE), 0)})


## The season's end, once everything is paid (C26Career.next_season). finals: each division's order.
static func close(c: C26Career, finals: Array) -> void:
	var past: Dictionary = c.books.get_or_add("past", {})
	var all := _now(c)
	for di in finals.size():
		var d: Dictionary = c.season.s.divisions[di]
		for i in finals[di].order.size():
			var id: String = finals[di].order[i]
			var b := open(c, id)
			var e := {"s": String(c.season.s.label), "d": String(d.name), "p": i + 1, "of": finals[di].order.size(), "o": int(b.get("o", _money(c, id))),
				"c": _money(c, id), "k": b.k, "w": C26Money.bill(c, id)}
			if id == c.club:
				e["log"] = b.log + ([{"what": "verdict", "mood": String(c.board.get("last", "steady")), "place": i + 1, "wanted": int(c.board.get("expected", 0))}] if C26Board.on() else [])
				e["cash"] = b.cash
			else:
				var did := (b.log as Array).filter(func(x): return String(x.what) != "window")
				if not did.is_empty():
					e["did"] = did
			var list: Array = past.get_or_add(id, [])
			list.append(e)
			var others := list.filter(func(x): return not x.has("log"))
			if others.size() > KEEP:
				list.erase(others[0])
	all.clear()


static func forget(c: C26Career, id: String) -> void:
	_now(c).erase(id)
	c.books.get("past", {}).erase(id)


# ---- reading ----

## "-£3.1M", the sign before the pounds.
static func signed(v: int, plus := false) -> String:
	return ("-" if v < 0 else ("+" if plus and v > 0 else "")) + C26Market.money(absi(v))


## {o, now, k, in, out, made: in less out without the owners' money, left: what doesn't add up (0)}, this season.
static func sums(c: C26Career, id: String) -> Dictionary:
	var money := _money(c, id)
	return _sums(_now(c).get(id, {"k": {}}), money)


static func _sums(b: Dictionary, money: int) -> Dictionary:
	var out := {"o": int(b.get("o", money)), "now": money, "k": b.k, "in": 0, "out": 0, "made": 0, "left": 0}
	for kind in b.k:
		var v := int(b.k[kind])
		out["in" if v > 0 else "out"] += absi(v)
		if not String(kind).begins_with("owner"):
			out.made += v
	out.left = money - int(out.o) - int(out["in"]) + int(out.out)
	return out


## Fees in less fees out, loans and signing fees too.
static func players_net(k: Dictionary) -> int:
	return int(["sales", "buys", "loans_in", "loans_out", "signing"].reduce(func(a, x): return a + int(k.get(x, 0)), 0))


static func history(c: C26Career, id: String) -> Array:
	return c.books.get("past", {}).get(id, [])


## Its place among its division's clubs by wages, 1 the dearest; 0 in none.
static func wage_rank(c: C26Career, id: String) -> int:
	for d in c.season.s.divisions:
		if d.teams.has(id):
			var mine := C26Money.bill(c, id)
			return 1 + d.teams.filter(func(x): return C26Money.bill(c, x) > mine).size()
	return 0


static func _place(c: C26Career, id: String) -> Array:   # [place, matches played, division's index]
	for di in c.season.s.divisions.size():
		if c.season.s.divisions[di].teams.has(id):
			var tb: Array = c.season.table(di)
			for i in tb.size():
				if tb[i].team == id:
					return [i + 1, int(tb[i].p), di]
	return [0, 0, -1]


static func _kinds(k: Dictionary, names: Array, sign: int) -> Array:   # [[words, pounds above nothing]], the biggest first
	var out := []
	for n in names + [OTHER]:
		if int(k.get(n[0], 0)) * sign > 0:
			out.append([n[1], absi(int(k[n[0]]))])
	out.sort_custom(func(a, b): return a[1] > b[1])
	return out


const WINDOW := ["SUMMER WINDOW", "JANUARY WINDOW"]


static func _decision(x: Dictionary, c: C26Career) -> String:
	match String(x.what):
		"window":
			var w: String = WINDOW[clampi(int(x.w), 0, 1)]
			if x.has("mood"):   # your board (C26Board)
				if bool(x.low):
					return "%s: MONEY IS LOW, NOTHING UNTIL YOU SELL" % w
				return "%s: %s FOR PLAYERS, %d%% OF THE MONEY LEFT AFTER WAGES (%s)" % [w, C26Market.money(int(x.may)), roundi(float(C26Board.SHARE[x.mood]) * 100), C26Board.WORDS[x.mood]]
			if int(x.may) <= 0:
				return "%s: NO FEES FOR PLAYERS" % w + (", %s KEPT FOR WAGES" % C26Market.money(int(x.keep)) if int(x.keep) > 0 else "")
			return "%s: UP TO %s FOR A PLAYER" % [w, C26Market.money(int(x.may))] + (", %s KEPT FOR WAGES" % C26Market.money(int(x.keep)) if int(x.keep) > 0 else "")
		"ground":
			return "AGREED TO WORK ON THE GROUND: %s, %s" % [String(x.text), C26Market.money(int(x.cost))]
		"sold":
			return "SHORT OF MONEY: SOLD %s TO %s, %s" % [String(x.who).to_upper(), c.name_of(String(x.to)), C26Market.money(int(x.fee))]
		"sacked":
			var who := C26Boards._called(String(x.who)).replace("THEIR", "THE")
			return "SACKED %s AFTER GOING DOWN" % who if int(x.wanted) <= 0 else "SACKED %s: %s, WITH A SQUAD FOR %s" % [who, C26View.ordinal(int(x.place)), C26View.ordinal(int(x.wanted))]
		"manager":
			return "%s IS THE NEW MANAGER%s" % [String(x.who), ", FROM %s" % c.name_of(String(x.from)) if String(x.from) != "" else ""]
		"lost":
			return "%s LEFT TO MANAGE %s" % [String(x.who), c.name_of(String(x.to))]
		"verdict":
			return "THE SEASON'S END: %s, %s WHEN THEY EXPECTED %s" % [C26Board.WORDS[x.mood], C26View.ordinal(int(x.place)), C26View.ordinal(int(x.wanted))]
	return ""


## A club's page.
static func rows(c: C26Career, id: String) -> Array:
	var s := sums(c, id)
	var out := []
	var at := _place(c, id)
	var home: bool = at[2] >= 0
	var m := func(v): return signed(int(v))
	out.append({"text": ("%s  ·  %s" % [String(c.season.s.divisions[at[2]].name).to_upper(), c.season.s.label]) if home else String(c.season.s.label), "heading": true})
	out.append({"text": "MONEY NOW %s" % m.call(s.now), "mine": true})
	if s.k.is_empty():
		out.append({"text": "NOTHING PAID IN OR OUT YET"})
	else:
		out.append({"text": "%s %s SO FAR%s" % ["MADE" if int(s.made) >= 0 else "LOST", m.call(absi(int(s.made))), ", THE OWNERS' MONEY NOT COUNTED" if s.k.has("owner_in") or s.k.has("owner_out") else ""]})
		out.append({"text": "IT BEGAN THE SEASON WITH %s" % m.call(s.o)})
	var since: Array = c.books.get("since", [])
	if since.size() == 2 and String(since[0]) == String(c.season.s.label):
		out.append({"small": true, "text": "Counted from week %d: this career was begun before the accounts were kept" % int(since[1])})
	if not home:
		out.append({"small": true, "text": "Only transfers are followed at clubs outside your divisions"})
	for part in [["MONEY IN", s["in"], _kinds(s.k, IN, 1)], ["MONEY OUT", s.out, _kinds(s.k, OUT, -1)]]:
		if not part[2].is_empty():
			out.append({"text": "%s  %s" % [part[0], m.call(part[1])], "heading": true})
			for x in part[2]:
				out.append({"text": "%s  %s" % [x[0], m.call(x[1])]})
	if home and C26Money.on():
		out.append({"text": "HOW IT IS RUN", "heading": true})
		var bill := C26Money.bill(c, id)
		var into := C26Money.sponsors(c, id)
		out.append({"text": "WAGES %s A WEEK, SPONSORS AND TELEVISION PAY %s" % [m.call(bill), m.call(into)]})
		var rank := wage_rank(c, id)
		var clubs: int = c.season.s.divisions[at[2]].teams.size()
		out.append({"text": ("THE HIGHEST WAGES OF %d" % clubs if rank == 1 else ("THE LOWEST WAGES OF %d" % clubs if rank == clubs else "%s HIGHEST WAGES OF %d" % [C26View.ordinal(rank), clubs]))
			+ (".  IN THE TABLE: %s" % C26View.ordinal(at[0]) if at[1] > 0 else "")})
		var left: int = (into - bill) * (C26Money.WEEKS - int(c.wages.get("weeks", 0)))
		if left != 0:
			out.append({"text": "THE REST OF THE SEASON'S WAGES WILL %s %s" % ["LEAVE" if left > 0 else "COST", m.call(absi(left))] + ("" if left > 0 else " MORE THAN SPONSORS PAY")})
		if at[1] > 0:
			out.append({"text": "%s PLACE WOULD PAY %s" % [C26View.ordinal(at[0]), m.call(C26Money.place_prize(c, c.season.s.divisions[at[2]], at[0]))]})
		out.append({"text": "SQUAD WORTH %s" % m.call(C26Market.squad_value(C26Market.squad(c, id)))})
		if not C26Money.abroad(c):
			var tier := int(c.season.s.divisions[at[2]].tier)
			out.append({"small": true, "text": "The league's %s a season goes on staff, travel and the ground, and isn't counted here" % m.call(C26Market.season_income(tier, clubs, clubs))})
	_board(c, id, s, out)
	_manager(c, id, out)
	var past := history(c, id)
	if not past.is_empty():
		out.append({"text": "SEASON BY SEASON", "heading": true})
		for i in range(past.size() - 1, -1, -1):
			var e: Dictionary = past[i]
			var x := _sums(e, int(e.c))
			out.append({"text": "%s  %s IN %s:  %s %s, ENDED WITH %s" % [e.s, C26View.ordinal(int(e.p)), String(e.d).to_upper(), "MADE" if int(x.made) >= 0 else "LOST", m.call(absi(int(x.made))), m.call(e.c)]})
			for y in e.get("log", e.get("did", [])).map(_decision.bind(c)):
				out.append({"small": true, "text": "The board: " + String(y)})
	return out


static func _board(c: C26Career, id: String, s: Dictionary, out: Array) -> void:
	var said := []
	for x in _now(c).get(id, {}).get("log", []):
		said.append(_decision(x, c))
	if int(s.k.get("owner_in", 0)) > 0:
		said.append("THE OWNERS HAD TO PUT IN %s" % C26Market.money(int(s.k.owner_in)))
	var past := history(c, id)
	if not past.is_empty() and int(past[-1].k.get("owner_out", 0)) < 0:
		said.append("LAST SUMMER THE OWNERS TOOK OUT %s" % C26Market.money(-int(past[-1].k.owner_out)))
	if id == c.club and C26Board.on():
		var take := C26Money.owners_take(c, s)
		if take > 0:
			said.append("THE OWNERS WOULD TAKE OUT %s IF THE SEASON ENDED NOW" % C26Market.money(take))
		said.append("THEY ARE %s: THEY EXPECT %s PLACE" % [C26Board.WORDS[C26Board.mood(c)], C26View.ordinal(C26Board.expected(c))])
	if not said.is_empty():
		out.append({"text": "WHAT THE BOARD DECIDED", "heading": true})
		out.append_array(said.map(func(t): return {"text": t}))


static func _manager(c: C26Career, id: String, out: Array) -> void:
	var deals := c.transfers.filter(func(t): return String(t.season) == String(c.season.s.label) and (t.from == id or t.to == id))
	if deals.is_empty():
		return
	out.append({"text": "WHAT %s MANAGER DID" % ("YOU, THE" if id == c.club else "THE"), "heading": true})
	for t in deals:
		var came: bool = t.to == id
		var other := String(t.from if came else t.to)
		var price := "ON LOAN" if t.has("loan") else ("FREE" if t.get("free", false) else "")
		if int(t.fee) > 0:
			price = (price + " " + C26Market.money(int(t.fee))).strip_edges()
		var verb := ("BORROWED" if t.has("loan") else ("SIGNED" if t.get("free", false) else "BOUGHT")) if came else ("LENT" if t.has("loan") else "SOLD")
		if not came and t.get("free", false):
			out.append({"text": "%s LEFT FOR %s, HIS CONTRACT OVER" % [String(t.player).to_upper(), c.name_of(other)]})
			continue
		out.append({"text": "%s %s%s  %s" % [verb, String(t.player).to_upper(), (" FROM " if came else " TO ") + c.name_of(other) if other != "" else "", price if price != "FREE" else "FOR NOTHING"]})


## For ModernList.chart (ModernMoneyChart). which: GRAPHS.
static func chart(c: C26Career, id: String, which: int) -> Dictionary:
	var label := String(c.season.s.label)
	var s := sums(c, id)
	match which:
		1:
			var bars := _kinds(s.k, IN, 1).map(func(x): return [x[0], x[1]])
			bars.append_array(_kinds(s.k, OUT, -1).map(func(x): return [x[0], -x[1]]))
			return {"kind": "flow", "title": "Where it comes from and goes, %s" % label, "bars": bars}
		2:
			var years := []
			for e in history(c, id).slice(-KEEP + 1):
				var x := _sums(e, int(e.c))
				years.append([String(e.s), int(x["in"]), int(x.out), int(e.c)])
			years.append([label, int(s["in"]), int(s.out), int(s.now)])
			return {"kind": "years", "title": "Money in and out, season by season", "years": years}
	var b: Dictionary = _now(c).get(id, {})
	var first := 0
	var since: Array = c.books.get("since", [])
	if since.size() == 2 and String(since[0]) == label:
		first = int(since[1])
	var line := [[first, int(s.o)]]
	for p in b.get("cash", []):
		line.append([int(p[0]), int(p[1])])
	line.append([maxi(int(c.wages.get("weeks", 0)), int(line[-1][0])), int(s.now)])
	return {"kind": "cash", "title": "Money through the season, %s" % label, "line": line, "weeks": C26Money.WEEKS}


## A division's clubs for the league's page: [{id, place, now, wages, sponsors, players: sold less bought, made}] in table order, or by sort: 1 money, 2 wages, 3 players, 4 made.
static func league(c: C26Career, di: int, sort := 0) -> Array:
	var out := []
	var tb: Array = c.season.table(di)
	for i in tb.size():
		var id := String(tb[i].team)
		var s := sums(c, id)
		out.append({"id": id, "place": i + 1, "now": int(s.now), "wages": C26Money.bill(c, id), "sponsors": C26Money.sponsors(c, id), "players": players_net(s.k), "made": int(s.made)})
	var key: String = ["place", "now", "wages", "players", "made"][sort]
	if sort > 0:
		out.sort_custom(func(a, b): return a[key] > b[key] or (a[key] == b[key] and a.place < b.place))
	return out
