class_name C26Squads
extends RefCounted
## Squads for the 2026/27 career from the OpenSWOS mod "World 2026-27" (the SWOS 96/97 Mod team).
## Owner, 1 Dec: it can be used as their own import, read at runtime from their copy, never put
## in the project or a release (docs/ROADMAP.md item 3, docs/CAREER_2026_PLAN.md B). Its England
## file holds the 92 First Division to Fourth Division clubs, matched to the pack's clubs within each
## division by name (its names are short: a few need NAMES). Kept in user://packs/<id>/squads.json.
##
## Conversion to Goal! (all v2 choices, to tune in play):
##  - positions: SWOS 0 keeper, 1-3 defenders, 4-6 midfield (wingers too), 7 forward;
##  - the starting eleven (the team's player_numbers order, first 11) placed in Goal!'s 4-4-2
##    roles (english.tms 4-4-2 teams: 2-5 defenders, 6-9 midfield, 10-11 forwards; the tactics put
##    role 2 on the left, 3 on the right, 8 right midfield, 10 left forward, 11 right forward) by
##    each role's preferred SWOS positions; Goal!'s shirt is the slot (1-11 start, 12+ bench); the
##    real squad number is kept as "number";
##  - skills: SWOS 0-15 onto the original teams' range for each skill (english.tms, measured
##    1 Dec), lifted by a square root as SWOS keeps most ratings low; pace from speed straight;
##    stamina and resilience from the player's price; keeping from price for keepers;
##  - kits: shirt type 0 plain, 1 sleeves, 2 stripes, 3 hoops; SWOS colours (worked out from known
##    clubs: 1 white, 2 black, 3 orange, 4 red, 5 blue, 6 claret, 7 sky blue, 8 green, 9 yellow,
##    0 light grey) to the nearest of the original's 16 kit colours.

const STOP := ["FC", "AFC", "TOWN", "CITY", "UNITED", "ATHLETIC", "ALBION", "AND", "THE", "COUNTY", "ROVERS",
	"WANDERERS", "HOVE", "HOTSPUR", "NORTH", "END", "UTD"]
const DIVISIONS := ["First Division", "Second Division", "Third Division", "Fourth Division"]
const SWOS_RGB := [Color8(200, 200, 200), Color8(255, 255, 255), Color8(0, 0, 0), Color8(255, 140, 0), Color8(220, 0, 0),
	Color8(0, 40, 200), Color8(130, 30, 40), Color8(110, 170, 240), Color8(0, 140, 40), Color8(255, 225, 0)]
const STYLE := {0: 0, 1: 3, 2: 1, 3: 2}   # SWOS shirt type -> Goal! kit style
## Goal! skill ranges (english.tms outfield min..max, keepers' keeping), [low, high].
const RANGE := {"pace": [124, 196], "stamina": [120, 195], "resilience": [115, 192], "aggression": [101, 187],
	"passing": [110, 194], "shooting": [110, 191], "tackling": [100, 192], "keeping": [141, 197]}
## Goal! 4-4-2 roles in the order they are filled, each with its preferred SWOS positions.
const ROLES := [[1, [0]], [2, [2, 3, 1]], [3, [1, 3, 2]], [4, [3, 1, 2, 6]], [5, [3, 1, 2, 6]], [8, [4, 6, 5]],
	[10, [5, 7, 6]], [11, [7, 6, 4]], [6, [6, 4, 5]], [7, [6, 4, 5]], [9, [6, 7]]]


