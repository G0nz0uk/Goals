class_name PlayerFile
extends RefCounted
## the owner's own player file (owner, 6 Dec: "use all these and the csv files and work it all out";
## "each player should only use what goal uses in the game"). A CSV of players with attributes
## on a 0-99 scale (one row a player: names, club, position, overall rating and attributes).
## import() keeps only what Goal!'s eight skills need, for each player:
##   pace       sprint speed
##   stamina    stamina
##   resilience strength
##   aggression aggression
##   passing    short and long passing (their mean)
##   shooting   finishing
##   tackling   standing and sliding tackle (their mean)
##   keeping    diving, handling, positioning and reflexes (their mean; keepers only)
## and writes them to PATH, in the player's own folder: the file and what is made from it stay on
## this computer, never in the repository or a release.
##
## apply() gives each squad player found in the file (name and club, see find()) those skills,
## each mapped onto Goal!'s scale by MAPS: skill = a x attribute + b, a and b fitted so the matched
## players' skills keep the 2026/27 squads' own average and spread (6 Dec; v2's mapping,
## unverified against the original's own players). Players the file doesn't have keep theirs.
## An outfield player's keeping stays the squads'. A player the file doesn't have, at a club with
## at least ANCHOR players found, is moved onto the file's scale with his team-mates: each skill
## the found players' new mean plus SLOPE times how far his old skill was from their old mean
## (SLOPE: the fitted slope of new on old over every found player, 6 Dec). The squads' top
## scores (OpenSWOS's, 191 shooting for many forwards) would otherwise outrank the file's best.
## At a club with fewer found (a league the file lacks), each skill is only brought down to the
## fitted line (TRANSLATE), never raised. A club the file names differently is found by its
## squad (_club_by_squad).
##
## Option teams/player_file (on once imported).

const PATH := "user://packs/players.json"
static var path := PATH          # tests use their own
## [a, b] per skill, in skill order (pace ... keeping).
const MAPS := [[1.4926, 59.53], [0.742, 114.44], [1.0337, 89.57], [1.5185, 60.64], [1.2514, 79.91],
	[0.9288, 93.06], [1.4057, 74.17], [1.1051, 101.2]]
const SLOPE := [0.5019, 0.3212, 0.2672, 0.2698, 0.3996, 0.5891, 0.5784]
## The fitted line new = a x old + b over every found player (6 Dec), per skill, keeping last.
const TRANSLATE := [[0.5019, 78.14], [0.3212, 109.61], [0.2672, 115.41], [0.2698, 107.62], [0.3996, 91.85],
	[0.5891, 56.58], [0.5784, 60.04], [0.6704, 56.81]]
const ANCHOR := 3
## Columns read (the rest of the file is left alone).
const NEEDED := ["first_name", "last_name", "common_name", "club", "position", "overall_rating",
	"movement_sprint_speed", "power_stamina", "power_strength", "mentality_aggression",
	"attacking_short_passing", "skill_long_passing", "attacking_finishing",
	"defending_standing_tackle", "defending_sliding_tackle",
	"goalkeeping_diving", "goalkeeping_handling", "goalkeeping_positioning", "goalkeeping_reflexes"]
## Other names a file may give the same columns (owner, 7 Dec: a list with plain column names):
## each NEEDED column -> the names also accepted for it.
const COLUMN_NAMES := {"overall_rating": ["ability_rating", "overall"],
	"movement_sprint_speed": ["sprint_speed"], "power_stamina": ["stamina"], "power_strength": ["strength"],
	"mentality_aggression": ["aggression"], "attacking_short_passing": ["short_passing"],
	"skill_long_passing": ["long_passing"], "attacking_finishing": ["finishing"],
	"defending_standing_tackle": ["standing_tackle"], "defending_sliding_tackle": ["sliding_tackle"],
	"goalkeeping_diving": ["keeper_diving", "gk_diving"], "goalkeeping_handling": ["keeper_handling", "gk_handling"],
	"goalkeeping_positioning": ["keeper_positioning", "gk_positioning"], "goalkeeping_reflexes": ["keeper_reflexes", "gk_reflexes"]}
## The file's club names that differ from the 2026/27 lists'.
const ALIASES := {"Spurs": "Tottenham", "Man Utd": "Manchester United", "Newcastle Utd": "Newcastle",
	"Nott'm Forest": "Nottingham Forest", "SSC Napoli": "Napoli", "Lombardia FC": "Inter",
	"Milano FC": "Milan", "Latium": "Lazio", "Bergamo Calcio": "Atalanta", "AS Roma": "Roma"}
