class_name C26Europe
extends RefCounted
## v2 (owner, 13 Dec: "add the European Champions and other European competitions to the career
## mode. Top 4 teams for example in the league go into the European Champions the following
## season; if you start a career this needs to all be pre-populated though, so pick the top
## teams"). Three competitions each season, as cups of the season (C26Season.s.cups, so the
## draws, two-legged ties, aggregate, extra time and penalties, results, scorers and the cup
## screens are the cups' own):
##  - EUROPEAN CHAMPIONS (id "UCL"): the career's top division's first 4;
##  - EUROPEAN SHIELD ("UEL"): the next 2; EUROPEAN PLATE ("UECL"): the next 1 (more if the
##    rules give more European places);
## filled to 32 clubs each with the strongest first-division clubs of the other countries in
## the OpenSWOS world file (C26World), each country with its own places (PLACES).
## The career's own places: by last season's table (C26Career.next_season's "european"); the
## first season by squad strength (C26Career.start). Rounds: Round of 32, Round of 16,
## quarter-finals and semi-finals over two legs (aggregate, then extra time and penalties in the
## second leg; no away goals, as UEFA since 2021), the final one match at a neutral ground.
## All assumed (v2's): the real competitions have a league phase of 36 clubs and qualifying
## rounds; the days (CALENDAR) are spread over the league's 46 days; prize money PRIZES.
## Foreign clubs' strengths: from the career's own clubs with the nearest squad figures
## (strength_for).

const COMPS := [["UCL", "EUROPEAN CHAMPIONS", 4], ["UEL", "EUROPEAN SHIELD", 2], ["UECL", "EUROPEAN PLATE", 1]]
const SIZE := 32
const ENGLAND := "England"
## Places by country: European Champions, European Shield, European Plate (19 Dec; the owner: Aarhus and Normandy Sky winning cups
## "look so wrong"). Near the real ones, whose qualifying rounds aren't played; unverified. Every other country's best
## clubs share the places left, one a country before any gets a second.
const PLACES := {"England": [4, 2, 1], "Spain": [4, 2, 1], "Italy": [4, 2, 1], "Germany": [4, 2, 1], "France": [3, 2, 1],
	"Netherlands": [2, 2, 1], "Portugal": [2, 2, 1], "Belgium": [2, 1, 1], "Turkey": [2, 1, 1], "Scotland": [1, 1, 2]}
const OTHER_PLACES := [1, 1, 1]   # your own country's, if it isn't listed
const ROUNDS := ["Round of 32", "Round of 16", "Quarter-final", "Semi-final", "Final"]
const CALENDAR := {"UCL": [7, 17, 27, 36, 48], "UEL": [8, 18, 28, 37, 47], "UECL": [9, 19, 29, 38, 47]}
## Winner, runner-up, each beaten semi-finalist (v2's figures, in the career's money).
const PRIZES := {"UCL": [80000000, 40000000, 15000000], "UEL": [25000000, 12000000, 5000000], "UECL": [10000000, 5000000, 2000000]}

static var _squads := {}      # foreign club id -> squad (C26Squads' shape), loaded once
static var _names := {}       # foreign club id -> name
static var _country := {}     # foreign club id -> country
static var _loaded := false
## Second divisions, for the transfer market only (C26Abroad.SECOND): they're in no table or cup here.
static var _seconds: Array = []
static var _below := {}       # their clubs: id -> true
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
	while load_step():
		pass


## One country more; false when all are in. The career's page takes a step a frame (20 Dec: the first look at the transfers
## stood still for over a second).
static var _left = null

## Read again when next needed: teams have been imported.
static func forget() -> void:
	_loaded = false
	_left = null
	for x in [_leagues, _seconds]:
		x.clear()
	for x in [_squads, _names, _country, _below, _began]:
		x.clear()


static func load_step() -> bool:
	if _loaded:
		return false
	if _left == null:
		_left = C26World.countries().map(func(c): return String(c.name))
	if not _left.is_empty():
		_load_country(_left.pop_front())
		return true
	_loaded = true
	_left = null
	_load_england()
	return false


static func _load_country(name: String) -> void:
	for c in [{"name": name}]:
		var pack := C26World.pack_for(String(c.name))
		if pack.is_empty() or pack.divisions.is_empty():
			continue
		var top_name: String = pack.divisions[0].name
		var sq := C26World.squads(String(pack.id), 2 if String(c.name) in C26Abroad.SECOND else 1)
		var ids := []
		for t in pack.teams:
			if String(t.division) == top_name and sq.has(t.id):
				_squads[String(t.id)] = sq[t.id]
				_names[String(t.id)] = String(t.name)
				_country[String(t.id)] = String(c.name)
				ids.append(String(t.id))
		if ids.size() >= 4:
			_leagues.append({"name": top_name, "country": String(c.name), "teams": ids})
		if String(c.name) in C26Abroad.SECOND and pack.divisions.size() > 1:
			var second: String = pack.divisions[1].name
			var below := []
			for t in pack.teams:
				if String(t.division) == second and sq.has(t.id):
					_squads[String(t.id)] = sq[t.id]
					_names[String(t.id)] = String(t.name)
					_country[String(t.id)] = String(c.name)
					_below[String(t.id)] = true
					below.append(String(t.id))
			if below.size() >= 4:
				_seconds.append({"name": second, "country": String(c.name), "teams": below, "second": true})


