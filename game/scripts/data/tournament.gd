class_name Tournament
extends RefCounted
## v2 International section (owner, 6 Dec: "is there the World Finals and also European Finals for the
## International teams? ... if not add an international section"). Not in the original.
## A tournament of national teams (the OpenSWOS nations, C26Teams.NATIONS) as today's:
##   World Finals                 48 teams, 12 groups of 4; the top two and the 8 best third-placed
##                             teams go into a round of 32; a third-place match; the final.
##   European Finals     24 teams, 6 groups of 4; the top two and the 4 best third-placed
##                             teams go into a round of 16; no third-place match.
##   African Finals     24 teams, as the European Finals but with a third-place match (owner, 18 Dec:
##                             "add the African nations as an international tournament").
##   Nations Series            54 teams (owner, 23 Dec: "adding this international tournament as well"): the 2026/27 groups
##                             and order of matches, home and away; then two-legged play-offs between the leagues and
##                             League A's two-legged quarter-finals, semi-finals, third place, final. See NATIONS_GROUPS.
## Injuries and bans carry over to the next matches (owner, 18 Dec: "player got injured in the
## game ... but he was available for the next game"): see _after_match.
## Group matches: 3 points a win; ties split by points, goal difference, goals scored, then name
## (the real tie-breakers' head-to-head and fair play aren't used: v2 simplification). Knockout
## matches: extra time then penalties. The draw: teams in pots by strength (League._strength),
## one from each pot to a group; the knockout bracket pairs the best qualifiers with the worst
## (seeded order, same-group pairs avoided in the first round). Both are v2's, not FIFA's or
## UEFA's allocation tables (unverified simplifications). Fixtures: {home, away, stage, group,
## slot, played, hg, ag, et, pens, details}; the first-named team is "home" (neutral grounds).

static var CURRENT := "user://intl_current.json"

const KINDS := {
	"world": {"name": "WORLD FINALS", "teams": 48, "groups": 12, "thirds": 8, "third_place": true},
	"euro": {"name": "EUROPEAN FINALS", "teams": 24, "groups": 6, "thirds": 4, "third_place": false, "conf": "UEFA"},
	"africa": {"name": "AFRICAN FINALS", "teams": 24, "groups": 6, "thirds": 4, "third_place": true, "conf": "CAF"},
	"nations": {"name": "NATIONS SERIES", "teams": 54, "groups": 14, "thirds": 0, "third_place": true, "conf": "UEFA"},
}
## The Nations Series of 2026/27: each group's name, its teams (UEFA's order) and its matches, two a matchday (one in
## League D's groups of three): home and away by their place in the list. From the official list of 12 February 2026
## (rfef.es, "unl_2627_-_league_phase_fixture_list_per_matchday.pdf"; the places then open, as the owner's list has them).
const NATIONS_GROUPS := [
	["A1", ["France", "Italy", "Belgium", "Turkey"], "12 30 20 31 23 01 02 13 32 10 21 03"],
	["A2", ["Germany", "Netherlands", "Serbia", "Greece"], "10 23 21 03 02 31 30 12 13 20 01 32"],
	["A3", ["Spain", "Croatia", "England", "Czechia"], "31 20 32 01 12 03 10 23 30 21 13 02"],
	["A4", ["Portugal", "Denmark", "Norway", "Wales"], "21 03 13 20 10 32 02 31 23 01 12 30"],
	["B1", ["Scotland", "Switzerland", "Slovenia", "North Macedonia"], "20 31 01 23 30 12 02 13 03 21 32 10"],
	["B2", ["Hungary", "Ukraine", "Georgia", "Northern Ireland"], "23 01 21 30 02 13 32 10 20 31 03 12"],
	["B3", ["Israel", "Austria", "Rep. of Ireland", "Kosovo"], "10 32 13 02 03 21 31 20 30 12 01 23"],
	["B4", ["Poland", "Bosnia-Herzegovina", "Romania", "Sweden"], "01 32 21 30 13 02 10 23 20 31 12 03"],
	["C1", ["Albania", "Finland", "Belarus", "San Marino"], "31 02 12 30 10 23 03 21 01 32 20 13"],
	["C2", ["Montenegro", "Armenia", "Cyprus", "Latvia"], "13 02 10 32 21 30 23 01 12 03 20 31"],
	["C3", ["Kazakhstan", "Slovakia", "Faroe Islands", "Moldova"], "20 13 32 10 03 21 02 31 30 12 23 01"],
	["C4", ["Iceland", "Bulgaria", "Estonia", "Luxembourg"], "13 02 12 30 23 01 20 31 10 32 21 03"],
	["D1", ["Gibraltar", "Malta", "Andorra"], "21 02 10 12 20 01"],
	["D2", ["Lithuania", "Azerbaijan", "Liechtenstein"], "20 01 12 10 21 02"]]
const LEAGUES := "ABCD"
## From 2028/29 (UEFA, 2026: three leagues of 18 in groups of six; six matches, one opponent met twice): a group's matches,
## three a matchday, by the teams' places in the draw; three at home and three away each. The order, and who goes up,
## down and through (zone), are v2's: UEFA hadn't said by December 2026.
const SIXES := "05 14 23 01 42 53 20 51 34 30 12 45 04 13 25 50 41 32"
const STAGE_NAMES := {"posf": "PLAY-OFF SEMI-FINALS", "pofi": "PLAY-OFF FINALS", "po": "PLAY-OFFS", "group": "GROUP STAGE", "r32": "ROUND OF 32", "r16": "ROUND OF 16", "qf": "QUARTER-FINALS",
	"sf": "SEMI-FINALS", "third": "THIRD-PLACE MATCH", "final": "FINAL"}
