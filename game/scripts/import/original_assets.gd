class_name OriginalAssets
extends RefCounted
## Stands in for v1's bundled res://assets/original/* files. tools/sync_v1.py rewrites
## v1's loads to these functions, so the same scripts run on assets decoded at runtime
## from the player's disks.

static var _cache := {}

## Keeper animation tables in SPS 1817 master.dex (SR address + $1cf2; v1 export_keeper_assets.py).
const KEEPER_TABLES := {
	"high_standing": {"count": 24, "poses": 0x2872c, "anchors": 0x2875c, "ball": 0x28e2c},
	"low_diving": {"count": 16, "poses": 0x287bc, "anchors": 0x287dc, "ball": 0x28e8c},
	"high_diving": {"count": 16, "poses": 0x2887c, "anchors": 0x2889c, "ball": 0x28ecc},
	# Distribution poses 808-831 are computed in code ($1231a-$1243c), not stored.
	"throw": {"count": 24, "poses": -1, "anchors": 0x286cc, "ball": 0x28f8c},
}
const KEEPER_CARRY := {"standing": [0x28d2c, 8], "running": [0x28d4c, 56]}
const KEEPER_SHEETS := [["keeper", 560], ["keeperwb", 720]]

## Match speed passed to the team loader (A5-$155e). Callers use 200, 300 or a
## variable; 250 reproduces v1's captured Aberdeen speeds most closely.
const DEFAULT_SPEED := 250


static func texture(v1_path: String) -> Texture2D:
	if not _cache.has(v1_path):
		var image := image_for(v1_path)
		_cache[v1_path] = ImageTexture.create_from_image(image) if image else null
	return _cache[v1_path]


## v1 draws its two sides with sheets s1a/s1b and s2a/s2b. v2 maps them to real teams
## in their kits: "-- --home=european.tms:Aberdeen --away=english.tms:Arsenal".
const DEFAULT_HOME := "european.tms:Aberdeen"
const DEFAULT_AWAY := "english.tms:Arsenal"


## Set by the team-select screen ("file.tms:Team Name"); overrides the command line.
static var selected := ["", ""]
## League match in play: the fixture's index in League.load_from() (-1: not a league match), and
## whether the human team is the fixture's away side (v2 always gives the human side 0).
static var league_fixture := -1
static var league_swapped := false
static var career_match := false    # v2: league_fixture is in the career's division (career.gd)
## v2 Cup (cup.gd): the match in play [round, tie, match] ([] when not one), and whether the human
## team is its away side (the human is always side 0).
static var cup_match: Array = []
static var cup_swapped := false
## v2 2026/27 career (scripts/career26): the player's match (C26Season.matches_on's entry) and
## whether the club is its away side (the club is always side 0). {} when not one.
static var c26_match := {}
static var c26_led := []            # the sides ("w", "e", "n", "s") of the career's own ground with LED boards bought (C26Stadium.led)
static var c26_heated := false      # and its pitch heated
static var snow_melts := false      # this match's pitch is heated: snow falls, but doesn't settle (MatchView; Stadiums.heated)
static var c26_televised := false   # the career match's home club is in a top division (Stadiums.TELEVISED)
## v2 (owner, 13 Dec): the Practice menu's choice for the next match ("" a normal match): "keeper",
## "penalty", "free_kick", "corner" or "throw_in" (MatchView, MatchFlow.practice).
static var practice := ""
static var c26_country := ""   # the career's country (C26World), for its grounds' adverts and flags
static var c26_swapped := false
## v2 International (tournament.gd): the fixture in play (-1 when not one), and whether the human
## team is its away side (the human is always side 0).
static var intl_match := -1
static var intl_swapped := false
static var intl_away := false   # the human side is at the other nation's own ground (the Nations Series, not the finals)


## v2: a league, cup, tournament or career match (not a single match).
static func competition() -> bool:
	return league_fixture >= 0 or career_match or not cup_match.is_empty() or not c26_match.is_empty() or intl_match >= 0


