class_name C26Boards
extends RefCounted
## v2 (owner, 24 Dec: "it would be interesting to see how clubs are run and what decisions the manager and mainly boards make", and "carry
## on" with the other clubs' boards): what the boards of the computer's clubs do. Until then they only kept wages back, limited fees, and put
## money in or took it out. Option teams/other_boards. Every figure here is v2's own.
##
##  - The ground (_build): each summer a club whose money is more than its owners leave in it (C26Money.most) may build with that, as you can
##    (C26Stadium: the same jobs, prices and years between), if its ground is usually well filled. Open a year later; the new seats pay at every home match.
##  - Money short (_sell): when a window is open and a club can't pay the wages to the season's end, the board sell a player at SALE of
##    his value to a club he suits. You can buy there cheaper too, and nobody is kept back (must_sell: C26Market.stance).
##  - The manager (_judge): well below the place its strength deserves and in a bad run, a club may sack him; after going down too. The job
##    stands open for OPEN days: somebody out of work, a smaller club's manager doing well (whose own job is then open), or a new name.
##    If your reputation is right they may ask you (C26Jobs).
##  - A new manager's lift (the owner, 24 Dec: "a small lift"; option teams/manager_lift): a club that changes during the season plays as if its
##    eleven were LIFT better for its next LIFTED matches, in quick results and when you play it. Not yours, and not after a summer's change.
##    Unverified: real clubs' better results after a change may only be a bad run ending.
##
## C26Career.boards: {short: {club: pounds}, open: {club: {day, was}}, out: [[name, club, season]], since: {club: league matches played when he
## came}, lift: {club: matches of it left}, seen: {club: matches played when last judged, #division: all its matches}, sold: {club: ["season:window", players]}, news: [{season, day, club, text}]}.
## Grounds are kept with those of the clubs you have left (c.jobs.grounds), so a club you join has the ground it built.

const SALE := 0.85
const SALES := 2          # a window
const WEEKS_SHORT := 4    # weeks of wages it must be short by: the owners find less than that
const WORTH := 0.25       # of what is missing, or a sale is no use
const HIGHER := 25        # how much bigger (C26Jobs.size_of) a club can take a smaller one's manager
const PLAYED := 8         # league matches before anybody is judged, and for a new man
const RUN := 6
const RUN_POINTS := 5
const BELOW := 0.2        # of the division's clubs below its place, at least 3
const SACK := 0.22        # after each league match while it's that bad
const DOWN := 0.4         # after going down
const LAST := 4           # not in the last matches
const OPEN := 4           # match days
const ASK := 0.5          # they ask you, if you'd suit them
const LIFT := 1           # rating points
const LIFTED := 5
const BUILD := 0.35       # a summer, when it could
const FULL := 0.5         # how full its ground usually is
const NEWS := 60          # lines kept


static func on() -> bool:
	return bool(Settings.get_value("teams", "other_boards"))


static func _rng(c: C26Career, what: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["boards", what, str(c.rng.seed), String(c.season.s.label), int(c.season.s.day)])   # its own numbers
	return r


static func _part(c: C26Career, what: String) -> Dictionary:
	return c.boards.get_or_add(what, {})


## Every match day, after the computer's own deals (C26Career._market_day).
static func day(c: C26Career) -> void:
	if not on():
		c.boards.erase("short")
		return
	_sell(c)
	_judge(c)
	_fill(c)


# ---- money short ----

## What each club can't find for its wages to the season's end: {club: pounds}.
static func _shorts(c: C26Career) -> Dictionary:
	var out := {}
	for d in c.season.s.divisions:
		for id in d.teams:
			if id != c.club and c.budgets.has(id):
				var short := C26Money.to_come(c, id) - int(c.budgets[id])
				if short > C26Money.bill(c, id) * WEEKS_SHORT:
					out[id] = short
	return out


## Whether a club has to sell now, for its price and its answer to you.
static func must_sell(c: C26Career, id: String) -> bool:
	return c.boards.get("short", {}).has(id) and C26Money.to_come(c, id) > C26Market.budget_of(c, id)


