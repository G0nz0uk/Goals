class_name C26Teams
extends RefCounted
## The 2026/27 squads from the owner's OpenSWOS World 2026-27 zip as team files for the rest of
## the game (owner, 2 Dec: "include them", "i need to get all the european teams and players
## too"). Virtual files that Teams reads like the disk's .tms files, so Single Match, the
## League, the team editor (edits keyed as usual) and replays all see them:
##  - England: one per division from the pack and its squads (C26Squads), "c26_premier_league.tms"
##    and so on (the National League has no squads, so it isn't listed);
##  - the rest of Europe: each country's divisions from its OpenSWOS file (teams/SPAIN.json:
##    "league" 0 the top division, 1 the next ...), "c26_w_spain_1.tms"; and Europe's national
##    teams (teams/EUROPE.json). Imported with the squads (import_world) into
##    user://packs/world2627.json.
## A list holds at most 33 teams (the original-style picker's 3 x 11 slots); longer ones are split
## into parts. Names longer than a Goal! team name (19 characters) use the OpenSWOS short name;
## OpenSWOS's capitals become title case (AC, FC and the like kept).

const PREFIX := "c26_"
const DIVISIONS := ["Premier League", "Championship", "League One", "League Two"]
const WORLD := "user://packs/world2627.json"
const MAX := 33
## OpenSWOS team files of European countries (England comes from the pack; *_POOL files are
## lower-league pools, left out).
const EUROPE := ["ALBANIA", "ANDORRA", "ARMENIA", "AUSTRIA", "AZERBAIJAN", "BELARUS", "BELGIUM", "BOSNIA_HERZ",
	"BULGARIA", "CROATIA", "CYPRUS", "CZECH_REPUBLIC", "DENMARK", "ESTONIA", "FAROE_ISLANDS", "FINLAND", "FRANCE",
	"GEORGIA", "GERMANY", "GIBRALTAR", "GREECE", "HOLLAND", "HUNGARY", "ICELAND", "ISRAEL", "ITALY", "KAZAKHSTAN",
	"KOSOVO", "LATVIA", "LIECHTENSTEIN", "LITHUANIA", "LUXEMBOURG", "MALTA", "MOLDOVA", "MONTENEGRO",
	"NORTHERN_IRELAND", "NORWAY", "N_MACEDONIA", "POLAND", "PORTUGAL", "REPUBLIC_IRELAND", "ROMANIA", "RUSSIA",
	"SAN_MARINO", "SCOTLAND", "SLOVAKIA", "SLOVENIA", "SPAIN", "SWEDEN", "SWITZERLAND", "TURKEY", "UKRAINE",
	"WALES", "YUGOSLAVIA"]
const KEEP_CAPS := ["AC", "FC", "SC", "SV", "CF", "CD", "UD", "SD", "RC", "AS", "US", "VFB", "VFL", "TSG", "PSV", "AZ",
	"NEC", "AEK", "PAOK", "OFI", "CSKA", "PSG", "OGC", "RB", "BK", "IF", "FK", "NK", "HNK", "GNK", "SK", "KV", "KRC",
	"AIK", "IFK", "SL", "II", "B", "HJK", "KuPS", "TPS", "PFC", "FCSB", "CFR", "MTK", "ZTE", "DAC", "MSK", "SFC", "OB",
	"UK", "AF", "SG", "IMT", "KF", "FCI", "TNS", "HB", "KI", "NSI", "SJK", "VPS", "IFK", "GAIS", "BATE", "FCV"]

## Countries by today's names (owner, 5 Dec: "Yugoslavia doesn't exist anymore"): OpenSWOS keeps
## SWOS's old file names; YUGOSLAVIA.json holds Serbia's SuperLiga (Red Star, Partizan ...).
const COUNTRY_NAMES := {"YUGOSLAVIA": "Serbia", "HOLLAND": "Netherlands", "BOSNIA_HERZ": "Bosnia and Herzegovina",
	"N_MACEDONIA": "North Macedonia", "REPUBLIC_IRELAND": "Republic of Ireland", "CZECH_REPUBLIC": "Czechia",
	"FAROE_ISLANDS": "Faroe Islands", "NORTHERN_IRELAND": "Northern Ireland", "SAN_MARINO": "San Marino"}