## v2: a match left before its end. A competition's stays to be played, and none is in hand any more: returns the page it came
## from ("title" for a single match). 21 Dec: Esc in a match left it in hand, so the next match played, a friendly even, was
## recorded as the career's (or the league's, the cup's, the tournament's).
static func leave_match() -> String:
	var page := "title"
	if not c26_match.is_empty():
		page = "c26"
		select_teams(Settings.get_value("match", "home"), Settings.get_value("match", "away"))
	elif intl_match >= 0:
		page = "intl_table"
	elif not cup_match.is_empty():
		page = "cup_table"
	elif career_match:
		page = "career"
	elif league_fixture >= 0:
		page = "league_table"
	c26_match = {}
	intl_match = -1
	cup_match = []
	career_match = false
	league_fixture = -1
	return page
## Each side's match speed (Single Match SPEED: 150/200/250/300/320 from master.dex).
static var side_speed := [DEFAULT_SPEED, DEFAULT_SPEED]


## Toss winner decided on the match screen (0 home, 1 away); -1 lets the match toss.
## The match uses it once, then resets it.
static var toss_winner := -1
## The match's referee (index into Referees) and wind (16.16), chosen on the match screen.
## Shown again at half time; not used in play yet (see Referees, NOTES.md).
static var match_referee := -1
static var match_wind := Vector2i.ZERO


## Pitch surface: "norm", "wet", "muddy" or "wembl" (files v<surface>1.pit etc.).
static var pitch_surface := "norm"
static var evening := false   # EVENING chosen on the match screen (or RANDOM's), whatever match/evening says; select_teams() clears it


## Match length option 0-4 (2*1 ... 2*20); default 2*3. --length=N overrides.
static var match_length_option := 1


static func match_length() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--length="):
			return clampi(int(a.substr(9)), 0, 4)
	return match_length_option


## The surface in use: --pitch= on the command line, else the chosen one.
static func surface() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pitch="):
			return "thaw" if snow_melts and a.substr(8) == "snow" else a.substr(8)
	return "thaw" if snow_melts and pitch_surface == "snow" else pitch_surface


static func pitch_file() -> String:
	return "v%s1" % V2Surfaces.base(surface())


## v2: a computer v computer single match (the Single Match screen's home J/C set to C): the
## match view runs the home side with GoalSimulation.set_home_computer. select_teams clears it.
static var home_computer := false
## v2 (owner, 7 Dec: two players on one computer): the away side played by player 2 (the Single
## Match screen's away C set to J). select_teams clears it.
static var away_human := false
## v2 (owner, 8 Dec: "on a single match I can't make player 1 the away team and computer the
## home team"): the Single Match screen's home side on C and away on J. Player 1 plays side 0, as
## in every match, so the sides are swapped (side 0 is the away team); the home crowd, the team
## sheet and the stands treat side 1 as the home side (home_side()). select_teams clears it.
static var single_swapped := false


## The simulation side that is the home team: 1 when a league, cup, career or single match has
## the human side playing away.
static func home_side() -> int:
	if intl_match >= 0 and intl_swapped and intl_away:
		return 1   # the Nations Series: away from home
	if (league_swapped and league_fixture >= 0) or (c26_swapped and not c26_match.is_empty()) 			or (cup_swapped and not cup_match.is_empty()) or single_swapped:
		return 1
	return 0


## Where a career side's club is, for its ground's adverts and its fans: its own country (a European match, 22 Dec: it was always the
## career's), or the career's if the world file doesn't have the club.
static func side_country(side: int) -> String:
	return String(C26Europe._country.get(side_spec(side).trim_prefix("c26:"), c26_country))


## v2 (28 Dec): a side's country and league for the match screen's flags (TeamCatalogue.home_of); a career's club: its country.
static func side_home(side: int) -> Array:
	return [side_country(side), ""] if not c26_match.is_empty() else TeamCatalogue.home_of(side_spec(side))


