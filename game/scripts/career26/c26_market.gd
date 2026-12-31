class_name C26Market
extends RefCounted
## The 2026/27 career's transfer market and squad (owner, 2 Dec: "is there a transfer market in
## career mode?" ... "do the other bits"). Not in the original Goal!: every rule here is v2's.
##  - Values from the OpenSWOS price index (0-49): 25,000 x 1.2 ^ index, rounded (v2 scale:
##    index 38 about 25 million, 49 about 190 million). Players without one (older imports) are
##    valued from their skills.
##  - Windows: summer (days 0-3, before the league's first rounds) and January (days 24-28).
##  - Budget: a fifth of the club's squad value at the start; prize money at each season's end
##    (season_income); fees in and out.
##  - Buying: any player of another club in the career's divisions, at an asking price of his
##    value x 1.5 if he's in his club's first eleven, else x 1.1. Squads: 16 to 30 players.
##  - Selling: to a club in the same division with room (the lowest squad value takes him), at 90%
##    of his value.
##  - Squad: swapping two players swaps their shirts and formation roles, so the first eleven
##    (shirts 1-11) is the player's to pick; the match uses it.
## Changed squads are kept in the career (C26Career.squads, an overlay on the pack's squads.json).
##
## v2 additions (owner, 5 Dec: "search for players and clubs ... offer a bid. Do all teams have
## their own amounts of budget? ... win the league and cups you get money ... Some teams just
## won't sell their players"):
##  - Every club has a budget (C26Career.budgets; the player's club keeps C26Career.budget): a
##    fifth of its squad value at the start, prize money each season's end (league place and
##    cups, cup_prize), fees in and out. A club you sell to must be able to pay.
##  - Bids (bid()): the club's asking price as above; it takes any bid at or over its own
##    minimum, 80-100% of the asking price (fixed for the player, club and season), and else
##    says what it wants. Stars (a club's three best first-eleven players by PlayerRating)
##    cost 30% more, and a club stronger than yours won't sell them at all. One club in five
##    won't sell anyone from its first eleven that season (stance()).

const MIN_SQUAD := 16
const MAX_SQUAD := 30
const WINDOWS := [[0, 3], [24, 28]]   # match days; January is 24-28 by the dates (C26Calendar, 18 Dec; was 22-26)


static func value_of_price(price: int) -> int:
	return int(round(25000.0 * pow(1.2, clampi(price, 0, 49)) / 1000.0)) * 1000


static func value(p: Dictionary) -> int:
	# v2 (owner, 7 Dec): a value set by hand in the team editor or a CSV wins over everything.
	if int(p.get("value_set", 0)) > 0:
		return int(p.value_set)
	# v2 (owner, 5 Dec): the reference's value for a player it names (ClubStrength).
	var ref := ClubStrength.player_value(String(p.get("name", "")))
	if ref > 0:
		return ref
	# v2 (owner, 6 Dec: "many tottenham players are on 18k a week and valued at 4million"): the
	# OpenSWOS price index alone undervalued many (Mardiman, overall 80: £4.1M), so the value is
	# now the greater of the price index's and one from the overall rating (value_of_rating). The
	# index still lifts young players it rates highly (Pollan, overall 71: £30.6M).
	var by_rating := value_of_rating(PlayerRating.of_dict(p), int(p.get("position", 1))) if (p.get("skills", []) as Array).size() >= 8 else 0
	if by_rating > 0 and int(p.get("born", 0)) > 0:
		by_rating = _rounded(by_rating * age_factor(SEASON_YEAR - int(p.born)))
	if p.has("price"):
		return maxi(value_of_price(int(p.price)), by_rating)
	return by_rating if by_rating > 0 else value_of_price(0)


## v2 (owner, 6 Dec: "use the player file's birth dates for the values"): a young player is worth
## more than his rating alone says, an old one less. The age is the season's year (2026) less the
## year he was born, so about his age on 1 September. v2's figures, unverified, roughly as fees
## go: 21 and under 1.35, 22-24 1.15, 25-28 1.0, 29 0.85, 30 0.72, 31 0.6, 32 0.5, 33 and over
## 0.38. Only players whose birthdate the file gave (TeamFile.Player.born), on the rating's value.
const SEASON_YEAR := 2026
## 19 Dec: still less from 36 (Sarric, 85 at 41, had been £32M).
const AGE_FACTORS := {29: 0.85, 30: 0.72, 31: 0.6, 32: 0.5, 36: 0.25, 37: 0.15, 38: 0.1, 39: 0.07}
const AGE_OLDEST := 0.04   # 40 and over
## v2 (owner, 8 Dec): the young players' boost made smaller (was 1.35 and 1.15), so a good young
## player (Senso, 82 at 23; Mailia, 81 at 21) is about £65-70M, not over £100M.
const YOUNG_FACTORS := [1.15, 1.05]


## Where value() gets a player's value, in words, for the team editor (owner, 7 Dec: "I need see
## why"): set by hand, the reference, or the rating (with the age and position factors) against
## the OpenSWOS price.
static func value_why(p: Dictionary) -> String:
	var name := String(p.get("name", ""))
	if int(p.get("value_set", 0)) > 0:
		return "%s: %s, set by hand (clear the cell to work it out again)" % [name, money(int(p.value_set))]
	var ref := ClubStrength.player_value(name)
	if ref > 0:
		return "%s: %s from the reference (data/club_reference.json)" % [name, money(ref)]
	var overall := PlayerRating.of_dict(p)
	var position := int(p.get("position", 1))
	var parts := ["%s: overall %d gives %s" % [name, overall, money(value_of_rating(overall, position))]]
	if position == 1:
		parts.append("defender x%.2f" % RATING_DEFENDER)
	if int(p.get("born", 0)) > 0:
		var age := SEASON_YEAR - int(p.born)
		parts.append("age %d x%.2f" % [age, age_factor(age)])
	else:
		parts.append("no birthdate, so no age factor")
	var why := ", ".join(parts)
	if p.has("price"):
		why += "; OpenSWOS price %s" % money(value_of_price(int(p.price)))
	return why + "; value %s (the greater). Type a value to set it." % money(value(p))


static func age_factor(age: int) -> float:
	if age <= 21:
		return YOUNG_FACTORS[0]
	if age <= 24:
		return YOUNG_FACTORS[1]
	if age <= 28:
		return 1.0
	if as_before and age > 32:
		return 0.38
	return float(AGE_FACTORS.get(age, 0.38)) if age < 40 else AGE_OLDEST


static func _rounded(v: float) -> int:
	v = clampf(v, 10000.0, 200000000.0)
	var step := 100000.0 if v >= 1000000.0 else 10000.0
	return int(round(v / step) * step)


## v2's value for an overall rating (unverified, chosen to look like today's fees). 8 Dec (owner:
## only the world's best should pass £100M; Senso and Mailia about £60-75M, real fees Senso
## about £74M, Mbouli £71M, Canna £62.5M): £55M at 80, 17% a point below it (75 £23M, 70 £10M,
## 65 £4.3M, 60 £1.8M), 8.5% a point from 80 to 87 (82 £65M, 85 £84M, 87 £100M), then 10% a point
## (88 £111M, 90 £135M, 92 £165M); keepers at RATING_KEEPER of that, at most £200M; rounded to
## £100K over £1M, else £10K. (7 Dec: £66M at 80, 85 £114M; 6 Dec: £30M at 80.)
const RATING_VALUE_AT_80 := 55000000.0
const RATING_STEP := 0.17
## 19 Dec (owner: £8.4M to start with is "alot of money for such a poor small club", Crawley): under RATING_LOW the
## value falls faster, 32% a point (70 £4.7M, 65 £960K, 60 £190K), so a Fourth Division player is worth hundreds of
## thousands and a club's money, a fifth of its squad's value, follows. As real fees go, unverified.
const RATING_LOW := 75
const RATING_STEP_LOW := 0.32
## The values as they were before 19 Dec, for telling a worked-out value in an older teams.csv from one set by hand (TeamCsv).
static var as_before := false
const RATING_STEP_MID := 0.085
const RATING_MID := 87
const RATING_STEP_TOP := 0.10
const RATING_KEEPER := 0.5
## v2 (owner, 7 Dec: "senesi is to high on value"): defenders go for less than midfielders and
## forwards of the same rating (unverified, as fees go). Keepers keep RATING_KEEPER.
const RATING_DEFENDER := 0.7


static func value_of_rating(overall: int, position: int) -> int:
	var rise := mini(overall - 80, 0) * RATING_STEP + clampi(overall - 80, 0, RATING_MID - 80) * RATING_STEP_MID \
		+ maxi(overall - RATING_MID, 0) * RATING_STEP_TOP
	if not as_before:
		rise += mini(overall - RATING_LOW, 0) * (RATING_STEP_LOW - RATING_STEP)
	var v := RATING_VALUE_AT_80 * exp(rise) * (RATING_KEEPER if position == 0 else (RATING_DEFENDER if position == 1 else 1.0))
	v = clampf(v, 10000.0, 200000000.0)
	var step := 100000.0 if v >= 1000000.0 else 10000.0
	return int(round(v / step) * step)