static func _sell(c: C26Career) -> void:
	c.boards.erase("short")
	if not C26Market.window_open(int(c.season.s.day)) or not C26Money.on():
		return
	var shorts := _shorts(c)
	var window := "%s:%d" % [c.season.s.label, C26Market.window_of(int(c.season.s.day))]
	var sold := _part(c, "sold")
	if C26Market.computer_transfers_on():
		var ids := shorts.keys()
		ids.sort_custom(func(a, b): return int(shorts[a]) > int(shorts[b]) or (int(shorts[a]) == int(shorts[b]) and String(a) < String(b)))
		var facts := {}
		for id in ids:
			var had: Array = sold.get(id, ["", 0])
			var n := int(had[1]) if String(had[0]) == window else 0
			if n < SALES and _sell_one(c, id, int(shorts[id]), facts):
				sold[id] = [window, n + 1]
		shorts = _shorts(c)
	if not shorts.is_empty():
		c.boards["short"] = shorts


## One player to the club he'd help most: the cheapest who covers it, else the dearest.
static func _sell_one(c: C26Career, id: String, short: int, facts: Dictionary) -> bool:
	var sq := C26Market.squad(c, id)
	var players: Array = sq.get("players", [])
	if players.size() <= C26Market.MIN_SQUAD:
		return false
	var keepers := players.filter(func(p): return int(p.position) == 0).size()
	var could := []
	for p in players:
		if (int(p.position) == 0 and keepers < 2) or C26Moves.on_loan(p) or C26Market.settled(c, p) or C26Contracts.january_refusal(c, id, p) != "":
			continue
		var fee := int(C26Market.value(p) * C26Contracts.factor(c, id, p) * SALE / 1000) * 1000
		if fee >= short * WORTH:
			could.append([p, fee])
	could.sort_custom(func(a, b):
		var ca := int(a[1]) >= short
		var cb := int(b[1]) >= short
		if ca != cb:
			return ca
		if a[1] == b[1]:
			return String(a[0].name) < String(b[0].name)
		return a[1] < b[1] if ca else a[1] > b[1])
	for x in could.slice(0, 5):
		var to := _buyer(c, id, x[0], int(x[1]), facts)
		if to != "" and not C26Market._computer_move(c, id, String(x[0].name), to, int(x[1])).is_empty():
			facts.erase(id)
			facts.erase(to)
			C26Books.decided(c, id, {"what": "sold", "who": String(x[0].name), "to": to, "fee": int(x[1])})
			_tell(c, id, "SHORT OF MONEY, %s SELL %s TO %s FOR %s" % [c.name_of(id), String(x[0].name).to_upper(), c.name_of(to), C26Market.money(int(x[1]))])
			return true
	return false


static func _buyer(c: C26Career, from: String, p: Dictionary, fee: int, facts: Dictionary) -> String:
	var best := ""
	var most := 0
	var rating := PlayerRating.of_dict(p)
	for d in c.season.s.divisions:
		for id in d.teams:
			if id == from or id == c.club or C26Pyramid.amateur(c, id):
				continue
			if not facts.has(id):
				facts[id] = _facts(c, id)
			var f: Dictionary = facts[id]
			var gain := rating - int(f.weak.get(int(p.position), 0))
			if fee > int(f.cash) or int(f.players) >= C26Market.KEEP or gain <= most:
				continue
			if C26Moves.move_refusal(c, from, id, p, true) == "" and C26Moves.rival_sale(c, from, id, p) == "":
				best = id
				most = gain
	return best


## {cash, players, weak: {position: the rating of its poorest starter there}}.
static func _facts(c: C26Career, id: String) -> Dictionary:
	var sq := C26Market.squad(c, id)
	var weak := {}
	for p in sq.get("players", []):
		if int(p.shirt) >= 1 and int(p.shirt) <= 11:
			weak[int(p.position)] = mini(int(weak.get(int(p.position), 99)), PlayerRating.of_dict(p))
	return {"cash": int((C26Books._money(c, id) - C26Money.to_come(c, id)) * C26Market.BUY_SHARE), "players": sq.get("players", []).size(), "weak": weak}