## The England teams of an OpenSWOS world (zip or folder): {ok, errors, teams}.
static func read(path: String) -> Dictionary:
	var text := ""
	if path.to_lower().ends_with(".zip"):
		var z := ZIPReader.new()
		if z.open(path) != OK:
			return {"ok": false, "errors": ["can't open %s" % path]}
		for f in z.get_files():
			if f.ends_with("teams/ENGLAND.json"):
				text = z.read_file(f).get_string_from_utf8()
		z.close()
	else:
		for p in [path.path_join("teams/ENGLAND.json"), path.path_join("ENGLAND.json")]:
			if FileAccess.file_exists(p):
				text = FileAccess.get_file_as_string(p)
	if text == "":
		return {"ok": false, "errors": ["no teams/ENGLAND.json in %s" % path]}
	var d = JSON.parse_string(text)
	if not d is Dictionary or not d.has("teams"):
		return {"ok": false, "errors": ["ENGLAND.json isn't an OpenSWOS team file"]}
	return {"ok": true, "errors": [], "teams": d.teams}


static func _tokens(s: String) -> Array:
	var out := []
	var clean := ""
	for ch in s.to_upper():
		clean += ch if (ch >= "A" and ch <= "Z") else " "
	for w in clean.split(" ", false):
		if not w in STOP:
			out.append(w)
	return out


## Pack club id -> index in the SWOS teams, matched within each division; unmatched names listed.
static func match_clubs(swos: Array, pack: Dictionary) -> Dictionary:
	var map := {}
	var unmatched := []
	for i in swos.size():
		var t: Dictionary = swos[i].team
		var league := int(t.league)
		if league < 0 or league >= DIVISIONS.size():
			continue
		var name: String = t.team_name
		var cands: Array = pack.teams.filter(func(c): return c.division == DIVISIONS[league] and not map.has(c.id))
		var best := ""
		var best_score := 0
		for c in cands:
			var score := 0
			if AlteredClubs.of(name).to_upper() == AlteredClubs.of(String(c.name)).to_upper():
				score = 100
			else:
				for w in _tokens(name):
					if w in _tokens(c.name):
						score += 1
			if score > best_score:
				best_score = score
				best = c.id
		if best == "":
			unmatched.append(name)
		else:
			map[best] = i
	return {"map": map, "unmatched": unmatched}


static func _scaled(key: String, s: float, top: float) -> int:
	var r: Array = RANGE[key]
	var f := clampf(s / top, 0.0, 1.0)
	if key != "pace":
		f = sqrt(f)
	return int(round(lerpf(r[0], r[1], f)))


## One SWOS player as Goal! skills [pace, stamina, resilience, aggression, passing, shooting,
## tackling, keeping].
static func skills(p: Dictionary) -> PackedByteArray:
	var keeper := int(p.position) == 0
	var price := float(p.get("price", 15))
	var out := PackedByteArray()
	out.resize(8)
	if keeper:
		out[0] = _scaled("pace", 5, 15)
		out[1] = _scaled("stamina", price, 48)
		out[2] = _scaled("resilience", price, 48)
		out[3] = _scaled("aggression", 4, 15)
		out[4] = _scaled("passing", 4, 15)
		out[5] = _scaled("shooting", 1, 15)
		out[6] = _scaled("tackling", 3, 15)
		out[7] = _scaled("keeping", price, 39)
	else:
		out[0] = _scaled("pace", float(p.speed), 15)
		out[1] = _scaled("stamina", price, 48)
		out[2] = _scaled("resilience", price, 48)
		out[3] = _scaled("aggression", float(p.heading), 15)
		out[4] = _scaled("passing", (float(p.passing) * 2.0 + float(p.control)) / 3.0, 15)
		out[5] = _scaled("shooting", maxf(float(p.finishing), (float(p.finishing) * 2.0 + float(p.velocity)) / 3.0), 15)
		out[6] = _scaled("tackling", float(p.tackling), 15)
		out[7] = clampi(20 + int(p.tackling) * 2, 10, 100)
	return out


static func _nearest(c: Color, palette: Array) -> int:
	var best := 0
	var d := INF
	for i in palette.size():
		var p: Color = palette[i].colour
		var dd := (p.r - c.r) * (p.r - c.r) + (p.g - c.g) * (p.g - c.g) + (p.b - c.b) * (p.b - c.b)
		if dd < d:
			d = dd
			best = i
	return best


