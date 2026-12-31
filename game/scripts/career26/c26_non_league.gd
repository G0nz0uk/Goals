class_name C26NonLeague
extends RefCounted
## v2 (owner, 19 Dec: "you can get drawn against teams in the national league or much much lower, their ovr will
## be 40s and lower"; "just getting the lower league team names, players can be made up"): the clubs of tiers 6 and 7
## (data/non_league.json, the owner's list) in an English career's English Cup. The Non-League Premier's 24 leave the first
## round eight short of its 32 non-league places: eight clubs are drawn from the list each season, always the same
## ones for a career and year. They play in nothing else: not in the pool Fourth Division's new clubs come from, the
## transfer market, the sponsors or the summers. Their players are made up for the season (C26Ages.make_squad) and
## gone after it. All have village grounds (Stadiums.is_village).
## "yeah" (19 Dec) to the same in other countries' cups, filling their first rounds: France, Spain, Germany, the
## Netherlands, Scotland and Wales from the owner's lists, Italy from the world file. Third-level clubs abroad have small grounds. The ratings are v2's figures.
const LIST := "res://data/non_league.json"
const RATING := {6: 49, 7: 41}   # their elevens' average, EVEN either way by club (tier 6 was 47 to 1.3.7; it plays in the career now)
const EVEN := 2
const EVEN_6 := 3
const EVEN_LOW := 4              # below LOW: "the very low leagues maybe make some late 30s" (the owner, 19 Dec)
const LOW := 44
static var _all: Array = []      # [[name, tier]]


static func all() -> Array:
	if _all.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(LIST))
		if d is Dictionary:
			for league in d.clubs:
				for name in d.clubs[league].names:
					_all.append([String(name), int(d.clubs[league].tier)])
	return _all


## The list by league: [[league, [[name, tier]]]], for the team lists (C26Teams), the names shortened to fit.
static func leagues() -> Array:
	var d = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	var out := []
	for league in (d.clubs if d is Dictionary else {}):
		out.append([String(league).replace(" Premier Division", "").replace("League Premier ", "League "), d.clubs[league].names.map(func(n): return [String(n), int(d.clubs[league].tier)])])
	return out


## league -> its clubs' names.
static func by_league() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	var out := {}
	for league in (d.clubs if d is Dictionary else {}):
		out[league] = d.clubs[league].names.map(func(n): return String(n))
	return out


## The non-league lists after Fourth Division, made up the same every time: [[league, [[name, tier, squad]]]], the National
## League (the pack's clubs) and the list's leagues, the first `most` of them. Fourth Division's players are who they take after.
static func lists(pack: Dictionary, squads: Dictionary, most := 99) -> Array:
	var likes := [[], [], [], []]
	var pool := {}
	var names := {}
	for t in pack.get("teams", []):
		if squads.has(t.id):
			var players: Array = squads[t.id].players
			for p in players:
				names[String(p.name)] = true
			if t.division == C26Teams.DIVISIONS[-1]:
				C26Ages._add_names(pool, players)
				for p in players:
					likes[clampi(int(p.position), 0, 3)].append(p)
	if likes.any(func(l): return l.is_empty()):
		return []
	var out := [["Non-League Premier", pack.get("teams", []).filter(func(t): return t.division == "Non-League Premier").map(func(t): return [String(t.name), 5, String(t.id)])]]
	out.append_array(leagues())
	out = out.slice(0, most)
	var palette := Kits.palette(OriginalBinary.file("master.dex"))
	for l in out:
		l[1] = l[1].map(func(club):
			var level: int = rating(club[0], club[1]) if int(club[1]) > 5 else C26Ages.feeder_rating(club[2])
			var r := RandomNumberGenerator.new()
			r.seed = hash("squad:" + String(club[0]))
			return [club[0], club[1], C26Ages.make_squad(club[0], level, likes, C26Ages.ENGLISH, names, pool, r, palette)])
	return out


static func id_of(name: String) -> String:
	return "nl_" + name.to_lower().replace("&", "and").replace("'", "").replace(".", "").replace("-", "_").replace(" ", "_")


static func rating(name: String, tier: int) -> int:
	return spread(name, int(RATING[6]), EVEN_6) if tier == 6 else _spread(name, int(RATING.get(tier, 41)))


## Tier 6 as it was to 1.3.7, for careers without the North and South.
static func rating_before(name: String) -> int:
	return _spread(name, 47)


static func _spread(name: String, about: int) -> int:
	return spread(name, about, EVEN if about >= LOW else EVEN_LOW)


static func spread(name: String, about: int, even: int) -> int:
	return about + (hash("level:" + name) & 0x7fffffff) % (2 * even + 1) - even


## Another country's: [[name, tier, rating, whether they have village grounds]]. Italy's lower divisions are in the
## world file (C26World.lower), so those clubs come with their own players: [name, tier, 0, village, squad].
static var _countries := {}
static func others(country: String) -> Array:
	if not _countries.has(country):
		var out := []
		var d = JSON.parse_string(FileAccess.get_file_as_string(LIST))
		for l in (d.get("countries", {}).get(country, []) if d is Dictionary else []):
			for name in l.names:
				out.append([String(name), int(l.tier), _spread(String(name), int(l.rating)), int(l.rating) < 57])
		_countries[country] = out
	return _countries[country] if country != "Italy" else C26World.lower(country)