## Whose referees take this match, for their names (RefereeNames): the home ground's country, EUROPE for a European tie.
static func referee_country() -> String:
	if not c26_match.is_empty():
		if String(c26_match.kind) == "cup" and String(c26_match.ref[0]) in ["UCL", "UEL", "UECL"]:
			return "EUROPE"
		return c26_country
	return RefereeNames.of_spec(side_spec(home_side()))


## The side shown first (left) wherever both teams are named or scored: the home team, as fixtures are written (owner, 22 Dec: "the
## home team is always first so it should be West London Bees vs North London White"). Side 0 is player 1's, home or away.
static func first_side() -> int:
	return 1 if home_side() == 1 or (intl_swapped and intl_match >= 0) else 0


## Drops every decoded image (a different graphics pack was chosen).
static func clear_images() -> void:
	_cache.clear()


static func select_teams(home: String, away: String) -> void:
	home_computer = false
	away_human = false
	single_swapped = false
	selected = [home, away]
	match_team = [null, null]
	unavailable = [{}, {}]
	start_energy = [{}, {}]
	evening = false
	_cache.clear()  # kit-coloured sheets depend on the teams


## This match's copy of each side's team, made when PICK/VIEW TEAMS changes the tactic or the
## line-up (the original lets you do both before kick-off). The team files and the player's
## edits are untouched; select_teams() drops the copies.
static var match_team: Array = [null, null]
## Tests: the team files' own line-ups whatever match/best_eleven says (probes of other things
## that play scripted input against a known eleven).
static var as_filed := false
## A career match's players who can't play (owner, 13 Dec: "a player got a 3 match ban ... but I
## could still play him"): per side, name -> "SUSPENDED 3" / "INJURED 2". PICK/VIEW TEAMS won't
## put them in the eleven. Cleared by select_teams().
static var unavailable: Array = [{}, {}]
## A career match's players not over their last one: per side, NAME -> energy (C26Fitness). Cleared by select_teams().
static var start_energy: Array = [{}, {}]


static func match_team_copy(side: int) -> TeamFile.Team:
	if match_team[side] == null:
		var t := side_team(side)
		if t == null:
			return null
		if match_team[side] == null:   # side_team may have made it (a remembered line-up)
			match_team[side] = _copy_team(t)
	return match_team[side]


static func _copy_team(t: TeamFile.Team) -> TeamFile.Team:
	var c := TeamFile.Team.new()
	c.name = t.name
	c.manager = t.manager
	c.index_name = t.index_name
	c.small_club = t.small_club
	c.stand_in = t.stand_in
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


## The match copy changed: drop data built from the old tactic or line-up. side: the side
## changed on PICK/VIEW TEAMS, whose choice is remembered (remember_lineups).
static func match_team_changed(side := -1) -> void:
	_cache.clear()
	if side >= 0:
		save_lineup(side)


## v2 (owner, 12 Dec: "remember the last game's selected team and tactics and not reset every
## time"): the tactic and line-up chosen for a team on PICK/VIEW TEAMS are kept (Settings
## match/lineups, by team spec: {tactic, players [[name, shirt, role], ...]}) and used the next
## time that team plays, in any match that picks it from a team list. Not the 2026/27 career's
## teams (their squads are the career's own). A saved line-up whose players no longer match the
## team (the team edited, a new squad imported) is ignored. The team files are unchanged.
## Off unless the menus turn it on (main.gd), so tests and computer runs use the team files.
static var remember_lineups := false


static func save_lineup(side: int) -> void:
	var spec := side_spec(side)
	if not remember_lineups or match_team[side] == null or spec.begins_with("c26:"):
		return
	var t: TeamFile.Team = match_team[side]
	var all: Dictionary = (Settings.get_value("match", "lineups") as Dictionary).duplicate(true)
	all[spec] = {"seated": true, "tactic": t.default_tactic, "players": t.players.map(func(p): return [p.name, p.shirt, p.role])}
	Settings.set_value("match", "lineups", all)


