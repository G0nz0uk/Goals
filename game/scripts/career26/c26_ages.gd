class_name C26Ages
extends RefCounted
## v2 (owner, 19 Dec: "fix all those!", of what two test seasons found): players get older, better or
## worse each summer, retire, and young ones come through; and clubs with no squad (the National
## League's, which no imported file has) get one. Options "Players age and retire" (Settings
## teams/ageing). Every rule and figure here is v2's own.
##
##  - Each summer (summer(), from C26Career.next_season) everyone is a year older and his rating
##    changes by CHANGE for his age, keepers KEEPER_YEARS later. A rise is times his talent (fixed by
##    his name, 0.4 to 1.7), half that from 85 up, and all do a little better (PLAYED) if they played
##    half the matches. It also goes by the club he's at (LEVEL): quicker among better players, slow once he is
##    well above his own club's eleven, so a great one has to move up to go on improving. His skills, overall and value move with it.
##  - Not playing (owner, 19 Dec: "players don't play their over rating can go down and value too"): one who
##    started under RUST_SHARE of his side's matches may lose a point as January's window opens
##    (january()) and RUST points in the summer; keepers half as often and as much. Boys up to RUST_AGE
##    only improve at half the pace. Training halves these losses (C26Training), and says which skills a rise is in. Nobody falls this way to more than RUST_FLOOR under his club's eleven.
##  - Retiring: the chance in RETIRE for his age. Each one's place in the squad goes to a made-up
##    player of 17 to 19 in the same position from the club's youth team, so squads stay as big.
##  - "born" in a career's squads counts as if the season were always C26Market.SEASON_YEAR: a year
##    is taken off it each summer, and values and wages follow his age with nothing else to know.
##    Players whose birth year no file gave get a likely one (guess_born, marked "age_guess").
##  - Made-up names: a first name and a surname of two players from the same country in the career.

const KEEPER_YEARS := 4
const YOUNG := 23
const PLAYED := [0.8, 0.35]     # more for playing half the matches: to YOUNG, and older
const RUST_SHARE := 0.2
const RUST_MIN := 8             # matches his club must have played
const RUST_JANUARY := 0.5       # the chance of losing a point
const RUST := [0.4, 1.6]
const RUST_AGE := 20
const RUST_FLOOR := 12.0
## [up to this age, the least, the most]: rating points in a summer.
const CHANGE := [[18, 1.0, 4.0], [20, 1.0, 3.5], [22, 0.3, 2.5], [24, 0.0, 1.8], [26, -0.3, 1.0], [28, -0.6, 0.5],
	[30, -1.4, 0.2], [32, -2.2, -0.2], [34, -3.0, -0.8], [99, -3.6, -1.2]]
const RETIRE := {33: 0.06, 34: 0.15, 35: 0.3, 36: 0.45, 37: 0.6, 38: 0.8}   # 39 and over: 0.95; under 33 never
const MOST := 94
const TOP := 80                # past this at most TOP_STEP a summer
const TOP_STEP := 3
## Level with his club's eleven, less for each point above it, the least, the most; and more for each
## point of the eleven over 70 (better coaching). Tuned so ten summers leave the divisions as far apart.
const LEVEL := [1.27, 0.08, 0.2, 1.8, 0.025]
## A youth player's rating below his club's eleven.
const YOUTH_BELOW := [10, 18]
## How many players of each age to 31 the 2026/27 squads have (from the 2,106 whose birth year is known).
## No guess is older: a young man whose age isn't known shouldn't retire next summer.
const AGES := {18: 28, 19: 56, 20: 94, 21: 134, 22: 163, 23: 182, 24: 174, 25: 187, 26: 171, 27: 178, 28: 127, 29: 157,
	30: 102, 31: 101}
