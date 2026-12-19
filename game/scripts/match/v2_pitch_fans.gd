extends RefCounted
## v2 fans at the boards (owner, 18 Dec: "goal celebrations might be a bit more crazy too and fans might come down
## to the advertisements and celebrate too and the stewards will try to stop them, fun"). After a goal some of the
## scorers' fans run down out of the stand where he celebrates and jump about behind the advertising boards; now and
## then one hops over them. The stewards and police (v2_touchline.gd) leave them be: they stop where they are and face
## the crowd until play goes on (owner, 19 Dec: they "look silly" running after the fans; "leave the fans alone and just
## stand facing the crowd"). By the kick-off everyone is back in his seat. Paper is thrown from the stand too.
## More of it in a derby (Derbies), from a late goal and at a big ground. Presentation only, on its own random
## numbers: nothing here touches the simulation. Option match/pitch_fans. Numbers are v2's choices.

const FIELD := Vector2(912, 1392)
const BOARDS := 67.0         # px outside the touchline: just behind the boards (47-61)
const STAND := 104.0         # where they come out of the stand
const GRASS := 30.0          # in front of the boards: the one who hops over
const RUN := 1.5             # px an update
const WALK := 0.7
const CLEAR := 14.0          # px along the boards kept between a fan and a steward
const DUGOUTS := Vector2(90, 275)   # px either side of halfway: where the dugouts and their areas are

var fans: Array = []         # {at, spot, side (-1 left, 1 right), phase, wait, step, who, sheet, scarf, over}
var paper: Array = []        # {at, go, age, life, colour}
var _rng := RandomNumberGenerator.new()
var _people: Array = []      # the stewards and police (v2_touchline.gd), standing while it lasts
var _on := false


## A goal. spot: where the scorer celebrates (simulation px); wild: 0-1.5; big: the ground, 0 tiny to 1 full;
## sheets: how many fan sheets there are; colours: the club's.
func start(spot: Vector2, wild: float, big: float, sheets: int, colours: Array, people: Array, seed: int) -> void:
	stop(people)
	_rng.seed = seed
	_people = people
	for p in people:
		p.busy = true
		p.way = Vector2.ZERO
		p.walk = 0.0
	var side := -1.0 if spot.x < FIELD.x / 2.0 else 1.0
	if _rng.randf() < 0.35 + 0.5 * wild:
		_on = true
		var n := clampi(roundi(lerpf(2.0, 7.0, big) * (0.7 + 0.7 * wild) * _rng.randf_range(0.7, 1.2)), 2, 14)
		for k in n:
			var y := clampf(spot.y + (k - (n - 1) / 2.0) * 13.0 + _rng.randf_range(-5.0, 5.0), 40.0, FIELD.y - 40.0)
			for p in people:                   # not on top of a steward
				if float(p.lane) * side > 0.0 and (side < 0.0 or float(p.lane) > FIELD.x) and absf(p.at.y - y) < CLEAR:
					y = p.at.y + (CLEAR if y >= p.at.y else -CLEAR)
			fans.append({"at": _place(side, STAND, y + _rng.randf_range(-20.0, 20.0)), "spot": _place(side, BOARDS + _rng.randf_range(0.0, 6.0), y),
				"side": side, "phase": "wait", "wait": _rng.randi_range(8, 80), "step": 0, "way": Vector2.ZERO, "who": _rng.randi() & 0xffff,
				"sheet": _rng.randi() % maxi(sheets, 1), "scarf": _rng.randf() < 0.35, "over": false, "lift": 0.0})
		if _rng.randf() < 0.12 + 0.3 * wild:
			var bold: Dictionary = fans[_rng.randi() % n]   # this one hops the boards, but not into a dugout
			bold.over = not (absf(bold.spot.y - 696.0) > DUGOUTS.x and absf(bold.spot.y - 696.0) < DUGOUTS.y)
	if big > 0.25 or wild > 0.6:
		for k in int(lerpf(20.0, 90.0, clampf(big * 0.6 + wild * 0.4, 0.0, 1.0))):
			paper.append({"at": _place(side, STAND + _rng.randf_range(0.0, 50.0), spot.y + _rng.randf_range(-170.0, 170.0)), "age": -_rng.randi_range(0, 70),
				"go": Vector2(-side * _rng.randf_range(0.15, 0.75), _rng.randf_range(-0.15, 0.15)), "life": _rng.randi_range(120, 260),
				"turn": _rng.randi() % 16, "colour": Color.WHITE if colours.is_empty() or _rng.randf() < 0.4 else colours[_rng.randi() % colours.size()]})