## England's clubs come from the English pack, not the world file: for careers in other countries (19 Dec).
static func _load_england() -> void:
	for id in C26Pack.installed():
		var pack := C26Pack.load_pack(String(id))
		if String(id).begins_with(C26World.PREFIX) or pack.get("divisions", []).is_empty() or _leagues.any(func(l): return l.country == ENGLAND):
			continue
		var top_name := String(pack.divisions[0].name)
		var sq := C26Squads.load_squads(String(id))
		if bool(Settings.get_value("teams", "career_edits")):
			sq = sq.merged(C26Squads.with_edits(pack, sq), true)
		var ids := []
		for t in pack.teams:
			if String(t.division) == top_name and sq.has(t.id):
				_squads[String(t.id)] = sq[t.id]
				_names[String(t.id)] = String(t.name)
				_country[String(t.id)] = ENGLAND
				ids.append(String(t.id))
		if ids.size() >= 4:
			_leagues.append({"name": top_name, "country": ENGLAND, "teams": ids})


## The career's own country as the world file names it.
static func own_country(c: C26Career) -> String:
	_load()
	if c.pack_id.begins_with(C26World.PREFIX):
		for id in _country:
			if String(id).begins_with(c.pack_id + "_"):
				return String(_country[id])
		return ""
	return ENGLAND


## Adds the season's European competitions to the career's season (after C26Season.create).
## standing: country -> its top division's clubs as they finished last season; the rest go by strength.
static func add(c: C26Career, standing := {}) -> void:
	if not available() or c.season == null:
		return
	_load()
	var s: Dictionary = c.season.s
	var own: Array = s.get("european", [])
	var own_land := own_country(c)
	var pairs := _pairs(c)
	var pool := []
	for id in _squads:
		if _below.has(id) or _country[id] == own_land or s.divisions.any(func(d): return d.teams.has(id)):
			continue
		pool.append([id, power_of(c, pairs, id)])
	pool.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and a[0] < b[0]))
	var by_land := {}   # country -> its clubs still without a place, best first
	var power := {}
	for p in pool:
		power[p[0]] = float(p[1])
		by_land.get_or_add(_country[p[0]], []).append(p[0])
	for land in standing:
		if by_land.has(land):
			var had: Array = by_land[land]
			by_land[land] = standing[land].filter(func(id): return id in had) + had.filter(func(id): return not id in standing[land])
	var places: Array = PLACES.get(own_land, OTHER_PLACES)
	var k := 0
	for ci in COMPS.size():
		var comp: Array = COMPS[ci]
		var n_own: int = places[ci] if ci < COMPS.size() - 1 else maxi(own.size() - k, 0)
		var mine: Array = own.slice(k, k + n_own)
		k += n_own
		var entrants: Array = mine.duplicate()
		for land in PLACES:
			for n in int(PLACES[land][ci]):
				if entrants.size() < SIZE and not by_land.get(land, []).is_empty():
					entrants.append(by_land[land].pop_front())
		while entrants.size() < SIZE:
			var next := by_land.keys().filter(func(land): return not PLACES.has(land) and not by_land[land].is_empty())
			if next.is_empty():
				next = by_land.keys().filter(func(land): return not by_land[land].is_empty())
			if next.is_empty():
				break
			next.sort_custom(func(x, y): return power[by_land[x][0]] > power[by_land[y][0]] or (power[by_land[x][0]] == power[by_land[y][0]] and String(x) < String(y)))
			for land in next:
				if entrants.size() < SIZE:
					entrants.append(by_land[land].pop_front())
		for id in entrants.slice(mine.size()):
			c.clubs[id] = {"name": _names[id], "placeholder": false, "squad": true, "foreign": true, "country": _country[id]}
			c.strength[id] = power[id]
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


## The clubs of the career's country in Europe next season, in the order add() shares them out: by the table, with
## the last European Shield place for the cup's winners and the last European Plate one for the league cup's
## (the next in the table if they're in already, or not in the new top division).
static func qualifiers(c: C26Career, order: Array, cup := "", league_cup := "") -> Array:
	var places: Array = PLACES.get(own_country(c), OTHER_PLACES)
	var out := order.slice(0, int(places[0]))
	for way in [[int(places[1]), cup], [int(places[2]), league_cup]]:
		var rest := order.filter(func(id): return not id in out)
		if way[0] > 0 and way[1] in rest:
			rest.erase(way[1])
			out.append_array(rest.slice(0, way[0] - 1) + [way[1]])
		else:
			out.append_array(rest.slice(0, way[0]))
	return out


## The leagues abroad as they finished: country -> clubs, for next season's places (add()).
static func standing(season: C26Season) -> Dictionary:
	var out := {}
	for i in season.s.get("abroad", []).size():
		out[String(season.s.abroad[i].country)] = season.abroad_table(i).map(func(r): return r.team)
	return out


