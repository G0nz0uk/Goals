class_name C26ClubStats
extends RefCounted
## v2 (owner, 21 Dec: "each club should have stats like you have done, but a graph to show your position as it goes throughout
## the season"): a club's season for its page, any club of the career's divisions or of the leagues abroad.


## Where a club's league is: {name, teams, rounds, points, order, up, playoff, down} or {}.
static func league(c: C26Career, id: String) -> Dictionary:
	for d in c.season.s.divisions:
		if d.teams.has(id):
			return d
	for lg in c.season.s.get("abroad", []):
		if lg.teams.has(id):
			return {"name": lg.name, "teams": lg.teams, "rounds": lg.rounds, "points": [3, 1, 0], "order": ["points", "goal_difference", "goals_scored"],
				"up": [], "playoff": [], "down": []}
	return {}


## Its place in the table after each round it has played: [4, 6, 3 ...]. The last is the table's.
static func positions(c: C26Career, id: String) -> Array:
	var d := league(c, id)
	var out := []
	if d.is_empty():
		return out
	var results := []
	var rounds: Array = d.rounds.duplicate()
	rounds.sort_custom(func(a, b): return int(a.day) < int(b.day))
	var played := false
	for rd in rounds:
		var any := false
		for m in rd.matches:
			if bool(m.get("played", false)):
				results.append({"home": m.home, "away": m.away, "hg": m.hg, "ag": m.ag})
				any = true
				played = played or m.home == id or m.away == id
		if any and played:
			var tb := C26Table.rows(d.teams, results, d.points, d.order)
			for i in tb.size():
				if tb[i].team == id:
					out.append(i + 1)
	return out


## For ModernList.chart (d: a league, or a past season's {size, matches, up, playoff, down}); line: positions().
static func chart(d: Dictionary, line: Array, title := "") -> Dictionary:
	var ints := func(a): return a.map(func(x): return int(x))
	return {"title": title, "line": ints.call(line), "teams": int(d.size if d.has("size") else d.get("teams", []).size()),
		"rounds": int(d.matches if d.has("matches") else d.get("rounds", []).size()),
		"up": ints.call(d.get("up", [])), "playoff": ints.call(d.get("playoff", [])), "down": ints.call(d.get("down", []))}


## The club's league matches: {home: [w, d, l], away: [w, d, l], gf, ga, clean, best, worst, run, played}.
static func figures(c: C26Career, id: String) -> Dictionary:
	var out := {"home": [0, 0, 0], "away": [0, 0, 0], "gf": 0, "ga": 0, "clean": 0, "best": "", "worst": "", "run": 0, "played": 0}
	var most := 0
	var least := 0
	var run := 0
	for rd in league(c, id).get("rounds", []):
		for m in rd.matches:
			if not bool(m.get("played", false)) or (m.home != id and m.away != id):
				continue
			var home: bool = m.home == id
			var f := int(m.hg) if home else int(m.ag)
			var a := int(m.ag) if home else int(m.hg)
			out["home" if home else "away"][0 if f > a else (1 if f == a else 2)] += 1
			out.played += 1
			out.gf += f
			out.ga += a
			out.clean += int(a == 0)
			run = run + 1 if f >= a else 0
			out.run = maxi(out.run, run)
			var text := "%d-%d %s %s" % [f, a, "V" if home else "AT", c.name_of(String(m.away if home else m.home))]
			if f - a > most:
				most = f - a
				out.best = text
			if f - a < least:
				least = f - a
				out.worst = text
	return out


static func rows(c: C26Career, id: String) -> Array:
	var out := []
	var d := league(c, id)
	var line := positions(c, id)
	var f := figures(c, id)
	out.append({"text": "%s  ·  %s" % [String(d.get("name", "")).to_upper(), String(c.season.s.label)], "heading": true})
	if line.is_empty():
		out.append({"text": "NO LEAGUE MATCHES PLAYED YET"})
	else:
		out.append({"text": "%s OF %d  ·  HIGHEST %s  ·  LOWEST %s" % [C26View.ordinal(line[-1]), d.teams.size(), C26View.ordinal(line.min()), C26View.ordinal(line.max())], "mine": id == c.club})
		out.append({"text": "AT HOME  WON %d  DRAWN %d  LOST %d" % f.home})
		out.append({"text": "AWAY  WON %d  DRAWN %d  LOST %d" % f.away})
		out.append({"text": "GOALS %d FOR, %d AGAINST  ·  CLEAN SHEETS %d" % [f.gf, f.ga, f.clean]})
		out.append({"text": "LONGEST RUN WITHOUT DEFEAT %d" % f.run})
		if f.best != "":
			out.append({"text": "BIGGEST WIN %s" % f.best})
		if f.worst != "":
			out.append({"text": "HEAVIEST DEFEAT %s" % f.worst})
	var team := C26Stats.club_players(c, id)
	if not team.is_empty():
		out.append({"text": "THE PLAYERS, ALL MATCHES" if c.season.s.divisions.any(func(x): return x.teams.has(id)) else "THE PLAYERS, IN EUROPE", "heading": true})
		var need := maxi(int(team.map(func(e): return int(e.apps)).max()) / 3, 1)
		var best := team.filter(func(e): return int(e.apps) >= need)
		out.append({"text": "BEST AVERAGE  %s  %s" % [best[0].name, C26Stats.avg_text(int(best[0].avg))]})
		for k in [["goals", "MOST GOALS"], ["assists", "MOST ASSISTS"], ["won", "MOST TACKLES WON"], ["motm", "MAN OF THE MATCH"]]:
			var by := team.duplicate()
			by.sort_custom(func(x, y): return x[k[0]] > y[k[0]] or (x[k[0]] == y[k[0]] and x.avg > y.avg))
			if int(by[0][k[0]]) > 0:
				out.append({"text": "%s  %s  %d" % [k[1], by[0].name, int(by[0][k[0]])]})
	var past := []
	for i in range(c.history.size() - 1, -1, -1):
		for dv in c.history[i].get("divisions", []):
			var at: int = dv.order.find(id)
			if at >= 0:
				past.append({"text": "%s  %s  %s OF %d%s" % [String(c.history[i].season), String(dv.name).to_upper(), C26View.ordinal(at + 1), dv.order.size(),
					"  ·  UP" if id in dv.get("promoted", []) else ("  ·  DOWN" if id in dv.get("relegated", []) else "")]})
	if not past.is_empty():
		out.append({"text": "SEASON BY SEASON", "heading": true})
		out.append_array(past)
	return out
