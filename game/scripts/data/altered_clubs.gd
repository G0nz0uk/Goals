class_name AlteredClubs
extends RefCounted
## The clubs, leagues, cups and grounds have names of the game's own (the owner, 30 Dec: "club and league and cup names need to change
## too"), put into the data by tools/alter_clubs.py. of() turns a club's real name into the game's, for whatever still has the real one:
## the player's own disks and spreadsheets, and careers begun before this. FILE has no real name in it, only their fingerprints.
##
## Names of the player's own: a club's from the team editor or an imported teams.csv, wherever the career shows it (yours); a league's,
## a cup's or a ground's from names.csv (shown), which Extras > Import and export reads too.

const FILE := "res://data/altered_clubs.json"
const NAMES_CSV := "names.csv"
static var OWN := "user://packs/names.json"   # {"the game's name": "yours"}

static var _clubs := {}
static var _words := {}
static var _comps := {}
static var _files := {}
static var _slugs := {}
static var _known := {}
static var _yours := {}
static var _yours_of := -1
static var _own := {}
static var _shown := {}
static var _own_read := false


static func _load() -> void:
	if not _clubs.is_empty():
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if d is Dictionary:
		_clubs = d.get("clubs", {})
		_words = d.get("words", {})
		_comps = d.get("comps", {})
		_files = d.get("files", {})
		_slugs = d.get("slugs", {})


static func _print(s: String) -> String:
	return ("club:" + s).md5_text().left(10)


## The game's name for a club; one that isn't known, or is the game's already, as it is.
static func of(name: String) -> String:
	if _known.has(name):
		return _known[name]
	_load()
	var out := String(_clubs.get(_print(Stadiums.letters(name)), name))
	if out != name and name.length() > 5 and name == name.to_upper():
		out = out.to_upper()
	if _known.size() > 20000:
		_known.clear()
	_known[name] = out
	return out


## of(), for a file that spells clubs its own way: by the words that tell them apart (PlayerFile.club_words), sorted.
static func by_words(name: String, words: Array) -> String:
	var known := of(name)
	if known != name:
		return known
	var w := words.duplicate()
	w.sort()
	return String(_words.get(_print(" ".join(PackedStringArray(w))), name))


## A league's or cup's name, whole; capitals stay capitals.
static func comp(name: String) -> String:
	_load()
	var out := String(_comps.get(_print(name.to_lower()), ""))
	if out == "":
		return name
	return out.to_upper() if name == name.to_upper() else out


## "list.tms:Club" as edits, settings and spreadsheets have it.
static func spec(s: String) -> String:
	_load()
	var at := s.find(":")
	if at < 0:
		return file(s)
	var club := s.substr(at + 1)
	return file(s.left(at)) + ":" + (club if s.contains("nations") or not s.begins_with("c26_") else of(club))


static func file(s: String) -> String:
	_load()
	return String(_files.get(_print(s), s))


## A club's id in a career: abroad ("w_spain_...") and in non-league ("nl_...") it is made from the name.
static func id(s: String) -> String:
	if s.contains("|"):   # "club|player"
		return "|".join(Array(s.split("|")).map(func(p): return id(p)))
	if not (s.begins_with("w_") or s.begins_with("nl_")):
		return s
	_load()
	var at := s.find("_")
	while at >= 0:   # the longest end that is a club's
		var now := String(_slugs.get(_print(s.substr(at + 1)), ""))
		if now != "":
			return s.left(at + 1) + now
		at = s.find("_", at + 1)
	return s


## A saved career's club ids, and its league and cup names, wherever they are in it.
static func career(x):
	if x is Dictionary:
		for k in x.keys():
			var v = career(x[k])
			var n = _saved(k) if k is String else k
			if n is String and k is String and n != k:
				x.erase(k)
			x[n] = v
	elif x is Array:
		for i in x.size():
			x[i] = career(x[i])
	elif x is String:
		return _saved(x)
	return x


