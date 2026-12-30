class_name ClubStrength
## v2 club strengths from a reference (owner, 5 Dec 2026: "you can just ask AI for answers and
## use to build"). data/club_reference.json holds another AI's predicted 2026/27 final tables
## (points by club) and some players' transfer values: opinions the owner can edit, not data.
##
## Why: the squads' skills (SWOS 0-7 scores) bunch the clubs, so the career's quick results came
## out far too even (First Division champions 69 points, bottom 35; Manchester Red level with North London Red;
## tests/season_sim.gd). Here each listed club's quick-result strength is fitted so its expected
## points (worked out exactly from C26Season's Poisson means, no dice) match its reference
## points. The other divisions keep their order by skills (see apply_career).
##
## Used, when Settings teams/club_strengths is on (default; off gives the strengths by skills):
##  - C26Career.start: new 2026/27 careers' strengths (saved careers keep theirs);
##  - C26Teams: the 2026/27 squads' skills set to these strengths (adjust(); owner, 6 Dec), and
##    their ratings worked out from the players (display(); TeamCatalogue.rating);
##  - C26Market.value: the listed players' values.
## Played matches use the adjusted skills.

const REFERENCE := "res://data/club_reference.json"

static var _ref := {}
static var _values := {}         # player name -> value


static func enabled() -> bool:
	return bool(Settings.get_value("teams", "club_strengths"))


static func refs() -> Dictionary:
	if _ref.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(REFERENCE)) if FileAccess.file_exists(REFERENCE) else null
		_ref = d if d is Dictionary else {"leagues": {}, "players": []}
		for p in _ref.get("players", []):
			_values[String(p.name)] = int(p.value)
	return _ref


## The reference points of a league ("First Division", "Spain 1" ...): {club name -> points}.
static func points(league: String) -> Dictionary:
	var key = C26World.CALLED.find_key(league)
	return refs().get("leagues", {}).get(league if key == null else key, {}).get("points", {})


## A player's reference value, or -1.
static func player_value(name: String) -> int:
	if not enabled():
		return -1
	refs()
	return int(_values.get(AlteredNames.of(name), -1))


## The target for a club by name: exact (any case), else a reference name the team list cut
## short (a name cut at 19 letters).
static func _target(table: Dictionary, name: String) -> float:
	var n := AlteredClubs.of(name).to_lower()
	for k in table:
		if String(k).to_lower() == n:
			return float(table[k])
	if n.length() >= 15:
		for k in table:
			if String(k).to_lower().begins_with(n):
				return float(table[k])
	return -1.0


# ---- the fit ----

## Poisson probabilities of 0..9 goals (C26Season._goals: mean clamped to 0.05-6, 9 at most).
static func _pmf(mean: float) -> PackedFloat64Array:
	var m := clampf(mean, 0.05, 6.0)
	var out := PackedFloat64Array()
	var p := exp(-m)
	var left := 1.0
	for k in 9:
		out.append(p)
		left -= p
		p *= m / (k + 1)
	out.append(maxf(left, 0.0))
	return out


## Expected points of each club over a double round robin with C26Season.quick.
static func expected_points(s: Array) -> Array:
	var n := s.size()
	var pts := []
	pts.resize(n)
	pts.fill(0.0)
	for h in n:
		for a in n:
			if h == a:
				continue
			var m := C26Season.means(s[h], s[a], false)
			var ph := _pmf(m.x)
			var pa := _pmf(m.y)
			var win := 0.0
			var draw := 0.0
			var below := 0.0   # the away side scoring fewer than i
			for i in 10:
				draw += ph[i] * pa[i]
				win += ph[i] * below
				below += pa[i]
			var lose := 1.0 - win - draw
			pts[h] += 3.0 * win + draw
			pts[a] += 3.0 * lose + draw
	return pts


## Strengths whose expected points match `target` (a club with target < 0 keeps its strength
## relative to the others), from the starting strengths `start`; median kept.
static var _fits := {}

static func fit(start: Array, target: Array) -> Array:
	var key := hash([start, target])
	if _fits.has(key):
		return _fits[key].duplicate()
	var s := _fit(start, target)
	_fits[key] = s.duplicate()
	return s


