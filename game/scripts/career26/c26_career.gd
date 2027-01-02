class_name C26Career
extends RefCounted
## The 2026/27 career (docs/CAREER_2026_PLAN.md, D): a separate mode from the original game and
## from the v2 career on Goal!'s own teams (career.gd); the match itself is unchanged. Built from an
## imported pack (C26Pack) and the rules (res://data/career26_rules.json, copied into the career so
## each career keeps its season's rules and they can be edited). Season after season: the
## season's competitions (C26Season), then promotion, relegation and play-off winners move,
## Europe and the English Super Cup come from the season's results, and the season goes into the
## history. Saved in user://career26/<slot>.json after every day.
##
## The National Leagues are played in careers begun from 1.3.8 on (C26Pyramid). In older ones, and with that off, the
## Non-League Premier isn't (owner, 1 Dec: "skip national leagues"; rules feeder): its
## clubs are a pool below Fourth Division, which Fourth Division's relegated join and its promoted come
## from, at random; they still enter the English Cup. Placeholder clubs (rules feeder placeholders)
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
var levels := MatchLevels.UNSET.duplicate()   # v2 (28 Dec): the computer and keeper level of its matches, hard to easy (MatchLevels)
var rules := {}
var clubs := {}                # id -> {name, placeholder}
var strength := {}             # id -> float
## For transfers (C26Market._restrength): each club's [skills, strength] at the start, and how
## strength follows skills: strength = start strength x (skills / start skills) ^ power
## (SQUAD_POWER; wider with ClubStrength's reference strengths).
var strength_base := {}
var jobs := {}                # your reputation, clubs, offers (C26Jobs)
var winter := {}              # January's African Finals and who is away at it (C26Winter)
var nations := {}             # the Nations Series being played, and who is called up (C26Nations)
var tournaments: Array = []   # the summers' World Cups and Euros (C26Summers)
var curve := []              # [a, k]: a club's strength by its eleven's average rating, e ^ (a + k x rating) (fit_curve)
var scale := []              # careers outside England: C26Europe.world_scale, as it was at the start
var strength_power := SQUAD_POWER
var history: Array = []        # one entry per finished season
var season: C26Season
var rng := RandomNumberGenerator.new()
## The transfer market (C26Market, v2): money, the squads the career has changed (club id ->
## squad, over the pack's squads.json) and every transfer made.
var budget := 0
var seated := false      # your eleven put into its own lines (C26Market.seat; careers before 18 Dec once)
var stadium := {}   # the player's club's building work (C26Stadium, 18 Dec)
var board := {}     # what the club's board have decided (C26Board, 18 Dec)
var tips := {}      # the season's predictions: the strengths they are made from (C26Tips, 30 Dec)
## v2 (19 Dec): wages and sponsors (C26Money), and what last summer did to your squad (C26Ages).
var wages := {"weeks": 0}
var sponsors := {}
var books := {}   # v2 (24 Dec): every club's accounts (C26Books)
var boards := {}  # v2 (24 Dec): what the other clubs' boards do (C26Boards)
var summer := {}
var free: Array = []   # players without a club (C26Contracts)
var abroad := {}    # the clubs abroad (C26Abroad): {since, net}
var training := {}  # who improved in January, and the assistant's report last read (C26Training)
var rusty := {}     # who has got worse at your club for want of games (C26Ages): {when: "season:window", players: [[name, was, now]]}
var _bills := {}    # club id -> [division, wages a week] (C26Money.bill), not saved
var squads := {}
var transfers: Array = []
var player_history: Dictionary = {}   # v2 (13 Dec): name -> [[season, club, apps, goals, average x10, assists, tackles, clean sheets, men of the match]] (C26Stats; the first five before 1.3.14)
var ballon: Array = []                # v2 (21 Dec): each year's Ballon d'Or (C26Ballon)
var records: Dictionary = {}          # v2 (13 Dec): the career's records (C26Stats)
var loans: Array = []                 # v2 (13 Dec): C26Moves
var wishlist: Array = []
var unhappy: Dictionary = {}
var talks: Dictionary = {}     # v2 (13 Dec): turned-down bids this window, "season|window|club|player" -> count
## v2 (owner, 5 Dec): every other club's budget (C26Market.budget_of), and injured players:
## club id -> {player name -> matches still to miss} (see _on_result).
var budgets := {}
var injuries := {}
## v2: computer clubs' offers for the player's players (C26Market.make_offer): the one standing,
## and those turned down this window ("season:window" -> ["club>player"]).
var offers: Array = []
var refused := {}
## v2 (owner, 20 Dec): C26Deals. Your players on the lists (name -> {loan, price, rounds, back}), your bids waiting, the clubs' answers.
var listed := {}
var kept: Array = []            # v2 (owner, 22 Dec): your players no club may bid for (C26Deals.keep)
var youth: Array = []           # v2 (owner, 22 Dec): your under 21s who've been up and gone back (C26Youth)
var bids: Array = []
var replies: Array = []
var asks: Array = []       # clubs asked about a player, and their answers (C26Approach)
var answers := {}
var thoughts: Array = []   # your players' answers to a new contract (C26Contracts)
## v2 (owner, 7 Dec: "2 yellows in the same game and you get a red and miss the next match, a
## straight red and you miss the next 3 matches"): club id -> {player name -> matches still to
## miss}. Sent off after two yellow cards in one match: SECOND_YELLOW_BAN matches; a straight red:
## STRAIGHT_RED_BAN. Served in the club's next matches, any competition, as injuries are
## (C26Market.match_squad leaves him out); the summer doesn't wipe them.
var tired := {}                 # v2 (22 Dec): C26Fitness
var suspensions := {}
var referees := {}             # v2 (13 Dec): referee name -> [matches, yellows, reds] (C26Referees)
const SECOND_YELLOW_BAN := 1
const STRAIGHT_RED_BAN := 3
## Made-up results' cards (MatchDetails' figures): yellows a side, a straight red's chance, and
## the chance a booked player's second booking stands (sent off). v2 figures, unverified.
const SECOND_YELLOW_CHANCE := 0.25


static func default_rules() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(RULES))
	return d if d is Dictionary else {}


