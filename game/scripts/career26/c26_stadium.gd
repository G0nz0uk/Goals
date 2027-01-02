class_name C26Stadium
extends RefCounted
## v2 (owner, 18 Dec: "if you are with a small club with a small stadium capacity and generate lots of
## money ... you can upgrade your stadium and capacity, which brings in more money and louder crowd
## sounds"): the player's club can build new seats from its budget. Paid at once, open from the next
## season; one job at a time. The new seats count in the crowd (Stadiums.crowd, by Stadiums.bonus), so a
## bigger ground looks bigger (MatchView), sounds louder (CrowdAtmosphere.people_size) and earns
## gate money at every home match in any competition. The old seats' money is already in the season's
## prize money, so careers that never build are as they were. Every figure here is v2's own.
##
## C26Career.stadium: {extra: seats built and open, building: seats being built, earned: gate money
## from them this season, jobs: the ids of the jobs done in order, job: the one under way (18 Dec, for the
## ground's picture, StadiumPicture)}.

## Pounds a seat by the ground's size now, straight lines between (owner, 19 Dec: "charge bigger clubs a lot more
## per seat"): small stands are a frame and a roof, big ones have tiers, boxes and lifts. Unverified: real ones
## have cost about 11,000 to 16,000 (Anfield, Merseyside Blue, North London White).
## 24 Dec: far less at a little ground, a step or two and a roof, or the clubs that need it never could (careers of five seasons built nothing).
const SEAT_COST := [[2000, 200], [5000, 500], [10000, 1200], [20000, 3000], [30000, 5000], [45000, 8000], [60000, 11000]]
const TICKET := 30                 # pounds a seat taken, a match, from 10,000 seats; down to LOW_TICKET at 2,000
const LOW_TICKET := 12
const MOST := 90000                # no ground grows past this (none is listed over 87,000)
## Rare (owner, 19 Dec: "ground capacity improvement should be rare"; 23 Dec: "on top clubs are rare as they are already good so the
## board may not allow for a while. Smaller clubs can if they can afford"): by the seats now, up to: the seasons before the board
## agree to a first job, then between jobs. Not with the board switched off. v2's figures.
const PACE := [[12000, 0, 1], [20000, 1, 2], [40000, 2, 5], [MOST, 6, 10]]   # little ones often (owner, 23 Dec: "more easier and frequent")
const PLANS := [["corner", "FILL IN A CORNER", 0.10, 500], ["stand", "A NEW STAND", 0.25, 1000], ["rebuild", "REBUILD TWO SIDES", 0.5, 2000]]
## A ground of one level (under Stadiums.LEVELS seats) goes a side or a corner at a time (owner, 23 Dec: "some grounds don't have teirs so
## you can upgrade 1 side at a time or fill the corners in 1 at a time. all upgrades bring in more revenue").
const SIDES := [["side_w", "NEW LEFT STAND", 0.14, 200], ["side_e", "NEW RIGHT STAND", 0.14, 200], ["side_n", "NEW TOP END", 0.1, 200], ["side_s", "NEW BOTTOM END", 0.1, 200]]
const ONE_CORNER := ["corner", "FILL IN A CORNER", 0.05, 100]
## Not seats: ready at once, and the board don't make you wait. LED boards a side at a time (owner, 23 Dec: "adding LED boards 1 one side
## only as you can only afford that ... brings in more money as you are showing more advertisers"), and a heated pitch, which snow doesn't
## settle on (Stadiums.heated). Pounds a seat of the ground: the cost, then what it earns each home match. v2's figures.
const LEDS := [["led_w", "LEFT SIDE"], ["led_e", "RIGHT SIDE"], ["led_n", "TOP END"], ["led_s", "BOTTOM END"]]
const LED_COST := 12.0
const LED_EARNS := 0.25
const HEAT_COST := 25.0
const HEAT_EARNS := 0.3


## id, here and below: another club (C26Boards), "" yours. Theirs are with those of the clubs you have left.
static func _id(c: C26Career, id: String) -> String:
	return id if id != "" else c.club


static func _ground(c: C26Career, id: String) -> Dictionary:
	return c.stadium if id == "" or id == c.club else c.jobs.get("grounds", {}).get(id, {})


## The ground as it was when the career began, in seats (Stadiums; estimated if not listed).
static func base(c: C26Career, id := "") -> int:
	var club := _id(c, id)
	var g := _ground(c, id)
	var name := c.game_name(club)
	var listed := Stadiums.capacity(name) if name.to_upper() != "SCARLET STAR" or c.country() != "France" else Stadiums.RED_STAR_PARIS
	if listed > 0:   # and as big as it has had to grow (C26Pyramid._grow)
		return maxi(listed, int(c.clubs.get(club, {}).get("seats", 0)))
	if c.clubs.get(club, {}).has("nl"):   # a village ground, or the one it has had since it went up (C26Pyramid)
		return int(c.clubs[club].get("seats", Stadiums.village(name.substr(0, 19)).seats))
	if Stadiums.guess(name) > 0:
		return Stadiums.guess(name)
	# Estimated from the side's overall once, then kept: the squad changes, the ground doesn't.
	if int(g.get("base", 0)) <= 0:
		g["base"] = Stadiums.estimate(C26Squads.team_for(club, name, C26Market.one_squad(c, club)))
	return int(g.base)


