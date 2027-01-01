class_name C26Training
extends RefCounted
## v2 (the owner, 1 Jan 2027: "players will be training all week so won't drop too much, maybe they improve in some places and need to be in
## the 1st 11 recommended by the assistant"): training, and the assistant's report on the players. Options "Players train all week"
## (Settings teams/training; needs "Players age and retire"). Every rule and figure here is v2's own.
##
##  - A player who doesn't play loses half what he did before (C26Ages.RUST, RUST_JANUARY; trained()).
##  - January (january(), from C26Career._market_day): a young man (to YOUNG; keepers later, as in C26Ages) who has started half the matches, and played
##    well, may gain a point if he was likely to rise by LIKELY or more in the summer. It comes off his summer's rise (p.gained), so
##    nobody grows faster over the years than he did.
##  - A rise is for SHARE of it in two skills that matter in his position, more often those that matter most, but never pace; the rest in all of
##    them, as before. His overall goes up by the same points either way.
##  - report(): who should be in the eleven, who has improved, who needs games and who could go far; new every month (due()).
##
## C26Career.training: {when: "season:window", players: [[name, was, now, [skills]]], seen: "season:month" the report last read}.

const SOFTER := 0.5
const YOUNG := 23
const WELL := 65            # his average, tenths: 6.5
const LIKELY := 2
const SHARE := 0.5
const MOST := 12            # the most either of the two skills gains at once, of 200
const FORM := 5.0           # tenths of his last matches' average over or under WELL that count as a rating point ...
const FORM_MOST := 2.0      # ... this many at most
const AHEAD := 1.0          # better than the man in the eleven by this, and he says so
const PROMISE := 1.2        # C26Ages.talent


static func on() -> bool:
	return C26Ages.on() and bool(Settings.get_value("teams", "training"))


## What a man out of the side loses, as a share of C26Ages' figures.
static func softer() -> float:
	return SOFTER if on() else 1.0


## d points better (C26Ages.shift), the most of it in two skills: their places in C26Market.SKILLS, the one that gained most first.
static func improve(p: Dictionary, d: int, older: bool, r: RandomNumberGenerator) -> Array:
	var was: Array = (p.skills as Array).duplicate()
	C26Ages.shift(p, d, older)
	if d <= 0 or was.size() < 8:
		return []
	var weights: Array = PlayerRating.WEIGHTS[clampi(int(p.position), 0, 3)]
	if int(p.position) == 0:
		return [7]
	var pool := range(1, 7).filter(func(k): return float(weights[k]) >= 0.03)
	var picks := []
	while picks.size() < 2 and not pool.is_empty():
		var total := 0.0
		for k in pool:
			total += float(weights[k])
		var x := r.randf() * total
		var at: int = pool[-1]
		for k in pool:
			x -= float(weights[k])
			if x < 0.0:
				at = k
				break
		picks.append(at)
		pool.erase(at)
	var all := 0.0
	for k in 8:
		all += float(weights[k])
	var two := clampi(roundi(d * SHARE / (float(weights[picks[0]]) + float(weights[picks[1]]))), 1, MOST)
	var rest := roundi(d * (1.0 - SHARE) / all)
	var skills: Array = was.duplicate()
	for k in 8:
		if float(weights[k]) > 0.0:
			skills[k] = clampi(int(was[k]) + rest + (two if k in picks else 0), 20, 200)
	p.skills = skills
	return picks


## His rise this summer, less what January gave him.
static func less_gained(p: Dictionary, d: int) -> int:
	var had := int(p.get("gained", 0))
	p.erase("gained")
	return maxi(d - had, 0) if d > 0 else d


static func _young(p: Dictionary) -> bool:
	return C26Ages.age(p) > 0 and C26Ages.age(p) <= YOUNG + (C26Ages.KEEPER_YEARS if int(p.position) == 0 else 0)


static func january(c: C26Career) -> void:
	c.training["when"] = "%s:1" % c.season.s.label
	c.training["players"] = []
	if not on():
		return
	var r := C26Ages._rng(c, "training january")
	var starts := C26Ages._starts(c)
	var stats: Dictionary = c.season.s.get("pstats", {})
	for id in C26Ages._clubs(c):
		var players: Array = C26Market._own(c, id).players
		var most := C26Ages._most(players, starts)
		if most < C26Ages.RUST_MIN:
			continue
		var level := C26Moves.eleven_average(C26Market.squad(c, id))
		var any := false
		for p in players:
			var e: Dictionary = stats.get("%s|%s" % [id, p.name], {})
			if not _young(p) or int(starts.get(String(p.name), 0)) * 2 < most or e.is_empty() or float(e.r) / maxf(float(e.a), 1.0) < WELL:
				continue
			if C26Ages.change(p, C26Ages.age(p) + 1, true, level, r) < LIKELY:
				continue
			var was := PlayerRating.of_dict(p)
			var at := improve(p, 1, false, r)
			p.gained = 1
			any = true
			if id == c.club:
				c.training.players.append([String(p.name), was, PlayerRating.of_dict(p), at])
		if any:
			C26Market._restrength(c, id)


