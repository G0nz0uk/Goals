class_name TeamCsv
## Teams and players to and from a CSV file (owner, 5 Dec: "allow for player and team data to be
## exported to something like a csv and imported"), for editing in a spreadsheet.
##
## One row per player; the team's own fields (name, manager, tactic, kits) repeat on each of its
## rows, and are read from its first row only. `list` and `team` (the team's file and its original name) say which team a row belongs
## to and must stay as exported; `player` is the player's place in the squad (0 first).
## Importing applies the differences as edits (Teams' edits.json, as the team editor saves them):
## the team files themselves are never changed, and "Revert to original" in the editor undoes
## them. After `ponytail`, weekly_wage is for reading and is ignored on import; a value other
## than the worked-out one is kept as set by hand (7 Dec), an empty one is worked out. The overall
## (13 Dec, the owner): a number other than the one he had is kept as set by hand; left as it was,
## the skills decide (worked out again if they changed).
## Look columns: empty is "picked by the game"; skin 1-5, hair black/dark brown/brown/blond/ginger,
## eyes dark/brown/blue/green, ponytail yes/no.
## New 2026/27 careers start from the edited squads (Options "Edited squads in the career",
## C26Squads.with_edits); a career already started keeps its own (with the transfers made).
##
## export_changes() (23 Dec, so that players can send each other corrections) writes only the players and teams changed here, with
## SAME in every cell that wasn't: importing it leaves those as they are. Its extra column, `was`, is the name in the
## game's squads: a row whose place has somebody else in it by now is left out and reported.

const SAME := "-"

const PATH := "user://packs/export/teams.csv"   # before 7 Dec (still read if teams.csv isn't in folder())


## Where the CSVs go (owner, 7 Dec: on the Deck the export couldn't be found, in a hidden
## folder): a "Goals" folder in the player's Documents (Documents/Goals on Windows, ~/Documents/Goals
## on Linux and the Deck); the game's own folder if there is no Documents.
static func folder() -> String:
	var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs == "":
		docs = OS.get_environment("HOME").path_join("Documents") if OS.get_environment("HOME") != "" else ""
	return docs.path_join("Goals") if docs != "" else ProjectSettings.globalize_path(PATH.get_base_dir())


static func default_path() -> String:
	return folder().path_join("teams.csv")
const HEADER := ["list", "file", "team", "name", "manager", "tactic", "kit1_main", "kit1_second", "kit1_style",
	"kit2_main", "kit2_second", "kit2_style", "player", "player_name", "position", "shirt", "role",
	"pace", "stamina", "resilience", "aggression", "passing", "shooting", "tackling", "keeping",
	"skin", "hair", "eyes", "ponytail", "overall", "value", "weekly_wage"]
const POSITIONS := ["G", "D", "M", "F"]
const HAIR_WORDS := ["black", "dark brown", "brown", "blond", "ginger"]
const EYE_WORDS := ["dark", "brown", "blue", "green"]


## Writes every team of `files` ([[file, title]], Teams.match_files()) with edits applied.
## {ok, path, teams, players, error}.
static func export_all(files: Array, path := "") -> Dictionary:
	if path == "":
		path = default_path()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "can't write %s" % ProjectSettings.globalize_path(path)}
	f.store_csv_line(PackedStringArray(HEADER))
	var teams := 0
	var players := 0
	for entry in files:
		var file := String(entry[0])
		var originals := Teams.original(file)
		var edited := Teams.load_file(file)
		for i in edited.size():
			var t := edited[i]
			teams += 1
			for k in t.players.size():
				f.store_csv_line(PackedStringArray(_row(String(entry[1]), file, originals[i].name, t, k)))
				players += 1
	f.close()
	return {"ok": true, "path": ProjectSettings.globalize_path(path), "teams": teams, "players": players}


static func changes_path() -> String:
	return folder().path_join("my-changes.csv")


## {ok, path, teams, players, error}; no file when nothing is changed (teams 0).
static func export_changes(files: Array, path := "") -> Dictionary:
	if path == "":
		path = changes_path()
	var rows := []
	var teams := 0
	var players := 0
	var edits: Dictionary = Teams.pack().teams
	for entry in files:
		var file := String(entry[0])
		if not edits.keys().any(func(k): return String(k).begins_with(file + ":")):
			continue
		var originals := Teams.original(file)
		var edited := Teams.load_file(file)
		for i in edited.size():
			var d := Teams.diff(originals[i], edited[i])
			if d.is_empty():
				continue
			teams += 1
			var changed: Dictionary = d.get("players", {})
			players += changed.size()
			for k in changed.keys() if not changed.is_empty() else ["0"]:   # the team's own changes need a row too
				rows.append(_changed_row(String(entry[1]), file, originals[i], edited[i], int(k), d))
	if rows.is_empty():
		return {"ok": true, "path": "", "teams": 0, "players": 0}
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "can't write %s" % ProjectSettings.globalize_path(path)}
	f.store_csv_line(PackedStringArray(HEADER + ["was"]))
	for row in rows:
		f.store_csv_line(PackedStringArray(row))
	f.close()
	return {"ok": true, "path": ProjectSettings.globalize_path(path), "teams": teams, "players": players}


