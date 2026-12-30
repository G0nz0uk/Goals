class_name V2ThroughBall
extends RefCounted
## v2 option match/through_ball, off by default (28 Dec, the owner: "as an off option maybe 1 of the buttons could be a timed
## through ball option, but depends on how good their passing is as they need to be very good"). Not in the original.
## Press the button (X or J) with the ball: the team-mate nearest the way the stick points starts a run up the pitch. Let go:
## the ball goes past him into the space in front, slowing, and he sprints on to it; over an opponent in the way it is chipped (_weigh).
## When to let go is the timing:
## too soon and he hasn't lost his man, too late and there is no room left (there is no offside). Held for HOLD_MOST updates it
## goes by itself.
## A passer of EXACT or better plays it as meant. Below that it strays, STRAY_FROM degrees and STRAY_A_POINT more for each point,
## and is as much too long or short (GoalSimulation.misplace). All the figures are v2's.
## Part of the simulation: only whole updates and its own random numbers, so the same presses give the same match.

const EXACT := 90          # (2026/27 First Division outfield players: about 81 to 98)
const STRAY_FROM := 2.0
const STRAY_A_POINT := 0.7
const STRAY_MOST := 30
const HOLD_MOST := 50      # updates (a second)
const WAIT := 40           # updates the pass waits for the ball to be in reach once the button is let go
const NEAR := 50.0         # px from the passer to the runner, at least and at most
const FAR := 420.0
const WIDE := 0.5          # the runner at most 60 degrees off the stick (its cosine)
const EASE := [1.0, 0.8, 0.6]   # the share of his top speed he may hold back to until the ball is past him
const LEVEL := [16, 72, 14]# updates until the ball draws level with him: the least, the most, the step
const LONGEST := 180       # updates until he has it, at most
const ASIDE := [-18.0, 18.0, -45.0, 45.0]   # px to one side or the other of him that it goes by, out of his reach
const PLAYED_OUT := 40     # the likeliest so many are played out in full
const AHEAD := 15.0        # px it is in front of him when he turns to go for it
const CLEAR := 28.0        # px it must get in front of him at the most
const HOP := 42000         # its small hop along the ground off the foot, as the shortest ordinary pass's
const CHIPS := [128000, 165000, 200000]  # and over a man: up to about 36 px, 60, and 88 over one close by (as the highest lob)
const STEP := 1.6          # px an update an opponent comes across to cut it out, up to STEP_MOST
const STEP_MOST := 60.0
const OVER := 23.0         # px up that is out of an opponent's reach (the original's contact is up to 22)
const BY := 30             # updates it may take to get in front of him before he goes for it anyway
const AFTER := 10          # updates after he should have it that he still has it to himself
const EDGE := Rect2(24, 50, 864, 1291)   # where it may be played to: short of the lines and the keeper

## The option: "off", "one" (one player against the computer) or "all" (player 2, LAN and the computer's teams too: V2ThroughTeam).
static func mode() -> String:
	var v: Variant = Settings.get_value("match", "through_ball")
	if v is bool:   # as it was first kept
		return "one" if v else "off"
	return str(v) if str(v) in ["one", "all"] else "off"


var up := true             # his side attacks the top goal
var on := false
var held := false          # the button, set before each update
var runner := -1           # index into GoalSimulation.players, -1 none
var run := 0               # the way he runs (0 up the pitch, to 7)
var meet := Vector2.ZERO   # where he and the ball should meet
var flight := 0            # updates left of his run to it, 0 none
var played := 0            # through balls so far, and how far astray the last could go (tests)
var last_stray := 0
var ease := 1.0             # the share of his top speed he runs on to it at
var front := 0.0           # px it should get in front of him (tests)
var bad := 0.0              # how doubtful it looked (_weigh): opponents by its way and nearer to it, a long wait
var race := 0.0             # updates the runner has in hand over the nearest opponent where he gets it (race_of)
var room := 0.0             # px: how near an opponent could come to it at his nearest (room_of), under 0: he could cut it out
var chipped := false       # it went over somebody
var weight := Vector2.ZERO # px an update as struck, and as he should reach it (tests)
var _was := false
var _hold := 0
var _wait := 0
var _stage := 0            # his run on to it (_next)
var _level := 0            # updates until it should draw level with him