## v2's weekly wage for a player (unverified figures; no wage is in the original or the squads).
## 8 Dec (owner: Brian Marranden, 88 at 32, was paid less than lower-rated team-mates, because
## the wage came from the value and the value falls with age): the wage comes from the overall
## rating, through these points and in proportion between them (log scale): 60 £3.5K, 65 £8K,
## 70 £18K, 75 £40K, 80 £90K, 85 £180K, 90 £450K, 91 £530K, at most WAGE_TOP (so 82 £120K,
## 84 £155K, 88 £310K, 89 £375K). Age: the same up to 33, then 34 x0.8, 35 x0.65, 36 and over
## x0.5 (owner: "younger should not mean higher wages; 34 or older lower"). A player valued
## over £100M earns at least WAGE_STAR (owner). Rounded to £100 under £10K, £1K above; at least
## WAGE_MIN. (6 Dec: £5K a week for a £1M player, rising as value ^ 0.89.)
const WAGE_POINTS := [[60, 3500.0], [65, 8000.0], [70, 18000.0], [75, 40000.0], [80, 90000.0],
	[85, 180000.0], [90, 450000.0], [91, 530000.0]]
const WAGE_TOP := 550000.0
const WAGE_OLD := {34: 0.8, 35: 0.65}
const WAGE_OLDEST := 0.5
const WAGE_STAR := 250000.0
const WAGE_STAR_VALUE := 100000000
const WAGE_MIN := 500
## 8 Dec (the owner agreed): keepers earn WAGE_KEEPER of an outfield player of the same rating, and
## clubs below the top division pay less for the same rating: WAGE_TIER[tier - 1] (tier 1 the top
## division; 4 and below the last). v2's figures, unverified.
const WAGE_KEEPER := 0.7
const WAGE_TIER := [1.0, 0.55, 0.3, 0.18, 0.12, 0.1]   # the last two part-timers (C26Pyramid)
const WAGE_LEAST := [WAGE_MIN, WAGE_MIN, WAGE_MIN, WAGE_MIN, 150, 60]


## The wage for an overall rating at any age up to 33.
static func wage_of_rating(overall: int) -> float:
	var pts: Array = WAGE_POINTS
	if overall > int(pts[-1][0]):
		return WAGE_TOP
	if overall == int(pts[-1][0]):
		return float(pts[-1][1])
	var i := 0
	while i < pts.size() - 2 and overall > int(pts[i + 1][0]):
		i += 1
	var a: Array = pts[i]
	var b: Array = pts[i + 1]
	var t := float(overall - int(a[0])) / float(int(b[0]) - int(a[0]))
	return float(a[1]) * pow(float(b[1]) / float(a[1]), t)


## A player's weekly wage (a player Dictionary, as value() takes).
static func wage(p: Dictionary) -> int:
	var w := wage_of_rating(PlayerRating.of_dict(p))
	if int(p.get("born", 0)) > 0:
		var age := SEASON_YEAR - int(p.born)
		if age >= 36:
			w *= WAGE_OLDEST
		else:
			w *= float(WAGE_OLD.get(age, 1.0))
	if value(p) > WAGE_STAR_VALUE:
		w = maxf(w, WAGE_STAR)
	if int(p.get("position", 1)) == 0:
		w *= WAGE_KEEPER
	var tier := clampi(int(p.get("tier", 1)), 1, WAGE_TIER.size())
	w *= float(WAGE_TIER[tier - 1])
	w = maxf(w * float(p.get("pay", 1.0)), float(WAGE_LEAST[tier - 1]))   # pay: C26Contracts
	var step := 100.0 if w < 10000.0 else 1000.0
	if tier > 4 and w < 1000.0:
		step = 10.0
	return int(round(w / step) * step)


## "£120K a week", "£1.5K a week", "£800 a week" (short: "£120K/WK").
static func wage_text(p: Dictionary, short := false) -> String:
	var cur := currency()
	var w := wage(p) * float(cur[1])
	var t := "%s%d" % [cur[0], int(w)]
	if w >= 10000:
		t = "%s%dK" % [cur[0], int(w / 1000)]
	elif w >= 1000:
		t = "%s%.1fK" % [cur[0], w / 1000.0]
	return t + ("/WK" if short else " a week")


## v2 (owner, 7 Dec: "option to change to sterling or euros or dollar"): money is kept in pounds
## and shown in the currency chosen in Options (Settings display/currency), at these rates
## (v2's fixed figures, unverified: roughly late-2026 rates).
const CURRENCIES := {"gbp": ["£", 1.0], "eur": ["€", 1.17], "usd": ["$", 1.27]}


static func currency() -> Array:
	return CURRENCIES.get(str(Settings.get_value("display", "currency")), CURRENCIES.gbp)


## "£25.4M", "£850K" (or € / $, converted).
## An amount typed in: "15000000", "15m", "£15.5M", "500k", "€20M" (pounds; other currencies'
## signs are only dropped). -1 when it isn't one; 0 for empty.
static func parse_money(text: String) -> int:
	var s := text.strip_edges().to_lower().replace(",", "").replace("£", "").replace("€", "").replace("$", "").replace(" ", "")
	if s == "":
		return 0
	var mult := 1.0
	if s.ends_with("m"):
		mult = 1000000.0
		s = s.trim_suffix("m")
	elif s.ends_with("k"):
		mult = 1000.0
		s = s.trim_suffix("k")
	if not s.is_valid_float():
		return -1
	return maxi(int(round(s.to_float() * mult)), 0)


static func money(v: int) -> String:
	var cur := currency()
	var x := v * float(cur[1])
	if absf(x) >= 1000000.0:
		return "%s%.1fM" % [cur[0], x / 1000000.0]
	if absf(x) < 1000.0:
		return "%s%d" % [cur[0], int(x)]
	return "%s%dK" % [cur[0], int(x / 1000.0)]


static func window_open(day: int) -> bool:
	for w in WINDOWS:
		if day >= int(w[0]) and day <= int(w[1]):
			return true
	return false


## "TRANSFER WINDOW OPEN UNTIL SAT 22 AUG" / "OPENS SAT 2 JAN" / "CLOSED UNTIL NEXT SEASON".
static func window_text(c: C26Career) -> String:
	var day := int(c.season.s.day)
	for w in WINDOWS:
		if day >= int(w[0]) and day <= int(w[1]):
			return "TRANSFER WINDOW OPEN UNTIL " + C26Calendar.text(c.season.s, int(w[1]))
	for w in WINDOWS:
		if day < int(w[0]):
			return "TRANSFER WINDOW OPENS " + C26Calendar.text(c.season.s, int(w[0]))
	return "TRANSFER WINDOW CLOSED UNTIL NEXT SEASON"


## A club's squad as the career has it (its own changes, else the pack's).
static func squad(c: C26Career, id: String) -> Dictionary:
	if c.squads.has(id):
		return c.squads[id]
	var sq: Dictionary = _pack_squads(c).get(id, {})
	if sq.is_empty() and (bool(c.clubs.get(id, {}).get("foreign", false)) or C26Abroad.has(c, id)):
		return C26Abroad.squad(c, id)   # a club from abroad
	return sq


static var _pack_cache := {}
static var _pack_cache_id := ""
static func _pack_squads(c: C26Career) -> Dictionary:
	var key := "%s|%d|%s" % [c.pack_id, Teams.changes, Settings.get_value("teams", "career_edits")]   # another country's have your edits in them
	if _pack_cache_id != key:
		_pack_cache = C26Squads.load_squads(c.pack_id)
		_pack_cache_id = key
	return _pack_cache


## Every club's squad (the career's changes over the pack's), for the match: injured players
## left out (match_squad).
static func all_squads(c: C26Career) -> Dictionary:
	var out := _pack_squads(c).duplicate()
	for id in c.squads:
		out[id] = c.squads[id]
	for id in c.clubs:   # clubs from abroad in this season's European competitions
		if bool(c.clubs[id].get("foreign", false)) and not out.has(id):
			out[id] = squad(c, id)
	for id in out.keys():
		if id != c.club or not c.unavailable(id).is_empty():
			out[id] = match_squad(c, id)
	return out


## all_squads with one club only, for what needs no other (30 Dec: every club's side was picked for each home match at a ground that had
## been built on, and a day in the tenth season took seconds).
static func one_squad(c: C26Career, id: String) -> Dictionary:
	var sq := match_squad(c, id)
	return {id: sq} if not sq.is_empty() else {}


## A club's squad for a match: each injured first-eleven player swaps shirt and role with the
## best fit substitute (his position first, then by value), so he sits out (v2, injuries).
static func match_squad(c: C26Career, id: String) -> Dictionary:
	var sq := squad(c, id)
	var out: Dictionary = c.unavailable(id)   # injured and suspended (7 Dec)
	if id != c.club and not sq.is_empty():
		return best_eleven(sq, out)   # computer clubs pick their best (13 Dec)
	if out.is_empty() or sq.is_empty():
		return sq
	sq = sq.duplicate(true)
	var players: Array = sq.players
	for i in players.size():
		var p: Dictionary = players[i]
		if int(p.shirt) < 1 or int(p.shirt) > 11 or not out.has(String(p.name)):
			continue
		var best := -1
		var best_v := -1
		for k in players.size():
			var q: Dictionary = players[k]
			if int(q.shirt) >= 1 and int(q.shirt) <= 11 or out.has(String(q.name)):
				continue
			var v := value(q) + (1000000000 if int(q.position) == int(p.position) else 0)
			if v > best_v:
				best_v = v
				best = k
		if best >= 0:
			var q: Dictionary = players[best]
			var shirt := int(p.shirt)
			var role := int(p.role)
			p.shirt = int(q.shirt)
			p.role = int(q.role)
			q.shirt = shirt
			q.role = role
	return sq


