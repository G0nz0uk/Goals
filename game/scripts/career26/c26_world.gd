class_name C26World
extends RefCounted
## v2 (owner, 6 Dec: "other countries' leagues"): 2026/27 careers in the rest of Europe, built
## from the OpenSWOS World 2026-27 squads already imported with the England squads
## (C26Teams.import_world, user://packs/world2627.json; nothing new to import). England keeps
## its own pack (C26Pack) and rules (career26_rules.json).
##
## For a country this makes what C26Career.start needs, as a pack of its own ("w_spain" ...):
##  - divisions: the file's leagues in order ("Spain 1", "Spain 2"; a country with one league,
##    "Denmark"), at most MAX_DIVISIONS (Italy: two, as its lower lists are regional groups);
##  - up and down: EXCHANGE clubs between neighbouring divisions (the real automatic places where
##    known; play-offs aren't played, so they're left out); none relegated from the lowest;
##  - teams: each club with an id of its own ("w_spain_real_madrid");
##  - rules (kept in the pack, so a career keeps them): points 3-1-0; the default tie-breaks
##    (points, goal difference, goals scored, head to head); one national cup (id "CUP", every
##    club in the first round, byes for the strongest to make the numbers up, single matches,
##    extra time and penalties); a super cup (id "CS", from the second season: champions v cup
##    winners); the first division's best in Europe (C26Europe.PLACES); the league
##    spread over 46 match days, as England's; cup rounds on CUP_CALENDAR; a league cup (id "LC") in
##    Scotland and Portugal (LEAGUE_CUPS).
## Squads (squads()): the world file's, with the skills as the team lists have them (the owner's
## player file, ClubStrength's reference strengths). All v2 choices, marked "assumed" unless
## noted; the owner can change the career's copy of the rules.

const PREFIX := "w_"
const MAX_DIVISIONS := {"Italy": 2}
const DEFAULT_MAX_DIVISIONS := 4
## What a league is called where the file only has "Italy 1" (owner, 23 Dec: "Italy 1, Italy 2, Italy 3").
const CALLED := {}
static func called(title: String) -> String:
	return String(CALLED.get(title, title))
## Clubs moving between divisions 1-2, 2-3 ... (reported: the automatic places, 2025/26).
const EXCHANGE := {"Spain": [3], "Italy": [3], "France": [2], "Germany": [2, 2], "Netherlands": [1],
	"Portugal": [2], "Scotland": [1, 1, 1], "Turkey": [3]}
const DEFAULT_EXCHANGE := 2
const CUP_NAMES := {"Spain": "SPANISH CUP", "France": "FRENCH CUP", "Germany": "GERMAN CUP",
	"Italy": "ITALIAN CUP", "Netherlands": "DUTCH CUP", "Portugal": "PORTUGUESE CUP",
	"Scotland": "SCOTTISH CUP", "Turkey": "TURKISH CUP", "Belgium": "BELGIAN CUP"}
## The second domestic cup where a country has one (18 Dec; the owner: "other countries career mode should
## include their cups"): its name and the divisions in it. Every round a single match here; the
## real ones have groups (Scotland) or only the top clubs (Portugal).
const LEAGUE_CUPS := {"Scotland": ["SCOTTISH LEAGUE CUP", 4], "Portugal": ["PORTUGUESE LGE CUP", 1]}
## Match days for the rounds, the last ones used for a short cup; clear of each other and of
## C26Calendar.MIDWEEK.
const CUP_CALENDAR := [1, 6, 10, 14, 18, 24, 33, 41, 47]
## Small clubs from below the divisions fill the cup's first round (C26NonLeague, 19 Dec), at home to the others where the
## real cup does that (from memory, unverified). CUP_MORE: extra places for them, where the divisions fill the round alone.
const SMALL_HOSTS := ["Spain", "Germany", "France", "Netherlands"]
const CUP_MORE := {"Wales": 16}
const LEAGUE_CUP_CALENDAR := [2, 5, 8, 12, 17, 23, 31]
const SEASON := "2026/27"