## Squad strength (C26Squads.strength, bunched: First Division median about 108, Fourth Division 96)
## spread onto the tier scale: 100 x (s / SQUAD_MID) ^ SQUAD_POWER, so the divisions' medians
## land near 100, 82, 71 and 65 (v2 calibration, 1 Dec, on the OpenSWOS 2026-27 squads).
const SQUAD_MID := 108.0
const SQUAD_POWER := 3.8


## A new career in a pack with the player's club. squads: club id -> squad (C26Squads); empty
## reads the pack's imported squads.json; clubs without a squad keep the strength by tier.
static func start(pack: Dictionary, club_id: String, seed := 0, squads := {}) -> C26Career:
	pack = C26Pyramid.pack(pack)
	var c := C26Career.new()
	c.pack_id = pack.get("id", "")
	c.club = club_id
	c.rules = (pack.rules as Dictionary).duplicate(true) if pack.has("rules") else default_rules()   # C26World's packs carry their own
	if pack.get("pyramid", false):
		C26Pyramid.rules(c.rules, pack)
	if C26Contracts.on():
		c.rules.contracts = true
	c.year = int(String(pack.season).get_slice("/", 0)) if pack.has("season") else 2026
	c.rng.seed = seed if seed != 0 else hash(club_id + str(Time.get_unix_time_from_system()))
	if squads.is_empty():
		squads = C26Squads.load_squads(c.pack_id)
	squads = C26Seconds.tidy(pack, squads)
	# v2 (owner's list, 5 Dec; Settings teams/career_edits): the team editor's and CSV edits.
	var edited := C26Squads.with_edits(pack, squads) if bool(Settings.get_value("teams", "career_edits")) else {}
	for t in pack.teams:
		c.clubs[t.id] = {"name": t.name, "placeholder": false, "squad": squads.has(t.id)}
		c.strength[t.id] = _strength_for(t.id, int(t.tier))
		if squads.has(t.id):
			c.strength[t.id] = 100.0 * pow(C26Squads.strength(squads[t.id]) / SQUAD_MID, SQUAD_POWER)
	# The pool below the last played division: the clubs of the divisions not played (the
	# Non-League Premier, owner's "skip national leagues") and any placeholders.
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
		c.scale = C26Europe.world_scale(c.pack_id)
		if C26Pyramid.has(c):   # the part-timers are placed on the curve these give, below
			ClubStrength.apply_career(c, divisions.slice(0, C26Pyramid.FIRST - 1), [])
		elif c.scale.is_empty():
			ClubStrength.apply_career(c, divisions, feeder)
		else:
			ClubStrength.apply_world(c, divisions, squads)
	for id in squads:
		if c.strength.has(id):
			c.strength_base[id] = [C26Squads.strength(squads[id]), float(c.strength[id])]
	# Edited clubs start with their edited squads, the strength following the skills' change as
	# a transfer's does (so the reference strengths still place them): the best eleven now against the best eleven before.
	# (Until 30 Dec it was against the listed eleven, so a club with only its name changed came out up to a third stronger.)
	for id in edited:
		c.squads[id] = edited[id]
		if c.strength.has(id):
			var before := C26Squads.strength(C26Market.best_eleven(squads[id], {}))
			if before > 0.0:
				c.strength[id] = float(c.strength[id]) * pow(C26Squads.strength(C26Market.best_eleven(edited[id], {})) / before, c.strength_power)
	var part_time := C26Pyramid.squads(pack, bool(Settings.get_value("teams", "career_edits"))) if C26Pyramid.has(c) or C26Lower.has(c) else {}
	if C26Lower.has(c):
		part_time = C26Seconds.tidy(pack, part_time, squads)
	for id in part_time:
		c.squads[id] = C26Market.best_eleven(part_time[id], {})
		c.clubs[id].squad = true
	for t in pack.teams if C26Pyramid.has(c) else []:
		if int(t.tier) >= C26Pyramid.FIRST:
			c.clubs[t.id].village = true
			c.clubs[t.id].nl = true
	if C26Lower.has(c):
		C26Lower.begin(c, pack)
	# Your club starts with its best eleven, as the computer clubs pick theirs (C26Market.best_eleven;
	# the owner, 13 Dec: a 68 forward in Manchester Blue's listed eleven). v2's rule.
	var own: Dictionary = c.squads.get(club_id, squads.get(club_id, {}))
	if not own.is_empty():
		c.squads[club_id] = C26Market.best_eleven(own, {})
		c.seated = bool(Settings.get_value("match", "best_eleven"))
	# So does every other club (19 Dec): the files' elevens left out many of the best, who were then
	# priced, sold and lent as reserves. The strengths stay as they are.
	for id in squads:
		if c.clubs.has(id):
			if id != club_id:
				c.squads[id] = C26Market.best_eleven(c.squads.get(id, squads[id]), {})
			C26Market.rebase(c, id)
	for id in c.squads:
		C26Seconds.tell_apart(c.squads[id])
	c.fit_curve()
	for id in part_time:
		C26Pyramid.place(c, id)
	var top: Array = divisions[0].teams.duplicate()
	top.sort_custom(func(a, b): return c.strength[a] > c.strength[b])
	var european := C26Europe.qualifiers(c, top)
	c._pack = pack
	c.season = C26Season.create(c.year, pack, c.rules, divisions, feeder, european, [], c.rng, C26NonLeague.draw(c, feeder, divisions))
	c.season.on_result = c._on_result
	c.season.on_tie = c._on_tie
	c.abroad = {"since": c.year, "net": 0}
	c._fill_in()
	C26Europe.add(c)   # v2 (13 Dec): the European Champions, European Shield and European Plate
	C26Europe.add_leagues(c)
	C26Contracts.begin(c)
	C26Money.new_season(c)
	if club_id != "":
		c.budget = C26Market.starting_budget(c)
		C26Board.allowance(c)   # the board decide as the window opens, before any deal (19 Dec)
	C26Tips.note(c)
	return c


var _pack := {}


