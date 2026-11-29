extends RefCounted
## v2 people round the pitch (owner, 28 Nov: "the odd policeman walking round the ground;
## players warming up (substitutes) by the pitch"). Not in the original. Presentation only:
## nothing here touches the simulation, and it runs on its own random numbers. Option
## match/touchline_people.
##
## Police: one down each side (big grounds two on the left), walking the length of the ground
## between the advertising boards and the stand (SIDE_BOARDS to SIDE_STAND outside the
## touchline, MatchFlow), stopping now and then, in a dark uniform with a helmet (MatchView
## draws the helmet). Substitutes warming up (three a side jogging by the boards) were tried and
## taken out on the owner's word (29 Nov); the "sub" kind is still handled but not set up.
## Speeds, numbers and places are v2's choices.

const POLICE_LANE := 30         # px outside the touchline: between the boards and the stand
const SUB_LANE := 11            # px outside the touchline: in front of the boards
const POLICE_SPEED := 0.45      # px an update: a slow walk
const SUB_SPEED := 1.3          # px an update: a jog
const FIELD := Vector2(912, 1392)

var people: Array = []          # {kind, team, at, heading (+1 down, -1 up), y0, y1, stop, step, lane}
var _rng := RandomNumberGenerator.new()


func setup(big_ground: bool, seed: int) -> void:
	_rng.seed = seed
	people.clear()
	people.append(_person("police", -1, -POLICE_LANE, 40.0, FIELD.y - 40.0))
	people.append(_person("police", -1, FIELD.x + POLICE_LANE, 40.0, FIELD.y - 40.0))
	if big_ground:
		people.append(_person("police", -1, -POLICE_LANE, 40.0, FIELD.y - 40.0))
	# The substitutes warming up were taken out (owner, 29 Nov: "the players on the side of the
	# pitch look silly so remove them"). The code for them is kept here, unused.


func _person(kind: String, team: int, lane: float, y0: float, y1: float) -> Dictionary:
	return {"kind": kind, "team": team, "at": Vector2(lane, _rng.randf_range(y0, y1)),
		"heading": 1.0 if _rng.randi() % 2 == 0 else -1.0, "y0": y0, "y1": y1,
		"stop": _rng.randi_range(0, 200), "step": _rng.randi_range(0, 63), "lane": lane}


## One update. away: the subs are in the dressing room (half and full time, the walk-out).
func tick(away: bool) -> void:
	for p in people:
		if p.kind == "sub" and away:
			p.hidden = true
			continue
		p.hidden = false
		if int(p.stop) > 0:
			p.stop = int(p.stop) - 1
			continue
		var speed := POLICE_SPEED if p.kind == "police" else SUB_SPEED
		p.at.y += float(p.heading) * speed
		p.step = int(p.step) + 1
		if p.at.y > float(p.y1) or p.at.y < float(p.y0):
			p.at.y = clampf(p.at.y, float(p.y0), float(p.y1))
			p.heading = -float(p.heading)
		# Now and then a stop: a policeman looks at the crowd, a sub stretches.
		if _rng.randi() % (900 if p.kind == "police" else 400) == 0:
			p.stop = _rng.randi_range(80, 250)


## The sprite cell: running (8 + facing * 8 + frame) while moving, standing (facing) when not.
## Facing 0 is up the screen, 4 down; a stopped policeman faces the crowd, a sub the pitch.
static func cell(p: Dictionary) -> int:
	var facing := 4 if float(p.heading) > 0.0 else 0
	if int(p.stop) > 0:
		var left := float(p.lane) < 0.0
		if p.kind == "police":
			return 6 if left else 2
		return 2 if left else 6
	var rate := 6 if p.kind == "police" else 3
	return 8 + facing * 8 + (int(p.step) / rate) % 8