## The English career's clubs as [squad figure, strength, eleven's average rating, id], the one scale for careers in every country (19 Dec: each
## country had its own, and those without a reference table came out nearly level: Munich Red won 44% of their leagues,
## Glasgow Green 38%, and anyone could win in Europe). [] for England's own careers, or without the English clubs.
static func world_scale(pack_id: String) -> Array:
	if not pack_id.begins_with(C26World.PREFIX) or not ClubStrength.enabled():
		return []
	for id in C26Pack.installed():
		if String(id).begins_with(C26World.PREFIX):
			continue
		var pack := C26Pack.load_pack(String(id))
		var squads := C26Squads.load_squads(String(id))
		var unplayed: Array = C26Career.default_rules().get("feeder", {}).get("divisions", [])
		var t := C26Career.new()
		var divisions := []
		for d in pack.get("divisions", []):
			if d.name in unplayed:
				continue
			var ids: Array = pack.teams.filter(func(x): return x.division == d.name and squads.has(x.id)).map(func(x): return x.id)
			for x in pack.teams:
				if x.id in ids:
					t.clubs[x.id] = {"name": x.name}
					t.strength[x.id] = 100.0 * pow(C26Squads.strength(squads[x.id]) / C26Career.SQUAD_MID, C26Career.SQUAD_POWER)
			divisions.append({"name": d.name, "teams": ids})
		if divisions.is_empty() or divisions[0].teams.is_empty():
			continue
		ClubStrength.apply_career(t, divisions, [])
		var out := []
		for x in t.strength:
			var best := C26Market.best_eleven(squads[x], {})
			out.append([C26Squads.strength(best), float(t.strength[x]), C26Moves.eleven_average(best), x])
		out.sort_custom(func(x, y): return x[0] > y[0])
		return out
	return []


## The career's own clubs as [squad figure, strength] (C26Career.strength_base), the
## strongest squads first.
static func _pairs(c: C26Career) -> Array:
	if not c.scale.is_empty():
		return c.scale
	var out := []
	for id in c.strength_base:
		var b: Array = c.strength_base[id]
		if float(b[0]) > 0.0 and not bool(c.clubs.get(id, {}).get("foreign", false)):
			out.append([float(b[0]), float(b[1])])
	out.sort_custom(func(x, y): return x[0] > y[0])
	return out


## A foreign club's strength: the average strength of the NEAREST career clubs with the closest
## squad figures (13 Dec: scaling the figure by one ratio made Madrid White as strong as a
## Second Division club, as the English strengths grow much faster than the figures at the top);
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


## A foreign club's strength today: the world file's side on the career's scale, moved on as the career's own clubs are
## (C26Career.strength_now) by its eleven now.
static var _began := {}   # club id -> [squad figure, eleven's average] in the world file
static func _start(id: String) -> Array:
	if not _began.has(id):
		var sq := C26Market.best_eleven(squad(id), {})
		_began[id] = [C26Squads.strength(sq), C26Moves.eleven_average(sq)]
	return _began[id]


## The average rating a club's eleven has in the world file, 0 for a club not in it.
static func first_eleven(id: String) -> float:
	return float(_start(id)[1]) if is_foreign(id) else 0.0


static func power_of(c: C26Career, pairs: Array, id: String) -> float:
	var now: Dictionary = c.squads[id] if c.squads.has(id) else C26Abroad.squad(c, id)
	if c.curve.is_empty():
		return strength_for(pairs, C26Squads.strength(now))
	var start := strength_for(pairs, float(_start(id)[0]))
	for x in c.scale:   # an English club abroad: its own strength, not its neighbours' (Manchester Blue came out level with Merseyside Red)
		if x.size() > 3 and x[3] == id:
			start = float(x[1])
	var rating := C26Moves.eleven_average(now) if c.squads.has(id) or C26Abroad.has(c, id) else float(_began[id][1])
	return c.strength_now(start, float(_began[id][1]), rating)


## v2 (owner, 13 Dec: "possible to add the other leagues in europe"): every other country's top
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
	var own_land := own_country(c)
	var days := 1
	for d in s.divisions:
		for r in d.rounds:
			days = maxi(days, int(r.day))
	var pairs := _pairs(c)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("abroad %d" % int(s.year))   # its own numbers: the career's draws are unchanged
	s.abroad = []
	for lg in _leagues:
		if String(lg.country) == own_land:
			continue
		var names := {}
		var power := {}
		for id in lg.teams:
			names[id] = String(_names[id])
			power[id] = snappedf(power_of(c, pairs, id), 0.01)
		var rounds := C26Season._round_robin(lg.teams, rng)
		var out := []
		for i in rounds.size():
			out.append({"day": 1 + int(round(float(i) * (days - 1) / maxf(rounds.size() - 1, 1))), "matches": rounds[i]})
		var mean := 0.0
		for id in power:
			mean += float(power[id]) / power.size()
		s.abroad.append({"name": C26World.called(String(lg.name)), "country": String(lg.country), "teams": lg.teams.duplicate(),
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
