class_name C26Summers
extends RefCounted
## v2 (andre, 19 Dec: "does it play out the world cup and euros between seasons so you can see the results?"): the summer's
## tournaments, played on quick results between a career's seasons with the main menu's own rules (Tournament). Options
## "Summer tournaments" (Settings teams/internationals). Only to follow: nobody is called up, hurt or tired by them, and the
## nations' squads are the team lists' own, not the career's older players.
##
## C26Career.tournaments: [{year, kind, name, winner, final, rows: [{text, heading}]}], the newest last; "seen" once shown.

## The World Cup two years after each Euros (2028, 2030 ...). The Africa Cup is due in June 2027 and in 2028, then every four
## years (as announced in December 2025; unverified).
static func kinds(year: int) -> Array:
	if year % 4 == 2:
		return ["world"]
	if year % 4 == 0:
		return ["euro", "africa"]
	return ["africa"] if year == 2027 else []


static func play(c: C26Career) -> void:
	if not bool(Settings.get_value("teams", "internationals")):
		return
	for kind in kinds(c.year):
		var t := Tournament.create(kind, "", maxi(hash([kind, str(c.rng.seed), c.year]) & 0x7fffffff, 1))
		if t.teams.size() < int(Tournament.KINDS[kind].teams):
			continue   # the nations aren't imported
		var r := RandomNumberGenerator.new()
		r.seed = t.draw_seed
		var guard := 0
		while t.next_index() >= 0 and guard < 200:
			guard += 1
			var i := t.next_index()
			var q := t.quick(i, r)
			t.record(i, int(q.hg), int(q.ag), bool(q.et), q.pens, {}, q.ft)
		if t.champion() < 0:
			continue
		c.tournaments.append({"year": c.year, "kind": kind, "name": "%s %d" % [t.name, c.year], "winner": t.team_name(t.champion()), "final": _line(t, t.fixtures[-1]), "rows": _rows(t), "seen": false})


static func _line(t: Tournament, f: Dictionary) -> String:
	var out := "%s %d %s %d" % [t.team_name(int(f.home)), int(f.hg), t.team_name(int(f.away)), int(f.ag)]
	if bool(f.et):
		out += " AET"
	if not (f.pens as Array).is_empty():
		out += " (%d-%d P)" % [int(f.pens[0]), int(f.pens[1])]
	return out.to_upper()


static func _rows(t: Tournament) -> Array:
	var out := [{"text": "CHAMPIONS: %s" % t.team_name(t.champion()).to_upper(), "heading": true}]
	for stage in ["final", "third", "sf", "qf", "r16", "r32"]:
		var games := t.fixtures.filter(func(f): return String(f.stage) == stage)
		if not games.is_empty():
			out.append({"text": Tournament.STAGE_NAMES[stage], "heading": true})
		for f in games:
			out.append({"text": _line(t, f)})
	for g in t.groups.size():
		out.append({"text": "GROUP %s" % Tournament.GROUP_LETTERS[g], "heading": true})
		for x in t.group_table(g):
			out.append({"text": "%s  %d PTS  ·  W%d D%d L%d  ·  %d-%d" % [t.team_name(int(x.team)).to_upper(), int(x.pts), int(x.w), int(x.d), int(x.l), int(x.gf), int(x.ga)]})
		for f in t.fixtures.filter(func(f): return String(f.stage) == "group" and int(f.group) == g):
			out.append({"small": true, "text": _line(t, f)})
	return out


static func unseen(c: C26Career) -> bool:
	return c.tournaments.any(func(x): return not bool(x.get("seen", true)))