# ---- the manager ----

static func manager(c: C26Career, id: String) -> String:
	return String(C26Market.squad(c, id).get("manager", "")).strip_edges().to_upper()


## Clubs without a squad (a career with none imported) have no manager to speak of, and mustn't be given half a squad.
static func _name_him(c: C26Career, id: String, name: String) -> void:
	if _has_squad(c, id):
		C26Market._own(c, id)["manager"] = name


static func _has_squad(c: C26Career, id: String) -> bool:
	return not C26Market.squad(c, id).get("players", []).is_empty()


static func _called(name: String) -> String:
	return name if name != "" else "THEIR MANAGER"


static func _judge(c: C26Career) -> void:
	if int(c.season.s.day) <= 0:
		return
	var seen := _part(c, "seen")
	var since := _part(c, "since")
	var open := _part(c, "open")
	var r := _rng(c, "judge")
	for d in c.season.s.divisions:
		var done := 0   # the table only when somebody has played
		for rd in d.rounds:
			for m in rd.matches:
				done += int(bool(m.get("played", false)))
		if int(seen.get("#" + String(d.name), -1)) == done:
			continue
		seen["#" + String(d.name)] = done
		var rows: Array = c.season.table(c.season.s.divisions.find(d))
		var least := int(rows.map(func(x): return int(x.p)).max()) if not rows.is_empty() else 0
		if least < PLAYED or least > d.rounds.size() - LAST:
			continue
		var strong: Array = d.teams.duplicate()
		strong.sort_custom(func(a, b): return float(c.strength.get(a, 0.0)) > float(c.strength.get(b, 0.0)) or (c.strength.get(a, 0.0) == c.strength.get(b, 0.0) and String(a) < String(b)))
		var runs := {}
		for i in rows.size():
			var id := String(rows[i].team)
			var played := int(rows[i].p)
			if id == c.club or open.has(id) or not _has_squad(c, id) or int(seen.get(id, -1)) == played or played - int(since.get(id, 0)) < PLAYED:
				continue
			seen[id] = played
			if i - strong.find(id) < maxi(roundi(rows.size() * BELOW), 3):
				continue
			if runs.is_empty():
				runs = _runs(d)
			if int(runs.get(id, 99)) <= RUN_POINTS and r.randf() < SACK:
				C26Books.decided(c, id, {"what": "sacked", "who": manager(c, id), "place": i + 1, "wanted": strong.find(id) + 1})
				_tell(c, id, "%s, %s, SACK %s" % [c.name_of(id), C26View.ordinal(i + 1), _called(manager(c, id))])
				_leave_open(c, id, true)


## Each club's points from its last RUN league matches (clubs with fewer aren't in it).
static func _runs(d: Dictionary) -> Dictionary:
	var n := {}
	var points := {}
	for ri in range(d.rounds.size() - 1, -1, -1):
		for m in d.rounds[ri].matches:
			if not bool(m.get("played", false)):
				continue
			for k in 2:
				var id: String = m.home if k == 0 else m.away
				if int(n.get(id, 0)) >= RUN:
					continue
				n[id] = int(n.get(id, 0)) + 1
				var gd := (int(m.hg) - int(m.ag)) * (1 if k == 0 else -1)
				points[id] = int(points.get(id, 0)) + (3 if gd > 0 else (1 if gd == 0 else 0))
		if n.size() == d.teams.size() and n.values().min() >= RUN:
			break
	for id in n:
		if int(n[id]) < RUN:
			points.erase(id)
	return points


## A club without a manager. out: he's out of work, and may turn up elsewhere.
static func _leave_open(c: C26Career, id: String, out: bool) -> void:
	var was := manager(c, id)
	if out and was != "":
		var list: Array = c.boards.get_or_add("out", [])
		list.append([was, id, String(c.season.s.label)])
		if list.size() > 40:
			list.pop_front()
	_part(c, "lift").erase(id)
	_name_him(c, id, "")
	_part(c, "open")[id] = {"day": int(c.season.s.day), "was": was}