static func _saved(x: String) -> String:
	if x.length() < 5 or x.length() > 90:
		return x
	if x.contains(".tms:"):
		return spec(x)
	if x.begins_with("w_") or x.begins_with("nl_"):
		return id(x)
	return comp(x) if x.length() > 5 and x.length() < 42 else x


## A saved cup, league or tournament (to_dict's names: NAMES since they had the game's own).
const NAMES := 1
static func saved(d: Dictionary) -> Dictionary:
	return d if int(d.get("names", 0)) >= NAMES else career(d)


## The player's own name for a club, else the one given.
static func yours(name: String) -> String:
	var edits: Dictionary = Teams.pack().teams
	if _yours_of != Teams.changes:
		_yours_of = Teams.changes
		_yours.clear()
		for key in edits:
			if edits[key].has("name") and String(key).begins_with("c26_"):
				var club := String(key).get_slice(":", 1)
				_yours[club] = String(edits[key].name)
				_yours[club.to_upper()] = String(edits[key].name).to_upper()   # a career's squads have it in capitals
	if _yours.is_empty():
		return name
	return String(_yours.get(name, _yours.get(name.left(19).strip_edges(), name)))   # the lists have only 19 letters of the longest (31 Dec)


## A team's name for the screen (C26Squads.named).
static func team_name(t: TeamFile.Team) -> String:
	return String(t.get_meta("shown", t.name))


## Text for the screen, with the player's own names for the leagues, cups and grounds in it.
static func shown(text: String) -> String:
	if not _own_read:
		_own_read = true
		var d = JSON.parse_string(FileAccess.get_file_as_string(OWN)) if FileAccess.file_exists(OWN) else null
		_own = d if d is Dictionary else {}
	if _own.is_empty() or text.length() < 5:
		return text
	if _shown.has(text):
		return _shown[text]
	var was := text
	for name in _own:   # the longest first (import_names)
		if text.contains(name):
			text = text.replace(name, _own[name])
		else:
			var up: String = name.to_upper()
			if text.contains(up):
				text = text.replace(up, String(_own[name]).to_upper())
	if _shown.size() > 5000:
		_shown.clear()
	_shown[was] = text
	return text


## names.csv: "name" (the game's) and "yours". {ok, count}. An empty "yours" is left as the game has it.
static func import_names(path: String) -> Dictionary:
	var f := TeamCsv.open(path)
	if f == null:
		return {"ok": false, "count": 0}
	var by := TeamCsv.separator(f)
	var head := Array(f.get_csv_line(by)).map(func(h): return String(h).strip_edges().trim_prefix("﻿").to_lower())
	var a := head.find("name")
	var b := head.find("yours")
	if a < 0 or b < 0:
		return {"ok": false, "count": 0}
	var rows := []
	while not f.eof_reached():
		var r := f.get_csv_line(by)
		if r.size() > maxi(a, b) and r[a].strip_edges().length() >= 5 and r[b].strip_edges() != "" and r[a].strip_edges() != r[b].strip_edges():
			rows.append([r[a].strip_edges(), r[b].strip_edges()])
	rows.sort_custom(func(x, y): return x[0].length() > y[0].length())
	var d := {}
	for r in rows:
		d[r[0]] = r[1]
	DirAccess.make_dir_recursive_absolute(OWN.get_base_dir())
	var out := FileAccess.open(OWN, FileAccess.WRITE)
	if out == null:
		return {"ok": false, "count": 0}
	out.store_string(JSON.stringify(d, "", false))
	out.close()
	_own = d
	_own_read = true
	_shown.clear()
	return {"ok": true, "count": d.size()}


## Every league, cup and ground the game has a name for, with the player's own beside it.
static func export_names(path: String) -> int:
	_load()
	shown("     ")
	var names := {}
	for v in _comps.values():
		names[String(v)] = "league or cup"
	for v in StadiumNames.all():
		names[String(v)] = "ground"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return 0
	f.store_csv_line(PackedStringArray(["what", "name", "yours"]))
	for n in names:
		f.store_csv_line(PackedStringArray([names[n], n, String(_own.get(n, ""))]))
	f.close()
	return names.size()
