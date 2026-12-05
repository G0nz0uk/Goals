class_name Career
extends RefCounted
## v2 career mode (owner, 27-28 Nov: "seasons only" first, on Goal!'s own teams, in the
## original's screen style, league only). Not in the original game. Ideas from Sensible World of
## Soccer's career (NOTES.md, 26 Nov); nothing of its data or text is used.
##
## The player manages one club from a country's team file through season after season. Each
## country file holds one league's clubs, so v2 divides them into divisions by squad strength
## (League _strength: the sum of the starting XI's skills). The divisions come from the rules
## file res://data/career_rules.json (owner, 28 Nov: rules as data, not code): each country's
## divisions (name, size, how many times each pair meets) and how many clubs go up and down.
## Now: the stronger half Division One, the rest Division Two, twice each, 2 up and 2 down
## (Scotland: 4 times, 1). All v2 choices, open to change. Each division is a League (round
## robin, table, quick results).
##
## The player's club plays its own fixtures; every other fixture gets a quick result, its own
## division up to the player's next match and the others kept at the same stage.
## Kept in user://career.json after every change.

## Overridable so tests never touch the player's career.
static var PATH := "user://career.json"
const RULES := "res://data/career_rules.json"
static var _rules := {}

var country := ""                   # team file, e.g. "english.tms"
var club := ""                      # the player's club, "file.tms:Original Name"
var season := 1993                  # the year the season starts (rules first_season)
var divisions: Array = []           # League per division, best first
var history: Array = []             # [{season, division, position, outcome}] past seasons
var last_moves := {}                # the last season's end: {champions: [..], up: [..], down: [..]}
var division_names: Array = []      # this career's divisions, best first (from the rules)
var plays: Array = []               # times each pair meets, per division
var move_count := 2                 # clubs up and down between neighbouring divisions


## The rules file (cached).
static func rules() -> Dictionary:
	if _rules.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(RULES))
		_rules = d if d is Dictionary else {}
	return _rules


## The team files a career can start in, and each country's name.
static func countries() -> Dictionary:
	var out := {}
	var c: Dictionary = rules().get("countries", {})
	for file in c:
		out[file] = str(c[file].get("name", file))
	return out


## A country's rules: its own entries over the default.
static func country_rules(file: String) -> Dictionary:
	var r: Dictionary = (rules().get("default", {}) as Dictionary).duplicate(true)
	var own: Dictionary = rules().get("countries", {}).get(file, {})
	for k in own:
		r[k] = own[k]
	return r


## A new career with the club; false when its file isn't a country's league.
static func start(spec: String) -> Career:
	var file := spec.get_slice(":", 0)
	if not countries().has(file):
		return null
	var c := Career.new()
	c.country = file
	c.club = spec
	var r := country_rules(file)
	c.season = int(rules().get("first_season", 1993))
	c.move_count = int(r.get("moves", 2))
	var specs: Array = []
	for t in Teams.original(file):
		specs.append("%s:%s" % [file, t.name])
	specs.sort_custom(func(a, b):
		var sa := League._strength(a)
		var sb := League._strength(b)
		return sa > sb if sa != sb else a < b)
	var groups: Array = []
	var at := 0
	for div in r.get("divisions", []):
		var n: int = specs.size() - at
		match str(div.get("teams", "rest")):
			"half": n = (specs.size() + 1) / 2
			"rest": pass
			var k: n = int(k)
		n = clampi(n, 0, specs.size() - at)
		if n < 2:
			break
		groups.append(specs.slice(at, at + n))
		c.division_names.append(str(div.get("name", "DIVISION %d" % (groups.size()))))
		c.plays.append(int(div.get("plays", 2)))
		at += n
	if groups.is_empty():
		return null
	c._make_season(groups)
	return c


func _make_season(groups: Array) -> void:
	divisions.clear()
	for d in groups.size():
		var l := League.new()
		l.name = "%s %s" % [countries().get(country, ""), division_names[d]]
		l.plays = plays[d]
		l.win_points = int(rules().get("win_points", 3))
		for spec in groups[d]:
			var t := Teams.find(spec)
			l.teams.append({"spec": spec, "name": t.name if t else String(spec).get_slice(":", 1), "human": spec == club})
		l.make_fixtures()
		divisions.append(l)


func season_text() -> String:
	return "SEASON %d/%02d" % [season, (season + 1) % 100]


func club_name() -> String:
	var t := Teams.find(club)
	return (t.name if t else club.get_slice(":", 1)).to_upper()


## The division the club is in this season.
func division() -> int:
	for d in divisions.size():
		for t in divisions[d].teams:
			if t.spec == club:
				return d
	return 0


func league() -> League:
	return divisions[division()]


## The club's place in its division's table, 1 first.
func position() -> int:
	var l := league()
	var rows := l.table()
	for i in rows.size():
		if l.teams[rows[i].team].spec == club:
			return i + 1
	return 0


func over() -> bool:
	for l in divisions:
		if not l.completed():
			return false
	return true


## The club's fixtures still to play: [{index, home, opponent}], in order.
func upcoming(count: int) -> Array:
	var l := league()
	var out := []
	for i in l.fixtures.size():
		var f: Dictionary = l.fixtures[i]
		if f.played or not l.human_in(i):
			continue
		var home: bool = l.teams[f.home].spec == club
		out.append({"index": i, "home": home, "opponent": l.team_name(f.away if home else f.home)})
		if out.size() >= count:
			break
	return out