## Jobs open long enough are filled; now: all of them (the season's end).
static func _fill(c: C26Career, now := false) -> void:
	var open := _part(c, "open")
	var guard := 0
	while guard < 60:   # a club that loses its manager to another is open too
		guard += 1
		var due := open.keys().filter(func(id): return now or int(c.season.s.day) - int(open[id].day) >= OPEN or int(c.season.s.day) < int(open[id].day))
		if due.is_empty():
			break
		due.sort()
		_appoint(c, due[0], guard, now)


static func _appoint(c: C26Career, id: String, k: int, now: bool) -> void:
	var r := _rng(c, "appoint:%s:%d" % [id, k])
	var was := String(_part(c, "open")[id].was)
	_part(c, "open").erase(id)
	c.jobs["offers"] = c.jobs.get("offers", []).filter(func(o): return String(o.club) != id or not o.has("open"))
	if not _playing(c, id):
		return   # it has gone out of the divisions
	var size := C26Jobs.size_of(c, id)
	var list: Array = c.boards.get_or_add("out", [])
	var free := list.filter(func(x): return String(x[1]) != id and x[0] != was and absi(C26Jobs.size_of(c, String(x[1])) - size) <= 35)
	var name := ""
	var from := ""
	var luck := r.randf()
	if luck < 0.3 and not now:
		var below := C26Jobs._places_below(c)
		var could := C26Jobs._clubs(c).filter(func(x): return x != c.club and not _part(c, "open").has(x) and int(below.get(x, 0)) <= -3 and C26Jobs.size_of(c, x) < size - 3 and C26Jobs.size_of(c, x) >= size - HIGHER and not _part(c, "since").has(x) and manager(c, x) != "")
		if not could.is_empty():
			from = could[r.randi() % could.size()]
			name = manager(c, from)
	if name == "" and luck < 0.75 and not free.is_empty():
		var x: Array = free[r.randi() % free.size()]
		name = String(x[0])
		list.erase(x)
	if name == "":
		var names := C26Ages._names(c)
		for x in C26Jobs._clubs(c):
			names[manager(c, x)] = true
		for x in list:
			names[x[0]] = true
		name = C26Ages._name(_country(c, id), names, C26Ages._name_pool(c), r).to_upper()
	_name_him(c, id, name)
	_part(c, "since")[id] = _played(c, id)
	if not now:
		_part(c, "lift")[id] = LIFTED
	C26Books.decided(c, id, {"what": "manager", "who": name, "from": from})
	_tell(c, id, "%s TAKES OVER AT %s%s" % [name, c.name_of(id), ", FROM %s" % c.name_of(from) if from != "" else ""])
	if from != "":
		C26Books.decided(c, from, {"what": "lost", "who": name, "to": id})
		_leave_open(c, from, false)


## The country most of its players are from, for a made-up name.
static func _country(c: C26Career, id: String) -> int:
	var n := {}
	for p in C26Market.squad(c, id).get("players", []):
		n[int(p.get("nat", -1))] = int(n.get(int(p.get("nat", -1)), 0)) + 1
	var best := 0
	for nat in n:
		if nat > 0 and int(n[nat]) > int(n.get(best, 0)):
			best = nat
	return best


static func _playing(c: C26Career, id: String) -> bool:
	return c.season.s.divisions.any(func(d): return d.teams.has(id))


static func _played(c: C26Career, id: String) -> int:
	var n := 0
	for d in c.season.s.divisions:
		if d.teams.has(id):
			for rd in d.rounds:
				for m in rd.matches:
					n += int(bool(m.get("played", false)) and (m.home == id or m.away == id))
	return n


## You take a club: its manager goes. You leave one: they look for somebody (C26Jobs).
static func you_came(c: C26Career, id: String) -> void:
	_part(c, "lift").erase(id)
	if on():
		if _part(c, "open").has(id):
			_part(c, "open").erase(id)
		elif manager(c, id) != "":
			_leave_open(c, id, true)
			_part(c, "open").erase(id)


static func you_left(c: C26Career, id: String) -> void:
	if on() and _has_squad(c, id):
		_name_him(c, id, "")   # his old name, from before you came
		_leave_open(c, id, false)
		_part(c, "since")[id] = _played(c, id)