## A made-up squad: positions (keeper 0 ... forward 3) and how many; its eleven about this rating,
## EVEN either way by club: a few points under Fourth Division's, as C26Career's tiers have it.
const SQUAD := [2, 7, 7, 5]
const FEEDER_RATING := 58   # 60, 2 either way, to 1.3.7
const EVEN := 3
const ENGLISH := 8   # the imported squads' nationality number (C26Squads "nat")
## The Non-League Premier clubs' usual colours: [shirt, shorts or second colour, style (TeamFile: 0
## plain, 1 stripes, 2 hoops, 3 sleeves)], from memory, unverified.
const COLOURS := {"AFC Colde": ["fff", "04b", 0], "Alversham Town": ["d00", "04b", 0], "Estrancham": ["d00", "fff", 1],
	"Barton": ["04b", "fff", 0], "Borenes Poor": ["fff", "000", 0], "Caston United": ["f90", "000", 1], "Marlinge United": ["04b", "fff", 0],
	"Eastrough": ["04b", "fff", 0], "FC Hamilan Town": ["04b", "fff", 0], "Monest Green Rovers": ["0a3", "000", 1], "Marenhead": ["fff", "000", 0],
	"Harronese Town": ["fe0", "000", 0], "Hartlecion United": ["04b", "fff", 1], "Borncherth": ["d00", "fff", 1], "Kiddermington Marrians": ["d00", "fff", 0],
	"Scarthorne United": ["813", "7bf", 0], "Bolimill Mourg": ["fe0", "04b", 0], "Bouthord United": ["04b", "fff", 0], "Salton United": ["f90", "000", 0],
	"Casporth": ["d00", "fff", 0], "Maalmstone": ["04b", "fff", 0], "Coling": ["d00", "fff", 0], "Porthorg": ["d00", "fff", 0], "Yeonik Town": ["0a3", "fff", 2]}


static func on() -> bool:
	return bool(Settings.get_value("teams", "ageing"))


