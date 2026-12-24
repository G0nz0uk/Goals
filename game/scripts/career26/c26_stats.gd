class_name C26Stats
extends RefCounted
## v2 (owner, 13 Dec): the career's fun stats. "Top highest average player ratings each game so
## you can see who is in form", "manager and player of the month and season and also records",
## "a stats page for the manager: clubs managed, wins, losses, draws, win %, players bought,
## sold, awards", and "on each player ... his history of clubs he has been sold to and his
## stats during his time and how much he got sold for".
##
## Each result gives everyone who played a match rating (MatchRating: v2's own, nothing like it in the
## original) kept in the season, season.s.pstats:
##   "club|name" -> {a: appearances, g: goals, s: assists, t: tackles won, k: passes completed, c: clean sheets, r: rating
##                   total in tenths, mo: men of the match, q: position, l: the last RECENT ratings,
##                   d: the club's division (or "" outside the divisions), m: {month: [a, r, g]}}
## A season's end (season_end) keeps the awards in the history entry, each player's season in
## C26Career.player_history (name -> [[season, club, apps, goals, average x10]]) and updates
## C26Career.records. The months: the league's days split into August to May (month_of).

const MONTHS := ["AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER", "JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY"]
const MIN_SHARE := 0.4     # a player of the season played at least 40% of the league's rounds
const MONTH_APPS := 2      # and a player of the month at least 2 matches in it
const FORM_APPS := 3       # the form table: at least 3 matches
const RECENT := 5          # "in form": the average of his last 5 matches


static func month_of(c: C26Career, day: int) -> int:
	return clampi(posmod(int(C26Calendar.of(c.season.s, day).month) - 8, 12), 0, MONTHS.size() - 1)   # by the date (18 Dec)


## One result (C26Career._on_result): everyone who played in a match you played (m.ratings, the match's own), the two elevens of
## a quick one (MatchRating.quick_match). Returns the man of the match, [side, name] or [].
static func record(c: C26Career, m: Dictionary, elevens: Array, events: Array, cards: Array, motm: Array, hg: int, ag: int) -> Array:
	var s: Dictionary = c.season.s
	var r := RandomNumberGenerator.new()
	r.seed = hash(["ratings", str(c.rng.seed), String(s.label), m.ref, hg, ag])
	var month := str(month_of(c, int(s.day)))
	var table: Dictionary = s.get_or_add("pstats", {})
	var list := []
	if m.has("ratings"):
		for x in m.ratings:
			var p := _named(c, String(m.home if int(x[0]) == 0 else m.away), String(x[1]))
			if not p.is_empty():
				list.append({"side": int(x[0]), "p": p, "rating": int(x[2]), "goals": int(x[3]), "assists": int(x[4]), "passes": int(x[5]), "won": int(x[6]), "own": int(x[8]) if x.size() > 8 else 0})
	else:
		var made := MatchRating.assists(elevens, events, r)
		for x in MatchRating.quick_match(elevens, hg, ag, events, made, cards, r):
			for p in elevens[int(x.side)]:
				if String(p.name) == String(x.name):
					list.append({"side": int(x.side), "p": p, "rating": roundi(float(x.rating) * 10.0), "goals": int(x.goals), "assists": int(x.assists), "passes": int(x.passes), "won": int(x.won)})
					break
			if motm.is_empty() and bool(x.motm):
				motm = [int(x.side), String(x.name)]
	var divs := ["", ""]
	for d in s.divisions:
		for side in 2:
			if d.teams.has(m.home if side == 0 else m.away):
				divs[side] = String(d.name)
	for x in list:
		var side: int = x.side
		var p: Dictionary = x.p
		var id: String = m.home if side == 0 else m.away
		var e: Dictionary = table.get_or_add("%s|%s" % [id, String(p.name)], {"a": 0, "g": 0, "r": 0, "mo": 0, "d": divs[side], "m": {}})
		var rt := clampi(int(x.rating) + C26Moves.mood(c, id, p), 30, 100)
		var against := ag if side == 0 else hg
		for k in [["a", 1], ["g", x.goals], ["r", rt], ["s", x.assists], ["o", int(x.get("own", 0))], ["t", x.won], ["k", x.passes], ["c", int(against == 0)],
				["mo", int(motm.size() == 2 and int(motm[0]) == side and String(motm[1]).to_upper() == String(p.name).to_upper())]]:
			e[k[0]] = int(e.get(k[0], 0)) + int(k[1])
		e.d = divs[side]
		e.q = int(p.position)
		var last: Array = e.get_or_add("l", [])
		last.append(rt)
		if last.size() > RECENT:
			last.pop_front()
		if m.kind == "league":
			var mm: Array = e.m.get_or_add(month, [0, 0, 0])
			mm[0] = int(mm[0]) + 1
			mm[1] = int(mm[1]) + rt
			mm[2] = int(mm[2]) + int(x.goals)
	m.erase("ratings")   # counted: the save needn't keep it
	return motm


