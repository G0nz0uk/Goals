class_name C26Season
extends RefCounted
## One season of the 2026/27 career (docs/CAREER_2026_PLAN.md, D). All its state is a plain
## dictionary (s), saved as it is. The calendar is a list of days: day 0 the English Super Cup,
## days 1-46 the league (a division with fewer rounds skips some days), cup rounds on the days in
## career26_rules.json calendar, then the play-offs, a stage a day. Each day: the player's club's
## match waits (pending()) to be played in the match; every other match gets a quick result.
##
## Cups: the rounds from the round named start_round (else the first) to the final; who enters
## each (tiers, "feeder", "premier_non_european", "european") from the rules. Round sizes are
## worked out back from the final (2, 4, 8 ...: each round's size is twice the winners the next
## needs less the clubs entering it); a first round with too many clubs adds a preliminary round
## for the lowest-placed, one with too few gives the strongest byes. Draws are open (random);
## the English League Cup's regional early rounds aren't done. Two-legged ties: aggregate, then as the
## round's settle rule. Penalties and extra time in quick results: extra time a third of a match,
## a shoot-out of five each then sudden death, each kick scored 3 in 4 (v2 choices).

const QUICK_HOME := 1.45     # quick result goal means (League.quick_result's)
const QUICK_AWAY := 1.15
const KICK := 0.75

var s := {}


## A new season. pack: C26Pack; rules: career26_rules.json (the career's copy); clubs: id ->
## {name, tier division name, strength, placeholder}; divisions: [{name, teams: [ids]}] best
## first, with the pack's rules; feeder: placeholder ids; european: ids in Europe; shield: [a, b].
## v2: called with (match, home goals, away goals) for every result (C26Career: scorers, injuries).
var on_result: Callable
## v2 (20 Dec): called with (cup id, the round's index, the tie) when a cup tie has its winner (C26Pyramid: cup money).
var on_tie: Callable

static func create(year: int, pack: Dictionary, rules: Dictionary, divisions: Array, feeder: Array, european: Array, shield: Array, rng: RandomNumberGenerator, minnows := []) -> C26Season:
	var season := C26Season.new()
	var s := season.s
	s.year = year
	s.label = "%d/%02d" % [year, (year + 1) % 100]
	s.day = 0
	s.divisions = []
	for d in divisions:
		var pr: Dictionary = {}
		for r in pack.divisions:
			if r.name == d.name:
				pr = r
		var tb: Dictionary = rules.tie_breaks.get(d.name, rules.tie_breaks.default)
		var dv := {"name": d.name, "tier": int(pr.get("tier", 0)), "teams": d.teams.duplicate(),
			"points": pr.get("points", [3, 1, 0]), "order": tb.order, "up": pr.get("up", []), "playoff": pr.get("playoff", []),
			"playoff_winners": int(pr.get("playoff_winners", 0)), "down": pr.get("down", []),
			"stages": rules.playoffs.get(d.name, {}).get("stages", []), "rounds": []}
		_whole(dv)
		var rounds := _round_robin(d.teams, rng)
		var days := int(rules.calendar.league_matchdays)
		for i in rounds.size():
			dv.rounds.append({"day": 1 + int(round(float(i) * (days - 1) / maxf(rounds.size() - 1, 1))), "matches": rounds[i]})
		s.divisions.append(dv)
	s.feeder = feeder.duplicate()
	s.lower = bool(rules.get("lower", false))
	s.minnows = minnows.duplicate()   # the English Cup's clubs from lower still (C26NonLeague)
	s.european = european.duplicate()
	s.playoffs = {}
	s.cups = {}
	var cal: Dictionary = rules.calendar.cup_rounds
	for id in rules.cups:   # England: FA, EFL; another country (C26World): CUP
		if id != "CS":
			s.cups[id] = season._make_cup(id, pack, rules, rng)
	if shield.size() == 2:
		s.cups["CS"] = {"name": rules.cups.CS.name, "rounds": [{"name": "Final", "day": int(cal.CS.Final),
			"legs": 1, "neutral": true, "settle": "penalties", "entrants": shield.duplicate(), "ties": [], "drawn": false}], "winner": ""}
	s.last_day = 1 + int(rules.calendar.league_matchdays)
	for c in s.cups.values():
		for r in c.rounds:
			s.last_day = maxi(s.last_day, int(r.day) + (3 if int(r.legs) == 2 else 0))
	s.playoff_day = int(rules.calendar.league_matchdays) + 1
	return season


