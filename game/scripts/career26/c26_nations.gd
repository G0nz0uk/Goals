class_name C26Nations
extends RefCounted
## v2 (owner, 23 Dec: "runs through the season the players included"; "see how the career plays for years with the nations league"):
## the Nations League in a career, in the seasons that begin in an even year. Option "Nations League" (Settings teams/nations_league),
## with the summer tournaments on.
##
## It is played on the international breaks (BREAKS), two matchdays at a time, then the two-legged ties in March, on quick results
## (Tournament); the finals are in the summer (C26Summers.play). Clubs don't play in a break, so nobody misses a club match, but a
## player called up may come back hurt (HURT). Each nation picks its squad as for the Africa Cup (C26Winter). Its matches are
## played by the team lists' own squads, as the summer tournaments' are.
## The first has 2026/27's groups; from 2028/29 the leagues are of 18 (Tournament.edition 1), filled by who went up and down.
##
## C26Career.nations: {year: the season's, done: breaks played, t: the tournament (Tournament.to_dict), called: {NAME: {nat, nation}},
## news: {day it is for, lines}, next: [the 54 nations' names, best league first] once one is over}.

## Each break ends by this day (month, day): the match day after it is the first back. The real ones of 2026/27.
const BREAKS := [[9, 30], [10, 7], [11, 18], [3, 31]]
const HURT := 0.01          # a player called up, each break (v2's figure): out 1 to 4 matches
const NAMED := 3            # players named in a line


static func on() -> bool:
	return bool(Settings.get_value("teams", "internationals")) and bool(Settings.get_value("teams", "nations_league"))


static func due(c: C26Career) -> bool:
	return int(c.season.s.year) % 2 == 0


## The first match day after break k, 0 for none.
static func back_day(c: C26Career, k: int) -> int:
	var want: int = BREAKS[k][0] * 100 + BREAKS[k][1] + (10000 if BREAKS[k][0] < 8 else 0)
	for d in range(1, int(c.season.s.playoff_day)):
		var at := C26Calendar.of(c.season.s, d)
		if int(at.month) * 100 + int(at.day) + (10000 if int(at.year) > int(c.season.s.year) else 0) >= want:
			return d
	return 0


## Every match day, once: after the club's first match of the day (C26Career._market_day). So a break is played as the match day
## before it is left, and its news is read on the first one back; the call-ups a match day earlier.
static func day(c: C26Career) -> void:
	if not on() or not due(c):
		return
	var year := int(c.season.s.year)
	if int(c.nations.get("year", 0)) != year:
		var t := _create(c)
		if t == null:
			return   # the nations aren't imported
		c.nations = {"year": year, "done": 0, "t": t.to_dict(), "called": {}, "news": {}, "next": c.nations.get("next", [])}
	var now := int(c.season.s.day)
	while int(c.nations.done) < BREAKS.size():
		var back := back_day(c, int(c.nations.done))
		if back > 0 and now == back - 2:
			_call_up(c, now)
		if back == 0 or now < back - 1:
			return
		_play(c, now == back - 1)   # a career from before 1.3.29 joins it here: the breaks gone by are only results


static func _create(c: C26Career) -> Tournament:
	var year := int(c.season.s.year)
	var t := Tournament.create("nations", "", maxi(hash(["nations", str(c.rng.seed), year]) & 0x7fffffff, 1))
	if t.teams.size() < int(Tournament.KINDS.nations.teams):
		return null
	if year >= 2028:
		var next: Array = c.nations.get("next", [])
		if not next.is_empty():
			var at := func(x): return next.find(String(x.name)) if next.has(String(x.name)) else 99
			var order := t.teams.map(func(x): return [at.call(x), t.teams.find(x)])
			order.sort()
			t.teams = order.map(func(x): return t.teams[x[1]])
		t.edition = 1
		t.start(t.draw_seed)
	return t


static func _tournament(c: C26Career) -> Tournament:
	return Tournament.from_dict(c.nations.t)


## Who the nations still in it pick, the match day before a break.
static func _call_up(c: C26Career, now: int) -> void:
	var t := _tournament(c)
	var playing := {}
	for i in _due_matches(t, int(c.nations.done)):
		playing[int(t.fixtures[i].home)] = true
		playing[int(t.fixtures[i].away)] = true
	var pools := C26Winter._pools(c)
	var called := {}
	for i in playing:
		var nation := t.team_name(i)
		var nat := C26Winter.number(nation)
		if nat < 0:
			continue
		for name in C26Winter._pick(pools.get(nat, []), Teams.find(String(t.teams[i].spec))):
			called[name] = {"nat": nat, "nation": nation}
	c.nations.called = called
	var mine := of(c, c.club)
	# October's break follows September's: both lines on the same day.
	var lines: Array = c.nations.news.get("lines", []) if int(c.nations.news.get("day", -1)) == now + 1 else []
	c.nations.news = {"day": now + 1, "lines": lines + _call_lines(mine)}


## A club's players called up: name -> nation, the best first.
static func of(c: C26Career, id: String) -> Dictionary:
	var out := {}
	if id == "":
		return out
	var ps: Array = C26Market.squad(c, id).get("players", []).filter(func(p):
		return c.nations.get("called", {}).has(String(p.name)) and C26Winter._nat(p) == int(c.nations.called[String(p.name)].nat))
	ps.sort_custom(func(a, b): return PlayerRating.of_dict(a) > PlayerRating.of_dict(b))
	for p in ps:
		out[String(p.name)] = String(c.nations.called[String(p.name)].nation)
	return out