static func _fit(start: Array, target: Array) -> Array:
	var s := start.duplicate()
	var med := _median(start)
	for round in 60:
		var pts := expected_points(s)
		var worst := 0.0
		for i in s.size():
			if target[i] >= 0.0:
				s[i] *= pow(maxf(target[i], 0.5) / maxf(pts[i], 0.5), 0.8)
				worst = maxf(worst, absf(target[i] - pts[i]))
		var k := med / _median(s)
		for i in s.size():
			s[i] *= k
		if worst < 0.25:
			break
	return s


## How much wider the fitted strengths are spread than the starting ones (log standard deviations).
static func spread(start: Array, fitted: Array) -> float:
	var a := _log_sd(start)
	return _log_sd(fitted) / a if a > 0.0001 else 1.0


static func _log_sd(v: Array) -> float:
	var mean := 0.0
	for x in v:
		mean += log(maxf(x, 0.001))
	mean /= maxf(v.size(), 1)
	var sd := 0.0
	for x in v:
		sd += pow(log(maxf(x, 0.001)) - mean, 2)
	return sqrt(sd / maxf(v.size(), 1))


static func _median(v: Array) -> float:
	var c := v.duplicate()
	c.sort()
	return float(c[c.size() / 2]) if not c.is_empty() else 1.0


# ---- the 2026/27 career ----

## v2 assumptions (5 Dec, unverified against real results; change here):
## DIVISION_GAP: the strengths by skills are spread by this power about the top division's median,
## which sets how far apart the divisions are: the median Second Division club about 55% of the
## median First Division club, Fourth Division about 27% (a First Division club then beats a League
## Two club in a cup tie about nine times in ten).
const DIVISION_GAP := 3.0
## TOP_PPG: each lower division's spread is set so its best club expects this many points a
## match (real champions: about 2.0 a match in the EFL; the best club's expectation a little less).
const TOP_PPG := 1.95


## Refits a new career's strengths (C26Career.start, strengths by skills). The top division's
## listed clubs: fitted to the reference, its median kept. Every other division: its median by
## DIVISION_GAP, its clubs spread about it so the best expects TOP_PPG. `divisions`: [{name,
## teams}] as played; `feeder`: the pool below them (spread as the last division).
static func apply_career(c: C26Career, divisions: Array, feeder: Array) -> void:
	# The first division's reference (First Division, Spain 1, France 1, Italy 1; none: as it is).
	var table := points(String(divisions[0].name) if not divisions.is_empty() else "First Division")
	var top: Array = divisions[0].teams if not divisions.is_empty() else []
	if table.is_empty() or top.is_empty():
		return
	var start: Array = top.map(func(id): return float(c.strength[id]))
	var target: Array = top.map(func(id): return _target(table, String(c.clubs[id].name)))
	var fitted := fit(start, target)
	var med := _median(start)
	for i in top.size():
		c.strength[top[i]] = fitted[i]
	var e := 1.0
	for d in range(1, divisions.size() + 1):
		var ids: Array = divisions[d].teams if d < divisions.size() else feeder
		if ids.is_empty():
			continue
		var today: Array = ids.map(func(id): return float(c.strength[id]))
		var dm := _median(today)
		var new_med := med * pow(dm / med, DIVISION_GAP)
		if d < divisions.size():
			e = _spread_for(today, dm, new_med)
		for i in ids.size():
			c.strength[ids[i]] = new_med * pow(today[i] / dm, e)
	c.strength_power = C26Career.SQUAD_POWER * DIVISION_GAP


## A career in another country (19 Dec): every club on the English career's scale (c.scale), then the top division's
## listed clubs fitted to their reference points, its median kept.
const LEVEL := ["Catalonia Blue", "Madrid White"]

