class_name Cup
extends RefCounted
## A Goal! Cup competition (main menu CUP; owner, 5 Dec: "a cup option like the league ... how
## many rounds, choose custom teams or country and league teams").
##
## The original had one: its words are in text.eng (MainMenu "Cup"; DesignCup "Design Cup, Cup
## Name, Rounds, Teams, Legs (1 / 2 / 2 AG), Extra Time, Penalties (No / Yes / If Replay),
## Pre-Semi / Semi / Final, Computer Level, Human Level"; LeagueCup "1st leg, Win on aggregate,
## Win on away goals, Replay Needed ... 5th Replay Needed, A.E.T, Pens., Cup Completed"). Its code
## isn't traced, so these rules are v2's reading of those words (unverified):
##  - rounds 1-6: 2, 4, 8, 16, 32 or 64 teams; each round drawn at random from the teams left;
##  - three settings groups: the rounds before the semi-finals ("Pre-Semi"), the semi-finals and
##    the final, each with legs (1, 2 on aggregate, 2 with away goals), extra time (no / yes) and
##    penalties (no / yes / only in a replay);
##  - a tie still level after its last match (and extra time, if on) goes to penalties if they're
##    on, else a replay at the other ground; up to five replays, the fifth always settled on
##    penalties;
##  - computer v computer matches get the League's quick result (OriginalQuickResult).
## Kept in user://cup_current.json; SAVE writes cup_saved.json, LOAD reads it.

static var CURRENT := "user://cup_current.json"
static var SAVED := "user://cup_saved.json"
const MAX_ROUNDS := 6
const MAX_REPLAYS := 5
const ROUND_NAMES := ["FINAL", "SEMI-FINALS", "QUARTER-FINALS", "4TH ROUND", "3RD ROUND", "2ND ROUND"]
const LEGS := ["1", "2", "2 AG"]
const PENS := ["NO", "YES", "IF REPLAY"]

var name := "THE GOAL! CUP"
var rounds_count := 3
## Per group ("early", "semi", "final"): {legs: 0 one match / 1 two / 2 two with away goals,
## extra_time: bool, penalties: 0 no / 1 yes / 2 only in a replay}.
var stages := {
	"early": {"legs": 0, "extra_time": true, "penalties": 1},
	"semi": {"legs": 1, "extra_time": true, "penalties": 1},
	"final": {"legs": 0, "extra_time": true, "penalties": 1},
}
var computer_level := 0
var human_level := 2
var levels := MatchLevels.UNSET.duplicate()   # v2 (28 Dec): its own computer and keeper level, hard to easy (MatchLevels)
var teams: Array = []      # [{spec, name, human}]
## [{name, ties: [{a, b, matches: [{home, away, kind, played, hg, ag, et, pens}], winner, how}]}]
var rounds: Array = []
var draw_seed := 0
## v2 (28 Dec, CountryComps): a country's own cup. byes: this many teams, the first in the list, come in at the second round;
## first_round: the first one's number (3: the English Cup from its third round).
var country := ""
var byes := 0
var first_round := 1
var last_result := ""
var last_details := {}     # v2: the last match's goals, cards and MOTM (MatchDetails)
var stats := {}            # v2: the scorers' and cards' tables (MatchDetails.tally)


static func teams_for(round_count: int) -> int:
	return 1 << clampi(round_count, 1, MAX_ROUNDS)


## The name of round r (0 first) of n; first: what the first one is numbered.
static func round_name(r: int, n: int, first := 1) -> String:
	var from_end := n - 1 - r
	if from_end <= 2:
		return ROUND_NAMES[from_end]
	var number := r + first
	return "%d%s ROUND" % [number, {1: "ST", 2: "ND", 3: "RD"}.get(number, "TH")]


func stage_of(r: int) -> Dictionary:
	var from_end := rounds_count - 1 - r
	return stages.final if from_end == 0 else (stages.semi if from_end == 1 else stages.early)


## Starts the cup: the first round drawn from the teams.
func start(new_seed := 0) -> void:
	draw_seed = new_seed if new_seed != 0 else int(Time.get_ticks_usec() & 0x7fffffff)
	rounds = []
	last_result = ""
	last_details = {}
	stats = {}
	_draw(range(byes, teams.size()))
	rounds[0].byes = range(byes)


func restart() -> void:
	start(draw_seed)


