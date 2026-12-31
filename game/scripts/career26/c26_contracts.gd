class_name C26Contracts
extends RefCounted
## v2 (the owner, 19 Dec: "players are under contract for various lengths. so 1-5 years, if someone is on a 5 year contract
## it would cost more to get them [than] on a 1 year contract. if [they] get to the end of the season then they can go for a
## free transfer, that's why clubs like to negotiate a new better contract if a player they want to keep is near the end"):
## contracts in careers begun from 1.3.8 on (rules "contracts"). Options "Contracts" (Settings teams/contracts). Every rule
## and figure here is v2's own.
##
##  - Each player has "until", the year his contract ends (in the summer), and "pay", what he asked for over the usual wage
##    for his rating. New men get 1 to 5 years by age and division; part-timers one or two.
##  - The price goes by the years left (PRICE). In January a club wants more (JANUARY), and KEEP_SHARE in 5 of its first
##    eleven aren't for sale, unless his contract ends in the summer: then he is cheap, as he could soon go for nothing.
##  - Other clubs offer new contracts to the men they want to keep, as January's window shuts and again in the summer. The
##    rest leave when the season ends: free players (C26Career.free). One who finds no club in a season gives up the game.
##  - Yours: offer() at any time (he wants more money). He thinks about it for THINKS match days and signs or says no (the owner, 31 Dec:
##    "need to go away and think about your offer and agree or disagree with it"); after a no, ask again in the other half of the
##    season. Whoever has none by the summer goes. p.thinking: {until, pay, due, season}; p.said_no: "season|half"; C26Career.thoughts: his answers.
##  - Free players sign for any club whose level suits them (level_refusal), the bigger clubs choosing first in the window;
##    you can sign one at any time (sign_free). He gets a signing-on fee of some weeks' wages. Part-timers' clubs sign nobody else.
##  - Squads stay SMALLEST or more: the youth team makes up the number.

const YEARS := {"top": [15, 22, 26, 22, 15], "low": [34, 34, 21, 8, 3], "part": [72, 25, 3, 0, 0]}   # chances of 1 to 5 years
const PRICE := [0.5, 0.6, 0.85, 1.0, 1.15, 1.3]   # by years left
const JANUARY := 1.3
const JANUARY_LAST := 0.45
const KEEP_SHARE := 4
const THINKS := [2, 4]              # match days he thinks about a new contract, fewest and most
const PART_TIME := 0.5
const SMALLEST := 18
const STAY_GAP := 8                # computer clubs keep a man rated no more than this under their eleven
const BOY_GAP := 16
const THIN := 23                   # a squad this small keeps men rated BOY_GAP under, and takes free players for cover
const RENEW := [0.85, 0.75]        # the chance he signs, in January and in the summer
const COVER := 11.0
const FULL := 26
const FEE_WEEKS := [8, 4]          # the signing-on fee, full-time and part-time
const START_FREE := 12             # free players a division when a career starts
const RELEASE_SHARE := 0.5         # of his wages still to come
const AUTO_YEARS := 2
const PATIENCE := 3.0              # he asks for a lower level as the season goes on, by this much at most (6 until 20 Dec)
const START_UNDER := 3             # the free players of a new career are rated this far under their division's elevens or more
const GOOD := 3.0                  # so much better than its poorest starter, and a club with a full squad makes room for him
const ROOM := 28
const LEVEL := [5.0, 3.0, 1.0, -1.0]   # how far over a club's eleven a free player may be, by divisions down from his last


static func on() -> bool:
	return bool(Settings.get_value("teams", "contracts"))


static func has(c: C26Career) -> bool:
	return bool(c.rules.get("contracts", false))


static func _h(parts: Array) -> int:
	return hash(parts) & 0x7fffffff


# ---- how long ----

## Years left, this season counted: 1 means it ends this summer. Someone with none written down (a club abroad) has one
## that runs down and is made again.
static func years(c: C26Career, p: Dictionary) -> int:
	if p.has("until"):
		return maxi(int(p.until) - c.year, 0)
	return 1 + posmod(_h(["until", String(p.name)]) - c.year, 4)


static func _new_years(p: Dictionary, tier: int, r: RandomNumberGenerator) -> int:
	var odds: Array = YEARS.top if tier <= 2 else (YEARS.low if tier < C26Pyramid.FIRST else YEARS.part)
	var x := r.randi() % 100
	var n := 5
	for i in 5:
		x -= int(odds[i])
		if x < 0:
			n = i + 1
			break
	return mini(n, most_years(p))


