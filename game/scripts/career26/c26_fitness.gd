class_name C26Fitness
extends RefCounted
## v2 (owner, 22 Dec: "if they are really tired at the end of the game then for the next game their health might not be 100% and may
## need to be a sub or rested longer"; "for the top leagues then players will normally recover very quickly though"): in a 2026/27
## career a match's tiredness goes with the players into the next one, until enough days have passed. Match option
## match/career_tiredness, with stronger tiring only.
##
## Tiredness: 0 fresh, 1 as tired as anyone gets (his top speed down to MatchFlow.TIRED_FLOOR). A played match gives each man's own
## (flow.player_ratings' energy); a quick result, and the other club's players, a likely one from his stamina. It goes evenly over
## REST_TOP days in the top division, REST_STEP more for each division below, REST_MOST at most: from a Saturday to a Tuesday a top
## club's players are fresh again, a small club's are not. The days are C26Calendar's. v2's own figures; nothing of the original's.
## c.tired: {"label": the season, "days": {club: day of its last match}, "mine": {name: [tiredness, day]}}.

const REST_TOP := 3.0
const REST_STEP := 0.9
const REST_MOST := 8.0
const SHOWN := 0.95       # energy below this is said on the squad page


static func on() -> bool:
	return Settings.get_value("match", "career_tiredness") != false and str(Settings.get_value("match", "tiring")) == "stronger"


## Days a club's players need to be rid of a whole match's tiredness.
static func rest_days(c: C26Career, id: String) -> float:
	for di in c.season.s.divisions.size():
		if id in c.season.s.divisions[di].teams:
			return minf(REST_TOP + REST_STEP * di, REST_MOST)
	return REST_TOP if C26Europe.is_foreign(id) else REST_MOST


## A whole match's likely tiredness, by stamina (0-200): from computer matches between Munich Red (about 175) and Evaley (about 128).
static func likely(p: Dictionary) -> float:
	var s: Array = p.get("skills", [])
	return clampf((195.0 - float(s[1])) / 70.0, 0.05, 1.0) if s.size() > 1 else 0.5


static func _date(c: C26Career, day: float) -> float:
	return float(C26Calendar.offset(int(day), int(c.season.s.get("playoff_day", C26Calendar.FULL + 1)) - 1)) + (day - floorf(day)) * 10.0


## A match's day with the days its cup is played after the Saturday (in tenths, so one number keeps both).
static func _when(c: C26Career, m: Dictionary) -> float:
	var day := float(int(c.season.s.day))
	return day + (float(C26Calendar.CUP_DAYS.get(String(m.ref[0]), 3)) / 10.0 if not m.is_empty() and String(m.get("kind", "")) == "cup" else 0.0)


static func _book(c: C26Career) -> Dictionary:
	if String(c.tired.get("label", "")) != String(c.season.s.label):
		c.tired = {"label": String(c.season.s.label), "days": {}, "mine": {}}   # a summer's rest
	return c.tired


## What is left of a tiredness after the days between.
static func _left(c: C26Career, id: String, tired: float, then: float, now: float) -> float:
	return tired * clampf(1.0 - (_date(c, now) - _date(c, then)) / rest_days(c, id), 0.0, 1.0)


## A player's energy at the start of match m ({}: today): 1 fresh, down to MatchFlow.TIRED_FLOOR.
static func energy(c: C26Career, id: String, p: Dictionary, m := {}) -> float:
	if not on():
		return 1.0
	var b := _book(c)
	var now := _when(c, m)
	var tired := 0.0
	if id == c.club:
		var e: Array = b.mine.get(String(p.name).to_upper(), [])
		if e.size() == 2:
			tired = _left(c, id, float(e[0]), float(e[1]), now)
	elif b.days.has(id) and int(p.get("shirt", 0)) >= 1 and int(p.get("shirt", 0)) <= 11:
		tired = _left(c, id, likely(p), float(b.days[id]), now)
	return 1.0 - tired * (1.0 - MatchFlow.TIRED_FLOOR)


## Both sides' {NAME: energy} for a match to be played, side 0 the club (OriginalAssets.start_energy); only those not fresh.
static func for_match(c: C26Career, m: Dictionary, other: String) -> Array:
	var out := [{}, {}]
	for k in 2:
		var id := c.club if k == 0 else other
		for p in C26Market.squad(c, id).get("players", []):
			var e := energy(c, id, p, m)
			if e < 0.995:
				out[k][String(p.name).to_upper()] = e
	return out


## After a match (C26Career._on_result): m.energy, [[side, NAME, energy at the end]] home first, when it was played.
static func after(c: C26Career, m: Dictionary, elevens: Array) -> void:
	if not on():
		return
	var b := _book(c)
	var now := _when(c, m)
	for side in 2:
		var id := String(m.home if side == 0 else m.away)
		if id == c.club:
			if m.has("energy"):
				for e in m.energy:
					if int(e[0]) == side:
						b.mine[String(e[1])] = [clampf((1.0 - float(e[2])) / (1.0 - MatchFlow.TIRED_FLOOR), 0.0, 1.0), now]
			else:
				for p in elevens[side]:
					var before := (1.0 - energy(c, id, p, m)) / (1.0 - MatchFlow.TIRED_FLOOR)
					b.mine[String(p.name).to_upper()] = [minf(likely(p) + before, 1.0), now]
		b.days[id] = now


## "  ENERGY 78%" for the squad page, "" when he is fresh.
static func tag(c: C26Career, p: Dictionary, m := {}) -> String:
	var e := energy(c, c.club, p, m)
	return "  ENERGY %d%%" % roundi(e * 100.0) if e < SHOWN else ""