const GROUP_LETTERS := "ABCDEFGHIJKL"
## Confederations by the nations' list (C26Teams.NATIONS titles).
const CONFEDERATION := {"European Nations": "UEFA", "African Nations": "CAF", "Asian Nations": "AFC",
	"North American Nations": "CONCACAF", "South American Nations": "CONMEBOL", "Oceania Nations": "OFC"}

## The World Finals's field: the 2026 finals' teams (the hosts and the qualifiers known by the end of
## 2025), then the six play-off places, each filled by the strongest of its play-off's teams (v2's
## pick, unverified: the play-offs were played in March 2026).
const WORLD_FIELD := ["USA", "Mexico", "Canada",
	"England", "France", "Croatia", "Portugal", "Norway", "Germany", "Netherlands", "Spain", "Belgium", "Austria",
	"Switzerland", "Scotland",
	"Argentina", "Brazil", "Ecuador", "Uruguay", "Colombia", "Paraguay",
	"Japan", "Iran", "Uzbekistan", "South Korea", "Jordan", "Australia", "Qatar", "Saudi Arabia",
	"Morocco", "Tunisia", "Egypt", "Algeria", "Ghana", "Cape Verde", "South Africa", "Senegal", "Ivory Coast",
	"New Zealand", "Panama", "Haiti", "Curacao"]
const WORLD_PLAYOFFS := [["Italy", "Northern Ireland", "Wales", "Bosnia-Herzegovina"],
	["Ukraine", "Sweden", "Poland", "Albania"], ["Turkey", "Romania", "Slovakia", "Kosovo"],
	["Denmark", "North Macedonia", "Czechia", "Rep. of Ireland"],
	["DR Congo", "Jamaica", "New Caledonia"], ["Iraq", "Bolivia", "Suriname"]]

var kind := "world"
var name := "WORLD FINALS"
var teams: Array = []       # [{spec, name, human, conf}]
var groups: Array = []      # [[team index x4]]
var fixtures: Array = []
var computer_level := 0
var human_level := 2
var levels := MatchLevels.UNSET.duplicate()   # v2 (28 Dec): its own computer and keeper level, hard to easy (MatchLevels)
var extra := {}           # what a kind keeps of its own (C26Qualifying)
var draw_seed := 0
var edition := 0          # the Nations Series's rules: 0 2026/27's, 1 from 2028/29 (SIXES)
var last_result := ""
var last_details := {}
var last_index := -1          # v2: the fixture last played (the hub shows it large); -1 none
var stats := {}
## Players who miss their nation's next matches: team index (as text) -> {name: [matches left,
## "INJURED" or "SUSPENDED"]}; REST means the rest of the tournament.
var out := {}
const REST := 99


# ---- the nations and the fields ----

## Every national team in the imported lists: [{spec, name, conf}], by name.
static func nations() -> Array:
	var out := []
	for f in C26Teams.files():
		var title: String = String(f[1]).get_slice(" (", 0)
		if not CONFEDERATION.has(title):
			continue
		for t in C26Teams.teams(f[0]):
			out.append({"spec": "%s:%s" % [f[0], t.name], "name": String(t.name), "conf": CONFEDERATION[title]})
	out.sort_custom(func(a, b): return a.name < b.name)
	return out


## The nations a tournament may have: all for the World Finals, one confederation's for the others.
## Russia only with Options teams/russia.
static func eligible(k: String) -> Array:
	var conf := String(KINDS[k].get("conf", ""))
	var russia: bool = Settings.get_value("teams", "russia")
	return nations().filter(func(n): return (conf == "" or n.conf == conf) and (russia or String(n.name) != "Russia"))


## The default field (see WORLD_FIELD; the European Finals and the African Finals: the continent's strongest 24 by squad, v2's pick:
## Euro 2028's qualifying isn't played yet). Nations missing from the lists are skipped and the
## field filled up with the strongest left.
static func default_field(k: String) -> Array:
	var pool := eligible(k)
	var by_name := {}
	for n in pool:
		by_name[n.name] = n
	var size: int = KINDS[k].teams
	var out := []
	if k == "world":
		for nm in WORLD_FIELD:
			if by_name.has(nm):
				out.append(by_name[nm])
		for path in WORLD_PLAYOFFS:
			var best := {}
			for nm in path:
				if by_name.has(nm) and (best.is_empty() or League._strength(by_name[nm].spec) > League._strength(best.spec)):
					best = by_name[nm]
			if not best.is_empty():
				out.append(best)
	if k == "nations":   # in the groups' order; a nation missing from the lists: the strongest one not in them
		var spare := pool.filter(func(n): return not NATIONS_GROUPS.any(func(g): return g[1].has(n.name)))
		spare.sort_custom(func(a, b): return League._strength(a.spec) > League._strength(b.spec))
		for g in NATIONS_GROUPS:
			for nm in g[1]:
				if by_name.has(nm):
					out.append(by_name[nm])
				elif not spare.is_empty():
					out.append(spare.pop_front())
		return out
	var rest := pool.filter(func(n): return not out.has(n))
	rest.sort_custom(func(a, b): return League._strength(a.spec) > League._strength(b.spec))
	for n in rest:
		if out.size() >= size:
			break
		out.append(n)
	return out.slice(0, size)


