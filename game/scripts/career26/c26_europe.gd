class_name C26Europe
extends RefCounted
## v2 (andre, 13 Dec: "add the Champions League and other European competitions to the career
## mode. Top 4 teams for example in the league go into the Champions League the following
## season; if you start a career this needs to all be pre-populated though, so pick the top
## teams"). Three competitions each season, as cups of the season (C26Season.s.cups, so the
## draws, two-legged ties, aggregate, extra time and penalties, results, scorers and the cup
## screens are the cups' own):
##  - CHAMPIONS LEAGUE (id "UCL"): the career's top division's first 4;
##  - EUROPA LEAGUE ("UEL"): the next 2; CONFERENCE LEAGUE ("UECL"): the next 1 (more if the
##    rules give more European places);
## filled to 32 clubs each with the strongest first-division clubs of the other countries in
## the OpenSWOS world file (C26World; at most PER_COUNTRY from one country in a competition).
## The career's own places: by last season's table (C26Career.next_season's "european"); the
## first season by squad strength (C26Career.start). Rounds: Round of 32, Round of 16,
## quarter-finals and semi-finals over two legs (aggregate, then extra time and penalties in the
## second leg; no away goals, as UEFA since 2021), the final one match at a neutral ground.
## All assumed (v2's): the real competitions have a league phase of 36 clubs and qualifying
## rounds; the days (CALENDAR) are spread over the league's 46 days; prize money PRIZES.
## Foreign clubs' strengths: from the career's own clubs with the nearest squad figures
## (strength_for).

const COMPS := [["UCL", "CHAMPIONS LEAGUE", 4], ["UEL", "EUROPA LEAGUE", 2], ["UECL", "CONFERENCE LEAGUE", 1]]
const SIZE := 32
const PER_COUNTRY := 4
const ROUNDS := ["Round of 32", "Round of 16", "Quarter-final", "Semi-final", "Final"]
const CALENDAR := {"UCL": [7, 17, 27, 36, 48], "UEL": [8, 18, 28, 37, 47], "UECL": [9, 19, 29, 38, 47]}
## Winner, runner-up, each beaten semi-finalist (v2's figures, in the career's money).
const PRIZES := {"UCL": [80000000, 40000000, 15000000], "UEL": [25000000, 12000000, 5000000], "UECL": [10000000, 5000000, 2000000]}

static var _squads := {}      # foreign club id -> squad (C26Squads' shape), loaded once
static var _names := {}       # foreign club id -> name
static var _country := {}     # foreign club id -> country
static var _loaded := false
static var _leagues: Array = []   # [{name, country, teams: [ids]}]: each country's top division


## Whether the world file is there to fill the competitions.
static func available() -> bool:
	return not C26World.countries().is_empty()


static func is_foreign(id: String) -> bool:
	_load()
	return _squads.has(id)


static func squad(id: String) -> Dictionary:
	_load()
	return _squads.get(id, {})


## Every first-division club of every country in the world file (not the career's own country).
static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	for c in C26World.countries():
		var pack := C26World.pack_for(String(c.name))
		if pack.is_empty() or pack.divisions.is_empty():
			continue
		var top_name: String = pack.divisions[0].name
		var sq := C26World.squads(String(pack.id))
		var ids := []
		for t in pack.teams:
			if String(t.division) == top_name and sq.has(t.id):
				_squads[String(t.id)] = sq[t.id]
				_names[String(t.id)] = String(t.name)
				_country[String(t.id)] = String(c.name)
				ids.append(String(t.id))
		if ids.size() >= 4:
			_leagues.append({"name": top_name, "country": String(c.name), "teams": ids})


## Adds the season's European competitions to the career's season (after C26Season.create).
static func add(c: C26Career) -> void:
	if not available() or c.season == null:
		return
	_load()
	var s: Dictionary = c.season.s
	var own: Array = s.get("european", [])
	var own_country := ""
	if c.pack_id.begins_with(C26World.PREFIX):
		for id in _country:
			if String(id).begins_with(c.pack_id + "_"):
				own_country = String(_country[id])
				break
	var pairs := _pairs(c)
	var pool := []
	for id in _squads:
		if _country[id] == own_country or s.divisions.any(func(d): return d.teams.has(id)):
			continue
		pool.append([id, strength_for(pairs, C26Squads.strength(_squads[id]))])
	pool.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and a[0] < b[0]))
	var taken := {}
	var k := 0
	for ci in COMPS.size():
		var comp: Array = COMPS[ci]
		var n_own: int = comp[2] if ci < COMPS.size() - 1 else maxi(own.size() - k, 0)
		var mine: Array = own.slice(k, k + n_own)
		k += n_own
		var per := {}
		var entrants: Array = mine.duplicate()
		for p in pool:
			if entrants.size() >= SIZE:
				break
			var id: String = p[0]
			if taken.has(id) or int(per.get(_country[id], 0)) >= PER_COUNTRY:
				continue
			taken[id] = true
			per[_country[id]] = int(per.get(_country[id], 0)) + 1
			entrants.append(id)
			c.clubs[id] = {"name": _names[id], "placeholder": false, "squad": true, "foreign": true, "country": _country[id]}
			c.strength[id] = float(p[1])
		if entrants.size() < SIZE:
			continue   # not enough clubs in the world file
		var days: Array = CALENDAR[comp[0]]
		var rounds := []
		for i in ROUNDS.size():
			var final := i == ROUNDS.size() - 1
			rounds.append({"name": ROUNDS[i], "day": int(days[i]), "legs": 1 if final else 2, "neutral": final,
				"settle": "extra_time_penalties" if final else "aggregate_extra_time_penalties",
				"entrants": entrants if i == 0 else [], "ties": [], "drawn": false, "size": SIZE >> i, "byes": []})
		s.cups[comp[0]] = {"name": comp[1], "rounds": rounds, "winner": "", "europe": true}
		for r in rounds:
			s.last_day = maxi(int(s.last_day), int(r.day) + (3 if int(r.legs) == 2 else 0))