## A club's player by the match's name for him (capitals), {} if he isn't there.
static func _named(c: C26Career, id: String, name: String) -> Dictionary:
	for p in C26Market.squad(c, id).get("players", []):
		if String(p.name).to_upper() == name.to_upper():
			return p
	return {}


## A season's figures for the lists: {club, name, pos (-1 unknown: before 1.3.14), apps, goals, assists, won, passes, clean, motm, avg, recent}.
static func _item(key: String, e: Dictionary) -> Dictionary:
	var last: Array = e.get("l", [])
	var recent := 0
	for x in last:
		recent += int(x)
	return {"club": key.get_slice("|", 0), "name": key.get_slice("|", 1), "pos": int(e.get("q", -1)), "apps": int(e.a), "goals": int(e.g), "assists": int(e.get("s", 0)), "own": int(e.get("o", 0)),
		"won": int(e.get("t", 0)), "passes": int(e.get("k", 0)), "clean": int(e.get("c", 0)), "motm": int(e.get("mo", 0)),
		"avg": roundi(float(e.r) / maxf(float(e.a), 1.0)), "recent": roundi(float(recent) / last.size()) if not last.is_empty() else 0}


## The leagues abroad (owner, 23 Dec: "I could not see the top scores or in form players for that league"): their matches are only a score
## (C26Season.play_abroad), so who scored and how they played is worked out here, as for any quick result, a round at a time, and kept
## in the league: lg.stats, as pstats above without the months, and lg.counted, the rounds done. A save from before catches up.
static func abroad(c: C26Career, only := -1, most := 2) -> void:
	var all: Array = c.season.s.get("abroad", [])
	for i in all.size():
		if only >= 0 and i != only:
			continue
		var lg: Dictionary = all[i]
		var table: Dictionary = lg.get_or_add("stats", {})
		var n := 0
		while n < most and int(lg.get("counted", 0)) < lg.rounds.size():
			var ms: Array = lg.rounds[int(lg.get("counted", 0))].matches
			if not ms.all(func(m): return bool(m.played)):
				break
			for m in ms:
				_abroad_match(c, String(lg.name), table, m)
			lg.counted = int(lg.get("counted", 0)) + 1
			n += 1


static func _abroad_match(c: C26Career, div: String, table: Dictionary, m: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["abroad stats", str(c.rng.seed), String(c.season.s.label), m.home, m.away])
	var elevens := [c._eleven(m.home), c._eleven(m.away)]
	if elevens[0].is_empty() or elevens[1].is_empty():
		return
	var events := []
	for side in 2:
		for g in int(m.hg if side == 0 else m.ag):
			var n := C26Career._pick_scorer(elevens[side], r)
			if n != "":
				var t: Vector2i = MatchDetails.goal_time(r, false, 0, true)
				events.append([side, n, t.x, t.y, false])
	for x in MatchRating.quick_match(elevens, int(m.hg), int(m.ag), events, MatchRating.assists(elevens, events, r), [], r):
		var side := int(x.side)
		var e: Dictionary = table.get_or_add("%s|%s" % [m.home if side == 0 else m.away, String(x.name)], {"a": 0, "g": 0, "r": 0, "mo": 0, "d": div})
		var rt := clampi(roundi(float(x.rating) * 10.0), 30, 100)
		for k in [["a", 1], ["g", x.goals], ["r", rt], ["s", x.assists], ["t", x.won], ["k", x.passes], ["c", int(int(m.ag if side == 0 else m.hg) == 0)], ["mo", int(bool(x.motm))]]:
			e[k[0]] = int(e.get(k[0], 0)) + int(k[1])
		for p in elevens[side]:
			if String(p.name) == String(x.name):
				e.q = int(p.position)
		var last: Array = e.get_or_add("l", [])
		last.append(rt)
		if last.size() > RECENT:
			last.pop_front()


## A league abroad's scorers, as C26Career.top_scorers.
static func abroad_scorers(c: C26Career, i: int, n := 30) -> Array:
	var out := []
	for key in c.season.s.abroad[i].get("stats", {}):
		var e: Dictionary = c.season.s.abroad[i].stats[key]
		if int(e.g) > 0:
			out.append({"club": String(key).get_slice("|", 0), "name": String(key).get_slice("|", 1), "goals": int(e.g)})
	out.sort_custom(func(a, b): return a.goals > b.goals or (a.goals == b.goals and a.name < b.name))
	return out.slice(0, n)


