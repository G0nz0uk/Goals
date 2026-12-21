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
## have cost about 11,000 to 16,000 (Anfield, Everton, Tottenham).
const SEAT_COST := [[10000, 1200], [20000, 3000], [30000, 5000], [45000, 8000], [60000, 11000]]
const TICKET := 30                 # pounds a seat taken, a match
const MOST := 90000                # no ground grows past this
## Rare (owner, 19 Dec: "ground capacity improvement should be rare"): the board agree to a first job after SETTLE
## seasons, then one every GAP. Not with the board switched off. v2's figures.
const SETTLE := 2
const GAP := 5
const PLANS := [["corner", "FILL IN A CORNER", 0.10, 500], ["stand", "A NEW STAND", 0.25, 1000], ["rebuild", "REBUILD TWO SIDES", 0.5, 2000]]


## The ground as it was when the career began, in seats (Stadiums; estimated if not listed).
static func base(c: C26Career) -> int:
	var name := c.name_of(c.club)
	var listed := Stadiums.capacity(name)
	if listed > 0:
		return listed
	if c.clubs.get(c.club, {}).has("nl"):   # a village ground, or the one it has had since it went up (C26Pyramid)
		return int(c.clubs[c.club].get("seats", Stadiums.village(name.substr(0, 19)).seats))
	# Estimated from the side's overall once, then kept: the squad changes, the ground doesn't.
	if int(c.stadium.get("base", 0)) <= 0:
		c.stadium["base"] = Stadiums.estimate(C26Squads.team_for(c.club, name, C26Market.all_squads(c)))
	return int(c.stadium.base)


static func capacity(c: C26Career) -> int:
	return base(c) + int(c.stadium.get("extra", 0))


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
static func plans(c: C26Career) -> Array:
	var out := []
	var now := capacity(c)
	for p in PLANS:
		var seats := mini(maxi(int(roundf(now * float(p[2]) / 100.0)) * 100, int(p[3])), int((MOST - now) / 100.0) * 100)
		if seats >= 100:
			var text := String(p[1])
			if p[0] == "corner" and Stadiums.parts(c.name_of(c.club), base(c), jobs(c)).corners.size() == 4:
				text = "BUILD UP A CORNER"   # all four are there (19 Dec)
			out.append({"id": p[0], "text": text, "seats": seats, "cost": seats * seat_cost(now)})
	return out


## Seasons until the board would agree to a job again; 0 now.
static func wait(c: C26Career) -> int:
	if not C26Board.on():
		return 0
	return maxi((int(c.stadium.ordered) + GAP if c.stadium.has("ordered") else int(c.stadium.get("since", 0)) + SETTLE) - c.history.size(), 0)


## Orders a job: false if one is under way, the id isn't on offer, the budget won't cover it or the
## board say no (C26Board).
static func build(c: C26Career, id: String) -> bool:
	if int(c.stadium.get("building", 0)) > 0:
		return false
	for p in plans(c):
		if p.id == id and c.budget >= int(p.cost) and C26Board.ground_refusal(c, int(p.cost)) == "":
			c.budget -= int(p.cost)
			c.stadium["jobs"] = jobs(c)
			c.stadium["building"] = int(p.seats)
			c.stadium["job"] = id
			c.stadium["ordered"] = c.history.size()
			return true
	return false


## A new season: the seats being built open, and the season's gate money starts again.
static func new_season(c: C26Career) -> void:
	var done := jobs(c)
	if int(c.stadium.get("building", 0)) > 0:
		done.append(job(c))
	c.stadium["jobs"] = done
	c.stadium["job"] = ""
	c.stadium["extra"] = int(c.stadium.get("extra", 0)) + int(c.stadium.get("building", 0))
	c.stadium["building"] = 0
	c.stadium["earned"] = 0


## The jobs done, by id. A career from before they were written down: judged by its new seats.
static func jobs(c: C26Career) -> Array:
	if c.stadium.has("jobs"):
		return (c.stadium.jobs as Array).duplicate()
	return [] if int(c.stadium.get("extra", 0)) <= 0 else [_judge(c, int(c.stadium.extra))]


static func job(c: C26Career) -> String:
	var seats := int(c.stadium.get("building", 0))
	if seats <= 0:
		return ""
	return String(c.stadium.job) if String(c.stadium.get("job", "")) != "" else _judge(c, seats)


static func _judge(c: C26Career, seats: int) -> String:
	var part := float(seats) / maxf(base(c), 1.0)
	return "rebuild" if part >= 0.4 else ("stand" if part >= 0.18 else "corner")


static func overall(c: C26Career) -> int:
	return PlayerRating.team_overall(C26Squads.team_for(c.club, c.name_of(c.club), C26Market.all_squads(c)))


## What the new seats take at a home match, as full as a ground that size usually is.
static func gate(c: C26Career) -> int:
	var extra := int(c.stadium.get("extra", 0))
	if extra <= 0:
		return 0
	return int(extra * Stadiums.usual_share(capacity(c), overall(c)) * TICKET / 100.0) * 100


static func home_match(c: C26Career) -> void:
	var money := gate(c)
	if money > 0:
		c.budget += money
		c.stadium["earned"] = int(c.stadium.get("earned", 0)) + money
