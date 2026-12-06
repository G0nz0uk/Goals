class_name C26Career
extends RefCounted
## The 2026/27 career (docs/CAREER_2026_PLAN.md, D): a separate mode from the original game and
## from the v2 career on Goal!'s own teams (career.gd); the match itself is unchanged. Built from an
## imported pack (C26Pack) and the rules (res://data/career26_rules.json, copied into the career so
## each career keeps its season's rules and they can be edited). Season after season: the
## season's competitions (C26Season), then promotion, relegation and play-off winners move,
## Europe and the Community Shield come from the season's results, and the season goes into the
## history. Saved in user://career26/<slot>.json after every day.
##
## The National League isn't played (owner, 1 Dec: "skip national leagues"; rules feeder): its
## clubs are a pool below League Two, which League Two's relegated join and its promoted come
## from, at random; they still enter the FA Cup. Placeholder clubs (rules feeder placeholders)
## can be added to the pool; none now. Strength (for quick results) is by tier until squads are
## imported (B): 100, 85, 74, 65, 57, 50 for tiers 1-6, each club 10% either side by a hash of its
## id, until a squad is imported (C26Squads; then from the squad). All v2 choices.

const RULES := "res://data/career26_rules.json"
## Overridable so tests never touch the player's careers.
static var DIR := "user://career26"
const VERSION := 1
const TIER_STRENGTH := [100.0, 85.0, 74.0, 65.0, 57.0, 50.0]

var pack_id := ""
var club := ""                 # the player's club id ("" watches every match go by)
var year := 2026
var rules := {}
var clubs := {}                # id -> {name, placeholder}
var strength := {}             # id -> float
## For transfers (C26Market._restrength): each club's [skills, strength] at the start, and how
## strength follows skills: strength = start strength x (skills / start skills) ^ power
## (SQUAD_POWER; wider with ClubStrength's reference strengths).
var strength_base := {}
var strength_power := SQUAD_POWER
var history: Array = []        # one entry per finished season
var season: C26Season
var rng := RandomNumberGenerator.new()
## The transfer market (C26Market, v2): money, the squads the career has changed (club id ->
## squad, over the pack's squads.json) and every transfer made.
var budget := 0
var squads := {}
var transfers: Array = []
## v2 (owner, 5 Dec): every other club's budget (C26Market.budget_of), and injured players:
## club id -> {player name -> matches still to miss} (see _on_result).
var budgets := {}
var injuries := {}


static func default_rules() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(RULES))
	return d if d is Dictionary else {}


## Squad strength (C26Squads.strength, bunched: Premier League median about 108, League Two 96)
## spread onto the tier scale: 100 x (s / SQUAD_MID) ^ SQUAD_POWER, so the divisions' medians
## land near 100, 82, 71 and 65 (v2 calibration, 1 Dec, on the OpenSWOS 2026-27 squads).
const SQUAD_MID := 108.0
const SQUAD_POWER := 3.8