static func _changed_row(list: String, file: String, was: TeamFile.Team, t: TeamFile.Team, k: int, d: Dictionary) -> Array:
	var row := _row(list, file, was.name, t, k)
	var old := _row(list, file, was.name, was, k)
	var e: Dictionary = d.get("players", {}).get(str(k), {})
	for i in HEADER.size():
		match HEADER[i]:
			"list", "file", "team", "player":
				pass
			"overall":   # only one set by hand: the skills decide the others
				if not e.has("overall") or t.players[k].overall <= 0:
					row[i] = SAME
			"value":
				if not e.has("value"):
					row[i] = SAME
				elif t.players[k].value_set <= 0:
					row[i] = ""   # worked out again
			"weekly_wage":
				row[i] = SAME
			_:
				if row[i] == old[i]:
					row[i] = SAME
	return row + [was.players[k].name]


static func _row(list: String, file: String, key: String, t: TeamFile.Team, k: int) -> Array:
	var p := t.players[k]
	var row := [list, file, key, t.name, t.manager, TacticList.name_of(t.default_tactic)]
	for v in t.kit:
		row.append(str(v))
	row += [str(k), p.name, POSITIONS[clampi(p.position, 0, 3)], str(p.shirt), str(p.role)]
	for v in p.skills:
		row.append(str(v))
	row.append(str(int(p.look.skin) + 1) if p.look.has("skin") else "")
	row.append(HAIR_WORDS[int(p.look.hair)] if p.look.has("hair") else "")
	row.append(EYE_WORDS[int(p.look.eyes)] if p.look.has("eyes") else "")
	row.append(("yes" if p.look.tail else "no") if p.look.has("tail") else "")
	row.append(str(PlayerRating.of(p)))
	row.append(str(PlayerRating.value_of(p)))
	row.append(str(PlayerRating.wage_of(p, t.name)))
	return row


## A spreadsheet's file ready to read, whatever program saved it: Excel's plain "CSV" has the accents in Windows' own letters and its
## "Unicode text" is UTF-16, so those are put into UTF-8 in a copy first.
static func open(path: String) -> FileAccess:
	var b := FileAccess.get_file_as_bytes(path)
	var text := ""
	if b.size() > 1 and ((b[0] == 0xFF and b[1] == 0xFE) or (b[0] == 0xFE and b[1] == 0xFF)):
		text = b.get_string_from_utf16()
	elif not _is_utf8(b):
		var out := PackedByteArray()
		for v in b:
			if v < 0x80:
				out.append(v)
			else:
				out.append_array(String(WINDOWS.get(v, char(v))).to_utf8_buffer())
		text = out.get_string_from_utf8()
	if text == "":
		return FileAccess.open(path, FileAccess.READ)
	DirAccess.make_dir_recursive_absolute(READ_AS.get_base_dir())
	var f := FileAccess.open(READ_AS, FileAccess.WRITE)
	if f == null:
		return null
	f.store_string(text.trim_prefix("\ufeff"))
	f.close()
	return FileAccess.open(READ_AS, FileAccess.READ)


const READ_AS := "user://packs/_reading.csv"
const WINDOWS := {0x8A: "Š", 0x8C: "Œ", 0x8E: "Ž", 0x91: "'", 0x92: "'", 0x93: "'", 0x94: "'", 0x96: "-", 0x97: "-", 0x9A: "š", 0x9C: "œ", 0x9E: "ž", 0x9F: "Ÿ"}


static func _is_utf8(b: PackedByteArray) -> bool:
	var i := 0
	while i < b.size():
		var v := b[i]
		if v < 0x80:
			i += 1
			continue
		var more := 1 if v >= 0xC2 and v < 0xE0 else (2 if v >= 0xE0 and v < 0xF0 else (3 if v >= 0xF0 and v < 0xF5 else 0))
		if more == 0 or i + more >= b.size():
			return false
		for k in more:
			if (b[i + 1 + k] & 0xC0) != 0x80:
				return false
		i += more + 1
	return true


