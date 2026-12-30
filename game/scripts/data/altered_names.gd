class_name AlteredNames
extends RefCounted
## The names that come with the game are real players' and managers' with another first name and two to four letters of the surname
## altered (the owner, 30 Dec: "alter all the real names", and of a letter each: "too close"), done to the data itself by tools/alter_names.py. Someone's own squads may still have the real ones
## (a career begun before this, an imported CSV or ratings file), so whatever is looked up by name goes through of() first.
## FILE has no real name in it, only their fingerprints. An altered name is nobody's real one, so of() twice is the same as once.

const FILE := "res://data/altered_names.json"
const SUFFIX := ["II", "III", "IV", "JR", "JNR", "SR", "JUNIOR", "FILHO", "NETO"]
const SMALL := ["VAN", "VON", "DER", "DEN", "DE", "DA", "DI", "DO", "DOS", "DAS", "DEL", "LA", "LE", "EL", "AL", "BIN", "BEN", "AND", "TEN", "TER"]

static var _table := {}
static var _firsts := {}
static var _read := false
static var _known := {}   # name -> the game's


## "ANY SMITH" -> "ALF SMOTT"; a name that isn't known, or is the game's already, as it is. In capitals.
static func of(name: String) -> String:
	if _known.has(name):
		return _known[name]
	if not _read:
		_read = true
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
		_table = d.get("names", {}) if d is Dictionary else {}
		_firsts = d.get("firsts", {}) if d is Dictionary else {}
	var up := name.to_upper()
	var out := up
	var at := place(up)
	if at.y > at.x:
		var word := up.substr(at.x, at.y - at.x)
		var new := String(_table.get(_print(word), ""))
		if new != "":   # else the game's already, first name and all
			out = _first(up.substr(0, at.x)) + new + up.substr(at.y)
	if _known.size() > 100000:
		_known.clear()
	_known[name] = out
	return out


static func _print(word: String) -> String:
	return ("goals:" + word).md5_text().left(10)


## What comes before the surname, with the first name altered (tools/alter_names.py's first).
static func _first(before: String) -> String:
	var from := 0
	while from < before.length() and (before[from] < "A" or before[from] > "Z"):
		from += 1
	var to := from
	while to < before.length() and before[to] >= "A" and before[to] <= "Z":
		to += 1
	var word := before.substr(from, to - from)
	if word.length() < 3 or word in SUFFIX or word in SMALL:
		return before
	return before.substr(0, from) + String(_firsts.get(_print(word), word)) + before.substr(to)


## From and to of the word altered: the surname, else the only name (tools/alter_names.py's place).
static func place(up: String) -> Vector2i:
	var best := Vector2i.ZERO
	var longest := Vector2i.ZERO
	var from := -1
	for i in up.length() + 1:
		var c := up[i] if i < up.length() else " "
		if c >= "A" and c <= "Z":
			if from < 0:
				from = i
		elif from >= 0:
			var word := up.substr(from, i - from)
			if word.length() >= 3 and not word in SUFFIX and not word in SMALL:
				best = Vector2i(from, i)
			if word.length() >= 2 and word.length() >= longest.y - longest.x:
				longest = Vector2i(from, i)
			from = -1
	return best if best.y > 0 else longest