## What a career has had since 19 Dec: a squad for every club, an age for every player, sponsors.
func _fill_in() -> void:
	if C26Ages.on():
		var known := {}   # older careers' squads were kept without the birth years
		for id in C26Market._pack_squads(self):
			for p in C26Market._pack_squads(self)[id].get("players", []):
				if int(p.get("born", 0)) > 0:
					known[String(p.name)] = int(p.born)
		for id in squads:
			for p in squads[id].get("players", []):
				if int(p.get("born", 0)) <= 0 and known.has(String(p.name)):
					p.born = known[String(p.name)]
				C26Ages.guess_born(p)
	C26Ages.fill_squads(self)
	C26Money.sign_sponsors(self)


## v2 (19 Dec; the owner: Munich Red 7th "is major for them"): a club's strength follows its eleven's average rating. It followed
## the sum of the skills to a high power, so a few points' change within a club counted over twice what the same gap
## between two clubs does: Main Black with an eleven of 81 passed Munich Red's 84 by half as much again. The curve is the
## start's own: all the English career's clubs (scale, in other countries), strength against rating. What sets a club off it (the reference tables) fades by
## FADE a season, as the squads change. Careers from before this keep their old sum.
const FADE := 0.15

func fit_curve() -> void:
	curve = []
	var points := []
	for id in strength_base:
		var rating := C26Moves.eleven_average(C26Market.squad(self, id))
		if rating > 0.0 and float(strength_base[id][1]) > 0.0:
			strength_base[id] = [strength_base[id][0], strength_base[id][1], rating]
			points.append(Vector2(rating, log(float(strength_base[id][1]))))
	if not scale.is_empty():
		points = scale.map(func(x): return Vector2(float(x[2]), log(float(x[1]))))
	if points.size() < 4:
		return
	var mean := Vector2.ZERO
	for p in points:
		mean += p / points.size()
	var xx := 0.0
	var xy := 0.0
	for p in points:
		xx += (p.x - mean.x) * (p.x - mean.x)
		xy += (p.x - mean.x) * (p.y - mean.y)
	if xx <= 0.0 or xy <= 0.0:
		return
	curve = [mean.y - xy / xx * mean.x, xy / xx]


## The strength now of a club that began at `was` with an eleven averaging `rating`, which averages `now`. To six places: a save keeps
## no more than fourteen figures, and two clubs as good as level changed places when it was opened again (30 Dec).
func strength_now(was: float, rating: float, now: float) -> float:
	var off := log(maxf(was, 1.0)) - float(curve[0]) - float(curve[1]) * rating
	return roundf(exp(float(curve[0]) + float(curve[1]) * now + off * pow(1.0 - FADE, history.size())) * 1000000.0) / 1000000.0   # divided, not snapped: the nearest number to what the save says


static func _strength_for(id: String, tier: int) -> float:
	var base: float = TIER_STRENGTH[clampi(tier - 1, 0, TIER_STRENGTH.size() - 1)]
	var h := float(hash("strength:" + id) & 0xffff) / 65535.0
	return base * (0.9 + 0.2 * h)


## The clubs below the divisions played (the Non-League Premier's pool, and the cup's from lower down), for their grounds (Stadiums.is_village):
## the match team's name -> the whole one.
func _village_ground(id: String) -> bool:
	return (clubs[id].has("nl") and not clubs[id].has("seats") and Stadiums.proper(game_name(id)) <= 0
		and int(C26Stadium._ground(self, id).get("extra", 0)) == 0)


func non_league() -> Dictionary:
	var out := {}
	var small: Array = season.s.feeder + season.s.get("minnows", [])
	for d in season.s.divisions if C26Pyramid.has(self) or C26Lower.has(self) else []:
		if int(d.tier) >= (C26Pyramid.FIRST if C26Pyramid.has(self) else C26Lower.FROM):
			# Not a League club that has come down, one whose own ground is known, or yours with a new stand.
			small.append_array(d.teams.filter(_village_ground))
	for id in small:
		if bool(clubs[id].get("village", true)):
			out[game_name(id).substr(0, 19)] = game_name(id)
	return out


func name_of(id: String) -> String:
	return club_name(id).to_upper()


## The game's own name for a club, in capitals, whatever the player calls it: grounds, derbies and village pitches are listed by it.
## With names of the player's own, asking by name_of() found none of them (1 Jan 2027).
func game_name(id: String) -> String:
	return (String(clubs[id].get("name", id)) if clubs.has(id) else String(C26Europe._names.get(id, id))).to_upper()


func club_name(id: String) -> String:
	return AlteredClubs.yours(String(clubs[id].get("name", id)) if clubs.has(id) else String(C26Europe._names.get(id, id)))


## The player's match today (after the day's draws), or {}.
func pending() -> Dictionary:
	season.prepare(rng)
	return season.pending(club) if club != "" else {}


## Plays out the day (all but the player's match). False while the player's match waits.
func advance() -> bool:
	_market_day()
	var on: bool = season.advance(club, match_strength(), rng, figures_for(season.matches_on(int(season.s.day))))
	if not pending().is_empty():
		C26Youth.call_up(self)   # too few fit players for your match
	return on


## The computer clubs' transfers, once on each window day (C26Market.computer_deals).
var market_done := ""
func _market_day() -> void:
	var key := "%s:%d" % [season.s.label, int(season.s.day)]
	if market_done == key:
		return
	market_done = key
	C26Money.pay(self, C26Money.week(self))
	C26Books.window(self)
	if club != "":
		C26Board.allowance(self)
	if int(season.s.day) == int(C26Market.WINDOWS[1][0]):
		C26Ages.january(self)
		C26Training.january(self)
	C26Winter.day(self)   # v2: January's African Finals (23 Dec)
	C26Nations.day(self)   # v2: the Nations Series's breaks (23 Dec)
	C26Moves.day(self)   # v2: loans ending, unhappy players (13 Dec)
	C26Market.computer_deals(self)
	C26Boards.day(self)
	C26Contracts.free_day(self)
	if int(season.s.day) == int(C26Market.WINDOWS[1][1]):
		C26Contracts.january(self)
	C26Deals.day(self)
	C26Approach.day(self)   # v2: clubs asked about a player (23 Dec)
	C26Contracts.answers(self)   # v2: your players who were thinking about a new contract (31 Dec)
	C26Stats.abroad(self)   # v2: who scored in the leagues abroad (23 Dec)
	C26Market.make_offer(self)
	if int(season.s.day) == int(C26Market.WINDOWS[1][0]):
		C26Jobs.look(self)
	C26Boards.ask_you(self)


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
			var sq := C26Boards.lift_squad(self, id, C26Market.match_squad(self, id))
			var key := str(hash(sq)) if not sq.is_empty() else "stand-in"
			if not _figures.has(id) or _figures[id][0] != key:
				var t := C26Squads.to_team(sq) if not sq.is_empty() else C26Squads.team_for(id, game_name(id), {})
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
	C26Youth.call_up(self)
	m.extra = {"": 0, "extra_time": 1, "penalties": 3}.get(String(m.settle), 2)
	m.carried = [0, 0]
	m.second_leg = false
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
			m.second_leg = true
	return m


