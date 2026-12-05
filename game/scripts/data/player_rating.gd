class_name PlayerRating
## v2's overall rating for a player, 1-99 (owner, 5 Dec: "an overall stat so we can quickly see
## how good they are"). Not in the original.
##
## From the eight skills (Goal!'s scale, about 100-200), weighted by position:
##   keeper:     keeping 0.8, the other seven 0.2 between them;
##   defender:   tackling 0.3, pace 0.2, stamina 0.15, resilience 0.15, aggression 0.1, passing 0.1;
##   midfielder: passing 0.3, pace 0.15, stamina 0.15, tackling 0.15, resilience 0.1, shooting 0.1, aggression 0.05;
##   forward:    shooting 0.35, pace 0.25, passing 0.15, stamina 0.1, resilience 0.1, aggression 0.05;
## mapped 110-196 onto 0-99. The 2026/27 squads' skills come from SWOS's 0-7 scores, so good
## players bunch at the top; their price index (0-48, OpenSWOS's own judgement of the player)
## or, when ClubStrength's reference names the player, his reference value, counts half.
## Then 35 + 0.65 x that, so a typical Premier League starter is about 80, League Two about 60
## and the very best 90+. Weights and scale are v2's choice (5 Dec).

## Skill order: pace, stamina, resilience, aggression, passing, shooting, tackling, keeping.
const WEIGHTS := [
	[0.2 / 7, 0.2 / 7, 0.2 / 7, 0.2 / 7, 0.2 / 7, 0.2 / 7, 0.2 / 7, 0.8],
	[0.2, 0.15, 0.15, 0.1, 0.1, 0.0, 0.3, 0.0],
	[0.15, 0.15, 0.1, 0.05, 0.3, 0.1, 0.15, 0.0],
	[0.25, 0.1, 0.1, 0.05, 0.15, 0.35, 0.0, 0.0],
]


## skills: 8 values; position 0-3; price: the OpenSWOS index, or -1; name: for the reference value.
static func overall(skills, position: int, price := -1, name := "") -> int:
	if skills.size() < 8:
		return 0
	var w: Array = WEIGHTS[clampi(position, 0, 3)]
	var sum := 0.0
	for k in 8:
		sum += float(skills[k]) * w[k]
	var b := clampf((sum - 110.0) / 86.0 * 99.0, 0.0, 99.0)
	var ref := ClubStrength.player_value(name) if name != "" else -1
	if ref > 0:
		price = roundi(log(ref / 25000.0) / log(1.2))
	if price >= 0:
		b = 0.5 * b + 0.5 * clampf(price / 48.0 * 99.0, 0.0, 99.0)
	return clampi(roundi(35.0 + 0.65 * b), 1, 99)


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
