class_name C26News
extends RefCounted
## v2 (the owner, 1 Jan 2027: news and transfers "for the other divisions/leagues"): the NEWS page, one division or league at a time
## or all of them, and the leagues DEALS can be narrowed to. It only reads what the career already keeps (C26Boards' news,
## C26Career.transfers, C26Stats); nothing here changes a career's course.

const STORIES := 20      # the most club stories shown
const DEALS := 12        # and transfers; DEALS has them all


## What the drop-down offers after "all": the career's divisions, the leagues abroad that play a season here, then those only open
## for transfers (C26Abroad). [{name, teams, di: its place in divisions or -1, far: in season.s.abroad or -1}]
static func leagues(c: C26Career) -> Array:
	var out := []
	var s: Dictionary = c.season.s
	for i in s.divisions.size():
		out.append({"name": String(s.divisions[i].name), "teams": s.divisions[i].teams, "di": i, "far": -1})
	var there := {}
	var abroad: Array = s.get("abroad", [])
	for i in abroad.size():
		out.append({"name": _named(String(abroad[i].name), String(abroad[i].country)), "teams": abroad[i].teams, "di": -1, "far": i})
		for id in abroad[i].teams:
			there[id] = true
	for l in C26Abroad.leagues(c):
		if not l.teams.any(func(id): return there.has(id)):
			out.append({"name": _named(C26World.called(String(l.name)), String(l.country)), "teams": l.teams, "di": -1, "far": -1})
	return out


static func _named(name: String, country: String) -> String:
	return name if name.begins_with(country) else "%s (%s)" % [name, country]


## This season's transfers, the latest first: all of them, or those with a club of `teams` on either side.
static func deals(c: C26Career, teams = null) -> Array:
	var out := c.transfers.filter(func(t): return t.season == c.season.s.label and (teams == null or teams.has(t.from) or teams.has(t.to)))
	out.reverse()
	return out


## The NEWS page's rows. league: one of leagues(), or {} for all.
static func rows(c: C26Career, league := {}) -> Array:
	var out := []
	var all: bool = league.is_empty()
	var s: Dictionary = c.season.s
	if all or int(league.di) >= 0:   # clubs abroad have no boards that act
		var open: Dictionary = c.boards.get("open", {})
		var without := open.keys().filter(func(id): return all or league.teams.has(id))
		if not without.is_empty():
			out.append({"text": "CLUBS WITHOUT A MANAGER", "heading": true})
			for id in without:
				out.append({"text": c.name_of(String(id)) + (": %s HAS GONE" % open[id].was if String(open[id].was) != "" else "")})
		out.append({"text": "CLUB NEWS", "heading": true})
		var stories: Array = c.boards.get("news", []).filter(func(n): return all or league.teams.has(n.club))
		stories.reverse()
		for n in stories.slice(0, STORIES):
			var day := C26Calendar.text(s, int(n.day)) if String(n.season) == String(s.label) else String(n.season)
			out.append({"text": "%s  %s" % [day, n.text]})
		if stories.is_empty():
			out.append({"text": "NOTHING YET" if C26Boards.on() else "TURNED OFF: OPTIONS, CAREER, THE OTHER CLUBS' BOARDS ACT"})
	out.append({"text": "LATEST TRANSFERS", "heading": true})
	var moves := deals(c, null if all else league.teams)
	for t in moves.slice(0, DEALS):
		out.append({"text": "%s  %s" % [C26Calendar.text(s, int(t.day)), C26View.deal_line(c, t)], "mine": t.from == c.club or t.to == c.club})
	if moves.is_empty():
		out.append({"text": "NO DEALS YET THIS SEASON"})
	elif moves.size() > DEALS:
		out.append({"text": "AND %d MORE: SEE DEALS" % (moves.size() - DEALS), "small": true})
	if all:
		for i in s.divisions.size():
			out.append_array(_league_rows(c, leagues(c)[i]))
	else:
		out.append_array(_league_rows(c, league))
	return out


## Who leads, the top scorer, the player in form, and in the career's own divisions the month's awards.
static func _league_rows(c: C26Career, league: Dictionary) -> Array:
	var di := int(league.di)
	var far := int(league.far)
	if di < 0 and far < 0:
		return []
	var out := []
	var name := String(c.season.s.divisions[di].name) if di >= 0 else ""
	if far >= 0:
		C26Stats.abroad(c, far, 99)
	var tb: Array = c.season.table(di) if di >= 0 else c.season.abroad_table(far)
	if not tb.is_empty() and int(tb[0].p) > 0:
		out.append({"text": "TOP OF THE TABLE: %s, %d PTS FROM %d" % [c.name_of(tb[0].team), int(tb[0].pts), int(tb[0].p)], "mine": tb[0].team == c.club})
	var top: Array = c.top_scorers(name, 1) if di >= 0 else C26Stats.abroad_scorers(c, far, 1)
	if not top.is_empty():
		out.append({"text": "TOP SCORER: %s, %s, %d" % [top[0].name, c.name_of(top[0].club), int(top[0].goals)], "mine": top[0].club == c.club})
	var form := C26Stats.form(c, name, 1, C26Stats.FORM_APPS, true, -1, far)
	if not form.is_empty():
		out.append({"text": "IN FORM: %s, %s (LAST %d: %s)" % [form[0].name, c.name_of(form[0].club), C26Stats.RECENT, C26Stats.avg_text(int(form[0].recent))], "mine": form[0].club == c.club})
	var months := C26Stats.months_awarded(c) if di >= 0 else []
	if not months.is_empty():
		var mo: int = months[-1]
		var p := C26Stats.player_of_month(c, name, mo)
		if not p.is_empty():
			out.append({"text": "PLAYER OF THE MONTH (%s): %s, %s" % [C26Stats.MONTHS[mo], p.name, c.name_of(p.club)], "mine": p.club == c.club})
		var mg := C26Stats.manager_of_month(c, di, mo)
		if not mg.is_empty():
			out.append({"text": "MANAGER OF THE MONTH (%s): %s" % [C26Stats.MONTHS[mo], C26Stats.manager_name(c, String(mg.club))], "mine": mg.club == c.club})
	if out.is_empty():
		out.append({"text": "NO MATCHES YET"})
	out.push_front({"text": String(league.name).to_upper(), "heading": true})
	return out