## Words that don't tell clubs apart.
const STOP := ["FC", "CF", "AFC", "SC", "AC", "SV", "VFB", "VFL", "TSG", "RC", "CD", "UD", "SD", "SK",
	"FK", "AS", "US", "OGC", "RCD", "CA", "SL", "CLUB", "DE", "CALCIO", "SSC", "BV", "BORUSSIA",
	"HOTSPUR", "UNITED", "CITY", "UTD", "TOWN", "AND", "HOVE", "ALBION"]
const FOLD := {"Á": "A", "À": "A", "Â": "A", "Ä": "A", "Ã": "A", "Å": "A", "Ā": "A", "Ą": "A", "Ă": "A",
	"á": "a", "à": "a", "â": "a", "ä": "a", "ã": "a", "å": "a", "ā": "a", "ą": "a", "ă": "a", "Æ": "AE", "æ": "ae",
	"Ç": "C", "Č": "C", "Ć": "C", "ç": "c", "č": "c", "ć": "c", "Ď": "D", "Đ": "D", "ď": "d", "đ": "d",
	"É": "E", "È": "E", "Ê": "E", "Ë": "E", "Ē": "E", "Ę": "E", "Ě": "E", "é": "e", "è": "e", "ê": "e", "ë": "e",
	"ē": "e", "ę": "e", "ě": "e", "Ğ": "G", "ğ": "g", "Í": "I", "Ì": "I", "Î": "I", "Ï": "I", "İ": "I", "í": "i",
	"ì": "i", "î": "i", "ï": "i", "ı": "i", "Ł": "L", "ł": "l", "Ñ": "N", "Ń": "N", "Ň": "N", "ñ": "n", "ń": "n",
	"ň": "n", "Ó": "O", "Ò": "O", "Ô": "O", "Ö": "O", "Õ": "O", "Ø": "O", "Ő": "O", "ó": "o", "ò": "o", "ô": "o",
	"ö": "o", "õ": "o", "ø": "o", "ő": "o", "Œ": "OE", "œ": "oe", "Ř": "R", "ř": "r", "Ś": "S", "Š": "S", "Ş": "S",
	"ś": "s", "š": "s", "ş": "s", "ß": "ss", "Ť": "T", "Ţ": "T", "Ț": "T", "ť": "t", "ţ": "t", "ț": "t", "Ú": "U",
	"Ù": "U", "Û": "U", "Ü": "U", "Ů": "U", "Ű": "U", "ú": "u", "ù": "u", "û": "u", "ü": "u", "ů": "u", "ű": "u",
	"Ý": "Y", "ý": "y", "ÿ": "y", "Ž": "Z", "Ź": "Z", "Ż": "Z", "ž": "z", "ź": "z", "ż": "z", "ō": "o", "Ō": "O"}

## Row fields (import's): first, last, common, club, position, overall, then the eight values,
## then (7 Dec, when the file has a birthdate column) the year he was born (0: not known; files
## imported before then have no such field).
enum { FIRST, LAST, COMMON, CLUB, POSITION, OVERALL, VALUES }
const BORN := VALUES + 8

static var _rows: Array = []
static var _clubs: Array = []    # each row's club words
static var _index := {}          # name key -> [row numbers]
static var _loaded := ""


static func enabled() -> bool:
	return bool(Settings.get_value("teams", "player_file")) and FileAccess.file_exists(path)


## Changes when the file or the option does (C26Teams rebuilds its lists).
static func stamp() -> String:
	return "%s:%d" % [enabled(), FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else 0]


