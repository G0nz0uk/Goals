class_name C26Pyramid
extends RefCounted
## v2 (the owner, 19 Dec: "in career mode can you play as a non league team and go up the leagues of the years?", and
## yes to the plan): the divisions under Fourth Division, in careers begun from 1.3.8 on (rules "pyramid"; a saved career
## stays as it was). Options "Non-league football" (Settings teams/non_league). England's; the other countries' are
## C26Lower's.
##
##  - The Non-League Premier is played: one up and a play-off winner (2nd to 7th) to Fourth Division, four down. Under it the
##    Non-League North and South, two divisions side by side feeding the one: each sends up its champions and a
##    play-off winner, and loses four to the leagues below, which aren't played; clubs of those come up, drawn at random.
##  - Each summer the 48 clubs are shared between North and South by how far north they are (data/club_latitudes.json), a
##    club staying on its side when it's close.
##  - Your own club never drops out of the North or South: it is let off (there is no division below to play in).
##  - Their squads are the team lists' (C26NonLeague.lists), with your edits. Their strength is on the same curve of
##    strength against rating as the 92 clubs above.
##  - The English Cup starts at the fourth qualifying round with all of them, and eight clubs from lower still.
##  - Money: part-timers on small wages (C26Market.WAGE_TIER), small prizes for places (C26Money.PLACE); computer clubs
##    down here sign only free players (amateur()); cup rounds won pay at once (ROUND_PRIZES), and a cup tie pays a
##    share of the gate (tie_over()), so a good run can pay for better players. Every figure is v2's own; the English Cup's
##    prizes are about the real ones, from memory, unverified.

const PARENT := "Non-League Premier"
const SIDES := ["Non-League North", "Non-League South"]
const FIRST := 5                # the first tier of part-timers
const STAY := 0.3               # degrees of latitude a club may be past the middle and stay on its side
const LATITUDES := "res://data/club_latitudes.json"
const NEWCOMER := 46            # a club that comes up from below the North and South
const CUP_CLUBS := 8
const ROUND_PRIZES := {"Qualifying 3": 5625, "Qualifying 4": 9375, "Round 1": 45000, "Round 2": 75000, "Round 3": 115000,
	"Round 4": 120000, "Round 5": 225000, "Quarter-final": 450000}
const CROWD := [40000, 20000, 9000, 4500, 2000, 900]   # at a cup tie, by the home club's tier
const TICKET := 14
const GATE_SHARE := 0.45


static func on() -> bool:
	return bool(Settings.get_value("teams", "non_league"))


static func has(c: C26Career) -> bool:
	return bool(c.rules.get("pyramid", false))


## Whether a club is one of those that pay no fees: part-timers.
static func amateur(c: C26Career, id: String) -> bool:
	return has(c) and C26Market._tier_of(c, id) >= FIRST and not C26Abroad.has(c, id)


# ---- the start ----

## The English pack with the two divisions put in; any other pack, or with the option off, as it is.
static func pack(p: Dictionary) -> Dictionary:
	if p.has("rules"):
		return C26Lower.pack(p)   # another country's
	if p.get("pyramid", false) or not on():
		return p
	var parent := {}
	for d in p.get("divisions", []):
		if d.name == PARENT:
			parent = d
	if parent.is_empty() or (p.teams as Array).filter(func(t): return t.division == PARENT).is_empty():
		return p
	var out := p.duplicate()
	out.pyramid = true
	out.divisions = (p.divisions as Array).duplicate()
	out.teams = (p.teams as Array).duplicate()
	var clubs := C26NonLeague.by_league()
	for side in SIDES:
		var d: Dictionary = parent.duplicate(true)
		d.name = side
		d.tier = FIRST + 1
		out.divisions.append(d)
		for name in clubs[side]:
			out.teams.append({"id": C26NonLeague.id_of(name), "name": name, "division": side, "tier": FIRST + 1})
	return out


## The rules for it, in the career's own copy.
static func rules(r: Dictionary, p: Dictionary) -> void:
	r.pyramid = true
	r.feeder.divisions = []
	for side in SIDES:
		r.tie_breaks[side] = r.tie_breaks[PARENT].duplicate(true)
		r.playoffs[side] = r.playoffs[PARENT].duplicate(true)
	var fa: Dictionary = r.cups.FA
	fa.feeder_entrants = CUP_CLUBS
	fa.round_prizes = ROUND_PRIZES.duplicate()
	if p.get("cup_rounds", []).any(func(x): return x.get("cup_id", "") == "FA" and x.round_name == "Qualifying 4"):
		fa.start_round = "Qualifying 4"
		fa.preliminary = "Qualifying 3"
		fa.entry = {"Qualifying 4": [5, 6, "feeder"], "Round 1": [3, 4], "Round 3": [1, 2]}
		r.calendar.cup_rounds.FA["Qualifying 3"] = 6
	else:
		fa.entry = {"Round 1": [3, 4, 5, "feeder"], "Round 3": [1, 2]}