## The longest he'd be given, by age.
static func most_years(p: Dictionary) -> int:
	var a := C26Ages.age(p) - (3 if int(p.position) == 0 else 0)
	return 5 if a < 30 else (3 if a < 32 else (2 if a < 34 else 1))


static func _tier(c: C26Career, id: String) -> int:
	return mini(C26Market._tier_of(c, id), 7)


## Contracts for every player of a club who has none.
static func assign(c: C26Career, id: String) -> void:
	if not has(c):
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash(["contracts", str(c.rng.seed), id, c.year])
	var tier := _tier(c, id)
	var sq := C26Market._own(c, id)
	var best := C26Market.stars(sq) if tier <= 2 else []
	for i in sq.players.size():
		var p: Dictionary = sq.players[i]
		if not p.has("until"):
			p.until = c.year + maxi(_new_years(p, tier, r), mini(2, most_years(p)) if i in best else 1)


## A career's first contracts and free players (C26Career.start).
static func begin(c: C26Career) -> void:
	if not has(c):
		return
	for id in C26Ages._clubs(c):
		assign(c, id)
	var names := C26Ages._names(c)
	var pool := C26Ages._name_pool(c)
	var r := C26Ages._rng(c, "free")
	for d in c.season.s.divisions:
		var likes := []
		var level := 0.0
		for id in d.teams:
			var sq := C26Market.squad(c, id)
			likes.append_array(sq.get("players", []))
			level += C26Moves.eleven_average(sq) / d.teams.size()
		if likes.is_empty():
			continue
		for k in START_FREE:
			var p := C26Ages._made_up(likes[r.randi() % likes.size()], roundi(level) - r.randi_range(-1, 9) - (START_UNDER + 1 if int(d.tier) < C26Pyramid.FIRST else 0), r.randi_range(21, 34), names, pool, r)
			p.freed = {"from": "", "tier": int(d.tier) if int(d.tier) > 0 else 1, "year": c.year}
			c.free.append(p)


# ---- what he costs ----

static func factor(c: C26Career, club: String, p: Dictionary) -> float:
	if not has(c):
		return 1.0
	var left := years(c, p)
	var f: float = PRICE[clampi(left, 0, 5)]
	if C26Market.window_of(int(c.season.s.day)) == 1:
		f = JANUARY_LAST if left <= 1 else f * JANUARY
	return f * (PART_TIME if C26Pyramid.amateur(c, club) else 1.0)


## Why a club won't sell him in January, "" if it would.
static func january_refusal(c: C26Career, club: String, p: Dictionary) -> String:
	if not has(c) or int(p.shirt) > 11 or C26Market.window_of(int(c.season.s.day)) != 1 or years(c, p) <= 1:
		return ""
	if _h(["january", club, String(p.name), c.season.s.label]) % 5 >= KEEP_SHARE or C26Moves.keen(c, club, p):
		return ""
	return "%s WON'T SELL A FIRST-TEAM PLAYER IN MID-SEASON" % c.name_of(club)


## The contract he'd sign at a club that buys him: to the summer of this year.
static func signs_until(c: C26Career, p: Dictionary, to: String) -> int:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["signed", str(c.rng.seed), String(p.name), c.season.s.label])
	return c.year + mini(maxi(_new_years(p, _tier(c, to), r), 2), most_years(p))


## v2 (owner, 20 Dec: "when buying a player he might want a short or long contract, a longer one will cost more"): you choose
## the length when you buy him. He wants wish() years; each year more puts LONGER on his wage, each year from his wish AWAY, and
## FAR or more from it he won't sign. v2's figures.
const LONGER := 0.05
const AWAY := 0.08
const FAR := 3


## The years he'd like (this season counted, as years() counts them).
static func wish(c: C26Career, p: Dictionary, to: String) -> int:
	return clampi(signs_until(c, p, to) - c.year, 1, most_years(p))


## What n years do to his wage: 1.0 his usual.
static func term_pay(c: C26Career, p: Dictionary, to: String, n: int) -> float:
	return snappedf(1.0 + LONGER * (n - 1) + AWAY * absi(n - wish(c, p, to)), 0.01)