## A computer club's team for a match (owner, 13 Dec: "the higher rated players play the matches
## unless injured and need to play in their correct position"): each starting slot keeps its
## position (keeper, defender, midfielder, forward: the slot's player in the squad as given), and
## each position's slots go to the best available players of that position by PlayerRating
## (out: injured and suspended). A starter still among the best keeps his own slot; the others
## swap shirt and role with the players coming in. A position short of players takes the best
## of the rest. A copy: the club's squad isn't changed. v2's rule.
static func best_eleven(sq: Dictionary, out: Dictionary) -> Dictionary:
	sq = sq.duplicate(true)
	var players: Array = sq.players
	var slots := []          # indices of the starters, by shirt 1-11
	for i in players.size():
		if int(players[i].shirt) >= 1 and int(players[i].shirt) <= 11:
			slots.append(i)
	if slots.size() != 11:
		return sq
	# One keeper (19 Dec: a squad short of players had two in its eleven): the spare one's place goes to the best outfield
	# player not in it.
	var keepers := slots.filter(func(i): return int(players[i].position) == 0)
	keepers.sort_custom(func(a, b): return PlayerRating.of_dict(players[a]) > PlayerRating.of_dict(players[b]))
	for spare in keepers.slice(1):
		var pick := -1
		for i in players.size():
			if int(players[i].shirt) > 11 and int(players[i].position) != 0 and (pick < 0 or PlayerRating.of_dict(players[i]) > PlayerRating.of_dict(players[pick])):
				pick = i
		if pick >= 0:
			var was := [players[pick].shirt, players[pick].role]
			players[pick].shirt = players[spare].shirt
			players[pick].role = players[spare].role
			players[spare].shirt = was[0]
			players[spare].role = was[1]
			slots[slots.find(spare)] = pick
	if keepers.is_empty():
		var pick := -1
		var place := 0
		for i in players.size():
			if int(players[i].position) == 0 and not out.has(String(players[i].name)) and (pick < 0 or PlayerRating.of_dict(players[i]) > PlayerRating.of_dict(players[pick])):
				pick = i
		for k in slots.size():
			if int(players[slots[k]].shirt) == 1:
				place = k
		if pick >= 0:
			var was := [players[pick].shirt, players[pick].role]
			players[pick].shirt = players[slots[place]].shirt
			players[pick].role = players[slots[place]].role
			players[slots[place]].shirt = was[0]
			players[slots[place]].role = was[1]
			slots[place] = pick
	var rating := {}
	for i in players.size():
		rating[i] = PlayerRating.of_dict(players[i]) if not out.has(String(players[i].name)) else -1
	var chosen := {}         # slot index (into slots) -> player index
	var used := {}
	for pos in [0, 1, 2, 3]:
		var want := []       # slots of this position
		for k in slots.size():
			if int(players[slots[k]].position) == pos:
				want.append(k)
		var pool := []
		for i in players.size():
			if int(players[i].position) == pos and int(rating[i]) >= 0:
				pool.append(i)
		pool.sort_custom(func(a, b): return int(rating[a]) > int(rating[b]) or (int(rating[a]) == int(rating[b]) and a < b))
		var best: Array = pool.slice(0, want.size())
		var free := []
		for k in want:   # starters among the best keep their slots
			if best.has(slots[k]):
				chosen[k] = slots[k]
				used[slots[k]] = true
			else:
				free.append(k)
		for i in best:
			if not used.has(i) and not free.is_empty():
				chosen[free.pop_front()] = i
				used[i] = true
	# Slots still empty (a position short of fit players): the best of the rest.
	for k in slots.size():
		if chosen.has(k):
			continue
		var pick := -1
		for i in players.size():
			if not used.has(i) and int(rating[i]) >= 0 and (pick < 0 or int(rating[i]) > int(rating[pick])) and (int(players[i].position) == 0) == (int(players[slots[k]].position) == 0):
				pick = i
		if pick < 0:
			pick = slots[k]  # nobody fit: he plays
		chosen[k] = pick
		used[pick] = true
	# Swap shirts and roles: each slot's new player takes it; a starter left out takes the
	# shirt of one of the players who came in.
	var freed := []   # [shirt, role] of the incoming players' old places
	for k in slots.size():
		var i: int = chosen[k]
		if int(players[i].shirt) > 11:   # came in from the bench
			freed.append([int(players[i].shirt), int(players[i].role)])
	var shirts := []
	for k in slots.size():
		shirts.append([int(players[slots[k]].shirt), int(players[slots[k]].role)])
	var left_out := []
	for k in slots.size():
		if not used.has(slots[k]):
			left_out.append(slots[k])
	for k in slots.size():
		var i: int = chosen[k]
		players[i].shirt = shirts[k][0]
		players[i].role = shirts[k][1]
	for n in left_out.size():
		var i: int = left_out[n]
		players[i].shirt = int(freed[n][0]) if n < freed.size() else 40 + n
		players[i].role = int(freed[n][1]) if n < freed.size() else 0
	return seat(sq)


## The eleven put into the places of the tactic that suit them (BestLineup.reseat; changes sq's
## shirts). The squads were made with shirts 2-5 for defenders, but the tactic files have a
## midfielder at 4, so some played in another line (18 Dec, as the owner found with Kanna).
static func seat(sq: Dictionary) -> Dictionary:
	if sq.is_empty() or not Settings.get_value("match", "best_eleven"):
		return sq
	var t := C26Squads.to_team(sq)
	BestLineup.reseat(t)
	for i in mini(sq.players.size(), t.players.size()):
		sq.players[i].shirt = t.players[i].shirt
	return sq


static func _own(c: C26Career, id: String) -> Dictionary:
	if not c.squads.has(id):
		c.squads[id] = squad(c, id).duplicate(true)
	return c.squads[id]


static func squad_value(sq: Dictionary) -> int:
	var v := 0
	for p in sq.get("players", []):
		v += value(p)
	return v


static func starting_budget(c: C26Career) -> int:
	return start_money(squad_value(squad(c, c.club)), _tier_of(c, c.club) if C26Pyramid.amateur(c, c.club) else 1)


## A fifth of the squad's value; a tenth in the Non-League Premier, where no fees are paid. SMALL_START at least for a club that
## pays the full least wage (WAGE_MIN): what the sponsors leave of a small squad's wages, about £110,000 a season (20 Dec: the
## smallest clubs abroad began with £50,000 and were in debt by the spring).
const SMALL_START := 130000
static func start_money(worth: int, tier: int) -> int:
	return maxi(int(worth / (10000 if tier == C26Pyramid.FIRST else 5000)) * 1000, SMALL_START if tier < C26Pyramid.FIRST else 0)


## factor: what his contract makes of it (C26Contracts.factor).
static func asking(p: Dictionary, factor := 1.0) -> int:
	var first := int(p.shirt) >= 1 and int(p.shirt) <= 11
	return int(value(p) * (1.5 if first else 1.1) * factor / 1000) * 1000


## A club's budget (the player's club: C26Career.budget).
static func budget_of(c: C26Career, id: String) -> int:
	if id == c.club:
		return c.budget
	if not c.budgets.has(id):
		c.budgets[id] = start_money(squad_value(squad(c, id)), _tier_of(c, id) if C26Pyramid.amateur(c, id) else 1)
	return int(c.budgets[id])


## kind: what it is for, for the club's accounts (C26Books).
static func add_budget(c: C26Career, id: String, amount: int, kind := "other") -> void:
	C26Books.note(c, id, kind, amount)
	if id == c.club:
		c.budget += amount
	elif id != "":
		c.budgets[id] = budget_of(c, id) + amount


## The club's three best first-eleven players (indices), by PlayerRating.
static func stars(sq: Dictionary) -> Array:
	var xi := []
	var players: Array = sq.get("players", [])
	for i in players.size():
		if int(players[i].shirt) >= 1 and int(players[i].shirt) <= 11:
			xi.append(i)
	xi.sort_custom(func(a, b): return PlayerRating.of_dict(players[a]) > PlayerRating.of_dict(players[b]))
	return xi.slice(0, 3)


## v2 (owner, 19 Dec: "not sure they would sell Muriani, Millich if playing well, some of their best players"; a computer
## Munich Red had sold nine regulars in four seasons, three of them to German clubs): a club keeps a first-team player who
## isn't keen to go (C26Moves.keen) if he's one of its KEY best and rated C26Moves.STAR or more, whoever asks (but
## C26Moves.SUPERCLUB for a SUPERSTAR), and any other starter from a club clearly weaker than itself.
const KEY := 5

static func keeps(c: C26Career, club: String, p: Dictionary, to: String) -> bool:
	if int(p.shirt) < 1 or int(p.shirt) > 11:
		return false
	var rating := PlayerRating.of_dict(p)
	var weaker := C26Abroad.strength(c, to) < C26Abroad.strength(c, club) * C26Moves.STRONG
	var star := rating >= C26Moves.STAR and not (rating >= C26Moves.SUPERSTAR and c.name_of(to) == C26Moves.SUPERCLUB)
	if star:
		var better := 0
		for q in squad(c, club).get("players", []):
			better += int(int(q.shirt) >= 1 and int(q.shirt) <= 11 and PlayerRating.of_dict(q) > rating)
		star = better < KEY
	return (star or weaker) and not C26Moves.keen(c, club, p)