## Forgets it all: the ball lost, or play stopped. The button must be let go and pressed again.
func clear() -> void:
	runner = -1
	flight = 0
	_hold = 0
	_wait = 0


static func stray(passing: int) -> int:
	if passing >= EXACT:
		return 0
	return mini(roundi(STRAY_FROM + (EXACT - passing) * STRAY_A_POINT), STRAY_MOST)


## The button is down (or let go and waiting for the ball) and somebody is running.
func running() -> bool:
	return runner >= 0 and (_hold > 0 or _wait > 0)


## One update's button. sim: the simulation, or a side of it (V2ThroughTeam.Side). ours: his side has the ball; reach: he can kick it now. True: play it now.
func step(sim, aim: int, ours: bool, reach: bool) -> bool:
	var pressed := held and not _was
	var let_go := _was and not held
	_was = held
	if not on:
		return false
	if flight > 0:
		flight -= 1
		if flight == 0 or sim.passing_target != runner:
			clear()
	elif (_hold > 0 or _wait > 0) and not ours:
		clear()
	if pressed and ours and sim.passing_target < 0:
		clear()
		_hold = 1
		choose(sim, aim)
	elif _hold > 0:
		_hold += 1
		if runner < 0:
			choose(sim, aim)
		if let_go or _hold > HOLD_MOST:
			_hold = 0
			_wait = WAIT
	if _wait > 0:
		_wait -= 1
		if reach:
			_wait = 0
			return true
		if _wait == 0:
			clear()
	return false


## The runner: the team-mate nearest the way the stick points, a near one before a far one.
func choose(sim, aim: int) -> void:
	runner = -1
	var way: int = (sim.movement.direction if aim < 0 else aim) & 7
	var turned := 0 if up else 4
	if (way + turned) & 7 in [3, 4, 5]:
		return   # back towards his own goal: no through ball that way
	var forward := Vector2(OriginalLocomotion.VECTORS[way]).normalized()
	var me: Vector2 = sim.movement.position_pixels()
	var best := INF
	for i in sim.players.size():
		if i == sim.controlled_index or i == sim.v2_barred_index() or _sliding(sim, i) or sim.player_actors[i].interruption.mode != "normal" or sim.player_actors[i].interruption.action_state != 0:
			continue
		var to: Vector2 = sim.players[i].position_pixels() - me
		var far := to.length()
		if far < NEAR or far > FAR:
			continue
		var same := forward.dot(to / far)
		if same < WIDE:
			continue
		var score := far * (2.0 - same)
		if score < best:
			best = score
			runner = i
	# Out to the side he runs on at a slant, not along the halfway line.
	run = ({2: 1, 6: 7}.get((way + turned) & 7, (way + turned) & 7) + turned) & 7


## Player 1's man, still finishing a slide after control left him (V2Slide).
func _sliding(sim, i: int) -> bool:
	return "v2_slide" in sim and sim.v2_slide.active() and sim.v2_slide.movement == sim.players[i]


## The way on up the pitch from here: his run, straight on at the touchline, -1 with no pitch left.
func _way(at: Vector2) -> int:
	if EDGE.has_point(at + Vector2(OriginalLocomotion.VECTORS[run]).normalized() * 12.0):
		return run
	if up and at.y > EDGE.position.y + 12.0:
		return 0
	return 4 if not up and at.y < EDGE.end.y - 12.0 else -1


