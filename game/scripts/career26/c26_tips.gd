class_name C26Tips
extends RefCounted
## v2 (the owner, 30 Dec: "at the start of the season show predictions for the leagues and cups ... what the betting companies
## think"): the bookmakers' predictions for a career's season. Made up from the game's own clubs, not any real firm's odds, so
## they agree with the football the career goes on to play, and with the place the board expect (C26Board.expected).
##
##  - Everything comes from the clubs' strengths on the season's first day, kept with the career (note()), so the page says the
##    same in May as in August and the table can be put beside it. A career saved before this has them as they are when first asked.
##  - A league: each club's expected points (ClubStrength.expected_points, the quick results' own sums) give the order; the odds
##    are from RUNS seasons with each club's points spread about them as chance spreads them. The play-offs' winner is drawn from
##    the clubs in them, by strength.
##  - A cup: CUP_RUNS cups drawn and played through, from the clubs that enter each round.
##  - The sums use random numbers of their own: nothing here changes a result.
## MARGIN, the bookmakers' share, and the odds' steps are v2's.

const RUNS := 2000         # seasons of a league: about 60 ms on the PC
const CUP_RUNS := 500      # and of a cup: up to 85 ms
const SPREAD := 1.6        # a match's points for one club vary by about this (their variance)
const MARGIN := 1.08
const FAVOURITES := 16     # how many of a cup's clubs are listed
const ODDS := [[1, 10], [1, 5], [1, 4], [1, 3], [2, 5], [1, 2], [4, 7], [4, 6], [4, 5], [10, 11], [1, 1], [11, 10], [5, 4], [6, 4], [7, 4], [2, 1],
	[9, 4], [5, 2], [3, 1], [7, 2], [4, 1], [9, 2], [5, 1], [6, 1], [7, 1], [8, 1], [10, 1], [12, 1], [14, 1], [16, 1], [20, 1], [25, 1], [33, 1],
	[50, 1], [66, 1], [100, 1], [200, 1], [500, 1]]


## The season's first day: the strengths the predictions are made from, and the page not looked at yet.
static func note(c: C26Career, seen := false) -> void:
	var kept := {}
	for d in c.season.s.divisions:
		for id in d.teams:
			kept[id] = roundi(float(c.strength.get(id, 50.0)) * 100.0)
	for id in cups(c):
		for r in c.season.s.cups[id].rounds:
			for t in r.entrants + r.get("byes", []):
				kept[t] = roundi(float(c.strength.get(t, 50.0)) * 100.0)
	c.tips = {"season": String(c.season.s.label), "day": int(c.season.s.day), "strength": kept, "seen": seen}


## Whether the page is still to be shown this season (main.gd shows it once, before the first match).
static func unseen(c: C26Career) -> bool:
	return c.club != "" and String(c.tips.get("season", "")) == String(c.season.s.label) and not bool(c.tips.get("seen", true)) and int(c.season.s.day) <= 1


## (Kept in hundredths: whole numbers are the same after a save.)
static func _strengths(c: C26Career) -> Dictionary:
	if String(c.tips.get("season", "")) != String(c.season.s.label):
		note(c, true)
	var out := {}
	for id in c.tips.strength:
		out[id] = int(c.tips.strength[id]) / 100.0
	return out


## The cups worth a page: not the one-match shield.
static func cups(c: C26Career) -> Array:
	return c.season.s.cups.keys().filter(func(id): return c.season.s.cups[id].rounds.size() > 1)


static var _done := {}   # the sums, kept while the page is looked round

static func _once(key: Array, work: Callable) -> Array:
	var k := hash(key)
	if not _done.has(k):
		if _done.size() > 40:
			_done.clear()
		_done[k] = work.call()
	return _done[k]


## A division's clubs in the order tipped: [{id, points, win, top, up, down}], the last four chances from 0 to 1 (top: the first four).
static func league(c: C26Career, di: int) -> Array:
	var d: Dictionary = c.season.s.divisions[di]
	var all := _strengths(c)
	var power: Array = d.teams.map(func(id): return float(all.get(id, 50.0)))
	return _once([c.season.s.label, d.name, d.teams, power, d.up, d.playoff, d.down], func(): return _league(c, d, power))