## What a club says about one of its players: {for_sale, reason, asking, star}.
static func stance(c: C26Career, club: String, index: int) -> Dictionary:
	var sq := squad(c, club)
	var players: Array = sq.get("players", [])
	if index < 0 or index >= players.size():
		return {"for_sale": false, "reason": "NO SUCH PLAYER", "asking": 0, "star": false}
	var p: Dictionary = players[index]
	var first := int(p.shirt) >= 1 and int(p.shirt) <= 11
	var star := index in stars(sq)
	var price := int(asking(p, C26Contracts.factor(c, club, p)) * (1.3 if star else 1.0) / 1000) * 1000
	var needy := C26Boards.must_sell(c, club)
	if needy:
		price = int(price * C26Boards.SALE / 1000) * 1000
	var out := {"for_sale": true, "reason": "", "asking": price, "star": star}
	if C26Moves.on_loan(p):
		out.for_sale = false
		out.reason = "ON LOAN FROM %s" % c.name_of(String(p.loan.from))
	elif settled(c, p):
		out.for_sale = false
		out.reason = settled_text(c, club, p)
	elif players.size() <= MIN_SQUAD:
		out.for_sale = false
		out.reason = "THEIR SQUAD IS TOO SMALL TO SELL"
	elif first and (hash("stance:%s:%s" % [club, c.season.s.label]) & 0x7fffffff) % 5 == 0:
		out.for_sale = false
		out.reason = "%s AREN'T SELLING THEIR FIRST TEAM THIS SEASON" % c.name_of(club)
		out.soft = true
	elif star and C26Abroad.strength(c, club) > C26Abroad.strength(c, c.club):
		out.for_sale = false
		out.reason = "A KEY PLAYER: %s WON'T SELL HIM TO A SMALLER CLUB" % c.name_of(club)
		out.soft = true
	elif c.club != "" and C26Moves.rival_sale(c, club, c.club, p) != "":
		out.for_sale = false
		out.reason = C26Moves.rival_sale(c, club, c.club, p)
	elif c.club != "" and keeps(c, club, p, c.club):
		out.for_sale = false
		out.reason = "HE'S PLAYING WELL: %s WON'T SELL HIM" % c.name_of(club)
		out.soft = true
	elif C26Contracts.january_refusal(c, club, p) != "":
		out.for_sale = false
		out.reason = C26Contracts.january_refusal(c, club, p)
	if needy and out.get("soft", false):   # the board want the money
		out.for_sale = true
		out.reason = ""
		out.soft = false
	if out.get("soft", false) and not c.answers.is_empty():   # asked, and they said they'd talk (C26Approach)
		var said := C26Approach.answer(c, club, String(p.name))
		if int(said.get("wanted", 0)) > 0:
			out.for_sale = true
			out.reason = ""
			out.asking = int(said.wanted)
	return out


## v2 (owner, 19 Dec; Brian Marranden had three new clubs in one January): a player is bought once a
## season at most. Whether he has been in this one ("moved", the season he was last bought in).
## The owner, 20 Dec: "a player that has just joined a new club will not want to talk or go to another club": one bought in
## January stays until the next January too ("moved_jan"), not only to the summer.
static func settled(c: C26Career, p: Dictionary) -> bool:
	var moved := String(p.get("moved", ""))
	if moved == String(c.season.s.label):
		return true
	return bool(p.get("moved_jan", false)) and moved == "%d/%02d" % [c.year - 1, c.year % 100] and window_of(int(c.season.s.day)) != 1


## When he joined, for settled(): p is the joining club's copy.
static func joined(c: C26Career, p: Dictionary) -> void:
	p.moved = String(c.season.s.label)
	p.moved_jan = window_of(int(c.season.s.day)) == 1


## Why he isn't going anywhere yet, for his page.
static func settled_text(c: C26Career, club: String, p: Dictionary) -> String:
	var when := "THIS SEASON" if String(p.get("moved", "")) == String(c.season.s.label) else "LAST JANUARY"
	return "HE ONLY JOINED %s %s AND WON'T TALK ABOUT LEAVING" % [c.name_of(club), when]


## The lowest bid the club takes for the player: 80-100% of its asking price.
static func minimum(c: C26Career, club: String, index: int, ask: int) -> int:
	var p: Dictionary = squad(c, club).players[index]
	var h := hash("min:%s:%s:%s" % [club, String(p.name), c.season.s.label]) & 0x7fffffff
	return int(ask * (0.8 + 0.2 * (h % 1000) / 999.0) / 1000) * 1000


## A bid for a player. {ok, error, fee, name, wanted}: ok when the club took it (the player is
## bought), else error says why and wanted is the price they'd take (0: not for sale).
## v2 (owner, 13 Dec): "you can't keep bidding, as the team, agent or player will get annoyed":
## after PATIENCE turned-down bids for a player in a window the club won't talk about him again
## until the next window; and "the 2 clubs might agree on the sale, but the player might not agree
## on wages or something else": once the fee is agreed the player decides (player_says).
## years: the contract you offer him (C26Contracts.term_*), -1 the one he'd sign.
static func bid(c: C26Career, club: String, index: int, fee: int, years := -1) -> Dictionary:
	var st := stance(c, club, index)
	if not st.for_sale:
		return {"ok": false, "error": st.reason, "wanted": 0}
	var p: Dictionary = squad(c, club).players[index]
	if years > 0 and C26Contracts.has(c) and C26Contracts.term_refusal(c, p, c.club, years) != "":
		return {"ok": false, "error": C26Contracts.term_refusal(c, p, c.club, years), "wanted": 0}
	var key := _talk_key(c, club, String(p.name))
	if int(c.talks.get(key, 0)) >= PATIENCE:
		return {"ok": false, "error": "%s HAVE BROKEN OFF TALKS ABOUT %s UNTIL THE NEXT WINDOW" % [c.name_of(club), String(p.name).to_upper()], "wanted": 0}
	var board := C26Board.fee_refusal(c, fee)   # before the club hears of it (18 Dec)
	if board != "":
		return {"ok": false, "error": board, "wanted": 0}
	var least := minimum(c, club, index, int(st.asking))
	if fee < least:
		c.talks[key] = int(c.talks.get(key, 0)) + 1
		var left := PATIENCE - int(c.talks[key])
		var warn := "" if left > 1 else ("  (THEIR PATIENCE IS RUNNING OUT)" if left == 1 else "  (TALKS BROKEN OFF)")
		return {"ok": false, "error": "BID OF %s TURNED DOWN: THEY WANT %s%s" % [money(fee), money(int(st.asking)), warn], "wanted": int(st.asking)}
	var no := player_says(c, club, p)
	if no != "":
		return {"ok": false, "error": "FEE AGREED, BUT " + no, "wanted": 0}
	var pay := C26Contracts.wage_refusal(c, p, fee, years)
	if pay != "":
		return {"ok": false, "error": "FEE AGREED, BUT " + pay, "wanted": 0}
	return buy(c, club, index, fee, years)


const PATIENCE := 3


## A fee the club has named (C26Deals.pay_their_price): no haggling, but the board, the money and the player still have a say.
static func buy_agreed(c: C26Career, club: String, index: int, fee: int, years := -1) -> Dictionary:
	var st := stance(c, club, index)
	if not st.for_sale:
		return {"ok": false, "error": st.reason}
	var board := C26Board.fee_refusal(c, fee)
	if board != "":
		return {"ok": false, "error": board}
	var no := player_says(c, club, squad(c, club).players[index])
	if no == "":
		no = C26Contracts.wage_refusal(c, squad(c, club).players[index], fee, years)
	if no != "":
		return {"ok": false, "error": "FEE AGREED, BUT " + no}
	return buy(c, club, index, fee, years)


static func _talk_key(c: C26Career, club: String, player: String) -> String:
	var day := int(c.season.s.day)
	return "%s|%d|%s|%s" % [c.season.s.label, 0 if day < int(WINDOWS[1][0]) else 1, club, player]


static func _tier_of(c: C26Career, id: String) -> int:
	for d in c.season.s.divisions:
		if d.teams.has(id):
			return int(d.tier) if int(d.tier) > 0 else 1 + c.season.s.divisions.find(d)
	return C26Abroad.level(c, id)


## Whether the player agrees to join the player's club once the fee is agreed: "" yes, else why
## not: the move itself (C26Moves.move_refusal: the division, the club's level, his games), then one
## in eight can't agree personal terms, unless he's keen to go. Fixed for the player, the club he'd
## join and the season (asking again doesn't change his mind). v2's rule and figures.
static func player_says(c: C26Career, club: String, p: Dictionary) -> String:
	var no := C26Moves.move_refusal(c, club, c.club, p)
	if no != "":
		return no
	if C26Moves.keen(c, club, p):
		return ""   # he wants out: he'll agree terms
	if (hash("terms:%s:%s:%s" % [c.club, String(p.name), c.season.s.label]) & 0x7fffffff) % 8 == 0:
		return "%s COULDN'T AGREE PERSONAL TERMS (WAGES)" % String(p.name).to_upper()
	return ""


