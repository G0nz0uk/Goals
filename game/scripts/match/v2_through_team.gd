class_name V2ThroughTeam
extends V2ThroughBall
## The through ball (V2ThroughBall) for a side the computer's routines run (GoalOutfieldTeam): player 2 on one computer or over
## LAN, and, played by the computer itself, its own teams. Experimental, v2 option match/through_ball "all" (28 Dec, the owner:
## "it would be good to try this too but keep as an experimental option").
## Same rules, figures and run as player 1's; a team going down the pitch has them turned round. The computer tries one only
## with a good passer (AI_PASSER), a free man ahead of him and nobody in the ball's way, and not again for AI_REST updates.
## Part of the simulation: whole updates and the match's own random numbers, drawn only with the option on.

const AI_PASSER := 84      # the computer's passer, at least
const AI_REST := 250       # updates between two of the computer's
const AI_GOAL := 260       # px from the goal: nearer than this he shoots or passes as before
const AI_HOLD := [12, 14]  # the run before the ball: 12 updates and up to 13 more
const AI_SPACE := 48       # px round where the runner is going with no opponent
## His judgement (the owner, 28 Dec: "let's see how intelegent the clever players are with high ratings"; before, 63 in 100 of the
## balls into space were lost whoever played them, and he played them all the same). He sees who would win the race to it
## (race_of), the truer the better a passer he is, and keeps the ball when it isn't his man. tests/through_judge.gd has the figures.
const AI_RACE := 22.0      # updates his man must have in hand
const AI_BLUR := 2.0       # updates out, either way, for each point of passing under 100
const AI_FAR := 125        # a ball into space takes no longer than this to be reached
const AI_VISION := 90      # from here up he looks either side of the way he faces too
const AI_AGAIN := 70       # updates before he looks for another, having kept it
const AI_LANE := 20        # px either side of the ball's way with none

## What V2ThroughBall reads of the simulation, for this team's man on the ball.
class Side:
	var players := []
	var player_actors := []
	var controlled_index := 0
	var movement: OriginalLocomotion
	var ball_motion: OriginalBallMotion
	var ball := Vector2.ZERO
	var passing_skills := []
	var v2_tired_stray := []
	var shooting: OriginalShooting
	var passing_target := -1
	var barred := -1
	var foes := PackedVector2Array()
	func v2_foes() -> PackedVector2Array:
		return foes
	func v2_barred_index() -> int:
		return barred

var kept := 0              # and thought better of (tests)
var by_computer := 0       # through balls the computer has played (tests)
var _of := Side.new()
var _ai_hold := 0
var _ai_rest := 0
var _ai_way := -1          # the way he looks
var _ai_out := 0.0         # how far out his eye is this time
var _judging := false


## A match with it off never gets here. True: the man on the ball has played it this update (the caller then treats it as his pass).
func turn(team: GoalOutfieldTeam, ball: OriginalBallMotion, random: OriginalShooting, touch: OriginalAftertouch, context: Dictionary) -> bool:
	up = team.side == 1
	var him: int = team.owner
	_of.players = team.actors.map(func(a): return a.movement)
	_of.player_actors = team.actors
	_of.ball_motion = ball
	_of.ball = Vector2(ball.position_fixed) / 65536.0
	_of.passing_skills = team.sample.get("passing_skills", [])
	_of.v2_tired_stray = team.tired_errors
	_of.shooting = random
	_of.barred = team.barred - 1
	_of.foes = PackedVector2Array((context.opponents as Array).slice(1).map(func(o): return Vector2(o.position)))
	var receiving: bool = him > 0 and team.actors[him - 1].receive_countdown > 0
	_of.passing_target = him - 1 if receiving else -1
	var ours := him > 0 and not receiving
	if ours:
		_of.controlled_index = him - 1
		_of.movement = team.actors[him - 1].movement
	var person: bool = not team.human.is_empty()
	var aim := int(team.human.get("dir", -1)) if person else -1
	if person:
		held = bool(team.human.get("through", false))
	else:
		_computer(team, ball, random, context, ours)
	if _of.movement == null:
		return false
	var actor: OriginalOutfieldActor = team.actors[_of.controlled_index]
	var far := (actor._position() - Vector2i(ball.position_fixed.x >> 16, ball.position_fixed.y >> 16)).length_squared()
	var reach: bool = ours and actor.cooldown <= 0 and actor.action_state() == 0 and far <= 400 and (ball.height_fixed >> 16) <= 10
	if not person:
		aim = _ai_way
	if not step(_of, aim, ours, reach):
		return false
	_judging = not person
	if not play(_of, aim):
		if not person:
			kept += 1
			_ai_rest = AI_AGAIN
		return false
	touch.remaining = 0
	actor.last_contact = him
	actor.action_player = him
	actor.contact_team_side = team.side
	actor.contact_ball = Vector2i(ball.position_fixed.x >> 16, ball.position_fixed.y >> 16)
	actor.kick_update = int(context.clock)
	actor.owner = runner + 1
	actor.cooldown = 10
	actor.receiver_cooldown = 0
	actor.receiver_timer = maxi(100, flight + 30)
	actor.movement.phase = 256
	actor.requested_speed = 0
	actor._recover(true)
	if not person:
		by_computer += 1
	return true