static func _league(c: C26Career, d: Dictionary, power: Array) -> Array:
	var n: int = d.teams.size()
	var points := ClubStrength.expected_points(power)
	var sd := sqrt(SPREAD * 2.0 * (n - 1))
	# A club's second team can't go up (C26Seconds): the places go to the clubs under it.
	var barred: Array = d.teams.map(func(id): return C26Seconds.SIDES.has(String(c.clubs[id].name)))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["tips", c.season.s.label, d.name])
	var count := []
	for i in n:
		count.append([0, 0, 0, 0])
	for run in RUNS:
		var got := []
		for i in n:
			got.append([rng.randfn(points[i], sd), i])
		got.sort_custom(func(a, b): return a[0] > b[0])
		count[got[0][1]][0] += 1
		for k in mini(4, n):
			count[got[k][1]][1] += 1
		var able := got.filter(func(g): return not barred[g[1]])
		for p in d.up:
			if int(p) <= able.size():
				count[able[int(p) - 1][1]][2] += 1
		if int(d.playoff_winners) > 0 and not d.stages.is_empty():
			var pool := []
			for p in d.playoff:
				if int(p) <= able.size():
					pool.append(able[int(p) - 1][1])
			if not pool.is_empty():
				count[_drawn(pool, power, rng)][2] += 1
		for p in d.down:
			count[got[int(p) - 1][1]][3] += 1
	var out := []
	for i in n:
		out.append({"id": d.teams[i], "strength": power[i], "points": points[i], "win": count[i][0] / float(RUNS), "top": count[i][1] / float(RUNS),
			"up": count[i][2] / float(RUNS), "down": count[i][3] / float(RUNS)})
	out.sort_custom(func(a, b): return a.strength > b.strength)
	return out


