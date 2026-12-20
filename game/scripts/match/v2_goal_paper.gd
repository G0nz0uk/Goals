extends RefCounted
## v2: paper thrown from the stand after a goal, more of it in a derby (Derbies), from a late goal and at a big
## ground. The stewards and police (v2_touchline.gd) stop where they are meanwhile and face the crowd until play goes on
## (owner, 19 Dec). Presentation only, on its own random numbers: nothing here touches the simulation. Option
## match/pitch_fans (its old name: until 20 Dec fans also ran down to the advertising boards, some over them; the owner
## took them for stewards celebrating and had them removed). Numbers are v2's choices.

const FIELD := Vector2(912, 1392)
const STAND := 104.0         # px outside the touchline: the front of the stand

var paper: Array = []        # {at, go, age, life, colour}
var _rng := RandomNumberGenerator.new()
var _people: Array = []      # the stewards and police, standing while it lasts


## A goal. spot: where the scorer celebrates (simulation px); wild: 0-1.5; big: the ground, 0 tiny to 1 full;
## colours: the club's.
func start(spot: Vector2, wild: float, big: float, colours: Array, people: Array, seed: int) -> void:
	stop(people)
	_rng.seed = seed
	_people = people
	for p in people:
		p.busy = true
		p.walk = 0.0
	var side := -1.0 if spot.x < FIELD.x / 2.0 else 1.0
	if big > 0.25 or wild > 0.6:
		for k in int(lerpf(20.0, 90.0, clampf(big * 0.6 + wild * 0.4, 0.0, 1.0))):
			var out := STAND + _rng.randf_range(0.0, 50.0)
			paper.append({"at": Vector2(-out if side < 0.0 else FIELD.x + out, spot.y + _rng.randf_range(-170.0, 170.0)), "age": -_rng.randi_range(0, 70),
				"go": Vector2(-side * _rng.randf_range(0.15, 0.75), _rng.randf_range(-0.15, 0.15)), "life": _rng.randi_range(120, 260),
				"turn": _rng.randi() % 16, "colour": Color.WHITE if colours.is_empty() or _rng.randf() < 0.4 else colours[_rng.randi() % colours.size()]})


## All of it gone at once (a new goal, or the match is over).
func stop(people: Array) -> void:
	paper.clear()
	_people = []
	for p in people:
		p.erase("busy")


## One update. going: the goal's celebration is still on.
func tick(going: bool) -> void:
	for p in paper:
		p.age += 1
		if p.age > 0:
			p.at += p.go * maxf(1.0 - float(p.age) / p.life, 0.1)
	paper = paper.filter(func(p): return p.age < p.life)
	if not going:                              # back to their patrols
		for p in _people:
			p.erase("busy")
		_people = []


## The paper, over everything. to_drawn: simulation px to drawn px.
func draw(ci: CanvasItem, to_drawn: Callable) -> void:
	for p in paper:
		if p.age <= 0:
			continue
		var fall := 14.0 - minf(float(p.age) * 0.12, 14.0)
		var at: Vector2 = (to_drawn.call(p.at) as Vector2) - Vector2(sin(p.age * 0.12 + p.turn) * 2.0, fall)
		var flat: bool = (int(p.age) + int(p.turn)) / 6 % 2 == 0
		ci.draw_rect(Rect2(at.floor(), Vector2(2, 1) if flat else Vector2(1, 2)), Color(p.colour, clampf(float(p.life - p.age) / 30.0, 0.0, 1.0)))