## A SWOS kit (prefix "primary_" or "secondary_") as Goal! [main, second, style].
static func kit(t: Dictionary, prefix: String, palette: Array) -> Array:
	var type := int(t.get(prefix + "shirt_type", 0))
	var basic: Color = SWOS_RGB[clampi(int(t.get(prefix + "basic_color", 1)), 0, 9)]
	var stripes: Color = SWOS_RGB[clampi(int(t.get(prefix + "stripes_color", 1)), 0, 9)]
	var shorts: Color = SWOS_RGB[clampi(int(t.get(prefix + "shorts_color", 1)), 0, 9)]
	var main := basic
	var second := shorts
	if type == 1:        # coloured sleeves: the "stripes" colour is the body (North London Red: red, white sleeves)
		main = stripes
		second = basic
	elif type in [2, 3]:
		second = stripes
	return [_nearest(main, palette), _nearest(second, palette), int(STYLE.get(type, 0))]


## One club's squad: {name, manager, tactic, kit [6], players: [{name, position, shirt, role,
## number, skills}]}.
static func convert_team(entry: Dictionary, palette: Array) -> Dictionary:
	var t: Dictionary = entry.team
	var squad: Array = entry.players
	var order: Array = t.get("player_numbers", range(squad.size()))
	var listed := []
	for i in order:
		if int(i) < squad.size():
			listed.append(squad[int(i)])
	for p in squad:
		if not p in listed:
			listed.append(p)
	var xi := listed.slice(0, 11)
	var role_of := {}
	for r in ROLES:
		var pick := -1
		for want in r[1]:
			for k in xi.size():
				if not role_of.has(k) and int(xi[k].position) == int(want):
					pick = k
					break
			if pick >= 0:
				break
		if pick < 0:
			for k in xi.size():
				if not role_of.has(k):
					pick = k
					break
		if pick >= 0:
			role_of[pick] = int(r[0])
	var players := []
	for k in listed.size():
		var p: Dictionary = listed[k]
		var pos := int(p.position)
		var role: int = role_of.get(k, 0)
		players.append({"name": short_name(String(p.player_name)), "position": 0 if pos == 0 else (1 if pos <= 3 else (2 if pos <= 6 else 3)),
			"shirt": role if role > 0 else 12 + (k - 11), "role": role if role > 0 else (1 if pos == 0 else 0),
			"number": int(p.get("shirt_number", 0)), "skills": Array(skills(p)), "price": int(p.get("price", 0)),
			"face": int(p.get("face", 0)), "nat": int(p.get("nationality", -1))})
	for p in entry.get("extra_players", []):
		if players.size() >= 30:
			break
		var pos := int(p.position)
		players.append({"name": short_name(String(p.player_name)), "position": 0 if pos == 0 else (1 if pos <= 3 else (2 if pos <= 6 else 3)),
			"shirt": 12 + players.size() - 11, "role": 1 if pos == 0 else 0, "number": int(p.get("shirt_number", 0)), "skills": Array(skills(p)), "price": int(p.get("price", 0)),
			"face": int(p.get("face", 0)), "nat": int(p.get("nationality", -1))})
	return {"name": String(t.team_name), "manager": String(t.get("coach_name", "")).substr(0, 19), "tactic": 2,
		"kit": kit(t, "primary_", palette) + kit(t, "secondary_", palette), "players": players}


## Reads the OpenSWOS file and keeps the converted squads with the pack. {ok, errors, matched,
## unmatched}.
static func import(path: String, pack: Dictionary, palette: Array) -> Dictionary:
	var src := read(path)
	if not src.ok:
		return src
	var m := match_clubs(src.teams, pack)
	var squads := {}
	for id in m.map:
		squads[id] = convert_team(src.teams[m.map[id]], palette)
	var dir := C26Pack.DIR.path_join(pack.id)
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join("squads.json"), FileAccess.WRITE)
	if f == null:
		return {"ok": false, "errors": ["can't write %s" % dir]}
	f.store_string(JSON.stringify(squads))
	return {"ok": true, "errors": [], "matched": squads.size(), "unmatched": m.unmatched}