## Computer clubs trading among themselves (v2; owner's list, 5 Dec: "computer clubs buying and
## selling among themselves"; Settings teams/computer_transfers). On each window day, each club
## but the player's goes shopping with chance BUY_CHANCE: it looks for a player in the same
## position as its weakest first-eleven player (by PlayerRating) who is at least BUY_GAIN better,
## whose club will sell him to it (the stance() rules: squad above MIN_SQUAD, the club's
## first-eleven policy, stars not sold to smaller clubs) and whose asking price is within
## BUY_SHARE of its budget, the best gain for the money. He takes the weak player's shirt and
## role; the weak player goes to the bench. A squad over KEEP players then lets its weakest
## outfield substitute go to the club with the fewest players that can pay 90% of his value
## (else nobody). Clubs pay the asking price. Draws from a generator seeded by the season, day
## and career, so a career plays the same from a save. The player's club is never involved:
## computer clubs don't bid for its players (that needs offers on screen).
const BUY_CHANCE := 0.15
const BUY_GAIN := 3
## 19 Dec: a club with a starter HOLE under its eleven's average looks harder for a better one (Munich Red, with £183M, played a 74
## in Hano's place).
## v2 (owner, 19 Dec: "big clubs normally buy the best rated players, Madrid White normally buys the best in the world"; a
## computer Madrid White had £577M unspent and bought £90K youngsters): a club whose eleven averages GREAT buys the best
## rated it can afford who'd come, in any position he'd improve by GREAT_GAIN, up to GREAT_DEALS a season of C26Moves.STAR
## or more; to GREAT_AGE years old. Other clubs look for value in their weakest place.
const GREAT := 83.5
const GREAT_GAIN := 2
const GREAT_DEALS := 3
const GREAT_AGE := 30
const BUY_HOLE := 0.5
const HOLE := 7
const BUY_SHARE := 0.7
const KEEP := 26

static func computer_transfers_on() -> bool:
	return bool(Settings.get_value("teams", "computer_transfers"))


## The day's computer deals (none outside a window). Returns the transfers made.
static func computer_deals(c: C26Career) -> Array:
	var day := int(c.season.s.day)
	if not window_open(day) or not computer_transfers_on():
		return []
	var r := RandomNumberGenerator.new()
	r.seed = hash("deals:%s:%d:%d" % [c.season.s.label, day, c.rng.seed])
	var ids := []
	for d in c.season.s.divisions:
		for id in d.teams:
			if id != c.club and not squad(c, id).get("players", []).is_empty():
				ids.append(id)
	# Clubs abroad (C26Abroad): some sell to the career's clubs today, some buy from them.
	var net := int(c.abroad.get("net", 0))
	var sellers := C26Abroad.sample(c, C26Abroad.SELLERS, r) if net < C26Abroad.NET else []
	var buyers := C26Abroad.sample(c, C26Abroad.BUYERS, r) if net > -C26Abroad.NET else []
	# The market today: every player at the clubs, with his rating and the club's terms.
	var pool := []
	for id in ids + sellers:
		var sq := squad(c, id)
		var players: Array = sq.players
		if players.size() <= MIN_SQUAD:
			continue
		var top := stars(sq)
		var closed := (hash("stance:%s:%s" % [id, c.season.s.label]) & 0x7fffffff) % 5 == 0
		var keepers := players.filter(func(q): return int(q.position) == 0).size()
		for i in players.size():
			var p: Dictionary = players[i]
			if int(p.position) == 0 and keepers < 2:
				continue   # never a club's last keeper
			var first := int(p.shirt) >= 1 and int(p.shirt) <= 11
			if (first and closed) or C26Moves.on_loan(p) or settled(c, p) or C26Contracts.january_refusal(c, id, p) != "":
				continue
			var star := i in top
			pool.append({"club": id, "abroad": sellers.has(id), "name": String(p.name), "player": p, "position": int(p.position), "rating": PlayerRating.of_dict(p),
				"star": star, "asking": int(asking(p, C26Contracts.factor(c, id, p)) * (1.3 if star else 1.0) / 1000) * 1000})
	var touched := {}   # clubs whose squads changed today: their entries in the pool are stale
	var out := []
	ids = ids.filter(func(id): return not C26Pyramid.amateur(c, id))   # part-timers' clubs sell, but pay no fees
	for k in range(ids.size() - 1, 0, -1):   # a fair order each day
		var j := r.randi_range(0, k)
		var t = ids[k]
		ids[k] = ids[j]
		ids[j] = t
	for id in ids + buyers:
		var luck := r.randf()
		if luck >= BUY_HOLE or touched.has(id):
			continue
		if buyers.has(id) and int(c.abroad.get("net", 0)) <= -C26Abroad.NET:
			continue
		var sq := squad(c, id)
		if sq.players.size() >= MAX_SQUAD:
			continue
		var level := C26Moves.eleven_average(sq)
		if level >= GREAT:
			var got := _great_deal(c, id, sq, pool, touched, buyers.has(id))
			if not got.is_empty():
				out.append(got)
				touched[id] = true
				touched[got.from] = true
				var spare := _computer_release(c, id, ids) if not buyers.has(id) else {}
				if not spare.is_empty():
					out.append(spare)
					touched[spare.to] = true
				continue
		var weak := -1
		var weak_r := 1 << 30
		for i in sq.players.size():
			var p: Dictionary = sq.players[i]
			if int(p.shirt) >= 1 and int(p.shirt) <= 11:
				var pr := PlayerRating.of_dict(p)
				if pr < weak_r:
					weak_r = pr
					weak = i
		if weak < 0 or (luck >= BUY_CHANCE and weak_r > level - HOLE):
			continue
		var pos := int(sq.players[weak].position)
		var cash := budget_of(c, id) - C26Money.to_come(c, id)
		var mine := C26Abroad.strength(c, id)
		var away: bool = buyers.has(id)
		var names := {}
		for q in sq.players:
			names[String(q.name)] = true
		var best: Dictionary = {}
		var best_score := 0.0
		for e in pool:
			if e.club == id or touched.has(e.club) or e.position != pos or int(e.rating) < weak_r + BUY_GAIN:
				continue
			if e.abroad and (away or names.has(e.name) or int(c.abroad.get("net", 0)) >= C26Abroad.NET):
				continue
			if int(e.asking) > int(cash * BUY_SHARE):
				continue
			if e.star and C26Abroad.strength(c, e.club) > mine:
				continue
			var score := float(int(e.rating) - weak_r) / sqrt(maxf(float(e.asking), 100000.0))
			if score > best_score and C26Moves.move_refusal(c, e.club, id, e.player) == "" and not keeps(c, e.club, e.player, id) and C26Moves.rival_sale(c, e.club, id, e.player) == "":
				best_score = score
				best = e
		if best.is_empty():
			continue
		var deal := _computer_move(c, best.club, best.name, id, int(best.asking), weak)
		if deal.is_empty():
			continue
		out.append(deal)
		c.abroad["net"] = int(c.abroad.get("net", 0)) + int(best.abroad) - int(away)
		touched[id] = true
		touched[best.club] = true
		var bench := _computer_release(c, id, ids) if not away else {}
		if not bench.is_empty():
			out.append(bench)
			touched[bench.to] = true
	return out


## A great club's deal today (GREAT), or {}.
static func _great_deal(c: C26Career, id: String, sq: Dictionary, pool: Array, touched: Dictionary, away: bool) -> Dictionary:
	var done := 0
	for t in c.transfers:
		done += int(t.to == id and t.season == c.season.s.label and not t.has("loan") and int(t.fee) >= 15000000)
	if done >= GREAT_DEALS:
		return {}
	var weakest := {}   # position -> [rating, index] of its poorest starter
	var names := {}
	for i in sq.players.size():
		var p: Dictionary = sq.players[i]
		names[String(p.name)] = true
		if int(p.shirt) >= 1 and int(p.shirt) <= 11:
			var pr := PlayerRating.of_dict(p)
			if not weakest.has(int(p.position)) or pr < int(weakest[int(p.position)][0]):
				weakest[int(p.position)] = [pr, i]
	var cash := (budget_of(c, id) - C26Money.to_come(c, id)) * BUY_SHARE
	var net := int(c.abroad.get("net", 0))
	var best := {}
	var best_score := 0.0
	for e in pool:
		var rating := int(e.rating)
		if rating < C26Moves.STAR or e.club == id or touched.has(e.club) or names.has(e.name) or not weakest.has(e.position) or int(e.asking) > cash:
			continue
		if e.abroad and (away or net >= C26Abroad.NET) or C26Ages.age(e.player) > GREAT_AGE:
			continue
		var gain := rating - int(weakest[e.position][0])
		var score := rating + 0.3 * gain
		if gain >= GREAT_GAIN and score > best_score and C26Moves.move_refusal(c, e.club, id, e.player) == "" and not keeps(c, e.club, e.player, id) and C26Moves.rival_sale(c, e.club, id, e.player) == "":
			best_score = score
			best = e
	if best.is_empty():
		return {}
	var deal := _computer_move(c, best.club, best.name, id, int(best.asking), int(weakest[best.position][1]))
	if not deal.is_empty():
		c.abroad["net"] = net + int(best.abroad) - int(away)
	return deal