static func apply_world(c: C26Career, divisions: Array, squads: Dictionary) -> void:
	for d in divisions:
		for id in d.teams:
			if squads.has(id):
				c.strength[id] = C26Europe.strength_for(c.scale, C26Squads.strength(squads[id]))
	c.strength_power = C26Career.SQUAD_POWER * DIVISION_GAP
	var top: Array = divisions[0].teams if not divisions.is_empty() else []
	var table := points(String(divisions[0].name)) if not top.is_empty() else {}
	if not table.is_empty():
		var target: Array = top.map(func(id): return _target(table, String(c.clubs[id].name)))
		# The owner, 19 Dec: "Madrid White and Catalonia Blue are the best in spain": level, where the table has 90 and 96.
		var pair := top.filter(func(id): return String(c.clubs[id].name) in LEVEL)
		if pair.size() == 2:
			var a := top.find(pair[0])
			var b := top.find(pair[1])
			target[a] = (target[a] + target[b]) / 2.0
			target[b] = target[a]
		var fitted := fit(top.map(func(id): return float(c.strength[id])), target)
		for i in top.size():
			c.strength[top[i]] = fitted[i]


static var _spreads := {}

## The power e for which a division's best club, at strength m x (s / dm) ^ e, expects TOP_PPG.
static func _spread_for(today: Array, dm: float, m: float) -> float:
	var key := hash([today, m])
	if _spreads.has(key):
		return _spreads[key]
	var lo := 0.2
	var hi := 12.0
	var games := 2.0 * (today.size() - 1)
	for i in 18:
		var e := (lo + hi) / 2.0
		var pts := expected_points(today.map(func(x): return m * pow(x / dm, e)))
		if pts.max() / games < TOP_PPG:
			lo = e
		else:
			hi = e
	_spreads[key] = (lo + hi) / 2.0
	return _spreads[key]


# ---- the 2026/27 teams' skills and ratings ----

## Owner, 6 Dec: "do their players stats match these teams ratings, make sure they do". The
## players' skills are set so each club's starting eleven matches its strength (adjust(), when
## C26Teams loads the lists), and a 2026/27 team's rating is worked out from its players
## (display()), so the two always agree, the team editor's changes included. Played matches use
## the same skills.
##
## RATING_SPREAD: the eleven's mean skill / 2 bunches (most top-flight clubs 80-88), so the rating
## shown is that mean spread by this power about RATING_ANCHOR (a typical First Division club).
## The order is the skills' order. Targets, in the skills' scale:
##  - leagues with reference points: fitted to them (their median kept);
##  - europe_elo's clubs: rating ELO_RATING[0] for ELO[0] up to ELO_RATING[1] for ELO[1];
##  - every other club in a 2026/27 club list: rating OTHERS_MAX at most;
##  - otherwise their own skills.
## National teams (owner, 12 Dec: "Portugal have a score of 90, this is not realistic", the World
## Cup's favourites all European): every nation in fifa_ranking (all 211, 25 Nov 2026) gets
## FIFA_RATING for FIFA_TOP points (Spain's) and a point less per FIFA_PER_POINT points; a nation
## not in it keeps its own. With the player file too (NATIONS_BLEND, all the way: the owner wants the
## ranking's order; the file still sets who is best in each squad).
## Every player's skills are scaled by one factor per club (clamped 0-200). fastest's players
## then get their pace (TOP_PACE for the fastest, a point less per 0.1 km/h) and the rest of
## that list is held below them; the other skills are scaled again to keep the target.
const RATING_SPREAD := 3.0
const RATING_ANCHOR := 85.0
const ELO := [1853.0, 2043.0]
const ELO_RATING := [85.0, 96.0]
const OTHERS_MAX := 84.0
const ELO_BLEND := 0.5           # with the player file: how far ClubElo moves its clubs (owner, 6 Dec: "that top 10 looks good")
const FIFA_TOP := 2004.0       # the 1st's points (Spain, 25 Nov 2026)
const FIFA_RATING := 90.0
const NATIONS_BLEND := 1.0
const FIFA_PER_POINT := 30.0   # ranking points per rating point: Uruguay (1644) 78, Qatar (1409) 70
const TOP_PACE := 36.21          # km/h given pace 200
const TOP_PACE_VALUE := 200