## Everyone who has played for a club this season, the best average first.
static func club_players(c: C26Career, id: String) -> Array:
	var out := []
	var table: Dictionary = c.season.s.get("pstats", {})
	for key in table:
		if String(key).begins_with(id + "|") and int(table[key].a) > 0:
			out.append(_item(String(key), table[key]))
	for lg in c.season.s.get("abroad", []):   # his own league's, with any European matches of his that are in the career
		if not lg.teams.has(id):
			continue
		for key in lg.get("stats", {}):
			if not String(key).begins_with(id + "|"):
				continue
			var e: Dictionary = lg.stats[key].duplicate(true)
			var more: Dictionary = table.get(key, {})
			for k in ["a", "g", "r", "s", "t", "k", "c", "mo", "o"]:
				e[k] = int(e.get(k, 0)) + int(more.get(k, 0))
			out = out.filter(func(x): return x.name != String(key).get_slice("|", 1))
			out.append(_item(String(key), e))
	out.sort_custom(func(a, b): return a.avg > b.avg or (a.avg == b.avg and (a.apps > b.apps or (a.apps == b.apps and a.name < b.name))))
	return out


## The form table: [{club, name, apps, goals, avg (tenths, the season), recent (tenths, the last
## RECENT matches), motm}], the best season's average first (by_recent: the best recent); div ""
## for every club; pos: G D M F as 0 to 3, -1 everyone.
static func form(c: C26Career, div: String, n := 30, min_apps := FORM_APPS, by_recent := false, pos := -1, league := -1) -> Array:
	var out := []
	var table: Dictionary = c.season.s.get("pstats", {}) if league < 0 else c.season.s.abroad[league].get("stats", {})   # league: one abroad
	for key in table:
		var e: Dictionary = table[key]
		if (div != "" and String(e.d) != div) or int(e.a) < min_apps:
			continue
		if pos >= 0 and int(e.get("q", -1)) != pos:
			continue
		var item := _item(String(key), e)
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


## The months whose awards are out: those over, the last one once its league matches are all played.
static func months_awarded(c: C26Career) -> Array:
	var out := months_played(c)
	if not out.is_empty() and c.season.s.divisions[0].rounds.any(func(rd): return month_of(c, int(rd.day)) == int(out[-1]) and rd.matches.any(func(x): return not bool(x.get("played", false)))):
		out.pop_back()
	return out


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


## The manager of the season (21 Dec: until then always the champions'): how much higher than its strength says a club came, with
## something for the title and the places behind it. {manager, place, expected} or {}. v2's figures.
const PLACE_BONUS := [6.0, 3.5, 2.5, 1.0]
static func manager_of_season(c: C26Career, di: int) -> Dictionary:
	var tb := c.season.table(di)
	if tb.is_empty():
		return {}
	var by := tb.map(func(x): return String(x.team))
	by.sort_custom(func(a, b): return float(c.strength.get(a, 0.0)) > float(c.strength.get(b, 0.0)))
	var best := {}
	for i in ceili(tb.size() * 0.25):   # a season to remember, not only a better one than feared: the top of the table
		var expected: int = by.find(String(tb[i].team))
		var score := float(expected - i) * 20.0 / tb.size() + (float(PLACE_BONUS[i]) if i < PLACE_BONUS.size() else 0.0)
		if best.is_empty() or score > float(best.score):
			best = {"score": score, "manager": tb[i].team, "place": i + 1, "expected": expected + 1}
	best.erase("score")
	return best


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
		a.merge(manager_of_season(c, di))
		for mo in months_played(c):
			a.months.append({"month": mo, "player": player_of_month(c, name, mo), "manager": manager_of_month(c, di, mo)})
		awards[name] = a
	entry.awards = awards
	if c.club != "":
		var rec := club_record(c, c.club)
		entry.club_wdl = rec
		entry.club_name = c.name_of(c.club)
		var lg := C26ClubStats.league(c, c.club)
		if not lg.is_empty():   # its place after each round, for the graph (C26ClubStats)
			entry.club_line = {"line": C26ClubStats.positions(c, c.club), "size": lg.teams.size(), "matches": lg.rounds.size(), "up": lg.up, "playoff": lg.playoff, "down": lg.down}
	# The players' seasons.
	var table: Dictionary = s.get("pstats", {})
	for key in table:
		var e: Dictionary = table[key]
		var who := String(key).get_slice("|", 1)
		var list: Array = c.player_history.get_or_add(who, [])
		list.append([String(s.label), String(key).get_slice("|", 0), int(e.a), int(e.g), roundi(float(e.r) / maxf(float(e.a), 1.0)),
			int(e.get("s", 0)), int(e.get("t", 0)), int(e.get("c", 0)), int(e.get("mo", 0)), int(e.get("o", 0))])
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
		if (e[3] as Dictionary).has("position"):   # not in a season out of the leagues (Non-league off; 21 Dec)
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
		for mo in months_awarded(c):
			if String(manager_of_month(c, di, mo).get("club", "")) == c.club:
				won.append("%s %s MANAGER OF THE MONTH" % [c.season.s.label, MONTHS[mo]])
	if won.is_empty():
		rows.append({"text": "NONE YET"})
	for w in won:
		rows.append({"text": w, "mine": true})
	return rows