## The pack's squads, their skills as the 2026/27 team lists have them (the owner's player file and
## the clubs' strengths: ClubStrength.adjust).
static func load_squads(pack_id: String) -> Dictionary:
	if pack_id.begins_with(C26World.PREFIX):
		return C26World.squads(pack_id)   # another country's career (v2, 7 Dec)
	var squads := load_raw(pack_id)
	var skills := C26Teams.adjusted_skills()
	var overalls := C26Teams.adjusted_overalls()
	var borns := C26Teams.adjusted_borns()
	for id in squads:
		if not skills.has(id):
			continue
		var players: Array = squads[id].players
		var list: Array = skills[id]
		var rated: Array = overalls.get(id, [])
		var born: Array = borns.get(id, [])
		for i in mini(players.size(), list.size()):
			players[i].skills = Array(list[i])
			if i < rated.size() and int(rated[i]) > 0:
				players[i].overall = int(rated[i])   # the player file's (PlayerRating, 7 Dec)
			if i < born.size() and int(born[i]) > 0:
				players[i].born = int(born[i])       # the player file's birthdate (C26Market.age_factor)
	for t in C26Pack.load_pack(pack_id).get("teams", []) if TeamBase.active() else []:
		if squads.has(t.id) and t.division in C26Teams.DIVISIONS:
			var e := TeamBase.of(C26Teams.file_for(t.division) + ":" + C26Teams.team_name(t, squads[t.id]))
			if TeamBase.more(e):
				squads[t.id] = apply_edits(squads[t.id], e)
	return squads


## The pack's squads as imported.
static func load_raw(pack_id: String) -> Dictionary:
	var p := C26Pack.DIR.path_join(pack_id).path_join("squads.json")
	if not FileAccess.file_exists(p):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary else {}


## A player's name in a Goal! name's 15 characters: as it is when it fits, else the way the
## original's teams write them, initial and surname ("THORGAN BOUSTEIS" -> "T.BOUSTEIS").
static func short_name(full: String) -> String:
	var n := full.strip_edges().to_upper()
	if n.length() <= 15:
		return n
	var words := n.split(" ", false)
	if words.size() >= 2:
		n = words[0].substr(0, 1) + "." + " ".join(words.slice(1))
		if n.length() > 15:
			n = words[0].substr(0, 1) + "." + words[-1]
	return n.substr(0, 15)


## A career's team with the player's own name for the club to show (AlteredClubs.team_name; the owner, 31 Dec: "the original names appear").
## Its `name` stays the game's: grounds, faces, derbies and the like are found by it.
static func named(t: TeamFile.Team) -> TeamFile.Team:
	var own := AlteredClubs.yours(t.name)
	if own != t.name:
		t.set_meta("shown", own.to_upper())
	return t


## A squad as a Goal! team for the match (TeamFile.Team).
static func to_team(squad: Dictionary) -> TeamFile.Team:
	var t := TeamFile.Team.new()
	t.name = String(squad.name).substr(0, 19)
	t.manager = String(squad.get("manager", ""))
	t.index_name = t.name
	t.default_tactic = int(squad.get("tactic", 2))
	t.kit = PackedByteArray(squad.kit.map(func(v): return int(v)))
	for p in squad.players:
		t.players.append(to_player(p))
	return t


static func to_player(p: Dictionary) -> TeamFile.Player:
	var pl := TeamFile.Player.new()
	pl.name = String(p.name)
	pl.position = int(p.position)
	pl.shirt = int(p.shirt)
	pl.role = int(p.role)
	pl.skills = PackedByteArray(p.skills.map(func(v): return int(v)))
	pl.price = int(p.get("price", -1))
	pl.overall = int(p.get("overall", 0))
	pl.born = int(p.get("born", 0))
	pl.value_set = int(p.get("value_set", 0))
	pl.nation = int(p.get("nat", -1))
	if p.has("look") and p.look is Dictionary:   # set in the team editor or a CSV (with_edits)
		pl.look = Looks.clean(p.look)
	elif p.has("face"):
		pl.look = Looks.from_face(int(p.face), pl.name, pl.nation)
	return pl


