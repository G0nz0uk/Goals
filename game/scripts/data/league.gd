class_name League
extends RefCounted
## A Goal! League competition (main menu LEAGUE): the teams, the DESIGN LEAGUE settings, the
## fixtures and their results. The table columns and words are the original's (text.eng
## LeagueCup); v2 parts, not traced in the original code:
##  - fixture order: a round robin (circle method; its first round matches the recording),
##    repeated "number of plays" times with home and away swapped each time;
##  - table order: points, then goal difference, then goals scored, then the order of entry;
##  - computer v computer matches (and SKIP) get the original's result for two computer teams
##    (quick_result, OriginalQuickResult; traced 2 Dec) instead of being played out.
## The current league is kept in user://league_current.json; SAVE writes league_saved.json,
## which LOAD reads.

## Overridable so tests never touch the player's leagues.
static var CURRENT := "user://league_current.json"
static var SAVED := "user://league_saved.json"
const MAX_TEAMS := 20      # v2 limit (owner, 5 Dec: "up to 20 teams"; the original's isn't traced)

var name := "THE GOAL! LEAGUE"
var teams: Array = []      # [{spec, name, human}]
var plays := 2
var win_points := 3
var computer_level := 0    # DESIGN LEAGUE levels NOVICE..ACE: team speeds in play (main.gd _play_league_match)
var human_level := 2
var levels := MatchLevels.UNSET.duplicate()   # v2 (28 Dec): its own computer and keeper level, hard to easy (MatchLevels)
var fixtures: Array = []   # [{home, away, played, home_goals, away_goals}]
var last_result := ""
var last_details := {}     # v2: the last match's goals, cards and MOTM (MatchDetails)
var stats := {}            # v2: the scorers' and cards' tables (MatchDetails.tally)
## v2 (28 Dec, CountryComps): a country's own league, season after season; country "" for a league made up of chosen teams.
var country := ""
var division := 0          # of the ladder, 0 the top
var ladder: Array = []     # every division: [{title, teams: [{spec, name, human}]}]
var moves: Array = []      # clubs changing places between each two of them
var season := 1
var draw_seed := 0
var honours: Array = []    # seasons past: [{season, title, champion, place}]


static func matches_per_team(team_count: int, play_count: int) -> int:
	return maxi(team_count - 1, 0) * play_count


func make_fixtures() -> void:
	fixtures.clear()
	# Arranged so the first round pairs teams 1 v 2, 4 v 3 (session 3 frames 750/850: ENGLAND V
	# DENMARK, then R.C.S. V CYPRUS for teams entered England, Denmark, Cyprus, R.C.S.).
	var ids: Array = range(teams.size())
	if ids.size() % 2 == 1:
		ids.append(-1)   # a bye each round
	var rest := ids.slice(1)
	rest.reverse()
	ids = [ids[0]] + rest
	var n := ids.size()
	var rounds: Array = []
	for r in n - 1:
		var games := []
		for i in n / 2:
			var a: int = ids[i]
			var b: int = ids[n - 1 - i]
			if a < 0 or b < 0:
				continue
			games.append([a, b] if r % 2 == 0 else [b, a])
		rounds.append(games)
		ids.insert(1, ids.pop_back())   # rotate, the first stays put
	for p in plays:
		for games in rounds:
			for g in games:
				var home: int = g[0] if p % 2 == 0 else g[1]
				var away: int = g[1] if p % 2 == 0 else g[0]
				fixtures.append({"home": home, "away": away, "played": false, "home_goals": 0, "away_goals": 0})


## The next fixture to play, or -1 when the league is complete.
func next_index() -> int:
	for i in fixtures.size():
		if not fixtures[i].played:
			return i
	return -1


func completed() -> bool:
	return next_index() < 0 and not fixtures.is_empty()


## The round of fixture i (a team plays once in each).
func round_of(i: int) -> int:
	@warning_ignore("integer_division")
	return i / maxi(teams.size() / 2, 1)


## The next fixture with a human team, or -1.
func next_human() -> int:
	for i in fixtures.size():
		if not fixtures[i].played and human_in(i):
			return i
	return -1


## Quick results for every match before fixture `to` (-1: to the end). How many.
func play_to(to: int, rng: RandomNumberGenerator) -> int:
	var n := 0
	for i in (fixtures.size() if to < 0 else to):
		if not fixtures[i].played:
			var r := quick_result(i, rng)
			record(i, r.x, r.y)
			n += 1
	return n