static func from_dict(d: Dictionary) -> C26Season:
	var season := C26Season.new()
	season.s = d
	# A saved career's numbers come back as 1.0, which isn't `in` a list of whole ones: the tables lost their colours (20 Dec).
	for dv in d.get("divisions", []):
		_whole(dv)
	return season


static func _whole(dv: Dictionary) -> void:
	for key in ["up", "playoff", "down"]:
		if dv.has(key):
			dv[key] = dv[key].map(func(x): return int(x))


## Double round robin (circle method), each pair home and away, the second half the first
## turned round; the order of teams shuffled so each season differs.
static func _round_robin(teams: Array, rng: RandomNumberGenerator) -> Array:
	var ids := teams.duplicate()
	for i in range(ids.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = ids[i]
		ids[i] = ids[j]
		ids[j] = t
	if ids.size() % 2 == 1:
		ids.push_front("")   # the week off kept in the fixed place: the others take turns at home and away all season (20 Dec)
	var n := ids.size()
	var first := []
	for r in n - 1:
		var games := []
		for i in n / 2:
			var a: String = ids[i]
			var b: String = ids[n - 1 - i]
			if a == "" or b == "":
				continue
			# Home and away by turns (20 Dec: by the round as well, most clubs had ten or more home matches in a row).
			var first_home := (r if i == 0 else i) % 2 == 0
			games.append({"home": a if first_home else b, "away": b if first_home else a, "played": false, "hg": 0, "ag": 0})
		first.append(games)
		ids.insert(1, ids.pop_back())
	var out := first.duplicate(true)
	for games in first:
		out.append(games.map(func(g): return {"home": g.away, "away": g.home, "played": false, "hg": 0, "ag": 0}))
	return out


# ---- cups ----

func _make_cup(id: String, pack: Dictionary, rules: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var cr: Dictionary = rules.cups[id]
	var names := []
	for r in pack.get("cup_rounds", []):
		if r.get("cup_id", "") == id:
			names.append([int(r.round_order), r.round_name, int(r.get("legs", "1"))])
	names.sort_custom(func(a, b): return a[0] < b[0])
	var start: String = cr.get("start_round", "")
	if start != "":
		while not names.is_empty() and names[0][1] != start:
			names.pop_front()
	# "Preliminary" rounds "if required" are made below when the numbers need one.
	names = names.filter(func(n): return n[1] != "Preliminary")
	var cal: Dictionary = rules.calendar.cup_rounds.get(id, {})
	var rounds := []
	for n in names:
		var settle: String = cr.settle.get(n[1], cr.settle.default)
		rounds.append({"name": n[1], "day": int(cal.get(n[1], 0)), "legs": n[2], "neutral": n[1] == "Final" or (n[1] == "Semi-final" and n[2] == 1),
			"settle": settle, "entrants": _entrants(cr.get("entry", {}).get(n[1], []), cr), "ties": [], "drawn": false})
	if id == "CUP" and not rounds.is_empty():   # another country's small clubs, in the places that were byes
		rounds[0].entrants.append_array(s.get("minnows", []))
	if id == "CUP":   # clubs' second teams don't play in it; somebody has a bye instead
		var seconds: Array = pack.get("teams", []).filter(func(t): return C26Seconds.SIDES.has(String(t.name))).map(func(t): return t.id)
		for r in rounds:
			r.entrants = r.entrants.filter(func(t): return not t in seconds)
	# Sizes back from the final.
	var need := 2
	for i in range(rounds.size() - 1, -1, -1):
		rounds[i].size = need
		need = 2 * (need - rounds[i].entrants.size()) if i > 0 else need
	var first: Dictionary = rounds[0]
	var e: int = first.entrants.size()
	var want: int = first.size
	first.byes = []
	if e > want:
		# A preliminary round for the lowest-placed (the last entered are the lowest tiers).
		var k := e - want
		var low: Array = first.entrants.slice(e - 2 * k)
		first.entrants = first.entrants.slice(0, e - 2 * k)
		var called := String(cr.get("preliminary", "Preliminary"))
		rounds.insert(0, {"name": called, "day": int(cal.get(called, maxi(int(first.day) - 1, 1))), "legs": 1,
			"neutral": false, "settle": cr.settle.default, "entrants": low, "ties": [], "drawn": false, "size": 2 * k, "byes": []})
	elif e < want:
		# Byes for the strongest (the first entered).
		var b := want - e
		first.byes = first.entrants.slice(0, b)
		first.entrants = first.entrants.slice(b)
	return {"name": cr.name, "rounds": rounds, "winner": "", "small_hosts": bool(cr.get("small_hosts", false))}


## Entrants of a round: ids by tier (best division first, each in its list order), "feeder" (the
## first feeder_entrants placeholder clubs), "premier_non_european", "european".
func _entrants(spec: Array, cr: Dictionary) -> Array:
	var out := []
	for e in spec:
		if e is float or e is int:
			var at := out.size()
			for d in s.divisions:
				if int(d.tier) == int(e):
					out.append_array(d.teams)
			if int(e) > C26Pyramid.FIRST:   # North and South together, neither first (the last named may play a round more)
				var both := out.slice(at)
				both.sort_custom(func(a, b): return hash([a, s.year]) < hash([b, s.year]))
				out = out.slice(0, at) + both
		elif e == "feeder":
			out.append_array(s.feeder.slice(0, int(cr.get("feeder_entrants", 0))))
			out.append_array(s.get("minnows", []))
		elif e == "european":
			out.append_array(s.european)
		elif e == "premier_non_european":
			for d in s.divisions:
				if int(d.tier) == 1:
					out.append_array(d.teams.filter(func(t): return not t in s.european))
	return out


## The round's draw: the entrants, the byes held over and the last round's winners, paired at
## random; single ties at the first drawn's ground (neutral for finals).
func _draw(cup: Dictionary, ri: int, rng: RandomNumberGenerator) -> void:
	var r: Dictionary = cup.rounds[ri]
	var pool: Array = r.entrants.duplicate()
	if ri > 0:
		var prev: Dictionary = cup.rounds[ri - 1]
		pool.append_array(prev.get("byes", []))
		for t in prev.ties:
			pool.append(t.winner)
	if r.get("byes", []).size() > 0 and ri == 0:
		pass  # byes go straight to the next round
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = pool[i]
		pool[i] = pool[j]
		pool[j] = t
	r.ties = []
	var small: Array = s.get("minnows", []) if cup.get("small_hosts", false) and not bool(r.neutral) else []
	if s.get("lower", false) and cup.get("small_hosts", false) and not bool(r.neutral):   # C26Lower's clubs, as when they were only the cup's
		small = []
		for d in s.divisions:
			if int(d.tier) >= C26Lower.FROM:
				small.append_array(d.teams)
	for i in range(0, pool.size() - 1, 2):
		if pool[i + 1] in small and not pool[i] in small:   # the small club at home
			var away = pool[i]
			pool[i] = pool[i + 1]
			pool[i + 1] = away
		r.ties.append(_tie(pool[i], pool[i + 1], int(r.legs), r.day, bool(r.neutral), r.settle))
	r.drawn = true


static func _tie(a: String, b: String, legs: int, day: int, neutral: bool, settle: String) -> Dictionary:
	var t := {"a": a, "b": b, "settle": settle, "neutral": neutral, "legs": [], "winner": "", "et": false, "pens": []}
	t.legs.append({"home": a, "away": b, "day": day, "played": false, "hg": 0, "ag": 0})
	if legs == 2:
		t.legs.append({"home": b, "away": a, "day": day + 3, "played": false, "hg": 0, "ag": 0})
	return t


# ---- the days ----

## The matches on a day: [{kind, ref, home, away, settle (on the deciding match), neutral}];
## ref finds it again (record()).
func matches_on(day: int) -> Array:
	var out := []
	for di in s.divisions.size():
		var d: Dictionary = s.divisions[di]
		for ri in d.rounds.size():
			if int(d.rounds[ri].day) == day:
				for mi in d.rounds[ri].matches.size():
					var m: Dictionary = d.rounds[ri].matches[mi]
					if not m.played:
						out.append({"kind": "league", "ref": [di, ri, mi], "home": m.home, "away": m.away, "settle": "", "neutral": false})
	for id in s.cups:
		var cup: Dictionary = s.cups[id]
		for ri in cup.rounds.size():
			for ti in cup.rounds[ri].ties.size():
				var t: Dictionary = cup.rounds[ri].ties[ti]
				for li in t.legs.size():
					var leg: Dictionary = t.legs[li]
					if int(leg.day) == day and not leg.played:
						out.append({"kind": "cup", "ref": [id, ri, ti, li], "home": leg.home, "away": leg.away,
							"settle": t.settle if li == t.legs.size() - 1 else "", "neutral": bool(t.neutral)})
	for name in s.playoffs:
		var po: Dictionary = s.playoffs[name]
		for si in po.stages.size():
			for ti in po.stages[si].ties.size():
				var t: Dictionary = po.stages[si].ties[ti]
				for li in t.legs.size():
					var leg: Dictionary = t.legs[li]
					if int(leg.day) == day and not leg.played:
						out.append({"kind": "playoff", "ref": [name, si, ti, li], "home": leg.home, "away": leg.away,
							"settle": t.settle if li == t.legs.size() - 1 else "", "neutral": bool(t.neutral)})
	return out


## Before a day's matches: cup draws and play-off stages due that day.
func prepare(rng: RandomNumberGenerator) -> void:
	var day := int(s.day)
	for id in s.cups:
		var cup: Dictionary = s.cups[id]
		for ri in cup.rounds.size():
			var r: Dictionary = cup.rounds[ri]
			if not r.drawn and int(r.day) <= day and (ri == 0 or _round_done(cup.rounds[ri - 1])):
				_draw(cup, ri, rng)
				r.day = maxi(int(r.day), day)
				for t in r.ties:
					for li in t.legs.size():
						t.legs[li].day = int(r.day) + li * 3
	if day >= int(s.playoff_day):
		_prepare_playoffs(day)


static func _round_done(r: Dictionary) -> bool:
	return bool(r.drawn) and r.ties.all(func(t): return t.winner != "")


## The player's match today, or {} (club: the player's club id).
func pending(club: String) -> Dictionary:
	for m in matches_on(int(s.day)):
		if m.home == club or m.away == club:
			return m
	return {}


## A match's result: goals, and for a deciding cup or play-off match, extra time and the
## shoot-out ([home, away] or []).
## on_result may give back the match's goals and man of the match ({goals, motm}): kept with it.
func record(m: Dictionary, hg: int, ag: int, et := false, pens := []) -> void:
	var extra = on_result.call(m, hg, ag) if on_result.is_valid() else null
	var ref: Array = m.ref
	if m.kind == "league":
		var x: Dictionary = s.divisions[ref[0]].rounds[ref[1]].matches[ref[2]]
		x.played = true
		x.hg = hg
		x.ag = ag
		_keep_details(x, extra)
		return
	var t: Dictionary = (s.cups[ref[0]].rounds[ref[1]].ties[ref[2]] if m.kind == "cup" else s.playoffs[ref[0]].stages[ref[1]].ties[ref[2]])
	var leg: Dictionary = t.legs[ref[3]]
	leg.played = true
	leg.hg = hg
	leg.ag = ag
	_keep_details(leg, extra)
	if t.legs.all(func(l): return l.played):
		var fa := 0
		var fb := 0
		for l in t.legs:
			fa += int(l.hg) if l.home == t.a else int(l.ag)
			fb += int(l.ag) if l.home == t.a else int(l.hg)
		t.et = et
		t.pens = pens
		if fa != fb:
			t.winner = t.a if fa > fb else t.b
		elif pens.size() == 2:
			var last: Dictionary = t.legs[-1]
			var home_won := int(pens[0]) > int(pens[1])
			t.winner = last.home if home_won else last.away
		else:
			t.winner = t.a  # level with no shoot-out given: shouldn't happen
		if m.kind == "cup" and on_tie.is_valid():
			on_tie.call(String(ref[0]), int(ref[1]), t)


## v2 (owner, 6 Dec): each result keeps its scorers with their minutes and the man of the match:
## "goals" [[side, name, minute, added, own goal]] (side 0 = home, the side the goal counts for),
## "motm" [side, name].
static func _keep_details(x: Dictionary, extra) -> void:
	if extra is Dictionary:
		if not extra.get("goals", []).is_empty():
			x.goals = extra.goals
		if not extra.get("motm", []).is_empty():
			x.motm = extra.motm
		if not extra.get("cards", []).is_empty():
			x.cards = extra.cards   # [[side, name, minute, red]] (7 Dec: suspensions)
		if int(extra.get("crowd", 0)) > 0:
			x.crowd = int(extra.crowd)


## A quick result for a match (strengths: id -> float).
## Expected goals for each side (home first): League.quick_result's means, no home lift on a
## neutral ground.
static func means(home: float, away: float, neutral: bool) -> Vector2:
	return Vector2((QUICK_AWAY if neutral else QUICK_HOME) * home / maxf(away, 1.0), QUICK_AWAY * away / maxf(home, 1.0))


static func quick(home: float, away: float, rng: RandomNumberGenerator, settle: String, neutral: bool, aggregate_level := true) -> Dictionary:
	var mean := means(home, away, neutral)
	var hm := mean.x
	var am := mean.y
	var hg := _goals(hm, rng)
	var ag := _goals(am, rng)
	var out := {"hg": hg, "ag": ag, "et": false, "pens": []}
	if settle == "" or not aggregate_level:
		return out
	if settle.contains("extra_time"):
		out.et = true
		out.hg += _goals(hm / 3.0, rng)
		out.ag += _goals(am / 3.0, rng)
		if out.hg != out.ag:
			return out
	out.pens = shootout(rng)
	return out


static func shootout(rng: RandomNumberGenerator) -> Array:
	var a := 0
	var b := 0
	for k in 5:
		a += 1 if rng.randf() < KICK else 0
		b += 1 if rng.randf() < KICK else 0
	while a == b:
		a += 1 if rng.randf() < KICK else 0
		b += 1 if rng.randf() < KICK else 0
	return [a, b]


static func _goals(mean: float, rng: RandomNumberGenerator) -> int:
	var limit := exp(-clampf(mean, 0.05, 6.0))
	var k := 0
	var p := 1.0
	while true:
		p *= rng.randf()
		if p <= limit or k >= 9:
			break
		k += 1
	return k


## Whether a deciding match's tie is level on aggregate before it (so its settle rule applies).
func _level_before(m: Dictionary, hg: int, ag: int) -> bool:
	var ref: Array = m.ref
	var t: Dictionary = (s.cups[ref[0]].rounds[ref[1]].ties[ref[2]] if m.kind == "cup" else s.playoffs[ref[0]].stages[ref[1]].ties[ref[2]])
	var fa := 0
	var fb := 0
	for li in t.legs.size():
		var l: Dictionary = t.legs[li]
		var h := hg if li == int(ref[3]) else int(l.hg)
		var a := ag if li == int(ref[3]) else int(l.ag)
		fa += h if l.home == t.a else a
		fb += a if l.home == t.a else h
	return fa == fb


## Plays the day: quick results for every match but the player's (club; "" for none), then moves
## to the next day. Returns false while the player's match is still to be played.
## figures: id -> the club's figures for OriginalQuickResult (Settings teams/career_results
## "original"; C26Career.figures_for); a match with both sides' figures gets the original's
## result, any other v2's.
func advance(club: String, strength: Dictionary, rng: RandomNumberGenerator, figures := {}) -> bool:
	prepare(rng)
	for m in matches_on(int(s.day)):
		if club != "" and (m.home == club or m.away == club):
			return false
		var r := settled(m)
		if r.is_empty():
			r = result(m, strength, rng, figures)
		record(m, int(r.hg), int(r.ag), r.et, r.pens)
	s.erase("latest")
	play_abroad(int(s.day))
	s.day = int(s.day) + 1
	return true


## A match of today already settled at half time in the player's (C26Career.latest_scores), {} if not: m gets its goals.
func settled(m: Dictionary) -> Dictionary:
	var latest: Dictionary = s.get("latest", {})
	if int(latest.get("day", -1)) != int(s.day):
		return {}
	var r: Dictionary = latest.matches.get("%s|%s" % [m.home, m.away], {})
	if not r.is_empty():
		m.scorers = r.scorers
		m.goals = r.goals
		if r.has("ft"):
			m.ft = r.ft
	return r


## The other countries' leagues' matches today (C26Europe.add_leagues), quick results on their
## own random numbers.
func play_abroad(day: int) -> void:
	if not s.has("abroad"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("abroad %d %d" % [int(s.year), day])
	for lg in s.abroad:
		for r in lg.rounds:
			if int(r.day) != day:
				continue
			for m in r.matches:
				if not bool(m.played):
					var q := quick(float(lg.power.get(m.home, 50.0)), float(lg.power.get(m.away, 50.0)), rng, "", false)
					m.hg = int(q.hg)
					m.ag = int(q.ag)
					m.played = true


## An abroad league's table (C26Table rows).
func abroad_table(i: int) -> Array:
	var lg: Dictionary = s.abroad[i]
	var results := []
	for r in lg.rounds:
		for m in r.matches:
			if m.played:
				results.append({"home": m.home, "away": m.away, "hg": m.hg, "ag": m.ag})
	return C26Table.rows(lg.teams, results, [3, 1, 0], ["points", "goal_difference", "goals_scored"])


## A quick result for match m with its settle rule: {hg, ag, et, pens}. Level on aggregate after
## the match: extra time (a third of a match) if the rule has it, then a shoot-out if still level.
## With both sides' figures the goals come from the original's formula (OriginalQuickResult; the
## match length is the Options one, extra time a third of it, v2's choice); else from v2's
## strengths. Shoot-outs are v2's either way.
func result(m: Dictionary, strength: Dictionary, rng: RandomNumberGenerator, figures := {}) -> Dictionary:
	var h := float(strength.get(m.home, 50.0))
	var a := float(strength.get(m.away, 50.0))
	var fh: Dictionary = figures.get(m.home, {})
	var fa: Dictionary = figures.get(m.away, {})
	var original := not fh.is_empty() and not fa.is_empty()
	var half := original_half()
	var r: Dictionary
	if original:
		var g := OriginalQuickResult.play(fh, fa, half, OriginalQuickResult.generator(rng))
		r = {"hg": g.x, "ag": g.y}
	else:
		r = quick(h, a, rng, "", bool(m.neutral))
	r.et = false
	r.pens = []
	if m.settle != "" and _level_before(m, int(r.hg), int(r.ag)):
		if String(m.settle).contains("extra_time"):
			r.et = true
			m.ft = [int(r.hg), int(r.ag)]  # the goals in 90 minutes, for the goals' minutes
			if original:
				var g := OriginalQuickResult.play(fh, fa, half / 3, OriginalQuickResult.generator(rng))
				r.hg += g.x
				r.ag += g.y
			else:
				var mean := means(h, a, bool(m.neutral))
				r.hg += _goals(mean.x / 3.0, rng)
				r.ag += _goals(mean.y / 3.0, rng)
		if _level_before(m, int(r.hg), int(r.ag)):
			r.pens = shootout(rng)
	return r


## The half's length in updates for the original's quick result (Options match length).
static func original_half() -> int:
	var d := MatchFlow.durations()
	return int(d[clampi(OriginalAssets.match_length(), 0, 4)]) if d.size() == 5 else 15000


func finished() -> bool:
	if int(s.day) <= int(s.last_day):
		return false
	for name in s.playoffs:
		if not bool(s.playoffs[name].done):
			return false
	for d in s.divisions:
		if d.stages.size() > 0 and not s.playoffs.has(d.name):
			return false
	return true


# ---- tables and play-offs ----

func table(di: int) -> Array:
	var d: Dictionary = s.divisions[di]
	var results := []
	for r in d.rounds:
		for m in r.matches:
			if m.played:
				results.append({"home": m.home, "away": m.away, "hg": m.hg, "ag": m.ag})
	return C26Table.rows(d.teams, results, d.points, d.order)


func league_done(di: int) -> bool:
	return s.divisions[di].rounds.all(func(r): return r.matches.all(func(m): return m.played))


## Play-off stages: started when the division's league is done; each later stage drawn when the
## last is done. Each stage's pool (the last stage's winners and the positions entering) is paired
## best v worst by league position.
func _prepare_playoffs(day: int) -> void:
	for di in s.divisions.size():
		var d: Dictionary = s.divisions[di]
		if d.stages.is_empty() or not league_done(di):
			continue
		if not s.playoffs.has(d.name):
			var order := table(di).map(func(r): return r.team)
			s.playoffs[d.name] = {"order": order, "stages": [], "done": false, "winner": ""}
		var po: Dictionary = s.playoffs[d.name]
		if bool(po.done):
			continue
		var k: int = po.stages.size()
		if k > 0 and not po.stages[k - 1].ties.all(func(t): return t.winner != ""):
			continue
		if k > 0 and po.stages[k - 1].get("last_day", day) >= day:
			continue
		if k == d.stages.size():
			var last: Array = po.stages[k - 1].ties
			po.winner = last[0].winner
			po.done = true
			continue
		var st: Dictionary = d.stages[k]
		var pool := []
		if k > 0:
			for t in po.stages[k - 1].ties:
				pool.append(t.winner)
		for p in st.enter:
			pool.append(po.order[int(p) - 1])
		pool.sort_custom(func(a, b): return po.order.find(a) < po.order.find(b))
		var ties := []
		for i in pool.size() / 2:
			var hi: String = pool[i]
			var lo: String = pool[pool.size() - 1 - i]
			var home_first: String = lo if st.home == "lower_first" else hi
			var other: String = hi if home_first == lo else lo
			ties.append(_tie(home_first, other, int(st.legs), day, st.home == "neutral", st.settle))
		po.stages.append({"name": st.name, "ties": ties, "last_day": day + (3 if int(st.legs) == 2 else 0)})
