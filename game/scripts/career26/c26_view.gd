class_name C26View
extends RefCounted
## What the 2026/27 career screens show, worked out from a C26Career (kept apart from the screens
## so it can be tested): every fixture of the season with its competition, the club's matches,
## a day's results, cup rounds, play-offs and the history, as plain text rows.


## Every match of the season: {day, kind, comp, home, away, played, hg, ag, et, pens, tie}
## (et and pens on a tie's last leg once settled), in day order.
## club, day: only that club's, or that day's (the whole list is 2,000 matches and more, 25 ms to make).
static func fixtures(c: C26Career, club := "", day := -1) -> Array:
	var s := c.season.s
	var out := []
	for d in s.divisions:
		if club != "" and not d.teams.has(club):
			continue
		for r in d.rounds:
			if day >= 0 and int(r.day) != day:
				continue
			for m in r.matches:
				if club != "" and m.home != club and m.away != club:
					continue
				out.append({"day": int(r.day), "cup": "", "kind": "league", "comp": String(d.name).to_upper(), "home": m.home, "away": m.away,
					"played": bool(m.played), "hg": int(m.hg), "ag": int(m.ag), "et": false, "pens": [], "group": "league:" + String(d.name),
					"goals": m.get("goals", []), "motm": m.get("motm", []), "cards": m.get("cards", []), "crowd": int(m.get("crowd", 0))})
	for id in s.cups:
		var cup: Dictionary = s.cups[id]
		for r in cup.rounds:
			for t in r.ties:
				if club != "" and t.get("a", club) != club and t.get("b", club) != club:
					continue
				_tie_legs(out, t, "%s %s" % [_short_cup(String(cup.name)), String(r.name).to_upper()], "cup:" + String(id), String(id))
	for name in s.playoffs:
		for st in s.playoffs[name].stages:
			for t in st.ties:
				_tie_legs(out, t, "%s %s" % [String(name).to_upper(), String(st.name).to_upper()], "po:" + String(name))
	if club != "" or day >= 0:
		out = out.filter(func(f): return (club == "" or f.home == club or f.away == club) and (day < 0 or f.day == day))
	out.sort_custom(func(a, b): return a.day < b.day or (a.day == b.day and int(C26Calendar.CUP_DAYS.get(a.cup, 0)) < int(C26Calendar.CUP_DAYS.get(b.cup, 0))))
	return out


## A fixture's date, "SAT 15 AUG".
static func date(c: C26Career, f: Dictionary) -> String:
	return C26Calendar.text(c.season.s, int(f.day), String(f.get("cup", "")))


static func _tie_legs(out: Array, t: Dictionary, comp: String, group: String, cup := "") -> void:
	for li in t.legs.size():
		var l: Dictionary = t.legs[li]
		var last: bool = li == t.legs.size() - 1
		out.append({"day": int(l.day), "cup": cup, "kind": "tie", "comp": comp + (" LEG %d" % (li + 1) if t.legs.size() > 1 else ""),
			"home": l.home, "away": l.away, "played": bool(l.played), "hg": int(l.hg), "ag": int(l.ag),
			"et": bool(t.et) and last, "pens": t.pens if last and t.winner != "" else [], "tie": t, "group": group,
			"goals": l.get("goals", []), "motm": l.get("motm", []), "cards": l.get("cards", []), "crowd": int(l.get("crowd", 0))})


## "ENGLISH CUP", "ENGLISH LEAGUE CUP", "ENGLISH SUPER CUP" (the rules' names, upper case, shortened to fit).
static func _short_cup(name: String) -> String:
	var n := name.to_upper()
	if n.begins_with("THE "):
		n = n.substr(4)
	if n.begins_with("ENGLISH SUPER CUP"):
		n = "ENGLISH SUPER CUP"
	n = n.replace("CHALLENGE CUP", "CUP")
	return n


## A result as one line: "NORTH LONDON RED 2 NORTH LONDON AMBER 1", with "AET" and the shoot-out "(4-3 P)".
static func score_line(c: C26Career, f: Dictionary) -> String:
	if not f.played:
		return "%s V %s" % [c.name_of(f.home), c.name_of(f.away)]
	var t := "%s %d %s %d" % [c.name_of(f.home), f.hg, c.name_of(f.away), f.ag]
	if f.et:
		t += " AET"
	if f.pens.size() == 2:
		t += " (%d-%d P)" % [int(f.pens[0]), int(f.pens[1])]
	return t


