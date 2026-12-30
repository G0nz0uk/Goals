class_name Teams
extends RefCounted
## Team data with the player's edits applied.
##
## Edits live in user://packs/edits.json as an overlay containing only changed fields, so a
## pack never contains the original team data and can be shared:
## {
##   "format": 1, "name": "My edits",
##   "teams": { "english.tms:Arsenal": {
##       "name": "...", "manager": "...", "default_tactic": 2, "kit": [9,4,3,12,7,1],
##       "players": { "0": {"name": "...", "position": 0, "shirt": 1, "role": 1, "skills": [..8],
##                          "look": {"skin": 2, "hair": 0, "eyes": 1, "tail": false}} } } }
## }
## Teams are keyed by their original file and name; players by their index in the squad.

const DIR := "user://packs"
## Overridable so tests never touch the player's own edits.
static var EDITS := DIR + "/edits.json"

static var _pack: Dictionary = {}
static var _loaded := false
static var changes := 0          # goes up when an edit may have changed (AlteredClubs.yours)


## The most letters in a player's name: a few of the game's own have 17 ("A.SAMARDALIAN II"), and cutting them at 15 made an export
## read back unchanged count as six changed teams (30 Dec).
const PLAYER_NAME := 17


static func pack() -> Dictionary:
	if not _loaded:
		_loaded = true
		_pack = {}
		if FileAccess.file_exists(EDITS):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(EDITS))
			if typeof(d) == TYPE_DICTIONARY:
				_pack = d
		if not _pack.has("teams"):
			_pack = {"format": 1, "name": "My edits", "teams": {}}
		for key in _pack.teams.keys():   # made before the clubs had names of the game's own
			var now := AlteredClubs.spec(key)
			if now != key:
				_pack.teams[now] = _pack.teams[key]
				_pack.teams.erase(key)
		changes += 1
	return _pack


## Not called reload: Godot's own Script.reload() would run instead and put the static variables
## back to their defaults, so a test's PATH went back to the player's own file (18 Dec).
static func reread() -> void:
	_loaded = false
	MatchDetails.elevens.clear()


## Original teams from a file, with edits applied.
static func load_file(file_name: String) -> Array[TeamFile.Team]:
	var teams := original(file_name)
	var edits: Dictionary = pack().teams
	for t in teams:
		var key := file_name + ":" + t.name
		if edits.has(key):
			apply(t, edits[key])
	return teams


static func original(file_name: String) -> Array[TeamFile.Team]:
	if C26Teams.is_file(file_name):  # the 2026/27 squads (OpenSWOS), when imported
		return C26Teams.teams(file_name)
	return TeamFile.decode(OriginalBinary.file(file_name))


## The disk's team files, as the original names them.
const DISK_FILES := [
	["european.tms", "European Clubs"], ["english.tms", "English League"], ["scotland.tms", "Scottish League"],
	["national.tms", "National Teams"], ["france.tms", "France"], ["german.tms", "Germany"],
	["italy.tms", "Italy"], ["spain.tms", "Spain"],
]


## Every team file: the disk's (`disk`: [[file, title]]), then the 2026/27 lists if imported.
static func all_files(disk: Array, upper := false) -> Array:
	var out := []
	for f in disk:
		out.append([f[0], String(f[1]).to_upper() if upper else String(f[1])])
	for f in C26Teams.files():
		out.append([f[0], String(f[1]).to_upper() if upper else String(f[1])])
	return out


## The team lists for Single Match, the League, practice and the team editor (owner, 5 Dec:
## "allow all 2026/27 teams in friendly and custom leagues and forget the old teams"): the
## 2026/27 lists only, once imported. The disk's teams come back with Options "Disk teams"
## (Settings teams/disk_teams) and are the only ones before anything is imported.
static func match_files(upper := false) -> Array:
	var c26 := all_files([], upper)
	if c26.is_empty() or disk_teams():
		return all_files(DISK_FILES, upper)
	return c26


static func disk_teams() -> bool:
	return bool(Settings.get_value("teams", "disk_teams"))


## `spec` if its list is one of match_files(), else a default pairing's team (side 0 home,
## 1 away): North London Red v West London Blue from the 2026/27 First Division when there, else the first two
## teams of the first list.
static func usable_spec(spec: String, side: int) -> String:
	spec = AlteredClubs.spec(spec)
	var files := match_files()
	var file := spec.get_slice(":", 0)
	for f in files:
		if f[0] == file and find(spec) != null:
			return spec
	if files.is_empty():
		return spec
	var first: String = files[0][0]
	var names := original(first).map(func(t): return t.name)
	var want: String = ["North London Red", "West London Blue"][clampi(side, 0, 1)]
	if want in names:
		return first + ":" + want
	return first + ":" + (names[mini(side, names.size() - 1)] if not names.is_empty() else "")


