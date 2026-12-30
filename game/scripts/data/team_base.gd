class_name TeamBase
extends RefCounted
## The teams and players that come with the game (owner, 18 Dec, of his exported teams.csv: "this file
## is what needs to be included in the game"). His spreadsheet, made into PATH by tools/export.ps1
## (tests/make_team_base.gd): for each 2026/27 team only what differs from the imported squads, as
## Teams' edits are kept. It lies under the player's own edits: every list, match, tournament and new
## career starts from it, and "Revert to original" in the team editor goes back to it.
##
## A player ratings file (PlayerFile) imported before this came is already in the owner's figures, so it
## is passed over; one imported since is the player's own choice and is used instead of this. The
## birth years a ratings file gave are kept either way (C26Teams._refresh).
## PATH is not in the repository (data/football/ is git-ignored): it goes out with the builds only.

const PATH := "res://data/football/teams_2627.json"
static var path := PATH                              # tests use their own
static var marker := "user://packs/team_base.json"   # {"base": which one, "file": the ratings file there was when it came}
static var mode := ""                                # "raw" (the squads as imported) and "none" (as before this): for making and testing it

static var _teams := {}
static var _read := ""


static func _file_time() -> int:
	return FileAccess.get_modified_time(PlayerFile.path) if FileAccess.file_exists(PlayerFile.path) else 0


static func active() -> bool:
	if mode != "" or _load().is_empty():
		return false
	if not PlayerFile.enabled():
		return true
	var seen = JSON.parse_string(FileAccess.get_file_as_string(marker)) if FileAccess.file_exists(marker) else null
	if not seen is Dictionary or String(seen.get("base", "")) != _read:
		seen = {"base": _read, "file": _file_time()}
		DirAccess.make_dir_recursive_absolute(marker.get_base_dir())
		var f := FileAccess.open(marker, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(seen))
			f.close()
	return int(seen.get("file", 0)) == _file_time()


## Changes when what it gives does (C26Teams rebuilds its lists).
static func stamp() -> String:
	return "%s:%s:%s" % [mode, active(), _read]


static func _load() -> Dictionary:
	if _read.begins_with(path + "|"):
		return _teams
	_teams = {}
	var text := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	_read = "%s|%d" % [path, hash(text)]
	var d = JSON.parse_string(text) if text != "" else null
	if d is Dictionary and d.get("teams") is Dictionary:
		_teams = d.teams
	return _teams


## What it changes of one team ("file:name", as Teams' edits), {} for nothing or when it isn't used.
static func of(key: String) -> Dictionary:
	return _load().get(key, {}) if active() else {}


## More than ratings (a name, a shirt, a manager, kits ...): the career's squads take these too.
static func more(e: Dictionary) -> bool:
	for k in e:
		if k != "players":
			return true
	for i in e.get("players", {}):
		for k in e.players[i]:
			if not k in ["skills", "overall"]:
				return true
	return false


## Makes it from an exported teams.csv. The figures are read as an import on this computer would
## read them (its ratings file gives the ages the worked-out values need), then kept as the
## differences from the squads as imported. {ok, teams, rows, errors}.
static func make(csv: String, out_path: String) -> Dictionary:
	var real_edits := Teams.EDITS
	Teams.EDITS = "user://_team_base_edits.json"
	if FileAccess.file_exists(Teams.EDITS):
		DirAccess.remove_absolute(Teams.EDITS)
	Teams.reread()
	mode = "none"
	var r := TeamCsv.import_file(csv)
	var files := C26Teams.files().map(func(f): return String(f[0]))
	var edited := {}
	for file in files:
		edited[file] = Teams.load_file(file)
		for t in edited[file]:   # a spreadsheet with the real names in it: they don't go into the game (30 Dec)
			t.manager = AlteredNames.of(t.manager)
			for p in t.players:
				p.name = AlteredNames.of(p.name)
	mode = "raw"
	var teams := {}
	for file in files:
		var raw := Teams.original(file)
		for i in raw.size():
			var d := Teams.diff(raw[i], edited[file][i])
			if not d.is_empty():
				teams[file + ":" + raw[i].name] = d
	mode = ""
	if FileAccess.file_exists(Teams.EDITS):
		DirAccess.remove_absolute(Teams.EDITS)
	Teams.EDITS = real_edits
	Teams.reread()
	if r.ok and r.errors.is_empty():
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f == null:
			return {"ok": false, "teams": 0, "rows": 0, "errors": ["can't write " + out_path]}
		f.store_string(JSON.stringify({"format": 1, "teams": teams}))
		f.close()
	return {"ok": r.ok and r.errors.is_empty(), "teams": teams.size(), "rows": r.rows, "errors": r.errors}