## Open jobs that ask you today: [{club, ...}] for C26Jobs.offers. Out of work, or doing well at a smaller club; each asks once.
static func ask_you(c: C26Career) -> void:
	if not on() or not C26Jobs.on() or String(c.jobs.get("sack", "")) != "":
		return
	C26Jobs._begin(c)
	var idle := c.club == ""
	if not c.jobs.offers.is_empty() or (not idle and (C26Board.mood(c) != "good" or (not c.jobs.spells.is_empty() and String(c.jobs.spells[-1].from[0]) == String(c.season.s.label)))):
		return
	var open := _part(c, "open")
	var ids := open.keys()
	ids.sort()
	for id in ids:
		if open[id].has("asked") or not _playing(c, id):
			continue
		open[id].asked = true
		var size := C26Jobs.size_of(c, id)
		if size > C26Jobs.at_home(c) + C26Jobs.REACH or (idle and size < C26Jobs.at_home(c) - 40) or (not idle and size <= C26Jobs.size_of(c, c.club) + 2):
			continue
		if not c.jobs.spells.is_empty() and String(c.jobs.spells[-1].club) == id:
			continue
		if _rng(c, "ask:" + id).randf() < ASK:
			c.jobs.offers.append({"club": id, "season": c.season.s.label, "window": C26Market.window_of(int(c.season.s.day)), "why": "THEIR MANAGER HAS GONE", "open": true})
			return


# ---- the new man's lift ----

static func lifted(c: C26Career, id: String) -> bool:
	return id != c.club and int(c.boards.get("lift", {}).get(id, 0)) > 0 and on() and bool(Settings.get_value("teams", "manager_lift"))


## The strengths with it (a copy when there is any), for quick results.
static func lift_strengths(c: C26Career, was: Dictionary) -> Dictionary:
	var ids: Array = c.boards.get("lift", {}).keys().filter(func(id): return was.has(id) and lifted(c, id))
	if ids.is_empty():
		return was
	var out := was.duplicate()
	for id in ids:
		out[id] = float(out[id]) * exp((float(c.curve[1]) if c.curve.size() == 2 else 0.05) * LIFT)
	return out


## Its squad with it, a copy, for a match you play and the original's quick results.
static func lift_squad(c: C26Career, id: String, sq: Dictionary) -> Dictionary:
	if sq.is_empty() or not lifted(c, id):
		return sq
	var out := sq.duplicate(true)
	for p in out.players:
		C26Ages.shift(p, LIFT)
	return out


## After a match of theirs.
static func played(c: C26Career, id: String) -> void:
	var all: Dictionary = c.boards.get("lift", {})
	if all.has(id):
		all[id] = int(all[id]) - 1
		if int(all[id]) <= 0:
			all.erase(id)


# ---- the ground ----

static func _build(c: C26Career) -> void:
	C26Jobs._begin(c)
	var grounds: Dictionary = c.jobs.get_or_add("grounds", {})
	for d in c.season.s.divisions:
		for id in d.teams:
			if id == c.club or not _has_squad(c, id):
				continue
			var spare := C26Market.budget_of(c, id) - C26Money.most(c, id)
			if spare <= 0:
				continue
			var r := _rng(c, "build:" + String(id))
			if r.randf() >= BUILD or _wait(c, id) > 0 or C26Stadium.building(c, id) > 0:
				continue
			var now := C26Stadium.capacity(c, id)
			if Stadiums.usual_share(now, C26Stadium.overall(c, id)) < FULL:
				continue
			var plans := C26Stadium.plans(c, id).filter(func(p): return int(p.cost) <= spare)
			if plans.is_empty():
				continue
			var p: Dictionary = plans[r.randi() % plans.size()]
			C26Market.add_budget(c, id, -int(p.cost), "building")
			var g: Dictionary = grounds.get_or_add(id, {})
			g["jobs"] = C26Stadium.jobs(c, id)
			g["building"] = int(p.seats)
			g["job"] = p.id
			g["ordered"] = c.history.size()
			C26Books.decided(c, id, {"what": "ground", "text": String(p.text), "cost": int(p.cost)})
			_tell(c, id, "%s BUILD: %s, %s MORE SEATS" % [c.name_of(id), String(p.text), C26View.thousands(int(p.seats))])