## A 2026/27 team's rating, from its players.
static func display(t: TeamFile.Team) -> int:
	return clampi(roundi(RATING_ANCHOR * pow(skills_mean(t) / RATING_ANCHOR, RATING_SPREAD)), 1, 99)


## The starting eleven's mean skill / 2 (keepers by keeping, the others by their seven outfield
## skills' mean), unrounded.
static func skills_mean(t: TeamFile.Team) -> float:
	var total := 0.0
	var n := 0
	for p in t.players:
		if p.shirt < 1 or p.shirt > 11 or p.skills.size() < 8:
			continue
		if p.position == 0:
			total += p.skills[7]
		else:
			var s := 0
			for k in 7:
				s += p.skills[k]
			total += s / 7.0
		n += 1
	return total / maxf(n, 1) / 2.0


## The skills' mean for a rating shown.
static func _mean_for(rating: float) -> float:
	return RATING_ANCHOR * pow(rating / RATING_ANCHOR, 1.0 / RATING_SPREAD)


## Each team's target mean (index -> float) in a list.
static func targets(title: String, teams: Array, file_used := false) -> Dictionary:
	var out := {}
	if title.contains(" Nations"):
		var ranked: Dictionary = refs().get("fifa_ranking", {}).get("points", {})
		if ranked.is_empty():
			return out
		for i in teams.size():
			var pts := _target(ranked, teams[i].name)
			if pts <= 0.0:
				continue
			var want := _mean_for(clampf(FIFA_RATING - (FIFA_TOP - pts) / FIFA_PER_POINT, 1.0, 99.0))
			out[i] = lerpf(skills_mean(teams[i]), want, NATIONS_BLEND) if file_used else want
		return out
	if file_used:
		# The player file sets the players: ClubElo only pulls its clubs ELO_BLEND of the way to
		# its order; no predicted tables, no cap.
		var clubs: Dictionary = refs().get("europe_elo", {}).get("clubs", {})
		for i in teams.size():
			var e := _target(clubs, teams[i].name)
			if e > 0.0:
				var r: float = ELO_RATING[0] + (e - ELO[0]) / (ELO[1] - ELO[0]) * (ELO_RATING[1] - ELO_RATING[0])
				out[i] = lerpf(skills_mean(teams[i]), _mean_for(r), ELO_BLEND)
		return out
	var table := {}
	for league in refs().get("leagues", {}):
		if title == league or title.begins_with(league + " 20"):   # "First Division 2026/27"
			table = points(league)
	if not table.is_empty():
		var start := []
		var target := []
		var base := []
		for t in teams:
			start.append(100.0 * pow(team_skill(t) / C26Career.SQUAD_MID, C26Career.SQUAD_POWER))
			target.append(_target(table, t.name))
			base.append(skills_mean(t))
		var fitted := fit(start, target)
		var k := spread(start, fitted)
		var med_s := _median(fitted)
		var med_r := _median(base)
		for i in teams.size():
			out[i] = med_r * pow(fitted[i] / med_s, 1.0 / (C26Career.SQUAD_POWER * k))
	var elo: Dictionary = refs().get("europe_elo", {}).get("clubs", {})
	if not elo.is_empty():
		var cap := _mean_for(OTHERS_MAX)
		for i in teams.size():
			var e := _target(elo, teams[i].name)
			if e > 0.0:
				var r: float = ELO_RATING[0] + (e - ELO[0]) / (ELO[1] - ELO[0]) * (ELO_RATING[1] - ELO_RATING[0])
				out[i] = _mean_for(r)
			elif float(out.get(i, skills_mean(teams[i]))) > cap:
				out[i] = cap
	return out


## Sets the list's players' skills: from the owner's player file (PlayerFile) where it has them; then,
## with the reference on, the clubs' targets, the named players' ratings (player_ratings) and the
## fastest players' pace.
static func adjust(title: String, teams: Array) -> void:
	var file_used := PlayerFile.apply(teams, title.contains(" Nations")) > 0
	if not enabled():
		return
	var want := targets(title, teams, file_used)
	for i in want:
		_scale(teams[i], float(want[i]), range(8))
	var named := _stars(teams)
	_fastest(title, teams, file_used, want)
	_cap(teams, named, want, title.contains(" Nations"))