## A new career in a pack with the player's club. squads: club id -> squad (C26Squads); empty
## reads the pack's imported squads.json; clubs without a squad keep the strength by tier.
static func start(pack: Dictionary, club_id: String, seed := 0, squads := {}) -> C26Career:
	var c := C26Career.new()
	c.pack_id = pack.get("id", "")
	c.club = club_id
	c.rules = default_rules()
	c.year = int(String(pack.season).get_slice("/", 0)) if pack.has("season") else 2026
	c.rng.seed = seed if seed != 0 else hash(club_id + str(Time.get_unix_time_from_system()))
	if squads.is_empty():
		squads = C26Squads.load_squads(c.pack_id)
	# v2 (owner's list, 5 Dec; Settings teams/career_edits): the team editor's and CSV edits.
	var edited := C26Squads.with_edits(pack, squads) if bool(Settings.get_value("teams", "career_edits")) else {}
	for t in pack.teams:
		c.clubs[t.id] = {"name": t.name, "placeholder": false, "squad": squads.has(t.id)}
		c.strength[t.id] = _strength_for(t.id, int(t.tier))
		if squads.has(t.id):
			c.strength[t.id] = 100.0 * pow(C26Squads.strength(squads[t.id]) / SQUAD_MID, SQUAD_POWER)
	# The pool below the last played division: the clubs of the divisions not played (the
	# National League, owner's "skip national leagues") and any placeholders.
	var feeder := []
	var unplayed: Array = c.rules.feeder.get("divisions", [])
	for t in pack.teams:
		if t.division in unplayed:
			feeder.append(t.id)
	var n: int = int(c.rules.feeder.get("placeholders", 0))
	for i in n:
		var north := i < n / 2
		var id := "%s_club_%02d" % ["north" if north else "south", (i % maxi(n / 2, 1)) + 1]
		c.clubs[id] = {"name": "%s CLUB %d" % ["NORTH" if north else "SOUTH", (i % maxi(n / 2, 1)) + 1], "placeholder": true}
		c.strength[id] = _strength_for(id, int(c.rules.feeder.get("placeholder_tier", 6)))
		feeder.append(id)
	var divisions := []
	for d in pack.divisions:
		if d.name in unplayed:
			continue
		divisions.append({"name": d.name, "teams": pack.teams.filter(func(t): return t.division == d.name).map(func(t): return t.id)})
	# v2 (owner, 5 Dec): the reference strengths (ClubStrength), unless switched off.
	if ClubStrength.enabled():
		ClubStrength.apply_career(c, divisions, feeder)
	for id in squads:
		if c.strength.has(id):
			c.strength_base[id] = [C26Squads.strength(squads[id]), float(c.strength[id])]
	# Edited clubs start with their edited squads, the strength following the skills' change as
	# a transfer's does (so the reference strengths still place them).
	for id in edited:
		c.squads[id] = edited[id]
		if c.strength.has(id):
			C26Market._restrength(c, id)
	var top: Array = divisions[0].teams.duplicate()
	top.sort_custom(func(a, b): return c.strength[a] > c.strength[b])
	var european := top.slice(0, int(c.rules.european_places.count))
	c.season = C26Season.create(c.year, pack, c.rules, divisions, feeder, european, [], c.rng)
	c.season.on_result = c._on_result
	c._pack = pack
	if club_id != "":
		c.budget = C26Market.starting_budget(c)
	return c


var _pack := {}


static func _strength_for(id: String, tier: int) -> float:
	var base: float = TIER_STRENGTH[clampi(tier - 1, 0, TIER_STRENGTH.size() - 1)]
	var h := float(hash("strength:" + id) & 0xffff) / 65535.0
	return base * (0.9 + 0.2 * h)


func name_of(id: String) -> String:
	return String(clubs.get(id, {}).get("name", id)).to_upper()


## The player's match today (after the day's draws), or {}.
func pending() -> Dictionary:
	season.prepare(rng)
	return season.pending(club) if club != "" else {}


## Plays out the day (all but the player's match). False while the player's match waits.
func advance() -> bool:
	_market_day()
	return season.advance(club, match_strength(), rng, figures_for(season.matches_on(int(season.s.day))))


## The computer clubs' transfers, once on each window day (C26Market.computer_deals).
var market_done := ""
func _market_day() -> void:
	var key := "%s:%d" % [season.s.label, int(season.s.day)]
	if market_done == key:
		return
	market_done = key
	C26Market.computer_deals(self)


## Whether quick results use the original's formula (Settings teams/career_results).
static func original_results() -> bool:
	return str(Settings.get_value("teams", "career_results")) == "original"


## For the original's quick result: each club in matches, its figures (OriginalAssets.sample_from
## at OriginalQuickResult.SPEED) from today's squad (injured players replaced; clubs with no
## squad play their stand-in, C26Squads.team_for). Empty when the option is off. Kept while a
## squad is unchanged.
var _figures := {}
func figures_for(matches: Array) -> Dictionary:
	if not original_results():
		return {}
	var out := {}
	for m in matches:
		for id in [m.home, m.away]:
			if out.has(id):
				continue
			var sq := C26Market.match_squad(self, id)
			var key := str(hash(sq)) if not sq.is_empty() else "stand-in"
			if not _figures.has(id) or _figures[id][0] != key:
				var t := C26Squads.to_team(sq) if not sq.is_empty() else C26Squads.team_for(id, name_of(id), {})
				var f := OriginalAssets.sample_from(t, OriginalQuickResult.SPEED) if t.lineup().size() == 11 else {}
				_figures[id] = [key, f]
			out[id] = _figures[id][1]
	return out


## The player's result (from the match): goals, extra time, shoot-out [home, away] or [].
func record_player(m: Dictionary, hg: int, ag: int, et := false, pens := []) -> void:
	season.record(m, hg, ag, et, pens)