## Why he won't sign for n years, "" if he would.
static func term_refusal(c: C26Career, p: Dictionary, to: String, n: int) -> String:
	var name := String(p.name).to_upper()
	if n < 1 or n > most_years(p):
		return "THE BOARD WON'T SIGN A MAN OF %d FOR THAT LONG" % C26Ages.age(p) if n > 1 else "TOO SHORT"
	var w := wish(c, p, to)
	if n - w >= FAR:
		return "%s WANTS A SHORTER CONTRACT" % name
	if w - n >= FAR:
		return "%s WANTS A LONGER CONTRACT" % name
	return ""


## His wage with you for n years.
static func term_wage(c: C26Career, p: Dictionary, to: String, n: int) -> int:
	var q := p.duplicate()
	q.pay = term_pay(c, p, to, n)
	return wage(c, to, q)


## He joins a club for a fee: a new contract there (C26Market's deals; p is the buyer's copy).
static func signed(c: C26Career, p: Dictionary, to: String) -> void:
	if not has(c):
		return
	p.until = signs_until(c, p, to)
	p.erase("pay")
	for key in ["talked", "thinking", "said_no"]:
		p.erase(key)


## Why you can't take him on for that fee: the money left wouldn't pay his wages to the season's end, with everyone else's
## (as for free players, _can_pay; 20 Dec: a club at the bottom in Spain bought three and ran into debt). "" if you can.
static func wage_refusal(c: C26Career, p: Dictionary, fee: int, years := -1) -> String:
	if not C26Money.on() or c.club == "":
		return ""
	var w := term_wage(c, p, c.club, years) if years > 0 and has(c) else wage(c, c.club, p)
	if c.budget - fee - C26Money.to_come(c, c.club) >= w * _weeks_left(c):
		return ""
	return "THE CLUB COULDN'T PAY HIS WAGES (%s A WEEK) TO THE SEASON'S END" % C26Market.money(w)


## You bought him for n years (signed() came first).
static func signed_for(c: C26Career, p: Dictionary, to: String, n: int) -> void:
	if not has(c) or n < 1:
		return
	p.pay = term_pay(c, p, to, n)
	p.until = c.year + n


# ---- the other clubs ----

static func _wanted(p: Dictionary, level: float, thin: bool) -> bool:
	var a := C26Ages.age(p)
	var under := level - PlayerRating.of_dict(p)
	return under <= (BOY_GAP if thin or a > 0 and a <= C26Ages.YOUNG else STAY_GAP) and (a < 35 or int(p.shirt) <= 11)


## As January's window shuts most computer clubs give the men they want to keep new contracts.
static func january(c: C26Career) -> void:
	if not has(c):
		return
	var r := C26Ages._rng(c, "january contracts")
	for id in C26Ages._clubs(c):
		if id != c.club:
			_renew(c, id, r, RENEW[0])


static func _renew(c: C26Career, id: String, r: RandomNumberGenerator, chance: float) -> void:
	var sq := C26Market._own(c, id)
	var level := C26Moves.eleven_average(sq)
	var tier := _tier(c, id)
	for p in sq.players:
		var x := r.randf()
		if years(c, p) > 1 or C26Moves.on_loan(p) or not _wanted(p, level, sq.players.size() <= THIN):
			continue
		if x < chance * (0.6 if PlayerRating.of_dict(p) > level + 5.0 else 1.0):
			p.until = c.year + 1 + mini(_new_years(p, tier, r), most_years(p))


## The season is over (C26Career.next_season, after the birthdays): contracts that end now end. c.summer.left: yours.
static func summer(c: C26Career) -> void:
	if not has(c):
		return
	c.summer.left = []
	c.free = []   # a year without a club: he gives up the game
	var r := C26Ages._rng(c, "summer contracts")
	var names := C26Ages._names(c)
	var pool := C26Ages._name_pool(c)
	for id in C26Ages._clubs(c):
		var sq := C26Market._own(c, id)
		if id != c.club:
			_renew(c, id, r, RENEW[1])
		var gone: Array = sq.players.filter(func(p): return years(c, p) <= 1)
		gone.sort_custom(func(a, b): return PlayerRating.of_dict(a) < PlayerRating.of_dict(b) or (PlayerRating.of_dict(a) == PlayerRating.of_dict(b) and String(a.name) < String(b.name)))
		if gone.is_empty():
			continue
		# Enough must stay: another club talks its best round, yours has the youth team.
		var keepers: int = sq.players.filter(func(p): return int(p.position) == 0 and not p in gone).size()
		var stay: int = sq.players.size() - gone.size()
		if id != c.club:
			for i in range(gone.size() - 1, -1, -1):
				var p: Dictionary = gone[i]
				if stay < C26Market.MIN_SQUAD or (int(p.position) == 0 and keepers < 2):
					p.until = c.year + 2
					stay += 1
					keepers += int(int(p.position) == 0)
					gone.remove_at(i)
		else:
			for p in _youth(c, sq, C26Market.MIN_SQUAD - stay, 2 - keepers, names, pool, r):
				c.summer.youth.append([String(p.name), C26Ages.age(p), PlayerRating.of_dict(p)])
		var tier := _tier(c, id)
		for p in gone:
			_leave(c, id, sq, p, tier)
			if id == c.club:
				c.summer.left.append([String(p.name), PlayerRating.of_dict(p)])
		C26Market._restrength(c, id)
	c.summer.left.reverse()   # the best first


