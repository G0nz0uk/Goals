class_name ReplayStore
extends RefCounted
## Saved action replays (the original saved replays to a data disk). A replay is the
## per-tick draw lists of the match view plus what's needed to draw them again: teams,
## pitch. It holds positions from the player's own match and no original game data.
##
## v2 (owner, 21 Dec: "how can we share goals saved between friends?"): the file has the teams in it too (team_data), so a
## career's goal, or one by an edited team, looks the same on a friend's computer. Not the disks' own teams, nor a stand-in's
## players (C26Squads.team_for): those are original game data, so only the name goes and the friend's own disks give the rest.
## Nor the manager's name, which may be the player's. A file dropped on the window is watched, and kept if wanted (open_dropped).

## Overridable for tests.
static var DIR := "user://replays"
const FORMAT := 3  # 3: player entries hold raw pose + anchor (resolved per view)

## A replay chosen on the Replays screen, for the match view to play on load.
static var pending: Dictionary = {}
## Menu screen to show when the menu next loads (back from watching a replay).
static var return_screen := ""
## The file of the replay being watched when it was dropped on the window and isn't in the folder yet ("" otherwise).
static var offered := ""
const MOST_BYTES := 8_000_000    # a file bigger than this isn't a replay (they're under 1 MB)
const MOST_UPDATES := 5000
const PITCHES := ["norm", "wet", "muddy", "wembl", "snow", "dry", "plastic", "thaw"]


## The folder in use: --replay-dir= (tests) or DIR.
static func folder() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--replay-dir="):
			return a.substr(13)
	return DIR


static func save(history: Array, home: String, away: String, pitch: String, score: Array, more := {}) -> String:
	var DIR := folder()
	DirAccess.make_dir_recursive_absolute(DIR)
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var safe := func(spec: String) -> String: return spec.get_slice(":", 1).validate_filename().replace(" ", "_")
	var teams: Array = more.get("teams", [{}, {}])
	var title := func(k: int, spec: String) -> String: return safe.call("x:" + String(teams[k].name).capitalize()) if spec.begins_with("c26:") and teams[k].has("name") else safe.call(spec)
	var named := [title.call(0, home), title.call(1, away)]
	if int(more.get("home_side", 0)) == 1:   # the home team first (22 Dec)
		named.reverse()
	var path := DIR.path_join("%s_%s_v_%s.replay" % [stamp, named[0], named[1]])
	var f := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_var({"format": FORMAT, "home": home, "away": away, "pitch": pitch, "score": score, "season": preload("res://scripts/match/v2_season.gd").now,
		"saved": Time.get_datetime_string_from_system(), "history": history}.merged(more))
	f.close()
	return path


static func list() -> PackedStringArray:
	var out := PackedStringArray()
	var DIR := folder()
	var d := DirAccess.open(DIR)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".replay"):
			out.append(DIR.path_join(f))
	out.sort()
	out.reverse()  # newest first (names start with the date)
	return out


static func load_file(path: String) -> Dictionary:
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return {}
	var d: Variant = f.get_var()   # never objects, so nothing in a file from someone else can run
	f.close()
	_older(d)
	return d if valid(d) else {}


## A goal saved before the dugouts clapped (1.3.24, V2Cheer): the staff's old jumping about isn't drawn any more, so they just stand.
static func _older(d: Variant) -> void:
	if not d is Dictionary or not d.get("history") is Array:
		return
	for h in d.history:
		if h is Dictionary and h.get("list") is Dictionary:
			for e in h.list.values():
				if e is Dictionary and e.get("cheer") is Dictionary and e.has("sleeve") and e.has("lift"):
					e.erase("cheer")


# --- the teams in the file

## A side's team for the file: {} for a team of the disks (its spec is enough).
static func team_data(spec: String, t: TeamFile.Team) -> Dictionary:
	if t == null or not (spec.begins_with("c26:") or C26Teams.is_file(spec.get_slice(":", 0))):
		return {}
	if t.stand_in != "":
		return {"name": t.name, "stand_in": t.stand_in}
	var shown := {"shown": AlteredClubs.team_name(t)} if t.has_meta("shown") else {}   # the player's own name for a career's club
	var players := []
	for p in t.players:
		players.append([p.name, p.position, p.shirt, p.role, p.skills, p.overall, p.look])
	return {"name": t.name, "small_club": t.small_club, "tactic": t.get_meta("numbers_from", t.default_tactic), "kit": t.kit, "players": players}.merged(shown)


