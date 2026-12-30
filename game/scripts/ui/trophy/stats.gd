extends RefCounted
## The trophy scene: the finished tournament in figures, from what Tournament keeps (goals, cards and man of the match awards by player,
## and every result). The game keeps no ratings over a tournament, so the best player goes by points, v2's own rule: BEST_MOTM for each
## man of the match award and one for each goal, then the side that went further.

const BEST_MOTM := 2


## The best by points: {name, team, n, goals, motm}; team "": anyone's.
static func best(t: Tournament, team := "") -> Dictionary:
	var by := {}
	for which in ["scorers", "motm"]:
		for e in MatchDetails.leaders(t.stats, which, 5000):
			var key := "%s|%s" % [e.name, e.team]
			if not by.has(key):
				by[key] = {"name": String(e.name), "team": String(e.team), "goals": 0, "motm": 0}
			by[key]["goals" if which == "scorers" else "motm"] = int(e.n)
	var went := {}                 # matches played: how far they went
	for f in t.fixtures:
		for ti in [f.home, f.away]:
			if f.played:
				went[t.team_name(ti).to_lower()] = int(went.get(t.team_name(ti).to_lower(), 0)) + 1
	var top := {}
	var top_v := -1.0
	for key in by:
		var e: Dictionary = by[key]
		if team != "" and String(e.team).to_lower() != team.to_lower():
			continue
		var v: float = int(e.goals) + BEST_MOTM * int(e.motm) + 0.01 * int(went.get(String(e.team).to_lower(), 0))
		if v > top_v:
			top_v = v
			top = e
	return top


static func _some(n: int, one: String, many := "") -> String:
	return "%d %s" % [n, one if n == 1 else (many if many != "" else one + "S")]


## What rolls by: [heading, name, line under it, team (for the face; "" none)].
## what: what it is called; mine: whose side of it (a career competition put as a Tournament, C26Trophies).
static func cards(t: Tournament, what := "TOURNAMENT", mine := "") -> Array:
	var out := []
	if mine == "":
		mine = t.team_name(t.champion())
	var who := func(head: String, e: Dictionary, line: String) -> void:
		if not e.is_empty():
			out.append([head, String(e.name).to_upper(), "%s   %s" % [String(e.team).to_upper(), line], String(e.team)])
	var record := func(e: Dictionary) -> String: return "" if e.is_empty() else "%s, %s" % [_some(e.goals, "GOAL"), _some(e.motm, "MOTM AWARD")]
	var b := best(t)
	who.call("PLAYER OF THE %s" % what, b, record.call(b))
	b = best(t, mine)
	who.call("%s'S BEST PLAYER" % mine.to_upper(), b, record.call(b))
	for k in [["scorers", "TOP SCORER", "GOAL", ""], ["motm", "MOST MAN OF THE MATCH AWARDS", "AWARD", ""], ["yellow", "MOST YELLOW CARDS", "YELLOW CARD", ""], ["red", "MOST RED CARDS", "RED CARD", ""]]:
		var all := MatchDetails.leaders(t.stats, k[0], 5000)
		if not all.is_empty():
			var level := all.filter(func(e): return int(e.n) == int(all[0].n)).size()
			who.call(k[1], all[0], _some(all[0].n, k[2]) + (", LEVEL WITH %d MORE" % (level - 1) if level > 1 else ""))
		if k[0] in ["scorers", "yellow"]:
			var ours := all.filter(func(e): return String(e.team).to_lower() == mine.to_lower())
			if not ours.is_empty():
				who.call("%s'S %s" % [mine.to_upper(), k[1]], ours[0], _some(ours[0].n, k[2]))
	var goals := {}
	var against := {}
	var games := {}
	var cards_of := {}
	var total := 0
	var played := 0
	var big := []
	for f in t.fixtures:
		if not f.played:
			continue
		played += 1
		total += int(f.hg) + int(f.ag)
		for s in [[f.home, f.hg, f.ag, 0], [f.away, f.ag, f.hg, 1]]:
			goals[s[0]] = int(goals.get(s[0], 0)) + int(s[1])
			against[s[0]] = int(against.get(s[0], 0)) + int(s[2])
			games[s[0]] = int(games.get(s[0], 0)) + 1
			for c in f.get("details", {}).get("cards", []):
				if int(c[0]) == int(s[3]):
					cards_of[s[0]] = int(cards_of.get(s[0], 0)) + 1
		var gap := absi(int(f.hg) - int(f.ag))
		if big.is_empty() or gap > int(big[0]) or (gap == int(big[0]) and int(f.hg) + int(f.ag) > int(big[2])):
			big = [gap, f, int(f.hg) + int(f.ag)]
	var top := func(d: Dictionary) -> int:
		var at: int = d.keys()[0]
		for ti in d:
			if d[ti] > d[at]:
				at = ti
		return at
	if not goals.is_empty():
		var a: int = top.call(goals)
		out.append(["MOST GOALS", t.team_name(a).to_upper(), "%s IN %s" % [_some(goals[a], "GOAL"), _some(games[a], "MATCH", "MATCHES")], ""])
		var tight := -1                  # of those who came through the groups
		for ti in games:
			if games[ti] >= 4 and (tight < 0 or float(against[ti]) / games[ti] < float(against[tight]) / games[tight]):
				tight = ti
		if tight >= 0:
			out.append(["BEST DEFENCE", t.team_name(tight).to_upper(), "LET IN %s IN %s" % [_some(against[tight], "GOAL"), _some(games[tight], "MATCH", "MATCHES")], ""])
		if not cards_of.is_empty():
			var c: int = top.call(cards_of)
			out.append(["MOST CARDS", t.team_name(c).to_upper(), _some(cards_of[c], "CARD"), ""])
		out.append(["BIGGEST WIN", "%s %d-%d %s" % [t.team_name(big[1].home).to_upper(), big[1].hg, big[1].ag, t.team_name(big[1].away).to_upper()], "", ""])
		out.append(["THE %s" % what, _some(total, "GOAL"), "IN %s: %.1f A MATCH" % [_some(played, "MATCH", "MATCHES"), float(total) / played], ""])
	return out


## The champions' way there: "GROUP L  ENGLAND 2-0 PANAMA", ...
static func road(t: Tournament) -> Array:
	var out := []
	for i in t.fixtures.size():
		var f: Dictionary = t.fixtures[i]
		if f.played and (f.home == t.champion() or f.away == t.champion()):
			out.append("%s:  %s %d-%d %s%s" % [t.stage_name(i).to_upper(), t.team_name(f.home).to_upper(), f.hg, f.ag, t.team_name(f.away).to_upper(),
				(" (PENS %d-%d)" % [f.pens[0], f.pens[1]]) if (f.pens as Array).size() == 2 else (" AFTER EXTRA TIME" if f.et else "")])
	return out


static func beaten(t: Tournament) -> String:
	return String(t.teams[Tournament.loser_of(t.fixtures[-1])].spec)


## A player's head by his name and nation, or null.
static func face(t: Tournament, name: String, team: String) -> Texture2D:
	for n in t.teams:
		if String(n.name).to_lower() == team.to_lower():
			var side := Teams.find(String(n.spec))
			if side != null:
				for p in side.players:
					if p.name.to_upper() == name.to_upper():
						return PlayerFaces.head(p, PlayerFaces.KEEPER if p.position == 0 else PlayerFaces.shirt_of(side), side.name)
	return null