## The match team for a club: its imported squad, else (clubs with no squad: the Non-League Premier
## pool in the English Cup) a stand-in, a copy of one of english.tms's teams picked by the club's id,
## under the club's name. The stand-in is a v2 choice until made-up squads exist (plan B3).
static func team_for(id: String, name: String, squads: Dictionary) -> TeamFile.Team:
	if squads.has(id):
		return named(to_team(squads[id]))
	var pool := Teams.load_file("english.tms")
	var t := TeamFile.Team.new()
	t.name = name.substr(0, 19)
	t.index_name = t.name
	t.stand_in = id
	if pool.is_empty():
		return t
	var src: TeamFile.Team = pool[hash("stand-in:" + id) % pool.size()]
	t.manager = src.manager
	t.default_tactic = src.default_tactic
	t.kit = src.kit.duplicate()
	for p in src.players:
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
		t.players.append(q)
	return named(t)


## The pack's squads with the player's edits (Teams' edits.json: the team editor and CSV
## imports, keyed by the club's 2026/27 list and name, C26Teams.team_name) applied: club id ->
## edited squad, only for clubs with edits. The club keeps its pack name in the career.
static func with_edits(pack: Dictionary, squads: Dictionary) -> Dictionary:
	var out := {}
	var edits: Dictionary = Teams.pack().teams
	if edits.is_empty():
		return out
	for t in pack.get("teams", []):
		if not squads.has(t.id) or not t.division in C26Teams.DIVISIONS:
			continue
		var key := C26Teams.file_for(t.division) + ":" + C26Teams.team_name(t, squads[t.id])
		if edits.has(key):
			out[t.id] = apply_edits(squads[t.id], edits[key])
	return out


## The squads a career begun now would start with (C26Career.start), for the pages where the club is chosen: until 31 Dec those showed the
## game's own players whatever had been imported.
static func at_start(pack: Dictionary) -> Dictionary:
	var out := C26Seconds.tidy(pack, load_squads(String(pack.get("id", ""))))
	if bool(Settings.get_value("teams", "career_edits")):
		out = out.merged(with_edits(pack, out), true)
	return out


## A copy of a squad with one team's edits (Teams.apply's fields) applied.
static func apply_edits(squad: Dictionary, e: Dictionary) -> Dictionary:
	var team := to_team(squad)
	Teams.apply(team, e)
	var sq := squad.duplicate(true)
	sq.manager = team.manager
	sq.tactic = team.default_tactic
	sq.kit = Array(team.kit)
	var edited: Dictionary = e.get("players", {})
	for i in mini(sq.players.size(), team.players.size()):
		var p: Dictionary = sq.players[i]
		var q: TeamFile.Player = team.players[i]
		p.name = q.name
		p.position = q.position
		p.shirt = q.shirt
		p.role = q.role
		p.skills = Array(q.skills)
		if q.overall > 0:
			p.overall = q.overall
		else:
			p.erase("overall")   # edited skills or position: worked out from the skills again
		if q.born > 0:
			p.born = q.born
		if q.value_set > 0:
			p.value_set = q.value_set   # set by hand (C26Market.value)
		else:
			p.erase("value_set")
		if edited.has(str(i)) and edited[str(i)].has("look"):
			p.look = q.look.duplicate()
	return sq


## Strength for quick results: the starting eleven's skills (keeping for the keeper only), on the
## career's tier scale (a typical First Division eleven about 100).
static func strength(squad: Dictionary) -> float:
	var total := 0.0
	for p in squad.players:
		if int(p.shirt) < 1 or int(p.shirt) > 11:
			continue
		for k in 7:
			total += float(p.skills[k])
		total += float(p.skills[7]) if int(p.position) == 0 else 0.0
	return total / 120.0