## The player's match in the real match (main.gd, match_view.gd). The club is side 0; swapped
## when it is the away side. m gets "extra" (MatchFlow.extra: 0 none, 1 extra time, 2 extra time
## then penalties, 3 penalties) and "carried" (goals each side brings from the tie's earlier leg,
## home first) for a deciding cup or play-off match.
func match_setup(m: Dictionary) -> Dictionary:
	m.extra = {"": 0, "extra_time": 1, "penalties": 3}.get(String(m.settle), 2)
	m.carried = [0, 0]
	if m.kind != "league" and m.settle != "":
		var ref: Array = m.ref
		var t: Dictionary = (season.s.cups[ref[0]].rounds[ref[1]].ties[ref[2]] if m.kind == "cup"
			else season.s.playoffs[ref[0]].stages[ref[1]].ties[ref[2]])
		for li in t.legs.size():
			var l: Dictionary = t.legs[li]
			if li == int(ref[3]) or not l.played:
				continue
			m.carried[0] += int(l.hg) if l.home == m.home else int(l.ag)
			m.carried[1] += int(l.ag) if l.home == m.home else int(l.hg)
	return m


## MatchFlow's extra and carried for the match (sides: the club is side 0).
static func match_extra(m: Dictionary, swapped: bool) -> Dictionary:
	var c: Array = m.get("carried", [0, 0])
	return {"extra": int(m.get("extra", 0)), "carried": [int(c[1]), int(c[0])] if swapped else [int(c[0]), int(c[1])]}


## The slot the career on screen is kept in.
static var slot := "slot1"


## Full time in the player's match (sides: the club is side 0): the result goes in, the rest of
## the day is played and the career saved.
static func record_played(m: Dictionary, swapped: bool, goals: Array, et: bool, pens: Array) -> void:
	var c := load_slot(slot)
	if c == null:
		return
	var hg := int(goals[1] if swapped else goals[0])
	var ag := int(goals[0] if swapped else goals[1])
	var p := []
	if pens.size() == 2:
		p = [int(pens[1]), int(pens[0])] if swapped else [int(pens[0]), int(pens[1])]
	# Scorers and injuries come with the club as side 0: home first, as the results.
	for key in ["scorers", "injuries", "goals"]:
		if m.has(key) and swapped:
			m[key] = m[key].map(func(e): var f: Array = e.duplicate(); f[0] = 1 - int(f[0]); return f)
	if m.has("motm") and swapped and not m.motm.is_empty():
		m.motm = [1 - int(m.motm[0]), String(m.motm[1])]
	c.record_player(m, hg, ag, et, p)
	c.advance()
	c.save(slot)


## The player's match today with a quick result (the hub's QUICK), then the rest of the day.
func quick_player(m: Dictionary) -> void:
	var r := season.result(m, match_strength(), rng, figures_for([m]))
	record_player(m, int(r.hg), int(r.ag), r.et, r.pens)
	advance()


## Days with no match for the club are played through (the hub's CONTINUE): stops at the
## club's next match, or the season's end. Returns how many days went by.
func run_to_next() -> int:
	var n := 0
	while not season.finished() and n < 400:
		if not pending().is_empty():
			break
		advance()
		n += 1
	return n


## The club's division index this season (-1: not in a played division).
func division_index() -> int:
	for di in season.s.divisions.size():
		if club in season.s.divisions[di].teams:
			return di
	return -1


## Every remaining day of the season with quick results, the player's matches included (tests,
## and the "skip" choice).
func simulate_season() -> void:
	var guard := 0
	while not season.finished() and guard < 400:
		guard += 1
		var m := pending()
		if not m.is_empty():
			var r := season.result(m, match_strength(), rng, figures_for([m]))
			season.record(m, int(r.hg), int(r.ag), r.et, r.pens)
		advance()