func _rng(salt: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([draw_seed, salt])
	return r


func _draw(entrants: Array) -> void:
	var r := rounds.size()
	var order: Array = entrants.duplicate()
	var rng := _rng("draw%d" % r)
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = order[i]
		order[i] = order[j]
		order[j] = t
	var ties := []
	for k in order.size() / 2:
		var a: int = order[2 * k]
		var b: int = order[2 * k + 1]
		var t := {"a": a, "b": b, "matches": [_match(a, b, "leg1" if int(stage_of(r).legs) > 0 else "match")], "winner": -1, "how": ""}
		ties.append(t)
	rounds.append({"name": round_name(r, rounds_count, first_round), "ties": ties, "byes": []})


static func _match(home: int, away: int, kind: String) -> Dictionary:
	return {"home": home, "away": away, "kind": kind, "played": false, "hg": 0, "ag": 0, "et": false, "pens": []}


## The next match to play: [round, tie, match] or [] when the cup is over.
func next_match() -> Array:
	if rounds.is_empty():
		return []
	var r := rounds.size() - 1
	var ties: Array = rounds[r].ties
	for ti in ties.size():
		var ms: Array = ties[ti].matches
		for mi in ms.size():
			if not ms[mi].played:
				return [r, ti, mi]
	return []


func completed() -> bool:
	return not rounds.is_empty() and next_match().is_empty() and winner() >= 0


func winner() -> int:
	if rounds.size() < rounds_count:
		return -1
	var last: Array = rounds[-1].ties
	return int(last[0].winner) if last.size() == 1 else -1


func match_at(at: Array) -> Dictionary:
	return rounds[at[0]].ties[at[1]].matches[at[2]]


func human_in(at: Array) -> bool:
	var m := match_at(at)
	return bool(teams[m.home].human) or bool(teams[m.away].human)


func team_name(i: int) -> String:
	return String(teams[i].name).to_upper() if i >= 0 and i < teams.size() else "?"


## How the match is settled when level: MatchFlow.extra (0 none, 1 extra time, 2 extra time then
## penalties, 3 penalties), the goals each side carries from the first leg and, with away goals,
## each side's away goals so far (both home side first).
func match_rule(at: Array) -> Dictionary:
	var t: Dictionary = rounds[at[0]].ties[at[1]]
	var m := match_at(at)
	var st := stage_of(at[0])
	var out := {"extra": 0, "carried": [0, 0], "away_goals": false, "carried_away": [0, 0], "second_leg": false}
	if String(m.kind) == "leg1":
		return out   # a first leg is just played
	var replay := String(m.kind).begins_with("replay")
	var replay_no := int(String(m.kind).trim_prefix("replay")) if replay else 0
	var pens := int(st.penalties) == 1 or (int(st.penalties) == 2 and replay) or replay_no >= MAX_REPLAYS
	var et := bool(st.extra_time)
	out.extra = (2 if pens else 1) if et else (3 if pens else 0)
	if String(m.kind) == "leg2":
		var first: Dictionary = t.matches[0]
		# This match's home side is the first leg's away side.
		out.carried = [int(first.ag), int(first.hg)]
		out.second_leg = true
		if int(st.legs) == 2:
			out.away_goals = true
			out.carried_away = [int(first.ag), 0]   # this home side scored first.ag away; the other's away goals come now
	return out


## A result: goals (extra time included), whether extra time was played, the shoot-out [home,
## away] or []. Settles the tie (a replay added if needed) and draws the next round when every
## tie is settled.
## details: the match's goals, cards and MOTM (MatchDetails.from_flow); a quick result's are made
## up (ft: the goals after 90 minutes, when extra time was played).
func record(at: Array, hg: int, ag: int, et := false, pens := [], details := {}, ft := []) -> void:
	var t: Dictionary = rounds[at[0]].ties[at[1]]
	var m := match_at(at)
	if details.is_empty():
		details = MatchDetails.made_up(String(teams[m.home].spec), String(teams[m.away].spec), hg, ag, ft, hash(at) + draw_seed)
	m.details = details
	last_details = details
	MatchDetails.tally(stats, details, team_name(m.home), team_name(m.away))
	m.played = true
	m.hg = hg
	m.ag = ag
	m.et = et
	m.pens = pens
	last_result = "%s %d %s %d%s%s" % [team_name(m.home), hg, team_name(m.away), ag, " A.E.T" if et else "",
		(" (PENS. %d-%d)" % [int(pens[0]), int(pens[1])]) if pens.size() == 2 else ""]
	_settle(t, at[0])
	if t.winner < 0 and not t.matches.any(func(x): return not x.played):
		var n: int = t.matches.filter(func(x): return String(x.kind).begins_with("replay")).size() + 1
		t.matches.append(_match(m.away, m.home, "replay%d" % n))
		t.how = "REPLAY NEEDED" if n == 1 else "%s REPLAY NEEDED" % ["", "", "2ND", "3RD", "4TH", "5TH"][mini(n, 5)]
	if rounds.size() < rounds_count and rounds[-1].ties.all(func(x): return int(x.winner) >= 0):
		_draw(rounds[-1].ties.map(func(x): return int(x.winner)) + rounds[-1].get("byes", []))


func _settle(t: Dictionary, r: int) -> void:
	var m: Dictionary = t.matches[-1]
	if not m.played:
		return
	var st := stage_of(r)
	var kind := String(m.kind)
	if kind == "leg1":
		t.how = "1ST LEG"
		t.matches.append(_match(m.away, m.home, "leg2"))
		return
	var winner := -1
	var how := ""
	if kind == "leg2":
		var first: Dictionary = t.matches[0]
		var home_total := int(m.hg) + int(first.ag)   # this match's home side
		var away_total := int(m.ag) + int(first.hg)
		if home_total != away_total:
			winner = int(m.home) if home_total > away_total else int(m.away)
			how = "WIN ON AGGREGATE"
		elif int(st.legs) == 2 and int(first.ag) != int(m.ag):
			# Away goals: this home side's were scored in the first leg, the other's now.
			winner = int(m.home) if int(first.ag) > int(m.ag) else int(m.away)
			how = "WIN ON AWAY GOALS"
	elif int(m.hg) != int(m.ag):
		winner = int(m.home) if int(m.hg) > int(m.ag) else int(m.away)
		how = "WIN AFTER REPLAY" if kind.begins_with("replay") else "WIN"
	if winner < 0 and (m.pens as Array).size() == 2:
		winner = int(m.home) if int(m.pens[0]) > int(m.pens[1]) else int(m.away)
		how = "WIN ON PENALTIES"
	if winner >= 0 and bool(m.et) and how in ["WIN", "WIN AFTER REPLAY", "WIN ON AGGREGATE"]:
		how += " A.E.T"
	t.winner = winner
	if winner >= 0:
		t.how = how


## A quick result for a match nobody plays (computer v computer, SKIP): the League's, then extra
## time (a third of a match) and penalties as the rule says.
func quick(at: Array, rng: RandomNumberGenerator) -> Dictionary:
	var m := match_at(at)
	var l := League.new()
	l.teams = teams
	l.fixtures = [{"home": int(m.home), "away": int(m.away), "played": false, "home_goals": 0, "away_goals": 0}]
	var g := l.quick_result(0, rng)
	var hg := g.x
	var ag := g.y
	var rule := match_rule(at)
	var et := false
	var pens := []
	if _level_with(rule, hg, ag) and int(rule.extra) in [1, 2]:
		et = true
		var mean := l.last_means if l.last_means != Vector2.ZERO else Vector2(g.x + 0.6, g.y + 0.6)
		hg += League._goals(mean.x / 3.0, rng)
		ag += League._goals(mean.y / 3.0, rng)
	if _level_with(rule, hg, ag) and int(rule.extra) in [2, 3]:
		pens = C26Season.shootout(rng)
	return {"hg": hg, "ag": ag, "et": et, "pens": pens, "ft": [g.x, g.y]}


static func _level_with(rule: Dictionary, hg: int, ag: int) -> bool:
	if int(rule.extra) == 0:
		return false
	var a := hg + int(rule.carried[0])
	var b := ag + int(rule.carried[1])
	if a != b:
		return false
	if bool(rule.away_goals):
		return int(rule.carried_away[0]) == ag   # the away side's away goals are scored now
	return true


## Rows for the screen: the current round's ties (or the last), each with its matches.
func round_rows(r := -1) -> Array:
	if rounds.is_empty():
		return []
	r = rounds.size() - 1 if r < 0 else clampi(r, 0, rounds.size() - 1)
	var out := []
	for t in rounds[r].ties:
		var parts := []
		for m in t.matches:
			if m.played:
				parts.append("%d-%d%s%s" % [int(m.hg), int(m.ag), " AET" if bool(m.et) else "",
					(" P%d-%d" % [int(m.pens[0]), int(m.pens[1])]) if (m.pens as Array).size() == 2 else ""])
		var text := "%s V %s" % [team_name(t.a), team_name(t.b)]
		if not parts.is_empty():
			text += "  " + ", ".join(parts)
		if int(t.winner) >= 0:
			text += "  ·  %s %s" % [team_name(t.winner), String(t.how)]
		elif String(t.how) != "":
			text += "  ·  " + String(t.how)
		out.append({"text": text, "mine": bool(teams[t.a].human) or bool(teams[t.b].human), "heading": false})
	return out + bye_rows(r)


## The teams that miss round r, under its ties.
func bye_rows(r: int) -> Array:
	var out := []
	for i in rounds[r].get("byes", []):
		out.append({"text": "%s: INTO THE NEXT ROUND" % team_name(int(i)), "mine": bool(teams[int(i)].human), "heading": false})
	if not out.is_empty():
		out.push_front({"text": "NOT IN THIS ROUND", "heading": true, "mine": false})
	return out


func to_dict() -> Dictionary:
	return {"name": name, "names": AlteredClubs.NAMES, "rounds_count": rounds_count, "stages": stages, "computer_level": computer_level, "levels": levels,
		"human_level": human_level, "teams": teams, "rounds": rounds, "seed": draw_seed, "last_result": last_result,
		"last_details": last_details, "stats": stats, "country": country, "byes": byes, "first_round": first_round}


static func from_dict(d: Dictionary) -> Cup:
	var c := Cup.new()
	c.name = String(d.get("name", c.name))
	c.rounds_count = int(d.get("rounds_count", 3))
	for k in c.stages:
		var s: Dictionary = d.get("stages", {}).get(k, {})
		for f in c.stages[k]:
			if s.has(f):
				c.stages[k][f] = bool(s[f]) if f == "extra_time" else int(s[f])
	c.computer_level = int(d.get("computer_level", 0))
	c.human_level = int(d.get("human_level", 2))
	c.levels = MatchLevels.read(d.get("levels"))
	c.teams = d.get("teams", [])
	c.draw_seed = int(d.get("seed", 0))
	c.country = String(d.get("country", ""))
	c.byes = int(d.get("byes", 0))
	c.first_round = int(d.get("first_round", 1))
	c.last_result = String(d.get("last_result", ""))
	c.last_details = League._ints(d.get("last_details", {}))
	c.stats = League._counts(d.get("stats", {}))
	for r in d.get("rounds", []):
		var ties := []
		for t in r.ties:
			var ms := []
			for m in t.matches:
				ms.append({"home": int(m.home), "away": int(m.away), "kind": String(m.kind), "played": bool(m.played),
					"hg": int(m.hg), "ag": int(m.ag), "et": bool(m.et), "pens": (m.pens as Array).map(func(x): return int(x))})
				if m.has("details"):
					ms[-1].details = League._ints(m.details)
			ties.append({"a": int(t.a), "b": int(t.b), "matches": ms, "winner": int(t.winner), "how": String(t.how)})
		c.rounds.append({"name": String(r.name), "ties": ties, "byes": (r.get("byes", []) as Array).map(func(x): return int(x))})
	c._fill_details()
	return c


## A cup saved before v2 kept match details (before 6 Dec): its played matches get made-up
## details as a quick result's are, and the players' tables are counted from them.
func _fill_details() -> void:
	for r in rounds.size():
		for t in rounds[r].ties.size():
			var ms: Array = rounds[r].ties[t].matches
			for k in ms.size():
				var m: Dictionary = ms[k]
				if m.played and not m.has("details"):
					m.details = MatchDetails.made_up(String(teams[m.home].spec), String(teams[m.away].spec), int(m.hg), int(m.ag), [], hash([r, t, k]) + draw_seed)
					MatchDetails.tally(stats, m.details, team_name(m.home), team_name(m.away))


func save(path := "") -> bool:
	var f := FileAccess.open(CURRENT if path == "" else path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	return true


static func load_from(path := "") -> Cup:
	if path == "":
		path = CURRENT
	if not FileAccess.file_exists(path):
		return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return from_dict(AlteredClubs.saved(d)) if d is Dictionary else null