## A player's seasons, the latest first: [{season, club, apps, goals, assists, won, clean, motm, avg}] (assists, tackles, clean sheets and man
## of the match -1 where a season was played before they were kept).
static func seasons(c: C26Career, club: String, name: String) -> Array:
	var out := []
	# This season at his club and any he has moved from; not another man of the same name elsewhere.
	var his := [club]
	for t in c.transfers:
		if String(t.player) == name and String(t.season) == String(c.season.s.label):
			his.append(String(t.from))
			his.append(String(t.to))
	var table: Dictionary = c.season.s.get("pstats", {})
	for key in table:
		if String(key).get_slice("|", 1) == name and int(table[key].a) > 0 and String(key).get_slice("|", 0) in his:
			var x := _item(String(key), table[key])
			x.season = String(c.season.s.label)
			out.append(x)
	var past: Array = c.player_history.get(name, [])
	for i in range(past.size() - 1, -1, -1):
		var h: Array = past[i]
		var more := func(k): return int(h[k]) if h.size() > k else -1
		out.append({"season": String(h[0]), "club": String(h[1]), "apps": int(h[2]), "goals": int(h[3]), "avg": int(h[4]),
			"assists": more.call(5), "won": more.call(6), "clean": more.call(7), "motm": more.call(8), "own": more.call(9)})
	return out


## What he has won: "2026/27 PREMIER LEAGUE PLAYER OF THE SEASON" ...
static func honours(c: C26Career, name: String) -> Array:
	var out := []
	for y in C26Ballon.won_by(c, name):
		out.append("%d BALLON D'OR" % y)
	for h in c.history:
		for dname in h.get("awards", {}):
			var a: Dictionary = h.awards[dname]
			if String(a.get("player", {}).get("name", "")) == name:
				out.append("%s %s PLAYER OF THE SEASON" % [h.season, String(dname).to_upper()])
			for mo in a.get("months", []):
				if String(mo.get("player", {}).get("name", "")) == name:
					out.append("%s %s PLAYER OF THE MONTH, %s" % [h.season, String(dname).to_upper(), MONTHS[int(mo.month)]])
	var months := months_awarded(c)
	for d in c.season.s.divisions:
		if not c.season.s.get("pstats", {}).keys().any(func(k): return String(k).get_slice("|", 1) == name and String(c.season.s.pstats[k].d) == String(d.name)):
			continue
		for mo in months:
			if String(player_of_month(c, String(d.name), mo).get("name", "")) == name:
				out.append("%s %s PLAYER OF THE MONTH, %s" % [c.season.s.label, String(d.name).to_upper(), MONTHS[mo]])
	return out


static func season_text(c: C26Career, x: Dictionary) -> String:
	return "%s  %s  %d MATCH%s, %d GOAL%s%s, AVERAGE %s%s" % [x.season, c.name_of(String(x.club)), int(x.apps), "" if int(x.apps) == 1 else "ES", int(x.goals), "" if int(x.goals) == 1 else "S",
		(", %d ASSIST%s" % [int(x.assists), "" if int(x.assists) == 1 else "S"]) if int(x.assists) >= 0 else "", avg_text(int(x.avg)), ((", %d OWN GOAL%s" % [int(x.own), "" if int(x.own) == 1 else "S"]) if int(x.get("own", 0)) > 0 else "") + ((", MOTM %d" % int(x.motm)) if int(x.motm) > 0 else "")]


## A player's career: this season so far, then each finished season, his awards and his moves.
static func player_rows(c: C26Career, club: String, name: String) -> Array:
	var rows := []
	rows.append({"text": "CAREER", "heading": true})
	var all := seasons(c, club, name)
	for x in all:
		rows.append({"text": season_text(c, x)})
	if all.is_empty():
		rows.append({"text": "NO MATCHES YET"})
	rows.append_array(player_extras(c, name))
	return rows