## MatchFlow's extra and carried for the match (sides: the club is side 0).
static func match_extra(m: Dictionary, swapped: bool) -> Dictionary:
	var c: Array = m.get("carried", [0, 0])
	return {"extra": int(m.get("extra", 0)), "carried": [int(c[1]), int(c[0])] if swapped else [int(c[0]), int(c[1])],
		"second_leg": bool(m.get("second_leg", false))}


## The slot the career on screen is kept in.
static var slot := "slot1"


## The day's other matches as they stand at half time in the player's (owner, 22 Dec: "at half time can we view the league's other
## results being played"): [{kind, comp, home, away, hg, ag, goals (the first half's)}]. They are settled now, on random numbers of
## their own, and kept with the career, so full time (C26Season.advance) has the same goals at the same minutes. v2's.
func latest_scores() -> Array:
	var today := int(season.s.day)
	var all := season.matches_on(today).filter(func(m): return m.home != club and m.away != club)
	if int(season.s.get("latest", {}).get("day", -1)) != today:
		season.s.latest = {"day": today, "matches": {}}
	var kept: Dictionary = season.s.latest.matches
	var open := all.filter(func(m): return not kept.has("%s|%s" % [m.home, m.away]))   # all, or cup ties drawn since (a second match of yours today)
	if not open.is_empty():
		var r := RandomNumberGenerator.new()
		r.seed = hash([str(rng.seed), str(rng.state), String(season.s.label), today, "half time"])
		var figures := figures_for(open)
		var power := match_strength()
		for m in open:
			var q := season.result(m, power, r, figures)
			q.scorers = []
			q.goals = []
			q.half = [0, 0]
			if m.has("ft"):
				q.ft = m.ft
			for side in 2:
				var xi := _eleven(m.home if side == 0 else m.away)
				for g in int(q.hg if side == 0 else q.ag):
					var t := goal_time(r, g >= int(m.ft[side]) if m.has("ft") else false)
					var name := _pick_scorer(xi, r) if not xi.is_empty() else ""
					q.half[side] += int(t.x <= 45)
					if name != "":
						q.scorers.append([side, name])
						q.goals.append([side, name, t.x, t.y, false])
			kept["%s|%s" % [m.home, m.away]] = q
	var out := []
	for m in all:
		var q: Dictionary = season.s.latest.matches.get("%s|%s" % [m.home, m.away], {})
		if not q.is_empty():
			var goals: Array = q.goals.filter(func(g): return int(g[2]) <= 45)
			goals.sort_custom(func(a, b): return int(a[2]) * 100 + int(a[3]) < int(b[2]) * 100 + int(b[3]))
			out.append({"kind": m.kind, "comp": String(m.ref[0]) if m.kind == "playoff" else competition_of(m), "home": m.home, "away": m.away,
				"hg": int(q.half[0]), "ag": int(q.half[1]), "goals": goals})
	return out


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
	for key in ["scorers", "injuries", "goals", "cards", "ratings", "energy"]:
		if m.has(key) and swapped:
			m[key] = m[key].map(func(e): var f: Array = e.duplicate(); f[0] = 1 - int(f[0]); return f)
	if m.has("motm") and swapped and not m.motm.is_empty():
		m.motm = [1 - int(m.motm[0]), String(m.motm[1])]
	c.record_player(m, hg, ag, et, p)
	c.advance()
	c.save(slot)