## The club's matches still to play (drawn ones only): [{day, comp, home (bool), opponent}].
static func club_next(c: C26Career, count: int) -> Array:
	var out := []
	for f in fixtures(c, c.club):
		if f.played or (f.home != c.club and f.away != c.club):
			continue
		out.append({"day": f.day, "cup": f.cup, "comp": f.comp, "home": f.home == c.club, "opponent": c.name_of(f.away if f.home == c.club else f.home)})
		if out.size() >= count:
			break
	return out


## The club's cup rounds not drawn yet, while it's still in: [{day, cup, comp, sure}]; sure: it plays then, else only if it gets through.
static func cups_ahead(c: C26Career) -> Array:
	var out := []
	for id in c.season.s.cups:
		var cup: Dictionary = c.season.s.cups[id]
		var still := false
		var sure := false
		for r in cup.rounds:
			if c.club in r.get("entrants", []) or c.club in r.get("byes", []):
				still = true
				sure = true
			if bool(r.drawn):
				for t in r.ties:
					if t.a == c.club or t.b == c.club:
						still = String(t.winner) in ["", c.club]
						sure = String(t.winner) == c.club
			elif still and not c.club in r.get("byes", []):
				out.append({"day": int(r.day), "cup": String(id), "comp": "%s %s" % [_short_cup(String(cup.name)), String(r.name).to_upper()], "sure": sure})
				sure = false
	return out


## The club's latest played match, or {}.
static func club_last(c: C26Career) -> Dictionary:
	var last := {}
	for f in fixtures(c, c.club):
		if f.played and (f.home == c.club or f.away == c.club) and (last.is_empty() or f.day >= last.day):
			last = f
	return last


## What the results page can be narrowed to (the owner, 2 Jan 2027: "a horrible long list, have a drop down to select the league"):
## every division, then the cups and play-offs with something played. [{group, name}], the group as in fixtures().
static func result_groups(c: C26Career) -> Array:
	var out: Array = c.season.s.divisions.map(func(d): return {"group": "league:" + String(d.name), "name": String(d.name)})
	for id in competitions(c):
		var group: String = id if id.begins_with("po:") else "cup:" + id
		if not result_days(c, group).is_empty():
			out.append({"group": group, "name": C26Teams.nice_name(competition_name(c, id))})
	return out


## Days that have results, in order (group: that competition's only).
static func result_days(c: C26Career, group := "") -> Array:
	var days := {}
	for d in c.season.s.divisions:
		if group != "" and group != "league:" + String(d.name):
			continue
		for r in d.rounds:
			if not days.has(int(r.day)) and r.matches.any(func(m): return bool(m.played)):
				days[int(r.day)] = true
	var ties := []
	for id in c.season.s.cups:
		if group != "" and group != "cup:" + String(id):
			continue
		for r in c.season.s.cups[id].rounds:
			ties.append_array(r.ties)
	for name in c.season.s.playoffs:
		if group != "" and group != "po:" + String(name):
			continue
		for st in c.season.s.playoffs[name].stages:
			ties.append_array(st.ties)
	for t in ties:
		for l in t.legs:
			if bool(l.played):
				days[int(l.day)] = true
	var out := days.keys()
	out.sort()
	return out


## A day's results grouped by competition: rows [{text, heading, mine}]; group: that competition's only. cells: the modern list's, one line
## a result with what its details panel needs (ModernList.details); else the scorers, and the cards and crowd, are lines of their own.
static func day_rows(c: C26Career, day: int, group := "", cells := false) -> Array:
	var rows := []
	var comp := ""
	for f in fixtures(c, "", day):
		if f.day != day or not f.played or (group != "" and f.group != group):
			continue
		if f.comp != comp:
			comp = f.comp
			rows.append({"text": "%s  (%s)" % [comp, date(c, f)], "heading": true, "mine": false})
		var mine: bool = f.home == c.club or f.away == c.club
		if cells:
			var note := "AET" if f.et else ""
			if f.pens.size() == 2:
				note += ("  " if note != "" else "") + "%d-%d pens" % [int(f.pens[0]), int(f.pens[1])]
			var said := details_line({"goals": f.goals}).strip_edges()
			rows.append({"text": score_line(c, f), "mine": mine, "m": {"home": c.name_of(f.home), "away": c.name_of(f.away), "hg": f.hg, "ag": f.ag,
				"note": note if note != "" else "FT", "details": {"goals": f.goals, "cards": f.cards, "motm": f.motm}, "crowd": crowd_of(c, f)},
				"cells": [c.name_of(f.home), {"text": "%d - %d" % [f.hg, f.ag], "bold": true}, c.name_of(f.away),
					{"text": ("(%s)  " % note if note != "" else "") + said}]})
			continue
		rows.append({"text": score_line(c, f), "heading": false, "mine": mine})
		var d := details_line(f)
		if d != "":
			rows.append({"text": d, "heading": false, "mine": mine, "small": true})
		if group != "":   # one competition's list is short enough for them
			var cards := MatchDetails.line({"cards": f.cards})
			rows.append({"text": "  %sCrowd %s" % [cards + "  ·  " if cards != "" else "", thousands(crowd_of(c, f))], "heading": false, "mine": mine, "small": true})
	return rows


