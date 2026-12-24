class_name C26Money
extends RefCounted
## v2 (owner, 19 Dec, of "wages are shown but never paid"): every club in the career's divisions pays its
## squad's wages (C26Market.wage), a week's at a time by the dates, 52 in a season, loaned players
## by the club they're at. Options "Wages" (Settings teams/wages). Every figure is v2's own.
##
##  - The season's prize money is in two parts (C26Market.season_income): a sum for the division and
##    one for each place above the bottom. With wages on, the division's sum goes on running the club
##    (staff, travel, the ground) and isn't paid in; the money for the place, and the cups', is.
##  - The top division's wages are far more than that, so its clubs also have sponsors and
##    television: SPONSORS of the wages their squad of the day the career began would earn there,
##    whatever they pay now. So a dearer squad has to win its own keep.
##  - A computer club keeps its wages back before it buys, and at most MOST_CASH each summer. It never goes below nothing (its owner makes it up). Yours can: the board let you
##    buy and build nothing until it is put right (C26Board).
##
## C26Career.wages: {weeks: paid this season, paid, sponsors: your club's sums this season}; sponsors:
## {club: pounds a week while in the top division}.

const WEEKS := 52
const SPONSORS := 0.8
const MOST_CASH := 0.25
## Prize money for each place above the bottom, by division (C26Market.season_income). Less below the Premier League since the
## sponsors, gates and television pay there too and the players cost less (19 Dec, Crawley).
const PLACE := [4400000, 600000, 130000, 60000, 14000, 6000]   # the last two the National Leagues' (C26Pyramid)
const PART_CASH := 150000    # what a part-timers' club may keep


## Your own club's owners (owner, 24 Dec: "owners should take money as they are doing it to earn a profit and take some of it out of the
## club ... it's a business"; Paris had £1.2 billion after six seasons). Each summer: PROFIT of what the season made, and SPARE of whatever
## is then over MOST_CASH of the squad's value (the other clubs' owners take all of that). What the season's sales brought in over what was
## spent on players is no profit, and is left for one summer to buy with (in the first tries they took a star's fee before he could be replaced). They always leave what next season's wages need
## and the board's low line (C26Board.low_line). Option teams/owners, with wages on. v2's own figures.
const PROFIT := 0.2
const SPARE := 0.75


## What your owners would take out if the season ended now; s: the season's accounts (C26Books.sums).
static func owners_take(c: C26Career, s: Dictionary) -> int:
	if c.club == "" or not on() or not bool(Settings.get_value("teams", "owners")):
		return 0
	var players := maxi(C26Books.players_net(s.k), 0)
	var made := int(s.made) - players
	var short := maxi((bill(c, c.club) - sponsors(c, c.club)) * WEEKS, 0)
	var least := maxi(C26Board.low_line(c), short)
	if C26Pyramid.amateur(c, c.club):
		least = maxi(least, PART_CASH)
	var share := clampi(int(maxi(made, 0) * PROFIT), 0, maxi(c.budget - least, 0))
	var most := maxi(int(C26Market.squad_value(C26Market.squad(c, c.club)) * MOST_CASH), least) + players
	return int((share + maxi(c.budget - share - most, 0) * SPARE) / 1000) * 1000


static func on() -> bool:
	return bool(Settings.get_value("teams", "wages"))


static func _tier(c: C26Career, id: String) -> int:
	return C26Market._tier_of(c, id)


static func _sum(c: C26Career, id: String, tier: int) -> int:
	var total := 0
	for p in C26Market.squad(c, id).get("players", []):
		var q: Dictionary = p.duplicate()
		q.tier = tier
		total += int(C26Market.wage(q) * float(p.loan.get("share", 1.0) if p.has("loan") else 1.0))   # a lent man: the share agreed (C26Deals)
	for l in c.loans:   # and his club the rest
		if String(l.from) != id:
			continue
		for p in C26Market.squad(c, String(l.to)).get("players", []):
			if String(p.name) == String(l.player) and p.has("loan") and float(p.loan.get("share", 1.0)) < 1.0:
				var q: Dictionary = p.duplicate()
				q.tier = tier
				total += int(C26Market.wage(q) * (1.0 - float(p.loan.share)))
	return total


## The club's wages a week. Kept until its squad or division changes (C26Market._restrength, a new season).
static func bill(c: C26Career, id: String) -> int:
	var tier := _tier(c, id)
	var e: Array = c._bills.get(id, [])
	if e.size() != 2 or int(e[0]) != tier:
		e = [tier, _sum(c, id, tier)]
		c._bills[id] = e
	return int(e[1])


## What the club's sponsors and television pay it a week.
## A club that began non-league gets at least SPONSORS of what wages usually are in its division now, or of its own if
## they're less: it has more people to pay it as it climbs (20 Dec: one that went up a division lost money every year).
static func sponsors(c: C26Career, id: String) -> int:
	var out := int(int(c.sponsors.get(id, 0)) * float(C26Market.WAGE_TIER[clampi(_tier(c, id) - 1, 0, C26Market.WAGE_TIER.size() - 1)]))
	if c.clubs.get(id, {}).has("nl") or abroad(c):
		out = maxi(out, int(mini(_usual(c, id), bill(c, id)) * SPONSORS))
	return out


## The average wages a week in a club's division, worked out once a season.
static func _usual(c: C26Career, id: String) -> int:
	for d in c.season.s.divisions:
		if d.teams.has(id):
			return usual_of(c, d)
	return 0