## Quick results for everything before the club's next fixture (its own division in order,
## the other kept at the same stage); returns that fixture's index, or -1 when the club has
## none left (then every remaining fixture is resolved and the season is over).
func advance(rng: RandomNumberGenerator) -> int:
	var l := league()
	var i := l.next_index()
	while i >= 0 and not l.human_in(i):
		var r := l.quick_result(i, rng)
		l.record(i, r.x, r.y)
		i = l.next_index()
	_catch_up(rng, 1.0 if i < 0 else float(_played(l)) / maxi(l.fixtures.size(), 1))
	return i


func _played(l: League) -> int:
	var n := 0
	for f in l.fixtures:
		if f.played:
			n += 1
	return n


## Quick results in the other divisions until they are as far through as share.
func _catch_up(rng: RandomNumberGenerator, share: float) -> void:
	var mine := league()
	for l: League in divisions:
		if l == mine:
			continue
		while l.next_index() >= 0 and float(_played(l)) / l.fixtures.size() < share:
			var i := l.next_index()
			var r := l.quick_result(i, rng)
			l.record(i, r.x, r.y)


## SKIP: the club's next match gets a quick result too.
func skip(rng: RandomNumberGenerator) -> void:
	var i := advance(rng)
	if i >= 0:
		var r := league().quick_result(i, rng)
		league().record(i, r.x, r.y)
	if league().next_index() < 0:
		advance(rng)


## The club's match at full time (home, away goals as the fixture has them).
func record(i: int, home_goals: int, away_goals: int) -> void:
	league().record(i, home_goals, away_goals)


## Clubs moving up and down between neighbouring divisions (no more than half a division).
func moves(l: League) -> int:
	return clampi(move_count, 0, l.teams.size() / 2)


## The season's end as the tables stand: {tables: each division's specs best first,
## champions, up, down (all divisions), ups / downs: per boundary between division k and k + 1}.
func standings() -> Dictionary:
	var tables: Array = []
	for l in divisions:
		var specs := []
		for row in l.table():
			specs.append(l.teams[row.team].spec)
		tables.append(specs)
	var ups: Array = []
	var downs: Array = []
	for k in tables.size() - 1:
		var n := mini(moves(divisions[k]), moves(divisions[k + 1]))
		ups.append(tables[k + 1].slice(0, n))
		downs.append(tables[k].slice(tables[k].size() - n))
	var up: Array = []
	var down: Array = []
	for k in ups.size():
		up += ups[k]
		down += downs[k]
	return {"tables": tables, "champions": tables.map(func(t): return t[0]), "up": up, "down": down, "ups": ups, "downs": downs}


## What the season meant for the club: CHAMPIONS, PROMOTED, RELEGATED or "".
func outcome(st: Dictionary) -> String:
	var out := ""
	if position() == 1:
		out = "CHAMPIONS"
	if club in st.up:
		out = "PROMOTED" if out == "" else "CHAMPIONS, PROMOTED"
	elif club in st.down:
		out = "RELEGATED"
	return out


## The season's end: champions, promotion and relegation; the next season's fixtures.
func next_season() -> void:
	if not over():
		return
	var st := standings()
	var tables: Array = st.tables
	var groups: Array = []
	for d in tables.size():
		var g: Array = tables[d].filter(func(s): return not s in st.up and not s in st.down)
		if d > 0:
			g = st.downs[d - 1] + g             # down from the division above
		if d < tables.size() - 1:
			g = g + st.ups[d]                   # up from the division below
		groups.append(g)
	history.append({"season": season, "division": division(), "position": position(), "outcome": outcome(st)})
	last_moves = {"champions": st.champions, "up": st.up, "down": st.down}
	season += 1
	_make_season(groups)


## A club's name from its spec (for the season's end).
func name_of(spec: String) -> String:
	for l in divisions:
		for t in l.teams:
			if t.spec == spec:
				return String(t.name).to_upper()
	return spec.get_slice(":", 1).to_upper()


func to_dict() -> Dictionary:
	return {"format": 1, "country": country, "club": club, "season": season,
		"divisions": divisions.map(func(l): return l.to_dict()), "history": history, "last_moves": last_moves,
		"division_names": division_names, "plays": plays, "moves": move_count}


static func from_dict(d: Dictionary) -> Career:
	var c := Career.new()
	c.country = d.get("country", "")
	c.club = d.get("club", "")
	c.season = int(d.get("season", 1993))
	c.division_names = d.get("division_names", ["DIVISION ONE", "DIVISION TWO"])
	c.plays = (d.get("plays", []) as Array).map(func(n): return int(n))
	c.move_count = int(d.get("moves", 2))
	for ld in d.get("divisions", []):
		c.divisions.append(League.from_dict(ld))
	for h in d.get("history", []):
		c.history.append({"season": int(h.season), "division": int(h.division), "position": int(h.position), "outcome": str(h.outcome)})
	c.last_moves = d.get("last_moves", {})
	if c.plays.size() != c.divisions.size():
		c.plays = c.divisions.map(func(l): return l.plays)
	return c if not c.divisions.is_empty() and c.club != "" else null


func save(path := "") -> bool:
	if path == "":
		path = PATH
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	return true


static func load_from(path := "") -> Career:
	if path == "":
		path = PATH
	if not FileAccess.file_exists(path):
		return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return from_dict(d) if d is Dictionary else null


static func exists(path := "") -> bool:
	if path == "":
		path = PATH
	return load_from(path) != null


## Ordinal for positions: 1ST, 2ND, 3RD, 4TH ... 11TH, 12TH, 13TH, 21ST.
static func ordinal(n: int) -> String:
	var suffix := "TH"
	if n % 100 < 11 or n % 100 > 13:
		suffix = ["TH", "ST", "ND", "RD", "TH", "TH", "TH", "TH", "TH", "TH"][n % 10]
	return "%d%s" % [n, suffix]