## What the columns are parted by: a comma, or in much of Europe (where a comma is the decimal point) a semicolon; or a tab.
static func separator(f: FileAccess) -> String:
	var line := f.get_line()
	f.seek(0)
	var best := ","
	for s in [";", "\t"]:
		if line.count(s) > line.count(best):
			best = s
	return best


## Reads a CSV written by export_all (columns found by their header names, so a spreadsheet may
## reorder them or leave some out) and saves the differences as edits.
## {ok, teams (changed), rows, errors: ["line 12: ..."]}.
static func import_file(path := "") -> Dictionary:
	if path == "":
		path = default_path() if FileAccess.file_exists(default_path()) or not FileAccess.file_exists(PATH) else PATH
	var f := open(path)
	if f == null:
		return {"ok": false, "teams": 0, "rows": 0, "errors": ["can't read %s" % ProjectSettings.globalize_path(path)]}
	var by := separator(f)
	var head := f.get_csv_line(by)
	var col := {}
	for i in head.size():
		col[head[i].strip_edges().to_lower()] = i
	var errors := []
	for need in ["file", "team", "player"]:
		if not col.has(need):
			errors.append("no '%s' column" % need)
	if not errors.is_empty():
		return {"ok": false, "teams": 0, "rows": 0, "errors": errors}
	var edited := {}     # "file:team" -> [file, original team, edited team]
	var loaded := {}     # file -> [originals, edited]
	var rows := 0
	var line := 1
	var first := false
	while not f.eof_reached():
		var r := f.get_csv_line(by)
		line += 1
		if r.size() <= 1 and (r.is_empty() or r[0].strip_edges() == ""):
			continue
		var field := func(name: String) -> String:
			var v: String = r[col[name]].strip_edges() if col.has(name) and col[name] < r.size() else ""
			return v if v != SAME else ""
		var key := AlteredClubs.spec(String(field.call("file")) + ":" + String(field.call("team")))   # a file from before may have the real names
		var file := key.get_slice(":", 0)
		var team := key.substr(file.length() + 1)
		if not edited.has(key):
			if not loaded.has(file):
				loaded[file] = [Teams.original(file), Teams.load_file(file)]
			var found := -1
			for i in loaded[file][0].size():
				if loaded[file][0][i].name == team:
					found = i
			if found < 0:
				errors.append("line %d: no team '%s' in %s" % [line, field.call("team"), file])
				continue
			edited[key] = [file, loaded[file][0][found], loaded[file][1][found]]
			first = true
		var t: TeamFile.Team = edited[key][2]
		var e := _apply_row(t, field, func(name: String) -> bool: return col.has(name) and (col[name] >= r.size() or r[col[name]].strip_edges() != SAME), line, first)
		first = false
		errors.append_array(e)
		rows += 1
		if errors.size() > 50:
			errors.append("(stopped after 50 problems)")
			break
	f.close()
	var changed := 0
	var p := Teams.pack()
	for key in edited:
		var d := Teams.diff(edited[key][1], edited[key][2])
		var old: Dictionary = p.teams.get(key, {})
		if _same(d, old):
			continue
		changed += 1
		if d.is_empty():
			p.teams.erase(key)
		else:
			p.teams[key] = d
	if changed > 0:
		Teams.write()
	return {"ok": true, "teams": changed, "rows": rows, "errors": errors}


## The same edits once read back from JSON (numbers as floats).
static func _same(a: Dictionary, b: Dictionary) -> bool:
	return JSON.stringify(JSON.parse_string(JSON.stringify(a))) == JSON.stringify(JSON.parse_string(JSON.stringify(b)))


## One row's fields onto the team (its team fields only from the team's first row); returns its
## problems.
static func _apply_row(t: TeamFile.Team, field: Callable, has: Callable, line: int, first: bool) -> Array:
	var errs := []
	var num := func(name: String, lo: int, hi: int, current: int) -> int:
		var s: String = field.call(name)
		if s == "":
			return current
		if not s.is_valid_int() or int(s) < lo or int(s) > hi:
			errs.append("line %d: %s '%s' should be a whole number %d-%d" % [line, name, s, lo, hi])
			return current
		return int(s)
	if not first:
		return _apply_player(t, field, has, line, errs, num)
	if field.call("name") != "":
		t.name = String(field.call("name")).left(19)
	if field.call("manager") != "":
		t.manager = String(field.call("manager")).left(19)
	var tactic: String = field.call("tactic")
	if tactic != "":
		var i := TacticList.names().find(tactic)
		if i < 0 and tactic.is_valid_int():
			i = int(tactic)
		if i < 0 or i >= TacticList.count():
			errs.append("line %d: tactic '%s' isn't one of %s" % [line, tactic, ", ".join(PackedStringArray(TacticList.names()))])
		else:
			t.default_tactic = i
	var kit_cols := ["kit1_main", "kit1_second", "kit1_style", "kit2_main", "kit2_second", "kit2_style"]
	for k in 6:
		t.kit[k] = num.call(kit_cols[k], 0, 15 if k % 3 != 2 else 5, t.kit[k])
	return _apply_player(t, field, has, line, errs, num)


