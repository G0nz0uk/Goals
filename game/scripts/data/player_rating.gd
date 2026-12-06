class_name PlayerRating
## v2's overall rating for a player, 1-99 (owner, 5 Dec: "an overall stat so we can quickly see
## how good they are"). Not in the original.
##
## From the eight skills alone (owner, 6 Dec: the players' stats and ratings must match), weighted
## by position. The weights were fitted (least squares, 6 Dec) so that the 2026/27 squads' players
## found in andre's player file (PlayerFile) get, from their Goal! skills, about the file's own
## overall rating (typical difference 2-3):
##   keeper:     keeping;
##   defender:   tackling, passing, then stamina, aggression, shooting, resilience, pace;
##   midfielder: passing, shooting, then pace, stamina, resilience, aggression;
##   forward:    shooting, passing, then resilience, pace, stamina, aggression.
## A keeper tops out at about 86 (keeping 200). v2's own rating: not in the original.
## (5 Dec's version mixed in the OpenSWOS price index or a reference value; dropped.)

## Skill order: pace, stamina, resilience, aggression, passing, shooting, tackling, keeping; then
## the constant.
const WEIGHTS := [
	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.756, -65.32],
	[0.032, 0.066, 0.04, 0.05, 0.173, 0.049, 0.305, 0.0, -47.31],
	[0.069, 0.065, 0.03, 0.015, 0.391, 0.204, 0.0, 0.0, -54.61],
	[0.047, 0.02, 0.06, 0.013, 0.197, 0.562, 0.0, 0.0, -72.94],
]


## The rating unrounded (skills: 8 values; position 0-3).
static func exact(skills, position: int) -> float:
	if skills.size() < 8:
		return 0.0
	var w: Array = WEIGHTS[clampi(position, 0, 3)]
	var sum: float = w[8]
	for k in 8:
		sum += float(skills[k]) * w[k]
	return sum


## skills: 8 values; position 0-3. (price and name: no longer used.)
static func overall(skills, position: int, _price := -1, _name := "") -> int:
	if skills.size() < 8:
		return 0
	return clampi(roundi(exact(skills, position)), 1, 99)


static func of(p: TeamFile.Player) -> int:
	return overall(p.skills, p.position, p.price, p.name)


static func of_dict(p: Dictionary) -> int:
	return overall(p.get("skills", []), int(p.get("position", 1)), int(p.get("price", -1)), String(p.get("name", "")))


## The player's value (C26Market.value: the reference's, else from the price index, else from
## the skills).
static func value_of(p: TeamFile.Player) -> int:
	var d := {"name": p.name, "skills": p.skills}
	if p.price >= 0:
		d.price = p.price
	return C26Market.value(d)
