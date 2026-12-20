class_name C26Stats
extends RefCounted
## v2 (owner, 13 Dec): the career's fun stats. "Top highest average player ratings each game so
## you can see who is in form", "manager and player of the month and season and also records",
## "a stats page for the manager: clubs managed, wins, losses, draws, win %, players bought,
## sold, awards", and "on each player ... his history of clubs he has been sold to and his
## stats during his time and how much he got sold for".
##
## Each result gives every player in both elevens a match rating (rating(): v2's own formula,
## nothing like it in the original) kept in the season, season.s.pstats:
##   "club|name" -> {a: appearances, g: goals, r: rating total in tenths, mo: men of the match,
##                   d: the club's division (or "" outside the divisions), m: {month: [a, r, g]}}
## A season's end (season_end) keeps the awards in the history entry, each player's season in
## C26Career.player_history (name -> [[season, club, apps, goals, average x10]]) and updates
## C26Career.records. The months: the league's days split into August to May (month_of).

const MONTHS := ["AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER", "JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY"]
const MIN_SHARE := 0.4     # a player of the season played at least 40% of the league's rounds
const MONTH_APPS := 2      # and a player of the month at least 2 matches in it
const FORM_APPS := 3       # the form table: at least 3 matches
const RECENT := 5          # "in form": the average of his last 5 matches


## A match rating in tenths (30-100): 6.0, his quality, the result, his goals, man of the
## match, a clean sheet for keepers and defenders, cards, and a little luck.
static func rating(p: Dictionary, side: int, hg: int, ag: int, events: Array, cards: Array, motm: Array, r: RandomNumberGenerator) -> int:
	var name := String(p.name)
	var pos := int(p.position)
	var x := 60.0 + (PlayerRating.of_dict(p) - 75) * 0.4
	var gf := hg if side == 0 else ag
	var ga := ag if side == 0 else hg
	x += 5.0 if gf > ga else (-5.0 if gf < ga else 0.0)
	for e in events:
		if int(e[0]) == side and String(e[1]) == name and not bool(e[4]):
			x += 10.0
	if motm.size() == 2 and int(motm[0]) == side and String(motm[1]) == name:
		x += 10.0
	if pos <= 1:
		x += (8.0 if pos == 0 else 5.0) if ga == 0 else (-5.0 if ga >= 3 else 0.0)
	for e in cards:
		if int(e[0]) == side and String(e[1]) == name:
			x += -15.0 if bool(e[3]) else -3.0
	x += r.randi_range(-6, 6)
	return clampi(roundi(x), 30, 100)


static func month_of(c: C26Career, day: int) -> int:
	return clampi(posmod(int(C26Calendar.of(c.season.s, day).month) - 8, 12), 0, MONTHS.size() - 1)   # by the date (18 Dec)


## One result (C26Career._on_result): every player in the two elevens.
static func record(c: C26Career, m: Dictionary, elevens: Array, events: Array, cards: Array, motm: Array, hg: int, ag: int) -> void:
	var s: Dictionary = c.season.s
	var r := RandomNumberGenerator.new()
	r.seed = hash(["ratings", str(c.rng.seed), String(s.label), m.ref, hg, ag])
	var month := str(month_of(c, int(s.day)))
	var table: Dictionary = s.get_or_add("pstats", {})
	for side in 2:
		var id: String = m.home if side == 0 else m.away
		var div := ""
		for d in s.divisions:
			if d.teams.has(id):
				div = String(d.name)
		for p in elevens[side]:
			var key := "%s|%s" % [id, String(p.name)]
			var e: Dictionary = table.get_or_add(key, {"a": 0, "g": 0, "r": 0, "mo": 0, "d": div, "m": {}})
			var rt := clampi(rating(p, side, hg, ag, events, cards, motm, r) + C26Moves.mood(c, id, p), 30, 100)
			var goals := events.filter(func(g): return int(g[0]) == side and String(g[1]) == String(p.name) and not bool(g[4])).size()
			e.a = int(e.a) + 1
			e.g = int(e.g) + goals
			e.r = int(e.r) + rt
			e.d = div
			var last: Array = e.get_or_add("l", [])
			last.append(rt)
			if last.size() > RECENT:
				last.pop_front()
			if motm.size() == 2 and int(motm[0]) == side and String(motm[1]) == String(p.name):
				e.mo = int(e.mo) + 1
			if m.kind == "league":
				var mm: Array = e.m.get_or_add(month, [0, 0, 0])
				mm[0] = int(mm[0]) + 1
				mm[1] = int(mm[1]) + rt
				mm[2] = int(mm[2]) + goals


