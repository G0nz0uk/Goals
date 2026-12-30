class_name C26Table
extends RefCounted
## A division's table (docs/CAREER_2026_PLAN.md, D) with the season's tie-break order
## (career26_rules.json tie_breaks): points, goal_difference, goals_scored, wins,
## head_to_head_points, head_to_head_goal_difference, head_to_head_away_goals, playoff. Teams level
## on every rule so far are split by the next; head-to-head rules count only the matches among the
## teams still level. "playoff" (a one-off match in reality) and anything still level fall back to
## the order the teams were given in, so the table is always the same for the same results.


## Rows best first: {team, p, w, d, l, gf, ga, gd, pts, form}; form: the last FORM results, oldest
## first ("W", "D", "L"; the owner, 13 Dec, as the BBC's table). teams: ids in their fallback order;
## results: [{home, away, hg, ag}] (played matches only); points: [win, draw, loss].
const FORM := 5


static func rows(teams: Array, results: Array, points: Array, order: Array) -> Array:
	var by := {}
	for t in teams:
		by[t] = {"team": t, "p": 0, "w": 0, "d": 0, "l": 0, "gf": 0, "ga": 0, "gd": 0, "pts": 0, "form": []}
	for r in results:
		if not by.has(r.home) or not by.has(r.away):
			continue
		_add(by[r.home], int(r.hg), int(r.ag), points)
		_add(by[r.away], int(r.ag), int(r.hg), points)
	for t in by:
		by[t].form = by[t].form.slice(-FORM)
	var ranked := _rank(teams.duplicate(), 0, by, results, points, order)
	return ranked.map(func(t): return by[t])


static func _add(row: Dictionary, f: int, a: int, points: Array) -> void:
	row.p += 1
	row.gf += f
	row.ga += a
	row.gd = row.gf - row.ga
	if f > a:
		row.w += 1
		row.pts += int(points[0])
	elif f == a:
		row.d += 1
		row.pts += int(points[1])
	else:
		row.l += 1
		row.pts += int(points[2])
	row.form.append("W" if f > a else ("D" if f == a else "L"))


static func _rank(group: Array, k: int, by: Dictionary, results: Array, points: Array, order: Array) -> Array:
	if group.size() <= 1 or k >= order.size():
		return group
	var key: String = order[k]
	var value := {}
	if key.begins_with("head_to_head"):
		var mini := {}
		for t in group:
			mini[t] = {"pts": 0, "gd": 0, "away": 0}
		for r in results:
			if mini.has(r.home) and mini.has(r.away):
				var hg := int(r.hg)
				var ag := int(r.ag)
				mini[r.home].gd += hg - ag
				mini[r.away].gd += ag - hg
				mini[r.away].away += ag
				mini[r.home].pts += int(points[0]) if hg > ag else (int(points[1]) if hg == ag else int(points[2]))
				mini[r.away].pts += int(points[0]) if ag > hg else (int(points[1]) if hg == ag else int(points[2]))
		for t in group:
			value[t] = {"head_to_head_points": mini[t].pts, "head_to_head_goal_difference": mini[t].gd,
				"head_to_head_away_goals": mini[t].away}.get(key, 0)
	else:
		for t in group:
			var row: Dictionary = by[t]
			value[t] = {"points": row.pts, "goal_difference": row.gd, "goals_scored": row.gf, "wins": row.w}.get(key, 0)
	# Buckets by value, best first; the given order kept inside each (a stable sort).
	var keys := []
	for t in group:
		if not value[t] in keys:
			keys.append(value[t])
	keys.sort()
	keys.reverse()
	var out := []
	for v in keys:
		var bucket := group.filter(func(t): return value[t] == v)
		out.append_array(_rank(bucket, k + 1, by, results, points, order))
	return out