## A new tournament: the default field, with `mine` (a nation's spec, or "" to watch) in it as
## the human team: if it isn't in the field it takes the place of the weakest team of its
## confederation (else the weakest of all).
static func create(k: String, mine: String, seed := 0, names := []) -> Tournament:
	var t := Tournament.new()
	t.kind = k
	t.name = KINDS[k].name
	var field := default_field(k)
	if not names.is_empty():   # who qualified (a career's)
		var known := eligible(k).filter(func(n): return n.name in names)
		field = known if known.size() == int(KINDS[k].teams) else field
	if mine != "" and not field.any(func(n): return n.spec == mine):
		var me: Array = eligible(k).filter(func(n): return n.spec == mine)
		if not me.is_empty():
			var weakest := -1
			for pass_ in 2:
				for i in field.size():
					if pass_ == 0 and field[i].conf != me[0].conf:
						continue
					if weakest < 0 or League._strength(field[i].spec) < League._strength(field[weakest].spec):
						weakest = i
				if weakest >= 0:
					break
			field[weakest] = me[0]
	for n in field:
		t.teams.append({"spec": n.spec, "name": n.name, "human": n.spec == mine, "conf": n.conf})
	t.start(seed)
	return t


# ---- the draw and the fixtures ----

func start(new_seed := 0) -> void:
	draw_seed = new_seed if new_seed != 0 else int(Time.get_ticks_usec() & 0x7fffffff)
	var r := RandomNumberGenerator.new()
	r.seed = draw_seed
	fixtures = []
	groups = []
	last_result = ""
	last_details = {}
	last_index = -1
	stats = {}
	out = {}
	if kind == "nations":
		_start_nations()
		return
	var n_groups: int = KINDS[kind].groups
	var order: Array = range(teams.size())
	order.sort_custom(func(a, b): return League._strength(teams[a].spec) > League._strength(teams[b].spec))
	for g in n_groups:
		groups.append([])
	for pot in 4:
		var drawn: Array = order.slice(pot * n_groups, (pot + 1) * n_groups)
		for i in range(drawn.size() - 1, 0, -1):   # shuffled with the tournament's own generator
			var j := r.randi_range(0, i)
			var x = drawn[i]
			drawn[i] = drawn[j]
			drawn[j] = x
		for g in drawn.size():
			groups[g].append(drawn[g])
	# Three matchdays, every group's matches on each.
	for md in [[[0, 1], [2, 3]], [[0, 2], [3, 1]], [[3, 0], [1, 2]]]:
		for g in groups.size():
			for pair in md:
				if groups[g].size() == 4:
					fixtures.append(_fixture(groups[g][pair[0]], groups[g][pair[1]], "group", g, -1))


func _start_nations() -> void:
	groups = []
	fixtures = []
	if edition == 1:
		var r := RandomNumberGenerator.new()
		r.seed = hash([draw_seed, "groups"])
		for l in 3:   # a team from each of six pots of three, by their order
			var three := [[], [], []]
			for pot in 6:
				var a := range(l * 18 + pot * 3, l * 18 + pot * 3 + 3)
				for i in 3:
					three[i].append(a.pop_at(r.randi() % a.size()))
			groups.append_array(three)
		var order := SIXES.split(" ")
		for md in 6:
			for g in groups.size():
				for k in 3:
					var pair := order[md * 3 + k]
					var f := _fixture(groups[g][int(pair.substr(0, 1))], groups[g][int(pair.substr(1, 1))], "group", g, -1)
					f.md = md + 1
					fixtures.append(f)
		return
	var at := 0
	for g in NATIONS_GROUPS:
		groups.append(range(at, at + g[1].size()))
		at += g[1].size()
	for md in 6:
		for g in groups.size():
			var each := 2 if groups[g].size() == 4 else 1
			var order: PackedStringArray = String(NATIONS_GROUPS[g][2]).split(" ")
			for k in each:
				var pair := order[md * each + k]
				var f := _fixture(groups[g][int(pair.substr(0, 1))], groups[g][int(pair.substr(1, 1))], "group", g, -1)
				f.md = md + 1
				fixtures.append(f)


## The Nations Series's league (0 A ... 3 D) of a group, or of a nation by name (-1: in none).
static func league_of(g: int) -> int:
	return LEAGUES.find(String(NATIONS_GROUPS[g][0]).left(1))


func league(g: int) -> int:
	return g / 3 if edition == 1 else league_of(g)


static func nations_group(nation: String) -> int:
	for g in NATIONS_GROUPS.size():
		if NATIONS_GROUPS[g][1].has(nation):
			return g
	return -1


## "A", or the Nations Series's "B3".
func group_name(g: int) -> String:
	if kind == "nations":
		return LEAGUES[g / 3] + str(g % 3 + 1) if edition == 1 else String(NATIONS_GROUPS[g][0])
	return GROUP_LETTERS[g]