## The team with its remembered line-up applied (a copy), or null if there's none that fits.
static func _remembered(spec: String, t: TeamFile.Team) -> TeamFile.Team:
	if not remember_lineups or spec.begins_with("c26:"):
		return null
	var all: Dictionary = Settings.get_value("match", "lineups")
	var saved: Dictionary = all.get(spec, {})
	if saved.is_empty():   # kept under the club's real name (before 1.3.45)
		for key in all:
			if AlteredClubs.spec(key) == spec:
				saved = all[key]
	var rows: Array = saved.get("players", [])
	if rows.size() != t.players.size():
		return null
	for i in rows.size():
		if not rows[i] is Array or (rows[i] as Array).size() < 3 or (String(rows[i][0]) != t.players[i].name and AlteredNames.of(String(rows[i][0])) != t.players[i].name):
			return null
	var c := _copy_team(t)
	c.default_tactic = TacticList.valid(int(saved.get("tactic", t.default_tactic)))
	for i in rows.size():
		c.players[i].shirt = int(rows[i][1])
		c.players[i].role = int(rows[i][2])
	# Saved before 18 Dec, when choosing another tactic left players in other lines' places.
	if not saved.get("seated", false) and Settings.get_value("match", "best_eleven"):
		BestLineup.reseat(c)
	return c


static func side_spec(side: int) -> String:
	if selected[side] != "":
		return selected[side]
	var spec := DEFAULT_HOME if side == 0 else DEFAULT_AWAY
	var flag := "--home=" if side == 0 else "--away="
	for a in OS.get_cmdline_user_args():
		if a.begins_with(flag):
			spec = a.substr(flag.length())
	return spec


static func side_team(side: int) -> TeamFile.Team:
	if match_team[side] != null:
		return match_team[side]
	var spec := side_spec(side)
	var t := _find_team(spec)
	if t == null:
		var fallback := DEFAULT_HOME if side == 0 else DEFAULT_AWAY
		push_warning("Team %s not found; using %s" % [spec, fallback])
		t = _find_team(fallback)
	elif t != null:
		var kept := _remembered(spec, t)
		if kept != null:
			match_team[side] = kept
			return kept
		# v2 option match/best_eleven (owner, 13 Dec): this match's copy with the best eleven and
		# formation (BestLineup); a line-up chosen on PICK/VIEW TEAMS is kept (above).
		if Settings.get_value("match", "best_eleven") and not as_filed:
			var copy := _copy_team(t)
			if BestLineup.apply(copy):
				match_team[side] = copy
				return copy
	return t


static func _find_team(spec: String) -> TeamFile.Team:
	return Teams.find(spec)  # includes the player's edits (user://packs)


## Kit each side wears. The away side changes to its second kit when the main colours
## share a colour group (the original's clash rule is not yet traced).
static func side_kit(side: int) -> Dictionary:
	var pal := Kits.palette(OriginalBinary.file("master.dex"))
	var home := side_team(0)
	var away := side_team(1)
	if home == null or away == null or pal.size() != Kits.COLOURS:
		return {}
	if side == 0:
		return home.kit_of(0)
	return away_kit(away.kit_of(0), away.kit_of(1), home.kit_of(0), pal)


## v2 (21 Dec, the test matches: Newcastle, black and white, changed to all white at North London White): when the second kit's shirt is
## the home side's colour too, the first of these that isn't: its first kit the other way round, its second the other way round.
static func away_kit(first: Dictionary, second: Dictionary, home: Dictionary, pal: Array) -> Dictionary:
	var theirs: int = pal[int(home.main) & 15].group
	var other_way := func(k: Dictionary) -> Dictionary:
		var out := k.duplicate()
		out.main = k.second
		out.second = k.main
		return out
	for k in [first, second, other_way.call(first), other_way.call(second)]:
		if pal[int(k.main) & 15].group != theirs:
			return k
	return second