## The form table: [{club, name, apps, goals, avg (tenths, the season), recent (tenths, the last
## RECENT matches), motm}], the best season's average first (by_recent: the best recent); div ""
## for every club.
static func form(c: C26Career, div: String, n := 30, min_apps := FORM_APPS, by_recent := false) -> Array:
	var out := []
	var table: Dictionary = c.season.s.get("pstats", {})
	for key in table:
		var e: Dictionary = table[key]
		if (div != "" and String(e.d) != div) or int(e.a) < min_apps:
			continue
		var last: Array = e.get("l", [])
		var recent := 0
		for x in last:
			recent += int(x)
		var item := {"club": String(key).get_slice("|", 0), "name": String(key).get_slice("|", 1), "apps": int(e.a),
			"goals": int(e.g), "avg": roundi(float(e.r) / float(e.a)), "motm": int(e.mo),
			"recent": roundi(float(recent) / last.size()) if not last.is_empty() else 0}
		item.key = int(item.recent) if by_recent else int(item.avg)
		out.append(item)
	out.sort_custom(func(a, b): return a.key > b.key or (a.key == b.key and (a.apps > b.apps or (a.apps == b.apps and a.name < b.name))))
	return out.slice(0, n)


static func avg_text(tenths: int) -> String:
	return "%d.%d" % [tenths / 10, tenths % 10]


## The player of the month in a division: {name, club, apps, avg, goals} or {}.
static func player_of_month(c: C26Career, div: String, month: int) -> Dictionary:
	var best := {}
	var table: Dictionary = c.season.s.get("pstats", {})
	for key in table:
		var e: Dictionary = table[key]
		if String(e.d) != div:
			continue
		var mm: Array = e.m.get(str(month), [0, 0, 0])
		if int(mm[0]) < MONTH_APPS:
			continue
		var avg := roundi(float(mm[1]) / float(mm[0]))
		if best.is_empty() or avg > int(best.avg) or (avg == int(best.avg) and int(mm[2]) > int(best.goals)):
			best = {"club": String(key).get_slice("|", 0), "name": String(key).get_slice("|", 1), "apps": int(mm[0]), "avg": avg, "goals": int(mm[2])}
	return best


## A division's league results by club in a month: club -> [w, d, l, gf, ga, pts].
static func month_results(c: C26Career, di: int, month: int) -> Dictionary:
	var out := {}
	for rd in c.season.s.divisions[di].rounds:
		if month >= 0 and month_of(c, int(rd.day)) != month:
			continue
		for x in rd.matches:
			if not bool(x.get("played", false)):
				continue
			for side in 2:
				var id: String = x.home if side == 0 else x.away
				var gf := int(x.hg) if side == 0 else int(x.ag)
				var ga := int(x.ag) if side == 0 else int(x.hg)
				var t: Array = out.get_or_add(id, [0, 0, 0, 0, 0, 0])
				t[0 if gf > ga else (1 if gf == ga else 2)] += 1
				t[3] += gf
				t[4] += ga
				t[5] += 3 if gf > ga else (1 if gf == ga else 0)
	return out


## The manager of the month: the club with the most points per match in the month (at least 2
## matches; goal difference, then goals), {club, w, d, l, pts} or {}.
static func manager_of_month(c: C26Career, di: int, month: int) -> Dictionary:
	var best := {}
	var res := month_results(c, di, month)
	for id in res:
		var t: Array = res[id]
		var n: int = t[0] + t[1] + t[2]
		if n < 2:
			continue
		var score: float = float(t[5]) / n * 1000.0 + (t[3] - t[4]) * 10.0 + t[3]
		if best.is_empty() or score > float(best.score):
			best = {"club": id, "w": t[0], "d": t[1], "l": t[2], "pts": t[5], "score": score}
	return best


## The months so far (each with a played league match in the top division).
static func months_played(c: C26Career) -> Array:
	var out := []
	for rd in c.season.s.divisions[0].rounds:
		if rd.matches.any(func(x): return bool(x.get("played", false))):
			var mo := month_of(c, int(rd.day))
			if not mo in out:
				out.append(mo)
	return out


## Every match the club played this season in any competition: [w, d, l, gf, ga].
static func club_record(c: C26Career, id: String) -> Array:
	var t := [0, 0, 0, 0, 0]
	var legs := []
	for d in c.season.s.divisions:
		for rd in d.rounds:
			legs.append_array(rd.matches)
	for cid in c.season.s.cups:
		for rd in c.season.s.cups[cid].rounds:
			for tie in rd.ties:
				legs.append_array(tie.get("legs", []))
	for po in c.season.s.playoffs.values():
		for st in po.get("stages", []):
			for tie in st.ties:
				legs.append_array(tie.get("legs", []))
	for x in legs:
		if not bool(x.get("played", false)) or (x.home != id and x.away != id):
			continue
		var gf := int(x.hg) if x.home == id else int(x.ag)
		var ga := int(x.ag) if x.home == id else int(x.hg)
		t[0 if gf > ga else (1 if gf == ga else 2)] += 1
		t[3] += gf
		t[4] += ga
	return t


