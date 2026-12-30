class_name CountryComps
extends RefCounted
## A country's own league or cup without a career (28 Dec, the owner: "add the countries default cups to play like the FA cup",
## "play the English, Germany, any leagues with promotion and relegation included but no career mode here so it keeps things
## simple"). No transfers, money or line-ups to look after: the club's matches, the table, and season after season.
##  - League: every division the career plays (England's five, else C26World's); at the season's end the other divisions are
##    worked out with quick results and clubs go up and down by their places in the table. No play-offs: the clubs that would
##    play them go up by place. Nobody goes down from the lowest division, the clubs below it aren't played.
##  - Cup: England's English Cup from the third round and its League Cup, else the career's national cups (C26World.CUP_NAMES,
##    LEAGUE_CUPS), the strongest clubs coming in at the second round where the numbers need it (Cup.byes).
## v2's own; the numbers going up and down are the career's (England's with the play-off winners in).

const ENGLAND := [3, 3, 4, 2]   # First Division - Second Division - Third Division - Fourth Division - Non-League Premier
const ENGLAND_DIVISIONS := 5
const FA_CUP_CLUBS := 64


## [{country, divisions: [{title, files}]}]: the catalogue's, without national teams, the disk's and divisions not played here.
static func countries() -> Array:
	var out := []
	for c in TeamCatalogue.countries(Teams.match_files()):
		if c.country in ["National Teams", "1992 Teams"]:
			continue
		var n: int = ENGLAND_DIVISIONS if c.country == "England" else int(C26World.MAX_DIVISIONS.get(c.country, C26World.DEFAULT_MAX_DIVISIONS))
		out.append({"country": c.country, "divisions": c.divisions.slice(0, n)})
	return out


static func divisions(country: String) -> Array:
	for c in countries():
		if c.country == country:
			return c.divisions
	return []


## How many clubs change places between each two neighbouring divisions.
static func exchange(country: String) -> Array:
	var n := divisions(country).size() - 1
	var known: Array = ENGLAND if country == "England" else C26World.EXCHANGE.get(country, [])
	return range(maxi(n, 0)).map(func(i): return int(known[i]) if i < known.size() else C26World.DEFAULT_EXCHANGE)


static func _team(spec: String, mine: String) -> Dictionary:
	return {"spec": spec, "name": String(about(spec).name), "human": spec == mine}


static func strength(spec: String) -> int:
	return int(about(spec).rating)


## A team's {name, rating, team} for the lists, its whole file read at once (finding them one by one takes 30 ms each). Read again by
## refresh(), as each of the pages with teams opens.
static var _about := {}
static func about(spec: String) -> Dictionary:
	if not _about.has(spec):
		var file := spec.get_slice(":", 0)
		var edited := Teams.load_file(file) if file.ends_with(".tms") else []
		var originals := Teams.original(file) if file.ends_with(".tms") else []
		for i in edited.size():
			var s := "%s:%s" % [file, originals[i].name]
			_about[s] = {"name": edited[i].name, "rating": TeamCatalogue.rating(edited[i], s), "team": edited[i]}
		if not _about.has(spec):
			_about[spec] = {"name": spec.get_slice(":", 1), "rating": 0, "team": null}
	return _about[spec]


static func refresh() -> void:
	_about.clear()


## Times each club meets each other in a season: twice, more in a small division (v2's choice; Scotland's 12 play 33 of their 38).
static func plays_for(clubs: int) -> int:
	return 4 if clubs <= 10 else (3 if clubs <= 12 else 2)


## A new league: the country's division (0 the top) with your club in it ("" to watch).
static func league(country: String, division: int, spec: String, levels: Array, new_seed := 0) -> League:
	var divs := divisions(country)
	var l := League.new()
	l.country = country
	l.division = clampi(division, 0, maxi(divs.size() - 1, 0))
	l.moves = exchange(country)
	l.season = 1
	l.draw_seed = new_seed if new_seed != 0 else int(Time.get_ticks_usec() & 0x7fffffff) + 1
	l.levels = levels.duplicate()
	for d in divs:
		l.ladder.append({"title": String(d.title), "teams": TeamCatalogue.specs(d.files).map(func(s): return _team(s, spec))})
	_begin(l)
	return l


static func _begin(l: League) -> void:
	var d: Dictionary = l.ladder[l.division]
	l.name = ("%s: %s" % [l.country, d.title]).to_upper() if String(d.title) in ["League", "Top Division"] or String(d.title).begins_with("Division") else String(d.title).to_upper()
	l.teams = _mixed(d.teams, hash([l.draw_seed, l.season]))
	l.plays = plays_for(l.teams.size())
	l.fixtures = []
	l.last_result = ""
	l.last_details = {}
	l.stats = {}
	l.make_fixtures()