static func image_for(v1_path: String) -> Image:
	var stem := v1_path.get_file().get_basename()
	if stem.length() == 3 and stem[0] == "s" and stem[1] in "12" and stem[2] in "ab":
		var kit := side_kit(int(stem[1]) - 1)
		if not kit.is_empty():
			var pal := Kits.palette(OriginalBinary.file("master.dex"))
			var style := mini(kit.style, 5) + 1
			var main: Color = pal[kit.main & 15].colour
			var second: Color = pal[kit.second & 15].colour
			var sheet := Kits.player_sheet(OriginalBinary.file("s%d%s.iff" % [style, stem[2]]), main, second)
			var packed := GraphicsPack.image("players/s%d%s.png" % [style, stem[2]], sheet)  # v2 graphics pack
			return GraphicsPack.kit_sheet(packed, main, second) if packed else sheet
	var img: Image
	if "/pitches/" in v1_path:
		# v2 surfaces (V2Surfaces): the base pitch's picture, recoloured.
		var name := stem.substr(1, stem.length() - 2)
		var pit := PitchMap.decode(OriginalBinary.file(stem[0] + V2Surfaces.picture(name) + "1.pit"))
		img = V2Surfaces.recolour(pit.to_image(), name) if pit.ok() else null
	elif stem == "ball" or stem == "shadow":
		img = AmigaSprites.decode_spr(OriginalBinary.file(stem + ".spr"))
	else:
		img = AmigaSprites.decode_sheet(OriginalBinary.file(stem + ".iff"))
	# v2 graphics pack: the same file under the pack's folder ("pitches/vnorm1.png", "ball.png").
	var packed := GraphicsPack.image(v1_path.trim_prefix("res://assets/original/"), img)
	return packed if packed else img


## The same player sheet with the kit in two colours that are never hair or skin, for finding
## hair, eyes and hands (Looks): a kit with black in it (black stripes) otherwise looked like
## hair, and blond hair coloured the stripes (owner, 26 Nov). Null for other sheets.
static func mask_sheet(v1_path: String) -> Image:
	var stem := v1_path.get_file().get_basename()
	if stem.length() == 3 and stem[0] == "s" and stem[1] in "12" and stem[2] in "ab":
		var kit := side_kit(int(stem[1]) - 1)
		var style: int = mini(kit.style, 5) + 1 if not kit.is_empty() else int(stem[1])
		var sheet := Kits.player_sheet(OriginalBinary.file("s%d%s.iff" % [style, stem[2]]),
			Color8(0x20, 0x40, 0xf0), Color8(0xf0, 0x20, 0xf0))
		var packed := GraphicsPack.image("players/s%d%s.png" % [style, stem[2]], sheet)
		return GraphicsPack.kit_sheet(packed, GraphicsPack.KEY_MAIN, GraphicsPack.KEY_SECOND) if packed else sheet
	return null


## Test-only: with "-- --v1-reference=<v1 game/assets/original dir>" JSON data is read from
## v1's own exported files (in place, nothing copied), to prove v2 runs v1's code identically.
static func reference_dir() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--v1-reference="):
			return a.substr(15)
	return ""


static func json(v1_path: String) -> Variant:
	if _cache.has(v1_path):
		return _cache[v1_path]
	var out: Variant = null
	var stem := v1_path.get_file().get_basename()
	var ref := reference_dir()
	if ref != "":
		# v1 has a single sample team; the away path added by sync_v1.py maps back to it.
		var rel := v1_path.trim_prefix("res://assets/original/").replace("sample-team-away.json", "sample-team.json")
		rel = rel.replace("home-tactic.json", "4-4-2.json").replace("away-tactic.json", "4-4-2.json")
		out = JSON.parse_string(FileAccess.get_file_as_string(ref.path_join(rel)))
	elif "/tactics/" in v1_path and stem == "sample-team":
		out = sample_from(side_team(0), side_speed[0], side_spec(0))
	elif "/tactics/" in v1_path and stem == "sample-team-away":
		out = sample_from(side_team(1), side_speed[1], side_spec(1))
	elif "/tactics/" in v1_path:
		var tactic := TacticList.names().find(stem)
		if stem == "home-tactic" or stem == "away-tactic":
			# Each side's default tactic from its team record (record +40; $164f0).
			var t := side_team(0 if stem == "home-tactic" else 1)
			tactic = TacticList.valid(t.default_tactic) if t else 2
		out = {"roles": TacticList.role_lists(tactic)}
	elif v1_path.ends_with("keeper/animation.json"):
		out = keeper_animation()
	else:
		push_error("No runtime equivalent for %s" % v1_path)
	_cache[v1_path] = out
	return out