static func _wait(c: C26Career, id: String) -> int:
	var g: Dictionary = c.jobs.get("grounds", {}).get(id, {})
	var p := C26Stadium.pace(c, id)
	return (int(g.ordered) + int(p[2]) if g.has("ordered") else int(g.get("since", 0)) + int(p[1])) - c.history.size()


## Last summer's work is done.
static func _open_seats(c: C26Career) -> void:
	for id in c.jobs.get("grounds", {}):
		var g: Dictionary = c.jobs.grounds[id]
		if id != c.club and int(g.get("building", 0)) > 0:
			C26Stadium.open(g, C26Stadium.jobs(c, id), C26Stadium.job(c, id))


## A home match somewhere: what its new seats take.
static func home_match(c: C26Career, id: String) -> void:
	if id == c.club or not c.jobs.has("grounds") or not c.jobs.grounds.has(id) or int(c.jobs.grounds[id].get("extra", 0)) <= 0 or not on() or not c.budgets.has(id):
		return
	C26Market.add_budget(c, id, C26Stadium.gate(c, id), "gates")


# ---- the season's end, and what is said ----

## Before the owners take theirs and the accounts are closed (C26Career.next_season). finals: each division's order.
static func summer(c: C26Career, finals: Array) -> void:
	_open_seats(c)
	c.boards.erase("short")
	if not on():
		return
	var r := _rng(c, "summer")
	var open := _part(c, "open")
	for di in finals.size():
		for id in finals[di].down:
			if id != c.club and _has_squad(c, id) and not open.has(id) and r.randf() < DOWN and not _part(c, "since").has(id):   # not a man who came this season
				C26Books.decided(c, id, {"what": "sacked", "who": manager(c, id), "place": finals[di].order.find(id) + 1, "wanted": 0})
				_tell(c, id, "%s, RELEGATED, SACK %s" % [c.name_of(id), _called(manager(c, id))])
				_leave_open(c, id, true)
	_fill(c, true)
	_build(c)
	c.boards["since"] = {}
	c.boards["lift"] = {}
	c.boards["seen"] = {}
	c.boards["sold"] = {}


## A club that has dropped out of the career's divisions for good (C26Pyramid._forget).
static func forget(c: C26Career, id: String) -> void:
	c.jobs.get("grounds", {}).erase(id)
	for what in ["open", "since", "lift", "seen", "sold"]:
		c.boards.get(what, {}).erase(id)


static func _tell(c: C26Career, id: String, text: String) -> void:
	var list: Array = c.boards.get_or_add("news", [])
	list.append({"season": String(c.season.s.label), "day": int(c.season.s.day), "club": id, "text": text})
	if list.size() > NEWS:
		list.pop_front()


## For the hub: the last few days' in your division, two at most.
static func news(c: C26Career) -> Array:
	var di := c.division_index()
	if di < 0:
		return []
	return c.boards.get("news", []).filter(func(n): return String(n.season) == String(c.season.s.label) and int(n.day) >= int(c.season.s.day) - 2 and c.season.s.divisions[di].teams.has(n.club)).slice(-2).map(func(n): return String(n.text))


## For the JOBS page, the latest first.
static func rows(c: C26Career) -> Array:
	var out := []
	var open: Dictionary = c.boards.get("open", {})
	if not open.is_empty():
		out.append({"text": "CLUBS WITHOUT A MANAGER", "heading": true})
		for id in open:
			out.append({"text": c.name_of(String(id)) + (": %s HAS GONE" % open[id].was if String(open[id].was) != "" else "")})
	var list: Array = c.boards.get("news", [])
	if not list.is_empty():
		out.append({"text": "AT THE OTHER CLUBS", "heading": true})
		for i in range(list.size() - 1, maxi(list.size() - 16, 0) - 1, -1):
			out.append({"small": true, "text": "%s  %s" % [list[i].season, list[i].text]})
	return out