## Short lines, for the career page's narrow news box: one or two men with their countries, more by name only.
static func _call_lines(d: Dictionary) -> Array:
	if d.is_empty():
		return []
	if d.size() <= 2:
		return d.keys().map(func(n): return "CALLED UP: %s (%s)" % [String(n).to_upper(), String(d[n]).to_upper()])
	return ["NATIONS LEAGUE: %d OF YOURS CALLED UP" % d.size(), ", ".join(d.keys().slice(0, NAMED).map(func(n): return String(n).to_upper())) + (" ..." if d.size() > NAMED else "")]


## The matches of a break: two matchdays, the ties in March (3), or all that's left (4: the finals).
static func _due_matches(t: Tournament, k: int) -> Array:
	return range(t.fixtures.size()).filter(func(i):
		var f: Dictionary = t.fixtures[i]
		if bool(f.played):
			return false
		if String(f.stage) == "group":
			return k >= 3 or int(f.md) <= k * 2 + 2
		return k == 4 or (k == 3 and String(f.stage) in ["po", "qf"]))


static func _play(c: C26Career, home_again: bool) -> void:
	var t := _tournament(c)
	var k := int(c.nations.done)
	var played := _run(c, t, k)
	c.nations.done = k + 1
	c.nations.t = t.to_dict()
	_show(c, t)
	if not home_again:
		return
	var lines := []
	var mine := of(c, c.club)
	var theirs := played.filter(func(i): return t.team_name(int(t.fixtures[i].home)) in mine.values() or t.team_name(int(t.fixtures[i].away)) in mine.values())
	if not theirs.is_empty():
		# The nations with most of your players first.
		var many := func(i): return mine.values().count(t.team_name(int(t.fixtures[i].home))) + mine.values().count(t.team_name(int(t.fixtures[i].away)))
		theirs.sort_custom(func(a, b): return many.call(a) > many.call(b) or (many.call(a) == many.call(b) and a < b))
		var scores := theirs.slice(0, 4).map(func(i): return C26Summers._line(t, t.fixtures[i]))
		for at in range(0, scores.size(), 2):
			lines.append("  ·  ".join(scores.slice(at, at + 2)))
	var r := RandomNumberGenerator.new()
	r.seed = hash(["nations hurt", str(c.rng.seed), int(c.season.s.year), k])
	var clubs: Array = c.clubs.keys()
	clubs.sort()
	for id in clubs:
		var gone := of(c, id)
		for name in gone:
			if r.randf() < HURT:
				var n := r.randi_range(1, 4)
				var out: Dictionary = c.injuries.get_or_add(id, {})
				out[name] = maxi(int(out.get(name, 0)), n)
				if id == c.club:
					lines.append("HURT FOR %s: %s, OUT FOR %d MATCH%s" % [String(gone[name]).to_upper(), String(name).to_upper(), n, "" if n == 1 else "ES"])
	c.nations.news = {"day": int(c.season.s.day) + 1, "lines": lines}
	c.nations.called = {}


## Plays a break's matches on quick results; which they were.
static func _run(c: C26Career, t: Tournament, k: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([t.draw_seed, "break", k])
	var out := []
	while t.next_index() >= 0:
		var i := t.next_index()
		if not i in _due_matches(t, k):
			break
		var q := t.quick(i, r)
		t.record(i, int(q.hg), int(q.ag), bool(q.et), q.pens, {}, q.ft)
		out.append(i)
	return out


## The NATIONS page's entry (C26Career.tournaments), made at the first break and kept up to date.
static func _show(c: C26Career, t: Tournament) -> void:
	var year := int(c.nations.year)
	c.tournaments = c.tournaments.filter(func(x): return String(x.kind) != "nations" or int(x.year) != year + 1)
	var over := t.completed()
	c.tournaments.append({"year": year + 1, "kind": "nations", "name": "%s %d/%02d" % [t.name, year, (year + 1) % 100], "winner": t.team_name(t.champion()) if over else "",
		"final": C26Summers._line(t, t.fixtures[-1]) if over else "", "rows": C26Summers._rows(t), "seen": not over})


## The finals, in the summer (C26Summers.play): its players for the Ballon d'Or, [] when there is none.
static func finish(c: C26Career) -> Array:
	if not c.nations.has("t"):
		return []
	var t := _tournament(c)
	for k in range(int(c.nations.done), 5):
		_run(c, t, k)
	c.nations.done = 5
	_show(c, t)
	c.nations = {"year": c.nations.year, "done": 5, "news": {}, "called": {}, "next": t.next_order()}
	return [C26Summers._players(t, "nations")]


## The career page's lines: who is called up, then how their countries did and who came back hurt.
static func news(c: C26Career) -> Array:
	if c.club == "" or c.season == null or int(c.nations.get("year", 0)) != int(c.season.s.year) or not int(c.nations.get("news", {}).get("day", -1)) - int(c.season.s.day) in [0, 1]:
		return []
	return c.nations.news.lines