## The same for a division, kept with the season, so a saved career goes on with the same figure.
static func usual_of(c: C26Career, d: Dictionary) -> int:
	if not d.has("usual"):
		var total := 0
		for t in d.teams:
			total += bill(c, t)
		d.usual = int(total / maxi(d.teams.size(), 1))
	return int(d.usual)


static func new_season(c: C26Career) -> void:
	for d in c.season.s.divisions:
		usual_of(c, d)


# ---- other countries (20 Dec) ----
# They had England's prizes by division, so Welsh clubs got the Premier League's (Airbus UK: £44M for sixth place), and in
# Scotland's lower divisions the least wage (C26Market.WAGE_MIN) cost more than sponsors and prizes paid. In England the places
# of a division pay about half its clubs' yearly wages on average: so do they everywhere else now, by each division's own wages;
# and sponsors pay SPONSORS of what wages usually are there, or of the club's own if they're less (sponsors()).
const ENGLISH := [1730000, 250000, 55000, 20000]   # a club's usual weekly wages by division, December 2026


static func abroad(c: C26Career) -> bool:
	return c.pack_id.begins_with(C26World.PREFIX)


static func place_prize(c: C26Career, d: Dictionary, position: int) -> int:
	var clubs: int = d.teams.size()
	if not abroad(c):
		return prize(int(d.tier), position, clubs)
	if not on():
		return int(prize(int(d.tier), position, clubs) * _share(c, d) / 1000) * 1000
	var out := int(float(usual_of(c, d)) * WEEKS / maxi(clubs - 1, 1) / 1000) * 1000 * maxi(clubs - position, 0)
	# With no division below there's no cheaper one to go down to: the last places pay what the sponsors leave of a usual squad's
	# wages (20 Dec: in 17 of 101 careers a club near the bottom was in debt the season after, whatever it did).
	return maxi(out, int(usual_of(c, d) * (1.0 - SPONSORS) * WEEKS / 1000) * 1000) if d.get("down", []).is_empty() else out


static func _share(c: C26Career, d: Dictionary) -> float:
	return minf(float(usual_of(c, d)) / float(ENGLISH[clampi(int(d.tier) - 1, 0, ENGLISH.size() - 1)]), 1.0)


## What a country's own cups pay of the English ones' prizes.
static func cup_share(c: C26Career) -> float:
	return _share(c, c.season.s.divisions[0]) if abroad(c) else 1.0


## The sponsors' sums, once, for every club that has none yet.
static func sign_sponsors(c: C26Career) -> void:
	for id in c.clubs:
		if not c.sponsors.has(id) and not bool(c.clubs[id].get("foreign", false)) and not bool(c.clubs[id].get("minnow", false)):
			c.sponsors[id] = int(_sum(c, id, 1) * SPONSORS / 1000) * 1000


## Whole weeks of the season gone by today.
static func week(c: C26Career) -> int:
	return clampi((C26Calendar.offset(int(c.season.s.day), int(c.season.s.get("playoff_day", C26Calendar.FULL + 1)) - 1) + 7) / 7, 0, WEEKS)


## Pays every club's wages up to this week of the season.
static func pay(c: C26Career, to_week: int) -> void:
	var due := to_week - int(c.wages.get("weeks", 0))
	if due <= 0:
		return
	c.wages.weeks = to_week
	if not on():
		for d in c.season.s.divisions:
			for id in d.teams:
				C26Books.mark(c, id, to_week)
		return
	for d in c.season.s.divisions:
		for id in d.teams:
			var out := bill(c, id) * due
			var into := sponsors(c, id) * due
			C26Market.add_budget(c, id, into, "sponsors")
			C26Market.add_budget(c, id, -out, "wages")
			if id == c.club:
				c.wages.paid = int(c.wages.get("paid", 0)) + out
				c.wages.sponsors = int(c.wages.get("sponsors", 0)) + into
			elif int(c.budgets[id]) < 0:
				C26Market.add_budget(c, id, -int(c.budgets[id]), "owner_in")
			C26Books.mark(c, id, to_week)


## What a club still has to find for wages this season, the sponsors' money taken off.
static func to_come(c: C26Career, id: String) -> int:
	if not on() or id == "" or C26Abroad.has(c, id):
		return 0
	return maxi((bill(c, id) - sponsors(c, id)) * (WEEKS - int(c.wages.get("weeks", 0))), 0)


## What a computer club's owners leave in it.
static func most(c: C26Career, id: String) -> int:
	var m := int(C26Market.squad_value(C26Market.squad(c, id)) * MOST_CASH / 1000) * 1000
	return maxi(m, PART_CASH) if C26Pyramid.amateur(c, id) else m


## Each summer a computer club keeps MOST_CASH of its squad's value at most (it began with a fifth of it);
## the rest goes to its owners. Without this the best clubs had £600M after two seasons.
static func summer(c: C26Career) -> void:
	if not on():
		return
	if c.club != "":
		C26Market.add_budget(c, c.club, -owners_take(c, C26Books.sums(c, c.club)), "owner_out")
	for d in c.season.s.divisions:
		for id in d.teams:
			if id != c.club:
				var over := C26Market.budget_of(c, id) - most(c, id)
				if over > 0:
					C26Market.add_budget(c, id, -over, "owner_out")


## The league's prize for a place: all of it, or with wages on only the part for the place.
static func prize(tier: int, position: int, clubs: int) -> int:
	var all := C26Market.season_income(tier, position, clubs)
	return all - C26Market.season_income(tier, clubs, clubs) if on() else all