## A played match's crowd: as kept with it, or for one played before it was kept (2 Jan 2027) as the two clubs would draw now.
static func crowd_of(c: C26Career, f: Dictionary) -> int:
	return int(f.crowd) if int(f.get("crowd", 0)) > 0 else C26Stadium.crowd(c, f.home, f.away)


## The half-time scores (C26Career.latest_scores) as rows: the competition of the player's match (m, his score so far, home first) before
## the others. cells: the modern list's columns.
static func latest_rows(c: C26Career, all: Array, m: Dictionary, score: Array, cells: bool) -> Array:
	var mine: String = String(m.ref[0]) if m.kind == "playoff" else c.competition_of(m)
	var groups := {mine: [{"home": m.home, "away": m.away, "hg": score[0], "ag": score[1], "goals": [], "mine": true}]}
	for x in all:
		groups.get_or_add(x.comp, []).append(x)
	var rows := []
	for comp in groups:
		rows.append({"text": String(comp).to_upper() if comp != "" else "OTHER MATCHES", "heading": true})
		for x in groups[comp]:
			var said := "YOUR MATCH" if x.has("mine") else details_line({"goals": x.goals}).strip_edges()
			if cells:
				rows.append({"mine": x.has("mine"), "cells": [c.name_of(x.home), {"text": "%d - %d" % [x.hg, x.ag], "bold": true}, c.name_of(x.away), {"text": said, "dim": true}]})
			else:
				rows.append({"mine": x.has("mine"), "text": "%s  %d - %d  %s" % [c.name_of(x.home), x.hg, x.ag, c.name_of(x.away)]})
	return rows


## v2 (owner, 6 Dec): a played match's scorers with their minutes, home then away, and the man of
## the match: "  Hano(24, 67) Suki(45+2)  -  Mattind(12)   MOTM Suki". "" when there's nothing.
static func details_line(f: Dictionary) -> String:
	var goals: Array = f.get("goals", [])
	var motm: Array = f.get("motm", [])
	if goals.is_empty() and motm.is_empty():
		return ""
	var sides := ["", ""]
	for side in 2:
		var order := []
		var times := {}
		for g in goals:
			if int(g[0]) != side:
				continue
			var key := scorer_name(String(g[1])) + (" og" if bool(g[4]) else "")
			if not times.has(key):
				order.append(key)
				times[key] = []
			times[key].append(minute_text(int(g[2]), int(g[3])))
		sides[side] = " ".join(order.map(func(k): return "%s(%s)" % [k, ", ".join(times[k])]))
	var t: String = "  " + String(sides[0])
	if sides[1] != "":
		t += ("  -  " if sides[0] != "" else "-  ") + sides[1]
	if not motm.is_empty():
		t += "   MOTM " + scorer_name(String(motm[1]))
	return t


## "24", "45+2", "90+4".
static func minute_text(minute: int, added: int) -> String:
	return "%d+%d" % [minute, added] if added > 0 else str(minute)


## A player's name as the results show it: the surname in normal case ("HIRAM HANO" -> "Hano",
## "R.CAMARIANI" -> "Camariani", "VIOREL VAN DINS" -> "Van Dins", "RODRI" -> "Rondi").
static func scorer_name(full: String) -> String:
	var n := full.strip_edges()
	if n.contains("."):
		n = n.substr(n.rfind(".") + 1).strip_edges()
	else:
		var words := n.split(" ", false)
		if words.size() >= 2:
			n = " ".join(words.slice(1))
	return C26Teams.nice_name(n)


## The competitions to view: cups (id) then play-offs ("po:" + division), in the season.
static func competitions(c: C26Career) -> Array:
	var out := []
	if c.season.s.cups.has("CS"):
		out.append("CS")
	for id in c.season.s.cups:
		if id != "CS":
			out.append(id)
	for d in c.season.s.divisions:
		if d.stages.size() > 0:
			out.append("po:" + String(d.name))
	return out


static func competition_name(c: C26Career, id: String) -> String:
	if id.begins_with("po:"):
		return "%s PLAY-OFFS" % id.substr(3).to_upper()
	return _short_cup(String(c.season.s.cups[id].name))