## National teams by today's names (at most 19 characters, a Goal! team name).
const NATION_NAMES := {"BOSNIA-HERZ.": "Bosnia-Herzegovina", "HOLLAND": "Netherlands", "REPUBLIC IRELAND": "Rep. of Ireland",
	"FAROE ISLES": "Faroe Islands", "UNITED STATES": "USA", "UNITED ARAB EMIS": "UAE", "DR CONGO": "DR Congo",
	"TRINIDAD-TOBAGO": "Trinidad and Tobago", "EQUAT. GUINEA": "Equatorial Guinea", "SURINAM": "Suriname",
	"CENTRAL AFRICA": "Central African Rep.", "SAO TOME": "Sao Tome", "BRIT. VIRGIN IS.": "British Virgin Is.",
	"US VIRGIN IS.": "US Virgin Islands", "DOMINICAN REP.": "Dominican Republic", "ST. KITTS-NEVIS": "St Kitts and Nevis",
	"ST. VINCENT": "St Vincent", "ST. LUCIA": "St Lucia", "TURKS-CAICOS": "Turks and Caicos", "ANTIGUA-BARBUDA": "Antigua and Barbuda",
	"GUINEA-BISSAU": "Guinea-Bissau", "TIMOR-LESTE": "Timor-Leste", "IVORY COAST": "Ivory Coast", "CURACAO": "Curacao"}
## v2 (owner, 6 Dec: "World Cup and also Euros"): each continent's national teams, OpenSWOS file ->
## list title. EUROPE first (the European Championship's), then the rest of the world's.
const NATIONS := {"EUROPE": "European Nations", "AFRICA": "African Nations", "ASIA": "Asian Nations",
	"NORTH_AMERICA": "North American Nations", "SOUTH_AMERICA": "South American Nations", "OCEANIA": "Oceania Nations"}

static var _cache := {}        # file -> Array[TeamFile.Team]
static var _files: Array = []
static var _stamp := ""
static var _skills := {}       # England squad id -> each player's skills after ClubStrength.adjust
static var _borns := {}        # the same -> each player's year of birth from the player file (0: none)
static var _overalls := {}     # the same -> each player's overall from the player file (0: none)


static func is_file(file_name: String) -> bool:
	return file_name.begins_with(PREFIX)


static func file_for(division: String) -> String:
	return PREFIX + division.to_lower().replace(" ", "_") + ".tms"


## [[file, title]]: England's divisions, then Europe's countries (empty before the import).
static func files() -> Array:
	_refresh()
	return _files


static func teams(file_name: String) -> Array[TeamFile.Team]:
	_refresh()
	var out: Array[TeamFile.Team] = []
	for t in _cache.get(file_name, []):
		out.append(_copy(t))   # callers may change them (edits are applied to the copies)
	return out


## The England squads' skills as the lists have them (ClubStrength.adjust): squad id -> each
## player's skills, in squad order.
static func adjusted_skills() -> Dictionary:
	_refresh()
	return _skills


## The England squads' players' overalls from the player file (TeamFile.Player.overall): squad
## id -> each player's, in squad order (0: the file hasn't got him).
static func adjusted_overalls() -> Dictionary:
	_refresh()
	return _overalls


## The same for the years of birth (TeamFile.Player.born).
static func adjusted_borns() -> Dictionary:
	_refresh()
	return _borns


## Drops the cache (after an import).
static func reread() -> void:
	_stamp = ""