## Whether fixture i is on neutral ground: all but the Nations Series's before its semi-finals.
func neutral(i: int) -> bool:
	return not kind in ["nations", "qual"] or String(fixtures[i].stage) in ["sf", "third", "final"]


static func _fixture(home: int, away: int, stage: String, group: int, slot: int) -> Dictionary:
	return {"home": home, "away": away, "stage": stage, "group": group, "slot": slot, "played": false,
		"hg": 0, "ag": 0, "et": false, "pens": []}


func next_index() -> int:
	for i in fixtures.size():
		if not fixtures[i].played:
			return i
	return -1


func completed() -> bool:
	return not fixtures.is_empty() and next_index() < 0 and String(fixtures[-1].stage) == "final"


## The champions' team index, or -1.
func champion() -> int:
	return winner_of(fixtures[-1]) if completed() else -1


func team_name(i: int) -> String:
	return String(teams[i].name) if i >= 0 and i < teams.size() else "?"


func human_in(i: int) -> bool:
	var f: Dictionary = fixtures[i]
	return bool(teams[f.home].human) or bool(teams[f.away].human)


## Whether match i must have a winner (extra time, penalties): not a group match nor a tie's first leg.
func is_knockout(i: int) -> bool:
	return String(fixtures[i].stage) != "group" and int(fixtures[i].get("leg", 0)) != 1


## The goals match i's home and away sides bring from the tie's first leg.
func carried(i: int) -> Array:
	return fixtures[i].get("first", [0, 0])


func stage_name(i: int) -> String:
	var f: Dictionary = fixtures[i]
	if String(f.stage) == "group":
		return "GROUP " + group_name(int(f.group))
	return STAGE_NAMES.get(String(f.stage), String(f.stage).to_upper()) + (", LEG %d" % int(f.leg) if f.has("leg") else "")


## The match as the walk-out announces it: "WORLD FINALS GROUP C", "EUROPEAN FINALS QUARTER-FINAL" ...
func occasion(i: int) -> String:
	var short: String = {"euro": "EUROPEAN FINALS", "africa": "AFRICAN FINALS"}.get(kind, name)
	var f: Dictionary = fixtures[i]
	var stage := String(f.stage)
	if stage == "group":
		return "%s GROUP %s" % [short, group_name(int(f.group))]
	var one := {"r32": "ROUND OF 32", "r16": "ROUND OF 16", "qf": "QUARTER-FINAL", "sf": "SEMI-FINAL",
		"third": "THIRD-PLACE MATCH", "final": "FINAL", "po": "PLAY-OFF", "posf": "PLAY-OFF SEMI-FINAL", "pofi": "PLAY-OFF FINAL"}
	return "%s %s" % [short, one.get(stage, stage.to_upper())]


func fixture_text(i: int) -> String:
	var f: Dictionary = fixtures[i]
	return "%s V %s (%s)" % [team_name(f.home).to_upper(), team_name(f.away).to_upper(), stage_name(i)]


static func winner_of(f: Dictionary) -> int:
	if not f.played:
		return -1
	var first: Array = f.get("first", [0, 0])   # a second leg: the tie's winner
	if int(f.hg) + int(first[0]) != int(f.ag) + int(first[1]):
		return int(f.home) if int(f.hg) + int(first[0]) > int(f.ag) + int(first[1]) else int(f.away)
	var p: Array = f.pens
	if p.size() == 2:
		return int(f.home) if int(p[0]) > int(p[1]) else int(f.away)
	return -1


static func loser_of(f: Dictionary) -> int:
	var w := winner_of(f)
	return -1 if w < 0 else (int(f.away) if w == int(f.home) else int(f.home))


# ---- results ----

## The result of fixture i (details: the match's, MatchDetails.from_flow; a quick result's are
## made up, ft: the goals after 90 minutes when there was extra time).
func record(i: int, hg: int, ag: int, et := false, pens := [], details := {}, ft := []) -> void:
	var f: Dictionary = fixtures[i]
	f.played = true
	f.hg = hg
	f.ag = ag
	f.et = et
	f.pens = pens
	var absent := [unavailable(int(f.home)), unavailable(int(f.away))]
	if details.is_empty():   # 20 Dec: injured and banned men scored and were booked in quick results
		details = MatchDetails.made_up(String(teams[f.home].spec), String(teams[f.away].spec), hg, ag, ft, draw_seed + i, absent)
	f.details = details
	last_details = details
	last_index = i
	MatchDetails.tally(stats, details, team_name(f.home), team_name(f.away))
	_after_match(i, details, absent)
	if int(f.get("leg", 0)) == 1:
		for g in fixtures:
			if g.stage == f.stage and g.slot == f.slot and int(g.leg) == 2:
				g.first = [ag, hg]
	last_result = "%s %d %s %d%s%s" % [team_name(f.home).to_upper(), hg, team_name(f.away).to_upper(), ag, " A.E.T." if et else "",
		(" (PENS %d-%d)" % [int(pens[0]), int(pens[1])]) if pens.size() == 2 else ""]
	if f.has("first"):
		last_result += " (AGG %d-%d)" % [hg + int(f.first[0]), ag + int(f.first[1])]
	_advance()