## A cup's or play-off's rounds and ties: rows [{text, heading, mine}]; a round not drawn yet
## shows its day and who enters.
static func competition_rows(c: C26Career, id: String) -> Array:
	var rows := []
	if id.begins_with("po:"):
		var name := id.substr(3)
		var po: Dictionary = c.season.s.playoffs.get(name, {})
		if po.is_empty():
			rows.append({"text": "AFTER THE LEAGUE SEASON", "heading": false, "mine": false})
			var d: Dictionary = {}
			for dv in c.season.s.divisions:
				if dv.name == name:
					d = dv
			if not d.is_empty():
				rows.append({"text": "PLACES %s" % ", ".join(d.playoff.map(func(p): return str(int(p)))), "heading": false, "mine": false})
			return rows
		for st in po.stages:
			rows.append({"text": String(st.name).to_upper(), "heading": true, "mine": false})
			for t in st.ties:
				rows.append_array(_tie_rows(c, t))
		if String(po.winner) != "":
			rows.append({"text": "WINNERS: " + c.name_of(po.winner), "heading": true, "mine": po.winner == c.club})
		return rows
	var cup: Dictionary = c.season.s.cups[id]
	for r in cup.rounds:
		rows.append({"text": "%s  (%s)" % [String(r.name).to_upper(), C26Calendar.text(c.season.s, int(r.day), id)], "heading": true, "mine": false})
		if not bool(r.drawn):
			var n: int = r.entrants.size()
			# Marked (the club's colour) when the club enters here: say so (owner, 7 Dec: "why is
			# this different colour").
			var yours: bool = c.club in r.entrants
			rows.append({"text": "NOT DRAWN YET" + (", %d CLUBS ENTER" % n if n > 0 else "") + (", YOURS AMONG THEM" if yours else ""),
				"heading": false, "mine": yours})
			continue
		for t in r.ties:
			rows.append_array(_tie_rows(c, t))
		var byes: Array = r.get("byes", [])
		if byes.size() > 0:
			rows.append({"text": "BYES: %d CLUBS" % byes.size(), "heading": false, "mine": c.club in byes})
	return rows


static func _tie_rows(c: C26Career, t: Dictionary) -> Array:
	var rows := []
	var mine: bool = t.a == c.club or t.b == c.club
	var legs: Array = t.legs
	for li in legs.size():
		var l: Dictionary = legs[li]
		var last: bool = li == legs.size() - 1
		var f := {"home": l.home, "away": l.away, "played": bool(l.played), "hg": int(l.hg), "ag": int(l.ag),
			"et": bool(t.et) and last, "pens": t.pens if last and t.winner != "" else []}
		rows.append({"text": score_line(c, f), "heading": false, "mine": mine})
		var d := details_line(l)
		if d != "":
			rows.append({"text": d, "heading": false, "mine": mine, "small": true})
	if legs.size() > 1 and t.winner != "":
		rows.append({"text": "  %s GO THROUGH" % c.name_of(t.winner), "heading": false, "mine": mine})
	return rows


## The history: per season, champions, promotions, relegations, cup winners and the club's place.
static func history_rows(c: C26Career) -> Array:
	var rows := []
	for i in range(c.history.size() - 1, -1, -1):
		var h: Dictionary = c.history[i]
		var mine := String(h.get("club_id", c.club))
		rows.append({"text": String(h.season), "heading": true, "mine": false})
		var club: Dictionary = h.get("club", {})
		if not club.is_empty() and not club.has("position"):   # gone down below the last league, with Non-league off (21 Dec)
			rows.append({"text": "%s: OUT OF THE LEAGUES" % c.name_of(mine), "heading": false, "mine": true})
		elif not club.is_empty():
			var t := "%s: %s IN %s" % [c.name_of(mine), ordinal(int(club.position)), String(club.division).to_upper()]
			if String(club.outcome) != "":
				t += ", " + String(club.outcome).to_upper()
			if club.has("prize"):
				t += ", PRIZE " + C26Market.money(int(club.prize) + int(club.get("cup_prize", 0)))
			if int(club.get("owners", 0)) > 0:
				t += ", OWNERS TOOK OUT " + C26Market.money(int(club.owners))
			rows.append({"text": t, "heading": false, "mine": true})
		for d in h.divisions:
			rows.append({"text": "%s CHAMPIONS: %s" % [String(d.name).to_upper(), c.name_of(d.champions)], "heading": false, "mine": d.champions == mine})
			for x in d.promoted:
				rows.append({"text": "  UP: " + c.name_of(x) + (" (PLAY-OFFS)" if x == d.get("playoff_winner", "") else ""), "heading": false, "mine": x == mine})
			for x in d.relegated:
				rows.append({"text": "  DOWN: " + c.name_of(x), "heading": false, "mine": x == mine})
		for id in h.cups:
			if String(h.cups[id]) != "":
				var name: String = _short_cup(String(c.rules.cups.get(id, {}).get("name", id)))
				rows.append({"text": "%s: %s" % [name, c.name_of(h.cups[id])], "heading": false, "mine": h.cups[id] == mine})
		for t in c.tournaments:
			if int(t.year) == int(String(h.season).get_slice("/", 0)) + 1 and String(t.winner) != "":
				rows.append({"text": "%s: %s" % [t.name, String(t.winner).to_upper()], "heading": false, "mine": false})
		for comp in h.get("scorers", {}):
			var e: Dictionary = h.scorers[comp]
			rows.append({"text": "TOP SCORER, %s: %s (%s) %d" % [String(comp).to_upper(), e.name, c.name_of(e.club), int(e.goals)],
				"heading": false, "mine": e.club == mine})
	if rows.is_empty():
		rows.append({"text": "NO SEASONS FINISHED YET", "heading": false, "mine": false})
	return rows