## Reads Europe's clubs and national teams from the OpenSWOS zip or folder and keeps them,
## converted to Goal! teams (C26Squads.convert_team), in user://packs/world2627.json:
## [{file, title, squads}]. {ok, errors, teams, lists}.
static func import_world(path: String, palette: Array) -> Dictionary:
	var texts := {}
	var wanted := {}
	for c in EUROPE + NATIONS.keys() + ["ENGLAND"]:   # England: only for Nations' index of names
		wanted["teams/%s.json" % c] = c
	if path.to_lower().ends_with(".zip"):
		var z := ZIPReader.new()
		if z.open(path) != OK:
			return {"ok": false, "errors": ["can't open %s" % path]}
		for f in z.get_files():
			for w in wanted:
				if f.ends_with(w):
					texts[wanted[w]] = z.read_file(f).get_string_from_utf8()
		z.close()
	else:
		for w in wanted:
			if FileAccess.file_exists(path.path_join(w)):
				texts[wanted[w]] = FileAccess.get_file_as_string(path.path_join(w))
	if texts.is_empty():
		return {"ok": false, "errors": ["no European team files in %s" % path]}
	var lists := []
	var count := 0
	for c in EUROPE + NATIONS.keys():
		if not texts.has(c):
			continue
		var d = JSON.parse_string(texts[c])
		if not d is Dictionary or not d.has("teams"):
			continue
		var nations := NATIONS.has(c)
		var country: String = NATIONS[c] if nations else COUNTRY_NAMES.get(c, String(d.get("country_name", c)).replace("_", " ").capitalize())
		var by_league := {}
		for entry in d.teams:
			var lg := int(entry.team.get("league", 0)) if not nations else 0
			if not by_league.has(lg):
				by_league[lg] = []
			var sq := convert_entry(entry, palette)
			if nations and NATION_NAMES.has(String(entry.team.team_name)):
				sq.name = NATION_NAMES[String(entry.team.team_name)]
			by_league[lg].append(sq)
		var leagues := by_league.keys()
		leagues.sort()
		for lg in leagues:
			var squads: Array = by_league[lg]
			squads.sort_custom(func(a, b): return a.name < b.name)
			var title := country if leagues.size() == 1 else "%s %d" % [country, int(lg) + 1]
			var parts := ceili(squads.size() / float(MAX))
			for p in parts:
				var t := title + ("" if parts == 1 else " (%d/%d)" % [p + 1, parts])
				var file := PREFIX + "w_" + t.to_lower().replace(" ", "_").replace("(", "").replace(")", "").replace("/", "of") + ".tms"
				lists.append({"file": file, "title": t, "squads": squads.slice(p * MAX, (p + 1) * MAX)})
			count += squads.size()
	DirAccess.make_dir_recursive_absolute(WORLD.get_base_dir())
	var f := FileAccess.open(WORLD, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "errors": ["can't write %s" % WORLD]}
	f.store_string(JSON.stringify(lists))
	f.close()
	Nations.build(texts, NATIONS.keys())
	reread()
	return {"ok": true, "errors": [], "teams": count, "lists": lists.size()}


## An OpenSWOS team as a squad (C26Squads.convert_team) with its name made readable.
static func convert_entry(entry: Dictionary, palette: Array) -> Dictionary:
	var sq := C26Squads.convert_team(entry, palette)
	sq.name = nice_name(String(sq.name))
	return sq


## "REAL MADRID" -> "Real Madrid", "AC MILAN" -> "AC Milan", "PSV" -> "PSV".
static func nice_name(s: String) -> String:
	var out := []
	for w in s.strip_edges().split(" ", false):
		var up := w.to_upper()
		var keep := false
		for k in KEEP_CAPS:
			if k.to_upper() == up:
				keep = true
		if keep or (w.length() <= 3 and not _has_vowel(w)):
			out.append(up)
		else:
			var parts := []
			for piece in w.split("-"):
				var kept := false
				for k in KEEP_CAPS:
					if k.to_upper() == piece.to_upper():
						kept = true
				parts.append(piece.to_upper() if kept else piece.substr(0, 1).to_upper() + piece.substr(1).to_lower())
			out.append("-".join(parts))
	return " ".join(out)


static func _has_vowel(w: String) -> bool:
	for ch in w.to_upper():
		if ch in "AEIOUY":
			return true
	return false


static func _refresh() -> void:
	var ids := C26Pack.installed().keys()
	ids.sort()
	var pack_id: String = ids[0] if not ids.is_empty() else ""
	var squads_path := C26Pack.DIR.path_join(pack_id).path_join("squads.json") if pack_id != "" else ""
	var stamp := "%s:%s:%s:%s:%d:%d" % [TeamBase.stamp(), ClubStrength.enabled(), PlayerFile.stamp(), pack_id, FileAccess.get_modified_time(squads_path) if squads_path != "" and FileAccess.file_exists(squads_path) else 0,
		FileAccess.get_modified_time(WORLD) if FileAccess.file_exists(WORLD) else 0]
	if stamp == _stamp:
		return
	_stamp = stamp
	_files = []
	_cache = {}
	_skills = {}
	_overalls = {}
	_borns = {}
	if pack_id != "":
		var pack := C26Pack.load_pack(pack_id)
		var squads := C26Squads.load_raw(pack_id)
		for d in DIVISIONS:
			var list: Array[TeamFile.Team] = []
			var club_id := {}
			for t in pack.get("teams", []):
				if t.division == d and squads.has(t.id):
					var team := C26Squads.to_team(squads[t.id])
					team.name = team_name(t, squads[t.id])
					team.index_name = team.name
					list.append(team)
					club_id[team] = String(t.id)
			list.sort_custom(func(a, b): return a.name < b.name)
			if not list.is_empty():
				var title := "%s %s" % [d, String(pack.get("season", ""))]
				_rate(file_for(d), title, list)
				for team in list:
					_skills[club_id[team]] = team.players.map(func(p): return p.skills)
					_overalls[club_id[team]] = team.players.map(func(p): return p.overall)
					_borns[club_id[team]] = team.players.map(func(p): return p.born)
				_cache[file_for(d)] = list
				_files.append([file_for(d), title])
		_non_league(pack, squads)
	if FileAccess.file_exists(WORLD):
		var lists = JSON.parse_string(FileAccess.get_file_as_string(WORLD))
		if lists is Array:
			for l in lists:
				var list: Array[TeamFile.Team] = []
				for sq in l.squads:
					list.append(C26Squads.to_team(sq))
				_rate(String(l.file), String(l.title), list)
				_cache[String(l.file)] = list
				_files.append([String(l.file), String(l.title)])


