class_name C26Pack
extends RefCounted
## A football pack for the 2026/27 career (docs/CAREER_2026_PLAN.md, B): the owner's own data,
## read at runtime from their zip or folder and kept in user://packs/<id>/pack.json, never in the
## project. Files: Teams.csv (team_id, team_name, country, division, tier, season),
## League_Rules.csv (division, tier, clubs, matches_per_club, win/draw/loss points,
## automatic_promotion, playoff_positions, playoff_winners, relegation_positions, notes),
## Cup_Rules.csv and Cup_Rounds.csv (kept as given; the structured cup rules are in
## res://data/career26_rules.json). Ranges such as "18-20" become [18, 19, 20].

const DIR := "user://packs"
const NEEDED := {
	"Teams.csv": ["team_id", "team_name", "division", "tier", "season"],
	"League_Rules.csv": ["division", "tier", "clubs", "matches_per_club", "win_points", "draw_points", "loss_points",
		"automatic_promotion", "playoff_positions", "playoff_winners", "relegation_positions"],
}
const OPTIONAL := ["Cup_Rules.csv", "Cup_Rounds.csv", "README_football.txt"]


## Rows of a CSV (first line the header) as dictionaries. Quotes ("a, b", "" for ") are honoured.
static func parse_csv(text: String) -> Array:
	var rows := []
	var fields := []
	var field := ""
	var quoted := false
	var i := 0
	text = text.replace("\r\n", "\n").replace("\r", "\n")
	while i < text.length():
		var ch := text[i]
		if quoted:
			if ch == "\"":
				if i + 1 < text.length() and text[i + 1] == "\"":
					field += "\""
					i += 1
				else:
					quoted = false
			else:
				field += ch
		elif ch == "\"":
			quoted = true
		elif ch == ",":
			fields.append(field)
			field = ""
		elif ch == "\n":
			fields.append(field)
			rows.append(fields)
			fields = []
			field = ""
		else:
			field += ch
		i += 1
	if field != "" or not fields.is_empty():
		fields.append(field)
		rows.append(fields)
	if rows.is_empty():
		return []
	var head: Array = rows[0].map(func(h): return String(h).strip_edges())
	var out := []
	for r in range(1, rows.size()):
		var row: Array = rows[r]
		if row.size() == 1 and String(row[0]).strip_edges() == "":
			continue
		var d := {}
		for c in head.size():
			d[head[c]] = String(row[c]).strip_edges() if c < row.size() else ""
		out.append(d)
	return out


## "1-3" -> [1, 2, 3]; "2" -> [2]; "" -> [].
static func positions(text: String) -> Array:
	text = text.strip_edges()
	if text == "":
		return []
	if "-" in text:
		var a := int(text.get_slice("-", 0))
		var b := int(text.get_slice("-", 1))
		return range(a, b + 1)
	return [int(text)]


## The pack from its files' text (name -> text): {ok, errors, id, season, teams, divisions,
## cup_rules, cup_rounds, readme}.
static func from_texts(files: Dictionary) -> Dictionary:
	var errors := []
	for name in NEEDED:
		if not files.has(name):
			errors.append("missing %s" % name)
	if not errors.is_empty():
		return {"ok": false, "errors": errors}
	var tables := {}
	for name in NEEDED:
		tables[name] = parse_csv(files[name])
		if tables[name].is_empty():
			errors.append("%s has no rows" % name)
			continue
		for col in NEEDED[name]:
			if not tables[name][0].has(col):
				errors.append("%s has no column %s" % [name, col])
	if not errors.is_empty():
		return {"ok": false, "errors": errors}
	var divisions := []
	for r in tables["League_Rules.csv"]:
		divisions.append({"name": r.division, "tier": int(r.tier), "clubs": int(r.clubs),
			"matches": int(r.matches_per_club), "points": [int(r.win_points), int(r.draw_points), int(r.loss_points)],
			"up": positions(r.automatic_promotion), "playoff": positions(r.playoff_positions),
			"playoff_winners": int(r.playoff_winners if r.playoff_winners != "" else "0"),
			"down": positions(r.relegation_positions), "notes": r.get("notes", "")})
	divisions.sort_custom(func(a, b): return a.tier < b.tier)
	var teams := []
	var seen := {}
	var season := ""
	for r in tables["Teams.csv"]:
		if seen.has(r.team_id):
			errors.append("team_id %s twice" % r.team_id)
		seen[r.team_id] = true
		season = r.season
		teams.append({"id": r.team_id, "name": r.team_name, "division": r.division, "tier": int(r.tier)})
	for d in divisions:
		var n := teams.filter(func(t): return t.division == d.name).size()
		if n != int(d.clubs):
			errors.append("%s: %d clubs, the rules say %d" % [d.name, n, d.clubs])
	for t in teams:
		if not divisions.any(func(d): return d.name == t.division):
			errors.append("%s is in %s, which has no rules" % [t.name, t.division])
	var id := "england-" + season.replace("/", "-")
	return {"ok": errors.is_empty(), "errors": errors, "id": id, "season": season, "teams": teams, "divisions": divisions,
		"cup_rules": parse_csv(files.get("Cup_Rules.csv", "")), "cup_rounds": parse_csv(files.get("Cup_Rounds.csv", "")),
		"readme": files.get("README_football.txt", "")}


## Reads a pack from a zip or a folder (the CSVs at its top level or one folder down).
static func read(path: String) -> Dictionary:
	var files := {}
	var wanted: Array = NEEDED.keys() + OPTIONAL
	if path.to_lower().ends_with(".zip"):
		var z := ZIPReader.new()
		if z.open(path) != OK:
			return {"ok": false, "errors": ["can't open %s" % path]}
		for f in z.get_files():
			var base := f.get_file()
			if base in wanted:
				files[base] = z.read_file(f).get_string_from_utf8()
		z.close()
	else:
		for base in wanted:
			for p in [path.path_join(base)]:
				if FileAccess.file_exists(p):
					files[base] = FileAccess.get_file_as_string(p)
	return from_texts(files)


## Reads and keeps the pack in user://packs/<id>/pack.json. Returns the pack (ok false: not kept).
static func import(path: String) -> Dictionary:
	var pack := read(path)
	if not pack.ok:
		return pack
	var dir := DIR.path_join(pack.id)
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join("pack.json"), FileAccess.WRITE)
	if f == null:
		return {"ok": false, "errors": ["can't write %s" % dir]}
	f.store_string(JSON.stringify(pack, "\t"))
	return pack


## The packs imported so far: id -> season.
static func installed() -> Dictionary:
	var out := {}
	var d := DirAccess.open(DIR)
	if d == null:
		return out
	for sub in d.get_directories():
		var p := load_pack(sub)
		if not p.is_empty():
			out[sub] = p.season
	return out


static func load_pack(id: String) -> Dictionary:
	var p := DIR.path_join(id).path_join("pack.json")
	if not FileAccess.file_exists(p):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary else {}