## v2 (NOTES list: "computer clubs bidding for the player's own players"; Settings
## teams/computer_bids): on each window day, after the computer clubs' own deals, each computer
## club in the career's divisions may (OFFER_CHANCE) bid for one of the player's players: one in
## the position of its weakest first-eleven player, at least BUY_GAIN better than him, the best
## gain for the money, if the player's squad has more than MIN_SQUAD and the fee is within
## BUY_SHARE of the club's budget. The fee is his value x 1.0-1.3 (x OFFER_FIRST more for one of the
## club's first eleven; 1.5 until 19 Dec, when buying to sell on paid far too well), rounded to £100K (£10K under £1M). One offer at a time (C26Career.offers); it stands until
## the window shuts. The player accepts (the club pays, the player goes, as a computer deal) or
## turns it down (that club doesn't bid for him again this window). v2's figures, unverified.
const OFFER_CHANCE := 0.04
const OFFER_FIRST := 1.15


static func computer_bids_on() -> bool:
	return bool(Settings.get_value("teams", "computer_bids"))


## The day's offer for one of the player's players, or {} (also kept in c.offers).
static func make_offer(c: C26Career) -> Dictionary:
	var day := int(c.season.s.day)
	c.offers = c.offers.filter(func(o): return String(o.season) == String(c.season.s.label) and window_open(day))
	if c.club == "" or not window_open(day) or not computer_bids_on() or not c.offers.is_empty():
		return {}
	var mine := squad(c, c.club)
	var players: Array = mine.get("players", [])
	if players.size() <= MIN_SQUAD:
		return {}
	var r := RandomNumberGenerator.new()
	r.seed = hash("offers:%s:%d:%d" % [c.season.s.label, day, c.rng.seed])
	var refused: Array = c.refused.get(c.season.s.label + ":" + str(window_of(day)), [])
	var clubs := []
	for d in c.season.s.divisions:
		clubs.append_array(d.teams)
	var abroad := C26Abroad.sample(c, C26Abroad.BIDDERS, r)
	clubs = abroad + clubs if r.randf() < C26Abroad.BID_FIRST else clubs + abroad
	for id in clubs:
		if id == c.club or r.randf() >= OFFER_CHANCE * (0.5 if C26Contracts.has(c) and window_of(day) == 1 else 1.0) or C26Pyramid.amateur(c, id):
			continue
		var sq := squad(c, id)
		var weak := -1
		var weak_r := 1 << 30
		for i in (sq.get("players", []) as Array).size():
			var p: Dictionary = sq.players[i]
			if int(p.shirt) >= 1 and int(p.shirt) <= 11 and PlayerRating.of_dict(p) < weak_r:
				weak_r = PlayerRating.of_dict(p)
				weak = i
		if weak < 0 or sq.players.size() >= MAX_SQUAD:
			continue
		var cash := budget_of(c, id) - C26Money.to_come(c, id)
		var best := {}
		var best_score := 0.0
		var watched := C26Deals.watched_by(c, id, players)   # 20 Dec: only the one it's been watching (C26Deals.watch_list)
		for p in players:
			if String(p.name) != watched or ("%s>%s" % [id, p.name]) in refused or not C26Deals.listing(c, String(p.name)).is_empty() or only_keeper(c, String(p.name)) or C26Deals.is_kept(c, String(p.name)):
				continue
			var pr := PlayerRating.of_dict(p)
			if pr < weak_r + BUY_GAIN:
				continue
			var first := int(p.shirt) >= 1 and int(p.shirt) <= 11
			var worth := value(p) * r.randf_range(1.0, 1.3) * (OFFER_FIRST if first else 1.0) * C26Contracts.factor(c, c.club, p)
			var step := 100000 if worth >= 1000000.0 else (10000 if worth >= 50000.0 or not C26Contracts.has(c) else 1000)
			var fee := int(worth / step) * step
			if fee > int(cash * BUY_SHARE) or fee <= 0:
				continue
			var score := float(pr - weak_r) / sqrt(float(fee))
			if score > best_score and C26Moves.move_refusal(c, c.club, id, p) == "" and C26Moves.rival_sale(c, c.club, id, p) == "":
				best_score = score
				best = {"season": c.season.s.label, "day": day, "club": id, "player": String(p.name), "fee": fee, "replace": weak}
		if not best.is_empty():
			c.offers.append(best)
			return best
	return {}


## 0 the summer window, 1 January's (WINDOWS), -1 shut.
static func window_of(day: int) -> int:
	for w in WINDOWS.size():
		if day >= int(WINDOWS[w][0]) and day <= int(WINDOWS[w][1]):
			return w
	return -1


## The player's answer to the standing offer: accepted, the deal (or {} if it can't be done now);
## turned down, {}.
static func answer_offer(c: C26Career, accept: bool) -> Dictionary:
	if c.offers.is_empty() or (accept and only_keeper(c, String(c.offers[0].player))):
		return {}
	var o: Dictionary = c.offers.pop_front()
	if o.get("listed", false):
		return C26Deals.answer(c, o, accept)
	if not accept:
		var key: String = c.season.s.label + ":" + str(window_of(int(c.season.s.day)))
		var list: Array = c.refused.get(key, [])
		list.append("%s>%s" % [o.club, o.player])
		c.refused[key] = list
		return {}
	return _computer_move(c, c.club, String(o.player), String(o.club), int(o.fee), int(o.replace))


## Whether he's your only goalkeeper: he can't be sold, listed or lent, as he can't be released (C26Contracts.release). 21 Dec,
## the second long test: a club had none for six seasons.
const ONLY_KEEPER := "HE'S YOUR ONLY GOALKEEPER"
static func only_keeper(c: C26Career, name: String) -> bool:
	var keepers: Array = squad(c, c.club).get("players", []).filter(func(p): return int(p.position) == 0 and not C26Moves.on_loan(p))
	return keepers.size() == 1 and String(keepers[0].name) == name


## Moves the named player from seller to buyer for fee. replace: the buyer's first-eleven player
## he replaces (-1: he joins the bench). The transfer entry, or {}.
static func _computer_move(c: C26Career, seller_id: String, name: String, buyer_id: String, fee: int, replace := -1) -> Dictionary:
	var seller := _own(c, seller_id)
	var buyer := _own(c, buyer_id)
	var index := -1
	for i in seller.players.size():
		if String(seller.players[i].name) == name:
			index = i
	if index < 0 or seller.players.size() <= MIN_SQUAD or buyer.players.size() >= MAX_SQUAD:
		return {}
	var p: Dictionary = seller.players[index]
	if C26Moves.on_loan(p) or settled(c, p):
		return {}
	seller.players.remove_at(index)
	_fill_gap(seller, p)
	p = p.duplicate(true)
	joined(c, p)
	C26Moves.left_club(c, p, seller_id)
	C26Contracts.signed(c, p, buyer_id)
	if replace >= 0 and replace < buyer.players.size():
		var w: Dictionary = buyer.players[replace]
		p.shirt = int(w.shirt)
		p.role = int(w.role)
		w.shirt = _free_shirt(buyer)
		w.role = 1 if int(w.position) == 0 else 0
	else:
		p.shirt = _free_shirt(buyer)
		p.role = 1 if int(p.position) == 0 else 0
	p.name = own_name(buyer, String(p.name))
	buyer.players.append(p)
	add_budget(c, buyer_id, -fee, "buys")
	add_budget(c, seller_id, fee, "sales")
	_restrength(c, seller_id)
	_restrength(c, buyer_id)
	var deal := {"season": c.season.s.label, "day": int(c.season.s.day), "player": p.name, "from": seller_id, "to": buyer_id, "fee": fee}
	c.transfers.append(deal)
	return deal


## A squad over KEEP players lets its weakest outfield substitute go (see computer_deals).
static func _computer_release(c: C26Career, id: String, ids: Array) -> Dictionary:
	var sq := squad(c, id)
	if sq.players.size() <= KEEP:
		return {}
	var low := -1
	var low_r := 1 << 30
	for i in sq.players.size():
		var p: Dictionary = sq.players[i]
		if int(p.shirt) > 11 and int(p.position) != 0 and not settled(c, p) and not C26Moves.on_loan(p):
			var pr := PlayerRating.of_dict(p)
			if pr < low_r:
				low_r = pr
				low = i
	if low < 0:
		return {}
	var p: Dictionary = sq.players[low]
	var fee := int(value(p) * 0.9 * C26Contracts.factor(c, id, p) / 1000) * 1000
	var to := ""
	var fewest := MAX_SQUAD
	for other in ids:
		if other == id:
			continue
		var n: int = squad(c, other).players.size()
		if n < fewest and budget_of(c, other) >= fee and C26Moves.rival_sale(c, id, other, p) == "" and C26Moves.old_rival(c, other, p) == "":
			fewest = n
			to = other
	if to == "":
		return {}
	return _computer_move(c, id, String(p.name), to, fee)