## The rest of the round your last match was in, so that everybody in the table has played as many (a country's league).
func finish_round(rng: RandomNumberGenerator) -> int:
	var next := next_human()
	@warning_ignore("integer_division")
	return play_to(round_of(next) * (teams.size() / 2) if next >= 0 else -1, rng)


## The human team's place in the table, 0 for none.
func place_of_human() -> int:
	var rows := table()
	for i in rows.size():
		if bool(teams[rows[i].team].human):
			return i + 1
	return 0


## "up" or "down" for a place in the table (0 the top) in a country's league, "" for neither.
func zone(place: int) -> String:
	if country == "":
		return ""
	if place == 0 if division == 0 else place < int(moves[division - 1]):
		return "up"
	return "down" if division < moves.size() and place >= teams.size() - int(moves[division]) else ""


func team_name(i: int) -> String:
	return String(teams[i].name).to_upper() if i >= 0 and i < teams.size() else "?"


func fixture_text(i: int) -> String:
	if i < 0 or i >= fixtures.size():
		return ""
	return "%s V %s" % [team_name(fixtures[i].home), team_name(fixtures[i].away)]


func human_in(i: int) -> bool:
	return bool(teams[fixtures[i].home].human) or bool(teams[fixtures[i].away].human)


## details: the match's goals, cards and MOTM (MatchDetails.from_flow); a quick result's are made up.
func record(i: int, home_goals: int, away_goals: int, details := {}) -> void:
	var f: Dictionary = fixtures[i]
	f.played = true
	f.home_goals = home_goals
	f.away_goals = away_goals
	last_result = "%s %d %s %d" % [team_name(f.home), home_goals, team_name(f.away), away_goals]
	if details.is_empty():
		details = MatchDetails.made_up(String(teams[f.home].spec), String(teams[f.away].spec), home_goals, away_goals, [], i)
	f.details = details
	last_details = details
	MatchDetails.tally(stats, details, team_name(f.home), team_name(f.away))


## v2 stand-in for a match nobody plays: goals drawn from each side's attacking strength
## against the other's defence (team file skills), with a small home advantage.
## The original's computer v computer result (OriginalQuickResult, SR $10460, traced 2 Dec):
## every player's pace, stamina, passing, shooting and tackling and the keepers' keeping count;
## the match length is the Options one. (Before 2 Dec, v2's own guess from the skills' total.)
func quick_result(i: int, rng: RandomNumberGenerator, neutral := false) -> Vector2i:
	var f: Dictionary = fixtures[i]
	var h := _figures(teams[f.home].spec)
	var a := _figures(teams[f.away].spec)
	last_means = Vector2.ZERO
	if v2_results() and not h.is_empty() and not a.is_empty():
		last_means = v2_means(_rating(h), _rating(a), neutral)
		return Vector2i(_goals(last_means.x, rng), _goals(last_means.y, rng))
	if h.is_empty() or a.is_empty():
		var sh := _strength(teams[f.home].spec)
		var sa := _strength(teams[f.away].spec)
		return Vector2i(_goals(1.45 * sh / maxf(sa, 1.0), rng), _goals(1.15 * sa / maxf(sh, 1.0), rng))
	var d := MatchFlow.durations()
	var half: int = int(d[clampi(OriginalAssets.match_length(), 0, 4)]) if d.size() == 5 else 15000
	return OriginalQuickResult.play(h, a, half, OriginalQuickResult.generator(rng))


## A result for a division nobody looks at (CountryComps): v2's way whatever the option, 2,000 of them at once and the original's
## takes a millisecond each.
func unseen_result(i: int, rng: RandomNumberGenerator) -> Vector2i:
	var h := _figures(teams[fixtures[i].home].spec)
	var a := _figures(teams[fixtures[i].away].spec)
	if h.is_empty() or a.is_empty():
		return quick_result(i, rng)
	var means := v2_means(_rating(h), _rating(a), false)
	return Vector2i(_goals(means.x, rng), _goals(means.y, rng))