## v1's sample-team.json layout (match slots in shirt order), built from a team file.
static func sample_team(file_name: String, team_name: String, speed := DEFAULT_SPEED) -> Dictionary:
	return sample_from(_find_team("%s:%s" % [file_name, team_name]), speed)


## v2 option match/levels (owner, 8 Dec: "the game is just too fast at higher levels ... harder
## teams pass the ball quicker and shoot better and make better decisions"). "original": the
## level is the match speed (MatchFlow.speeds(): 150 200 250 300 320 for NOVICE to ACE), as in
## the original. "v2": the speeds sit in a narrow, slower band (V2_LEVEL_SPEEDS) and the level
## makes the computer play better instead (GoalSimulation.v2_levels). v2's figures.
const ORIGINAL_SPEEDS := [150, 200, 250, 300, 320]
const V2_LEVEL_SPEEDS := [195, 210, 225, 235, 245]


## The level (0 NOVICE to 4 ACE) a speed setting is.
static func level_of(speed: int) -> int:
	var best := 0
	for i in ORIGINAL_SPEEDS.size():
		if absi(int(ORIGINAL_SPEEDS[i]) - speed) < absi(int(ORIGINAL_SPEEDS[best]) - speed):
			best = i
	return best


## The speed players run at for a speed setting (see match/levels).
## Tests: "original" or "v2" in place of the option (the captures were made at the original's).
static var level_style := ""


static func effective_speed(speed: int) -> int:
	if (level_style if level_style != "" else str(Settings.get_value("match", "levels"))) == "v2":
		return int(V2_LEVEL_SPEEDS[level_of(speed)])
	return speed


static func sample_from(team: TeamFile.Team, speed := DEFAULT_SPEED, spec := "") -> Dictionary:
	if team == null:
		push_error("No team for sample")
		return {}
	var out := {"team": team.name, "speed_setting": speed}
	var keys := {"stamina_skills": 1, "resilience_skills": 2, "aerial_skills": 3, "passing_skills": 4,
		"shooting_skills": 5, "contact_skills": 6, "keeping_skills": 7}
	for k in keys:
		out[k] = []
	out["maximum_speeds"] = []
	out["maximum_speeds_fixed"] = []
	for p in team.lineup():
		var s := TeamFile.max_speed(DefenderPace.in_match(p, spec), effective_speed(speed))
		out.maximum_speeds.append(s)
		out.maximum_speeds_fixed.append(s << 16)
		for k in keys:
			out[k].append(p.skills[keys[k]] >> 1)
	return out


static func keeper_animation() -> Dictionary:
	var tables := {}
	for name in KEEPER_TABLES:
		var t: Dictionary = KEEPER_TABLES[name]
		var poses: Array = range(808, 832) if t.poses < 0 else OriginalBinary.values(t.poses, "u16", t.count)
		tables[name] = {"address": "$%x" % t.anchors, "poses": poses,
			"anchors": OriginalBinary.pairs(t.anchors, t.count), "ball_offsets": OriginalBinary.pairs(t.ball, t.count)}
	var carry := {}
	for name in KEEPER_CARRY:
		carry[name] = OriginalBinary.pairs(KEEPER_CARRY[name][0], KEEPER_CARRY[name][1])
	var sheets := []
	for s in KEEPER_SHEETS:
		sheets.append({"asset": s[0] + ".png", "grid": [20, 8], "cell": [16, 24], "pose_base": s[1]})
	return {"tables": tables, "carry_offsets": carry, "sheets": sheets}