static func _apply_player(t: TeamFile.Team, field: Callable, has: Callable, line: int, errs: Array, num: Callable) -> Array:
	var idx := String(field.call("player"))
	if not idx.is_valid_int() or int(idx) < 0 or int(idx) >= t.players.size():
		errs.append("line %d: player '%s' should be 0-%d (the squad's order)" % [line, idx, t.players.size() - 1])
		return errs
	var p := t.players[int(idx)]
	var expected := AlteredNames.of(String(field.call("was")))
	if expected != "" and not p.name.to_upper() in [expected, String(field.call("player_name")).to_upper().left(Teams.PLAYER_NAME)]:
		errs.append("line %d: %s's place in %s has %s in it now, so it was left out" % [line, expected, t.name, p.name])
		return errs
	var was := [p.position, p.skills.duplicate()]
	var rating_was := PlayerRating.of(p)
	var overall_was := p.overall
	if field.call("player_name") != "":
		p.name = String(field.call("player_name")).to_upper().left(Teams.PLAYER_NAME)
	var pos := String(field.call("position")).to_upper()
	if pos != "":
		if pos in POSITIONS:
			p.position = POSITIONS.find(pos)
		else:
			errs.append("line %d: position '%s' should be G, D, M or F" % [line, pos])
	p.shirt = num.call("shirt", 0, 99, p.shirt)
	p.role = num.call("role", 0, 11, p.role)
	var skill_cols := ["pace", "stamina", "resilience", "aggression", "passing", "shooting", "tackling", "keeping"]
	for k in 8:
		if k < p.skills.size():
			p.skills[k] = num.call(skill_cols[k], 0, TeamFile.SKILL_MAX, p.skills[k])
	if p.position != was[0] or p.skills != was[1]:
		p.overall = 0   # the player file's overall no longer fits him (PlayerRating)
		if p.position == was[0] and range(p.skills.size()).all(func(k): return absi(p.skills[k] - was[1][k]) <= 2):
			p.overall = overall_was   # a point or two is how the game's differ from the real ones (tests/nudge_skills.gd): the same man
	var typed_overall := String(field.call("overall")).strip_edges() if has.call("overall") else ""
	if typed_overall.is_valid_int() and int(typed_overall) != rating_was:
		p.overall = clampi(int(typed_overall), 1, 99)
	_look(p, "skin", has, String(field.call("skin")), ["1", "2", "3", "4", "5"], errs, line)
	_look(p, "hair", has, String(field.call("hair")).to_lower(), HAIR_WORDS, errs, line)
	_look(p, "eyes", has, String(field.call("eyes")).to_lower(), EYE_WORDS, errs, line)
	var tail := String(field.call("ponytail")).to_lower()
	if not has.call("ponytail"):
		pass
	elif tail in ["yes", "no"]:
		p.look.tail = tail == "yes"
	elif tail == "":
		p.look.erase("tail")
	else:
		errs.append("line %d: ponytail '%s' should be yes, no or empty" % [line, tail])
	# The value (owner, 7 Dec): a figure other than the worked-out one is set by hand; the same
	# figure or an empty cell goes back to working it out.
	if has.call("value"):
		var typed := C26Market.parse_money(String(field.call("value")))
		if typed < 0:
			errs.append("line %d: value '%s' should be an amount (15000000, 15m, 500k)" % [line, field.call("value")])
		else:
			p.value_set = 0
			var worked := PlayerRating.value_of(p)
			C26Market.as_before = true   # an export from before the values changed (19 Dec)
			var once := PlayerRating.value_of(p)
			C26Market.as_before = false
			p.value_set = typed if typed > 0 and typed != worked and typed != once else 0
	return errs


static func _look(p: TeamFile.Player, key: String, has: Callable, v: String, words: Array, errs: Array, line: int) -> void:
	if not has.call(key):
		return
	if v == "":
		p.look.erase(key)
	elif v in words:
		p.look[key] = words.find(v)
	else:
		errs.append("line %d: %s '%s' should be one of %s, or empty" % [line, key, v, ", ".join(words)])
