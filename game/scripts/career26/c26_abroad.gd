class_name C26Abroad
extends RefCounted
## v2 (owner, 19 Dec: "you sell and buy from abroad teams and leagues?"): the transfer market with clubs
## abroad. The LEAGUES strongest top divisions of the world file (C26Europe), and ALSO, are open to you and to the
## computer clubs, both ways, loans in too. Options "Transfers abroad" (Settings teams/abroad). Every rule
## and figure here is v2's own.
##
##  - Squads: the world file's, a year older each summer by C26Ages' rules, worked out when asked for and
##    not saved; a club that has bought or sold is kept in C26Career.squads like any other.
##  - Level: each club counts as one of the career's division nearest it in strength, never under LOWEST (C26Market._tier_of), so
##    C26Moves' rules on dropping down hold for it, and its wages follow; and half the settled players won't move abroad.
##  - Money: a fifth of the squad's value each season (C26Market.budget_of), wages not followed.
##  - Second divisions (SECOND): their squads only; they play no season here.
##  - Computer clubs: SELLERS and BUYERS clubs abroad, drawn each window day, join C26Market.computer_deals;
##    at most NET more players come in than go out, or the other way, so squads stay the size they are.
##
## C26Career.abroad: {since: the year its clubs were as in the world file, net: players in less out}.

const LEAGUES := 8
## Open too, however strong (owner, 22 Dec), and the second divisions of these. Never NEVER's (owner, the same day: "remove ... russia").
const ALSO := ["Austria", "Belgium", "Croatia", "Czechia", "Greece", "Norway", "Poland", "Scotland", "Sweden", "Switzerland"]
const SECOND := ["Spain", "Germany", "Italy", "France"]
const NEVER := ["Russia"]
const LOWEST_SECOND := 3     # a second division's clubs may count as the career's third
const STRONGEST_SHARE := 0.8 # of the clubs drawn for computer deals, from the LEAGUES strongest: as much trade with them as before
const LOWEST := 2            # they're first divisions: no club abroad counts as lower than this
const SELLERS := 30
const BUYERS := 12
const BIDDERS := 40
const BID_FIRST := 0.3       # the share of days clubs abroad are asked before the career's own for an offer
const NET := 15

static var _key := ""
static var _leagues := []    # [{name, country, teams, mean}]
static var _strongest := {}  # club id -> true: in the LEAGUES strongest
static var _of := {}         # club id -> index in _leagues
static var _level := {}      # club id -> the career's division it's nearest in strength
static var _pairs := []
static var _power := {}
static var _aged_key := ""
static var _aged := {}       # club id -> [summers, squad]


## The clubs' strengths on the career's scale as the world file has them: a few worked out each frame on the career's page (warm),
## the rest in _ready.
static var _scaled := {}
static var _scaled_key := ""
static func _scaled_of(c: C26Career, id: String) -> float:
	var key := "%s|%s|%s|%d" % [c.pack_id, str(c.rng.seed), c.season.s.get("label", ""), c.strength_base.size()]
	if key != _scaled_key:
		_scaled_key = key
		_scaled = {}
		_pairs = C26Europe._pairs(c)
	if not _scaled.has(id):
		_scaled[id] = C26Europe.strength_for(_pairs, C26Squads.strength(C26Europe.squad(id)))
	return _scaled[id]


## A little of the work for the transfer pages, for a frame with time to spare; false when there's none left.
static func warm(c: C26Career) -> bool:
	if C26World.reading():
		return true
	if not on() or c.season == null or c.strength_base.is_empty() or not C26Europe.available():
		return false
	if C26Europe.load_step():
		return true
	var n := 0
	for lg in C26Europe._leagues + C26Europe._seconds:
		for id in lg.teams:
			if n < 10 and (not _scaled.has(id) or n == 0):
				n += int(not _scaled.has(id))
				_scaled_of(c, id)
	if n == 0:
		_ready(c)
		for id in _of:   # and their squads, a summer older for each season gone (5 seconds at once in the tenth)
			if n < 2 and not c.squads.has(id) and (not _aged.has(id) or _aged_key != _aged_key_of(c)):
				squad(c, id)
				n += 1
	return n > 0


## A career was opened: what's known of the clubs abroad is worked out again. The same career's earlier save, opened after a later
## one, had the strengths of transfers not yet made (30 Dec).
static func fresh() -> void:
	_key = ""


static func on() -> bool:
	return bool(Settings.get_value("teams", "abroad"))


