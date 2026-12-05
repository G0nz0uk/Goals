class_name ClubStrength
## v2 club strengths from a reference (owner, 5 Dec 2026: "you can just ask AI for answers and
## use to build"). data/club_reference.json holds another AI's predicted 2026/27 final tables
## (points by club) and some players' transfer values: opinions the owner can edit, not data.
##
## Why: the squads' skills (SWOS 0-7 scores) bunch the clubs, so the career's quick results came
## out far too even (Premier League champions 69 points, bottom 35; Man Utd level with Arsenal;
## tests/season_sim.gd). Here each listed club's quick-result strength is fitted so its expected
## points (worked out exactly from C26Season's Poisson means, no dice) match its reference
## points. The other divisions keep their order by skills (see apply_career).
##
## Used, when Settings teams/club_strengths is on (default; off gives the strengths by skills):
##  - C26Career.start: new 2026/27 careers' strengths (saved careers keep theirs);
##  - TeamCatalogue.rating: the 2026/27 teams' ratings (the listed clubs in the reference's
##    order; every team's spread wider);
##  - C26Market.value: the listed players' values.
## Played matches are not changed: the players' skills are the squads'.

const REFERENCE := "res://data/club_reference.json"

static var _ref := {}
static var _ratings := {}        # c26 file -> {team name -> rating}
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


## The reference points of a league ("Premier League", "Spain 1" ...): {club name -> points}.
static func points(league: String) -> Dictionary:
	return refs().get("leagues", {}).get(league, {}).get("points", {})


## A player's reference value, or -1.
static func player_value(name: String) -> int:
	if not enabled():
		return -1
	refs()
	return int(_values.get(name, -1))


## The target for a club by name: exact (any case), else a reference name the team list cut
## short ("Brighton & Hove Alb").
static func _target(table: Dictionary, name: String) -> float:
	var n := name.to_lower()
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
## which sets how far apart the divisions are: the median Championship club about 55% of the
## median Premier League club, League Two about 27% (a Premier League club then beats a League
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
	var table := points("Premier League")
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


# ---- the team picker ----

## RATING_SPREAD: v2's ratings (the starting eleven's skills / 2) bunch (most top-flight clubs
## 80-88), so with the reference on, every 2026/27 team's rating is spread by this power about
## RATING_ANCHOR (a typical Premier League club). Clubs the reference lists are first put in its
## order (their fitted strengths, brought back to the skills' scale).
const RATING_SPREAD := 3.0
const RATING_ANCHOR := 85.0


## A 2026/27 team's rating by its spec ("c26_w_spain_1.tms:Barcelona"), or -1 (the reference
## off, or not a 2026/27 team).
static func rating(spec: String, skills_rating: Callable) -> int:
	if not enabled() or not spec.begins_with(C26Teams.PREFIX):
		return -1
	var file := spec.get_slice(":", 0)
	if not _ratings.has(file):
		_ratings[file] = _league_ratings(file, skills_rating)
	return int(_ratings[file].get(spec.substr(file.length() + 1), -1))


static func _league_ratings(file: String, skills_rating: Callable) -> Dictionary:
	var title := ""
	for f in C26Teams.files():
		if f[0] == file:
			title = String(f[1])
	var table := {}
	for league in refs().get("leagues", {}):
		if title == league or title.begins_with(league + " 20"):   # "Premier League 2026/27"
			table = points(league)
	var teams := C26Teams.teams(file)
	var base := []
	for t in teams:
		base.append(float(skills_rating.call(t)))
	if not table.is_empty():
		var start := []
		var target := []
		for t in teams:
			start.append(100.0 * pow(team_skill(t) / C26Career.SQUAD_MID, C26Career.SQUAD_POWER))
			target.append(_target(table, t.name))
		var fitted := fit(start, target)
		var k := spread(start, fitted)
		var med_s := _median(fitted)
		var med_r := _median(base)
		for i in teams.size():
			base[i] = med_r * pow(fitted[i] / med_s, 1.0 / (C26Career.SQUAD_POWER * k))
	var out := {}
	for i in teams.size():
		out[teams[i].name] = clampi(roundi(RATING_ANCHOR * pow(base[i] / RATING_ANCHOR, RATING_SPREAD)), 1, 99)
	return out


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
static func reload() -> void:
	_ref = {}
	_values = {}
	_ratings = {}