static func _leave(c: C26Career, id: String, sq: Dictionary, p: Dictionary, tier: int) -> void:
	sq.players.erase(p)
	C26Market._fill_gap(sq, p)
	var q := p.duplicate(true)
	for key in ["until", "pay", "talked", "thinking", "said_no", "moved", "moved_jan", "loan"]:
		q.erase(key)
	q.shirt = 40
	q.freed = {"from": id, "tier": tier, "year": c.year}
	C26Moves.left_club(c, q, id)
	if id == c.club:
		c.unhappy.erase(String(p.name))
	c.free.append(q)


## Youth players for a squad that is short: n more, keepers among them.
static func _youth(c: C26Career, sq: Dictionary, n: int, keepers: int, names: Dictionary, pool: Dictionary, r: RandomNumberGenerator) -> Array:
	var out := []
	var level := C26Moves.eleven_average(sq)
	for k in maxi(n, keepers):
		var want := 0 if k < keepers else 1 + (k - maxi(keepers, 0)) % 3
		var likes: Array = sq.players.filter(func(p): return int(p.position) == want)
		if likes.is_empty():
			likes = _elsewhere(c, want)   # the made-up player takes the position of the one he's like (21 Dec: a keeper came out an outfield player)
		if likes.is_empty():
			likes = sq.players
		var p := C26Ages._made_up(likes[r.randi() % likes.size()], int(level) - r.randi_range(int(C26Ages.YOUTH_BELOW[0]), int(C26Ages.YOUTH_BELOW[1])), r.randi_range(17, 19), names, pool, r)
		p.shirt = C26Market._free_shirt(sq)
		p.until = c.year + 3
		sq.players.append(p)
		out.append(p)
	return out


## The players in this position at your division's other clubs, else at any of the career's.
static func _elsewhere(c: C26Career, position: int) -> Array:
	var out := []
	var di := c.division_index()
	var ids: Array = (c.season.s.divisions[di].teams as Array).duplicate() if di >= 0 else []
	for list in [ids, C26Ages._clubs(c)]:
		for id in list:
			out.append_array(C26Market.squad(c, id).get("players", []).filter(func(p): return int(p.position) == position))
		if not out.is_empty():
			break
	return out


## A club of yours without a goalkeeper gets one from the youth team in the summer, in the eleven's goal (21 Dec).
static func youth_keeper(c: C26Career) -> void:
	if c.club == "":
		return
	var sq := C26Market._own(c, c.club)
	if (sq.get("players", []) as Array).is_empty() or sq.players.any(func(p): return int(p.position) == 0):
		return
	var p: Dictionary = _youth(c, sq, 1, 1, C26Ages._names(c), C26Ages._name_pool(c), C26Ages._rng(c, "youth keeper"))[0]
	if not has(c):
		p.erase("until")
	for q in sq.players:
		if int(q.shirt) == 1:
			q.shirt = p.shirt
			q.role = 0
			break
	p.shirt = 1
	p.role = 1
	if c.summer.has("youth"):
		c.summer.youth.append([String(p.name), C26Ages.age(p), PlayerRating.of_dict(p)])
	C26Market._restrength(c, c.club)


# ---- free players ----

const UP_GAP := 4.0
static var _usual := {}     # the last day asked about: tier -> its clubs' usual eleven
static func _usual_eleven(c: C26Career, tier: int) -> float:
	var day := [c.get_instance_id(), c.season.s.label, int(c.season.s.day)]
	if _usual.get("day") != day:
		_usual = {"day": day}
	if not _usual.has(tier):
		var total := 0.0
		var n := 0
		for d in c.season.s.divisions:
			if int(d.tier) == tier:
				for id in d.teams:
					total += C26Moves.eleven_average(C26Market.squad(c, id))
					n += 1
		_usual[tier] = total / maxi(n, 1)
	return _usual[tier]