## The countries in the world file with their divisions, in the file's order:
## [{name, divisions: [{name, files: [list file names]}]}]. National teams left out.
static var _countries := []
static var _countries_stamp := -1
static func countries() -> Array:
	var lists := _lists()
	if _countries_stamp == _cached_stamp:
		return _countries.duplicate(true)
	var out := []
	var by_name := {}
	for l in lists:
		var title := String(l.title).get_slice(" (", 0)          # "Spain 1 (1/2)" -> "Spain 1"
		if title in C26Teams.NATIONS.values():
			continue
		var country := title
		var last := title.get_slice(" ", title.get_slice_count(" ") - 1)
		if last.is_valid_int():
			country = title.substr(0, title.length() - last.length() - 1)
		if not by_name.has(country):
			by_name[country] = {"name": country, "divisions": []}
			out.append(by_name[country])
		var divs: Array = by_name[country].divisions
		if divs.is_empty() or divs[-1].name != title:
			divs.append({"name": title, "files": []})
		divs[-1].files.append(String(l.file))
	for c in out:
		c.divisions = c.divisions.slice(0, int(MAX_DIVISIONS.get(c.name, DEFAULT_MAX_DIVISIONS)))
	_countries = out
	_countries_stamp = _cached_stamp
	return out.duplicate(true)


## A club's division in the world file (1 the top; "England 2" is 2), 1 if it isn't there (the
## Goal! disks' teams, national sides). For wages (C26Market.wage).
static var _tiers := {}
static var _tiers_stamp := -1
static func tier_of(team_name: String) -> int:
	team_name = AlteredClubs.of(team_name)
	_lists()
	if _tiers_stamp != _cached_stamp:
		_tiers_stamp = _cached_stamp
		_tiers.clear()
		for c in countries():
			for di in c.divisions.size():
				for l in _lists():
					if String(l.file) in c.divisions[di].files:
						for sq in l.squads:
							if not _tiers.has(String(sq.name)):
								_tiers[String(sq.name)] = di + 1
	return int(_tiers.get(team_name, 1))


static func pack_id_for(country: String) -> String:
	return PREFIX + _slug(country)