static func _rng(c: C26Career, what: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([what, str(c.rng.seed), c.year])   # its own numbers: the career's draws don't change
	return r


# ---- one player ----

## His age this season, 0 if not known.
static func age(p: Dictionary) -> int:
	return C26Market.SEASON_YEAR - int(p.born) if int(p.get("born", 0)) > 0 else 0


static func guess_born(p: Dictionary) -> void:
	if int(p.get("born", 0)) > 0:
		return
	p.born = PlayerAges.born(String(p.name), int(p.get("nat", -1)))
	if int(p.born) > 0:
		return
	var total := 0
	for a in AGES:
		total += int(AGES[a])
	var x := (hash("age:" + String(p.name)) & 0x7fffffff) % total
	for a in AGES:
		x -= int(AGES[a])
		if x < 0:
			p.born = C26Market.SEASON_YEAR - int(a)
			p.age_guess = true
			return


## Changes his rating by d points: the skills by as much as that takes, the file's overall, and the
## price index or a value set by hand or by the reference in step with what he's now worth.
static func shift(p: Dictionary, d: int, older := false) -> void:
	var pos := clampi(int(p.position), 0, 3)
	var was := PlayerRating.of_dict(p)
	var fixed := int(p.get("value_set", 0)) if int(p.get("value_set", 0)) > 0 else ClubStrength.player_value(String(p.name))
	var worth := _worth(p)
	if d != 0:
		var weights: Array = PlayerRating.WEIGHTS[pos]
		var sum := 0.0
		for k in 8:
			sum += float(weights[k])
		var step := roundi(d / sum)
		var skills: Array = (p.skills as Array).duplicate()
		for k in 8:
			if float(weights[k]) > 0.0:
				skills[k] = clampi(int(skills[k]) + step, 20, 200)
		p.skills = skills
		p.overall = clampi(was + d, 1, 99)
	if older and int(p.get("born", 0)) > 0:
		p.born = int(p.born) - 1
	var ratio := _worth(p) / maxf(worth, 1.0)
	if fixed > 0:
		p.value_set = C26Market._rounded(fixed * ratio)
	if int(p.get("price", -1)) >= 0:
		p.price = clampi(roundi(float(p.price) + log(maxf(ratio, 0.01)) / log(1.2)), 0, 49)


static func _worth(p: Dictionary) -> float:
	var v := float(C26Market.value_of_rating(PlayerRating.of_dict(p), int(p.position)))
	return v * (C26Market.age_factor(age(p)) if age(p) > 0 else 1.0)


static func talent(name: String) -> float:
	return 0.4 + 1.3 * ((hash("talent:" + name) & 0x7fffffff) % 1000) / 999.0


## His rating's change in the summer he turns `years`.
static func change(p: Dictionary, years: int, played_half: bool, eleven: float, r: RandomNumberGenerator, idle := false) -> int:
	var a := years - (KEEPER_YEARS if int(p.position) == 0 else 0)
	var d := 0.0
	for row in CHANGE:
		if a <= int(row[0]):
			d = r.randf_range(float(row[1]), float(row[2]))
			break
	var rating := PlayerRating.of_dict(p)
	if played_half:
		d += PLAYED[0] if years <= YOUNG else PLAYED[1]
	if d > 0.0:
		d *= talent(String(p.name)) * (0.5 if rating >= 85 else 1.0) \
			* clampf(LEVEL[0] + LEVEL[4] * (eleven - 70.0) - LEVEL[1] * (rating - eleven), LEVEL[2], LEVEL[3])
	if idle and years <= RUST_AGE:
		d *= 0.5
	elif idle:
		d -= r.randf_range(RUST[0], RUST[1]) * (0.5 if int(p.position) == 0 else 1.0) * C26Training.softer()
	# Already near the top, he climbs slowly (owner, 19 Dec: O'Reilly had gone from 83 to 89 in a summer).
	return mini(roundi(d), mini(maxi(MOST - rating, 0), maxi(TOP - rating, 0) + TOP_STEP))


static func retires(p: Dictionary, r: RandomNumberGenerator) -> bool:
	var a := age(p) - (KEEPER_YEARS if int(p.position) == 0 else 0)
	var x := r.randf()   # always drawn, so one club's players don't change another's
	return a >= 33 and x < float(RETIRE.get(a, 0.95))


# ---- not playing ----

## Every player's starts this season, for whichever clubs: {name: starts}.
static func _starts(c: C26Career) -> Dictionary:
	var out := {}
	var stats: Dictionary = c.season.s.get("pstats", {})
	for key in stats:
		var who := String(key).get_slice("|", 1)
		out[who] = int(out.get(who, 0)) + int(stats[key].get("a", 0))
	return out


static func _most(players: Array, starts: Dictionary) -> int:
	var most := 0
	for p in players:
		most = maxi(most, int(starts.get(String(p.name), 0)))
	return most


static func rusty(p: Dictionary, starts: Dictionary, most: int, eleven: float) -> bool:
	return most >= RUST_MIN and int(starts.get(String(p.name), 0)) < most * RUST_SHARE and PlayerRating.of_dict(p) > eleven - RUST_FLOOR


## January's window opens (C26Career._market_day): some of those who haven't been playing lose a point.
static func january(c: C26Career) -> void:
	if not on():
		return
	var r := _rng(c, "january")
	var starts := _starts(c)
	c.rusty = {"when": "%s:1" % c.season.s.label, "players": []}
	for id in _clubs(c):
		var players: Array = C26Market._own(c, id).players
		var most := _most(players, starts)
		var eleven := C26Moves.eleven_average(C26Market.squad(c, id))
		var any := false
		for p in players:
			var x := r.randf()
			if age(p) <= RUST_AGE or not rusty(p, starts, most, eleven) or x >= RUST_JANUARY * (0.5 if int(p.position) == 0 else 1.0) * C26Training.softer():
				continue
			var was := PlayerRating.of_dict(p)
			shift(p, -1)
			any = true
			if id == c.club:
				c.rusty.players.append([String(p.name), was, PlayerRating.of_dict(p)])
		if any:
			C26Market._restrength(c, id)


# ---- the summer ----

## Every club of the career's a year on (C26Career.next_season, when the loans are back and before the new
## season is made). c.summer: what it did at your club: {season: the one to come, retired: [[name,
## age]], youth: [[name, age, rating]]}.
static func summer(c: C26Career) -> void:
	c.summer = {"season": "", "retired": [], "youth": [], "better": []}
	if not on():
		return
	var r := _rng(c, "summer")
	var training := _rng(c, "training summer")   # which skills: its own numbers, as the option only adds to the rules here
	var starts := _starts(c)
	c.rusty = {"when": "", "players": []}
	var names := _names(c)
	var pool := _name_pool(c)
	for id in _clubs(c):
		var sq := C26Market._own(c, id)
		var players: Array = sq.players
		var most := _most(players, starts)
		var gone := []
		var level := C26Moves.eleven_average(sq)
		for p in players:
			guess_born(p)
			var apps := int(starts.get(String(p.name), 0))
			var idle := rusty(p, starts, most, level)
			var was := PlayerRating.of_dict(p)
			var d := C26Training.less_gained(p, change(p, age(p) + 1, most > 0 and apps * 2 >= most, level, r, idle))
			var at := []
			if C26Training.on():
				at = C26Training.improve(p, d, true, training)
			else:
				shift(p, d, true)
			if retires(p, r):
				gone.append(p)
			elif idle and id == c.club and PlayerRating.of_dict(p) < was:
				c.rusty.players.append([String(p.name), was, PlayerRating.of_dict(p)])
			elif id == c.club and PlayerRating.of_dict(p) > was:
				c.summer.better.append([String(p.name), was, PlayerRating.of_dict(p), at])
		for p in gone:
			players.erase(p)
			C26Market._fill_gap(sq, p)
			var eleven := C26Moves.eleven_average(sq)
			var young := _made_up(p, int(eleven) - r.randi_range(int(YOUTH_BELOW[0]), int(YOUTH_BELOW[1])), r.randi_range(17, 19), names, pool, r)
			young.shirt = C26Market._free_shirt(sq)
			if C26Contracts.has(c):
				young.until = c.year + r.randi_range(2, 4)
			players.append(young)
			c.wishlist.erase(String(p.name))
			(c.suspensions.get(id, {}) as Dictionary).erase(String(p.name))
			if id == c.club:
				c.summer.retired.append([String(p.name), age(p)])
				c.summer.youth.append([String(young.name), age(young), PlayerRating.of_dict(young)])
		C26Market._restrength(c, id)
	c.summer.better.sort_custom(func(a, b): return a[2] - a[1] > b[2] - b[1] or (a[2] - a[1] == b[2] - b[1] and a[2] > b[2]))   # the biggest first


## A club abroad's summer (C26Abroad), in a copy: its eleven are taken to have played, its own names make
## the youth players'. The same for a club, a career and a year whenever it's worked out.
static func summer_abroad(c: C26Career, id: String, was: Dictionary, year: int) -> Dictionary:
	var sq := was.duplicate(true)
	var r := RandomNumberGenerator.new()
	r.seed = hash(["abroad", str(c.rng.seed), id, year])
	var level := C26Moves.eleven_average(sq)
	var gone := []
	for p in sq.players:
		guess_born(p)
		shift(p, change(p, age(p) + 1, int(p.shirt) <= 11, level, r), true)
		if retires(p, r):
			gone.append(p)
	if not gone.is_empty():
		var pool := {}
		_add_names(pool, sq.players)
		var names := {}
		for p in sq.players:
			names[String(p.name)] = true
		for p in gone:
			sq.players.erase(p)
			C26Market._fill_gap(sq, p)
			var young := _made_up(p, int(level) - r.randi_range(int(YOUTH_BELOW[0]), int(YOUTH_BELOW[1])), r.randi_range(17, 19), names, pool, r)
			young.shirt = C26Market._free_shirt(sq)
			sq.players.append(young)
	return _keep_level(C26Market.best_eleven(sq, {}), C26Europe.first_eleven(id), r.randf_range(-1.5, 2.0))


## Clubs abroad keep near the level the world file has them at, at most `most` over it (a good year or a bad one) and STRAY under (30 Dec): they hardly buy or sell, so nothing else held
## them, and in ten seasons there were 200 players of 88 or more abroad (24 at the start), in twenty 2,000. Too good: everyone near the
## eleven's level loses a point at a time; too poor: the eleven gain one.
const STRAY := 3.0
static func _keep_level(sq: Dictionary, usual: float, most: float) -> Dictionary:
	if usual <= 0.0:
		return sq
	var moved := false
	for k in 6:
		var off := C26Moves.eleven_average(sq) - usual
		if off <= most and off >= -STRAY:
			break
		moved = true
		for p in sq.players:
			if (off > 0.0 and PlayerRating.of_dict(p) > usual - 6.0) or (off < 0.0 and int(p.shirt) <= 11 and PlayerRating.of_dict(p) < MOST):
				shift(p, -1 if off > 0.0 else 1)
	return C26Market.best_eleven(sq, {}) if moved else sq


## The career's clubs that have a squad, not the clubs from abroad or the cup's (C26NonLeague), in the same order every time.
static func _clubs(c: C26Career) -> Array:
	var out := []
	for id in c.clubs:
		if not bool(c.clubs[id].get("foreign", false)) and not bool(c.clubs[id].get("minnow", false)) and not C26Market.squad(c, id).get("players", []).is_empty():
			out.append(id)
	out.sort()
	return out


# ---- made-up players ----

static func _names(c: C26Career) -> Dictionary:
	var out := {}
	for id in _clubs(c):
		for p in C26Market.squad(c, id).players:
			out[String(p.name)] = true
	for p in c.free:
		out[String(p.name)] = true
	return out


## {nationality: [first names, surnames]} of the career's players, 0 for everybody.
static func _name_pool(c: C26Career) -> Dictionary:
	var out := {}
	for id in _clubs(c):
		_add_names(out, C26Market.squad(c, id).players)
	return out


static func _add_names(out: Dictionary, players: Array) -> void:
	for p in players:
		var full := String(p.name)
		for nat in [int(p.get("nat", -1)), 0]:
			var e: Array = out.get_or_add(nat, [[], []])
			var cut := full.find(" ")
			var dot := full.find(".")
			if dot == 1:
				e[1].append(full.substr(2))
			elif cut > 1:
				e[0].append(full.left(cut))
				e[1].append(full.substr(cut + 1))


static func _name(nat: int, names: Dictionary, pool: Dictionary, r: RandomNumberGenerator) -> String:
	var e: Array = pool.get(nat, [[], []])
	if e[0].size() < 8 or e[1].size() < 8:
		e = pool.get(0, [[], []])
	var last := ""
	if not e[0].is_empty() and not e[1].is_empty():
		for k in 40:
			last = C26Squads.short_name("%s %s" % [e[0][r.randi() % e[0].size()], e[1][r.randi() % e[1].size()]])
			if not names.has(last):
				names[last] = true
				return last
	var n := 1
	while names.has("PLAYER %d" % n):
		n += 1
	names["PLAYER %d" % n] = true
	return "PLAYER %d" % n


## A new player like `like` (position, country, looks, the shape of his skills) at this rating and age.
static func _made_up(like: Dictionary, rating: int, years: int, names: Dictionary, pool: Dictionary, r: RandomNumberGenerator) -> Dictionary:
	var pos := int(like.position)
	var p := {"name": _name(int(like.get("nat", -1)), names, pool, r), "position": pos, "shirt": 12, "role": 1 if pos == 0 else 0,
		"number": 0, "skills": (like.skills as Array).duplicate(), "face": int(like.get("face", 0)), "nat": int(like.get("nat", -1)),
		"born": C26Market.SEASON_YEAR - years, "made_up": true}
	for k in 3:   # the skills' limits can stop one step short
		shift(p, maxi(rating, 30) - PlayerRating.of_dict(p))
	p.erase("value_set")
	return p


## A squad for each of the career's clubs without one (C26Career.start, and careers saved before this), like the
## weakest played division's players, a step down. Its strength stays what the career gave it.
static func fill_squads(c: C26Career) -> void:
	if c.season == null or c.season.s.divisions.is_empty():
		return
	var empty := []
	for id in c.clubs:
		if bool(c.clubs[id].get("minnow", false)) and not id in c.season.s.get("minnows", []):
			continue   # another season's
		if not bool(c.clubs[id].get("foreign", false)) and C26Market.squad(c, id).get("players", []).is_empty():
			empty.append(id)
	empty.sort()
	empty = empty.filter(func(id): return not c.clubs[id].has("minnow")) + empty.filter(func(id): return c.clubs[id].has("minnow"))   # so the others' are as they were
	if empty.is_empty():
		return
	var likes := [[], [], [], []]
	var last: Dictionary = c.season.s.divisions[-1]
	for d in c.season.s.divisions if C26Pyramid.has(c) else []:
		if int(d.tier) < C26Pyramid.FIRST:
			last = d
	for id in last.teams:
		for p in C26Market.squad(c, id).get("players", []):
			likes[clampi(int(p.position), 0, 3)].append(p)
	if likes.any(func(l): return l.is_empty()):
		return   # no squads imported at all
	var native := ENGLISH   # another country's: the commonest there
	if c.pack_id.begins_with(C26World.PREFIX):
		var count := {}
		for l in likes:
			for p in l:
				count[int(p.get("nat", -1))] = int(count.get(int(p.get("nat", -1)), 0)) + 1
		for n in count:
			if n > 0 and int(count[n]) > int(count.get(native, 0)):
				native = n
	var names := _names(c)
	var pool := _name_pool(c)
	var r := _rng(c, "squads")
	var palette := Kits.palette(OriginalBinary.file("master.dex"))
	for id in empty:
		var name := String(c.clubs[id].get("name", id))
		var minnow: bool = c.clubs[id].has("minnow")
		var level := int(c.clubs[id].get("rating", C26NonLeague.rating(name, int(c.clubs[id].tier)) if C26Pyramid.has(c) or int(c.clubs[id].tier) != 6 else C26NonLeague.rating_before(name))) if minnow else int(c.clubs[id].get("level", feeder_rating(String(id))))
		c.squads[id] = make_squad(name, level, likes, native, names, pool, r, palette)
		c.clubs[id].squad = true
		if not c.strength.has(id):
			c.strength[id] = C26Career._strength_for(id, 5)
		C26Market.rebase(c, id)
		if C26Pyramid.has(c) and not minnow:
			C26Pyramid.place(c, id)
			C26Contracts.assign(c, id)


## A Non-League Premier club's rating.
static func feeder_rating(id: String) -> int:
	return FEEDER_RATING + (hash("level:" + id) & 0x7fffffff) % (2 * EVEN + 1) - EVEN


## A made-up squad for a club, its eleven about `level`. likes: real players by position to take after; native: the
## country most are from; names: those taken (more are added); pool: _add_names's.
static func make_squad(name: String, level: int, likes: Array, native: int, names: Dictionary, pool: Dictionary, r: RandomNumberGenerator, palette: Array) -> Dictionary:
	var players := []
	for pos in 4:
		for k in int(SQUAD[pos]):
			var english: Array = likes[pos].filter(func(q): return int(q.get("nat", -1)) == native)
			var from: Array = english if not english.is_empty() and r.randf() < 0.8 else likes[pos]
			var starts: bool = k < int([1, 4, 4, 2][pos])
			players.append(_made_up(from[r.randi() % from.size()], level + r.randi_range(-2, 2) - (0 if starts else 4), r.randi_range(19, 33), names, pool, r))
	# Goal!'s 4-4-2: shirt and role 1 the keeper, 2-5 defenders, 6-9 midfield, 10-11 forwards.
	var slots := {0: [1], 1: [2, 3, 4, 5], 2: [6, 7, 8, 9], 3: [10, 11]}
	var bench := 12
	for p in players:
		var free: Array = slots[int(p.position)]
		if not free.is_empty():
			p.shirt = free.pop_front()
			p.role = p.shirt
		else:
			p.shirt = bench
			bench += 1
		p.number = p.shirt
	var k: Array = COLOURS.get(name, [["d00", "04b", "0a3", "fe0", "fff"][(hash("kit:" + name) & 0xffff) % 5], "000", 0])
	var main := C26Squads._nearest(Color(String(k[0])), palette)
	var second := C26Squads._nearest(Color(String(k[1])), palette)
	var away := C26Squads._nearest(Color("fff") if String(k[0]) != "fff" else Color("d00"), palette)
	return {"name": name.to_upper(), "manager": _name(native, names, pool, r), "tactic": 2,
		"kit": [main, second, int(k[2]), away, main, 0], "players": players, "made_up": true}