## Finds a team by "file.tms:Original Name" (edits applied), or null.
static func find(spec: String) -> TeamFile.Team:
	spec = AlteredClubs.spec(spec)
	var parts := spec.split(":", true, 1)
	if parts.size() < 2 or not parts[0].ends_with(".tms"):
		return null
	var originals := original(parts[0])
	var edited := load_file(parts[0])
	for i in originals.size():
		if originals[i].name == parts[1] or edited[i].name == parts[1]:
			return edited[i]
	return null


static func apply(t: TeamFile.Team, e: Dictionary) -> void:
	if e.has("name"): t.name = str(e.name)
	if e.has("manager"): t.manager = str(e.manager)
	if e.has("default_tactic"): t.default_tactic = TacticList.valid(int(e.default_tactic))
	if e.has("kit") and e.kit.size() == 6:
		var k := PackedByteArray()
		for i in 6:
			k.append(clampi(int(e.kit[i]), 0, 15 if i % 3 != 2 else 5))
		t.kit = k
	for key in e.get("players", {}):
		var i := int(key)
		if i < 0 or i >= t.players.size():
			continue
		var p := t.players[i]
		var pe: Dictionary = e.players[key]
		if pe.has("name"): p.name = str(pe.name).left(PLAYER_NAME)
		if pe.has("position"):
			p.position = clampi(int(pe.position), 0, 3)
			p.overall = 0   # edited: the player file's overall no longer fits him (PlayerRating)
		if pe.has("shirt"): p.shirt = clampi(int(pe.shirt), 0, 99)
		if pe.has("role"): p.role = clampi(int(pe.role), 0, 11)
		if pe.has("skills") and pe.skills.size() == 8:
			var s := PackedByteArray()
			for v in pe.skills:
				s.append(clampi(int(v), 0, TeamFile.SKILL_MAX))
			p.skills = s
			p.overall = 0
		if pe.has("look") and pe.look is Dictionary:
			p.look = Looks.clean(pe.look)
		if pe.has("value"): p.value_set = maxi(int(pe.value), 0)
		if pe.has("overall"): p.overall = clampi(int(pe.overall), 0, 99)   # set by hand (13 Dec); 0: worked out


## Only the fields of `edited` that differ from `orig`.
static func diff(orig: TeamFile.Team, edited: TeamFile.Team) -> Dictionary:
	var e := {}
	if edited.name != orig.name: e.name = edited.name
	if edited.manager != orig.manager: e.manager = edited.manager
	if edited.default_tactic != orig.default_tactic: e.default_tactic = edited.default_tactic
	if edited.kit != orig.kit: e.kit = Array(edited.kit)
	var players := {}
	for i in mini(orig.players.size(), edited.players.size()):
		var a := orig.players[i]
		var b := edited.players[i]
		var pe := {}
		if b.name != a.name: pe.name = b.name
		if b.position != a.position: pe.position = b.position
		if b.shirt != a.shirt: pe.shirt = b.shirt
		if b.role != a.role: pe.role = b.role
		if b.skills != a.skills: pe.skills = Array(b.skills)
		if b.look != a.look: pe.look = b.look.duplicate()
		if b.value_set != a.value_set: pe.value = b.value_set
		if b.overall != a.overall or (b.overall > 0 and (pe.has("skills") or pe.has("position"))):
			pe.overall = b.overall   # with new skills apply() forgets the one he had
		if not pe.is_empty():
			players[str(i)] = pe
	if not players.is_empty():
		e.players = players
	return e


## Stores the edits for one team (keyed by its original name); an empty diff removes them.
static func save_team(file_name: String, orig: TeamFile.Team, edited: TeamFile.Team) -> void:
	var p := pack()
	var key := file_name + ":" + orig.name
	var d := diff(orig, edited)
	if d.is_empty():
		p.teams.erase(key)
	else:
		p.teams[key] = d
	write()


static func write() -> void:
	changes += 1
	League.strengths.clear()
	League.figures.clear()
	MatchDetails.elevens.clear()
	DirAccess.make_dir_recursive_absolute(EDITS.get_base_dir())
	var f := FileAccess.open(EDITS, FileAccess.WRITE)
	f.store_string(JSON.stringify(pack(), "  "))
	f.close()


## Warnings for squads the original couldn't field properly.
static func validate(t: TeamFile.Team) -> PackedStringArray:
	var out := PackedStringArray()
	var shirts := {}
	var roles := {}
	for p in t.players:
		if p.shirt >= 1 and p.shirt <= 11:
			if shirts.has(p.shirt):
				out.append("Shirt %d is used twice (shirts 1-11 are the starting XI)." % p.shirt)
			shirts[p.shirt] = p
			if p.role < 1 or p.role > 11:
				out.append("%s starts (shirt %d) but has no formation role 1-11." % [p.name, p.shirt])
			elif roles.has(p.role):
				out.append("Formation role %d is given to two starters." % p.role)
			roles[p.role] = true
	for n in range(1, 12):
		if not shirts.has(n):
			out.append("Nobody wears shirt %d." % n)
	if t.players.size() > 30:
		out.append("More than 30 players; the original's team slot holds 30.")
	return out