static var _squads := {}
static var _squads_key := ""

## The part-timers' squads as the team lists have them, club id -> squad, the base's and your own edits made.
static func squads(p: Dictionary, edits := true) -> Dictionary:
	if not p.get("pyramid", false):
		return C26Lower.squads(p)
	var mine: Dictionary = Teams.pack().teams if edits else {}
	var key := "%s|%s|%d" % [p.get("id", ""), TeamBase.stamp(), hash(mine)]
	if key == _squads_key:
		return _squads
	var out := {}
	var ids := {}
	for t in p.teams:
		if int(t.tier) >= FIRST:
			ids[String(t.name)] = String(t.id)
	for l in C26NonLeague.lists(p, C26Squads.load_raw(String(p.get("id", ""))), 1 + SIDES.size()):
		for club in l[1]:
			var sq: Dictionary = club[2]
			var at := C26Teams.file_for(String(l[0])) + ":" + String(club[0]).substr(0, 19).strip_edges()
			for e in [TeamBase.of(at), mine.get(at, {})]:
				if not e.is_empty():
					sq = C26Squads.apply_edits(sq, e)
			if ids.has(String(club[0])):
				out[ids[String(club[0])]] = sq
	_squads = out
	_squads_key = key
	return out


## A club's strength from its eleven, on the career's curve (C26Career.fit_curve).
static func place(c: C26Career, id: String) -> void:
	var sq := C26Market.squad(c, id)
	var rating := C26Moves.eleven_average(sq)
	if c.curve.size() != 2 or rating <= 0.0:
		return
	c.strength[id] = roundf(exp(float(c.curve[0]) + float(c.curve[1]) * rating) * 1000000.0) / 1000000.0   # as C26Career.strength_now
	c.strength_base[id] = [C26Squads.strength(sq), c.strength[id], rating]


# ---- the summer ----

static var _lat := {}

static func latitude(name: String) -> float:
	if _lat.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(LATITUDES))
		_lat = d.clubs if d is Dictionary else {"": 0.0}
	return float(_lat.get(name, 52.5))


## The clubs of the leagues below the North and South: id -> name. divisions: those that play.
static func pool(c: C26Career, divisions: Array) -> Dictionary:
	var out := {}
	for x in C26NonLeague.all():
		out[C26NonLeague.id_of(x[0])] = String(x[0])
	for id in c.clubs:
		if bool(c.clubs[id].get("minnow", false)):
			out[id] = String(c.clubs[id].name)
	for d in divisions:
		for id in d.teams:
			out.erase(id)
	return out


## The next season's divisions: [{name, teams}]. finals: each division's {order, up, down} (C26Career.next_season).
static func moves(c: C26Career, finals: Array, errors: Array) -> Array:
	var was: Array = c.season.s.divisions
	var sides := []
	var parent := -1
	for di in was.size():
		if String(was[di].name) in SIDES:
			sides.append(di)
		elif String(was[di].name) == PARENT:
			parent = di
	var out := []
	for di in parent + 1:
		var keep: Array = was[di].teams.filter(func(t): return not t in finals[di].up and not t in finals[di].down)
		if di > 0:
			keep.append_array(finals[di - 1].down)
		for dj in ([di + 1] if di < parent else sides):
			keep.append_array(finals[dj].up)
		if keep.size() != was[di].teams.size():
			errors.append("%s would have %d clubs (%d before)" % [was[di].name, keep.size(), was[di].teams.size()])
		for id in keep if di < parent else []:
			_grow(c, id, di)
		out.append({"name": was[di].name, "teams": keep})
	var all: Array = finals[parent].down.duplicate()
	var lean := {}   # a little for the side a club is on
	var gone := []
	for k in sides.size():
		for id in was[sides[k]].teams:
			lean[id] = STAY if k == 0 else -STAY
			if id in finals[sides[k]].down:
				gone.append(id)
			elif not id in finals[sides[k]].up:
				all.append(id)
	var below := pool(c, was)
	for id in gone:
		_drop(c, id)
	var ids := below.keys()
	ids.sort()
	var r := C26Ages._rng(c, "newcomers")
	var want := 0
	for di in sides:
		want += was[di].teams.size()
	while all.size() < want and not ids.is_empty():
		var id: String = ids.pop_at(r.randi() % ids.size())
		_forget(c, id)
		c.clubs[id] = {"name": below[id], "placeholder": false, "village": true, "nl": true, "level": C26NonLeague.spread(below[id], NEWCOMER, 2)}
		all.append(id)
	if all.size() != want:
		errors.append("the North and South would have %d clubs" % all.size())
	var north := {}
	for id in all:
		north[id] = latitude(String(c.clubs[id].name)) + float(lean.get(id, 0.0))
	all.sort_custom(func(a, b): return north[a] > north[b] or (north[a] == north[b] and String(a) < String(b)))
	var at := 0
	for di in sides:
		var n: int = was[di].teams.size()
		out.append({"name": was[di].name, "teams": all.slice(at, at + n)})
		at += n
	return out