## The empty places in the cup's first round (they were byes): England's to 32 non-league clubs, another country's
## to the round's full size.
static func _places(c: C26Career, feeder: Array) -> int:
	if not c.pack_id.begins_with(C26World.PREFIX):
		return int(c.rules.get("cups", {}).get("FA", {}).get("feeder_entrants", 0)) - feeder.size()
	var rounds: int = c._pack.get("cup_rounds", []).filter(func(r): return r.cup_id == "CUP").size()
	var own := c.clubs.values().filter(func(x): return not bool(x.get("foreign", false)) and not bool(x.get("minnow", false)) and not C26Seconds.SIDES.has(String(x.name))).size()   # second teams leave theirs to small clubs
	return (1 << rounds) - own if rounds > 0 else 0


## This season's clubs for the cup, made known to the career; last season's are cleared away (their names stay,
## for the history). [] where the cup has no places left, and in countries without a list.
static func draw(c: C26Career, feeder: Array, divisions := []) -> Array:
	for id in c.clubs:
		if bool(c.clubs[id].get("minnow", false)):
			for what in [c.squads, c.strength, c.strength_base, c.injuries, c.suspensions]:
				what.erase(id)
	if C26Lower.has(c) and c.country() != "Italy":
		return []   # they play in the divisions
	var abroad := c.pack_id.begins_with(C26World.PREFIX)
	var places := _places(c, feeder)
	var left: Array = (others(c.country()) if abroad else all()).duplicate()
	left = left.filter(func(x): return not C26Seconds.SIDES.has(String(x[0])))
	if C26Lower.has(c):   # Italy: those not in Italy 3 or above
		var plays := {}
		for d in divisions if not divisions.is_empty() else (c.season.s.divisions if c.season != null else []):
			for id in d.teams:
				plays[String(c.clubs[id].name)] = true
		left = left.filter(func(x): return not plays.has(String(x[0])))
	if C26Pyramid.has(c):   # the leagues below those that play
		var below := C26Pyramid.pool(c, divisions)
		left = below.keys()
		left.sort()
		left = left.map(func(id): return [below[id], 7, id])
	var r := RandomNumberGenerator.new()
	r.seed = hash(["non-league", str(c.rng.seed), c.year])   # its own numbers: the career's draws don't change
	var out := []
	while out.size() < places and not left.is_empty():
		var club: Array = left.pop_at(r.randi_range(0, left.size() - 1))
		var id: String = club[2] if C26Pyramid.has(c) else id_of(club[0])
		if id in out:
			continue
		c.clubs[id] = {"name": club[0], "placeholder": false, "minnow": true, "tier": club[1]}
		var level := rating(club[0], club[1]) if C26Pyramid.has(c) or int(club[1]) != 6 else rating_before(club[0])
		if abroad:
			level = int(club[2])
			c.clubs[id].village = club[3]
			if club.size() > 4:
				c.squads[id] = C26Market.best_eleven(C26World.squad_of(club[4][0], club[4][1]), {})
				for p in c.squads[id].players:
					C26Ages.guess_born(p)
				level = roundi(C26Moves.eleven_average(c.squads[id]))
				c.clubs[id].village = level < 57
			c.clubs[id].rating = level
		else:
			var mine := edited(c._pack, String(club[0]))
			if not mine.is_empty():
				c.squads[id] = C26Market.best_eleven(mine, {})
				for p in c.squads[id].players:
					C26Ages.guess_born(p)
				level = roundi(C26Moves.eleven_average(c.squads[id]))
		c.strength[id] = _strength(c, club[0], club[1], level)
		if c.squads.has(id):
			C26Market.rebase(c, id)
		out.append(id)
	return out


## The players you gave one of these clubs in the team editor or a spreadsheet, {} for a club you haven't changed (31 Dec: they had
## made-up ones in a career whatever you had imported).
static var _edited := {}
static var _edited_key := ""
static func edited(pack: Dictionary, name: String) -> Dictionary:
	if not bool(Settings.get_value("teams", "career_edits")):
		return {}
	var key := "%s|%d|%s" % [pack.get("id", ""), Teams.changes, TeamBase.stamp()]
	if key != _edited_key:
		_edited_key = key
		_edited = {}
		var edits: Dictionary = Teams.pack().teams
		var files := leagues().map(func(l): return C26Teams.file_for(String(l[0])) + ":")
		if edits.keys().any(func(k): return files.any(func(f): return String(k).begins_with(f))):
			for l in lists(pack, C26Squads.load_raw(String(pack.get("id", "")))):
				for club in l[1]:
					var at := C26Teams.file_for(String(l[0])) + ":" + String(club[0]).substr(0, 19).strip_edges()
					if edits.has(at):
						var sq: Dictionary = club[2]
						for e in [TeamBase.of(at), edits[at]]:
							if not e.is_empty():
								sq = C26Squads.apply_edits(sq, e)
						_edited[String(club[0])] = sq
	return (_edited[name] as Dictionary).duplicate(true) if _edited.has(name) else {}


## On the career's own curve of strength against rating (C26Career.fit_curve), so the results it works out know
## how far below they are.
static func _strength(c: C26Career, name: String, tier: int, level: int) -> float:
	if c.curve.size() == 2:
		return exp(float(c.curve[0]) + float(c.curve[1]) * level)
	return C26Career._strength_for(id_of(name), tier)