## Where he runs this update: a direction, or -1 when he goes for the ball as for any pass.
func runner_way(sim, index: int) -> int:
	if index != runner:
		return -1
	var at: Vector2 = sim.players[index].position_pixels()
	if running():
		return _way(at)
	if flight <= AFTER:
		return -1
	_level -= 1
	if _stage == 0 and _level < -AFTER:   # it never got to him: too short, or hit somebody
		flight = AFTER
		return -1
	if _stage > 0 or _level <= 0:   # not before it was meant to: it must get in front of him first
		_stage = _next(_stage, at, sim.ball)
	if _stage == 1 and _level < -BY:
		_stage = 2
	return _steer(_stage, at, sim.ball)


## How fast he runs that way: flat out until the ball is played, held back until it is past him, then flat out on to it.
func runner_speed(most: int) -> int:
	return int(most * ease) if not running() and _stage == 0 else most


## His run on to it: 0 the ball is still behind him, 1 it is going past him, 2 it is in front and he goes for it.
func _next(stage: int, at: Vector2, to: Vector2) -> int:
	var front := (to - at).dot(Vector2(OriginalLocomotion.VECTORS[run]).normalized())
	if stage == 0 and front >= 0.0:
		stage = 1
	return 2 if stage == 1 and front >= AHEAD else stage


func _steer(stage: int, at: Vector2, to: Vector2) -> int:
	return _way(at) if stage < 2 else OriginalBallControl.direction_sector(Vector2i(to - at))


## Plays it. False: nobody to play it to (an ordinary pass is tried instead).
func play(sim, aim: int) -> bool:
	if runner < 0:
		choose(sim, aim)
	if runner < 0:
		clear()
		return false
	var best := _choice(sim)
	if best.is_empty():      # the computer thinks better of it (V2ThroughTeam)
		clear()
		return false
	if not OriginalBallControl.pass_to(sim.ball_motion, sim.movement.fixed_position, _fixed(best.spot), 0, 0):
		clear()
		return false
	sim.ball_motion.velocity_fixed = Vector2i((Vector2(best.way) * float(best.kick) * 65536.0).round())
	sim.ball_motion.vertical_velocity_fixed = best.lift
	var there: Vector2 = best.spot
	var time := int(best.time)
	weight = Vector2(best.kick, best.arrives)
	front = best.front
	bad = least_of(best)
	room = room_of(sim, best)
	race = race_of(sim, best)
	chipped = best.lift != HOP
	_stage = 0
	_level = best.level
	meet = there
	ease = best.ease
	var slot: int = sim.controlled_index + 1
	last_stray = stray(int(sim.passing_skills[slot]) if slot < sim.passing_skills.size() else 0)
	GoalSimulation.misplace(sim.ball_motion, last_stray, sim.shooting)
	if slot < sim.v2_tired_stray.size():
		GoalSimulation.misplace(sim.ball_motion, int(sim.v2_tired_stray[slot]), sim.shooting)
	_hold = 0
	_wait = 0
	flight = time + AFTER
	played += 1
	return true


## How much room there is round a ball's whole way: each opponent runs for it flat out once he has seen where it goes, and the
## runner has it after `time` updates (a ball to where he is: when it gets there).
const FOE_PACE := 2.2      # px an update
const FOE_SEES := 12       # updates before he turns for it
func room_of(sim, best: Dictionary) -> float:
	var roll := _roll(sim.ball_motion, best.lift)
	var ball := Vector2(sim.ball_motion.position_fixed) / 65536.0
	var until := int(best.time) if int(best.time) > 0 else 45
	var least := 999.0
	var foes: PackedVector2Array = sim.v2_foes()
	for t in range(4, until + 1, 4):
		if roll[1][t] > OVER:
			continue
		var at: Vector2 = ball + Vector2(best.way) * float(best.kick) * float(roll[0][t])
		for foe in foes:
			least = minf(least, foe.distance_to(at) - FOE_PACE * maxi(t - FOE_SEES, 0))
	return least


## Who wins the race to where he gets it: how many updates before the first opponent could be there he has it.
func race_of(sim, best: Dictionary) -> float:
	var spot: Vector2 = best.spot
	var first := INF
	for foe in sim.v2_foes():
		first = minf(first, foe.distance_to(spot) / FOE_PACE + FOE_SEES)
	return first - (float(best.time) if int(best.time) > 0 else 45.0)