## The season's end: tables, moves, cups; returns the history entry it adds. Then the next
## season starts with the clubs moved.
func next_season() -> Dictionary:
	var s := season.s
	var entry := {"season": s.label, "divisions": [], "cups": {}, "errors": []}
	var finals := []
	for di in s.divisions.size():
		var d: Dictionary = s.divisions[di]
		var order: Array = season.table(di).map(func(r): return r.team)
		var po_winner: String = s.playoffs.get(d.name, {}).get("winner", "")
		var up: Array = d.up.map(func(p): return order[int(p) - 1])
		if po_winner != "":
			up.append(po_winner)
		var down: Array = d.down.map(func(p): return order[int(p) - 1])
		finals.append({"order": order, "up": up, "down": down})
		entry.divisions.append({"name": d.name, "order": order, "champions": order[0], "promoted": up,
			"playoff_winner": po_winner, "relegated": down,
			"points": season.table(di).map(func(r): return r.pts)})
	for id in s.cups:
		entry.cups[id] = _cup_winner(s.cups[id])
	# Prize money for every club: the league place, then the cups (C26Market.cup_prize).
	var cup_money := C26Market.cup_prize(s.cups)
	for di in finals.size():
		for pos in finals[di].order.size():
			var id: String = finals[di].order[pos]
			C26Market.add_budget(self, id, C26Market.season_income(int(s.divisions[di].tier), pos + 1, finals[di].order.size()) + int(cup_money.get(id, 0)))
	if club != "":
		entry.club = _club_record(finals)
		for di in finals.size():
			var pos: int = finals[di].order.find(club)
			if pos >= 0:
				entry.club.prize = C26Market.season_income(int(s.divisions[di].tier), pos + 1, finals[di].order.size())
		entry.club.cup_prize = int(cup_money.get(club, 0))
	# The top scorer of each competition.
	entry.scorers = {}
	for comp in s.get("scorers", {}):
		var top := top_scorers(comp, 1)
		if not top.is_empty():
			entry.scorers[comp] = top[0]
	history.append(entry)
	injuries = {}   # the summer heals everyone
	# Moves between neighbouring divisions; the bottom division's relegated join the feeder
	# pool, and that many placeholders come up.
	var new_divs := []
	var feeder: Array = s.feeder.duplicate()
	for di in finals.size():
		var keep: Array = s.divisions[di].teams.filter(func(t): return not t in finals[di].up and not t in finals[di].down)
		if di > 0:
			keep.append_array(finals[di - 1].down)
		if di + 1 < finals.size():
			keep.append_array(finals[di + 1].up)
		else:
			var count: int = finals[di].down.size()
			var picks := []
			for k in count:
				picks.append(feeder.pop_at(rng.randi_range(0, feeder.size() - 1)))
			keep.append_array(picks)
			feeder.append_array(finals[di].down)
		if keep.size() != s.divisions[di].teams.size():
			entry.errors.append("%s would have %d clubs (%d before)" % [s.divisions[di].name, keep.size(), s.divisions[di].teams.size()])
		new_divs.append({"name": s.divisions[di].name, "teams": keep})
	var top: Array = finals[0].order
	var european := top.slice(0, int(rules.european_places.count))
	var champions: String = top[0]
	var fa: String = entry.cups.get("FA", "")
	var shield := [champions, fa if fa != "" and fa != champions else top[1]]
	year += 1
	season = C26Season.create(year, _pack, rules, new_divs, feeder, european, shield, rng)
	season.on_result = _on_result
	return entry



# ---- v2: scorers and injuries (owner, 5 Dec) ----

## Goals scored and injuries for each result (C26Season.on_result). The player's played match
## brings its own (m.scorers [[side, name]], m.injuries [[side, name, serious]], side 0 = home
## after record_played turns them round); every other result gets them made up here, from a
## random stream of its own (the results' stream is untouched):
##  - each goal to one of the side's eleven on the pitch, by position and shooting: forwards
##    1, midfielders 0.45, defenders 0.12, keepers never, times (shooting / 100) ^ 4;
##  - an injury to one of each side's eleven 7 matches in 100, out for 1-8 matches (mostly
##    1-3); in the played match a serious injury ("IS INJURED") 2-6 matches, a knock ("IS HURT")
##    1 match one time in three.
## Injured players miss their club's next matches (any competition): match_squad() leaves them
## out. v2 figures, not SWOS's (its injury rules aren't traced here).
const INJURY_CHANCE := 0.07
const INJURY_MATCHES := [1, 1, 1, 2, 2, 3, 3, 4, 5, 6, 8]