## Injuries and bans after match i (v2's figures). Those out serve this match, then this match's
## are added: a knock ("IS HURT", "PULLS UP") 1 match, a serious injury ("IS INJURED") 2 matches or,
## nearly half the time, the rest of the tournament; a second yellow card 1 match, a straight red 2.
## A quick result makes up its injuries at the career's rate (C26Career.INJURY_CHANCE).
func _after_match(i: int, details: Dictionary, absent := [{}, {}]) -> void:
	var f: Dictionary = fixtures[i]
	var r := RandomNumberGenerator.new()
	r.seed = hash([draw_seed, i, "injuries"])
	for side in 2:
		var ti := int(f.home) if side == 0 else int(f.away)
		var mine: Dictionary = out.get(str(ti), {})
		for name in mine.keys():
			if int(mine[name][0]) >= REST:
				continue
			mine[name][0] = int(mine[name][0]) - 1
			if int(mine[name][0]) <= 0:
				mine.erase(name)
		if details.has("injuries"):
			for e in details.injuries:
				if int(e[0]) == side:
					_miss(mine, String(e[1]), (2 if r.randf() < 0.55 else REST) if bool(e[2]) else 1, "INJURED")
		elif r.randf() < C26Career.INJURY_CHANCE:
			var xi := MatchDetails._eleven(String(teams[ti].spec), absent[side])
			if not xi.is_empty():
				_miss(mine, String(xi[r.randi() % xi.size()].name), [1, 1, 2, 2, 3, REST][r.randi() % 6], "INJURED")
		var cards: Array = (details.get("cards", []) as Array).filter(func(c): return int(c[0]) == side)
		var bans := C26Career.sent_off_bans(cards)
		for name in bans:
			_miss(mine, String(name), 1 if int(bans[name]) == C26Career.SECOND_YELLOW_BAN else 2, "SUSPENDED")
		if mine.is_empty():
			out.erase(str(ti))
		else:
			out[str(ti)] = mine


static func _miss(mine: Dictionary, name: String, matches: int, why: String) -> void:
	for k in mine:
		if String(k).to_upper() == name.to_upper():
			if int(mine[k][0]) < matches:
				mine[k] = [matches, why]
			return
	mine[name] = [matches, why]


## Team ti's players who can't play its next match: NAME (capitals) -> "INJURED 1", "SUSPENDED 2" or
## "OUT" (the rest of the tournament); for PICK/VIEW TEAMS (OriginalAssets.unavailable).
func unavailable(ti: int) -> Dictionary:
	var why := {}
	var mine: Dictionary = out.get(str(ti), {})
	for name in mine:
		var n := int(mine[name][0])
		why[String(name).to_upper()] = "INJURED: OUT" if n >= REST else "%s %d" % [String(mine[name][1]), n]
	return why


## Team ti's absent players in words: "KONSA INJURED, MISSES 1 MATCH" ...; [] when all are fit.
func absent_lines(ti: int) -> Array:
	var lines := []
	var mine: Dictionary = out.get(str(ti), {})
	for name in mine:
		var n := int(mine[name][0])
		lines.append("%s %s, %s" % [String(name).to_upper(), String(mine[name][1]),
			"OUT OF THE TOURNAMENT" if n >= REST else "MISSES %d MATCH%s" % [n, "" if n == 1 else "ES"]])
	return lines


## v2's means for an International quick result (owner, 18 Dec): the two teams' overall ratings
## (PlayerRating.team_overall, the number on the team's card), each point between them worth
## MEANS_STEP. Level teams 1.2 goals each; 5 points apart about 1.7 v 0.8; 10 apart 2.4 v 0.6; 20
## apart 4.5 v 0.3. Figures v2's own (unverified, set to look like real finals).
const MEANS_LEVEL := 1.2
const MEANS_STEP := 0.07
## At home (the Nations Series): worth this many points of rating, about 1.4 v 1.0 between level teams (v2's figure).
const HOME_EDGE := 2
static func means(home_overall: int, away_overall: int) -> Vector2:
	var gap := float(home_overall - away_overall) * MEANS_STEP
	return Vector2(clampf(MEANS_LEVEL * exp(gap), 0.2, 4.5), clampf(MEANS_LEVEL * exp(-gap), 0.2, 4.5))


static var _overalls := {}
static func _overall(spec: String) -> int:
	if not _overalls.has(spec):
		var t: TeamFile.Team = Teams.find(spec)
		_overalls[spec] = PlayerRating.team_overall(t) if t else 60
	return int(_overalls[spec])


## A quick result: v2's from the teams' overall ratings (means, above; each absent player takes a
## point off), or the League's (Options teams/intl_results "original": the original's computer v
## computer result) and, in a knockout
## match left level, extra time (a third of the goals' rate) then penalties (C26Season.shootout).
func quick(i: int, rng: RandomNumberGenerator) -> Dictionary:
	var f: Dictionary = fixtures[i]
	var l := League.new()
	l.teams = teams
	l.fixtures = [{"home": int(f.home), "away": int(f.away), "played": false, "home_goals": 0, "away_goals": 0}]
	var g: Vector2i
	if str(Settings.get_value("teams", "intl_results")) == "original":
		g = l.quick_result(0, rng, neutral(i))
	else:
		l.last_means = means(_overall(String(teams[f.home].spec)) + (0 if neutral(i) else HOME_EDGE) - (out.get(str(f.home), {}) as Dictionary).size(),
			_overall(String(teams[f.away].spec)) - (out.get(str(f.away), {}) as Dictionary).size())
		g = Vector2i(League._goals(l.last_means.x, rng), League._goals(l.last_means.y, rng))
	var hg := g.x
	var ag := g.y
	var et := false
	var pens := []
	var first := carried(i)
	if is_knockout(i) and hg + int(first[0]) == ag + int(first[1]):
		et = true
		var mean := l.last_means if l.last_means != Vector2.ZERO else Vector2(g.x + 0.6, g.y + 0.6)
		hg += League._goals(mean.x / 3.0, rng)
		ag += League._goals(mean.y / 3.0, rng)
		if hg + int(first[0]) == ag + int(first[1]):
			pens = C26Season.shootout(rng)
	return {"hg": hg, "ag": ag, "et": et, "pens": pens, "ft": [g.x, g.y]}