## The ball to play: a person gets the best there is.
func _choice(sim) -> Dictionary:
	return _weigh(sim)


## A ball with nobody running on to it is no through ball.
static func least_of(best: Dictionary) -> float:
	return float(best.bad) if float(best.front) > 0.0 else 999.0


## How far a ball struck at 1 px an update has gone, update by update (twice as hard goes twice as far), and how high it is.
func _roll(ball: OriginalBallMotion, lift: int) -> Array:
	var b := OriginalBallMotion.new()
	for k in ["gravity", "bounce_multiplier", "friction_shift", "height_fixed"]:
		b.set(k, ball.get(k))
	b.position_fixed = Vector2i.ZERO
	b.velocity_fixed = Vector2i(0, 4 * 65536)
	b.vertical_velocity_fixed = lift
	var gone := PackedFloat32Array([0.0])
	var high := PackedFloat32Array([b.height_fixed / 65536.0])
	for t in LONGEST:
		b.tick()
		gone.append(b.position_fixed.y / 65536.0 / 4.0)
		high.append(b.height_fixed / 65536.0)
	return [gone, high]


## The weight of it. The owner, 28 Dec: "too powerful, normally a through ball is between players and for a player to run onto ... it's a
## weight pass", and then "still goes to their feet it needs to go ahead of them to run on to, it can also chip over a player".
## So the ball goes past him, to one side and out of his reach, into the space in front; it slows, and he sprints on to it. Each pace he
## may hold back to, each time it may draw level with him, each side of him, along the ground and chipped, is played out on a copy of
## him; the softest that works, with room round its way, is taken. A chip only pays when somebody stands in the way.
## {spot: where he gets it, way, kick: px an update as it is struck, arrives: as he gets it, time, level, front, ease, lift}.
func _weigh(sim) -> Dictionary:
	var him: OriginalLocomotion = sim.players[runner]
	var from := him.position_pixels()
	var ball := Vector2(sim.ball_motion.position_fixed) / 65536.0
	var foes: PackedVector2Array = sim.v2_foes()
	var across := Vector2(OriginalLocomotion.VECTORS[run]).normalized().orthogonal()
	var lifts := [HOP] + CHIPS
	var rolls := lifts.map(func(l): return _roll(sim.ball_motion, l))
	var tries := []
	var man := OriginalLocomotion.new()
	for ease_to: float in EASE:
		_copy(him, man)
		for t in range(1, LEVEL[1] + 1):
			var way := _way(man.position_pixels())
			if way < 0:
				break   # no pitch left
			man.tick_direction(way, int(man.maximum_speed * ease_to))
			if t < LEVEL[0] or (t - LEVEL[0]) % LEVEL[2] != 0:
				continue
			var copy := OriginalLocomotion.new()
			_copy(man, copy)
			for chip in lifts.size():
				for side: float in ASIDE:
					var by := man.position_pixels() + across * side
					var kick := ball.distance_to(by) / float(rolls[chip][0][t])
					var dir := (by - ball).normalized()
					var bad := kick * 14.0 + (1.0 - ease_to) * 15.0 + chip * 25.0
					for foe in foes:
						bad += _blocked(foe, ball, dir, kick, rolls[chip], t)
					tries.append([bad, tries.size(), t, ease_to, chip, side, kick, dir, copy])
	tries.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var out := {}
	var least := INF
	var left := PLAYED_OUT
	for try in tries:
		if float(try[0]) >= least or left == 0:
			break   # none after this can be better
		left -= 1
		var got := _run_on(try, ball, rolls[try[4]], foes)
		if not got.is_empty() and got.bad < least:
			least = got.bad
			out = got
			out.lift = lifts[try[4]]
	return out if not out.is_empty() else _to_feet(sim)   # no room in front of him


