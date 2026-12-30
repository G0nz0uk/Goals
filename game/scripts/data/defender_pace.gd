class_name DefenderPace
extends RefCounted
## v2 (owner, 22 Dec: "these defenders are so slow and I think need to be with about 30 higher ... they shouldn't be a
## long way off compared to the top strikers"): the 2026/27 squads' slow defenders run faster than their figure says.
## A typical First Division defender (171) was already near a typical forward (174), but the slowest tenth were
## 110-144. So the lift goes to the slow ones: up to MOST, CLOSER of the way to a mark that follows his rating (a good
## side's defender 173, a Fourth Division one's about 155); a defender at the mark or over it is as he was.
## "Older players will be slower, yes" (owner, the same day): the lift is whole to the age of PRIME and gone by OLD, so age
## still slows a man down, and faster than before.
## Option match/quicker_defenders. The stored skills, ratings and values aren't changed; pages showing his pace show
## the lifted one. The disks' own teams are never changed. v2's figures.
const MOST := 30
const CLOSER := 0.85
const MARK := 93.0      # and his rating
const PRIME := 29
const OLD := 35


static func on() -> bool:
	return Settings.get_value("match", "quicker_defenders") != false


## His pace in a match: skills as stored (8 values), position 0-3 (1 a defender), his age (0 not known: as at PRIME).
static func of(skills, position: int, age := 0) -> int:
	var pace := int(skills[0]) if skills.size() > 0 else 0
	if position != 1 or skills.size() < 8 or not on():
		return pace
	var lift := clampf((MARK + PlayerRating.exact(skills, position) - pace) * CLOSER, 0.0, MOST)
	return pace + roundi(lift * clampf(float(OLD - age) / (OLD - PRIME), 0.0, 1.0))


## The same for a match's side: only the 2026/27 squads' (C26 specs).
static func in_match(p: TeamFile.Player, spec: String) -> int:
	if p.position != 1 or not spec.begins_with("c26"):
		return int(p.skills[0])
	var born := p.born if p.born > 0 else PlayerAges.born(p.name, p.nation)   # a LAN match's teams come without
	return of(p.skills, p.position, C26Market.SEASON_YEAR - born if born > 0 else 0) + PlayerFixes.quicker(p.name, p.position)