## The team back from team_data(), or null when it isn't one.
static func team_from(d: Dictionary) -> TeamFile.Team:
	if not d.get("name") is String:
		return null
	var name: String = String(d.name).left(40)
	if d.get("stand_in") is String:
		return C26Squads.team_for(String(d.stand_in), name, {})
	if not d.get("kit") is PackedByteArray or d.kit.size() != 6 or not d.get("players") is Array or d.players.size() > 60:
		return null
	var t := TeamFile.Team.new()
	t.name = name
	t.index_name = name
	t.small_club = String(d.small_club).left(60) if d.get("small_club") is String else ""
	t.default_tactic = TacticList.valid(int(d.tactic)) if d.get("tactic") is int else 2
	for i in 6:
		t.kit.append(clampi(d.kit[i], 0, 5 if i % 3 == 2 else 15))
	for r in d.players:
		if not r is Array or r.size() < 7 or not r[0] is String or not r[1] is int or not r[2] is int or not r[3] is int \
				or not r[4] is PackedByteArray or r[4].size() != 8 or not r[5] is int or not r[6] is Dictionary:
			return null
		var p := TeamFile.Player.new()
		p.name = String(r[0]).left(40)
		p.position = clampi(r[1], 0, 3)
		p.shirt = clampi(r[2], 0, 99)
		p.role = clampi(r[3], 0, 11)
		p.skills = r[4]
		p.overall = clampi(r[5], 0, 99)
		p.look = Looks.clean(r[6])
		t.players.append(p)
	if d.get("shown") is String:
		t.set_meta("shown", String(d.shown).left(40))
	return t if t.lineup().size() == 11 else null


## Puts a loaded replay's teams and pitch in place for the match view.
static func select(d: Dictionary) -> void:
	var specs := [String(d.home), String(d.away)]
	var teams: Array = d.get("teams", [{}, {}])
	for k in 2:
		if specs[k].begins_with("c26:") and teams[k].is_empty():
			specs[k] = _career_club(specs[k])
	OriginalAssets.select_teams(specs[0], specs[1])
	for k in 2:
		if not teams[k].is_empty():
			OriginalAssets.match_team[k] = team_from(teams[k])
	OriginalAssets.single_swapped = int(d.get("home_side", 0)) == 1
	OriginalAssets.c26_country = String(d.get("country", ""))
	OriginalAssets.c26_televised = d.get("televised") == true
	var led = d.get("led", [])
	OriginalAssets.c26_led = led.filter(func(x): return x in ["w", "e", "n", "s"]) if led is Array else []
	OriginalAssets.c26_heated = false
	OriginalAssets.pitch_surface = d.pitch
	preload("res://scripts/match/v2_season.gd").replay = str(d.get("season", ""))


## A career's goal saved before 1.3.18 has only the club's id: the same club in the team lists, if there.
static func _career_club(spec: String) -> String:
	var id := spec.get_slice(":", 1)
	for f in C26Teams.files():
		for t in Teams.load_file(f[0]):
			var slug := t.name.to_lower().replace(" ", "_")
			if slug == id or (t.name.length() == 19 and id.begins_with(slug)):
				return "%s:%s" % [f[0], t.name]
	return spec


# --- a file from someone else

const _TYPES := {"at": TYPE_VECTOR2, "off": TYPE_VECTOR2, "anchor": TYPE_VECTOR2, "raw": TYPE_INT, "side": TYPE_STRING, "tex": TYPE_STRING,
	"src": TYPE_RECT2, "layer": TYPE_INT, "look": TYPE_VECTOR4I, "kit": TYPE_VECTOR2I, "who": TYPE_VECTOR2I, "kside": TYPE_INT, "save": TYPE_STRING,
	"marker": TYPE_BOOL, "keeper": TYPE_BOOL, "touchline": TYPE_BOOL, "helmet": TYPE_BOOL, "tail": TYPE_BOOL, "dot": TYPE_BOOL, "colour": TYPE_COLOR,
	"card": TYPE_INT, "arms": TYPE_ARRAY, "cheer": TYPE_FLOAT, "lift": TYPE_FLOAT, "sleeve": TYPE_COLOR, "spin": TYPE_QUATERNION}
