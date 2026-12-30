class_name C26Ballon
extends RefCounted
## v2 (owner, 21 Dec: "the Ballon d'Or for the best player in the world, this is normally announced in October of each year and
## looks back at the previous season and also how they played in the World Finals or European Finals"). Every figure here is v2's own.
##
## At a season's end every player of the career's top division and of the strongest leagues abroad (LEAGUES) is given points
## for his average rating, goals, assists, how good he is, how strong his league is, and the titles his club won
## (season_end, before the summer's moves); the summer's tournament adds its goals, men of the match and winners (summer).
## The best TOP are kept in C26Career.ballon, {year, season, list: [{name, club, points, avg, apps, goals, assists, why}]}, and
## shown from October of that year (announced).
##
## Leagues abroad are played on scores alone, so their players' figures are made up here from their clubs' real scores
## with the quick results' own rule (MatchRating.quick), and their European matches are added.

const LEAGUES := 6
const TOP := 10
const KEEP := 120          # players carried from the season's end to the summer
const MIN_APPS := 15
const GOOD := 77           # nobody rated under this abroad is worth working out
const MONTH := 10
const AVERAGE := 1.8       # for each tenth of his average over 6.5, at a top league's club
const CLASS := 1.7         # for each point of his overall over 80
const A_GOAL := 0.5
const AN_ASSIST := 0.45
const DEFENCE := [10.0, 7.0, 3.0, 0.0]   # voters forget those who don't score; these don't
const TITLE := 7.0
const CUP := 2.5
const EUROPE := {"UCL": [12.0, 4.0], "UEL": [4.0, 1.0], "UECL": [2.0, 0.5]}   # won, lost in the final
const NATIONS := {"world": 14.0, "euro": 11.0, "africa": 4.0, "nations": 3.0}
const NATION_GOAL := {"world": 2.0, "euro": 1.8, "africa": 0.7, "nations": 0.8}


static func _award(points: Dictionary, club: String, n: float, why: String) -> void:
	if club != "":
		var e: Array = points.get_or_add(club, [0.0, []])
		e[0] = float(e[0]) + n
		e[1].append(why)


static func season_end(c: C26Career) -> Array:
	var s: Dictionary = c.season.s
	if s.divisions.is_empty():
		return []
	var honours := {}   # club -> [points, [what for]]
	for id in EUROPE:
		if s.cups.has(id) and not s.cups[id].rounds.is_empty() and s.cups[id].rounds[-1].ties.size() == 1:
			var t: Dictionary = s.cups[id].rounds[-1].ties[0]
			var w := String(t.get("winner", ""))
			if w != "":
				_award(honours, w, float(EUROPE[id][0]), String(s.cups[id].name).to_upper())
				_award(honours, String(t.b if w == t.a else t.a), float(EUROPE[id][1]), "%s FINAL" % String(s.cups[id].name).to_upper())
	for id in s.cups:
		if not EUROPE.has(id) and id != "CS":
			_award(honours, C26Career._cup_winner(s.cups[id]), CUP, String(s.cups[id].name).to_upper())
	var own_mean := 0.0
	for id in s.divisions[0].teams:
		own_mean += float(c.strength.get(id, 50.0)) / s.divisions[0].teams.size()
	var best_mean := own_mean
	var abroad: Array = s.get("abroad", []).slice(0, LEAGUES)
	for lg in abroad:
		best_mean = maxf(best_mean, float(lg.mean))
	var pstats: Dictionary = s.get("pstats", {})
	var found := []
	var table := c.season.table(0)
	if not table.is_empty():
		_award(honours, String(table[0].team), TITLE * own_mean / best_mean, "%s CHAMPIONS" % String(s.divisions[0].name).to_upper())
	for id in s.divisions[0].teams:
		for p in C26Market.squad(c, id).get("players", []):
			var e: Dictionary = pstats.get("%s|%s" % [id, String(p.name)], {})
			if not e.is_empty():
				_enter(found, p, id, [int(e.a), int(e.r), int(e.g), int(e.get("s", 0))], sqrt(own_mean / best_mean), honours)
	for i in abroad.size():
		var lg: Dictionary = abroad[i]
		var tb := c.season.abroad_table(i)
		if not tb.is_empty():
			_award(honours, String(tb[0].team), TITLE * float(lg.mean) / best_mean, "%s CHAMPIONS" % String(lg.country).to_upper())
		for id in lg.teams:
			var sq := C26Market.squad(c, id)
			if not sq.get("players", []).any(func(p): return PlayerRating.of_dict(p) >= GOOD):
				continue
			var made := _made_up(c, lg, id, sq)
			for p in sq.players:
				if PlayerRating.of_dict(p) < GOOD or not made.has(String(p.name)):
					continue
				var f: Array = made[String(p.name)]
				var e: Dictionary = pstats.get("%s|%s" % [id, String(p.name)], {})
				if not e.is_empty():
					f = [int(f[0]) + int(e.a), int(f[1]) + int(e.r), int(f[2]) + int(e.g), int(f[3]) + int(e.get("s", 0))]
				_enter(found, p, id, f, sqrt(float(lg.mean) / best_mean), honours)
	found.sort_custom(_first)
	return found.slice(0, KEEP)


static func _first(a: Dictionary, b: Dictionary) -> bool:
	return a.points > b.points or (a.points == b.points and a.name < b.name)