static func _drawn(pool: Array, power: Array, rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for i in pool:
		total += power[i]
	var at := rng.randf() * total
	for i in pool:
		at -= power[i]
		if at <= 0.0:
			return i
	return pool[-1]


## A cup's clubs, the favourites first: [{id, win}].
static func cup(c: C26Career, id: String) -> Array:
	var all := _strengths(c)
	var rounds: Array = c.season.s.cups[id].rounds.map(func(r): return [r.entrants, r.get("byes", []), int(r.legs)])
	return _once([c.season.s.label, id, rounds, all], func(): return _cup(c, id, rounds, all))


static func _cup(c: C26Career, id: String, rounds: Array, all: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["tips", c.season.s.label, id])
	var won := {}
	for r in rounds:
		for t in r[0] + r[1]:
			won[t] = 0
	for run in CUP_RUNS:
		var through := []
		for r in rounds:
			var pool: Array = r[0] + through
			for i in range(pool.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var t = pool[i]
				pool[i] = pool[j]
				pool[j] = t
			through = r[1].duplicate()   # those with a bye wait for the next round
			for i in range(0, pool.size() - 1, 2):
				var a := float(all.get(pool[i], 50.0))
				var b := float(all.get(pool[i + 1], 50.0))
				through.append(pool[i] if rng.randf() < _beats(a, b, r[2]) else pool[i + 1])
		if through.size() == 1:
			won[through[0]] += 1
	var out := won.keys().map(func(t): return {"id": t, "win": won[t] / float(CUP_RUNS)})
	out.sort_custom(func(a, b): return a.win > b.win or (a.win == b.win and float(all.get(a.id, 50.0)) > float(all.get(b.id, 50.0))))
	return out


static var _ties := {}   # [the strengths' ratio in steps, legs] -> the first's chance

## The chance of one club knocking another out, the ground left aside: a level tie is a toss-up.
static func _beats(a: float, b: float, legs: int) -> float:
	var step := clampi(roundi(log(maxf(a, 1.0) / maxf(b, 1.0)) * 20.0), -60, 60)
	var key := step * 10 + legs
	if not _ties.has(key):
		var ratio := exp(step / 20.0)
		var goals := (C26Season.QUICK_HOME + C26Season.QUICK_AWAY) / 2.0 * legs
		var pa := ClubStrength._pmf(goals * ratio)
		var pb := ClubStrength._pmf(goals / ratio)
		var win := 0.0
		var below := 0.0
		for i in 10:
			win += pa[i] * (below + pb[i] / 2.0)
			below += pb[i]
		_ties[key] = win
	return _ties[key]


# ---- one match (the owner, 2 Jan 2027: "have a bookies predicted scores before you play") ----

## The score to expect from each side's expected goals, and the chances in 90 minutes: {hg, ag, home, draw, away}. The score is those goals
## to the nearest whole one, so a favourite at a short price may still be tipped to draw 1-1, as on a real coupon.
static func score(mean: Vector2) -> Dictionary:
	var h := ClubStrength._pmf(mean.x)
	var a := ClubStrength._pmf(mean.y)
	var out := {"hg": roundi(mean.x), "ag": roundi(mean.y), "home": 0.0, "draw": 0.0, "away": 0.0}
	for i in h.size():
		for j in a.size():
			out["home" if i > j else "draw" if i == j else "away"] += h[i] * a[j]
	return out


## A career's match, by the clubs as they are today: injuries, bans and tired players count.
static func career_match(c: C26Career, home: String, away: String, neutral: bool) -> Dictionary:
	var power := c.match_strength()
	return score(C26Season.means(float(power.get(home, 50.0)), float(power.get(away, 50.0)), neutral))


## The match about to be played, whatever it belongs to ({} for practice): a career's by career_match, any other by the two teams' overalls,
## as the tournaments' quick results are.
static func for_match() -> Dictionary:
	if OriginalAssets.practice != "":
		return {}
	if not OriginalAssets.c26_match.is_empty():
		var c := C26Career.current(C26Career.slot)
		var m: Dictionary = OriginalAssets.c26_match
		return career_match(c, String(m.home), String(m.away), bool(m.get("neutral", false))) if c != null else {}
	var at: int = OriginalAssets.home_side()
	var home := OriginalAssets.side_team(at)
	var away := OriginalAssets.side_team(1 - at)
	if home == null or away == null:
		return {}
	var edge := 0 if OriginalAssets.intl_match >= 0 and not OriginalAssets.intl_away else Tournament.HOME_EDGE
	return score(Tournament.means(PlayerRating.team_overall(home) + edge, PlayerRating.team_overall(away)))


## A chance as the bookmakers write it: "7/2", "EVENS"; "-" when it never happened.
static func odds(chance: float) -> String:
	if chance <= 0.0:
		return "-"
	var p := clampf(chance * MARGIN, 0.0, 0.95)
	var best: Array = ODDS[0]
	var off := INF
	for o in ODDS:
		var gap := absf(log(p) - log(float(o[1]) / (o[0] + o[1])))
		if gap < off:
			off = gap
			best = o
	return "EVENS" if best[0] == best[1] else "%d/%d" % best


## What a place tipped means in its division: "title", "top", "up", "playoff", "down" or "".
static func zone(d: Dictionary, place: int) -> String:
	if place in d.down:
		return "down"
	if place in d.up:
		return "up"
	if place in d.playoff:
		return "playoff"
	if d.up.is_empty() and int(d.tier) == 1:
		return "title" if place == 1 else "top" if place <= 4 else ""
	return ""


const HEADINGS := {"title": "TIPPED FOR THE TITLE", "top": "TIPPED FOR THE TOP FOUR", "up": "TIPPED TO GO UP", "playoff": "TIPPED FOR THE PLAY-OFFS",
	"": "TIPPED FOR MID-TABLE", "down": "TIPPED TO GO DOWN"}

## A division's tips under their headings: [{heading}] and [{place, id, win, up, down, zone, now}] (up: the top four's in a top division; now: the
## place in the table, 0 before a ball is kicked).
static func league_rows(c: C26Career, di: int) -> Array:
	var d: Dictionary = c.season.s.divisions[di]
	var now := {}
	var tb := c.season.table(di)
	for i in tb.size():
		if int(tb[i].p) > 0:
			now[tb[i].team] = i + 1
	var out := []
	var under := "none"
	var tips := league(c, di)
	for i in tips.size():
		var z := zone(d, i + 1)
		if z != under:
			under = z
			out.append({"heading": HEADINGS[z]})
		out.append({"place": i + 1, "id": tips[i].id, "win": tips[i].win, "up": tips[i].top if d.up.is_empty() else tips[i].up, "down": tips[i].down,
			"zone": {"title": "up", "top": "playoff"}.get(z, z), "now": int(now.get(tips[i].id, 0))})
	return out


## Your own club in a line: "ESSEX BLUE ARE TIPPED TO FINISH 20TH OF 24  ·  GO UP 66/1  ·  GO DOWN 6/1".
static func yours(c: C26Career) -> String:
	var di := c.division_index()
	if di < 0:
		return ""
	var d: Dictionary = c.season.s.divisions[di]
	var tips := league(c, di)
	for i in tips.size():
		if tips[i].id == c.club:
			var chances := ["TO WIN IT %s" % odds(tips[i].win) if d.up.is_empty() else "GO UP %s" % odds(tips[i].up)]
			if not d.down.is_empty():
				chances.append("GO DOWN %s" % odds(tips[i].down))
			return "  ·  ".join(["%s ARE TIPPED TO FINISH %s OF %d" % [c.name_of(c.club), C26View.ordinal(i + 1), tips.size()]] + chances.filter(func(t): return not t.ends_with(" -")))
	return ""
