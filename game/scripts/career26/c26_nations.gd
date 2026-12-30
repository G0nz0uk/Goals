class_name C26Nations
extends RefCounted
## v2 (owner, 23 Dec: "runs through the season the players included"; "see how the career plays for years with the nations league"):
## the Nations Series in a career, in the seasons that begin in an even year, and qualifying (C26Qualifying). Option "Nations Series" (Settings teams/nations_league),
## with the summer tournaments on.
##
## It is played on the international breaks (BREAKS), two matchdays at a time, then the two-legged ties in March, on quick results
## (Tournament); the finals are in the summer (C26Summers.play). Clubs don't play in a break, so nobody misses a club match, but a
## player called up may come back hurt (HURT). Each nation picks its squad as for the African Finals (C26Winter). Its matches are
## played by the team lists' own squads, as the summer tournaments' are.
## The first has 2026/27's groups; from 2028/29 the leagues are of 18 (Tournament.edition 1), filled by who went up and down.
##
## C26Career.nations: {year: the season's, done: breaks played, t: the Nations Series, q: qualifying (both Tournament.to_dict), called:
## {NAME: {nat, nation}}, news: {day it is for, lines}, next: [the 54 nations' names, best league first] once a Nations Series is
## over, field: the names of those at the summer's European Finals or World Finals, once known}.

## Each break ends by this day (month, day): the match day after it is the first back. The real ones of 2026/27.
const BREAKS := [[9, 30], [10, 7], [11, 18], [3, 31]]
const HURT := 0.01          # a player called up, each break (v2's figure): out 1 to 4 matches
const NAMED := 3            # players named in a line


static func on() -> bool:
	return bool(Settings.get_value("teams", "internationals")) and bool(Settings.get_value("teams", "nations_league"))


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
	if not on() or not _begin(c):
		return
	var now := int(c.season.s.day)
	while int(c.nations.done) < BREAKS.size():
		var back := back_day(c, int(c.nations.done))
		if back > 0 and now == back - 2:
			_call_up(c, now)
		if back == 0 or now < back - 1:
			return
		_play(c, now == back - 1)   # a career from before 1.3.29 joins it here: the breaks gone by are only results


## This season's matches: the Nations Series in the even years, qualifying from March to the next November. False: no nations imported.
static func _begin(c: C26Career) -> bool:
	var year := int(c.season.s.year)
	if int(c.nations.get("year", 0)) == year and (c.nations.has("t") or c.nations.has("q")):
		return true
	var n := {"year": year, "done": 0, "called": {}, "news": {}, "next": c.nations.get("next", []), "field": []}
	if year % 2 == 0:
		var t := _create(c)
		if t == null:
			return false
		n.t = t.to_dict()
	else:
		var q := Tournament.from_dict(c.nations.q) if c.nations.has("q") else null
		if q == null or int(q.extra.year) != year + 1:   # a career that joins it here
			q = C26Qualifying.create(c, year + 1, null, n.next)
			if q == null:
				return false
			_run(c, q, 0, _group_days(q, 4))
		n.q = q.to_dict()
	c.nations = n
	return true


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


static func _load(c: C26Career, key: String) -> Tournament:
	return Tournament.from_dict(c.nations[key]) if c.nations.has(key) else null


## Who the nations with a match in the next break pick, the match day before it.
static func _call_up(c: C26Career, now: int) -> void:
	var k := int(c.nations.done)
	var playing := {}   # team name -> spec
	for key in ["t", "q"]:
		var t := _load(c, key)
		if t == null:
			continue
		for i in _due_matches(t, k) if key == "t" else _group_days(t, _last_day(c, k)) + _play_offs(t, k):
			for ti in [int(t.fixtures[i].home), int(t.fixtures[i].away)]:
				playing[t.team_name(ti)] = String(t.teams[ti].spec)
	var pools := C26Winter._pools(c)
	var called := {}
	for nation in playing:
		var nat := C26Winter.number(nation)
		if nat < 0:
			continue
		for name in C26Winter._pick(pools.get(nat, []), Teams.find(playing[nation])):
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
	return ["%d OF YOURS CALLED UP BY THEIR COUNTRIES" % d.size(), ", ".join(d.keys().slice(0, NAMED).map(func(n): return String(n).to_upper())) + (" ..." if d.size() > NAMED else "")]


## The matches of a break: two matchdays, the ties in March (3), or all that's left (4: the finals).
static func _due_matches(t: Tournament, k: int) -> Array:
	return range(t.fixtures.size()).filter(func(i):
		var f: Dictionary = t.fixtures[i]
		if bool(f.played):
			return false
		if String(f.stage) == "group":
			return k >= 3 or int(f.md) <= k * 2 + 2
		return k == 4 or (k == 3 and String(f.stage) in ["po", "qf"]))


## Qualifying's last matchday of break k: 1 and 2 in the Nations Series's March, 3 and 4 that June, two each autumn break of the next season.
static func _last_day(c: C26Career, k: int) -> int:
	return (2 if k == 3 else (4 if k == 4 else 0)) if int(c.nations.year) % 2 == 0 else mini(6 + k * 2, 10)


static func _group_days(q: Tournament, last: int) -> Array:
	return range(q.fixtures.size()).filter(func(i): return not bool(q.fixtures[i].played) and String(q.fixtures[i].stage) == "group" and int(q.fixtures[i].md) <= last)