## Cup prize money (v2 figures, millions): English Cup winner 5, runner-up 2.5, losing semi-finalists
## 1; English League Cup 2, 1, 0.5. {club id -> amount}.
## share: what another country's cups pay of that (C26Money.cup_share).
static func cup_prize(cups: Dictionary, share := 1.0) -> Dictionary:
	var out := C26Europe.prizes(cups)   # v2: the European competitions (13 Dec)
	var prizes := {"FA": [5000000, 2500000, 1000000], "EFL": [2000000, 1000000, 500000], "CUP": [5000000, 2500000, 1000000], "LC": [2000000, 1000000, 500000]}   # CUP, LC: another country's (C26World)
	for id in prizes:
		if not cups.has(id) or cups[id].rounds.is_empty():
			continue
		if id in ["CUP", "LC"]:
			prizes[id] = prizes[id].map(func(x): return int(x * share / 1000) * 1000)
		var rounds: Array = cups[id].rounds
		var final_tie: Dictionary = rounds[-1].ties[0] if not rounds[-1].ties.is_empty() else {}
		var w := String(final_tie.get("winner", ""))
		if w == "":
			continue
		out[w] = out.get(w, 0) + int(prizes[id][0])
		var loser := String(final_tie.b if w == final_tie.a else final_tie.a)
		out[loser] = out.get(loser, 0) + int(prizes[id][1])
		if rounds.size() >= 2:
			for t in rounds[-2].ties:
				var lost := String(t.b if t.get("winner", "") == t.a else t.a)
				if t.get("winner", "") != "":
					out[lost] = out.get(lost, 0) + int(prizes[id][2])
	return out


## Players for sale: [{club, index, player, asking, rating}] from the career's played divisions,
## position filter (-1 all, 0 G, 1 D, 2 M, 3 F), division (-1 all; after the last, the leagues abroad,
## C26Abroad.leagues, which a search of all divisions looks in too), search (part of the player's
## or the club's name, "" all), dearest first. Asking: stars' 30% included (stance()).
## filters (owner, 6 Dec: "filters to quickly find the player you want"; all optional):
##   min_rating   overall at least this (PlayerRating);
##   max_price    asking at most this (-1 any; "budget": the player's budget);
##   available    true: only players their club will sell (stance());
##   joins        true: only players who'd come to your club (C26Moves.move_refusal);
##   eleven       1: first eleven only (shirts 1-11), 2: the rest only;
##   max_age      this old or younger (0 any);
##   skills       {a skill's place in SKILLS: at least this} (owner, 20 Dec: "also search on any");
##   sort         SORTS: "dearest" (default), "cheapest", "rating", "value" (rating for the money), "name",
##                "youngest", or one of SKILLS (the best first).
## Every division with a name or a skill asked for: the leagues abroad (C26Abroad) are looked through too.
const SKILLS := ["pace", "stamina", "resilience", "aggression", "passing", "shooting", "tackling", "keeping"]
const SORTS := ["dearest", "cheapest", "rating", "value", "name", "youngest"]
## A skill as the pages show it: a defender's pace is the one he plays with (DefenderPace). -1: not known.
static func skill(p: Dictionary, k: int) -> int:
	var sk: Array = p.get("skills", [])
	if k >= sk.size():
		return -1
	return DefenderPace.of(sk, int(p.get("position", 0)), C26Ages.age(p)) + PlayerFixes.quicker(String(p.get("name", "")), int(p.get("position", 0))) if k == 0 else int(sk[k])


static func for_sale(c: C26Career, position := -1, division := -1, search := "", filters := {}) -> Array:
	var min_rating := int(filters.get("min_rating", 0))
	var max_price: int = filters.get("max_price", -1) if filters.get("max_price", -1) is int else -1
	if str(filters.get("max_price", "")) == "budget":
		max_price = C26Board.allowance(c)
	var available := bool(filters.get("available", false))
	var eleven := int(filters.get("eleven", 0))
	var joins := bool(filters.get("joins", false))
	var ends := int(filters.get("contract", 0)) if C26Contracts.has(c) else 0   # years left at most, 0 any
	var max_age := int(filters.get("max_age", 0))
	var least: Dictionary = filters.get("skills", {})
	var by := SKILLS.find(String(filters.get("sort", "")))
	var out := []
	search = search.strip_edges().to_upper()
	var divs: Array = c.season.s.divisions
	var ids := []
	for di in divs.size():
		if division < 0 or di == division:
			ids.append_array(divs[di].teams)
	var leagues := C26Abroad.leagues(c)
	for i in leagues.size():
		if division == divs.size() + i or (division < 0 and (search != "" or not least.is_empty() or by >= 0)):
			ids.append_array(leagues[i].teams)
	for id in ids:
		if id == c.club:
			continue
		var sq := squad(c, id)
		var players: Array = sq.get("players", [])
		var club_hit := search != "" and c.name_of(id).to_upper().contains(search)
		var top := stars(sq)
		var needy := C26Boards.must_sell(c, id)
		for i in players.size():
			var p: Dictionary = players[i]
			if position >= 0 and int(p.position) != position:
				continue
			if search != "" and not club_hit and not String(p.name).to_upper().contains(search):
				continue
			var first := int(p.shirt) >= 1 and int(p.shirt) <= 11
			if (eleven == 1 and not first) or (eleven == 2 and first):
				continue
			if max_age > 0 and C26Ages.age(p) > max_age:
				continue
			var sk: Array = p.get("skills", [])
			var short := false
			for k in least:
				short = short or int(k) >= sk.size() or skill(p, int(k)) < int(least[k])
			if short:
				continue
			var rating := PlayerRating.of_dict(p)
			if rating < min_rating or (ends > 0 and C26Contracts.years(c, p) > ends):
				continue
			var ask := asking(p, C26Contracts.factor(c, id, p))
			if i in top:
				ask = int(ask * 1.3 / 1000) * 1000
			if needy:
				ask = int(ask * C26Boards.SALE / 1000) * 1000
			if max_price >= 0 and ask > max_price:
				continue
			if available and not stance(c, id, i).for_sale:
				continue
			if joins and C26Moves.move_refusal(c, id, c.club, p) != "":
				continue
			out.append({"club": id, "index": i, "player": p, "asking": ask, "rating": rating})
	if by >= 0:
		var of := func(e: Dictionary) -> int: return skill(e.player, by)
		out.sort_custom(func(a, b): return of.call(a) > of.call(b) or (of.call(a) == of.call(b) and a.rating > b.rating))
		return out
	match String(filters.get("sort", "dearest")):
		"youngest":
			out.sort_custom(func(a, b): return C26Ages.age(a.player) < C26Ages.age(b.player) or (C26Ages.age(a.player) == C26Ages.age(b.player) and a.rating > b.rating))
		"cheapest":
			out.sort_custom(func(a, b): return a.asking < b.asking)
		"rating":
			out.sort_custom(func(a, b): return a.rating > b.rating or (a.rating == b.rating and a.asking < b.asking))
		"value":
			# Rating for the money: each 5 rating points worth doubling the price (v2's measure).
			out.sort_custom(func(a, b): return a.rating - 7.2 * log(maxf(a.asking, 1.0)) > b.rating - 7.2 * log(maxf(b.asking, 1.0)))
		"name":
			out.sort_custom(func(a, b): return String(a.player.name) < String(b.player.name))
		_:
			out.sort_custom(func(a, b): return a.asking > b.asking)
	return out


## Buys a player. {ok, error}.
static func buy(c: C26Career, club: String, index: int, offer := -1, years := -1) -> Dictionary:
	if not window_open(int(c.season.s.day)):
		return {"ok": false, "error": "THE TRANSFER WINDOW IS CLOSED"}
	var seller := _own(c, club)
	var mine := _own(c, c.club)
	if index < 0 or index >= seller.players.size():
		return {"ok": false, "error": "NO SUCH PLAYER"}
	var p: Dictionary = seller.players[index]
	var fee := asking(p, C26Contracts.factor(c, club, p)) if offer < 0 else offer
	if fee > c.budget:
		return {"ok": false, "error": "NOT ENOUGH MONEY (%s NEEDED)" % money(fee)}
	if mine.players.size() >= MAX_SQUAD:
		return {"ok": false, "error": "YOUR SQUAD IS FULL (%d)" % MAX_SQUAD}
	if seller.players.size() <= MIN_SQUAD:
		return {"ok": false, "error": "%s WON'T SELL: THEIR SQUAD IS TOO SMALL" % c.name_of(club)}
	seller.players.remove_at(index)
	_fill_gap(seller, p)
	p = p.duplicate(true)
	joined(c, p)
	C26Moves.left_club(c, p, club)
	C26Contracts.signed(c, p, c.club)
	C26Contracts.signed_for(c, p, c.club, years)
	p.shirt = _free_shirt(mine)
	p.role = 1 if int(p.position) == 0 else 0
	p.name = own_name(mine, String(p.name))
	mine.players.append(p)
	add_budget(c, c.club, -fee, "buys")
	add_budget(c, club, fee, "sales")
	_restrength(c, club)
	_restrength(c, c.club)
	c.transfers.append({"season": c.season.s.label, "day": int(c.season.s.day), "player": p.name, "from": club, "to": c.club, "fee": fee})
	return {"ok": true, "error": "", "fee": fee, "name": p.name}


