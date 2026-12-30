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


## v2 (owner, 18 Dec: "if a team has a red card in a game the opposition has a much better chance of
## scoring after"): a side down to ten concedes RED_AGAINST times as often for the rest of the match
## and scores RED_FOR times as often (v2 figures, unverified). A quick result's score is drawn
## first, so the red card is drawn to fit it (Bayes' rule): more likely for a side that let in goals,
## less for one that scored, which gives the same football as drawing the card first. minute 0: no
## red card. chance: the side's chance of a red in any match.
const RED_AGAINST := 1.9
const RED_FOR := 0.65
const USUAL_GOALS := 1.35
static func red_minute(scored: int, conceded: int, r: RandomNumberGenerator, chance := RED_CHANCE) -> int:
	var at := r.randi_range(20, 88)
	var left := (90.0 - at) / 90.0
	var against := 1.0 + (RED_AGAINST - 1.0) * left
	var own := 1.0 + (RED_FOR - 1.0) * left
	var fit := pow(against, conceded) * exp(-USUAL_GOALS * (against - 1.0)) * pow(own, scored) * exp(-USUAL_GOALS * (own - 1.0))
	return at if r.randf() < chance * fit else 0


## A goal's time when a side was down to ten from minute red: the goals against it come mostly
## after the card (for_ten: the goal is the ten men's own).
static func goal_time(r: RandomNumberGenerator, extra: bool, red: int, for_ten: bool) -> Vector2i:
	if extra or red <= 0:
		return C26Career.goal_time(r, extra)
	var rate := RED_FOR if for_ten else RED_AGAINST
	var after := (90.0 - red) * rate
	if r.randf() < after / (after + red):
		return Vector2i(r.randi_range(mini(red + 1, 90), 90), 0)
	return Vector2i(r.randi_range(1, red), 0)


## The details of a match just played (flow: MatchFlow); swapped: the human side was the away team.
static func from_flow(flow, swapped: bool) -> Dictionary:
	var s := func(side: int) -> int: return 1 - side if swapped else side
	var goals := []
	for g in flow.goals:
		if bool(g.get("shootout", false)) or String(g.get("name", "")) == "":
			continue
		goals.append([s.call(int(g.side)), String(g.name), flow.goal_minute(g), 0, int(g.scorer_side) != int(g.side), bool(g.get("penalty", false))])
	var cards := []
	for c in flow.card_log:
		cards.append([s.call(int(c.side)), String(c.name), int(c.minute), bool(c.red)])
	var best: Dictionary = flow.man_of_the_match()
	var motm := [s.call(int(best.side)), String(best.name)] if not best.is_empty() else []
	var injuries := []
	for e in flow.injury_log:
		injuries.append([s.call(int(e.side)), String(e.name), bool(e.serious)])
	return _sorted({"goals": goals, "cards": cards, "motm": motm, "injuries": injuries})


## Made-up details for a quick result. ft: each side's goals after 90 minutes (the rest came in
## extra time); seed: keeps a result's details the same every time.
static func made_up(home_spec: String, away_spec: String, hg: int, ag: int, ft := [], seed := 0, absent := [{}, {}]) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash([home_spec, away_spec, hg, ag, seed])
	if ft.size() != 2:
		ft = [hg, ag]
	var elevens := [_eleven(home_spec, absent[0]), _eleven(away_spec, absent[1])]
	var goals := []
	var cards := []
	var reds := [red_minute(int(ft[0]), int(ft[1]), r), red_minute(int(ft[1]), int(ft[0]), r)]
	for side in 2:
		var xi: Array = elevens[side]
		var red: int = reds[1 - side] if reds[1 - side] > 0 else reds[side]
		if xi.is_empty():
			continue
		for g in (hg if side == 0 else ag):
			var n := C26Career._pick_scorer(xi, r)
			if n != "":
				var t: Vector2i = goal_time(r, g >= int(ft[side]), red, reds[1 - side] <= 0)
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
		if reds[side] > 0:
			cards.append([side, String(outfield[r.randi() % outfield.size()].name), reds[side], true])
	var rated := MatchRating.quick_match(elevens, hg, ag, goals, MatchRating.assists(elevens, goals, r), cards, r)
	var best := rated.filter(func(x): return x.motm)
	var motm := [int(best[0].side), String(best[0].name)] if not best.is_empty() else []
	return _sorted({"goals": goals, "cards": cards, "motm": motm})