## " (PASSING, TACKLING)" for what improve() gave.
static func places(at: Array) -> String:
	return " (%s)" % ", ".join(at.map(func(k): return String(C26Market.SKILLS[int(k)]).to_upper())) if not at.is_empty() else ""


static func _line(e: Array) -> String:
	return "IMPROVED: %s UP FROM %d TO %d%s" % [String(e[0]), int(e[1]), int(e[2]), places(e[3] if e.size() > 3 else [])]


## For the career page, while January's window is open.
static func news(c: C26Career) -> Array:
	if c.season == null or C26Market.window_of(int(c.season.s.day)) != 1 or String(c.training.get("when", "")) != "%s:1" % c.season.s.label:
		return []
	var list: Array = c.training.get("players", [])
	return list.slice(0, 4).map(func(e): return _line(e)) + (["AND %d MORE WHO IMPROVED" % (list.size() - 4)] if list.size() > 4 else [])


# ---- the assistant's report ----

static func reports() -> bool:
	return bool(Settings.get_value("match", "assistant"))


static func _month(c: C26Career) -> String:
	return "%s:%d" % [c.season.s.label, C26Stats.month_of(c, int(c.season.s.day))]


## A month's report he hasn't shown you yet, from September.
static func due(c: C26Career) -> bool:
	return reports() and c.club != "" and c.season != null and C26Stats.month_of(c, int(c.season.s.day)) > 0 and String(c.training.get("seen", "")) != _month(c)


static func seen(c: C26Career) -> void:
	c.training["seen"] = _month(c)


static func _improved(c: C26Career) -> Array:
	var out := []
	if String(c.summer.get("season", "")) == String(c.season.s.label):
		out.append_array(c.summer.get("better", []))
	if String(c.training.get("when", "")) == "%s:1" % c.season.s.label:
		out.append_array(c.training.get("players", []))
	var mine := {}
	for p in C26Market.squad(c, c.club).get("players", []):
		mine[String(p.name)] = true
	return out.filter(func(e): return mine.has(String(e[0])))


static func _recent(figures: Dictionary, p: Dictionary) -> int:
	var f: Dictionary = figures.get(String(p.name), {})
	return int(f.recent) if int(f.get("apps", 0)) >= C26Stats.FORM_APPS else 0


static func _worth(p: Dictionary, figures: Dictionary, risen: Dictionary) -> float:
	var recent := _recent(figures, p)
	return PlayerRating.of_dict(p) + (clampf((recent - WELL) / FORM, -FORM_MOST, FORM_MOST) if recent > 0 else 0.0) + (1.0 if risen.has(String(p.name)) else 0.0)


## Who he'd put in, for whom: [{on, off: places in the squad, why}]. The same position, fit, rated no lower, and better by AHEAD with form and
## what he has gained counted.
static func changes(c: C26Career) -> Array:
	var players: Array = C26Market.squad(c, c.club).get("players", [])
	var figures := {}
	for x in C26Stats.club_players(c, c.club):
		figures[String(x.name)] = x
	var risen := {}
	for e in _improved(c):
		risen[String(e[0])] = e[3] if e.size() > 3 else []
	var out: Dictionary = c.unavailable(c.club)
	var worth := players.map(func(p): return _worth(p, figures, risen))
	var pairs := []
	for i in players.size():
		if int(players[i].shirt) >= 1 and int(players[i].shirt) <= 11 or out.has(String(players[i].name)):
			continue
		for k in players.size():
			if int(players[k].shirt) < 1 or int(players[k].shirt) > 11 or out.has(String(players[k].name)) or int(players[k].position) != int(players[i].position):
				continue
			if PlayerRating.of_dict(players[i]) >= PlayerRating.of_dict(players[k]) and float(worth[i]) - float(worth[k]) >= AHEAD:
				pairs.append([float(worth[i]) - float(worth[k]), i, k])
	pairs.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and (a[1] < b[1] or (a[1] == b[1] and a[2] < b[2]))))
	var used := {}
	var found := []
	for x in pairs:
		if used.has(x[1]) or used.has(x[2]):
			continue
		used[x[1]] = true
		used[x[2]] = true
		var p: Dictionary = players[x[1]]
		var q: Dictionary = players[x[2]]
		var why := []
		if PlayerRating.of_dict(p) > PlayerRating.of_dict(q):
			why.append("THE BETTER PLAYER")
		if risen.has(String(p.name)):
			why.append("IMPROVED" + places(risen[String(p.name)]))
		if _recent(figures, p) > WELL:
			why.append("IN FORM, %s" % C26Stats.avg_text(_recent(figures, p)))
		if _recent(figures, q) > 0 and _recent(figures, q) < WELL:
			why.append("%s IS OUT OF FORM, %s" % [q.name, C26Stats.avg_text(_recent(figures, q))])
		found.append({"on": x[1], "off": x[2], "why": ", ".join(why)})
	return found