## The computer's own button: pressed when a run is on, let go a little later.
func _computer(team: GoalOutfieldTeam, ball: OriginalBallMotion, random: OriginalShooting, context: Dictionary, ours: bool) -> void:
	_ai_rest = maxi(_ai_rest - 1, 0)
	if _ai_hold > 0:
		_ai_hold -= 1
		held = _ai_hold > 0 and ours
		if not held:
			_ai_hold = 0
		return
	held = false
	if _ai_rest > 0 or not ours or running() or flight > 0 or int(context.clock) % 5 != 0:
		return
	var slot := _of.controlled_index + 1
	if slot >= _of.passing_skills.size() or int(_of.passing_skills[slot]) < AI_PASSER:
		return
	var me := _of.movement.position_pixels()
	if absf(me.y - (0.0 if up else 1391.0)) < AI_GOAL or (ball.height_fixed >> 16) > 10:
		return
	var passing := int(_of.passing_skills[slot])
	var facing: int = _of.movement.direction & 7
	var most := -INF
	_ai_way = -1
	for turned in ([0, 1, -1] if passing >= AI_VISION else [0]):
		choose(_of, (facing + turned) & 7)
		if runner < 0:
			continue
		var at: Vector2 = _of.players[runner].position_pixels()
		var to := (at + Vector2(OriginalLocomotion.VECTORS[run]).normalized() * 100.0).clamp(EDGE.position, EDGE.end)
		var space := INF
		for i in range(1, (context.opponents as Array).size()):
			var o := Vector2(context.opponents[i].position)
			if o.distance_to(to) < AI_SPACE or Geometry2D.get_closest_point_to_segment(o, me, to).distance_to(o) < AI_LANE:
				space = -INF
				break
			space = minf(space, o.distance_to(at))
		if space > most:
			most = space
			_ai_way = (facing + turned) & 7
	runner = -1
	if _ai_way < 0:
		return
	_ai_out = (float(int(random.next_word()) & 1023) / 511.5 - 1.0) * AI_BLUR * maxi(100 - passing, 0)
	held = true
	_ai_hold = AI_HOLD[0] + int(random.next_word()) % AI_HOLD[1]
	_ai_rest = AI_REST


## The computer's: into space when that is quick and his man wins the race, else to his feet when he wins that, else none.
func _choice(sim) -> Dictionary:
	if not _judging:
		return _weigh(sim)
	var best := _weigh(sim)
	if float(best.front) > 0.0:
		if int(best.time) <= AI_FAR and race_of(sim, best) + _ai_out >= AI_RACE:
			return best
		best = _to_feet(sim)
	return best if race_of(sim, best) + _ai_out >= AI_RACE else {}


## The runner's direction this update, or -1 when he plays as usual.
func way_of(index: int) -> int:
	return runner_way(_of, index - 1) if runner >= 0 and _of.movement != null else -1
