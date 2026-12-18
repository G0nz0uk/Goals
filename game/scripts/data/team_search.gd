class_name TeamSearch
extends RefCounted
## Finding a team or a player by name for EDIT TEAMS (andre, 18 Dec: "there should be a search section
## so we can quickly find and edit a team or player"). Every list's teams, edits applied. Accents and
## capitals don't matter; several words must all be there, so "saka arsenal" works. Order: names that
## begin with the words first, teams before players, then the higher overall.

const MOST := 80
var _entries := []   # [text to search, name, team, list title, file, team's original name, player (-1: the team), overall]


func _init(files: Array) -> void:
	for f in files:
		add(String(f[0]), String(f[1]))


func add(file: String, title: String) -> void:
	var originals := Teams.original(file)
	var edited := Teams.load_file(file)
	for i in edited.size():
		var t := edited[i]
		var club := PlayerFile.norm(t.name)
		_entries.append([club, t.name, t.name, title, file, originals[i].name, -1, PlayerRating.team_overall(t), club])
		for k in t.players.size():
			var p := t.players[k]
			var n := PlayerFile.norm(p.name)
			_entries.append([n + " " + club, p.name, t.name, title, file, originals[i].name, k, PlayerRating.of(p), n])


## After a team is edited: its list read again.
func again(file: String, title: String) -> void:
	_entries = _entries.filter(func(e): return e[4] != file)
	add(file, title)


## [{name, team, list, file, key (the team's original name), player (-1: a team), overall}], best first.
func find(text: String) -> Array:
	var words := PlayerFile.norm(text).split(" ", false)
	if words.is_empty() or "".join(words).length() < 2:
		return []
	var found := []
	for e in _entries:
		var all := true
		for w in words:
			if not (e[0] as String).contains(w):
				all = false
				break
		if not all:
			continue
		var own := " " + String(e[8])
		var rank := 3
		if own.strip_edges() == " ".join(words):
			rank = 0
		elif own.contains(" " + words[0]):
			rank = 1 if int(e[6]) < 0 else 2
		elif not own.contains(words[0]):
			rank = 4   # only his club has it
		found.append([rank, -int(e[7]), e])
	found.sort_custom(func(a, b):
		if a[0] != b[0]: return a[0] < b[0]
		if a[1] != b[1]: return a[1] < b[1]
		return a[2][0] < b[2][0])
	return found.slice(0, MOST).map(func(x):
		var e: Array = x[2]
		return {"name": e[1], "team": e[2], "list": e[3], "file": e[4], "key": e[5], "player": e[6], "overall": e[7]})