## All his changes made: each takes the other's shirt.
static func agree(c: C26Career) -> int:
	var list := changes(c)
	if list.is_empty():
		return 0
	var players: Array = C26Market._own(c, c.club).players
	for x in list:
		var p: Dictionary = players[x.on]
		var q: Dictionary = players[x.off]
		var was := [p.shirt, p.role]
		p.shirt = q.shirt
		p.role = q.role
		q.shirt = was[0]
		q.role = was[1]
	C26Market._restrength(c, c.club)
	return list.size()


## The report's rows: {text, heading} and "player", his place in the squad.
static func report(c: C26Career) -> Array:
	var rows := []
	var players: Array = C26Market.squad(c, c.club).get("players", [])
	var at := {}
	for i in players.size():
		at[String(players[i].name)] = i
	rows.append({"text": "WHO SHOULD START", "heading": true})
	var list := changes(c)
	for x in list:
		rows.append({"text": "PUT IN %s (%d) FOR %s (%d)" % [players[x.on].name, PlayerRating.of_dict(players[x.on]), players[x.off].name, PlayerRating.of_dict(players[x.off])], "player": x.on, "mine": true})
		rows.append({"text": String(x.why), "small": true})
	if list.is_empty():
		rows.append({"text": "YOUR ELEVEN IS THE ONE I'D PICK"})
	if not C26Ages.on():
		return rows
	rows.append({"text": "IMPROVED THIS SEASON", "heading": true})
	var better := _improved(c)
	for e in better:
		rows.append({"text": "%s  UP FROM %d TO %d%s" % [e[0], int(e[1]), int(e[2]), places(e[3] if e.size() > 3 else [])], "player": at[String(e[0])]})
	if better.is_empty():
		rows.append({"text": "NOBODY YET"})
	var starts := C26Ages._starts(c)
	var most := C26Ages._most(players, starts)
	var level := C26Moves.eleven_average(C26Market.squad(c, c.club))
	var before := int(c.season.s.day) < int(C26Market.WINDOWS[1][0])
	var idle := players.filter(func(p): return C26Ages.age(p) > C26Ages.RUST_AGE and C26Ages.rusty(p, starts, most, level))
	idle.sort_custom(func(a, b): return PlayerRating.of_dict(a) > PlayerRating.of_dict(b))
	if not idle.is_empty():
		rows.append({"text": "NEED GAMES, OR THEY MAY LOSE A LITTLE %s" % ("IN JANUARY" if before else "IN THE SUMMER"), "heading": true})
		for p in idle.slice(0, 6):
			rows.append({"text": "%s (%d)  STARTED %d" % [p.name, PlayerRating.of_dict(p), int(starts.get(String(p.name), 0))], "player": at[String(p.name)]})
	var boys := players.filter(func(p): return _young(p) and C26Ages.talent(String(p.name)) >= PROMISE and not C26Moves.on_loan(p))
	boys.sort_custom(func(a, b): return C26Ages.talent(String(a.name)) > C26Ages.talent(String(b.name)))
	if not boys.is_empty():
		rows.append({"text": "YOUNG, AND COULD GO FAR", "heading": true})
		for p in boys.slice(0, 5):
			var plays: bool = most > 0 and int(starts.get(String(p.name), 0)) * 2 >= most
			rows.append({"text": "%s (%d), %d  ·  %s" % [p.name, C26Ages.age(p), PlayerRating.of_dict(p), "PLAYING REGULARLY: KEEP HIM IN" if plays else "HE'D IMPROVE FASTER WITH MORE GAMES"], "player": at[String(p.name)]})
	return rows