## Sells one of the club's players. {ok, error, buyer, fee}.
static func sell(c: C26Career, index: int) -> Dictionary:
	if not window_open(int(c.season.s.day)):
		return {"ok": false, "error": "THE TRANSFER WINDOW IS CLOSED"}
	var mine := _own(c, c.club)
	if mine.players.size() <= MIN_SQUAD:
		return {"ok": false, "error": "YOUR SQUAD CAN'T GO BELOW %d" % MIN_SQUAD}
	if index < 0 or index >= mine.players.size():
		return {"ok": false, "error": "NO SUCH PLAYER"}
	var di := c.division_index()
	var p: Dictionary = mine.players[index]
	if C26Youth.is_youth(p):
		return {"ok": false, "error": C26Deals.YOUTH_FIRST}
	if C26Moves.on_loan(p):
		return {"ok": false, "error": "HE'S ON LOAN FROM %s" % c.name_of(String(p.loan.from))}
	if settled(c, p):
		return {"ok": false, "error": "HE ONLY JOINED %s: SELL HIM NEXT %s, OR LEND HIM OUT" % ["THIS SEASON" if String(p.get("moved", "")) == String(c.season.s.label) else "LAST JANUARY", "SUMMER" if not bool(p.get("moved_jan", false)) else "JANUARY"]}
	c.unhappy.erase(String(p.name))
	if only_keeper(c, String(p.name)):
		return {"ok": false, "error": ONLY_KEEPER}
	var fee := int(value(p) * 0.9 * C26Contracts.factor(c, c.club, p) / 1000) * 1000
	# The buyer: a club in the same division with room and the money (the lowest squad value),
	# else the same from the other divisions.
	var buyer := ""
	var unwilling := false
	for pass_no in 3:   # his division, the others, then abroad
		var lowest := 0x7fffffff
		var clubs := C26Abroad.clubs(c) if pass_no == 2 else []
		for dj in c.season.s.divisions.size() if pass_no < 2 else 0:
			if (pass_no == 0) == (dj == di):
				clubs.append_array(c.season.s.divisions[dj].teams)
		for id in clubs:
			if id == c.club or C26Pyramid.amateur(c, id):
				continue
			var sq := squad(c, id)
			if sq.get("players", []).is_empty() or sq.players.size() >= MAX_SQUAD or budget_of(c, id) < fee:
				continue  # no squad (none imported), full, or can't pay
			if C26Moves.rival_sale(c, c.club, id, p) != "":
				continue   # you won't, and they wouldn't ask
			if C26Moves.move_refusal(c, c.club, id, p, true) != "":
				unwilling = true
				continue
			var v := squad_value(sq)
			if v < lowest:
				lowest = v
				buyer = id
		if buyer != "":
			break
	if buyer == "" and unwilling:
		return {"ok": false, "error": "%s WON'T GO TO ANY CLUB THAT CAN PAY %s" % [String(p.name).to_upper(), money(fee)]}
	if buyer == "":
		return {"ok": false, "error": "NO CLUB CAN AFFORD HIM (%s) OR HAS ROOM" % money(fee)}
	mine.players.remove_at(index)
	_fill_gap(mine, p)
	var theirs := _own(c, buyer)
	p = p.duplicate(true)
	joined(c, p)
	C26Moves.left_club(c, p, c.club)
	C26Contracts.signed(c, p, buyer)
	p.shirt = _free_shirt(theirs)
	p.role = 1 if int(p.position) == 0 else 0
	p.name = own_name(theirs, String(p.name))
	theirs.players.append(p)
	add_budget(c, c.club, fee, "sales")
	add_budget(c, buyer, -fee, "buys")
	_restrength(c, buyer)
	_restrength(c, c.club)
	c.transfers.append({"season": c.season.s.label, "day": int(c.season.s.day), "player": p.name, "from": c.club, "to": buyer, "fee": fee})
	return {"ok": true, "error": "", "buyer": buyer, "fee": fee, "name": p.name}


## Why these two can't change places, "" if they can: an outfield player doesn't go in goal while the squad has a fit goalkeeper
## (22 Dec: the owner played Newcastle with Bellanter in goal; choosing one player and then another on SQUAD swaps them).
static func swap_refused(c: C26Career, i: int, j: int) -> String:
	var players: Array = squad(c, c.club).players
	for k in [[players[i], players[j]], [players[j], players[i]]]:
		if int(k[0].shirt) == 1 and int(k[1].position) != 0 and _fit_keeper(c) >= 0:
			return "%s ISN'T A GOALKEEPER" % String(k[1].name)
	return ""


## The best goalkeeper of yours who can play today, -1 for none.
static func _fit_keeper(c: C26Career) -> int:
	var players: Array = squad(c, c.club).get("players", [])
	var out := c.unavailable(c.club)
	var best := -1
	for i in players.size():
		if int(players[i].position) == 0 and not out.has(String(players[i].name)) and (best < 0 or PlayerRating.of_dict(players[i]) > PlayerRating.of_dict(players[best])):
			best = i
	return best


## A career saved with an outfield player in goal gets its best fit goalkeeper back there (as it's loaded). His name, "" if all was well.
static func mend_keeper(c: C26Career) -> String:
	if c.club == "":
		return ""
	var players: Array = squad(c, c.club).get("players", [])
	var keeper := _fit_keeper(c)
	for i in players.size():
		if int(players[i].shirt) == 1 and int(players[i].position) != 0 and keeper >= 0:
			swap(c, i, keeper)
			return String(squad(c, c.club).players[keeper].name)
	return ""


## Swaps two of the club's players' shirts and roles (the first eleven is shirts 1-11).
static func swap(c: C26Career, i: int, j: int) -> void:
	var mine := _own(c, c.club)
	var a: Dictionary = mine.players[i]
	var b: Dictionary = mine.players[j]
	var s := int(a.shirt)
	var r := int(a.role)
	a.shirt = int(b.shirt)
	a.role = int(b.role)
	b.shirt = s
	b.role = r
	_restrength(c, c.club)


## The line-up and tactic set on the career's TEAM & TACTICS page (`team`: made by C26Squads.to_team, so the players are in the squad's order).
static func set_team(c: C26Career, team: TeamFile.Team) -> void:
	var mine := _own(c, c.club)
	if team.players.size() != mine.players.size():
		return
	for i in team.players.size():
		mine.players[i].shirt = team.players[i].shirt
		mine.players[i].role = team.players[i].role
	mine.tactic = team.default_tactic
	_restrength(c, c.club)


## A player leaving a first-eleven place: the best substitute in the same position (else any)
## takes his shirt and role, so the eleven stays whole. A keeper only when there's no one else (21 Dec: a squad short of players
## started two or three keepers).
static func _fill_gap(sq: Dictionary, gone: Dictionary) -> void:
	var shirt := int(gone.shirt)
	if shirt < 1 or shirt > 11:
		return
	var best := -1
	var best_v := -2000000000
	for k in sq.players.size():
		var q: Dictionary = sq.players[k]
		if int(q.shirt) >= 1 and int(q.shirt) <= 11:
			continue
		var v := value(q) + (1000000000 if int(q.position) == int(gone.position) else (-1000000000 if int(q.position) == 0 else 0))
		if v > best_v:
			best_v = v
			best = k
	if best >= 0:
		sq.players[best].shirt = shirt
		sq.players[best].role = int(gone.role)


## The name he goes by at a club he joins: "... II" when it has a man of his name already (21 Dec, the long test: matches and goals
## are kept by club and name, so two O.OMARSSONs shared theirs). C26Seconds.tell_apart does the same when a career starts.
static func own_name(sq: Dictionary, name: String) -> String:
	var taken := {}
	for q in sq.players:
		taken[String(q.name)] = true
	var out := name
	var n := 2
	while taken.has(out):
		out = "%s %s" % [name, "I".repeat(n)]
		n += 1
	return out


static func _free_shirt(sq: Dictionary) -> int:
	var used := {}
	for q in sq.players:
		used[int(q.shirt)] = true
	var s := 12
	while used.has(s):
		s += 1
	return s


## After a change to a squad: a computer club picks its best eleven again (19 Dec), and the strength
## follows the eleven's skills.
static func _restrength(c: C26Career, id: String) -> void:
	c._bills.erase(id)
	if id != c.club and c.squads.has(id) and not c.squads[id].get("players", []).is_empty():
		c.squads[id] = best_eleven(c.squads[id], {})
	var sq := squad(c, id)
	if sq.is_empty():
		return
	if C26Abroad.has(c, id):
		C26Abroad.changed(c, id)
		return
	var base: Array = c.strength_base.get(id, [])
	if base.size() == 3 and not c.curve.is_empty():
		c.strength[id] = c.strength_now(float(base[1]), float(base[2]), C26Moves.eleven_average(sq))
	elif base.size() >= 2 and float(base[0]) > 0.0:
		c.strength[id] = float(base[1]) * pow(C26Squads.strength(sq) / float(base[0]), c.strength_power)
	else:
		c.strength[id] = 100.0 * pow(C26Squads.strength(sq) / C26Career.SQUAD_MID, C26Career.SQUAD_POWER)


## The club's strength now goes with its eleven as it is now; later changes count from here.
static func rebase(c: C26Career, id: String) -> void:
	var sq := squad(c, id)
	if not sq.is_empty() and c.strength.has(id):
		c.strength_base[id] = [C26Squads.strength(sq), float(c.strength[id])]


## Prize money for a finished season: by division and place (v2 figures): First Division
## 20 million + 2 million a place above the bottom; Second Division 8 + 0.5; Third Division 3 + 0.2;
## Fourth Division 1.5 + 0.1 (millions).
static func season_income(tier: int, position: int, clubs: int) -> int:
	# x2.2 with the players' values (7 Dec), so the money still goes as far.
	var base: Array = [44000000, 17600000, 6600000, 3300000, 600000, 200000]
	var step: Array = [4400000, 1100000, 440000, 220000, 30000, 12000] if not C26Money.on() else C26Money.PLACE
	var t := clampi(tier - 1, 0, 5)
	return int(base[t]) + int(step[t]) * maxi(clubs - position, 0)