static func _sorted(d: Dictionary) -> Dictionary:
	(d.goals as Array).sort_custom(func(a, b): return int(a[2]) < int(b[2]) or (int(a[2]) == int(b[2]) and int(a[3]) < int(b[3])))
	(d.cards as Array).sort_custom(func(a, b): return int(a[2]) < int(b[2]))
	return d


## absent: NAME (capitals) -> why, for the players who can't play: their places go to others, as in a match.
## Kept for the session (28 Dec: a season's 500 quick results took five seconds, nearly all of it finding the teams again);
## Teams.write() clears it.
static var elevens := {}
static func _eleven(spec: String, absent := {}) -> Array:
	if absent.is_empty() and spec.get_slice(":", 0).ends_with(".tms"):
		if not elevens.has(spec):
			var found: TeamFile.Team = Teams.find(spec)
			elevens[spec] = found.lineup() if found else []
		return elevens[spec].duplicate()
	var t: TeamFile.Team = Teams.find(spec)
	if t == null:
		return []
	if not absent.is_empty():
		t = OriginalAssets._copy_team(t)
		BestLineup.leave_out(t, absent)
	return t.lineup()


static func _poisson(mean: float, r: RandomNumberGenerator) -> int:
	var limit := exp(-mean)
	var k := 0
	var p := r.randf()
	while p > limit and k < 6:
		p *= r.randf()
		k += 1
	return k


## One line (for footers): "Goals Hano 24' 67', Mattind 12'  ·  Yellow Rone 33'  ·  Red Kanna 70'
## ·  MOTM Hano". "" if empty.
static func line(d: Dictionary) -> String:
	if d.is_empty():
		return ""
	var parts := []
	var goals := ", ".join([0, 1].map(func(s): return side_goals(d, s)).filter(func(t): return t != ""))
	if goals != "":
		parts.append("Goals " + goals)
	for red in [false, true]:
		var cs: Array = (d.get("cards", []) as Array).filter(func(c): return bool(c[3]) == red)
		if not cs.is_empty():
			parts.append(("Red " if red else "Yellow ") + ", ".join(cs.map(func(c): return "%s %d'" % [C26View.scorer_name(String(c[1])), int(c[2])])))
	var motm: Array = d.get("motm", [])
	if not motm.is_empty():
		parts.append("MOTM " + C26View.scorer_name(String(motm[1])))
	return "  ·  ".join(parts)


## One side's scorers as the result cards show them: "Hano 24' 67'  Mattind 12' (og)".
static func side_goals(d: Dictionary, side: int) -> String:
	var order := []
	var times := {}
	for g in d.get("goals", []):
		if int(g[0]) != side:
			continue
		var key := C26View.scorer_name(String(g[1]))
		if not times.has(key):
			order.append(key)
			times[key] = []
		times[key].append(C26View.minute_text(int(g[2]), int(g[3])) + "'" + (" og" if bool(g[4]) else (" pen" if g.size() > 5 and bool(g[5]) else "")))
	return "  ".join(order.map(func(k): return "%s %s" % [k, ", ".join(times[k])]))


## A result as a card of list rows (the modern list draws them; owner, 6 Dec: "show scores
## better", like a results page): the teams and the score, then the time note (FT, AET, PENS)
## with each side's scorers under its name, then the cards and the man of the match. An
## unplayed match is just its first row ("NORTH LONDON RED V WEST LONDON BLUE"). Each row also has "text", for
## screens that don't draw cards.
static func card_rows(home: String, away: String, hg: int, ag: int, played: bool, note: String, d: Dictionary, mine := false) -> Array:
	var m := {"home": home, "away": away, "hg": hg, "ag": ag, "played": played, "note": note, "details": d}
	var out := [{"card": "score", "m": m, "mine": mine,
		"text": ("%s %d  %s %d  %s" % [home, hg, away, ag, note]) if played else "%s V %s" % [home, away]}]
	if played:
		out.append({"card": "goals", "m": m, "mine": mine, "text": "    " + line({"goals": d.get("goals", [])}), "small": true})
		if not (d.get("cards", []) as Array).is_empty() or not (d.get("motm", []) as Array).is_empty():
			out.append({"card": "cards", "m": m, "mine": mine, "small": true,
				"text": "    " + line({"cards": d.get("cards", []), "motm": d.get("motm", [])})})
	out[0].first = true
	out[-1].last = true
	return out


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