## His awards and his moves.
static func player_extras(c: C26Career, name: String) -> Array:
	var rows := []
	var won := honours(c, name)
	if not won.is_empty():
		rows.append({"text": "AWARDS", "heading": true})
		for t in won:
			rows.append({"text": t, "mine": true})
	var moves := c.transfers.filter(func(t): return String(t.player) == name)
	if not moves.is_empty():
		rows.append({"text": "TRANSFERS", "heading": true})
		for t in moves:
			rows.append({"text": "%s %s  %s TO %s  %s%s" % [t.season, C26Calendar.season_text(String(t.season), int(t.day)), c.name_of(t.from) if String(t.from) != "" else "NO CLUB", c.name_of(t.to),
				("ON LOAN %s, " % String(t.loan)) if t.has("loan") else "", "FREE" if t.get("free", false) else C26Market.money(int(t.fee))]})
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
		for b in C26Ballon.shown(c).filter(func(b): return String(b.season) == String(h.season)):
			rows.append({"text": "BALLON D'OR %d: %s (%s)" % [int(b.year), b.list[0].name, c.name_of(String(b.list[0].club))], "mine": String(b.list[0].club) == c.club})
		var names: Array = h.get("awards", {}).keys()   # the top division first (a save's come back in ABC order)
		var tops: Array = c.season.s.divisions.map(func(d): return String(d.name))
		names.sort_custom(func(x, y): return posmod(tops.find(x), 100) < posmod(tops.find(y), 100))
		for dname in names:
			var a: Dictionary = h.awards[dname]
			var p: Dictionary = a.get("player", {})
			rows.append({"text": "%s  ·  PLAYER: %s  ·  MANAGER: %s" % [String(dname).to_upper(),
				("%s (%s) %s" % [p.name, c.name_of(p.club), avg_text(int(p.avg))]) if not p.is_empty() else "-",
				manager_name(c, String(a.get("manager", ""))) + ((", %s (EXPECTED %s)" % [C26View.ordinal(int(a.place)), C26View.ordinal(int(a.expected))]) if a.has("place") else "")], "mine": String(a.get("manager", "")) == c.club or String(p.get("club", "")) == c.club})
	if rows.is_empty():
		rows.append({"text": "THE AWARDS COME AT THE END OF EACH SEASON"})
	return rows


static func manager_name(c: C26Career, club: String) -> String:
	if club == "":
		return "-"
	var n := c.name_of(club)
	return "YOU (%s)" % n if club == c.club else "THE %s MANAGER" % n


## The monthly awards in a division (index di): this season's, the month being played marked, then the seasons before.
static func month_rows(c: C26Career, di: int) -> Array:
	var rows := []
	var name := String(c.season.s.divisions[di].name)
	var months := months_played(c)
	var out := months_awarded(c)
	months.reverse()
	for mo in months:
		rows.append({"text": MONTHS[mo] + ("" if mo in out else " SO FAR"), "heading": true})
		_month(c, rows, player_of_month(c, name, mo), manager_of_month(c, di, mo), "" if mo in out else "LEADING: ")
	for i in range(c.history.size() - 1, -1, -1):
		var past: Array = c.history[i].get("awards", {}).get(name, {}).get("months", []).duplicate()
		past.reverse()
		for x in past:
			rows.append({"text": "%s, %s" % [MONTHS[int(x.month)], String(c.history[i].season)], "heading": true})
			_month(c, rows, x.get("player", {}), x.get("manager", {}))
	if rows.is_empty():
		rows.append({"text": "NO LEAGUE MATCHES PLAYED YET"})
	return rows


static func _month(c: C26Career, rows: Array, p: Dictionary, m: Dictionary, lead := "") -> void:
	rows.append({"text": lead + "PLAYER OF THE MONTH: " + ("%s (%s), AVERAGE %s, %d MATCHES, %d GOAL%s" % [p.name, c.name_of(p.club), avg_text(int(p.avg)),
		int(p.apps), int(p.goals), "" if int(p.goals) == 1 else "S"] if not p.is_empty() else "-"), "mine": String(p.get("club", "")) == c.club})
	rows.append({"text": lead + "MANAGER OF THE MONTH: " + ("%s, W%d D%d L%d" % [manager_name(c, String(m.club)), int(m.w), int(m.d), int(m.l)] if not m.is_empty() else "-"),
		"mine": String(m.get("club", "")) == c.club})