## After a result: the next knockout round once a stage is over.
func _advance() -> void:
	if next_index() >= 0 or fixtures.is_empty() or kind == "qual":
		return
	var stage: String = fixtures[-1].stage
	if stage == "group":
		if kind == "nations":
			_draw_nations()
		else:
			_draw_knockout()
		return
	var round := fixtures.filter(func(f): return String(f.stage) == stage and int(f.get("leg", 0)) != 1)
	if stage == "third":
		round = fixtures.filter(func(f): return String(f.stage) == "sf")
		stage = "sf"
	if stage == "final":
		return
	round.sort_custom(func(a, b): return int(a.slot) < int(b.slot))
	var winners := round.map(func(f): return winner_of(f))
	if stage == "sf":
		if bool(KINDS[kind].third_place) and not fixtures.any(func(f): return String(f.stage) == "third"):
			fixtures.append(_fixture(loser_of(round[0]), loser_of(round[1]), "third", -1, 0))
			return
		fixtures.append(_fixture(winners[0], winners[1], "final", -1, 0))
		return
	var next_stage: String = {16: "r16", 8: "qf", 4: "sf", 2: "final"}.get(winners.size(), "final")
	for k in range(0, winners.size(), 2):
		fixtures.append(_fixture(winners[k], winners[k + 1], next_stage, -1, k / 2))


## A group's table: [{team, name, p, w, d, l, gf, ga, pts}], best first.
func group_table(g: int) -> Array:
	var rows := {}
	for t in groups[g]:
		rows[t] = {"team": t, "name": team_name(t), "p": 0, "w": 0, "d": 0, "l": 0, "gf": 0, "ga": 0, "pts": 0, "away_g": 0, "away_w": 0}
	for f in fixtures:
		if String(f.stage) != "group" or int(f.group) != g or not f.played:
			continue
		var h: Dictionary = rows[int(f.home)]
		var a: Dictionary = rows[int(f.away)]
		for pair in [[h, int(f.hg), int(f.ag)], [a, int(f.ag), int(f.hg)]]:
			var r: Dictionary = pair[0]
			r.p += 1
			r.gf += pair[1]
			r.ga += pair[2]
			if pair[1] > pair[2]:
				r.w += 1
				r.pts += 3
			elif pair[1] == pair[2]:
				r.d += 1
				r.pts += 1
			else:
				r.l += 1
		a.away_g += int(f.ag)
		a.away_w += int(int(f.ag) > int(f.hg))
	var out := rows.values()
	if kind in ["nations", "qual"]:
		return _split_level(out, g, true)
	out.sort_custom(_better)
	return out


## The Nations Series's order: points; between teams level, their own matches' points, goal difference and goals, again
## for any still level; then the group's goal difference, goals, away goals, wins and away wins, and their place in the
## draw (cards aren't counted: v2 simplification).
func _split_level(rows: Array, g: int, all := false) -> Array:
	var own := {}
	for r in rows:
		own[int(r.team)] = [int(r.pts), 0, 0] if all else [0, 0, 0]
	if not all:
		for f in fixtures:
			if String(f.stage) == "group" and int(f.group) == g and f.played and own.has(int(f.home)) and own.has(int(f.away)):
				for s in [[int(f.home), int(f.hg), int(f.ag)], [int(f.away), int(f.ag), int(f.hg)]]:
					own[s[0]][0] += 3 if s[1] > s[2] else int(s[1] == s[2])
					own[s[0]][1] += s[1] - s[2]
					own[s[0]][2] += s[1]
	var sorted := rows.duplicate()
	sorted.sort_custom(func(a, b): return own[int(a.team)] > own[int(b.team)] if own[int(a.team)] != own[int(b.team)] else _overall_before(a, b))
	var out := []
	var i := 0
	while i < sorted.size():
		var j := i + 1
		while j < sorted.size() and own[int(sorted[j].team)] == own[int(sorted[i].team)]:
			j += 1
		var level := sorted.slice(i, j)
		out.append_array(_split_level(level, g) if level.size() > 1 and (all or level.size() < rows.size()) else level)
		i = j
	return out


static func _overall_before(a: Dictionary, b: Dictionary) -> bool:
	var x := [a.gf - a.ga, a.gf, a.away_g, a.w, a.away_w, -int(a.team)]
	var y := [b.gf - b.ga, b.gf, b.away_g, b.w, b.away_w, -int(b.team)]
	return x > y