## v2 results (Settings teams/quick_results "v2"; owner, 6 Dec). The original's (above) has no
## home advantage and every attack is a coin-flip against the keeper, so upsets and big scores
## come often. v2's: each side's expected goals from the two teams' ratings (the original's own
## rating, OriginalQuickResult.rating, from every outfield player's skills), the ratio raised to
## V2_SPREAD so the stronger side is favoured more, a home advantage (none at a neutral ground:
## International), and a little for a weak or strong keeper; goals then drawn from those means.
## All v2 figures (unverified, chosen to look like today's football: about 2.6 goals a game).
const V2_GOALS := 1.3        # each side's expected goals when the teams are equal, at a neutral ground
const V2_SPREAD := 1.2       # how much the ratings' ratio counts (1: in proportion)
const V2_HOME := 1.15        # the home side's goals at its own ground
const V2_AWAY := 0.9         # the away side's
const V2_KEEPER := 92        # a keeper's keeping that changes nothing; 1.5% more goals a point below

## The last v2 result's means (Vector2.ZERO after an original one): extra time uses a third.
var last_means := Vector2.ZERO


static func v2_results() -> bool:
	return str(Settings.get_value("teams", "quick_results")) == "v2"


static func v2_means(home: Dictionary, away: Dictionary, neutral: bool) -> Vector2:
	var ratio := pow(maxf(float(home.rating), 1.0) / maxf(float(away.rating), 1.0), V2_SPREAD)
	var keep := func(k: int) -> float: return clampf(1.0 + (V2_KEEPER - k) * 0.015, 0.85, 1.2)
	var hm: float = V2_GOALS * ratio * (1.0 if neutral else V2_HOME) * keep.call(int(away.keeper))
	var am: float = V2_GOALS / ratio * (1.0 if neutral else V2_AWAY) * keep.call(int(home.keeper))
	return Vector2(clampf(hm, 0.15, 4.5), clampf(am, 0.15, 4.5))


## Its rating for v2_means, worked out once.
static func _rating(of: Dictionary) -> Dictionary:
	if not of.has("quick"):
		of.quick = OriginalQuickResult.rating(of)
	return of.quick


## A team's figures at the original's computer-match speed, kept for the session.
static var figures := {}
static func _figures(spec: String) -> Dictionary:
	if not figures.has(spec) and spec.get_slice(":", 0).ends_with(".tms"):   # its whole file at once: one by one took 30 ms a team
		var file := spec.get_slice(":", 0)
		var edited := Teams.load_file(file)
		var originals := Teams.original(file)
		for i in edited.size():
			var one: TeamFile.Team = edited[i]
			if not figures.has("%s:%s" % [file, originals[i].name]):
				figures["%s:%s" % [file, originals[i].name]] = OriginalAssets.sample_from(one, OriginalQuickResult.SPEED) if one.lineup().size() == 11 else {}
	if not figures.has(spec):
		var t: TeamFile.Team = Teams.find(spec)
		figures[spec] = OriginalAssets.sample_from(t, OriginalQuickResult.SPEED) if t != null and t.lineup().size() == 11 else {}
	return figures[spec]


## Kept per team for the session (a season resolves hundreds of fixtures); Teams.write()
## clears it when the player's edits change.
static var strengths := {}
static func _strength(spec: String) -> float:
	if strengths.has(spec):
		return strengths[spec]
	var t: TeamFile.Team = Teams.find(spec)
	var total := 100.0
	if t != null:
		total = 0.0
		for p in t.lineup():
			for s in p.skills:
				total += float(s)
		total = maxf(total, 1.0)
	strengths[spec] = total
	return total


static func _goals(mean: float, rng: RandomNumberGenerator) -> int:
	# Poisson draw (Knuth), capped.
	var limit := exp(-clampf(mean, 0.1, 6.0))
	var k := 0
	var p := 1.0
	while true:
		p *= rng.randf()
		if p <= limit or k >= 9:
			break
		k += 1
	return k


## Table rows: {team, name, p, w, d, l, gf, ga, pts, form}, best first (form: C26Table.rows).
func table() -> Array:
	var rows := []
	for i in teams.size():
		rows.append({"team": i, "name": team_name(i), "p": 0, "w": 0, "d": 0, "l": 0, "gf": 0, "ga": 0, "pts": 0, "form": []})
	for f in fixtures:
		if not f.played:
			continue
		var h: Dictionary = rows[f.home]
		var a: Dictionary = rows[f.away]
		h.p += 1
		a.p += 1
		h.gf += f.home_goals
		h.ga += f.away_goals
		a.gf += f.away_goals
		a.ga += f.home_goals
		h.form.append("W" if f.home_goals > f.away_goals else ("D" if f.home_goals == f.away_goals else "L"))
		a.form.append("W" if f.away_goals > f.home_goals else ("D" if f.home_goals == f.away_goals else "L"))
		if f.home_goals > f.away_goals:
			h.w += 1
			a.l += 1
			h.pts += win_points
		elif f.home_goals < f.away_goals:
			a.w += 1
			h.l += 1
			a.pts += win_points
		else:
			h.d += 1
			a.d += 1
			h.pts += 1
			a.pts += 1
	for r in rows:
		r.form = r.form.slice(-C26Table.FORM)
	rows.sort_custom(func(x, y):
		if x.pts != y.pts: return x.pts > y.pts
		if x.gf - x.ga != y.gf - y.ga: return x.gf - x.ga > y.gf - y.ga
		if x.gf != y.gf: return x.gf > y.gf
		return x.team < y.team)
	return rows