## The League's clubs need a proper ground: a club up from a village one has at least this many seats, and keeps them.
const GROUNDS := [15000, 10000, 7000, 5000]   # by tier; v2's figures
static func _grow(c: C26Career, id: String, di: int) -> void:
	if c.clubs[id].has("nl") and Stadiums.capacity(String(c.clubs[id].name)) < GROUNDS[mini(di, GROUNDS.size() - 1)]:
		c.clubs[id].seats = maxi(int(c.clubs[id].get("seats", 0)), GROUNDS[mini(di, GROUNDS.size() - 1)])


## Tells Stadiums which of the career's clubs have village grounds, and how big the others from non-league have become.
static func grounds(c: C26Career) -> void:
	Stadiums.non_league = c.non_league()
	Stadiums.grown = {}
	for id in c.clubs:
		if not c.clubs[id].has("nl"):
			continue
		# A known one by its whole name too: the match team's is cut to 19 letters. And yours, with a stand built.
		var seats := maxi(int(c.clubs[id].get("seats", 0)), Stadiums.proper(c.game_name(id)))
		if seats <= 0 and id == c.club and not Stadiums.non_league.has(c.game_name(id).substr(0, 19)):
			seats = C26Stadium.base(c)
		if seats > 0:
			Stadiums.grown[c.game_name(id).substr(0, 19)] = seats


## The same before a career starts, for the choice of club.
static func pack_grounds(p: Dictionary) -> void:
	Stadiums.grown = {}
	Stadiums.non_league = {}
	for t in p.get("teams", []) if p.get("pyramid", false) or p.get("lower", false) else []:
		if int(t.tier) >= FIRST or (t.has("rating") and C26Moves.eleven_average(squads(p).get(t.id, {})) < C26Lower.VILLAGE):
			var key := String(t.name).to_upper().substr(0, 19)
			if Stadiums.proper(String(t.name)) <= 0:
				Stadiums.non_league[key] = String(t.name).to_upper()
			else:
				Stadiums.grown[key] = Stadiums.capacity(String(t.name))
		elif t.has("rating") and Stadiums.capacity(String(t.name)) <= 0:   # as it will be in the career (C26Lower.begin)
			Stadiums.grown[String(t.name).to_upper().substr(0, 19)] = GROUNDS[int(t.tier) - 1]


static func _forget(c: C26Career, id: String) -> void:
	for what in [c.squads, c.strength, c.strength_base, c.injuries, c.suspensions, c.sponsors, c.budgets, c._bills]:
		what.erase(id)
	C26Books.forget(c, id)
	C26Boards.forget(c, id)


## A club that goes down out of the North or South: no more than a name for the cup's draw.
static func _drop(c: C26Career, id: String) -> void:
	_forget(c, id)
	c.clubs[id] = {"name": c.clubs[id].name, "placeholder": false, "minnow": true, "tier": 7}


# ---- cup money ----

## A cup tie is over (C26Season.on_tie): the round's prize to the winner, and a share of the gate to a small club in it.
static func tie_over(c: C26Career, cup_id: String, ri: int, t: Dictionary) -> void:
	if not has(c):
		return
	var cup: Dictionary = c.season.s.cups[cup_id]
	var prizes: Dictionary = c.rules.cups.get(cup_id, {}).get("round_prizes", {})
	_pay(c, String(t.winner), int(prizes.get(String(cup.rounds[ri].name), 0)), "cups")
	if cup_id == "FA" and not bool(t.neutral):
		var home := clampi(C26Market._tier_of(c, String(t.a)), 1, CROWD.size())
		var money := int(int(CROWD[home - 1]) * TICKET * GATE_SHARE / 100.0) * 100
		for id in [t.a, t.b]:
			if amateur(c, String(id)):
				_pay(c, String(id), money, "gates")


static func _pay(c: C26Career, id: String, amount: int, kind: String) -> void:
	if amount <= 0 or bool(c.clubs.get(id, {}).get("minnow", false)):
		return
	C26Market.add_budget(c, id, amount, kind)
	if id == c.club:
		c.wages.cups = int(c.wages.get("cups", 0)) + amount
