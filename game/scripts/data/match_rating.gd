class_name MatchRating
extends RefCounted
## v2 (owner, 21 Dec: "I'm only worried goal scorers will always be the highest. Defenders and midfielders should get
## points for passing, tackling and assists to a goal too"): how a match rating is made, the one rule for a played match
## (MatchFlow.player_ratings) and a quick result (quick(), whose passes, tackles and saves are made up). Not in the
## original, which rates no one; every figure is v2's own, set so that each position averages about the same over a
## season (tests/positions_probe.gd for played matches, tests/awards_probe.gd for quick ones).

const PASSING := 4        # in a player's eight skills (C26Market.SKILLS)
const TACKLING := 6
const BASE := 6.15
const GOAL := [1.0, 1.2, 1.0, 0.75]       # by position (G D M F); a second counts 0.8 of it
## v2 (owner, 24 Dec: a forward with four goals got 9.5, a midfielder with two and an assist 9.8 and the man of the match): the
## third goal and any more count in full (they were 0.6 of one).
const HAT_TRICK := 1.0
const ASSIST := 0.6
const PASS := 0.13                         # a completed pass, up to PASS_MOST
const PASS_MOST := 1.0
const TACKLE := [0.05, 0.23, 0.21, 0.07]    # the ball won, up to TACKLE_MOST
const TACKLE_MOST := 1.2
## v2 (owner, 22 Dec, a best rating of 7.1 in a 5-0 defeat: "if you get thrashed like that I think every player should get deducted 1
## extra point"): off everyone's rating for losing by 0, 1, 2, 3, 4 or more.
const THRASHED := [0.0, 0.0, 0.0, 0.5, 1.0]


## f: {goals, assists, passes, missed, won, lost, shots, saves, against, result (1, 0, -1), own, yellow, red, extra}, any of
## them left out counting nothing. scale: the match's length against the usual one, so long matches don't rate everyone 10.
static func of(position: int, f: Dictionary, scale := 1.0) -> float:
	var pos := clampi(position, 0, 3)
	var x := BASE + float(f.get("extra", 0.0))
	for k in int(f.get("goals", 0)):
		x += float(GOAL[pos]) * (1.0 if k == 0 else (0.8 if k == 1 else HAT_TRICK))
	x += ASSIST * int(f.get("assists", 0)) - 0.5 * int(f.get("own", 0))
	x += minf(float(f.get("passes", 0)) * PASS * scale, PASS_MOST) - minf(float(f.get("missed", 0)) * 0.05 * scale, 0.4)
	x += minf(float(f.get("won", 0)) * float(TACKLE[pos]) * scale, TACKLE_MOST) - minf(float(f.get("lost", 0)) * 0.04 * scale, 0.3)
	x += minf(float(f.get("shots", 0)) * 0.05 * scale, 0.3)
	var result := int(f.get("result", 0))
	x += (0.4 if result > 0 else (-0.3 if result < 0 else 0.0)) * (0.5 if pos == 0 else 1.0)
	x -= float(THRASHED[clampi(-int(f.get("margin", 0)), 0, THRASHED.size() - 1)])
	var against := int(f.get("against", 0))
	if pos == 0:
		# 17 Dec (owner: a keeper on 7.8 "has done nothing"): a clean sheet is worth what he did for it (no saves, nothing).
		var saves := float(f.get("saves", 0)) * scale
		x += minf(0.19 * int(f.get("saves", 0)), 0.9) if against == 0 else -0.22 * against
		x += minf(0.12 * saves, 1.6)
	elif pos == 1:
		x += 0.6 if against == 0 else (0.1 if against == 1 else -minf(0.2 * maxi(against - 2, 0), 0.6))
	elif pos == 2:
		x += 0.2 if against == 0 else 0.0
	x -= 1.5 if bool(f.get("red", false)) else 0.3 * mini(int(f.get("yellow", 0)), 1)
	return clampf(x, 3.0, 10.0)


## The man of the match among [{side, rating, goals}], best rated first (its index, -1 for none): a man with three goals or more
## who didn't lose (the owner, 26 Dec: "players who score 3 or more in a match get motm", "not if you lose"; the one with the most,
## then the best rated, if there are two); else the winners' best, unless someone who lost was rated a point or more above him (owner, 12 Dec).
const LOSER_MARGIN := 1.0
const MOTM_GOALS := 3
static func motm(list: Array, winners: int) -> int:
	if list.is_empty():
		return -1
	var hero := -1
	for i in list.size():
		var n := int(list[i].get("goals", 0))
		if n < MOTM_GOALS or (winners >= 0 and int(list[i].side) != winners):
			continue
		if hero < 0 or n > int(list[hero].goals):
			hero = i
	if hero >= 0:
		return hero
	if winners < 0:
		return 0
	for i in list.size():
		if int(list[i].side) == winners:
			return 0 if float(list[0].rating) >= float(list[i].rating) + LOSER_MARGIN else i
	return 0