## The player's match today with a quick result (the hub's QUICK), then the rest of the day.
func quick_player(m: Dictionary) -> void:
	C26Youth.call_up(self)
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
		var offered: int = offers.size() + replies.size() + thoughts.size() + jobs.get("offers", []).size()
		advance()
		n += 1
		if String(jobs.get("sack", "")) != "":
			break
		if offers.size() + replies.size() + thoughts.size() + jobs.get("offers", []).size() > offered:
			break   # an offer for one of his players: he answers it on the hub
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
	C26Contracts.answers(self, true)
	var finals := []
	for di in s.divisions.size():
		var d: Dictionary = s.divisions[di]
		var order: Array = season.table(di).map(func(r): return r.team)
		var po_winner: String = s.playoffs.get(d.name, {}).get("winner", "")
		var up: Array = d.up.map(func(p): return order[int(p) - 1])
		if po_winner != "":
			up.append(po_winner)
		var down: Array = d.down.map(func(p): return order[int(p) - 1])
		if String(d.name) in C26Pyramid.SIDES:
			down.erase(club)   # nowhere below to play: let off
		C26Seconds.settle(self, di, order, up, down, finals)
		finals.append({"order": order, "up": up, "down": down})
		entry.divisions.append({"name": d.name, "order": order, "champions": order[0], "promoted": up,
			"playoff_winner": po_winner, "relegated": down,
			"points": season.table(di).map(func(r): return r.pts)})
	for id in s.cups:
		entry.cups[id] = _cup_winner(s.cups[id])
	C26Stadium.new_season(self)
	C26Money.pay(self, C26Money.WEEKS)   # the wages to the summer's end
	if club != "" and C26Money.on():
		entry.wages = {"paid": int(wages.get("paid", 0)), "sponsors": int(wages.get("sponsors", 0))}
	# Prize money for every club: the league place, then the cups (C26Market.cup_prize).
	var cup_money := C26Market.cup_prize(s.cups, C26Money.cup_share(self))
	var in_europe := C26Europe.prizes(s.cups)
	for di in finals.size():
		for pos in finals[di].order.size():
			var id: String = finals[di].order[pos]
			var abroad_cups := int(in_europe.get(id, 0))
			C26Market.add_budget(self, id, C26Money.place_prize(self, s.divisions[di], pos + 1), "prize")
			C26Market.add_budget(self, id, int(cup_money.get(id, 0)) - abroad_cups, "cups")
			C26Market.add_budget(self, id, abroad_cups, "europe")
	if club != "":
		entry.club = _club_record(finals)
		entry.club_id = club
		C26Jobs.season_end(self, entry)
		C26Board.season_end(self, String(entry.club.get("outcome", "")))
		for di in finals.size():
			var pos: int = finals[di].order.find(club)
			if pos >= 0:
				entry.club.prize = C26Money.place_prize(self, s.divisions[di], pos + 1)
		entry.club.cup_prize = int(cup_money.get(club, 0))
	# The top scorer of each competition.
	entry.scorers = {}
	for comp in s.get("scorers", {}):
		var top := top_scorers(comp, 1)
		if not top.is_empty():
			entry.scorers[comp] = top[0]
	C26Stats.season_end(self, entry)   # v2: awards, players' seasons, records (13 Dec)
	var golden := C26Ballon.season_end(self)
	history.append(entry)
	C26Youth.season_end(self)
	C26Moves.end_loans(self, true)   # every loan ends with the season
	unhappy = {}
	injuries = {}   # the summer heals everyone
	C26Ages.summer(self)
	C26Contracts.summer(self)
	C26Contracts.youth_keeper(self)
	C26Boards.summer(self, finals)
	C26Money.summer(self)
	if club != "":
		entry.club.owners = -int(C26Books.sums(self, club).k.get("owner_out", 0))
	C26Books.close(self, finals)
	C26Abroad.summer(self)
	wages = {"weeks": 0}
	_bills = {}
	# Moves between neighbouring divisions; the bottom division's relegated join the feeder
	# pool, and that many placeholders come up.
	var new_divs := []
	var feeder: Array = s.feeder.duplicate()
	if C26Pyramid.has(self):
		new_divs = C26Pyramid.moves(self, finals, entry.errors)
	elif C26Lower.has(self):
		new_divs = C26Lower.moves(self, finals, entry.errors)
	for di in finals.size() if new_divs.is_empty() else 0:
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
	var up_now: Array = new_divs[0].teams   # cup winners in the new top division only: the league cup's rounds count on it
	var won := func(id: String) -> String: return entry.cups.get(id, "") if entry.cups.get(id, "") in up_now else ""
	var european := C26Europe.qualifiers(self, top, won.call(String(rules.get("shield_cup", "FA"))), won.call("EFL" if rules.cups.has("EFL") else "LC"))
	var standing := C26Europe.standing(season)
	var champions: String = top[0]
	var fa: String = entry.cups.get(String(rules.get("shield_cup", "FA")), "")
	if bool(clubs.get(fa, {}).get("minnow", false)):
		fa = ""   # a small club that won it has gone (C26NonLeague)
	var shield := [champions, fa if fa != "" and fa != champions else top[1]]
	year += 1
	summer.season = "%d/%02d" % [year, (year + 1) % 100]
	rusty.when = "%s:0" % summer.season
	_world_rules()
	season = C26Season.create(year, _pack, rules, new_divs, feeder, european, shield, rng, C26NonLeague.draw(self, feeder, new_divs))
	season.on_result = _on_result
	season.on_tie = _on_tie
	C26Ages.fill_squads(self)   # the cup's new non-league clubs
	if C26Pyramid.has(self):
		C26Money.sign_sponsors(self)
	C26Money.new_season(self)
	C26Europe.add(self, standing)   # this season's European places from last season's table
	C26Europe.add_leagues(self)
	if club != "":
		C26Board.allowance(self)
		C26Jobs.look(self)
	C26Tips.note(self)
	C26Ballon.summer(self, golden, C26Summers.play(self), String(entry.season))
	return entry



## Another country's career begun before 18 Dec gets the dates and cups C26World gives now, from its
## next season.
func _world_rules() -> void:
	if not pack_id.begins_with(C26World.PREFIX) or int(rules.calendar.league_matchdays) == C26Calendar.FULL:
		return
	var now := C26World.pack_for(country())
	if now.is_empty():
		return
	rules.calendar = now.rules.calendar
	rules.cups = now.rules.cups
	_pack.cup_rounds = now.cup_rounds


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

func _on_tie(cup_id: String, ri: int, t: Dictionary) -> void:
	C26Pyramid.tie_over(self, cup_id, ri, t)