func _place(side: float, out: float, y: float) -> Vector2:
	return Vector2(-out if side < 0.0 else FIELD.x + out, y)


## Everybody back at once (a new goal, or the match is over).
func stop(people: Array) -> void:
	fans.clear()
	paper.clear()
	_people = []
	_on = false
	for p in people:
		p.erase("busy")


## One update. going: the goal's celebration is still on; after it, all go back.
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
	if not _on:
		return
	for f in fans:
		_fan(f, going)
	fans = fans.filter(func(f): return f.phase != "gone")
	_on = not fans.is_empty()


## One step towards `to`; true when there.
func _go(f: Dictionary, to: Vector2, speed: float) -> bool:
	f.way = to - f.at
	f.at = (f.at as Vector2).move_toward(to, speed)
	f.step = int(f.step) + (2 if speed > 1.0 else 1)
	return (f.at as Vector2).distance_to(to) < 0.5


func _fan(f: Dictionary, going: bool) -> void:
	if not going and not f.phase in ["back", "gone"]:
		f.phase = "back" if f.phase != "wait" else "gone"
		f.hurry = true
	match f.phase:
		"wait":
			f.wait -= 1
			if f.wait <= 0:
				f.phase = "down"
		"down":
			if _go(f, f.spot, RUN):
				f.phase = "party"
				f.wait = _rng.randi_range(40, 110)
		"party":
			f.way = Vector2.ZERO
			f.wait -= 1
			if f.over and f.wait < 60:
				f.phase = "hop"
		"hop":                                # over the boards, on to the edge of the grass
			var to := _place(f.side, GRASS, f.spot.y)
			var through := clampf((absf(f.at.x - f.spot.x)) / absf(to.x - f.spot.x), 0.0, 1.0)
			f.lift = 10.0 * sin(through * PI)
			if _go(f, to, RUN):
				f.phase = "party"
				f.over = false
				f.lift = 0.0
		"back":
			var here := absf(f.at.x - (0.0 if f.side < 0.0 else FIELD.x))
			f.lift = 8.0 * sin(clampf((here - 44.0) / 22.0, 0.0, 1.0) * PI)   # over the boards again, if he was out
			if _go(f, _place(f.side, STAND, f.at.y), RUN if f.get("hurry", false) else WALK):
				f.phase = "gone"


## The sprite cell for someone at `way` (zero: standing, facing `facing`).
static func cell(way: Vector2, step: int, facing: int) -> int:
	if way.length() < 0.6:
		return facing
	return 8 + posmod(int(roundf(atan2(way.x, -way.y) / (PI / 4.0))), 8) * 8 + (step / 6) % 8


## The paper, over everything. to_drawn: simulation px to drawn px.
func draw_paper(ci: CanvasItem, to_drawn: Callable) -> void:
	for p in paper:
		if p.age <= 0:
			continue
		var fall := 14.0 - minf(float(p.age) * 0.12, 14.0)
		var at: Vector2 = (to_drawn.call(p.at) as Vector2) - Vector2(sin(p.age * 0.12 + p.turn) * 2.0, fall)
		var flat: bool = (int(p.age) + int(p.turn)) / 6 % 2 == 0
		ci.draw_rect(Rect2(at.floor(), Vector2(2, 1) if flat else Vector2(1, 2)), Color(p.colour, clampf(float(p.life - p.age) / 30.0, 0.0, 1.0)))