## The best eleven in the top division.
static func _top_eleven(c: C26Career) -> float:
	_usual_eleven(c, 1)   # a new day: forgets the last one's
	if not _usual.has("top"):
		_usual["top"] = c.season.s.divisions[0].teams.map(func(id): return C26Moves.eleven_average(C26Market.squad(c, id))).max()
	return _usual["top"]


## Whether he'd sign for a club: "" yes, else why not. He looks for his own level; as the season goes on he asks for less.
static func level_refusal(c: C26Career, id: String, p: Dictionary) -> String:
	return _level_refusal(c, _tier(c, id), C26Moves.eleven_average(C26Market.squad(c, id)), p, PlayerRating.of_dict(p))


static func _level_refusal(c: C26Career, tier: int, eleven: float, p: Dictionary, rating: int) -> String:
	var down := clampi(tier - int(p.get("freed", {}).get("tier", 1)), 0, 3)
	var patience := minf(int(c.season.s.day) * 0.25, PATIENCE)
	# A club just up from below is judged by its division too, or it could sign nobody fit to keep it there.
	if (tier >= C26Pyramid.FIRST - 1 and C26Pyramid.has(c)) or (tier >= C26Lower.FROM - 1 and C26Lower.has(c)):
		eleven = maxf(eleven, _usual_eleven(c, tier) - UP_GAP)
	# The very best would go to the best clubs there are (20 Dec: nobody was good enough for Mouland, so he had no club for a year).
	if tier == 1 and eleven >= _top_eleven(c) - 2.0:
		return ""
	if rating - eleven > float(LEVEL[down]) + patience:
		return "%s WANTS A BIGGER CLUB%s" % [String(p.name).to_upper(), "" if int(c.season.s.day) > 24 else ": ASK AGAIN LATER IN THE SEASON"]
	return ""


static func wage(c: C26Career, id: String, p: Dictionary) -> int:
	var q := p.duplicate()
	q.tier = _tier(c, id)
	return C26Market.wage(q)


static func signing_fee(c: C26Career, id: String, p: Dictionary) -> int:
	return int(ceil(wage(c, id, p) * int(FEE_WEEKS[int(_tier(c, id) >= C26Pyramid.FIRST)]) / 100.0)) * 100


static func _weeks_left(c: C26Career) -> int:
	return C26Money.WEEKS - int(c.wages.get("weeks", 0))


## Whether the club can find his fee and his wages to the season's end. spare: what it has once everyone else is paid.
static func _can_pay(c: C26Career, id: String, p: Dictionary, spare: int) -> bool:
	return spare > 0 and spare >= signing_fee(c, id, p) + (wage(c, id, p) * _weeks_left(c) if C26Money.on() else 0)


static func find(c: C26Career, name: String) -> int:
	for i in c.free.size():
		if String(c.free[i].name) == name:
			return i
	return -1


## He joins for n years.
static func _join(c: C26Career, id: String, index: int, n: int) -> Dictionary:
	var p: Dictionary = c.free.pop_at(index)
	var sq := C26Market._own(c, id)
	var from := String(p.get("freed", {}).get("from", ""))
	var fee := signing_fee(c, id, p)
	p.erase("freed")
	C26Market.joined(c, p)
	p.until = c.year + mini(n, most_years(p))
	p.shirt = C26Market._free_shirt(sq)
	p.role = 1 if int(p.position) == 0 else 0
	p.name = C26Market.own_name(sq, String(p.name))
	sq.players.append(p)
	C26Market.add_budget(c, id, -fee, "signing")
	C26Market._restrength(c, id)
	var deal := {"season": c.season.s.label, "day": int(c.season.s.day), "player": p.name, "from": from, "to": id, "fee": 0, "free": true}
	if id == c.club or from == c.club or _tier(c, id) < C26Pyramid.FIRST:   # the part-timers' comings and goings aren't kept
		c.transfers.append(deal)
	return deal