func _on_result(m: Dictionary, hg: int, ag: int) -> Dictionary:
	if club != "" and String(m.get("home", "")) == club:
		C26Stadium.home_match(self)
	else:
		C26Boards.home_match(self, String(m.get("home", "")))
	C26Jobs.result(self, m, hg, ag)
	for id in [m.home, m.away]:
		C26Boards.played(self, String(id))
	var r := RandomNumberGenerator.new()
	r.seed = hash([str(rng.seed), String(season.s.label), String(m.kind), m.ref, hg, ag])
	var comp := competition_of(m)
	var events := []          # [side, name, minute, added, own goal]
	var cards := []           # [side, name, minute, red]
	var elevens := [[], []]
	var referee := C26Referees.of(self, m)
	# Straight red cards that go with the score (MatchDetails.red_minute), from a stream of their own.
	var rr := RandomNumberGenerator.new()
	rr.seed = hash([r.seed, "reds"])
	var ninety: Array = m.get("ft", [hg, ag])
	var red_chance: float = MatchDetails.RED_CHANCE * C26Referees.strictness(referee).y
	var reds := [0, 0] if m.has("cards") else [MatchDetails.red_minute(int(ninety[0]), int(ninety[1]), rr, red_chance),
		MatchDetails.red_minute(int(ninety[1]), int(ninety[0]), rr, red_chance)]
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
					var red: int = reds[1 - side] if reds[1 - side] > 0 else reds[side]
					var t: Vector2i = MatchDetails.goal_time(r, g >= int(ft[side]), red, reds[1 - side] <= 0)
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
		# Suspensions: the ones served in this match count down, then this match's cards.
		var banned: Dictionary = suspensions.get(id, {})
		for name in banned.keys():
			banned[name] = int(banned[name]) - 1
			if int(banned[name]) <= 0:
				banned.erase(name)
		var side_cards: Array = m.cards.filter(func(e): return int(e[0]) == side) if m.has("cards") else _made_up_cards(side, xi, r, C26Referees.strictness(referee), reds[side])
		cards.append_array(side_cards)
		for name in sent_off_bans(side_cards):
			banned[name] = maxi(int(banned.get(name, 0)), int(sent_off_bans(side_cards)[name]))
		if banned.is_empty():
			suspensions.erase(id)
		else:
			suspensions[id] = banned
	if m.has("goals"):
		events = m.goals.duplicate(true)
	events.sort_custom(func(a, b): return int(a[2]) < int(b[2]) or (int(a[2]) == int(b[2]) and int(a[3]) < int(b[3])))
	var motm: Array = m.get("motm", [])
	cards.sort_custom(func(a, b): return int(a[2]) < int(b[2]))
	motm = C26Stats.record(self, m, elevens, events, cards, motm, hg, ag)   # v2: match ratings (13 Dec); the best rated is man of the match (21 Dec)
	C26Fitness.after(self, m, elevens)
	C26Referees.record(self, referee, cards, C26Referees.country_of(self, m))
	return {"goals": events, "motm": motm, "cards": cards, "crowd": int(m.get("crowd", 0)) if int(m.get("crowd", 0)) > 0 else C26Stadium.crowd(self, String(m.home), String(m.away))}


## The bans from one side's cards in a match ([side, name, minute, red], in order): name ->
## matches. A red after a yellow for the same player in the match is the second yellow.
static func sent_off_bans(cards: Array) -> Dictionary:
	var booked := {}
	var out := {}
	for e in cards:
		var name := String(e[1])
		if bool(e[3]):
			out[name] = SECOND_YELLOW_BAN if booked.has(name) else STRAIGHT_RED_BAN
		else:
			booked[name] = true
	return out


## A made-up result's cards for one side (its eleven xi): MatchDetails' yellows and straight reds,
## and now and then a second yellow for a booked player.
func _made_up_cards(side: int, xi: Array, r: RandomNumberGenerator, strict := Vector2.ONE, red := 0) -> Array:
	var outfield := xi.filter(func(p): return int(p.position) != 0)
	if outfield.is_empty():
		return []
	var out := []
	var booked := {}
	for k in MatchDetails._poisson(MatchDetails.YELLOW_MEAN * strict.x, r):
		var p: Dictionary = outfield[r.randi() % outfield.size()]
		var minute := r.randi_range(10, 90)
		if booked.has(p.name):
			if r.randf() < SECOND_YELLOW_CHANCE and not bool(booked[p.name]):
				var at := maxi(minute, 46)
				out.append([side, String(p.name), at, false])
				out.append([side, String(p.name), at, true])
				booked[p.name] = true
			continue
		booked[p.name] = false
		out.append([side, String(p.name), minute, false])
	if red > 0:
		var fresh := outfield.filter(func(p): return not booked.has(p.name))
		if not fresh.is_empty():
			out.append([side, String(fresh[r.randi() % fresh.size()].name), red, true])
	out.sort_custom(func(a, b): return int(a[2]) < int(b[2]))
	return out


# ---- v2: pitches by the time of year (owner, 7 Dec: "are the pitches wet and muddy in the winter
# for european teams as they should be") ----
## A career match's pitch from the month and the country (Options "Career pitches by season",
## match/career_pitches; off: the Options pitch as before). The season runs August to May over
## its days, so the month is how far through it the day is. The chances are v2's (unverified):
##  - in between (England, France, the Low Countries ...): dry now and then in August, September
##    and May; wet and muddy more often from October, most of all November to February, snow
##    seldom in December and January;
##  - cold (the east and north, the Alps, Germany): as that, with snow likely in midwinter;
##  - warm (the Mediterranean): dry at the ends of the season, wet some winter days, little mud.
## The same fixture always gets the same pitch (seeded by the career, season and teams).
const COLD := ["Russia", "Ukraine", "Belarus", "Kazakhstan", "Finland", "Norway", "Sweden", "Iceland", "Estonia",
	"Latvia", "Lithuania", "Poland", "Czechia", "Slovakia", "Austria", "Switzerland", "Germany", "Romania",
	"Moldova", "Bulgaria", "Hungary", "Serbia", "Bosnia and Herzegovina", "Faroe Islands", "Liechtenstein"]
const WARM := ["Spain", "Portugal", "Italy", "Greece", "Cyprus", "Malta", "Turkey", "Israel", "Gibraltar",
	"Albania", "Montenegro", "North Macedonia", "Andorra", "San Marino"]
## climate -> season part -> [[surface, weight], ...]
const PITCH_CHANCES := {
	"mild": {"ends": [["norm", 70], ["dry", 20], ["wet", 10]], "autumn": [["norm", 50], ["wet", 35], ["muddy", 15]],
		"winter": [["norm", 25], ["wet", 35], ["muddy", 35], ["snow", 5]]},
	"cold": {"ends": [["norm", 75], ["dry", 10], ["wet", 15]], "autumn": [["norm", 40], ["wet", 30], ["muddy", 20], ["snow", 10]],
		"winter": [["norm", 15], ["wet", 20], ["muddy", 30], ["snow", 35]]},
	"warm": {"ends": [["norm", 50], ["dry", 45], ["wet", 5]], "autumn": [["norm", 70], ["wet", 20], ["dry", 10]],
		"winter": [["norm", 55], ["wet", 30], ["muddy", 15]]}}


## The country of the career (England for the 2026/27 pack).
func country() -> String:
	if pack_id.begins_with(C26World.PREFIX):
		for ctry in C26World.countries():
			if C26World.pack_id_for(String(ctry.name)) == pack_id:
				return String(ctry.name)
	return "England"