## The season's end, before the next season starts (C26Career.next_season): the awards into the
## history entry, the players' seasons, the records.
static func season_end(c: C26Career, entry: Dictionary) -> void:
	var s: Dictionary = c.season.s
	var awards := {}
	for di in s.divisions.size():
		var d: Dictionary = s.divisions[di]
		var name := String(d.name)
		var a := {"months": []}
		var need := maxi(roundi(d.rounds.size() * MIN_SHARE), 1)
		var best := form(c, name, 1, need)
		if not best.is_empty():
			a.player = best[0]
		var order := c.season.table(di)
		if not order.is_empty():
			a.manager = order[0].team   # the champions' manager
		for mo in months_played(c):
			a.months.append({"month": mo, "player": player_of_month(c, name, mo), "manager": manager_of_month(c, di, mo)})
		awards[name] = a
	entry.awards = awards
	if c.club != "":
		var rec := club_record(c, c.club)
		entry.club_wdl = rec
		entry.club_name = c.name_of(c.club)
	# The players' seasons.
	var table: Dictionary = s.get("pstats", {})
	for key in table:
		var e: Dictionary = table[key]
		var who := String(key).get_slice("|", 1)
		var list: Array = c.player_history.get_or_add(who, [])
		list.append([String(s.label), String(key).get_slice("|", 0), int(e.a), int(e.g), roundi(float(e.r) / maxf(float(e.a), 1.0))])
	records_into(c, c.records)


## The records over the career: the biggest league win, the most league points, the most goals
## in a season by one player (any competitions), the best season's average (player of the
## season figures). Each {text, value, season}.
static func records_into(c: C26Career, rec: Dictionary) -> void:
	var s: Dictionary = c.season.s
	for di in s.divisions.size():
		for rd in s.divisions[di].rounds:
			for x in rd.matches:
				if not bool(x.get("played", false)):
					continue
				var margin := absi(int(x.hg) - int(x.ag))
				var goals := int(x.hg) + int(x.ag)
				if margin > int(rec.get("win", {}).get("value", -1)) or (margin == int(rec.get("win", {}).get("value", -1)) and goals > int(rec.win.get("goals", 0))):
					rec.win = {"value": margin, "goals": goals, "season": String(s.label),
						"text": "%s %d-%d %s" % [c.name_of(x.home), int(x.hg), int(x.ag), c.name_of(x.away)]}
		var tb := c.season.table(di)
		if not tb.is_empty() and int(tb[0].p) > 0 and int(tb[0].pts) > int(rec.get("points", {}).get("value", -1)) and di == 0:
			rec.points = {"value": int(tb[0].pts), "season": String(s.label), "text": "%s, %d POINTS (%s)" % [c.name_of(tb[0].team), int(tb[0].pts), String(s.divisions[di].name).to_upper()]}
	var table: Dictionary = s.get("pstats", {})
	for key in table:
		var e: Dictionary = table[key]
		if int(e.g) > 0 and int(e.g) > int(rec.get("goals", {}).get("value", -1)):
			rec.goals = {"value": int(e.g), "season": String(s.label),
				"text": "%s (%s), %d GOALS" % [String(key).get_slice("|", 1), c.name_of(String(key).get_slice("|", 0)), int(e.g)]}
	var best := form(c, String(s.divisions[0].name), 1, maxi(roundi(s.divisions[0].rounds.size() * MIN_SHARE), 1))
	if not best.is_empty() and int(best[0].avg) > int(rec.get("avg", {}).get("value", -1)):
		rec.avg = {"value": int(best[0].avg), "season": String(s.label),
			"text": "%s (%s), AVERAGE %s" % [best[0].name, c.name_of(best[0].club), avg_text(int(best[0].avg))]}