static func _ready(c: C26Career) -> void:
	if c.season == null:
		return
	var key := "%s|%s|%s|%d|%s" % [c.pack_id, str(c.rng.seed), c.season.s.get("label", ""), c.strength_base.size(), on()]
	if key == _key:
		return
	_key = key
	_leagues = []
	_of = {}
	_strongest = {}
	_level = {}
	_power = {}
	if not on() or c.strength_base.is_empty() or not C26Europe.available():
		return
	C26Europe._load()
	_pairs = C26Europe._pairs(c)
	var own := C26Europe.own_country(c)
	for lg in C26Europe._leagues:
		if String(lg.country) == own or String(lg.country) in NEVER:
			continue
		var mean := 0.0
		for id in lg.teams:
			mean += _scaled_of(c, id) / lg.teams.size()   # as in the world file: the same leagues every season
		_leagues.append({"name": lg.name, "country": lg.country, "teams": lg.teams, "mean": mean, "label": String(lg.country), "second": false})
	_leagues.sort_custom(func(a, b): return a.mean > b.mean)
	# The strongest first, each with its second division after it, then the others by name.
	var others := _leagues.slice(LEAGUES).filter(func(l): return String(l.country) in ALSO)
	others.sort_custom(func(a, b): return String(a.country) < String(b.country))
	var all := []
	for l in _leagues.slice(0, LEAGUES):
		for id in l.teams:
			_strongest[id] = true
	for l in _leagues.slice(0, LEAGUES) + others:
		all.append(l)
		for s in C26Europe._seconds:
			if s.country == l.country:
				all.append({"name": s.name, "country": s.country, "teams": s.teams, "mean": 0.0, "label": "%s 2" % s.country, "second": true})
	_leagues = all
	var means := []   # [level, the division's average strength]
	for d in c.season.s.divisions:
		var m := 0.0
		for id in d.teams:
			m += float(c.strength.get(id, 0.0)) / d.teams.size()
		means.append([int(d.tier) if int(d.tier) > 0 else 1 + c.season.s.divisions.find(d), maxf(m, 1.0)])
	for i in _leagues.size():
		for id in _leagues[i].teams:
			_of[id] = i
			var mine := maxf(_scaled_of(c, id), 1.0)
			var nearest := INF
			for m in means:
				if absf(log(mine / m[1])) < nearest:
					nearest = absf(log(mine / m[1]))
					_level[id] = mini(int(m[0]), LOWEST_SECOND if _leagues[i].second else LOWEST)


static func leagues(c: C26Career) -> Array:
	_ready(c)
	return _leagues


static func has(c: C26Career, id: String) -> bool:
	_ready(c)
	return _of.has(id)


static func clubs(c: C26Career) -> Array:
	_ready(c)
	return _of.keys()


static func level(c: C26Career, id: String) -> int:
	return int(_level[id]) if has(c, id) else 9


## The league a club plays in now, for telling two clubs of one league: "d0", "a3", "" for none.
static func league_of(c: C26Career, id: String) -> String:
	for i in c.season.s.divisions.size():
		if c.season.s.divisions[i].teams.has(id):
			return "d%d" % i
	return "a%d" % _of[id] if has(c, id) else ""


static func league_name(c: C26Career, id: String) -> String:
	var l := league_of(c, id)
	if l == "":
		return ""
	return String(c.season.s.divisions[int(l.substr(1))].name if l[0] == "d" else _leagues[int(l.substr(1))].name).to_upper()


## Any club's strength, on the career's own scale.
static func strength(c: C26Career, id: String) -> float:
	if not has(c, id):
		return float(c.strength.get(id, 0.0))
	if not _power.has(id):
		_power[id] = C26Europe.power_of(c, _pairs, id)
	return float(_power[id])


## After a deal: its strength in its own league and in Europe follows its squad.
static func changed(c: C26Career, id: String) -> void:
	_power.erase(id)
	var now := snappedf(strength(c, id), 0.01)
	if c.strength.has(id):
		c.strength[id] = now
	if c.season == null:   # a career just starting, with edited squads
		return
	for lg in c.season.s.get("abroad", []):
		if lg.power.has(id):
			lg.power[id] = now


static func _aged_key_of(c: C26Career) -> String:
	return "%s|%s|%d|%s" % [c.pack_id, str(c.rng.seed), int(c.abroad.get("since", c.year)), C26Ages.on()]


## A club's squad this season as nobody has bought or sold there: the world file's, older.
static func squad(c: C26Career, id: String) -> Dictionary:
	if not has(c, id):
		return C26Europe.squad(id)
	var key := _aged_key_of(c)
	if key != _aged_key:
		_aged_key = key
		_aged = {}
	var summers := maxi(c.year - int(c.abroad.get("since", c.year)), 0) if C26Ages.on() else 0
	if not _aged.has(id) or int(_aged[id][0]) > summers:
		var sq := C26Europe.squad(id).duplicate(true)
		if C26Ages.on():
			for p in sq.players:
				C26Ages.guess_born(p)
		_aged[id] = [0, C26Market.best_eleven(sq, {})]
	while int(_aged[id][0]) < summers:
		_aged[id] = [int(_aged[id][0]) + 1, C26Ages.summer_abroad(c, id, _aged[id][1], int(c.abroad.since) + int(_aged[id][0]))]
	return _aged[id][1]


## The summer (C26Career.next_season, before the year goes up): the clubs kept in the career get older
## too, and every club abroad has its money afresh.
static func summer(c: C26Career) -> void:
	for id in clubs(c):
		c.budgets.erase(id)
		if C26Ages.on() and c.squads.has(id):
			c.squads[id] = C26Ages.summer_abroad(c, id, c.squads[id], c.year)


static func sample(c: C26Career, n: int, r: RandomNumberGenerator) -> Array:
	var strong := clubs(c).filter(func(id): return _strongest.has(id))
	var rest := clubs(c).filter(func(id): return not _strongest.has(id))
	var out := []
	for part in [[strong, ceili(n * STRONGEST_SHARE)], [rest, n]]:
		while out.size() < int(part[1]) and not part[0].is_empty():
			out.append(part[0].pop_at(r.randi() % part[0].size()))
	return out