## The non-league lists after League Two (the owner, 19 Dec: "can you player single games against none league clubs or
## custom cups and leagues?"): the National League (the pack's clubs) and tiers 6 and 7 (C26NonLeague). Their players are
## made up, the same every time: League Two's are who they take after. A career makes its own.
static func _non_league(pack: Dictionary, squads: Dictionary) -> void:
	var likes := [[], [], [], []]
	var pool := {}
	var names := {}
	for t in pack.get("teams", []):
		if squads.has(t.id):
			var players: Array = squads[t.id].players
			for p in players:
				names[String(p.name)] = true
			if t.division == DIVISIONS[-1]:
				C26Ages._add_names(pool, players)
				for p in players:
					likes[clampi(int(p.position), 0, 3)].append(p)
	if likes.any(func(l): return l.is_empty()):
		return
	var lists := [["National League", pack.get("teams", []).filter(func(t): return t.division == "National League").map(func(t): return [String(t.name), 5, String(t.id)])]]
	lists.append_array(C26NonLeague.leagues())
	var palette := Kits.palette(OriginalBinary.file("master.dex"))
	var season := String(pack.get("season", ""))
	for l in lists:
		var list: Array[TeamFile.Team] = []
		var file := file_for(String(l[0]))
		for club in l[1]:
			var level: int = C26NonLeague.rating(club[0], club[1]) if int(club[1]) > 5 else C26Ages.feeder_rating(club[2])
			var r := RandomNumberGenerator.new()
			r.seed = hash("squad:" + String(club[0]))
			var team := C26Squads.to_team(C26Ages.make_squad(club[0], level, likes, C26Ages.ENGLISH, names, pool, r, palette))
			team.name = String(club[0]).substr(0, 19).strip_edges()
			team.index_name = team.name
			team.small_club = String(club[0])
			if TeamBase.active():
				Teams.apply(team, TeamBase.of(file + ":" + team.name))
			list.append(team)
		if list.is_empty():
			continue
		list.sort_custom(func(a, b): return a.name < b.name)
		_cache[file] = list
		_files.append([file, "%s %s" % [l[0], season]])


## A list's ratings: the game's own (TeamBase), else the ratings file and the clubs' strengths
## (ClubStrength.adjust). Either way the ratings file gives the years of birth,
## and PlayerAges those it doesn't have.
static func _rate(file: String, title: String, list: Array) -> void:
	if TeamBase.mode == "raw":
		return
	if not TeamBase.active():
		ClubStrength.adjust(title, list)
		PlayerAges.fill(list)
		return
	var was := []
	for t in list:
		was.append(t.players.map(func(p): return [p.skills.duplicate(), p.overall]))
	PlayerFile.apply(list, title.contains(" Nations"))
	PlayerAges.fill(list)
	for i in list.size():
		for k in list[i].players.size():
			list[i].players[k].skills = was[i][k][0]
			list[i].players[k].overall = was[i][k][1]
		Teams.apply(list[i], TeamBase.of(file + ":" + list[i].name))


## A pack club's name in its division's list (the key of its edits: file_for(division):name).
static func team_name(t: Dictionary, squad: Dictionary) -> String:
	var name := String(t.name)
	return name if name.length() <= 19 else nice_name(String(squad.name)).substr(0, 19)


static func _copy(t: TeamFile.Team) -> TeamFile.Team:
	var c := TeamFile.Team.new()
	c.name = t.name
	c.manager = t.manager
	c.index_name = t.index_name
	c.small_club = t.small_club
	c.default_tactic = t.default_tactic
	c.kit = t.kit.duplicate()
	for p in t.players:
		var q := TeamFile.Player.new()
		q.name = p.name
		q.position = p.position
		q.shirt = p.shirt
		q.role = p.role
		q.skills = p.skills.duplicate()
		q.pad = p.pad
		q.look = p.look.duplicate()
		q.price = p.price
		q.overall = p.overall
		q.born = p.born
		q.value_set = p.value_set
		q.nation = p.nation
		c.players.append(q)
	return c