## A country's pack (C26Pack's shape, with "rules"); {} if the world file hasn't got it.
static func pack_for(country: String) -> Dictionary:
	var info := {}
	for c in countries():
		if c.name == country:
			info = c
	if info.is_empty():
		return {}
	var id := pack_id_for(country)
	var lists := _lists()
	var teams := []
	var divisions := []
	var seen := {}
	var exchange: Array = EXCHANGE.get(country, [])
	var biggest := 0
	for di in info.divisions.size():
		var d: Dictionary = info.divisions[di]
		var count := 0
		for l in lists:
			if not String(l.file) in d.files:
				continue
			for sq in l.squads:
				var tid := id + "_" + _slug(String(sq.name))
				while seen.has(tid):
					tid += "_2"
				seen[tid] = true
				teams.append({"id": tid, "name": String(sq.name), "division": called(d.name), "tier": di + 1})
				count += 1
		biggest = maxi(biggest, count)
		var up_n := 0 if di == 0 else _moves(exchange, di - 1)
		var down_n := 0 if di == info.divisions.size() - 1 else _moves(exchange, di)
		divisions.append({"name": called(d.name), "tier": di + 1, "clubs": count, "matches": 2 * (count - 1),
			"points": [3, 1, 0], "up": range(1, up_n + 1), "playoff": [], "playoff_winners": 0,
			"down": range(count - down_n + 1, count + 1), "notes": "v2 from the OpenSWOS world file"})
	var cup := _cup_rounds(teams.size() + int(CUP_MORE.get(country, 0)))
	var days := maxi(C26Calendar.FULL, 2 * (biggest - 1) + (2 if biggest % 2 == 1 else 0))   # a season's Saturdays, as England's (18 Dec)
	var cups := {"CUP": _cup_days(cup, CUP_CALENDAR), "CS": {"Final": 0}}
	var rules := {
		"about": "v2: a %s career from the OpenSWOS world file (C26World); assumed rules, editable in the career" % country,
		"tie_breaks": {"default": {"order": ["points", "goal_difference", "goals_scored", "head_to_head_points", "head_to_head_goal_difference"], "status": "assumed"}},
		"playoffs": {},
		"feeder": {"divisions": [], "placeholders": 0, "placeholder_tier": 6, "status": "none"},
		"cups": {
			"CUP": {"name": String(CUP_NAMES.get(country, country.to_upper() + " CUP")), "status": "assumed: every club from the first round, single matches",
				"entry": {String(cup[0].round_name): range(1, info.divisions.size() + 1)},
				"small_hosts": country in SMALL_HOSTS, "settle": {"default": "extra_time_penalties"}},
			"CS": {"name": "SUPER CUP", "status": "assumed: champions v cup winners (runners-up if the same)", "settle": {"default": "penalties"}},
		},
		"shield_cup": "CUP",
		"european_places": {"count": 0, "status": "C26Europe.PLACES"},
		"calendar": {"status": "assumed", "league_matchdays": days, "cup_rounds": cups},
	}
	if LEAGUE_CUPS.has(country):
		var lc: Array = LEAGUE_CUPS[country]
		var tiers := mini(int(lc[1]), divisions.size())
		var second := _cup_rounds(teams.filter(func(t): return int(t.tier) <= tiers).size(), "LC")
		rules.cups["LC"] = {"name": String(lc[0]), "status": "assumed: single matches, penalties when level",
			"entry": {String(second[0].round_name): range(1, tiers + 1)},
			"settle": {"default": "penalties", "Final": "extra_time_penalties"}}
		cups["LC"] = _cup_days(second, LEAGUE_CUP_CALENDAR)
		cup.append_array(second)
	return {"ok": true, "errors": [], "id": id, "season": SEASON, "country": country, "teams": teams,
		"divisions": divisions, "cup_rules": [], "cup_rounds": cup, "rules": rules, "readme": ""}


## Round rows (C26Pack's Cup_Rounds shape) for a cup of n clubs: Round 1 ... Quarter-final,
## Semi-final, Final.
static func _cup_rounds(n: int, id := "CUP") -> Array:
	var count := maxi(1, ceili(log(maxf(n, 2)) / log(2.0)))
	var names := []
	for i in count:
		var left := count - i
		names.append("Final" if left == 1 else "Semi-final" if left == 2 else "Quarter-final" if left == 3 else "Round %d" % (i + 1))
	var out := []
	for i in names.size():
		out.append({"cup_id": id, "round_order": str(i + 1), "round_name": names[i], "legs": "1"})
	return out


## Round name -> match day, the final on the calendar's last.
static func _cup_days(rounds: Array, calendar: Array) -> Dictionary:
	var out := {}
	for i in rounds.size():
		out[rounds[i].round_name] = int(calendar[maxi(calendar.size() - rounds.size() + i, 0)])
	return out


static func _moves(exchange: Array, i: int) -> int:
	return int(exchange[i]) if i < exchange.size() else DEFAULT_EXCHANGE


## A world pack's squads: club id -> squad (C26Squads' shape), the skills, overalls and years of
## birth as the team lists have them.
## levels: only its first divisions.
static func squads(pack_id: String, levels := 99) -> Dictionary:
	var country := ""
	for c in countries():
		if pack_id_for(c.name) == pack_id:
			country = c.name
	var pack := pack_for(country) if country != "" else {}
	if pack.is_empty():
		return {}
	var out := {}
	var ids: Array = pack.teams.map(func(t): return t.id)
	var k := 0
	var files := []
	for c in countries():
		if c.name == country:
			for d in c.divisions.slice(0, levels):
				files.append_array(d.files)
	for l in _lists():
		if not String(l.file) in files:
			continue
		var adjusted := C26Teams.teams(String(l.file))
		for j in l.squads.size():
			if k < ids.size():
				out[ids[k]] = _adjusted(l, j, adjusted)
			k += 1
	return out