## The computer clubs' day among the free players (C26Career._market_day, window days).
static func free_day(c: C26Career) -> void:
	var day := int(c.season.s.day)
	if not has(c) or not C26Market.window_open(day):
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash(["free", str(c.rng.seed), c.season.s.label, day])
	var clubs := []
	for d in c.season.s.divisions:
		for id in d.teams:
			var players: Array = C26Market.squad(c, id).get("players", [])
			if id != c.club and not players.is_empty() and players.size() < ROOM:
				clubs.append([float(c.strength.get(id, 0.0)), id])
	clubs.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	var last := day == int(C26Market.WINDOWS[C26Market.window_of(day)][1])
	var names := {}
	var pool := {}
	var ratings: Array = c.free.map(func(p): return PlayerRating.of_dict(p))
	for e in clubs:
		var id: String = e[1]
		var part := _tier(c, id) >= C26Pyramid.FIRST
		if last or r.randf() < (0.7 if part else 0.45):
			for k in 4 if last else 2:
				var sq := C26Market.squad(c, id)
				var full: bool = sq.players.size() >= (THIN - (2 if part else 0) if last else FULL - 2)
				if full and (part or sq.players.size() >= ROOM):
					break
				var at := _best_free(c, id, sq, ratings, GOOD if full else 0.99)
				if at < 0:
					break
				ratings.remove_at(at)
				_join(c, id, at, _new_years(c.free[at], _tier(c, id), r))
		var short: int = SMALLEST - C26Market.squad(c, id).players.size() if last else 0
		if short > 0:
			if names.is_empty():
				names = C26Ages._names(c)
				pool = C26Ages._name_pool(c)
			_youth(c, C26Market._own(c, id), short, 0, names, pool, r)
			C26Market._restrength(c, id)


## The free player who'd help a club most, or -1.
## ratings: theirs, in order. least: how much better than its poorest starter he must be.
static func _best_free(c: C26Career, id: String, sq: Dictionary, ratings: Array, least := 0.99) -> int:
	var level := C26Moves.eleven_average(sq)
	var tier := _tier(c, id)
	var weakest := {}
	var count := [0, 0, 0, 0]
	for p in sq.players:
		count[int(p.position)] += 1
		if int(p.shirt) >= 1 and int(p.shirt) <= 11:
			weakest[int(p.position)] = mini(int(weakest.get(int(p.position), 99)), PlayerRating.of_dict(p))
	var best := -1
	var best_score := least
	var spare := C26Market.budget_of(c, id) - C26Money.to_come(c, id)
	var cover: bool = sq.players.size() < THIN - (3 if tier >= C26Pyramid.FIRST else 0)
	for i in c.free.size():
		var p: Dictionary = c.free[i]
		var pos := int(p.position)
		var rating: int = ratings[i]
		var score := float(rating) - float(weakest.get(pos, 0)) + (6.0 if int(count[pos]) < int([2, 6, 6, 4][pos]) else 0.0) + (COVER if cover else 0.0)
		if score <= best_score or rating < level - COVER or (pos == 0 and int(count[0]) >= 3):
			continue
		if _level_refusal(c, tier, level, p, rating) != "" or not _can_pay(c, id, p, spare) or C26Moves.old_rival(c, id, p) != "":
			continue
		best = i
		best_score = score
	return best


# ---- yours ----

## Why a free player can't join you now, "" if he can.
static func free_refusal(c: C26Career, p: Dictionary) -> String:
	if C26Market.squad(c, c.club).get("players", []).size() >= C26Market.MAX_SQUAD:
		return "YOUR SQUAD IS FULL (%d)" % C26Market.MAX_SQUAD
	var no := level_refusal(c, c.club, p)
	if no == "":
		no = C26Moves.old_rival(c, c.club, p)
	if no != "":
		return no
	var fee := signing_fee(c, c.club, p)
	if fee > C26Board.allowance(c):
		return C26Board.fee_refusal(c, fee) if C26Board.on() else "NOT ENOUGH MONEY (%s NEEDED)" % C26Market.money(fee)
	if not _can_pay(c, c.club, p, c.budget - C26Money.to_come(c, c.club)):
		return "THE CLUB CAN'T PAY HIS WAGES TO THE SEASON'S END"
	return ""


## {ok, error, name, fee}: a free player signs for you, at any time of the season.
static func sign_free(c: C26Career, index: int, n := AUTO_YEARS) -> Dictionary:
	if index < 0 or index >= c.free.size():
		return {"ok": false, "error": "NO SUCH PLAYER"}
	var no := free_refusal(c, c.free[index])
	if no != "":
		return {"ok": false, "error": no}
	var fee := signing_fee(c, c.club, c.free[index])
	var deal := _join(c, c.club, index, n)
	return {"ok": true, "error": "", "name": String(deal.player), "fee": fee}