static func capacity(c: C26Career, id := "") -> int:
	return base(c, id) + int(_ground(c, id).get("extra", 0))


static func building(c: C26Career, id := "") -> int:
	return int(_ground(c, id).get("building", 0))


static func seat_cost(size: int) -> int:
	var was: Array = SEAT_COST[0]
	for row in SEAT_COST:
		if size <= int(row[0]):
			if row == was:
				return int(row[1])
			return roundi(remap(size, was[0], row[0], was[1], row[1]) / 100.0) * 100
		was = row
	return int(was[1])


## [{id, text, seats, cost}] the jobs on offer now (none past MOST).
static func plans(c: C26Career, id := "") -> Array:
	var out := []
	var now := capacity(c, id)
	for p in (PLANS if now >= Stadiums.LEVELS else _one_level(c, id)):
		var seats := mini(maxi(int(roundf(now * float(p[2]) / 100.0)) * 100, int(p[3])), int((MOST - now) / 100.0) * 100)
		if seats >= 100:
			var text := String(p[1])
			if p[0] == "corner" and Stadiums.parts(c.game_name(_id(c, id)), base(c, id), jobs(c, id)).corners.size() == 4:
				text = "BUILD UP A CORNER"   # all four are there (19 Dec)
			out.append({"id": p[0], "text": text, "seats": seats, "cost": _round(seats * seat_cost(now) * _cheap(c, id), 1000), "earns": _takes(c, now + seats, int(_ground(c, id).get("extra", 0)) + seats, id) - gate(c, id)})
	return out


## The sides not done yet (all done: round again) and the next open corner.
static func _one_level(c: C26Career, id := "") -> Array:
	var done := jobs(c, id)
	var times := func(what: String) -> int: return done.count(what)
	var least: int = SIDES.map(func(p): return times.call(p[0])).min()
	var out := SIDES.filter(func(p): return times.call(p[0]) == least)
	if Stadiums.parts(c.game_name(_id(c, id)), base(c, id), done).corners.size() < 4:
		out.append(ONE_CORNER)
	return out


## [{id, text, cost, earns}] what can be fitted now: the next side's LED boards, a heated pitch.
static func extras(c: C26Career) -> Array:
	var out := []
	var now := capacity(c)
	if not _lit(c):
		for l in LEDS:
			if not l[0].get_slice("_", 1) in led(c):
				out.append({"id": l[0], "text": "LED BOARDS: %s" % l[1], "cost": _round(now * LED_COST * _cheap(c), 1000), "earns": led_earns(c)})
				break
	if not heated(c):
		out.append({"id": "heat", "text": "A HEATED PITCH", "cost": _round(now * HEAT_COST * _cheap(c), 1000), "earns": heat_earns(c)})
	return out


static func _round(x: float, to: int) -> int:
	return maxi(roundi(x / to), 1) * to


static func led_earns(c: C26Career) -> int:
	return _round(capacity(c) * LED_EARNS * local(c), 100)


static func heat_earns(c: C26Career) -> int:
	return _round(capacity(c) * HEAT_EARNS * local(c), 100)


## What building costs and brings in where the club plays, 1 or less: by what a week's wages usually are in its division against half of
## USUAL's for a ground this size (24 Dec: a German fourth-division club with 15,000 seats and £27,000 could never have built at English prices).
const USUAL := [[2000, 4000], [5000, 20000], [10000, 55000], [20000, 250000], [60000, 1730000]]
static func _cheap(c: C26Career, id := "") -> float:   # the cost falls faster than the earnings: "smaller grounds will be more easier"
	return local(c, id) * local(c, id)


static func local(c: C26Career, id := "") -> float:
	var wages := C26Money._usual(c, _id(c, id)) if C26Money.on() else 0
	if wages <= 0:
		return 1.0
	var size := base(c, id)   # not as it grows: every job must earn more, not less
	var of := float(USUAL[-1][1])
	for i in USUAL.size():
		if size <= int(USUAL[i][0]):
			of = float(USUAL[i][1]) if i == 0 else remap(size, USUAL[i - 1][0], USUAL[i][0], USUAL[i - 1][1], USUAL[i][1])
			break
	return clampf(wages / (of * 0.5), 0.03, 1.0)


## The sides ("w", "e", "n", "s") whose LED boards the player has bought.
static func led(c: C26Career) -> Array:
	return (c.stadium.get("led", []) as Array).duplicate()


## LED boards all round already: a big ground, or a top division with its television money; and a village ground has no boards.
static func _lit(c: C26Career) -> bool:
	return capacity(c) >= Stadiums.LEVELS or Stadiums.televised(c, c.club) or capacity(c) < Stadiums.PROPER


static func heated(c: C26Career) -> bool:
	return bool(c.stadium.get("heat", false)) or capacity(c) >= Stadiums.HEATED or Stadiums.televised(c, c.club)