## f: [matches, ratings added up in tenths, goals, assists].
static func _enter(found: Array, p: Dictionary, club: String, f: Array, league: float, honours: Dictionary) -> void:
	if int(f[0]) < MIN_APPS:
		return
	var avg := float(f[1]) / float(f[0])
	var why: Array = honours.get(club, [0.0, []])
	var points := (maxf(avg - 65.0, 0.0) * AVERAGE + float(f[2]) * A_GOAL + float(f[3]) * AN_ASSIST) * league
	points += maxf(PlayerRating.of_dict(p) - 80.0, 0.0) * CLASS + float(DEFENCE[clampi(int(p.position), 0, 3)]) * clampf((avg - 68.0) / 8.0, 0.0, 1.0)
	points += float(why[0]) * clampf(float(f[0]) / 30.0, 0.0, 1.0)
	found.append({"name": String(p.name), "club": club, "points": snappedf(points, 0.01), "avg": roundi(avg), "apps": int(f[0]), "goals": int(f[2]), "assists": int(f[3]),
		"why": (why[1] as Array).duplicate()})


## A club abroad's league season for its players: name -> [matches, ratings, goals, assists].
static func _made_up(c: C26Career, lg: Dictionary, id: String, sq: Dictionary) -> Dictionary:
	var out := {}
	var r := RandomNumberGenerator.new()
	r.seed = hash(["ballon", str(c.rng.seed), String(c.season.s.label), id])
	var squad: Array = sq.players.duplicate()
	squad.sort_custom(func(a, b): return int(a.shirt) < int(b.shirt))
	var xi := squad.filter(func(p): return int(p.shirt) >= 1 and int(p.shirt) <= 11)
	var rest := squad.filter(func(p): return int(p.shirt) > 11)
	if xi.is_empty():
		return out
	var mean := MatchRating.means([xi])
	for rd in lg.rounds:
		for m in rd.matches:
			if not bool(m.played) or (m.home != id and m.away != id):
				continue
			# One or two of the eleven miss each match.
			var eleven := xi.duplicate()
			for k in 2:
				var at := r.randi() % eleven.size()
				var subs := rest.filter(func(p): return int(p.position) == int(eleven[at].position) and not eleven.has(p))
				if not subs.is_empty():
					eleven[at] = subs[0]
			var side := 0 if m.home == id else 1
			var goals := []
			for g in int(m.hg if side == 0 else m.ag):
				var n := C26Career._pick_scorer(eleven, r)
				if n != "":
					goals.append([side, n, 0, 0, false])
			var both := [eleven, []] if side == 0 else [[], eleven]
			for x in MatchRating.quick(eleven, side, int(m.hg), int(m.ag), goals, MatchRating.assists(both, goals, r), [], mean, r):
				var e: Array = out.get_or_add(String(x.name), [0, 0, 0, 0])
				e[0] += 1
				e[1] += roundi(float(x.rating) * 10.0)
				e[2] += int(x.goals)
				e[3] += int(x.assists)
	return out


## The summer's tournaments into the points, then the best kept: nations: [{kind, name, winner, final: [nation, nation], goals:
## {name: n}, motm: {name: n}, winners: [names], losers: [names]}] (C26Summers.play).
static func summer(c: C26Career, found: Array, nations: Array, label: String) -> void:
	if found.is_empty():
		return
	for t in nations:
		var kind := String(t.kind)
		for e in found:
			var n := int(t.goals.get(e.name, 0))
			var m := int(t.motm.get(e.name, 0))
			e.points = float(e.points) + minf(n * float(NATION_GOAL[kind]), 14.0) + m * float(NATION_GOAL[kind]) * 0.8
			if n > 0:
				e.why.append("%d GOAL%s AT THE %s" % [n, "" if n == 1 else "S", String(t.name)])
			if e.name in t.winners:
				e.points = float(e.points) + float(NATIONS[kind])
				e.why.append("%s WINNER" % String(t.name))
			elif e.name in t.losers:
				e.points = float(e.points) + float(NATIONS[kind]) * 0.35
				e.why.append("%s FINAL" % String(t.name))
	found.sort_custom(_first)
	c.ballon.append({"year": c.year, "season": label, "list": found.slice(0, TOP)})


## Whether an award has been given out yet: from October.
static func announced(c: C26Career, e: Dictionary) -> bool:
	var now := C26Calendar.of(c.season.s, int(c.season.s.day))
	return int(e.year) < int(now.year) or (int(e.year) == int(now.year) and int(now.month) >= MONTH)


static func shown(c: C26Career) -> Array:
	return c.ballon.filter(func(e): return announced(c, e))


## The career page's line in October and November, "" otherwise.
static func news(c: C26Career) -> String:
	var now := C26Calendar.of(c.season.s, int(c.season.s.day))
	if c.ballon.is_empty() or int(c.ballon[-1].year) != int(now.year) or not int(now.month) in [MONTH, MONTH + 1]:
		return ""
	var w: Dictionary = c.ballon[-1].list[0]
	return "BALLON D'OR %d: %s (%s)" % [int(now.year), String(w.name), c.name_of(String(w.club))]


## Every one a player has won: [years].
static func won_by(c: C26Career, name: String) -> Array:
	return shown(c).filter(func(e): return String(e.list[0].name) == name).map(func(e): return int(e.year))