## player_ratings (owner, 6 Dec: his lists of the world's best players, their market values, Harry
## Hano's Ballon d'Or): each named player at his club gets the rating given, his skills that the
## rating weighs scaled to it (PlayerRating). Names and clubs as the 2026/27 lists write them.
static func _stars(teams: Array) -> Dictionary:
	var rated := {}
	var table: Array = refs().get("player_ratings", {}).get("players", [])
	if table.is_empty():
		return rated
	var by_name := {}
	for e in table:
		by_name[String(e.name)] = e
	for t in teams:
		for p in t.players:
			var e = by_name.get(AlteredNames.of(p.name))
			if e == null or (String(e.get("club", "")) != "" and String(e.club).to_lower() != AlteredClubs.of(t.name).to_lower()):
				continue
			rate(p, float(e.rating))
			rated[p] = true
	return rated


## v2 (owner, 7 Dec, for 1.2.3: Derbyshire White had two players over 80 worth over GBP 100m; "80+ are
## top players, not lower league ... top leagues 70s/80s, the best in the world 90+"): no player
## stands more than a margin above his club's eleven, the margin growing with the club's level:
## CAP_BASE + CAP_SLOPE x (eleven's overall - 60), from CAP_MIN to CAP_MAX. A club of 70 (the
## Second Division's middle) gets 8, so 78 at most; 62 (Fourth Division) 5, 67; 78 (a First Division
## side) 12, 90; 83 (the best) 14.5, 97. Players over it have their weighted skills scaled down
## to it (rate). The player file's own ratings, and the players named in player_ratings, stand.
## Then each club's eleven is put back on its target. v2 figures, unverified: chosen so the
## lists without a player file look like the lists with the owner's (7 Dec: a lower-league club's
## best about 8-10 above its eleven).
const CAP_BASE := 3.0
const CAP_SLOPE := 0.5
const CAP_MIN := 5.0
const CAP_MAX := 16.0


## And no player above his division's ceiling: the list's average eleven plus DIV_MARGIN, which
## grows from DIV_MIN (a list averaging 72 or less) by 1 a point to DIV_MAX: the Second Division
## (about 70) 80 at most, Third Division 74, Fourth Division 70; the top leagues (77-78) 92-93, so the
## world's best keep their 90+. v2 figures, unverified.
const DIV_MIN := 10.0
const DIV_MAX := 16.0


static func cap_for(eleven: float, division := 99.0) -> float:
	var club := eleven + clampf(CAP_BASE + CAP_SLOPE * (eleven - 60.0), CAP_MIN, CAP_MAX)
	return minf(club, division + clampf(DIV_MIN + (division - 72.0), DIV_MIN, DIV_MAX))


## A rating eased below the ceiling: unchanged up to SOFT under it, then each point above that
## counts for less, so a squad keeps its order and spread instead of piling up at the ceiling
## (first version, 7 Dec: four Derby players at exactly 80).
const SOFT := 8.0


static func ease_down(rating: float, ceiling: float) -> float:
	var start := ceiling - SOFT
	if rating <= start:
		return rating
	return start + SOFT * (1.0 - exp(-(rating - start) / SOFT))


## nations: a confederation's list is no division, so no division ceiling (12 Dec: it held
## Iran, Japan and the rest of Asia's best down to Asia's average).
static func _cap(teams: Array, named: Dictionary, want: Dictionary, nations := false) -> void:
	var division := 99.0
	if not nations:
		division = 0.0
		for t in teams:
			division += PlayerRating.team_overall(t)
		division /= maxf(teams.size(), 1)
	for i in teams.size():
		var t: TeamFile.Team = teams[i]
		# Putting the eleven back on its target lifts the capped players again: a few rounds,
		# then a last cap that stands (the eleven then a touch under its target).
		for round in 4:
			var top := cap_for(float(PlayerRating.team_overall(t)), division)
			var changed := false
			for p in t.players:
				if p.overall > 0 or named.has(p) or p.skills.size() < 8:
					continue
				var now := PlayerRating.exact(p.skills, p.position)
				var eased := ease_down(now, top)
				if now > eased + 0.5:
					rate(p, eased)
					changed = true
			if not changed or round == 3 or not want.has(i):
				break
			_scale(t, float(want[i]), range(8))