## The rise he wants for a new contract, over the usual wage for his rating.
static func rise(c: C26Career, p: Dictionary) -> float:
	var above := maxf(PlayerRating.of_dict(p) - C26Moves.eleven_average(C26Market.squad(c, c.club)), 0.0)
	return snappedf(0.05 + 0.1 * (_h(["rise", String(p.name), c.season.s.label]) % 100) / 99.0 + 0.04 * above, 0.01)


## Why you can't offer him a new contract now, "" if you can. Whether he'd sign is his to say (_his_refusal).
static func contract_refusal(c: C26Career, p: Dictionary, until: int) -> String:
	var name := String(p.name).to_upper()
	if C26Moves.on_loan(p):
		return "HE'S ON LOAN FROM %s" % c.name_of(String(p.loan.from))
	if until <= int(p.get("until", 0)):
		return "%s IS SIGNED UNTIL %d ALREADY" % [name, int(p.until)]
	if String(p.get("talked", "")) == String(c.season.s.label):
		return "%s HAS SIGNED THIS SEASON: ASK AGAIN NEXT SEASON" % name
	if thinking(c, p):
		return "%s IS THINKING ABOUT YOUR OFFER OF A CONTRACT TO %d" % [name, int(p.thinking.until)]
	if said_no(c, p):
		return "%s SAID NO TO A NEW CONTRACT: ASK AGAIN %s" % [name, "FROM JANUARY" if C26Approach._half(int(c.season.s.day)) == 0 else "NEXT SEASON"]
	if until - c.year > most_years(p) + 1:
		return "THE BOARD WON'T SIGN A MAN OF %d FOR THAT LONG" % C26Ages.age(p)
	return ""


static func thinking(c: C26Career, p: Dictionary) -> bool:
	return p.has("thinking") and String(p.thinking.season) == String(c.season.s.label)


static func said_no(c: C26Career, p: Dictionary) -> bool:
	return String(p.get("said_no", "")) == _now(c)


static func _now(c: C26Career) -> String:
	return "%s|%d" % [c.season.s.label, C26Approach._half(int(c.season.s.day))]


## Why he says no, "" if he signs.
static func _his_refusal(c: C26Career, p: Dictionary) -> String:
	var name := String(p.name).to_upper()
	if c.unhappy.has(String(p.name)):
		return "%s WON'T SIGN: HE %s" % [name, String(c.unhappy[String(p.name)])]
	var above := PlayerRating.of_dict(p) - C26Moves.eleven_average(C26Market.squad(c, c.club))
	if above > 6.0 and C26Market._tier_of(c, c.club) > 1 and _h(["bigger", name, _now(c)]) % 2 == 0:
		return "%s WANTS TO SEE WHETHER A BIGGER CLUB COMES FOR HIM" % name
	if _h(["sign", name, _now(c)]) % 10 == 0:
		return "%s ISN'T READY TO SIGN A NEW CONTRACT" % name
	return ""


## You offer one of your players a new contract, to the summer of `until`: he goes away to think. {ok, error, name, wage, text}.
static func offer(c: C26Career, index: int, until: int) -> Dictionary:
	var p: Dictionary = C26Market._own(c, c.club).players[index]
	var no := contract_refusal(c, p, until)
	if no != "":
		return {"ok": false, "error": no}
	var pay := maxf(1.0 + rise(c, p), float(p.get("pay", 1.0)))   # never a cut: an old man's rise was smaller than his last (20 Dec)
	var today := int(c.season.s.day)
	var due := today + int(THINKS[0]) + _h(["thinks", str(c.rng.seed), String(p.name), _now(c)]) % (int(THINKS[1]) - int(THINKS[0]) + 1)
	p.thinking = {"until": until, "pay": pay, "due": mini(due, int(c.season.s.last_day)), "season": String(c.season.s.label)}
	var q := p.duplicate()
	q.pay = pay
	var out := {"ok": true, "error": "", "name": String(p.name), "wage": wage(c, c.club, q), "text": "%s WILL THINK ABOUT IT AND ANSWER IN A FEW DAYS" % String(p.name).to_upper()}
	if today >= int(c.season.s.last_day):   # no days left to think in
		out.text = _answer(c, p)
	return out