func _on_result(m: Dictionary, hg: int, ag: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash([str(rng.seed), String(season.s.label), String(m.kind), m.ref, hg, ag])
	var comp := competition_of(m)
	var events := []          # [side, name, minute, added, own goal]
	var elevens := [[], []]
	for side in 2:
		var id: String = m.home if side == 0 else m.away
		# The matches the injured have now missed.
		var out: Dictionary = injuries.get(id, {})
		for name in out.keys():
			out[name] = int(out[name]) - 1
			if int(out[name]) <= 0:
				out.erase(name)
		var xi := _eleven(id)
		elevens[side] = xi
		if xi.is_empty():
			continue
		var goals := hg if side == 0 else ag
		var names := []
		if m.has("scorers"):
			for e in m.scorers:
				if int(e[0]) == side:
					names.append(String(e[1]))
		else:
			var ft: Array = m.get("ft", [hg, ag])
			for g in goals:
				var n := _pick_scorer(xi, r)
				names.append(n)
				if n != "":
					var t: Vector2i = goal_time(r, g >= int(ft[side]))
					events.append([side, n, t.x, t.y, false])
		if comp != "":
			var table: Dictionary = season.s.get_or_add("scorers", {}).get_or_add(comp, {})
			for n in names:
				if n != "":
					var key := "%s|%s" % [id, n]
					table[key] = int(table.get(key, 0)) + 1
		if m.has("injuries"):
			for e in m.injuries:
				if int(e[0]) == side and (bool(e[2]) or r.randi() % 3 == 0):
					out[String(e[1])] = r.randi_range(2, 6) if bool(e[2]) else 1
		elif r.randf() < INJURY_CHANCE:
			var p: Dictionary = xi[r.randi() % xi.size()]
			out[String(p.name)] = INJURY_MATCHES[r.randi() % INJURY_MATCHES.size()]
		if out.is_empty():
			injuries.erase(id)
		else:
			injuries[id] = out
	if m.has("goals"):
		events = m.goals.duplicate(true)
	events.sort_custom(func(a, b): return int(a[2]) < int(b[2]) or (int(a[2]) == int(b[2]) and int(a[3]) < int(b[3])))
	var motm: Array = m.get("motm", [])
	if motm.is_empty():
		motm = pick_motm(elevens, events, hg, ag, r)
	return {"goals": events, "motm": motm}


## v2: when a made-up goal was scored, (minute, added time): in 90 minutes 1-90, with 3 goals
## in 100 in first-half added time (45+1 to 45+4) and 7 in 100 in second-half added time (90+1 to
## 90+7); in extra time 91-120, with 105+1 to 105+2 and 120+1 to 120+3 now and then. v2's
## figures, loosely after how often goals come in added time in today's game.
static func goal_time(r: RandomNumberGenerator, extra_time: bool) -> Vector2i:
	var u := r.randf()
	if extra_time:
		if u < 0.05:
			return Vector2i(105, r.randi_range(1, 2))
		if u < 0.13:
			return Vector2i(120, r.randi_range(1, 3))
		return Vector2i(r.randi_range(91, 120), 0)
	if u < 0.03:
		return Vector2i(45, r.randi_range(1, 4))
	if u < 0.10:
		return Vector2i(90, r.randi_range(1, 7))
	return Vector2i(r.randi_range(1, 90), 0)


## v2: the man of the match for a made-up result, [side, name] (side 0 = home): weighted towards
## the winners (all of a draw's players count), the scorers (goals count 3 each) and the better
## players (overall rating); a keeper who kept a clean sheet counts double.
static func pick_motm(elevens: Array, events: Array, hg: int, ag: int, r: RandomNumberGenerator) -> Array:
	var pool := []
	var total := 0.0
	for side in 2:
		var won := (hg > ag) if side == 0 else (ag > hg)
		var lost := (hg < ag) if side == 0 else (ag < hg)
		for p in elevens[side]:
			var w := pow(float(PlayerRating.overall(p.skills, int(p.position))) / 70.0, 3) * (2.0 if won else (0.3 if lost else 1.0))
			for e in events:
				if int(e[0]) == side and String(e[1]) == String(p.name) and not bool(e[4]):
					w += 3.0
			if int(p.position) == 0 and (ag if side == 0 else hg) == 0:
				w *= 2.0
			pool.append([side, String(p.name), w])
			total += w
	if pool.is_empty() or total <= 0.0:
		return []
	var x := r.randf() * total
	for e in pool:
		x -= float(e[2])
		if x <= 0.0:
			return [int(e[0]), String(e[1])]
	return [int(pool[-1][0]), String(pool[-1][1])]


## The competition a match counts for in the scorers' tables: its division's name or its cup's
## ("" for the play-offs and the Community Shield).
func competition_of(m: Dictionary) -> String:
	match String(m.kind):
		"league":
			return String(season.s.divisions[int(m.ref[0])].name)
		"cup":
			return "" if String(m.ref[0]) == "CS" else String(season.s.cups[m.ref[0]].name)
	return ""


## The players on the pitch for a club (its match squad's shirts 1-11).
func _eleven(id: String) -> Array:
	var sq := C26Market.match_squad(self, id)
	return sq.get("players", []).filter(func(p): return int(p.shirt) >= 1 and int(p.shirt) <= 11)


static func _pick_scorer(xi: Array, r: RandomNumberGenerator) -> String:
	var weights := []
	var total := 0.0
	for p in xi:
		var w: float = [0.0, 0.12, 0.45, 1.0][clampi(int(p.position), 0, 3)] * pow(float(p.skills[5]) / 100.0, 4)
		weights.append(w)
		total += w
	if total <= 0.0:
		return ""
	var x := r.randf() * total
	for i in xi.size():
		x -= weights[i]
		if x <= 0.0:
			return String(xi[i].name)
	return String(xi[-1].name)


## A competition's leading scorers: [{name, club, goals}], most first.
func top_scorers(comp: String, n := 30) -> Array:
	var table: Dictionary = season.s.get("scorers", {}).get(comp, {})
	var out := []
	for key in table:
		out.append({"club": String(key).get_slice("|", 0), "name": String(key).get_slice("|", 1), "goals": int(table[key])})
	out.sort_custom(func(a, b): return a.goals > b.goals or (a.goals == b.goals and a.name < b.name))
	return out.slice(0, n)


## Matches a player still misses (0: fit).
func injured_for(id: String, name: String) -> int:
	return int(injuries.get(id, {}).get(name, 0))


## The strengths for today's quick results: a club with injured first-eleven players plays
## with them replaced (C26Market.match_squad), its strength scaled as a transfer would.
func match_strength() -> Dictionary:
	if injuries.is_empty():
		return strength
	var out := strength.duplicate()
	for id in injuries:
		var full := C26Market.squad(self, id)
		if full.is_empty() or not out.has(id):
			continue
		var a := C26Squads.strength(full)
		var b := C26Squads.strength(C26Market.match_squad(self, id))
		if a > 0.0 and b < a:
			out[id] = float(out[id]) * pow(b / a, strength_power)
	return out

static func _cup_winner(cup: Dictionary) -> String:
	if cup.rounds.is_empty():
		return ""
	var last: Dictionary = cup.rounds[-1]
	return last.ties[0].winner if last.ties.size() == 1 else ""


func _club_record(finals: Array) -> Dictionary:
	for di in finals.size():
		var pos: int = finals[di].order.find(club)
		if pos >= 0:
			var outcome := "promoted" if club in finals[di].up else ("relegated" if club in finals[di].down else "")
			return {"division": season.s.divisions[di].name, "position": pos + 1, "outcome": outcome}
	return {}


# ---- saving ----

func to_dict() -> Dictionary:
	return {"version": VERSION, "pack_id": pack_id, "club": club, "year": year, "rules": rules, "clubs": clubs,
		"strength": strength, "history": history, "season": season.s, "rng_seed": str(rng.seed), "rng_state": str(rng.state), "pack": _pack,
		"budget": budget, "squads": squads, "transfers": transfers,
		"strength_base": strength_base, "strength_power": strength_power, "budgets": budgets, "injuries": injuries, "market_done": market_done}


static func from_dict(d: Dictionary) -> C26Career:
	var c := C26Career.new()
	c.pack_id = d.get("pack_id", "")
	c.club = d.get("club", "")
	c.year = int(d.get("year", 2026))
	c.rules = d.get("rules", {})
	c.clubs = d.get("clubs", {})
	c.strength = d.get("strength", {})
	c.history = d.get("history", [])
	c.season = C26Season.from_dict(d.get("season", {}))
	c.season.on_result = c._on_result
	c.budgets = d.get("budgets", {})
	c.injuries = d.get("injuries", {})
	c.market_done = String(d.get("market_done", ""))
	c.rng.seed = String(d.get("rng_seed", "0")).to_int()
	c.rng.state = String(d.get("rng_state", "0")).to_int()
	c._pack = d.get("pack", {})
	c.squads = d.get("squads", {})
	c.transfers = d.get("transfers", [])
	c.strength_base = d.get("strength_base", {})
	c.strength_power = float(d.get("strength_power", SQUAD_POWER))
	# Careers saved before the market (2 Dec) start with the starting budget.
	c.budget = int(d.get("budget", C26Market.starting_budget(c) if c.club != "" else 0))
	return c


func save(slot := "slot1") -> bool:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(DIR.path_join(slot + ".json"), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict()))
	return true


static func load_slot(slot := "slot1") -> C26Career:
	var p := DIR.path_join(slot + ".json")
	if not FileAccess.file_exists(p):
		return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	return from_dict(d) if d is Dictionary else null