## The manager's career: rows for the stats page.
static func manager_rows(c: C26Career) -> Array:
	var rows := []
	var tot := [0, 0, 0, 0, 0]
	var seasons := []
	for h in c.history:
		var w: Array = h.get("club_wdl", [])
		if w.size() == 5:
			for k in 5:
				tot[k] += int(w[k])
			seasons.append([String(h.season), String(h.get("club_name", c.name_of(c.club))), w, h.get("club", {})])
	if c.club != "":
		var now := club_record(c, c.club)
		for k in 5:
			tot[k] += now[k]
		seasons.append([String(c.season.s.label) + " (NOW)", c.name_of(c.club), now, {}])
	var played: int = tot[0] + tot[1] + tot[2]
	rows.append({"text": "ALL MATCHES", "heading": true})
	rows.append({"text": "PLAYED %d  ·  WON %d  ·  DRAWN %d  ·  LOST %d  ·  WIN %d%%" % [played, tot[0], tot[1], tot[2], roundi(100.0 * tot[0] / maxf(played, 1))]})
	rows.append({"text": "GOALS FOR %d  ·  AGAINST %d" % [tot[3], tot[4]]})
	var bought := c.transfers.filter(func(t): return C26Jobs.was_mine(c, t.to, t.season, int(t.day)) and not t.has("loan"))
	var sold := c.transfers.filter(func(t): return C26Jobs.was_mine(c, t.from, t.season, int(t.day)) and not t.has("loan"))
	var loans := c.transfers.filter(func(t): return t.has("loan") and (C26Jobs.was_mine(c, t.to, t.season, int(t.day)) or C26Jobs.was_mine(c, t.from, t.season, int(t.day))))
	var spent := 0
	var got := 0
	for t in bought:
		spent += int(t.fee)
	for t in sold:
		got += int(t.fee)
	rows.append({"text": "PLAYERS BOUGHT %d (%s)  ·  SOLD %d (%s)  ·  LOANS %d" % [bought.size(), C26Market.money(spent), sold.size(), C26Market.money(got), loans.size()]})
	rows.append({"text": "CLUBS MANAGED", "heading": true})
	var clubs := []
	for sp in c.jobs.get("spells", []):   # the ones left before a season ended too
		if not c.name_of(String(sp.club)) in clubs:
			clubs.append(c.name_of(String(sp.club)))
	for e in seasons:
		if not e[1] in clubs:
			clubs.append(e[1])
	rows.append({"text": ", ".join(clubs) if not clubs.is_empty() else "-"})
	rows.append({"text": "SEASONS", "heading": true})
	for e in seasons:
		var w: Array = e[2]
		var n: int = w[0] + w[1] + w[2]
		var where := ""
		if not (e[3] as Dictionary).is_empty():
			where = "  ·  %s %s%s" % [String(e[3].division).to_upper(), C26View.ordinal(int(e[3].position)), (", " + String(e[3].outcome).to_upper()) if String(e[3].get("outcome", "")) != "" else ""]
		rows.append({"text": "%s  %s  W%d D%d L%d  %d%%%s" % [e[0], e[1], w[0], w[1], w[2], roundi(100.0 * w[0] / maxf(n, 1)), where], "mine": true})
	rows.append({"text": "AWARDS", "heading": true})
	var won := []
	for h in c.history:
		var my := String(h.get("club_id", c.club))
		for cid in h.get("cups", {}):
			if String(h.cups[cid]) == my:
				won.append("%s %s" % [h.season, C26View._short_cup(String(c.season.s.cups.get(cid, {}).get("name", cid)))])
		for dv in h.get("divisions", []):
			if String(dv.champions) == my:
				won.append("%s %s CHAMPIONS" % [h.season, String(dv.name).to_upper()])
		for dname in h.get("awards", {}):
			var a: Dictionary = h.awards[dname]
			if String(a.get("manager", "")) == my:
				won.append("%s %s MANAGER OF THE SEASON" % [h.season, String(dname).to_upper()])
			for mo in a.get("months", []):
				if String(mo.get("manager", {}).get("club", "")) == my:
					won.append("%s %s MANAGER OF THE MONTH" % [h.season, MONTHS[int(mo.month)]])
	var di := c.division_index()
	if di >= 0:
		for mo in months_played(c):
			if String(manager_of_month(c, di, mo).get("club", "")) == c.club:
				won.append("%s %s MANAGER OF THE MONTH" % [c.season.s.label, MONTHS[mo]])
	if won.is_empty():
		rows.append({"text": "NONE YET"})
	for w in won:
		rows.append({"text": w, "mine": true})
	return rows


