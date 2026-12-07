extends RefCounted
## v2 people round the pitch: police officers and stewards by the crowd, watching it (owner,
## 6 Dec: "the odd steward and police officer by the crowd, watching it"). Not in the original.
## Presentation only: nothing here touches the simulation, and it runs on its own random
## numbers. Option match/touchline_people.
##
## They stand spread along each side between the advertising boards and the stand (LANE px
## outside the touchline), facing the crowd, and now and then one takes a few steps along and
## stops again. Police wear a dark uniform and a helmet (MatchView draws the helmet), stewards a
## hi-vis orange top over dark trousers (MatchView: "steward" sheet).
##
## History: 28 Nov, a policeman walking the length of each side and substitutes jogging by the
## boards; the substitutes taken out on 29 Nov; 7 Dec, the walking police taken out too (owner:
## "remove the players wandering about warming up (by the pitch)": the police strolling up and
## down looked like players) for these, who mostly stand. Numbers, places and speeds are v2's
## choices.

const LANE := 75                # px outside the touchline: behind the advertising boards (47-61 out on the screen, measured 7 Dec)
const SPEED := 0.45             # px an update: a slow walk
const FIELD := Vector2(912, 1392)
const MARGIN := 60.0            # px from the corners kept clear

var people: Array = []          # {kind, at, heading (+1 down, -1 up), walk (px left to walk), wait, step, lane}
var _rng := RandomNumberGenerator.new()


## big_ground: a full stadium, a few more of them.
func setup(big_ground: bool, seed: int, _v2_ground := false) -> void:
	_rng.seed = seed
	people.clear()
	for side in 2:
		var lane: float = -LANE if side == 0 else FIELD.x + LANE
		var kinds := ["police", "steward", "steward"] + (["police", "steward"] if big_ground else [])
		# Spread along the side: each in his own stretch, somewhere in it.
		var stretch := (FIELD.y - 2.0 * MARGIN) / kinds.size()
		for i in kinds.size():
			var y: float = MARGIN + stretch * (i + _rng.randf_range(0.2, 0.8))
			people.append({"kind": kinds[(i + side) % kinds.size()], "at": Vector2(lane, y), "home": y,
				"heading": 1.0, "walk": 0.0, "wait": _rng.randi_range(100, 900), "step": _rng.randi_range(0, 63), "lane": lane})


## One update. away: unused (they stay at their posts through the breaks).
func tick(_away := false) -> void:
	for p in people:
		p.hidden = false
		if float(p.walk) > 0.0:
			p.at.y += float(p.heading) * SPEED
			p.walk = float(p.walk) - SPEED
			p.step = int(p.step) + 1
			continue
		p.wait = int(p.wait) - 1
		if int(p.wait) > 0:
			continue
		# A few steps along, back towards his place if he has wandered from it.
		var off: float = float(p.at.y) - float(p.home)
		p.heading = -signf(off) if absf(off) > 30.0 else (1.0 if _rng.randi() % 2 == 0 else -1.0)
		p.walk = _rng.randf_range(10.0, 40.0)
		p.wait = _rng.randi_range(400, 1500)


## The sprite cell: walking (8 + facing * 8 + frame) while he walks, else standing facing the
## crowd (left side 6, right side 2). Facing 0 is up the screen, 4 down.
static func cell(p: Dictionary) -> int:
	if float(p.walk) > 0.0:
		var facing := 4 if float(p.heading) > 0.0 else 0
		return 8 + facing * 8 + (int(p.step) / 6) % 8
	return 6 if float(p.lane) < 0.0 else 2
