class_name PlayerAges
extends RefCounted
## v2 (owner, 19 Dec: "can you not search there for player ages?"): the 2026/27 players' birth years,
## from Wikidata (public domain, CC0), matched by tools/make_ages.py. Used where the player's own
## ratings file gives none, so a released game has real ages too.

const FILE := "res://data/player_ages.json"

static var _born := {}   # "NAME|nationality number" -> year
static var _read := false


## The year of birth, 0 if not known. nation: the world file's number, -1 if not kept.
static func born(name: String, nation: int) -> int:
	if not _read:
		_read = true
		if FileAccess.file_exists(FILE):
			var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
			_born = d.get("born", {}) if d is Dictionary else {}
	if nation < 0:
		nation = Nations.number_of(name)
	return int(_born.get("%s|%d" % [AlteredNames.of(name), nation], 0))


static func fill(teams: Array) -> void:
	for t in teams:
		for p in t.players:
			if p.born <= 0:
				p.born = born(p.name, p.nation)
