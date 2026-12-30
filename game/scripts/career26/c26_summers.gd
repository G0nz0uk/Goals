class_name C26Summers
extends RefCounted
## v2 (owner, 19 Dec: "does it play out the world cup and euros between seasons so you can see the results?"): the summer's
## tournaments, played on quick results between a career's seasons with the main menu's own rules (Tournament). Options
## "Summer tournaments" (Settings teams/internationals). Only to follow (but see C26Winter, the African Finals in January): nobody is called up, hurt or tired by them, and the
## nations' squads are the team lists' own, not the career's older players.
##
## C26Career.tournaments: [{year, kind, name, winner, final, rows: [{text, heading}]}], the newest last; "seen" once shown.

## The World Finals two years after each Euros (2028, 2030 ...). The African Finals is due in June 2027 and in 2028, then every four
## years (as announced in December 2025; unverified).
static func kinds(year: int) -> Array:
	if year % 4 == 2:
		return ["world"]
	if year % 4 == 0:
		return ["euro", "africa"]
	return ["africa"] if year == 2027 else []


## Returns each one's players for the Ballon d'Or (C26Ballon.summer).
static func play(c: C26Career) -> Array:
	var players: Array = c.winter.get("players", [])   # January's African Finals counts too
	C26Winter.show(c)
	c.winter = {}
	players.append_array(C26Nations.finish(c))   # begun with the option on, or in the season before
	if not bool(Settings.get_value("teams", "internationals")):
		return players
	var names: Array = c.nations.get("field", []) if C26Nations.this_season(c) else []   # who qualified
	for kind in kinds(c.year):
		if kind == "africa" and C26Winter.played(c, c.year):
			continue
		var done := play_one(c, kind, c.year, names if kind != "africa" else [])
		if not done.is_empty():
			c.tournaments.append(done.entry)
			players.append_array(done.players)
	return players


## One tournament: {tournament, entry, players}, {} when the nations aren't imported.
static func play_one(c: C26Career, kind: String, year: int, names := []) -> Dictionary:
	var t := Tournament.create(kind, "", maxi(hash([kind, str(c.rng.seed), year]) & 0x7fffffff, 1), names)
	if t.teams.size() < int(Tournament.KINDS[kind].teams):
		return {}
	var r := RandomNumberGenerator.new()
	r.seed = t.draw_seed
	var guard := 0
	while t.next_index() >= 0 and guard < 200:
		guard += 1
		var i := t.next_index()
		var q := t.quick(i, r)
		t.record(i, int(q.hg), int(q.ag), bool(q.et), q.pens, {}, q.ft)
	if t.champion() < 0:
		return {}
	return {"tournament": t, "players": [_players(t, kind)],
		"entry": {"year": year, "kind": kind, "name": "%s %d" % [t.name, year], "winner": t.team_name(t.champion()), "final": _line(t, t.fixtures[-1]), "rows": _rows(t), "seen": false}}


static func _players(t: Tournament, kind: String) -> Dictionary:
	var out := {"kind": kind, "name": t.name.to_upper(), "goals": {}, "motm": {}, "winners": [], "losers": []}
	for f in t.fixtures:
		for g in f.get("details", {}).get("goals", []):
			if not bool(g[4]):
				out.goals[String(g[1])] = int(out.goals.get(String(g[1]), 0)) + 1
		var best: Array = f.get("details", {}).get("motm", [])
		if best.size() == 2:
			out.motm[String(best[1])] = int(out.motm.get(String(best[1]), 0)) + 1
	var last: Dictionary = t.fixtures[-1]
	for team in [int(last.home), int(last.away)]:
		out["winners" if team == t.champion() else "losers"] = MatchDetails._eleven(String(t.teams[team].spec)).map(func(p): return String(p.name))
	return out


static func _line(t: Tournament, f: Dictionary) -> String:
	if not bool(f.played):
		return ("%s V %s" % [t.team_name(int(f.home)), t.team_name(int(f.away))]).to_upper()
	var out := "%s %d %s %d" % [t.team_name(int(f.home)), int(f.hg), t.team_name(int(f.away)), int(f.ag)]
	if bool(f.et):
		out += " AET"
	if not (f.pens as Array).is_empty():
		out += " (%d-%d P)" % [int(f.pens[0]), int(f.pens[1])]
	if f.has("first"):
		out += " (AGG %d-%d)" % [int(f.hg) + int(f.first[0]), int(f.ag) + int(f.first[1])]
	return out.to_upper()


static func _rows(t: Tournament) -> Array:
	var nations := t.kind in ["nations", "qual"]
	var qual := t.kind == "qual"
	var out := [{"text": "CHAMPIONS: %s" % t.team_name(t.champion()).to_upper() if t.completed() and not qual else "IN PROGRESS", "heading": true}]
	if qual and not t.extra.through.is_empty():
		var over := C26Qualifying.over(t)
		out = [{"text": "THROUGH TO THE %s: %d%s" % ["EUROPEAN FINALS" if String(t.extra.target) == "euro" else "WORLD FINALS", t.extra.through.size(), "" if over else ", MORE FROM THE PLAY-OFFS"], "heading": true}]
		var names: Array = t.extra.through.map(func(x): return t.team_name(int(x)).to_upper())
		for at in range(0, names.size(), 6):
			out.append({"text": ", ".join(names.slice(at, at + 6))})
	for stage in ["final", "third", "sf", "qf", "pofi", "posf", "po", "r16", "r32"]:
		var games := t.fixtures.filter(func(f): return String(f.stage) == stage)
		if not games.is_empty():
			out.append({"text": Tournament.STAGE_NAMES[stage], "heading": true})
		for f in games:
			out.append({"text": _line(t, f)})
	for g in t.groups.size():
		out.append({"text": "GROUP %s" % t.group_name(g), "heading": true})
		var tb := t.group_table(g)
		for x in tb:
			var z := ""   # the Nations Series's: where a place leads
			if nations and int(x.p) > 0:
				z = {"up": "  ·  QUALIFY" if qual else "  ·  QUARTER-FINALS" if t.league(g) == 0 else "  ·  UP", "playoff": "  ·  PLAY-OFF", "down": "  ·  DOWN", "": ""}[t.zone(g, tb.find(x))]
			out.append({"text": "%s  %d PTS  ·  W%d D%d L%d  ·  %d-%d%s" % [t.team_name(int(x.team)).to_upper(), int(x.pts), int(x.w), int(x.d), int(x.l), int(x.gf), int(x.ga), z]})
		for f in t.fixtures.filter(func(f): return String(f.stage) == "group" and int(f.group) == g):
			out.append({"small": true, "text": _line(t, f)})
	return out


static func unseen(c: C26Career) -> bool:
	return c.tournaments.any(func(x): return not bool(x.get("seen", true)))