## Each match day (C26Career._market_day): the answers that are due; all of them when the season ends (C26Career.next_season).
static func answers(c: C26Career, all := false) -> void:
	c.thoughts = c.thoughts.filter(func(t): return String(t.season) == String(c.season.s.label))
	if c.club == "" or not has(c):
		return
	var waiting: Array = C26Market.squad(c, c.club).get("players", []).filter(func(p): return p.has("thinking"))
	if waiting.is_empty():
		return
	for p in C26Market._own(c, c.club).players:
		if not p.has("thinking"):
			continue
		if not thinking(c, p) or C26Moves.on_loan(p):   # an offer from another season
			p.erase("thinking")
		elif all or int(p.thinking.due) <= int(c.season.s.day):
			_answer(c, p)


## He signs, or says why not: what he says, for the hub too.
static func _answer(c: C26Career, p: Dictionary) -> String:
	var offered: Dictionary = p.thinking
	p.erase("thinking")
	var text := _his_refusal(c, p)
	if text == "":
		p.pay = float(offered.pay)
		p.until = int(offered.until)
		p.talked = String(c.season.s.label)
		c._bills.erase(c.club)
		text = "%s AGREES: SIGNED UNTIL %d FOR %s A WEEK" % [String(p.name).to_upper(), int(p.until), C26Market.money(wage(c, c.club, p))]
	else:
		p.said_no = _now(c)
		text = "NO NEW CONTRACT: " + text
	c.thoughts.append({"club": c.club, "player": String(p.name), "season": String(c.season.s.label), "day": int(c.season.s.day), "text": text})
	return text


## What your players have answered since the last match day.
static func answered(c: C26Career) -> Array:
	return c.thoughts.filter(func(t): return String(t.club) == c.club and String(t.season) == String(c.season.s.label) and int(t.day) >= int(c.season.s.day) - 1).map(func(t): return String(t.text))


## Two years more offered to everyone whose contract ends this summer. [offered, couldn't be].
static func offer_all(c: C26Career) -> Array:
	var out := [0, 0]
	var players: Array = C26Market._own(c, c.club).players
	for i in players.size():
		if ending(c, players[i]):
			out[0 if offer(c, i, c.year + 1 + mini(AUTO_YEARS, most_years(players[i]))).ok else 1] += 1
	return out


static func ending(c: C26Career, p: Dictionary) -> bool:
	return has(c) and not C26Moves.on_loan(p) and years(c, p) <= 1


static func release_cost(c: C26Career, p: Dictionary) -> int:
	if not C26Money.on():
		return 0
	var weeks := _weeks_left(c) + (years(c, p) - 1) * C26Money.WEEKS
	return int(wage(c, c.club, p) * weeks * RELEASE_SHARE / 100.0) * 100


## You let a player go now, paying part of what's left of his contract. {ok, error, name, cost}.
static func release(c: C26Career, index: int) -> Dictionary:
	var sq := C26Market._own(c, c.club)
	var p: Dictionary = sq.players[index]
	if C26Moves.on_loan(p):
		return {"ok": false, "error": "HE'S ON LOAN FROM %s" % c.name_of(String(p.loan.from))}
	if sq.players.size() <= C26Market.MIN_SQUAD:
		return {"ok": false, "error": "YOUR SQUAD CAN'T GO BELOW %d" % C26Market.MIN_SQUAD}
	if int(p.position) == 0 and sq.players.filter(func(q): return int(q.position) == 0).size() < 2:
		return {"ok": false, "error": "HE'S YOUR ONLY GOALKEEPER"}
	var cost := release_cost(c, p)
	if cost > c.budget:
		return {"ok": false, "error": "PAYING HIM OFF COSTS %s" % C26Market.money(cost)}
	C26Market.add_budget(c, c.club, -cost, "payoffs")
	_leave(c, c.club, sq, p, _tier(c, c.club))
	C26Market._restrength(c, c.club)
	return {"ok": true, "error": "", "name": String(p.name), "cost": cost}


static func ending_count(c: C26Career) -> int:
	return C26Market.squad(c, c.club).get("players", []).filter(func(p): return ending(c, p)).size()


## For the hub, "" for nothing.
static func news(c: C26Career) -> String:
	if not has(c) or c.club == "" or int(c.season.s.day) < 10:
		return ""
	var n := ending_count(c)
	return "" if n == 0 else "%d CONTRACT%s THIS SUMMER: SEE YOUR SQUAD" % [n, " ENDS" if n == 1 else "S END"]


## "CONTRACT UNTIL 2029 (3 YEARS)".
static func text(c: C26Career, p: Dictionary) -> String:
	if not has(c):
		return ""
	var n := years(c, p)
	return "CONTRACT ENDS THIS SUMMER" if n <= 1 else "CONTRACT UNTIL %d (%d YEARS)" % [c.year + n, n]