## Reads a CSV and keeps its men's players' Goal! values at PATH. {ok, players, error}.
static func import(csv_path: String) -> Dictionary:
	var f := FileAccess.open(csv_path, FileAccess.READ)
	if f == null:
		return {"ok": false, "players": 0, "error": "Can't open the file"}
	var header := f.get_csv_line()
	var col := {}
	for i in header.size():
		col[header[i].strip_edges().trim_prefix("﻿").to_lower()] = i
	for c in COLUMN_NAMES:
		if not col.has(c):
			for other in COLUMN_NAMES[c]:
				if col.has(other):
					col[c] = col[other]
					break
	var missing := NEEDED.filter(func(c): return not col.has(c))
	if not missing.is_empty():
		return {"ok": false, "players": 0, "error": "Columns missing: " + ", ".join(missing)}
	var gender: int = col.get("gender", -1)
	var birth: int = col.get("birthdate", col.get("dob", -1))   # optional: dd-mm-yyyy or yyyy-mm-dd
	var rows := []
	while not f.eof_reached():
		var r := f.get_csv_line()
		if r.size() < header.size():
			continue
		if gender >= 0 and not r[gender].begins_with("Men"):
			continue
		var v := func(c: String) -> float: return r[col[c]].to_float()
		var keeping: float = (v.call("goalkeeping_diving") + v.call("goalkeeping_handling") + v.call("goalkeeping_positioning") + v.call("goalkeeping_reflexes")) / 4.0
		rows.append([r[col.first_name], r[col.last_name], r[col.common_name], r[col.club], r[col.position], int(v.call("overall_rating")),
			v.call("movement_sprint_speed"), v.call("power_stamina"), v.call("power_strength"), v.call("mentality_aggression"),
			(v.call("attacking_short_passing") + v.call("skill_long_passing")) / 2.0, v.call("attacking_finishing"),
			(v.call("defending_standing_tackle") + v.call("defending_sliding_tackle")) / 2.0, keeping,
			birth_year(r[birth]) if birth >= 0 else 0])
	if rows.is_empty():
		return {"ok": false, "players": 0, "error": "No players in the file"}
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var out := FileAccess.open(path, FileAccess.WRITE)
	if out == null:
		return {"ok": false, "players": 0, "error": "Can't write " + path}
	out.store_string(JSON.stringify({"source": csv_path.get_file(), "players": rows}))
	out.close()
	Settings.set_value("teams", "player_file", true)
	_loaded = ""
	C26Teams.reread()
	ClubStrength.reread()
	return {"ok": true, "players": rows.size(), "error": ""}


## The year in a birthdate, "27-05-2002", "27/05/2002" or "2002-05-27" (0: none found).
static func birth_year(date: String) -> int:
	for part in date.strip_edges().replace("/", "-").split("-"):
		if part.length() == 4 and part.is_valid_int():
			return int(part)
	return 0


## How many players the imported file holds (0: none imported).
static func count() -> int:
	_load()
	return _rows.size()


static func _load() -> void:
	var s := "%s:%d" % [path, FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else 0]
	if s == _loaded:
		return
	_loaded = s
	_rows = []
	_clubs = []
	_index = {}
	if not FileAccess.file_exists(path):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary or not d.get("players") is Array:
		return
	_rows = d.players
	for i in _rows.size():
		var r: Array = _rows[i]
		_clubs.append(club_words(String(ALIASES.get(String(r[CLUB]), r[CLUB]))))
		var first := String(r[FIRST])
		var last := String(r[LAST])
		var keys := [norm(first + " " + last), norm(last), norm(first.left(1) + " " + last)]
		if String(r[COMMON]) != "":
			keys.append(norm(String(r[COMMON])))
		for k in keys:
			if k == "":
				continue
			if not _index.has(k):
				_index[k] = []
			if not _index[k].has(i):
				_index[k].append(i)


## Upper case, accents dropped, letters and single spaces only.
static func norm(s: String) -> String:
	var out := ""
	for ch in s:
		out += FOLD.get(ch, ch)
	out = out.to_upper()
	var clean := ""
	var space := true
	for ch in out:
		if ch >= "A" and ch <= "Z":
			clean += ch
			space = false
		elif not space:
			clean += " "
			space = true
	return clean.strip_edges()


static func club_words(club: String) -> PackedStringArray:
	var words := norm(club.replace("-", " ")).split(" ", false)
	var kept := PackedStringArray()
	for w in words:
		if not STOP.has(w):
			kept.append(w)
	return kept if not kept.is_empty() else words


## The file's row for a squad player (name as the squads write it: "KYLIAN MBAPPE",
## "M.VAN DE VEN", "PEDRI") at a club (its list name), or []. Candidates by full name, the
## common name, surname, or initial and surname; the one whose club shares most words with
## this club (ties: the higher overall). With no club in common (name_only: national teams),
## a full or common name that points to one player.
static func find(name: String, club: String, name_only := false) -> Array:
	_load()
	var n := norm(name)
	var cands := _candidates(name)
	var words := club_words(club)
	var best := -1
	var best_shared := 0
	for i in cands:
		var shared := 0
		for w in _clubs[i]:
			if words.has(w):
				shared += 1
		if shared > best_shared or (shared == best_shared and shared > 0 and int(_rows[i][OVERALL]) > int(_rows[best][OVERALL])):
			best = i
			best_shared = shared
	if best >= 0:
		return _rows[best]
	if not name_only:
		return []
	var exact := []
	for i in _index.get(n, []):
		var r: Array = _rows[i]
		if norm(String(r[FIRST]) + " " + String(r[LAST])) == n or norm(String(r[COMMON])) == n:
			exact.append(i)
	return _rows[exact[0]] if exact.size() == 1 else []