## The month (8 August ... 12, 1 ... 5 May) of a season day.
func month_of(day: int) -> int:
	var m := int(C26Calendar.of(season.s, day).month)   # by the date (18 Dec)
	return 5 if m in [6, 7] else m


static func season_part(month: int) -> String:
	if month in [11, 12, 1, 2]:
		return "winter"
	if month in [10, 3, 4]:
		return "autumn"
	return "ends"


func pitch_for(m: Dictionary, day: int) -> String:
	var ctry := country()
	var climate := "cold" if ctry in COLD else ("warm" if ctry in WARM else "mild")
	var table: Array = PITCH_CHANCES[climate][season_part(month_of(day))]
	var r := RandomNumberGenerator.new()
	r.seed = hash([str(rng.seed), String(season.s.get("label", "")), String(m.get("home", "")), String(m.get("away", "")), day])
	var total := 0
	for e in table:
		total += int(e[1])
	var roll := r.randi_range(0, total - 1)
	for e in table:
		roll -= int(e[1])
		if roll < 0:
			return String(e[0])
	return "norm"


## v2 (owner, 7 Dec: "Chance of it being windy in winter"): whether a career match is windy, by
## the part of the season (WIND_CHANCE, v2's figures, unverified); the same fixture always the
## same. Its strength and direction come from the original's roll (AmigaMatchScreen.roll_wind).
const WIND_CHANCE := {"winter": 0.45, "autumn": 0.3, "ends": 0.15}

func windy_for(m: Dictionary, day: int) -> bool:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["wind", str(rng.seed), String(season.s.get("label", "")), String(m.get("home", "")), String(m.get("away", "")), day])
	return r.randf() < float(WIND_CHANCE[season_part(month_of(day))])


## Matches a player still misses through suspension (0: none).
func suspended_for(id: String, name: String) -> int:
	return int(suspensions.get(id, {}).get(name, 0))


## Everyone a club is without today: injured, suspended or at the African Finals (1), name -> matches.
func unavailable(id: String) -> Dictionary:
	var out: Dictionary = injuries.get(id, {}).duplicate()
	for name in suspensions.get(id, {}):
		out[name] = maxi(int(out.get(name, 0)), int(suspensions[id][name]))
	for name in C26Winter.away(self, id):
		out[name] = maxi(int(out.get(name, 0)), 1)
	return out


## Why he can't play today, for the lists: "SUSPENDED 1", "INJURED 3", "AFRICAN FINALS"; "" if he can.
func why_out(id: String, name: String) -> String:
	if suspended_for(id, name) > 0:
		return "SUSPENDED %d" % suspended_for(id, name)
	if injured_for(id, name) > 0:
		return "INJURED %d" % injured_for(id, name)
	return "AFRICAN FINALS" if C26Winter.away(self, id).has(name) else ""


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


## The competition a match counts for in the scorers' tables: its division's name or its cup's
## ("" for the play-offs and the English Super Cup).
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
	return C26Boards.lift_strengths(self, _fit_strength())


func _fit_strength() -> Dictionary:
	var called := C26Winter.clubs(self)
	if injuries.is_empty() and suspensions.is_empty() and called.is_empty():
		return strength
	var out := strength.duplicate()
	for id in injuries.keys() + suspensions.keys() + called:
		var full := C26Market.squad(self, id)
		if full.is_empty() or not out.has(id):
			continue
		if not curve.is_empty():
			var less := C26Moves.eleven_average(full) - C26Moves.eleven_average(C26Market.match_squad(self, id))
			out[id] = float(out[id]) * exp(-float(curve[1]) * maxf(less, 0.0))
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


## Own goals weren't counted for the players before 1.3.20: this season's from its results, once.
func _count_own_goals() -> void:
	if season == null or season.s.is_empty():
		return
	var table: Dictionary = season.s.get("pstats", {})
	if table.is_empty() or table.values().any(func(e): return e.has("o")):
		return
	for key in table:
		table[key].o = 0
	var matches := []
	for d in season.s.get("divisions", []):
		for rd in d.rounds:
			matches.append_array(rd.matches)
	for id in season.s.get("cups", {}):
		for rd in season.s.cups[id].get("rounds", []):
			for t in rd.get("ties", []):
				matches.append_array(t.get("legs", []))
	for m in matches:
		for g in m.get("goals", []):
			if g is Array and g.size() > 4 and bool(g[4]):
				var id := String(m.away if int(g[0]) == 0 else m.home)
				for key in table:
					if String(key).get_slice("|", 0) == id and String(key).get_slice("|", 1).to_upper() == String(g[1]).to_upper():
						table[key].o = int(table[key].get("o", 0)) + 1


# ---- saving ----

func to_dict() -> Dictionary:
	return {"version": VERSION, "names": NAMES, "pack_id": pack_id, "club": club, "year": year, "levels": levels, "rules": rules, "clubs": clubs,
		"strength": strength, "history": history, "season": season.s, "rng_seed": str(rng.seed), "rng_state": str(rng.state), "pack": _pack,
		"budget": budget, "seated": seated, "stadium": stadium, "board": board, "tips": tips, "squads": squads, "transfers": transfers, "talks": talks, "loans": loans, "wishlist": wishlist, "unhappy": unhappy, "player_history": player_history, "records": records, "ballon": ballon,
		"strength_base": strength_base, "strength_power": strength_power, "scale": scale, "curve": curve, "jobs": jobs, "tournaments": tournaments, "winter": winter, "nations": nations, "budgets": budgets, "injuries": injuries, "suspensions": suspensions, "tired": tired, "referees": referees, "market_done": market_done,
		"offers": offers, "refused": refused, "listed": listed, "kept": kept, "youth": youth, "bids": bids, "replies": replies, "asks": asks, "answers": answers, "thoughts": thoughts, "wages": wages, "sponsors": sponsors, "books": books, "boards": boards, "summer": summer, "rusty": rusty, "training": training, "abroad": abroad, "free": free}