## Scales a player's weighted skills so PlayerRating gives him `rating` (as near as 0-200 allows).
static func rate(p: TeamFile.Player, rating: float) -> void:
	p.overall = 0   # the rating given here stands, in place of the player file's
	var w: Array = PlayerRating.WEIGHTS[clampi(p.position, 0, 3)]
	for attempt in 6:
		var now := PlayerRating.exact(p.skills, p.position)
		if absf(now - rating) < 0.3:
			return
		var weighted := now - float(w[8])
		if weighted <= 0.0:
			return
		var f := (rating - float(w[8])) / weighted
		for k in 8:
			if float(w[k]) > 0.0:
				p.skills[k] = clampi(roundi(p.skills[k] * f), 1, TeamFile.SKILL_MAX)


## fastest: the listed players' pace from their top speed. Without the player file every other
## player of that list is held below them (6 Dec, first version); with it, the file's sprint
## speeds stand and a listed player only gets faster.
static func _fastest(title: String, teams: Array, file_used: bool, want: Dictionary) -> void:
	var fast: Dictionary = refs().get("fastest", {})
	if String(fast.get("list", "")) != title or fast.get("players", []).is_empty():
		return
	var pace := {}   # "club|name" -> pace
	var slowest := TOP_PACE_VALUE
	for f in fast.players:
		var v := clampi(TOP_PACE_VALUE - roundi((TOP_PACE - float(f.kmh)) * 10.0), 1, TeamFile.SKILL_MAX)
		var key := "%s|%s" % [String(f.club).to_lower(), String(f.name)]
		pace[key] = maxi(v, int(pace.get(key, 0)))
		slowest = mini(slowest, v)
	for i in teams.size():
		var t: TeamFile.Team = teams[i]
		var before := skills_mean(t)
		for p in t.players:
			var key := "%s|%s" % [AlteredClubs.of(t.name).to_lower(), AlteredNames.of(p.name)]
			if pace.has(key):
				p.skills[0] = maxi(pace[key], p.skills[0]) if file_used else pace[key]
			elif not file_used and p.skills[0] >= slowest:
				p.skills[0] = slowest - 1
		if not file_used:
			_scale(t, float(want.get(i, before)), range(1, 8))


## Scales the given skills of every player so the eleven's mean comes to `target`.
static func _scale(t: TeamFile.Team, target: float, which: Array) -> void:
	for attempt in 4:   # again for what the clamping and rounding lost
		var now := skills_mean(t)
		if now <= 0.0 or absf(now - target) < 0.05:
			return
		# Only the skills changed move the mean: the factor on them alone.
		var moving := 0.0
		var n := 0
		for p in t.players:
			if p.shirt < 1 or p.shirt > 11 or p.skills.size() < 8:
				continue
			n += 1
			if p.position == 0:
				moving += p.skills[7] if which.has(7) else 0.0
			else:
				var s := 0.0
				for k in 7:
					if which.has(k):
						s += p.skills[k]
				moving += s / 7.0
		moving = moving / maxf(n, 1) / 2.0
		if moving <= 0.0:
			return
		var f := (moving + target - now) / moving
		for p in t.players:
			for k in which:
				if k < p.skills.size():
					p.skills[k] = clampi(roundi(p.skills[k] * f), 0, TeamFile.SKILL_MAX)


## C26Squads.strength for a team file's team.
static func team_skill(t: TeamFile.Team) -> float:
	var total := 0.0
	for p in t.players:
		if p.shirt < 1 or p.shirt > 11 or p.skills.size() < 8:
			continue
		for k in 7:
			total += float(p.skills[k])
		total += float(p.skills[7]) if p.position == 0 else 0.0
	return total / 120.0


## Forgets the ratings (after the setting or the reference changes).
static func reread() -> void:
	_ref = {}
	_values = {}
	C26Teams.reread()