static func fit(c: C26Career, id: String) -> bool:
	for p in extras(c):
		if p.id == id and c.budget >= int(p.cost) and C26Board.ground_refusal(c, int(p.cost), false) == "":
			C26Market.add_budget(c, c.club, -int(p.cost), "building")
			C26Books.decided(c, c.club, {"what": "ground", "text": String(p.text), "cost": int(p.cost)})
			if id == "heat":
				c.stadium["heat"] = true
			else:
				c.stadium["led"] = led(c) + [id.get_slice("_", 1)]
			return true
	return false


## What they earn at a home match (the advertisers pay for the boards bought, whichever division the club is in later).
static func extras_earn(c: C26Career) -> int:
	return led(c).size() * led_earns(c) + (heat_earns(c) if bool(c.stadium.get("heat", false)) else 0)


## Seasons until the board would agree to a job again; 0 now.
static func wait(c: C26Career) -> int:
	if not C26Board.on():
		return 0
	var p := pace(c)
	return maxi((int(c.stadium.ordered) + int(p[2]) if c.stadium.has("ordered") else int(c.stadium.get("since", 0)) + int(p[1])) - c.history.size(), 0)


static func pace(c: C26Career, id := "") -> Array:
	var now := capacity(c, id)
	for p in PACE:
		if now < int(p[0]):
			return p
	return PACE[-1]


## Orders a job: false if one is under way, the id isn't on offer, the budget won't cover it or the
## board say no (C26Board).
static func build(c: C26Career, id: String) -> bool:
	if int(c.stadium.get("building", 0)) > 0:
		return false
	for p in plans(c):
		if p.id == id and c.budget >= int(p.cost) and C26Board.ground_refusal(c, int(p.cost)) == "":
			C26Market.add_budget(c, c.club, -int(p.cost), "building")
			C26Books.decided(c, c.club, {"what": "ground", "text": String(p.text), "cost": int(p.cost)})
			c.stadium["jobs"] = jobs(c)
			c.stadium["building"] = int(p.seats)
			c.stadium["job"] = id
			c.stadium["ordered"] = c.history.size()
			return true
	return false


## A new season: the seats being built open, and the season's gate money starts again.
static func new_season(c: C26Career) -> void:
	open(c.stadium, jobs(c), job(c))
	c.stadium["earned"] = 0


static func open(g: Dictionary, done: Array, job_done: String) -> void:
	if int(g.get("building", 0)) > 0:
		done.append(job_done)
	g["jobs"] = done
	g["job"] = ""
	g["extra"] = int(g.get("extra", 0)) + int(g.get("building", 0))
	g["building"] = 0


## The jobs done, by id. A career from before they were written down: judged by its new seats.
static func jobs(c: C26Career, id := "") -> Array:
	if _ground(c, id).has("jobs"):
		return (_ground(c, id).jobs as Array).duplicate()
	return [] if int(_ground(c, id).get("extra", 0)) <= 0 else [_judge(c, int(_ground(c, id).extra), id)]


static func job(c: C26Career, id := "") -> String:
	var seats := int(_ground(c, id).get("building", 0))
	if seats <= 0:
		return ""
	return String(_ground(c, id).job) if String(_ground(c, id).get("job", "")) != "" else _judge(c, seats, id)


static func _judge(c: C26Career, seats: int, id := "") -> String:
	var part := float(seats) / maxf(base(c, id), 1.0)
	return "rebuild" if part >= 0.4 else ("stand" if part >= 0.18 else "corner")


static func overall(c: C26Career, id := "") -> int:
	return PlayerRating.team_overall(C26Squads.team_for(_id(c, id), c.game_name(_id(c, id)), C26Market.one_squad(c, _id(c, id))))


## What the new seats take at a home match, as full as a ground that size usually is.
static func gate(c: C26Career, id := "") -> int:
	return _takes(c, capacity(c, id), int(_ground(c, id).get("extra", 0)), id)


static func _takes(c: C26Career, seats: int, extra: int, id := "") -> int:
	if extra <= 0:
		return 0
	return int(extra * Stadiums.usual_share(seats, overall(c, id)) * clampf(remap(seats, 2000, 10000, LOW_TICKET, TICKET), LOW_TICKET, TICKET) * local(c, id) / 100.0) * 100


## The crowd at a match between two of the career's clubs (2 Jan 2027: the results page shows it), worked out as the played matches' is
## (Stadiums.crowd). Kept with each result, as the clubs change.
static func crowd(c: C26Career, home: String, away: String) -> int:
	return Stadiums.people_at(capacity(c, home), c.game_name(home).substr(0, 19), c.game_name(away).substr(0, 19), overall(c, home), overall(c, away))


static func home_match(c: C26Career) -> void:
	var money := gate(c) + extras_earn(c)
	if money > 0:
		C26Market.add_budget(c, c.club, gate(c), "gates")
		C26Market.add_budget(c, c.club, money - gate(c), "adverts")
		c.stadium["earned"] = int(c.stadium.get("earned", 0)) + money