## The career's own clubs as [squad figure, strength] (C26Career.strength_base), the
## strongest squads first.
static func _pairs(c: C26Career) -> Array:
	var out := []
	for id in c.strength_base:
		var b: Array = c.strength_base[id]
		if float(b[0]) > 0.0 and not bool(c.clubs.get(id, {}).get("foreign", false)):
			out.append([float(b[0]), float(b[1])])
	out.sort_custom(func(x, y): return x[0] > y[0])
	return out


## A foreign club's strength: the average strength of the NEAREST career clubs with the closest
## squad figures (13 Dec: scaling the figure by one ratio made Real Madrid as strong as a
## Championship club, as the English strengths grow much faster than the figures at the top);
## a squad stronger than all of them gets the strongest's strength scaled by the figures.
const NEAREST := 4
static func strength_for(pairs: Array, figure: float) -> float:
	if pairs.is_empty():
		return figure
	if figure >= float(pairs[0][0]):
		return float(pairs[0][1]) * figure / float(pairs[0][0])
	var by := pairs.duplicate()
	by.sort_custom(func(x, y): return absf(x[0] - figure) < absf(y[0] - figure))
	var total := 0.0
	var n := mini(NEAREST, by.size())
	for k in n:
		total += float(by[k][1])
	return total / n


## v2 (andre, 13 Dec: "possible to add the other leagues in europe"): every other country's top
## division played alongside the career's, on quick results with the clubs' strengths
## (strength_for), so their tables can be followed. Nothing carries over between seasons: each
## season is the world file's clubs again. Stored in the season (s.abroad): {name, country,
## teams, names, power, rounds: [{day, matches}]}, about 25 KB a league.
const MAX_ABROAD := 12
static func add_leagues(c: C26Career) -> void:
	if not available() or c.season == null:
		return
	_load()
	var s: Dictionary = c.season.s
	var own_country := ""
	for id in _country:
		if c.pack_id.begins_with(C26World.PREFIX) and String(id).begins_with(c.pack_id + "_"):
			own_country = String(_country[id])
			break
	var days := 1
	for d in s.divisions:
		for r in d.rounds:
			days = maxi(days, int(r.day))
	var pairs := _pairs(c)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("abroad %d" % int(s.year))   # its own numbers: the career's draws are unchanged
	s.abroad = []
	for lg in _leagues:
		if String(lg.country) == own_country:
			continue
		var names := {}
		var power := {}
		for id in lg.teams:
			names[id] = String(_names[id])
			power[id] = snappedf(strength_for(pairs, C26Squads.strength(_squads[id])), 0.01)
		var rounds := C26Season._round_robin(lg.teams, rng)
		var out := []
		for i in rounds.size():
			out.append({"day": 1 + int(round(float(i) * (days - 1) / maxf(rounds.size() - 1, 1))), "matches": rounds[i]})
		var mean := 0.0
		for id in power:
			mean += float(power[id]) / power.size()
		s.abroad.append({"name": String(lg.name), "country": String(lg.country), "teams": lg.teams.duplicate(),
			"names": names, "power": power, "rounds": out, "mean": mean})
	# The MAX_ABROAD strongest leagues only (the world file has about 50 countries: a long list and
	# a big save), strongest first.
	s.abroad.sort_custom(func(x, y): return float(x.mean) > float(y.mean))
	s.abroad = s.abroad.slice(0, MAX_ABROAD)


## Prize money for the European competitions: {club id: money}.
static func prizes(cups: Dictionary) -> Dictionary:
	var out := {}
	for id in PRIZES:
		if not cups.has(id) or cups[id].rounds.size() < 2:
			continue
		var rounds: Array = cups[id].rounds
		var final_tie: Dictionary = rounds[-1].ties[0] if not rounds[-1].ties.is_empty() else {}
		var w := String(final_tie.get("winner", ""))
		if w == "":
			continue
		out[w] = int(out.get(w, 0)) + int(PRIZES[id][0])
		var loser := String(final_tie.b if w == final_tie.a else final_tie.a)
		out[loser] = int(out.get(loser, 0)) + int(PRIZES[id][1])
		for t in rounds[-2].ties:
			var beaten := String(t.b if t.winner == t.a else t.a)
			if String(t.winner) != "":
				out[beaten] = int(out.get(beaten, 0)) + int(PRIZES[id][2])
	return out