## The rows a squad name could be (see find()).
static func _candidates(name: String) -> Array:
	var n := norm(name)
	var cands: Array = _index.get(n, []).duplicate()
	if "." in name:
		var initial := name.get_slice(".", 0)
		var surname := name.substr(name.find(".") + 1)
		cands += _index.get(norm(initial.left(1) + " " + surname), [])
		cands += _index.get(norm(surname), [])
	if cands.is_empty():
		var parts := n.split(" ", false)
		if parts.size() > 1:
			cands += _index.get(" ".join(parts.slice(1)), [])
			cands += _index.get(parts[-1], [])
	return cands


## The file's name for a club the file writes differently ("1. FC Nurnberg" for "1.fc Nuremberg"):
## the club most of the squad's full names point to, if at least VOTES and a quarter of the squad
## do; else "".
const VOTES := 5
static func _club_by_squad(t: TeamFile.Team) -> String:
	var votes := {}
	for p in t.players:
		var seen := {}
		# Full names only (or initial and surname): surnames alone (JONES) would vote for any club.
		var n := norm(p.name)
		var keys: Array = _index.get(n, []).duplicate()
		if "." in p.name:
			keys += _index.get(norm(p.name.get_slice(".", 0).left(1) + " " + p.name.substr(p.name.find(".") + 1)), [])
		for i in keys:
			var c := String(_rows[i][CLUB])
			if not seen.has(c):
				seen[c] = true
				votes[c] = int(votes.get(c, 0)) + 1
	var best := ""
	for c in votes:
		if best == "" or votes[c] > votes[best]:
			best = c
	return best if best != "" and int(votes[best]) >= maxi(VOTES, t.players.size() / 4) else ""


## Goal!'s eight skills from a row (the squad's own keeping kept for an outfield player).
static func skills(row: Array, keeper: bool, old: PackedByteArray) -> PackedByteArray:
	var out := old.duplicate()
	if out.size() < 8:
		out.resize(8)
	for k in 8:
		if k == 7 and not keeper:
			continue
		var m: Array = MAPS[k]
		out[k] = clampi(roundi(float(m[0]) * float(row[VALUES + k]) + float(m[1])), 1, TeamFile.SKILL_MAX)
	return out


## Gives the teams' players found in the file their skills, and moves the others with their
## team-mates (see above). nations: national teams (players found by name alone). Returns how
## many were found.
static func apply(teams: Array, nations := false) -> int:
	if not enabled():
		return 0
	_load()
	var found := 0
	for t in teams:
		var club: String = t.name
		if not nations:
			var hits := 0
			for p in t.players:
				if not find(p.name, club).is_empty():
					hits += 1
			if hits < maxi(ANCHOR, t.players.size() / 3):
				var other := _club_by_squad(t)
				if other != "":
					club = other
		var old_sum := PackedFloat64Array()
		var new_sum := PackedFloat64Array()
		old_sum.resize(7)
		new_sum.resize(7)
		var n := 0
		var missing := []
		for p in t.players:
			var row := find(p.name, club, nations)
			if row.is_empty():
				missing.append(p)
				continue
			var was: PackedByteArray = p.skills
			p.skills = skills(row, p.position == 0, p.skills)
			p.overall = clampi(int(row[OVERALL]), 1, 99)   # shown in place of PlayerRating's (7 Dec)
			p.born = int(row[BORN]) if row.size() > BORN else 0
			for k in 7:
				old_sum[k] += was[k]
				new_sum[k] += p.skills[k]
			n += 1
			found += 1
		for p in missing:
			for k in 8:
				if k == 7 and p.position != 0:
					continue
				var v: float
				if n >= ANCHOR and k < 7:
					v = new_sum[k] / n + SLOPE[k] * (p.skills[k] - old_sum[k] / n)
				else:
					# No team-mates to go by: only brought down onto the file's scale (the fitted
					# line), never raised, so a league the file lacks keeps its level.
					v = minf(p.skills[k], float(TRANSLATE[k][0]) * p.skills[k] + float(TRANSLATE[k][1]))
				p.skills[k] = clampi(roundi(v), 1, TeamFile.SKILL_MAX)
	return found
