class_name Captains
extends RefCounted
## v2 (the owner, 27 Dec: "in all the teams you can show the captain with a (c) next to the player for example England is Hano, but usually
## it's one of the oldest experience player in the team"): who wears the armband, always one of the eleven. The real captain when he plays
## (data/captains.json, 2026/27), else the oldest good player: his age, up to OLD, counts most, then his overall rating; a goalkeeper
## a little less often. Shown only: nothing in a match depends on it. The rule's figures are v2's.

const FILE := "res://data/captains.json"
const OLD := 34
const BY_RATING := 0.3        # years an overall point is worth
const KEEPER := 3.0           # years a goalkeeper is behind
const UNKNOWN_AGE := 26
const BY_PLACE := [0.0, 2.5, 1.5, 0.0]   # years more for a defender or a midfielder where ages aren't known (the 1993 teams)
const MARK := " (C)"
const SMALL := ["AL", "EL", "DE", "DA", "DI", "VAN", "DER"]   # words too common in names to go by

static var _named := {}       # plain team name -> the captain's words
static var _read := false
static var _found := {}       # team's instance id -> [the squad as it was, captain]


static func _words(s: String) -> PackedStringArray:
	return s.to_upper().replace("-", " ").replace(".", " ").replace("'", "").split(" ", false)


## The real captain's name in words, [] when not known.
static func named(team_name: String) -> PackedStringArray:
	if not _read:
		_read = true
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
		if d is Dictionary:
			for k in d.get("captains", {}):
				_named[String(k).to_upper()] = _words(String(d.captains[k]))
	return _named.get(team_name.strip_edges().to_upper(), PackedStringArray())


## Whether `name` (as a team file has it: "V.VAN DINS", "RONDI") is the man in `words`: his last name, and no other first initial.
static func is_him(name: String, words: PackedStringArray) -> bool:
	var own := _words(AlteredNames.of(name))
	if words.is_empty() or own.is_empty():
		return false
	if own.size() == 1 or words.size() == 1:
		return words.has(own[-1]) or own.has(words[-1])
	var same := 0
	for w in words:
		if own.has(w) and not w in SMALL:
			same += 1
	if same >= 2:             # "HILAY-MIN SER" too
		return true
	return own[-1] == words[-1] and own[0][0] == words[0][0] and (own[0].length() == 1 or words[0].length() == 1)


static func _claim(p: TeamFile.Player) -> float:
	var age := UNKNOWN_AGE if p.born <= 0 else 2026 - p.born
	var place: float = BY_PLACE[clampi(p.position, 0, 3)] if p.born <= 0 else 0.0
	return minf(age, OLD) + place + BY_RATING * PlayerRating.of(p) - (KEEPER if p.position == 0 else 0.0)


static func pick(team_name: String, eleven: Array) -> TeamFile.Player:
	var words := named(AlteredClubs.of(team_name))
	var best: TeamFile.Player = null
	for p in eleven:
		if is_him(p.name, words):
			return p
		if best == null or _claim(p) > _claim(best):
			best = p
	return best


static func of(team: TeamFile.Team) -> TeamFile.Player:
	if team == null:
		return null
	var now := hash(team.name)
	for p in team.players:
		now = hash(now * 31 + p.get_instance_id() % 1000003 + p.shirt)
	var id := team.get_instance_id()
	if not _found.has(id) or _found[id][0] != now:
		if _found.size() > 200:
			_found.clear()
		var who := pick(team.name, team.lineup())
		_found[id] = [now, who.get_instance_id() if who else 0]
	return instance_from_id(_found[id][1]) as TeamFile.Player if _found[id][1] != 0 else null


## The captain's name in a career squad (C26Squads), "" if there is none.
static func in_squad(squad: Dictionary) -> String:
	if (squad.get("players", []) as Array).is_empty() or not squad.has("name"):
		return ""
	var who := of(C26Squads.to_team(squad))
	return who.name if who else ""


## " (C)" after the captain's name, "" after anyone else's.
static func mark(p, team: TeamFile.Team) -> String:
	return MARK if p != null and team != null and p == of(team) else ""