# ---- quick results ----

## What a player does in a quick match, about as often as in a played one: passes and tackles by position, and by his own
## passing and tackling against the others' in the match.
const PASSES := [0.3, 2.0, 2.9, 2.2]
const TACKLES := [0.4, 2.0, 1.7, 1.9]
const REST := [0.3, 0.05, 0.05, 0.4]        # what the match itself sees and a score doesn't: time on the ball, shots
const SAVES := 4.2
const SKILL_POWER := 1.0
## An assist for most goals: midfielders first, then forwards and defenders, the better passers more often.
const ASSISTED := 0.74
const ASSIST_BY := [0.02, 0.35, 1.0, 0.75]
const LUCK := 0.3
const QUALITY := 0.045      # for each point his overall is above the match's average


## Who made each goal of a quick result: [[side, name], ...], one for each of `goals` ([side, scorer ...]) that had one.
static func assists(elevens: Array, goals: Array, r: RandomNumberGenerator) -> Array:
	var out := []
	for g in goals:
		var side := int(g[0])
		if r.randf() >= ASSISTED or bool(g[4]) or (g.size() > 5 and bool(g[5])):
			continue
		var weights := []
		var total := 0.0
		for p in elevens[side]:
			var w: float = 0.0 if String(p.name) == String(g[1]) else float(ASSIST_BY[clampi(int(p.position), 0, 3)]) * pow(float(p.skills[PASSING]) / 100.0, 3)
			weights.append(w)
			total += w
		var x := r.randf() * total
		for i in weights.size():
			x -= float(weights[i])
			if x <= 0.0 and float(weights[i]) > 0.0:
				out.append([side, String(elevens[side][i].name)])
				break
	return out


static func _some(mean: float, r: RandomNumberGenerator) -> int:
	var limit := exp(-mean)
	var k := 0
	var p := r.randf()
	while p > limit and k < 20:
		p *= r.randf()
		k += 1
	return k


static func means(elevens: Array) -> Dictionary:
	var n := 0
	var out := {"overall": 0.0, "passing": 0.0, "tackling": 0.0}
	for xi in elevens:
		for p in xi:
			out.overall += PlayerRating.overall(p.skills, int(p.position))
			out.passing += float(p.skills[PASSING])
			out.tackling += float(p.skills[TACKLING])
			n += 1
	for k in out:
		out[k] = float(out[k]) / maxi(n, 1)
	return out


## One side of a quick result: [{side, name, position, rating, goals, assists, passes, won, saves}].
static func quick(xi: Array, side: int, hg: int, ag: int, goals: Array, made: Array, cards: Array, mean: Dictionary, r: RandomNumberGenerator) -> Array:
	var gf := hg if side == 0 else ag
	var ga := ag if side == 0 else hg
	var out := []
	for p in xi:
		var name := String(p.name)
		var pos := clampi(int(p.position), 0, 3)
		var mine := func(e): return int(e[0]) == side and String(e[1]) == name
		var f := {"result": signi(gf - ga), "margin": gf - ga, "against": ga,
			"goals": goals.filter(func(e): return mine.call(e) and not bool(e[4])).size(),
			"assists": made.filter(mine).size(),
			"passes": _some(float(PASSES[pos]) * pow(float(p.skills[PASSING]) / maxf(float(mean.passing), 1.0), SKILL_POWER), r),
			"won": _some(float(TACKLES[pos]) * pow(float(p.skills[TACKLING]) / maxf(float(mean.tackling), 1.0), SKILL_POWER), r),
			"saves": _some(SAVES, r) if pos == 0 else 0,
			"yellow": cards.filter(func(e): return mine.call(e) and not bool(e[3])).size(),
			"red": cards.any(func(e): return mine.call(e) and bool(e[3]))}
		f.extra = float(REST[pos]) + clampf((PlayerRating.overall(p.skills, int(p.position)) - float(mean.overall)) * QUALITY, -0.5, 0.6) + clampf(r.randfn(0.0, LUCK), -0.7, 0.7)
		out.append({"side": side, "name": name, "position": pos, "rating": snappedf(of(pos, f), 0.1), "goals": f.goals, "assists": f.assists,
			"passes": f.passes, "won": f.won, "saves": f.saves})
	return out


## Both sides of a quick result, best first, with the man of the match marked ("motm").
static func quick_match(elevens: Array, hg: int, ag: int, goals: Array, made: Array, cards: Array, r: RandomNumberGenerator) -> Array:
	var mean := means(elevens)
	var out := quick(elevens[0], 0, hg, ag, goals, made, cards, mean, r) + quick(elevens[1], 1, hg, ag, goals, made, cards, mean, r)
	out.sort_custom(func(a, b): return a.rating > b.rating or (a.rating == b.rating and (a.goals > b.goals or (a.goals == b.goals and a.name < b.name))))
	var best := motm(out, -1 if hg == ag else (0 if hg > ag else 1))
	for i in out.size():
		out[i].motm = i == best
	return out
