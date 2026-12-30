class_name GoalOutfieldTeam
extends RefCounted
## Playable ground/header adapter. Full original two-team scheduler, set pieces
## and aerial kick remain separate; deferred routes are explicit.
const Actor = preload("res://scripts/original_outfield_actor.gd")
const Decision = preload("res://scripts/original_team_decision.gd")
const OffBall = preload("res://scripts/original_off_ball.gd")
const Collision = preload("res://scripts/original_collision.gd")
const Formation = preload("res://scripts/original_formation.gd")
const Tactics = preload("res://scripts/original_tactics.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
var actors: Array = [] # Role 1..10; external records retain goalkeeper slot zero.
var owner := -1
var nearest := 1
var side := 0
var pass_error := 0   # v2 (GoalSimulation.v2_tuning): degrees a pass can go astray either way
var pass_errors: Array = []   # v2 (GoalSimulation.v2_skill_effects): the same for each player, from his passing
var skill_effects := false    # v2: GoalSimulation.v2_skill_effects (shooting counts more)
var tired_errors: Array = []  # v2 (MatchFlow.tired_effects): extra stray degrees for a tired player, by slot
## v2 option match/rough_play (owner, 13 Dec: "tired players can foul more ... or if a team is
## losing by lots they can create more fouls, but not all teams do this"): set by MatchFlow.
var rough := false           # this side goes in harder when well behind (about half the teams)
var behind := 0              # goals this side is behind by
var rough_on := false        # the option itself
var derby := 0               # v2 (MatchFlow.derby_mood): 1 more fouls, 2 lots, in a derby
var difficulty := 25 # Captured chip-wet A5-$2db6.
## v2 option match/close_down (owner, 12 Dec: "from kickoff I can run in a straight line to the
## keeper and shoot, no midfielder or defender tries to block me"). In the original only the
## player nearest the ball chases it ($1a7ae); when that is the man the runner has just passed,
## he chases from behind at the same top speed and never catches up, while the rest keep the
## tactic's shape. With this on, the nearest player goal-side of the ball (nearer his own goal
## than the ball and within CLOSE_RANGE) also takes the primary pursuit, so he steps out to meet
## the man on the ball; the original's own rules (contact, steal, slide, the level's chase gate)
## then decide what happens. Off: as the original.
var close_down := false
const CLOSE_RANGE := 220   # px from the ball
const CLOSE_GOAL_SIDE := 8 # px nearer his own goal than the ball, at least
var closer := -1           # this update's goal-side player (1-based), -1 none (tests)
var closer_route := ""     # the route he took this update (tests)
var sample: Dictionary
var roles: Array
var events: Array = []
var deferred: Array = []
var collisions: Array = []
## v2 (owner, 7 Dec: two players on one computer): player 2's controls, {"dir": 0-7 or -1, "fire":
## held}; empty: the computer plays this side (the original). Player 2 plays the man on the ball,
## else the one nearest it (the computer's own pick), as player 1's side switches; the others and
## the keeper stay the computer's. Set pieces stay the computer's.
var human: Dictionary = {}
## v2 (owner, 22 Dec, LAN: "the ball stuck to the players feet on the steam deck"): player 2's fire counted only on the update his
## foot was on the ball, a few in every dozen as he dribbles. Kept now, as player 1's tap is (GoalSimulation.v2_tap_buffer_on,
## option match/tap_buffer), until the ball is in reach or he loses it; with a pass on its way to him, FIRST_TIME updates, from
## FIRST_REACH px or nearer (player 1's own figures, V2_FIRST_TIME_WAIT and _REACH). TAP_KEPT is v2's.
const TAP_KEPT := 14
const FIRST_TIME := GoalSimulation.V2_FIRST_TIME_WAIT
const FIRST_REACH := GoalSimulation.V2_FIRST_TIME_REACH
var keep_tap := false
var through := V2ThroughTeam.new()   # v2 option match/through_ball "all"; does nothing while its `on` is false
var keeper_pass := false   # player 2 may pass back to his keeper now (GoalSimulation.v2_pass_to_keeper)
## v2 option match/computer_shot_delay (owner, 22 Dec: "I don't understand how the computer player can shoot so quickly if the ball
## instantly reaches him"): the original touches, chooses and shoots in one update. A computer player now has the ball
## SHOT_WAIT updates (a fifth of a second) before a shot along the ground; headers and volleys as they were. v2's figure.
const SHOT_WAIT := 10
var shot_wait := 0
var _tap_left := 0
var _tap_by := -1
var _tap_loose := false   # the kept tap is for a loose ball
var controlled := -1
var _fire_was := false
## v2 option match/no_double_touch (GoalSimulation.v2_barred): the player (1-10) who may not play the
## ball until someone else has, -1 no one. He goes back to his place; the next nearest goes for it.
var barred := -1

func _init(formation_roles: Array, statistics: Dictionary) -> void:
	roles = formation_roles
	sample = statistics
	for index in range(10):
		var actor := Actor.new()
		actor.movement.fixed_position = Tactics.target(roles,index+1,6,side)*65536
		actor.movement.direction = 4
		actor.movement.maximum_speed = int(sample.maximum_speeds[index+1])
		actor.desired_direction = 4
		actor.owner = -1
		actors.append(actor)
	var best := 0x7fffffff
	for index in range(10):
		var distance: int = (actors[index]._position()-Vector2i(456,706)).length_squared()
		if distance < best:
			best = distance
			nearest = index+1

static func record(movement: OriginalLocomotion, role: int, ball: Vector2i, cooldown: int, action_state: int = 0) -> Dictionary:
	var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	return {"position":position,"position_fixed":movement.fixed_position,"distance_squared":(position-ball).length_squared(),
		"speed":movement.speed_fixed>>16,"speed_fixed":movement.speed_fixed,"direction":movement.direction,"role":role,
		"active":true,"controlled":false,"action_state":action_state,"cooldown":cooldown,"receive_timer":0,"quadrant":-1}

func records(ball: Vector2i, keeper_position: Vector2i) -> Array:
	var result: Array = [{"position":keeper_position,"position_fixed":keeper_position*65536,"distance_squared":(keeper_position-ball).length_squared(),
		"speed":0,"speed_fixed":0,"direction":4,"role":0,"active":true,"controlled":false,"action_state":0,"cooldown":0,"receive_timer":0,"quadrant":-1}]
	for index in range(actors.size()):
		var actor: OriginalOutfieldActor = actors[index]
		var row := record(actor.movement,index+1,ball,actor.cooldown,actor.action_state())
		row.receive_timer = actor.receive_countdown
		result.append(row)
	return result

func _formation(actor: OriginalOutfieldActor, index: int, ball: OriginalBallMotion, clock: int, own_contact: bool, contested: bool, moved: int) -> int:
	var position := actor._position()
	var xy := Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	var delta := xy-position
	var target := Tactics.target(roles,index,Tactics.ball_sector(ball.position_fixed),side,owner,contested)
	var state := Formation.ordinary(position,target,xy,ball.height_fixed,own_contact,
		{"speed":actor.movement.speed_fixed>>16,"maximum":actor.movement.maximum_speed,"desired_direction":actor.desired_direction,
		"requested_speed":actor.requested_speed,"quadrant":actor.quadrant,"player_index":index,"tested_index":clock%25,"moved_count":moved},
		Vector2i(Motion.signed_word(delta.x*delta.x),Motion.signed_word(delta.length_squared())))
	actor.desired_direction = int(state.desired_direction)
	actor.requested_speed = int(state.requested_speed)
	actor.quadrant = int(state.quadrant)
	return int(state.moved_count)

## v2 (close_down): the outfield player, not the nearest to the ball (he chases already), nearest
## the ball among those at least CLOSE_GOAL_SIDE px nearer their own goal than it and within
## CLOSE_RANGE; -1 if none. From the records at the start of the update.
func _goal_side(own: Array, ball: Vector2i) -> int:
	var own_goal_y := 0 if side == 0 else 1391
	var best := CLOSE_RANGE * CLOSE_RANGE
	var pick := -1
	for index in range(1, 11):
		if index == nearest or index == controlled:
			continue
		var actor: OriginalOutfieldActor = actors[index-1]
		if actor.action_state() != 0 or actor.mode != "normal":
			continue
		var p := actor._position()
		if absi(p.y - own_goal_y) > absi(ball.y - own_goal_y) - CLOSE_GOAL_SIDE:
			continue
		var d := (p - ball).length_squared()
		if d < best:
			best = d
			pick = index
	return pick

func _nearest_but(own: Array, not_him: int) -> int:
	var pick := nearest
	var best := 4000000
	for index in range(1, 11):
		if index != not_him and actors[index-1].action_state() == 0 and int(own[index].distance_squared) < best:
			best = int(own[index].distance_squared)
			pick = index
	return pick


func step(ball: OriginalBallMotion, random: OriginalShooting, touch: OriginalAftertouch, context: Dictionary) -> void:
	events.clear()
	deferred.clear()
	collisions.clear()
	if bool(context.keeper_holds): owner = 0
	elif owner == 0 or bool(context.opponent_owner): owner = -1
	var ball_xy := Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	var own := records(ball_xy,context.keeper_position)
	if barred > 0:
		if owner == barred: owner = -1
		if nearest == barred: nearest = _nearest_but(own, barred)
	var next_nearest := nearest
	var best := 4000000
	var moved := 0
	var fire_edge := false
	controlled = -1
	if not human.is_empty():
		controlled = owner if owner > 0 else nearest
		fire_edge = bool(human.get("fire",false)) and not _fire_was
		_fire_was = bool(human.get("fire",false))
		if fire_edge:
			_tap_left = TAP_KEPT if keep_tap and owner > 0 else 0
			if _tap_left > 0 and actors[owner-1].receive_countdown > 0:   # a pass to him: a first-time kick
				_tap_left = FIRST_TIME if int(own[owner].distance_squared) <= FIRST_REACH * FIRST_REACH else 0
			_tap_by = owner
			_tap_loose = false
			if keep_tap and owner <= 0 and controlled > 0 and not bool(context.keeper_holds) and actors[controlled-1].action_state() == 0 \
					and GoalSimulation.first_time_ball(ball, actors[controlled-1].movement, context.opponents.slice(1).map(func(o): return o.position_fixed), int(context.opponent_index)):
				_tap_left = FIRST_TIME + 10   # (from the press; player 1's from letting go) a loose ball he is about to meet: a first-time kick, not a slide (22 Dec, as player 1)
				_tap_by = controlled
				_tap_loose = true
		elif _tap_left > 0:
			_tap_left = _tap_left - 1 if owner == _tap_by or (_tap_loose and owner <= 0) else 0
	else:
		_tap_left = 0
	var through_kick := through.on and through.turn(self, ball, random, touch, context)
	var through_man := owner
	closer = -1
	if close_down and bool(context.opponent_owner):
		closer = _goal_side(own, ball_xy)
	for index in range(1,11):
		var actor: OriginalOutfieldActor = actors[index-1]
		if actor.cooldown > 0: actor.cooldown -= 1
		if index == barred: actor.cooldown = maxi(actor.cooldown, 2)
		ball_xy = Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
		own[index] = record(actor.movement,index,ball_xy,actor.cooldown,actor.action_state())
		own[index].receive_timer = actor.receive_countdown
		if index != barred and actor.action_state() == 0 and int(own[index].distance_squared) < best:
			best = int(own[index].distance_squared)
			next_nearest = index
		var metrics := Pursuit.ball_metrics(ball.velocity_fixed)
		var env := {"side":side,"self_index":index,"clock":int(context.clock),"difficulty":difficulty,
			"goal_y":1391 if side == 0 else 0,"preference_goal_y":1415 if side == 0 else -24,"keeper_x":int(context.enemy_keeper_x),"skill":maxi(GoalSimulation.shot_skill(int(sample.shooting_skills[index]), skill_effects) - 2 * _tired_error(index), 0),
			"target_fractions":Vector2i.ZERO,"projections":Tactics.shot_projections(ball.position_fixed),
			"teammates":own,"opponents":context.opponents,"null_position":Vector2i.ZERO,"pass_error":(int(pass_errors[index]) if index < pass_errors.size() else pass_error) + _tired_error(index)}
		actor.owner = owner
		actor.shot_wait = shot_wait
		if owner != index or actor.receive_countdown > 0:
			actor.on_ball = 0
		elif actor.on_ball > 0 or int(own[index].distance_squared) <= 169:
			actor.on_ball += 1
		actor.events.clear()
		var p2 := index == controlled
		actor.human = {"dir":int(human.get("dir",-1)),"fire_edge":fire_edge or (_tap_left > 0 and index == _tap_by and owner == index),"kept":keep_tap,"keeper_pass":keeper_pass} if p2 else {}
		var skip_action := false
		if through_kick and index == through_man:   # v2: his through ball, played above
			actor.events.append("pass")
			actor.owner = through.runner + 1
			skip_action = true
		var through_way := through.way_of(index) if through.on and actor.action_state() == 0 and actor.interruption.mode == "normal" and not actor.header.active else -1
		if through_way >= 0:   # v2: his run on to a through ball
			if actor.receive_countdown > 0: actor.receive_countdown -= 1
			actor.desired_direction = through_way
			actor.requested_speed = through.runner_speed(actor.movement.maximum_speed)
			skip_action = true
		if not skip_action and actor.mode == "normal" and actor.interruption.mode == "normal" and not actor.header.active:
			var selected := Decision.dispatch(own,index,ball_xy,ball.height_fixed>>16,owner,bool(context.opponent_owner),nearest,int(context.clock)%25,int(metrics.direction),int(metrics.speed_word),0)
			var route: String = selected.route
			if index == closer and route in ["formation","secondary_pursuit"]:
				route = "primary_pursuit"
			if index == barred:
				route = "formation"
			if route == "primary_pursuit":
				var enemy: Dictionary = {}
				if int(context.opponent_index) >= 0: enemy = context.opponents[int(context.opponent_index)]
				var state: Dictionary = own[index].duplicate()
				state.merge({"ball":ball_xy,"height":ball.height_fixed>>16,"speed_word":int(metrics.speed_word),"side":side,
					"stat184":int(sample.aerial_skills[index]),"stat188":int(sample.contact_skills[index]),"difficulty":difficulty,
					"opponent":enemy,"opponent_nearest_distance":int(context.opponent_nearest_distance)},true)
				var choice := OffBall.choose(state,random)
				route = str(choice.route)
				if route == "collision":
					var other: Dictionary = enemy.duplicate()
					other.owner = true
					other.interruption = "none"
					state.requested_speed = actor.requested_speed
					var result := Collision.resolve(int(choice.outcome),state,other,random)
					actor.movement.speed_fixed = int(result.actor.speed_fixed)
					actor.requested_speed = int(result.actor.requested_speed)
					collisions.append({"index":int(context.opponent_index),"state":result.opponent})
					events.append({"kind":"collision","player":index,"interruption":str(result.opponent.interruption)})
					route = str(result.route)
					if route == "collision_wait":
						actor.timer = int(result.actor.timer)
						actor.mode = "control_wait"
						skip_action = true
			if index == closer: closer_route = route
			match route:
				"acquire", "steal":
					actor.acquire(env)
					owner = index
					events.append({"kind":"acquired","player":index,"distance_squared":int(own[index].distance_squared),"height":ball.height_fixed>>16,"cooldown":actor.cooldown})
				"owner":
					actor.mode = "recipient" if actor.receive_countdown > 0 else "owner"
				"formation": moved = _formation(actor,index,ball,int(context.clock),int(context.last_touch_side)==side,bool(context.opponent_owner),moved)
				"pursuit", "secondary_pursuit":
					# $1ab7e difficulty gate; secondary entry already calls $1b106.
					# The original computes its speed request BEFORE the RNG gate.
					var turn := (actor.desired_direction-actor.movement.direction)&7
					if turn > 4: turn = 8-turn
					actor.requested_speed = actor.movement.maximum_speed>>turn
					if route == "secondary_pursuit" or Motion.signed_word((random.next_word()&255)*difficulty) <= 5000:
						var motion := Pursuit.update(actor._position(),ball.position_fixed,ball.velocity_fixed,ball.height_fixed,int(own[index].distance_squared),int(metrics.direction),int(metrics.speed_word),
							{"speed":actor.movement.speed_fixed>>16,"direction":actor.movement.direction,"maximum":actor.movement.maximum_speed,"desired_direction":actor.desired_direction,"requested_speed":actor.requested_speed,"quadrant":actor.quadrant,"timer":actor.pursuit_timer},
							context.opponents[int(context.opponent_index)] if int(context.opponent_index) >= 0 else {})
						actor.desired_direction = int(motion.desired_direction)
						actor.requested_speed = int(motion.requested_speed)
						actor.quadrant = int(motion.quadrant)
						actor.pursuit_timer = int(motion.timer)
				"header": actor.begin_header()
				"aerial_kick": deferred.append({"kind":route,"player":index})
			# Player 2's man off the ball runs where the stick says (he still takes the ball when
			# it comes to him, heads and volleys as the computer's would).
			if p2 and route in ["formation","pursuit","secondary_pursuit","primary_pursuit"]:
				var d := int(human.get("dir",-1))
				if d >= 0:
					actor.desired_direction = d
					actor.requested_speed = actor.movement.maximum_speed
				else:
					actor.requested_speed = 0
			# Player 2's fire off the ball: a slide tackle (as player 1's tap, v2_slide), run by
			# the computer's slides (v2_ai_slide: contact, fouls) as its own "aerial_kick" is.
			if p2 and fire_edge and not (_tap_loose and _tap_left > 0) and index != barred and owner != index and route != "aerial_kick" and (ball.height_fixed>>16) < 12:
				deferred.append({"kind":"aerial_kick","player":index})
		if not skip_action: actor.tick_action(ball,random,touch,env)
		owner = actor.owner
		for event in actor.events:
			events.append({"kind":event,"player":index})
			if event == "pass" and owner > 0:
				var recipient: OriginalOutfieldActor = actors[owner-1]
				recipient.receive_countdown = actor.receiver_timer
				recipient.cooldown = actor.receiver_cooldown
		actor.animate()
	nearest = next_nearest

func state() -> Dictionary:
	var result: Array = []
	for actor in actors:
		result.append({"position":[actor.movement.fixed_position.x,actor.movement.fixed_position.y],"direction":actor.movement.direction,
			"speed_fixed":actor.movement.speed_fixed,"pose":actor.movement.pose,"mode":actor.mode,"cooldown":actor.cooldown,"interruption":actor.interruption.mode})
	return {"owner":owner,"nearest":nearest,"actors":result,"events":events.duplicate(true),"deferred":deferred.duplicate(true)}


func _tired_error(index: int) -> int:
	return int(tired_errors[index]) if index < tired_errors.size() else 0