## "J.SMITH  LANCASHIRE CLARET TO YORKSHIRE WHITE  £4.5M" (a transfer entry, C26Market).
static func deal_line(c: C26Career, t: Dictionary) -> String:
	if t.get("free", false):   # C26Contracts
		return "%s  TO %s  FREE%s" % [t.player, c.name_of(t.to), " (WAS AT %s)" % c.name_of(t.from) if String(t.from) != "" else ""]
	if t.has("loan"):   # v2 (13 Dec): loans
		return "%s  %s TO %s  ON LOAN %s (%s)" % [t.player, c.name_of(t.from), c.name_of(t.to), String(t.loan), C26Market.money(int(t.fee))]
	return "%s  %s TO %s  %s" % [t.player, c.name_of(t.from), c.name_of(t.to), C26Market.money(int(t.fee))]


static func ordinal(n: int) -> String:
	if n % 100 in [11, 12, 13]:
		return "%dTH" % n
	return "%d%s" % [n, ["TH", "ST", "ND", "RD", "TH", "TH", "TH", "TH", "TH", "TH"][n % 10]]


## 12345 as "12,345".
static func thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(-3)
	return s + out


## Who retired from your club in the summer and who came up from the youth team (C26Ages), while the
## summer's window is open.
static func summer_lines(c: C26Career) -> Array:
	return _summer(c) + C26Training.news(c) + _rusty(c) + (["YOUR ASSISTANT'S REPORT IS IN: SEE SQUAD"] if C26Training.due(c) else [])


## Who has got worse for want of games, while the window he was judged at is open; four at most.
static func _rusty(c: C26Career) -> Array:
	if String(c.rusty.get("when", "")) != "%s:%d" % [c.season.s.label, C26Market.window_of(int(c.season.s.day))]:
		return []
	var list: Array = c.rusty.get("players", [])
	var out := list.slice(0, 4).map(func(e): return "NOT PLAYING: %s DOWN FROM %d TO %d" % [String(e[0]), int(e[1]), int(e[2])])
	if list.size() > 4:
		out.append("AND %d MORE WHO NEED GAMES" % (list.size() - 4))
	return out


static func _summer(c: C26Career) -> Array:
	if String(c.summer.get("season", "")) != String(c.season.s.label) or C26Market.window_of(int(c.season.s.day)) != 0:
		return []
	var out := []
	for e in c.summer.get("retired", []):
		out.append("RETIRED: %s (%d)" % [String(e[0]), int(e[1])])
	var left: Array = c.summer.get("left", [])   # C26Contracts
	for e in left.slice(0, 5):
		out.append("CONTRACT ENDED: %s (OVERALL %d) HAS LEFT" % [String(e[0]), int(e[1])])
	if left.size() > 5:
		out.append("AND %d MORE WHOSE CONTRACTS ENDED" % (left.size() - 5))
	for e in c.summer.get("youth", []):
		out.append("FROM THE YOUTH TEAM: %s (%d), OVERALL %d" % [String(e[0]), int(e[1]), int(e[2])])
	var better: Array = c.summer.get("better", [])
	for e in better.slice(0, 4):
		out.append(C26Training._line(e))
	if better.size() > 4:
		out.append("AND %d MORE WHO IMPROVED" % (better.size() - 4))
	return out