static func _better(a: Dictionary, b: Dictionary) -> bool:
	if a.pts != b.pts:
		return a.pts > b.pts
	if a.gf - a.ga != b.gf - b.ga:
		return a.gf - a.ga > b.gf - b.ga
	if a.gf != b.gf:
		return a.gf > b.gf
	return String(a.name) < String(b.name)


## The third-placed teams that go through (team indices), best first.
func best_thirds() -> Array:
	var thirds := []
	for g in groups.size():
		var t := group_table(g)
		if t.size() >= 3:
			thirds.append(t[2])
	thirds.sort_custom(_better)
	return thirds.slice(0, int(KINDS[kind].thirds)).map(func(r): return int(r.team))


func _draw_knockout() -> void:
	var firsts := []
	var seconds := []
	for g in groups.size():
		var t := group_table(g)
		firsts.append(t[0])
		seconds.append(t[1])
	firsts.sort_custom(_better)
	seconds.sort_custom(_better)
	var seeds: Array = firsts.map(func(r): return int(r.team)) + seconds.map(func(r): return int(r.team)) + best_thirds()
	var n := seeds.size()
	var order := [1]
	while order.size() < n:
		var m := order.size() * 2
		var grown := []
		for x in order:
			grown += [x, m + 1 - x]
		order = grown
	var pairs := []
	for k in range(0, n, 2):
		pairs.append([seeds[order[k] - 1], seeds[order[k + 1] - 1]])
	# Teams from the same group shouldn't meet again straight away: swap the lower seeds.
	for k in pairs.size():
		if _group_of(pairs[k][0]) == _group_of(pairs[k][1]):
			for j in pairs.size():
				if j != k and _group_of(pairs[k][0]) != _group_of(pairs[j][1]) and _group_of(pairs[j][0]) != _group_of(pairs[k][1]):
					var x = pairs[k][1]
					pairs[k][1] = pairs[j][1]
					pairs[j][1] = x
					break
	var stage: String = {32: "r32", 16: "r16", 8: "qf", 4: "sf"}.get(n, "r16")
	for k in pairs.size():
		fixtures.append(_fixture(pairs[k][0], pairs[k][1], stage, -1, k))


# ---- the Nations Series's leagues ----

## Everyone who finished `place` (0 first) in league l's groups, best first (points, goal difference, goals).
func _placed(l: int, place: int) -> Array:
	var rows := []
	for g in groups.size():
		if league(g) == l:
			rows.append(group_table(g)[place])
	rows.sort_custom(_better)
	return rows.map(func(r): return int(r.team))


## What a place in group g's table means as it stands: "up" (League A: the quarter-finals), "playoff", "down" or "".
## 2026/27's rules (the owner's list): A: two best thirds stay, two worst thirds and two best fourths play off, two worst
## fourths go down. B: first up, second plays off for A, fourth to stay. C: first up, second plays off for B. D: all up.
func zone(g: int, place: int) -> String:
	if kind == "qual":
		if place != 1:
			return "up" if place == 0 else ""
		return "up" if extra.target == "euro" and C26Qualifying.seconds(self).find(int(group_table(g)[1].team)) < 8 else "playoff"
	if kind != "nations":
		return "up" if place < 2 else ("playoff" if place == 2 and best_thirds().has(int(group_table(g)[2].team)) else "")
	if edition == 1:   # three up, three down and three play-offs between each two leagues
		match place:
			0: return "up"
			1: return "up" if league(g) == 0 else "playoff"
			2: return "up" if league(g) == 0 and _placed(0, 2).find(int(group_table(g)[2].team)) < 2 else ""
			4: return "playoff" if league(g) < 2 else ""
			5: return "down" if league(g) < 2 else ""
		return ""
	match league(g):
		0:
			if place < 2:
				return "up"
			var best := _placed(0, place).find(int(group_table(g)[place].team)) < 2
			return ("" if best else "playoff") if place == 2 else ("playoff" if best else "down")
		1: return ["up", "playoff", "", "playoff"][place]
		2: return ["up", "playoff", "", ""][place]
	return "up"


## The ties, drawn with the tournament's own generator. The seeded side is at home in the second leg (UEFA): in the
## quarter-finals the group winners, against a runner-up of another group; in the play-offs the higher league's (v2's
## reading). Slots 0-3 play for League A, 4-7 for League B.
func _draw_nations() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([draw_seed, "ties"])
	var thirds := _placed(0, 2)
	var fourths := _placed(0, 3)
	var quarters := [] if edition == 1 else _pairs(_placed(0, 0), _placed(0, 1), r)
	var offs := [] if edition == 1 else _pairs(thirds.slice(2) + fourths.slice(0, 2), _placed(1, 1), r) + _pairs(_placed(1, 3), _placed(2, 1), r)
	if edition == 1:
		var seconds := _placed(0, 1)
		quarters = _pairs(_placed(0, 0) + seconds.slice(0, 1), seconds.slice(1) + _placed(0, 2).slice(0, 2), r)
		offs = _pairs(_placed(0, 4), _placed(1, 1), r) + _pairs(_placed(1, 4), _placed(2, 1), r)
	for leg in [1, 2]:
		for part in [["po", offs], ["qf", quarters]]:
			for k in part[1].size():
				var p: Array = part[1][k]
				var f := _fixture(p[1] if leg == 1 else p[0], p[0] if leg == 1 else p[1], part[0], -1, k)
				f.leg = leg
				fixtures.append(f)