const _SIDES := ["s1", "s2", "police", "steward", "manager", "coach0", "coach1", "referee"]


## Whether what a file held is a replay the match view can draw.
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.get("format") is int or d.format != FORMAT:
		return false
	if not d.get("home") is String or not d.get("away") is String or not d.get("pitch") is String or not d.pitch in PITCHES:
		return false
	if not d.get("score") is Array or d.score.size() != 2 or not d.score.all(func(n): return n is int):
		return false
	if not d.get("country", "") is String or not d.get("home_side", 0) is int or not d.get("swapped", false) is bool:
		return false
	var teams: Variant = d.get("teams", [{}, {}])
	if not teams is Array or teams.size() != 2:
		return false
	for t in teams:
		if not t is Dictionary or (not t.is_empty() and team_from(t) == null):
			return false
	if not d.get("history") is Array or d.history.size() < 2 or d.history.size() > MOST_UPDATES:
		return false
	for h in d.history:
		if not h is Dictionary or not h.get("list") is Dictionary or not h.get("camera") is Vector2 or not h.camera.is_finite() \
				or not h.get("frame") is int or h.list.size() > 200:
			return false
		for id in h.list:
			if not _entry(h.list[id]):
				return false
	return true


static func _entry(e: Variant) -> bool:
	if not e is Dictionary or not e.get("at") is Vector2 or not e.at.is_finite():
		return false
	for k in e:
		if _TYPES.has(k) and typeof(e[k]) != _TYPES[k]:
			return false
	if e.has("dot"):
		return e.has("off")
	if e.has("tex"):
		return e.tex in ["ball", "shadow"] and e.has("src") and e.has("off") and e.has("layer")
	if e.has("arms") and (e.arms.size() != 4 or not e.arms[0] is int or not e.arms[1] is Vector2 or not e.arms[2] is bool or not e.arms[3] is Color):
		return false
	if e.has("cheer") and not (e.has("sleeve") and is_finite(e.cheer)):
		return false
	if e.has("kit") and not e.kit.x in [0, 1]:
		return false
	return e.has("raw") and e.has("anchor") and (e.get("keeper", false) or e.get("side", "") in _SIDES)


## Files dropped on the window. One saved goal: it's `pending`, to be watched (and `offered`, when it isn't in the folder yet).
## Several: all kept. Returns what to tell the player ("" when there's nothing to say, or none was a replay).
static func open_dropped(paths: PackedStringArray) -> String:
	var good := []
	var mine := 0
	for p in paths:
		if not p.to_lower().ends_with(".replay"):
			continue
		mine += 1
		var d := load_file(p) if _size(p) <= MOST_BYTES else {}
		if not d.is_empty():
			good.append([p, d])
	if mine == 0:
		return ""
	if good.is_empty():
		return "That saved goal could not be read (is it from another version?)"
	if good.size() == 1 and mine == 1:
		pending = good[0][1]
		offered = "" if kept(good[0][0]) != "" else good[0][0]
		return ""
	var n := 0
	for g in good:
		if keep(g[0]) != "":
			n += 1
	return "%d of %d saved goals added" % [n, mine]


static func _size(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f else 0


## The file in the folder that is the same as this one, or "".
static func kept(path: String) -> String:
	var size := _size(path)
	var sum := ""
	for f in list():
		if _size(f) == size:
			if sum == "":
				sum = FileAccess.get_sha256(path)
			if FileAccess.get_sha256(f) == sum:
				return f
	return ""


## Copies a file from elsewhere into the folder; never over another. Returns where it is ("" when it couldn't be).
static func keep(path: String) -> String:
	var there := kept(path)
	if there != "":
		return there
	DirAccess.make_dir_recursive_absolute(folder())
	var name := path.get_file().get_basename().validate_filename().left(120)
	var to := folder().path_join(name + ".replay")
	var n := 2
	while FileAccess.file_exists(to):
		to = folder().path_join("%s (%d).replay" % [name, n])
		n += 1
	var bytes := FileAccess.get_file_as_bytes(path)
	var f := FileAccess.open(to, FileAccess.WRITE)
	if bytes.is_empty() or f == null:
		return ""
	f.store_buffer(bytes)
	f.close()
	return to