## RESTART: the same league from the first fixture.
func restart() -> void:
	for f in fixtures:
		f.played = false
		f.home_goals = 0
		f.away_goals = 0
		f.erase("details")
	last_result = ""
	last_details = {}
	stats = {}


func to_dict() -> Dictionary:
	return {"name": name, "names": AlteredClubs.NAMES, "teams": teams, "plays": plays, "win_points": win_points, "computer_level": computer_level, "levels": levels,
		"human_level": human_level, "fixtures": fixtures, "last_result": last_result, "last_details": last_details, "stats": stats}.merged(
		{"country": country, "division": division, "ladder": ladder, "moves": moves, "season": season, "seed": draw_seed, "honours": honours} if country != "" else {})


static func from_dict(d: Dictionary) -> League:
	var l := League.new()
	l.name = d.get("name", l.name)
	l.teams = d.get("teams", [])
	l.plays = int(d.get("plays", 2))
	l.win_points = int(d.get("win_points", 3))
	l.computer_level = int(d.get("computer_level", 0))
	l.human_level = int(d.get("human_level", 2))
	l.levels = MatchLevels.read(d.get("levels"))
	l.country = String(d.get("country", ""))
	l.division = int(d.get("division", 0))
	l.ladder = d.get("ladder", [])
	l.moves = (d.get("moves", []) as Array).map(func(x): return int(x))
	l.season = int(d.get("season", 1))
	l.draw_seed = int(d.get("seed", 0))
	l.honours = d.get("honours", [])
	l.last_result = d.get("last_result", "")
	l.last_details = _ints(d.get("last_details", {}))
	l.stats = League._counts(d.get("stats", {}))
	for f in d.get("fixtures", []):
		var x := {"home": int(f.home), "away": int(f.away), "played": bool(f.played),
			"home_goals": int(f.home_goals), "away_goals": int(f.away_goals)}
		if f.has("details"):
			x.details = _ints(f.details)
		l.fixtures.append(x)
	# A league saved before v2 kept match details (before 6 Dec): made up as a quick result's.
	for i in l.fixtures.size():
		var fx: Dictionary = l.fixtures[i]
		if fx.played and not fx.has("details"):
			fx.details = MatchDetails.made_up(String(l.teams[fx.home].spec), String(l.teams[fx.away].spec), int(fx.home_goals), int(fx.away_goals), [], i)
			MatchDetails.tally(l.stats, fx.details, l.team_name(fx.home), l.team_name(fx.away))
	return l


static func _counts(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[k] = {}
		for key in d[k]:
			out[k][String(key)] = int(d[k][key])
	return out


## JSON gives numbers back as floats: the details' sides and minutes as ints again.
static func _ints(d: Dictionary) -> Dictionary:
	var out := {"goals": [], "cards": [], "motm": []}
	for g in d.get("goals", []):
		out.goals.append([int(g[0]), String(g[1]), int(g[2]), int(g[3]), bool(g[4])] + ([bool(g[5])] if g.size() > 5 else []))
	for c in d.get("cards", []):
		out.cards.append([int(c[0]), String(c[1]), int(c[2]), bool(c[3])])
	var m: Array = d.get("motm", [])
	if m.size() == 2:
		out.motm = [int(m[0]), String(m[1])]
	if d.has("injuries"):   # a match played; they were lost on loading until 20 Dec
		out.injuries = d.injuries.map(func(e): return [int(e[0]), String(e[1]), bool(e[2])])
	return out if not d.is_empty() else {}


func save(path := "") -> bool:
	if path == "":
		path = CURRENT
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	return true


static func load_from(path := "") -> League:
	if path == "":
		path = CURRENT
	if not FileAccess.file_exists(path):
		return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return from_dict(AlteredClubs.saved(d)) if d is Dictionary else null