## A player's career: this season so far, then each finished season, and his moves.
static func player_rows(c: C26Career, club: String, name: String) -> Array:
	var rows := []
	rows.append({"text": "CAREER", "heading": true})
	var e: Dictionary = c.season.s.get("pstats", {}).get("%s|%s" % [club, name], {})
	if not e.is_empty():
		rows.append({"text": "%s  %s  %d MATCHES, %d GOALS, AVERAGE %s%s" % [c.season.s.label, c.name_of(club), int(e.a), int(e.g),
			avg_text(roundi(float(e.r) / maxf(float(e.a), 1.0))), (", MOTM %d" % int(e.mo)) if int(e.mo) > 0 else ""]})
	var past: Array = c.player_history.get(name, [])
	for i in range(past.size() - 1, -1, -1):
		var h: Array = past[i]
		rows.append({"text": "%s  %s  %d MATCHES, %d GOALS, AVERAGE %s" % [h[0], c.name_of(String(h[1])), int(h[2]), int(h[3]), avg_text(int(h[4]))]})
	var moves := c.transfers.filter(func(t): return String(t.player) == name)
	if not moves.is_empty():
		rows.append({"text": "TRANSFERS", "heading": true})
		for t in moves:
			rows.append({"text": "%s %s  %s TO %s  %s%s" % [t.season, C26Calendar.season_text(String(t.season), int(t.day)), c.name_of(t.from) if String(t.from) != "" else "NO CLUB", c.name_of(t.to),
				("ON LOAN %s, " % String(t.loan)) if t.has("loan") else "", "FREE" if t.get("free", false) else C26Market.money(int(t.fee))]})
	if e.is_empty() and past.is_empty():
		rows.append({"text": "NO MATCHES YET"})
	return rows


## The records page: the career's (kept at each season's end), then this season's so far.
static func records_rows(c: C26Career) -> Array:
	var rows := []
	var names := {"win": "BIGGEST LEAGUE WIN", "points": "MOST POINTS (TOP DIVISION)", "goals": "MOST GOALS IN A SEASON", "avg": "BEST SEASON'S AVERAGE RATING"}
	var now := {}
	records_into(c, now)
	for part in [["CAREER RECORDS", c.records], ["THIS SEASON SO FAR", now]]:
		rows.append({"text": part[0], "heading": true})
		var rec: Dictionary = part[1]
		if rec.is_empty():
			rows.append({"text": "KEPT FROM THE END OF EACH SEASON" if part[1] == c.records else "NO MATCHES YET"})
		for k in names:
			if rec.has(k):
				rows.append({"text": "%s: %s  (%s)" % [names[k], String(rec[k].text), String(rec[k].season)]})
	return rows


## Each finished season's awards: champions, player and manager of the season, each division.
static func season_award_rows(c: C26Career) -> Array:
	var rows := []
	for i in range(c.history.size() - 1, -1, -1):
		var h: Dictionary = c.history[i]
		rows.append({"text": String(h.season), "heading": true})
		for dname in h.get("awards", {}):
			var a: Dictionary = h.awards[dname]
			var p: Dictionary = a.get("player", {})
			rows.append({"text": "%s  ·  PLAYER: %s  ·  MANAGER: %s" % [String(dname).to_upper(),
				("%s (%s) %s" % [p.name, c.name_of(p.club), avg_text(int(p.avg))]) if not p.is_empty() else "-",
				manager_name(c, String(a.get("manager", "")))], "mine": String(a.get("manager", "")) == c.club or String(p.get("club", "")) == c.club})
	if rows.is_empty():
		rows.append({"text": "THE AWARDS COME AT THE END OF EACH SEASON"})
	return rows


static func manager_name(c: C26Career, club: String) -> String:
	if club == "":
		return "-"
	var n := c.name_of(club)
	return "YOU (%s)" % n if club == c.club else "THE %s MANAGER" % n


## This season's monthly awards in a division (index di).
static func month_rows(c: C26Career, di: int) -> Array:
	var rows := []
	var name := String(c.season.s.divisions[di].name)
	var months := months_played(c)
	months.reverse()
	for mo in months:
		rows.append({"text": MONTHS[mo], "heading": true})
		var p := player_of_month(c, name, mo)
		rows.append({"text": "PLAYER OF THE MONTH: " + ("%s (%s), AVERAGE %s, %d MATCHES, %d GOAL%s" % [p.name, c.name_of(p.club), avg_text(int(p.avg)),
			int(p.apps), int(p.goals), "" if int(p.goals) == 1 else "S"] if not p.is_empty() else "-"), "mine": String(p.get("club", "")) == c.club})
		var m := manager_of_month(c, di, mo)
		rows.append({"text": "MANAGER OF THE MONTH: " + ("%s, W%d D%d L%d" % [manager_name(c, String(m.club)), int(m.w), int(m.d), int(m.l)] if not m.is_empty() else "-"),
			"mine": String(m.get("club", "")) == c.club})
	if rows.is_empty():
		rows.append({"text": "NO LEAGUE MATCHES PLAYED YET"})
	return rows
