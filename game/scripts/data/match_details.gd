class_name MatchDetails
extends RefCounted
## v2 (owner, 6 Dec: the League and the Cup should show "the scores and their times or any yellow
## or red cards, plus ... players stats"): one match's goals, cards and man of the match, and a
## competition's running tables of scorers and cards. Sides: 0 home, 1 away (as the fixture).
##   goals  [[side, name, minute, added, own goal]]   (as C26Career's results)
##   cards  [[side, name, minute, red]]
##   motm   [side, name] or []
## A played match's come from the match itself (MatchFlow); a quick result's are made up from the
## team files: scorers as the 2026/27 career picks them (C26Career._pick_scorer), times by
## C26Career.goal_time, and cards with v2's own figures below (the original's quick result
## doesn't give any: unverified, chosen to look like today's game, about 2 yellow cards a side).
## Presentation only: no result changes.

const YELLOW_MEAN := 1.8     # v2 figure (unverified): yellow cards a side in a quick result
const RED_CHANCE := 0.05     # v2 figure (unverified): a side's chance of a red card


## The details of a match just played (flow: MatchFlow); swapped: the human side was the away team.
static func from_flow(flow, swapped: bool) -> Dictionary:
	var s := func(side: int) -> int: return 1 - side if swapped else side
	var goals := []
	for g in flow.goals:
		if bool(g.get("shootout", false)) or String(g.get("name", "")) == "":
			continue
		goals.append([s.call(int(g.side)), String(g.name), flow.goal_minute(g), 0, int(g.scorer_side) != int(g.side)])
	var cards := []
	for c in flow.card_log:
		cards.append([s.call(int(c.side)), String(c.name), int(c.minute), bool(c.red)])
	var best: Dictionary = flow.man_of_the_match()
	var motm := [s.call(int(best.side)), String(best.name)] if not best.is_empty() else []
	return _sorted({"goals": goals, "cards": cards, "motm": motm})


## Made-up details for a quick result. ft: each side's goals after 90 minutes (the rest came in
## extra time); seed: keeps a result's details the same every time.
static func made_up(home_spec: String, away_spec: String, hg: int, ag: int, ft := [], seed := 0) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash([home_spec, away_spec, hg, ag, seed])
	if ft.size() != 2:
		ft = [hg, ag]
	var elevens := [_eleven(home_spec), _eleven(away_spec)]
	var goals := []
	var cards := []
	for side in 2:
		var xi: Array = elevens[side]
		if xi.is_empty():
			continue
		for g in (hg if side == 0 else ag):
			var n := C26Career._pick_scorer(xi, r)
			if n != "":
				var t: Vector2i = C26Career.goal_time(r, g >= int(ft[side]))
				goals.append([side, n, t.x, t.y, false])
		var outfield := xi.filter(func(p): return int(p.position) != 0)
		if outfield.is_empty():
			continue
		var booked := {}
		for k in _poisson(YELLOW_MEAN, r):
			var p = outfield[r.randi() % outfield.size()]
			if booked.has(p.name):
				continue
			booked[p.name] = true
			cards.append([side, String(p.name), r.randi_range(10, 90), false])
		if r.randf() < RED_CHANCE:
			cards.append([side, String(outfield[r.randi() % outfield.size()].name), r.randi_range(30, 90), true])
	var motm := C26Career.pick_motm(elevens, goals, hg, ag, r)
	return _sorted({"goals": goals, "cards": cards, "motm": motm})


static func _sorted(d: Dictionary) -> Dictionary:
	(d.goals as Array).sort_custom(func(a, b): return int(a[2]) < int(b[2]) or (int(a[2]) == int(b[2]) and int(a[3]) < int(b[3])))
	(d.cards as Array).sort_custom(func(a, b): return int(a[2]) < int(b[2]))
	return d


static func _eleven(spec: String) -> Array:
	var t: TeamFile.Team = Teams.find(spec)
	if t == null:
		return []
	return t.lineup()


static func _poisson(mean: float, r: RandomNumberGenerator) -> int:
	var limit := exp(-mean)
	var k := 0
	var p := r.randf()
	while p > limit and k < 6:
		p *= r.randf()
		k += 1
	return k


## "  Kane(24, 67)  -  Watkins(12)   Cards: Rice 33, Konsa 70 (red)   MOTM Kane". "" if empty.
static func line(d: Dictionary) -> String:
	if d.is_empty():
		return ""
	var t := C26View.details_line({"goals": d.get("goals", []), "motm": []})
	var cards: Array = d.get("cards", [])
	if not cards.is_empty():
		t += "   CARDS " + ", ".join(cards.map(func(c): return "%s %d%s" % [C26View.scorer_name(String(c[1])), int(c[2]), " (RED)" if bool(c[3]) else ""]))
	var motm: Array = d.get("motm", [])
	if not motm.is_empty():
		t += "   MOTM " + C26View.scorer_name(String(motm[1]))
	return t.strip_edges()


## Adds a match to a competition's tables (stats: {scorers, yellow, red}, keys "name|team").
static func tally(stats: Dictionary, d: Dictionary, home: String, away: String) -> void:
	var teams := [home, away]
	for g in d.get("goals", []):
		if not bool(g[4]):
			_add(stats.get_or_add("scorers", {}), "%s|%s" % [g[1], teams[int(g[0])]])
	for c in d.get("cards", []):
		_add(stats.get_or_add("red" if bool(c[3]) else "yellow", {}), "%s|%s" % [c[1], teams[int(c[0])]])
	var motm: Array = d.get("motm", [])
	if not motm.is_empty():
		_add(stats.get_or_add("motm", {}), "%s|%s" % [motm[1], teams[int(motm[0])]])


static func _add(table: Dictionary, key: String) -> void:
	table[key] = int(table.get(key, 0)) + 1


## A table's leaders: [{name, team, n}], most first.
static func leaders(stats: Dictionary, which: String, n := 30) -> Array:
	var out := []
	var table: Dictionary = stats.get(which, {})
	for key in table:
		out.append({"name": String(key).get_slice("|", 0), "team": String(key).get_slice("|", 1), "n": int(table[key])})
	out.sort_custom(func(a, b): return a.n > b.n or (a.n == b.n and a.name < b.name))
	return out.slice(0, n)