## Each seeded team with one of the others, never from its own group.
func _pairs(seeded: Array, others: Array, r: RandomNumberGenerator) -> Array:
	var drawn := others.duplicate()
	for go in 200:
		for i in range(drawn.size() - 1, 0, -1):
			var j := r.randi_range(0, i)
			var x = drawn[i]
			drawn[i] = drawn[j]
			drawn[j] = x
		if range(seeded.size()).all(func(i): return _group_of(seeded[i]) != _group_of(drawn[i])):
			break
	return range(seeded.size()).map(func(i): return [seeded[i], drawn[i]])


## Where team ti will play next time: 1 a league up, -1 down, 0 the same; 9 when it isn't settled yet.
func move_of(ti: int) -> int:
	var g := _group_of(ti)
	if kind != "nations" or g < 0 or fixtures.any(func(f): return String(f.stage) == "group" and not f.played):
		return 9
	var place := group_table(g).map(func(r): return int(r.team)).find(ti)
	var l := league(g)
	match zone(g, place):
		"up": return 0 if l == 0 else 1
		"down": return -1
		"playoff":
			for f in fixtures:
				if String(f.stage) == "po" and int(f.leg) == 2 and ti in [int(f.home), int(f.away)]:
					if not f.played:
						return 9
					var won := winner_of(f) == ti
					return (0 if won else -1) if l == 0 or place >= 3 else (1 if won else 0)
	return 0


## Every team by its group's finish: the leagues, then the places, the points, the goals.
func ranking() -> Array:
	var rows := []
	for g in groups.size():
		var tb := group_table(g)
		for place in tb.size():
			rows.append([league(g), place, -int(tb[place].pts), int(tb[place].ga) - int(tb[place].gf), -int(tb[place].gf), int(tb[place].team)])
	rows.sort()
	return rows.map(func(x): return x[5])


## Everyone's name for the next one, best league first; in it those who came down, then who stayed, then who came up.
func next_order() -> Array:
	var rows := []
	for g in groups.size():
		var tb := group_table(g)
		for place in tb.size():
			var ti := int(tb[place].team)
			rows.append([league(g) - move_of(ti), league(g), place, -int(tb[place].pts), int(tb[place].ga) - int(tb[place].gf), ti])
	rows.sort()
	return rows.map(func(x): return team_name(x[5]))


## "Go up to League A", "Stay in League B" ... or "" while it's open.
func move_text(ti: int) -> String:
	var m := move_of(ti)
	if m == 9:
		return ""
	return "%s League %s" % [{1: "Go up to", 0: "Stay in", -1: "Go down to"}[m], LEAGUES[league(_group_of(ti)) - m]]


func _group_of(team: int) -> int:
	for g in groups.size():
		if groups[g].has(team):
			return g
	return -1


# ---- saving ----

func to_dict() -> Dictionary:
	return {"kind": kind, "name": name, "names": AlteredClubs.NAMES, "teams": teams, "groups": groups, "fixtures": fixtures, "computer_level": computer_level, "levels": levels,
		"human_level": human_level, "seed": draw_seed, "edition": edition, "extra": extra, "last_result": last_result, "last_details": last_details, "last_index": last_index, "stats": stats, "out": out}


static func from_dict(d: Dictionary) -> Tournament:
	var t := Tournament.new()
	t.kind = String(d.get("kind", "world"))
	t.name = String(d.get("name", KINDS.get(t.kind, KINDS.world).name))
	t.teams = d.get("teams", [])
	t.edition = int(d.get("edition", 0))
	t.extra = d.get("extra", {})
	for g in d.get("groups", []):
		t.groups.append((g as Array).map(func(x): return int(x)))
	for f in d.get("fixtures", []):
		var x := _fixture(int(f.home), int(f.away), String(f.stage), int(f.group), int(f.slot))
		x.played = bool(f.played)
		x.hg = int(f.hg)
		x.ag = int(f.ag)
		x.et = bool(f.et)
		x.pens = (f.pens as Array).map(func(p): return int(p))
		for k in ["md", "leg"]:
			if f.has(k):
				x[k] = int(f[k])
		if f.has("first"):
			x.first = (f.first as Array).map(func(p): return int(p))
		if f.has("details"):
			x.details = League._ints(f.details)
		t.fixtures.append(x)
	t.computer_level = int(d.get("computer_level", 0))
	t.human_level = int(d.get("human_level", 2))
	t.levels = MatchLevels.read(d.get("levels"))
	t.draw_seed = int(d.get("seed", 0))
	t.last_result = String(d.get("last_result", ""))
	t.last_details = League._ints(d.get("last_details", {}))
	t.last_index = int(d.get("last_index", -1))
	t.stats = League._counts(d.get("stats", {}))
	for ti in d.get("out", {}):   # the file's numbers come back as decimals
		var mine: Dictionary = d.out[ti]
		t.out[ti] = {}
		for name in mine:
			t.out[ti][name] = [int(mine[name][0]), String(mine[name][1])]
	return t


func save(path := "") -> bool:
	var f := FileAccess.open(CURRENT if path == "" else path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	return true


static func load_from(path := "") -> Tournament:
	path = CURRENT if path == "" else path
	if not FileAccess.file_exists(path):
		return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return from_dict(AlteredClubs.saved(d)) if d is Dictionary else null