static func _adjusted(l: Dictionary, j: int, adjusted: Array) -> Dictionary:
	var sq: Dictionary = (l.squads[j] as Dictionary).duplicate(true)
	if j < adjusted.size():
		var team: TeamFile.Team = adjusted[j]
		for i in mini(sq.players.size(), team.players.size()):
			var q: TeamFile.Player = team.players[i]
			sq.players[i].skills = Array(q.skills)
			if q.overall > 0:
				sq.players[i].overall = q.overall
			if q.born > 0:
				sq.players[i].born = q.born
		var key := String(l.file) + ":" + C26Squads.to_team(sq).name
		var e := TeamBase.of(key)
		if TeamBase.more(e):
			sq = C26Squads.apply_edits(sq, e)
		# The player's own edits, as at home (30 Dec: the owner's spreadsheet is to bring every name back, abroad too).
		var mine: Dictionary = Teams.pack().teams.get(key, {})
		if not mine.is_empty() and bool(Settings.get_value("teams", "career_edits")):
			sq = C26Squads.apply_edits(sq, mine)
	return sq


## One squad of a list, by the file and its place in it.
static func squad_of(file: String, j: int) -> Dictionary:
	for l in _lists():
		if String(l.file) == file:
			return _adjusted(l, j, C26Teams.teams(file))
	return {}


## The clubs in a country's lists below the divisions played (Italy's Italy 3 and D), not the reserve sides, as
## C26NonLeague.others has them: [[name, level, 0, true, [file, place]]].
static func lower(country: String) -> Array:
	var played := {}
	for c in countries():
		if c.name == country:
			for d in c.divisions:
				played[d.name] = true
	var out := []
	for l in _lists():
		var title := String(l.title).get_slice(" (", 0)
		if not title.begins_with(country + " ") or played.has(title) or not title.trim_prefix(country + " ").is_valid_int():
			continue
		for j in l.squads.size():
			var name := String(l.squads[j].name)
			if not (name.contains("U23") or name.contains("Fukury") or name.contains("Next Gen") or name.contains(" NG")):
				out.append([name, 3 if int(title.trim_prefix(country + " ")) <= 5 else 4, 0, true, [String(l.file), j]])
	return out


static var _cached: Array = []
static var _cached_stamp := -1

static func _lists() -> Array:
	var stamp := FileAccess.get_modified_time(C26Teams.WORLD) if FileAccess.file_exists(C26Teams.WORLD) else 0
	if stamp != _cached_stamp:
		_cached_stamp = stamp
		var d = JSON.parse_string(FileAccess.get_file_as_string(C26Teams.WORLD)) if stamp != 0 else null
		_cached = d if d is Array else []
	return _cached


## Reads the file beside the game's own work (it takes a frame or ten); true while it's still at it. Whoever needs the lists
## meanwhile reads them at once, as before.
static var _task := -1
static func reading() -> bool:
	if _task < 0:
		var stamp := FileAccess.get_modified_time(C26Teams.WORLD) if FileAccess.file_exists(C26Teams.WORLD) else 0
		if stamp == 0 or stamp == _cached_stamp:
			return false
		var got := []
		_got = [stamp, got]
		_task = WorkerThreadPool.add_task(func(): got.append(JSON.parse_string(FileAccess.get_file_as_string(C26Teams.WORLD))))
		return true
	if not WorkerThreadPool.is_task_completed(_task):
		return true
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if _cached_stamp != int(_got[0]):
		_cached_stamp = int(_got[0])
		_cached = _got[1][0] if _got[1][0] is Array else []
	_got = []
	return false


static var _got := []


static func _slug(s: String) -> String:
	var out := ""
	for ch in s.to_lower():
		out += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "_"
	return out