static func from_dict(d: Dictionary) -> C26Career:
	C26Abroad.fresh()
	var c := C26Career.new()
	c.pack_id = d.get("pack_id", "")
	c.club = d.get("club", "")
	c.year = int(d.get("year", 2026))
	c.levels = MatchLevels.read(d.get("levels"))
	c.rules = d.get("rules", {})
	c.clubs = d.get("clubs", {})
	c.strength = d.get("strength", {})
	c.history = d.get("history", [])
	c.season = C26Season.from_dict(d.get("season", {}))
	c.season.on_result = c._on_result
	c.season.on_tie = c._on_tie
	c.free = d.get("free", [])
	c.budgets = d.get("budgets", {})
	c.stadium = d.get("stadium", {})
	c.board = d.get("board", {})
	c.tips = d.get("tips", {})
	c.injuries = d.get("injuries", {})
	c.suspensions = d.get("suspensions", {})
	c.tired = d.get("tired", {})
	c.referees = d.get("referees", {})
	c.market_done = String(d.get("market_done", ""))
	c.offers = d.get("offers", [])
	c.refused = d.get("refused", {})
	c.listed = d.get("listed", {})
	c.kept = d.get("kept", [])
	c.youth = d.get("youth", [])
	c.bids = d.get("bids", [])
	c.replies = d.get("replies", [])
	c.asks = d.get("asks", [])
	c.answers = d.get("answers", {})
	c.thoughts = d.get("thoughts", [])
	c.rng.seed = String(d.get("rng_seed", "0")).to_int()
	c.rng.state = String(d.get("rng_state", "0")).to_int()
	c._pack = d.get("pack", {})
	c.squads = d.get("squads", {})
	c.transfers = d.get("transfers", [])
	c.talks = d.get("talks", {})
	c.loans = d.get("loans", [])
	c.wishlist = d.get("wishlist", [])
	c.unhappy = d.get("unhappy", {})
	c.player_history = d.get("player_history", {})
	c.records = d.get("records", {})
	c.ballon = d.get("ballon", [])
	c.strength_base = d.get("strength_base", {})
	c.scale = d.get("scale", [])
	c.curve = d.get("curve", [])
	c.jobs = d.get("jobs", {})
	c.winter = d.get("winter", {})
	c.nations = d.get("nations", {})
	c.tournaments = d.get("tournaments", [])
	c.strength_power = float(d.get("strength_power", SQUAD_POWER))
	# Careers saved before the market (2 Dec) start with the starting budget.
	c.budget = int(d.get("budget", C26Market.starting_budget(c) if c.club != "" else 0))
	# Careers saved before 18 Dec: your eleven into the places that suit them, once (C26Market.seat).
	c.seated = bool(d.get("seated", false))
	if not c.seated and c.club != "" and not C26Market.squad(c, c.club).is_empty() and Settings.get_value("match", "best_eleven"):
		C26Market.seat(C26Market._own(c, c.club))
		c.seated = true
	c._count_own_goals()
	c.wages = d.get("wages", {"weeks": 0})
	c.sponsors = d.get("sponsors", {})
	c.books = d.get("books", {"since": [String(c.season.s.get("label", "")), int(c.wages.get("weeks", 0))]} if c.season else {})
	c.boards = d.get("boards", {})
	c.summer = d.get("summer", {})
	c.rusty = d.get("rusty", {})
	c.training = d.get("training", {})
	c.abroad = d.get("abroad", {"since": c.year, "net": 0})
	# Careers saved before 19 Dec: the other clubs' best elevens, squads and ages for those without, and wages
	# from today on (C26Ages, C26Money).
	if c.season and not d.has("wages") and not c.season.s.get("divisions", []).is_empty():
		for id in C26Ages._clubs(c):
			if id != c.club:
				c.squads[id] = C26Market.best_eleven(C26Market._own(c, id), {})
			else:
				C26Market._own(c, id)
			C26Market.rebase(c, id)
		c._fill_in()
		c.wages = {"weeks": C26Money.week(c)}
	# Careers saved before the leagues abroad (13 Dec) get them now, caught up to today.
	if c.season and c.club != "" and not c.season.s.has("abroad") and not c.strength_base.is_empty():
		C26Europe.add_leagues(c)
		for day in range(1, int(c.season.s.day)):
			c.season.play_abroad(day)
	return c


func save(slot := "slot1") -> bool:
	if year <= C26Market.SEASON_YEAR:
		PlayerFixes.career(squads)   # marked as put right, as loading it does
	var path := DIR.path_join(slot + ".json")
	var all := to_dict()
	var now := all.hash()
	if self == _open and path == _open_path and now == _open_hash and _stamp(path) == _open_stamp:
		return true   # nothing new since it was read or written
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(all, "", false))   # in the order things are in: sorted, a day's play-offs were played in another order once opened again (30 Dec)
	f.close()
	if self == _open and path == _open_path:
		_open_hash = now
		_open_stamp = _stamp(path)
	elif path == _open_path:
		_open = null   # another copy was saved over it (a match's result): read afresh
	return true


## The saved career for the menus, kept in memory while its file is as it was (the owner, 20 Dec: "navigating around the career
## menu seems sluggish": every page read the whole save again, 75 ms on the PC). load_slot always reads it.
static var _open: C26Career = null
static var _open_path := ""
static var _open_hash := 0
static var _open_stamp := []
static func current(slot := "slot1") -> C26Career:
	var path := DIR.path_join(slot + ".json")
	if _open == null or path != _open_path or _stamp(path) != _open_stamp:
		_open = load_slot(slot)
		_open_path = path
		_open_stamp = _stamp(path)
		_open_hash = _open.to_dict().hash() if _open != null else 0
	return _open


static func _stamp(path: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	return [FileAccess.get_modified_time(path), f.get_length()] if f != null else []


const NAMES := 1   # which names its leagues and cups have


static func load_slot(slot := "slot1") -> C26Career:
	var p := DIR.path_join(slot + ".json")
	if not FileAccess.file_exists(p):
		return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	if d is Dictionary and int(d.get("names", 0)) < NAMES:   # from before the leagues and cups had names of their own (30 Dec)
		d = AlteredClubs.career(d)
	var c := from_dict(d) if d is Dictionary else null
	if c != null:
		C26Market.mend_keeper(c)
		if c.year <= C26Market.SEASON_YEAR:
			PlayerFixes.career(c.squads)   # later seasons have grown their own
		C26Referees.local_names(c)
	return c