static func _play_offs(q: Tournament, k: int) -> Array:
	return range(q.fixtures.size()).filter(func(i): return k >= 3 and not bool(q.fixtures[i].played) and String(q.fixtures[i].stage) != "group")


## One break of both: [{t, i}] played, in the order they are shown.
static func _matches(c: C26Career, k: int) -> Array:
	var out := []
	var t := _load(c, "t")
	var q := _load(c, "q")
	if t != null:
		var due := _due_matches(t, k)
		while not due.is_empty():   # the final is only drawn after the semi-finals
			out.append_array(_run(c, t, k, due).map(func(i): return {"t": t, "i": i}))
			due = _due_matches(t, k)
		if k == 2 and q == null:   # its groups are over: the draw for qualifying (shown once the ties of March are)
			q = C26Qualifying.create(c, int(c.nations.year) + 2, t, [])
		elif k == 3 and q != null:
			C26Qualifying.settle(q, t)
		c.nations.t = t.to_dict()
	if q != null:
		out.append_array(_run(c, q, k, _group_days(q, _last_day(c, k))).map(func(i): return {"t": q, "i": i}))
		if int(c.nations.year) % 2 == 1 and k >= 2 and not C26Qualifying.over(q):
			while not C26Qualifying.go_on(q) and k >= 3:
				out.append_array(_run(c, q, k, _play_offs(q, k)).map(func(i): return {"t": q, "i": i}))
			if C26Qualifying.over(q):
				c.nations.field = C26Qualifying.field(c, q)
		c.nations.q = q.to_dict()
		if t == null or k >= 3:
			_show(c, q)
	if t != null:
		_show(c, t)
	return out


static func _play(c: C26Career, home_again: bool) -> void:
	var k := int(c.nations.done)
	var played := _matches(c, k)
	c.nations.done = k + 1
	if not home_again:
		return
	var lines := []
	var mine := of(c, c.club)
	var countries := mine.values()
	var many := func(x): return countries.count(x.t.team_name(int(x.t.fixtures[x.i].home))) + countries.count(x.t.team_name(int(x.t.fixtures[x.i].away)))
	var theirs := played.filter(func(x): return many.call(x) > 0)
	if not theirs.is_empty():
		# The nations with most of your players first.
		theirs.sort_custom(func(a, b): return many.call(a) > many.call(b) or (many.call(a) == many.call(b) and a.i < b.i))
		var scores := theirs.slice(0, 4).map(func(x): return C26Summers._line(x.t, x.t.fixtures[x.i]))
		for at in range(0, scores.size(), 2):
			lines.append("  ·  ".join(scores.slice(at, at + 2)))
	if not c.nations.field.is_empty() and k == 3:
		lines.append("%s %d: WHO HAS QUALIFIED IS UNDER NATIONS" % ["EUROPEAN FINALS" if (int(c.nations.year) + 1) % 4 == 0 else "WORLD FINALS", int(c.nations.year) + 1])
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


## Plays these matches on quick results, in the tournament's order; which they were.
static func _run(_c: C26Career, t: Tournament, k: int, due: Array) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([t.draw_seed, "break", k, due[0] if not due.is_empty() else 0])
	for i in due:
		var q := t.quick(i, r)
		t.record(i, int(q.hg), int(q.ag), bool(q.et), q.pens, {}, q.ft)
	return due


## The NATIONS page's entry (C26Career.tournaments), made at the first break and kept up to date.
static func _show(c: C26Career, t: Tournament) -> void:
	var qual := t.kind == "qual"
	var year: int = int(t.extra.year) if qual else int(c.nations.year) + 1
	c.tournaments = c.tournaments.filter(func(x): return String(x.kind) != t.kind or int(x.year) != year)
	var done := t.completed() and not qual
	c.tournaments.append({"year": year, "kind": t.kind, "name": t.name if qual else "%s %d/%02d" % [t.name, year - 1, year % 100], "winner": t.team_name(t.champion()) if done else "",
		"final": C26Summers._line(t, t.fixtures[-1]) if done else "", "rows": C26Summers._rows(t), "seen": not done})


## The summer (C26Summers.play): the finals and June's qualifiers, and whatever is left. The Nations Series's players for the Ballon d'Or.
static func finish(c: C26Career) -> Array:
	var even := int(c.nations.get("year", 0)) % 2 == 0
	if not this_season(c) or not c.nations.has("t" if even else "q"):   # or an earlier season's: the option is off
		return []
	while int(c.nations.done) < (5 if even else 4):
		_matches(c, int(c.nations.done))
		c.nations.done = int(c.nations.done) + 1
	if not even:
		c.nations = {"year": c.nations.year, "done": 5, "news": {}, "called": {}, "next": c.nations.next, "field": c.nations.field}
		return []
	var t := _load(c, "t")
	c.nations = {"year": c.nations.year, "done": 5, "news": {}, "called": {}, "next": t.next_order(), "field": [], "q": c.nations.q}
	return [C26Summers._players(t, "nations")]


## In the summer (the career's year is already the next one): is what is kept from the season just over?
static func this_season(c: C26Career) -> bool:
	return int(c.nations.get("year", 0)) == c.year - 1


## The career page's lines: who is called up, then how their countries did and who came back hurt.
static func news(c: C26Career) -> Array:
	if c.club == "" or c.season == null or int(c.nations.get("year", 0)) != int(c.season.s.year) or not int(c.nations.get("news", {}).get("day", -1)) - int(c.season.s.day) in [0, 1]:
		return []
	return c.nations.news.lines