static func _mixed(list: Array, by: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = by
	var from := list.duplicate()
	var out := []
	while not from.is_empty():
		out.append(from.pop_at(rng.randi_range(0, from.size() - 1)))
	return out


## The season's end, the same however often it is asked for: [{title, order: [team], up, down}] from the top, each division's
## final order (yours from its table, the others' from quick results) and how many go up and down.
static func final_tables(l: League) -> Array:
	var out := []
	for i in l.ladder.size():
		var one := l
		if i != l.division:
			one = League.new()
			one.teams = l.ladder[i].teams
			one.plays = plays_for(one.teams.size())
			one.make_fixtures()
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([l.draw_seed, l.season, i, "season"])
			for k in one.fixtures.size():
				var g := one.unseen_result(k, rng)
				var f: Dictionary = one.fixtures[k]
				f.played = true
				f.home_goals = g.x
				f.away_goals = g.y
		out.append({"title": l.ladder[i].title, "order": one.table().map(func(r): return one.teams[r.team]),
			"up": int(l.moves[i - 1]) if i > 0 else 0, "down": int(l.moves[i]) if i < l.ladder.size() - 1 else 0})
	return out


## Who goes up from a division (0 the top): its first clubs, but no second team above the level it may play at (C26Seconds.SIDES; 30 Dec:
## Northern Dragons B went up to the top division): the next club goes instead, never one that is going down.
static func going_up(end: Dictionary, i: int) -> Array:
	var may := (end.order as Array).slice(0, end.order.size() - end.down).filter(func(t):
		return i >= int(C26Seconds.SIDES.get(String(t.spec).get_slice(":", 1), ["", 0])[1]))
	return may.slice(0, end.up)


## The next season: the clubs moved, and your club in its new division.
static func next_season(l: League) -> void:
	var ends := final_tables(l)
	l.honours.append({"season": l.season, "title": String(ends[l.division].title), "champion": String(ends[l.division].order[0].name), "place": l.place_of_human()})
	var ups := range(ends.size()).map(func(i): return going_up(ends[i], i))
	var next := range(ends.size()).map(func(i): return (ends[i].order as Array).slice(0, ends[i].order.size() - ends[i].down).filter(func(t): return not t in ups[i]))
	for i in ends.size() - 1:
		next[i] += ups[i + 1]
		next[i + 1] = (ends[i].order as Array).slice(ends[i].order.size() - ends[i].down) + next[i + 1]
	for i in ends.size():
		l.ladder[i].teams = next[i]
		if next[i].any(func(t): return bool(t.human)):
			l.division = i
	l.season += 1
	_begin(l)


## The cups to play in a country: [{id, name, clubs, detail}].
static func cups(country: String) -> Array:
	var divs := divisions(country)
	if divs.is_empty():
		return []
	if country == "England":
		var top := TeamCatalogue.specs(divs[0].files).size() + TeamCatalogue.specs(divs[1].files).size()
		return [{"id": "fa", "name": "English Cup", "clubs": FA_CUP_CLUBS, "detail": "From the third round: the top two divisions and %d clubs from below" % (FA_CUP_CLUBS - top)},
			{"id": "league", "name": "League Cup", "clubs": _clubs(divs.slice(0, 4)).size(), "detail": "The four divisions, two legs in the semi-finals"}]
	var name: String = C26World.CUP_NAMES.get(country, country.to_upper() + " CUP")
	var out := [{"id": "cup", "name": C26Teams.nice_name(name), "clubs": _clubs(divs).size(), "detail": "Every club, single matches"}]
	if C26World.LEAGUE_CUPS.has(country):
		var lc: Array = C26World.LEAGUE_CUPS[country]
		out.append({"id": "league", "name": C26Teams.nice_name(String(lc[0])), "clubs": _clubs(divs.slice(0, int(lc[1]))).size(), "detail": "Single matches"})
	return out


static func _clubs(divs: Array) -> Array:
	var out := []
	for d in divs:
		out += TeamCatalogue.specs(d.files)
	return out


## The clubs that may be chosen for a cup, by division: [{title, files}].
static func cup_divisions(country: String, id: String) -> Array:
	var divs := divisions(country)
	if id == "league":
		return divs.slice(0, 4 if country == "England" else int(C26World.LEAGUE_CUPS.get(country, ["", 4])[1]))
	return divs


## A country's cup with your club in it ("" to watch).
static func cup(country: String, id: String, spec: String, levels: Array, new_seed := 0) -> Cup:
	var c := Cup.new()
	var info := cups(country).filter(func(x): return x.id == id)
	if info.is_empty():
		return c
	c.country = country
	c.levels = levels.duplicate()
	c.name = String(info[0].name).to_upper()
	var by_seed := new_seed if new_seed != 0 else int(Time.get_ticks_usec() & 0x7fffffff) + 1
	var specs := _clubs(cup_divisions(country, id))
	if id == "fa":
		var divs := divisions(country)
		specs = _clubs(divs.slice(0, 2))
		var below := _mixed(_clubs(divs.slice(2)), by_seed)
		if spec in below:
			below.erase(spec)
			below.push_front(spec)
		specs += below.slice(0, FA_CUP_CLUBS - specs.size())
		c.first_round = 3
	var one := {"legs": 0, "extra_time": true, "penalties": 1}
	c.stages = {"early": one.duplicate(), "semi": one.duplicate(), "final": one.duplicate()}
	if country == "England" and id == "league":
		c.stages.early.extra_time = false   # straight to penalties
		c.stages.semi.legs = 1
	# The strongest first: they are the ones who miss the first round.
	var rated := {}
	for s in specs:
		rated[s] = strength(s)
	specs.sort_custom(func(a, b): return rated[a] > rated[b] if rated[a] != rated[b] else a < b)
	c.teams = specs.map(func(s): return _team(s, spec))
	c.rounds_count = 1
	while (1 << c.rounds_count) < c.teams.size():
		c.rounds_count += 1
	c.byes = (1 << c.rounds_count) - c.teams.size()
	c.start(by_seed)
	return c