## Softly to where he is, and he comes for it as for any pass; over anybody in the way.
func _to_feet(sim) -> Dictionary:
	var from: Vector2 = sim.players[runner].position_pixels()
	var ball := Vector2(sim.ball_motion.position_fixed) / 65536.0
	var lifts := [HOP] + CHIPS
	var out := {}
	var least := INF
	var dir := (from - ball).normalized()
	for chip in lifts.size():
		var roll := _roll(sim.ball_motion, lifts[chip])
		var gone: PackedFloat32Array = roll[0]
		var kick := ball.distance_to(from) / gone[45]
		var bad := chip * 25.0
		for foe in sim.v2_foes():
			bad += _blocked(foe, ball, dir, kick, roll, 45)
		if bad < least:
			least = bad
			out = {"spot": from, "way": dir, "kick": kick, "arrives": kick * (gone[45] - gone[44]), "bad": bad, "time": 0, "level": 0, "front": 0.0, "ease": 1.0, "lift": lifts[chip]}
	return out


static func _copy(from: OriginalLocomotion, to: OriginalLocomotion) -> void:
	for k in ["fixed_position", "speed_fixed", "maximum_speed", "direction", "turn_delay", "phase", "pose"]:
		to.set(k, from.get(k))


## How much an opponent is in the way of it, until update `until`: over his head he isn't. He comes to meet it, so the
## longer it takes to reach him the more room it needs, and a chip must be up before it gets to where he stands.
static func _blocked(foe: Vector2, ball: Vector2, dir: Vector2, kick: float, roll: Array, until: int) -> float:
	var along := (foe - ball).dot(dir)
	if along <= 0.0 or along > kick * float(roll[0][until]) + 10.0:
		return 0.0
	var t: int = mini((roll[0] as PackedFloat32Array).bsearch(along / kick), until)
	var early: int = (roll[0] as PackedFloat32Array).bsearch(along * 0.85 / kick)
	if roll[1][t] > OVER and roll[1][early] > OVER:
		return 0.0
	return maxf(12.0 + minf(STEP * t, STEP_MOST) - absf((foe - ball).cross(dir)), 0.0) * 3.0


## One of them played out from when it draws level with him: {} if it touches him on its way past, never gets in front, or he can't catch it.
func _run_on(try: Array, ball: Vector2, roll: Array, foes: PackedVector2Array) -> Dictionary:
	var man := OriginalLocomotion.new()
	_copy(try[8], man)
	var kick: float = try[6]
	var dir: Vector2 = try[7]
	var forward := Vector2(OriginalLocomotion.VECTORS[run]).normalized()
	var stage := 1
	var most := 0.0
	for t in range(int(try[2]) + 1, LONGEST):
		var to: Vector2 = ball + dir * kick * float(roll[0][t])
		if not EDGE.has_point(to):
			return {}
		var at := man.position_pixels()
		most = maxf(most, (to - at).dot(forward))
		stage = _next(stage, at, to)
		var way := _steer(stage, at, to)
		if way < 0:
			return {}
		man.tick_direction(way, man.maximum_speed)
		at = man.position_pixels()
		if at.distance_to(to) > 8.0 or roll[1][t] > 17.0:
			continue
		if stage < 2 or most < CLEAR:
			return {}
		var bad := float(try[0]) + t * 0.9 + maxf(40.0 - most, 0.0) + maxf(most - 80.0, 0.0) * 0.5
		bad += maxf(130.0 - absf(to.y - (0.0 if up else 1391.0)), 0.0) * 0.3   # the keeper's
		var his: float = (try[8] as OriginalLocomotion).position_pixels().distance_to(to)
		for foe in foes:   # somebody nearer to it than he is
			bad += maxf(his + 20.0 - foe.distance_to(to), 0.0) * 0.6
		return {"bad": bad, "spot": to, "way": dir, "kick": kick, "arrives": kick * (float(roll[0][t]) - float(roll[0][t - 1])), "time": t, "level": int(try[2]), "front": most, "ease": float(try[3])}
	return {}


static func _fixed(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x), roundi(p.y)) * 65536
