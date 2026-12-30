class_name OriginalOutfieldActor
extends RefCounted
## Original ground actions composed through return to normal scheduling.
## Header support included; aerial kick and full team arbitration are separate.
const Movement = preload("res://scripts/original_locomotion.gd")
const ControlBall = preload("res://scripts/original_ball_control.gd")
const Wait = preload("res://scripts/original_ai_wait.gd")
const Dribble = preload("res://scripts/original_ai_dribble.gd")
const Recipients = preload("res://scripts/original_recipient_ai.gd")
const Shooting = preload("res://scripts/original_shooting.gd")
const Ground = preload("res://scripts/original_ground_decision.gd")
const Tactics = preload("res://scripts/original_tactics.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")
const OwnerContact = preload("res://scripts/original_owner_contact.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
const Interruption = preload("res://scripts/original_interruption.gd")
const Header = preload("res://scripts/original_header.gd")
var header := Header.new()
var interruption := Interruption.new()
var interruption_update := false
var movement := Movement.new()
var mode := "normal"
var pending: Dictionary = {}
var wait_state: Dictionary = {}
var timer := 0
var desired_direction := 4
var requested_speed := 0
var cooldown := 0
var shot_wait := 0   # v2 (OutfieldTeam.shot_wait): updates on the ball before he may shoot; 0 the original's, at once
var on_ball := 0     # updates he has had the ball at his feet (OutfieldTeam.step counts)
var owner := 0
var action_player := -1 # A5-$4ea; distinct from last contact at A5-$4f6.
var kick_update := 0
var receiver_timer := 0
var receiver_cooldown := 0
var automatic_direction := -1
var speed_cap := 235
var quadrant := -1
var pursuit_timer := 0
var receive_countdown := 0
var last_contact := -1 # A5-$4f6, separately from action_player.
var contact_team_side := -1
var contact_ball := Vector2i.ZERO
var flags_byte := 0
var possession_action := false
var events: Array = []
## v2 (owner, 7 Dec: two players on one computer): player 2's controls while he plays this man,
## {"dir": 0-7 or -1, "fire_edge": fire just pressed}; empty: the computer's own decisions.
var human: Dictionary = {}
const StarTouch = preload("res://scripts/match/v2_star_touch.gd")
var star := 0   # v2: how close player 2 keeps the ball with him (GoalSimulation.star_grade); the computer doesn't use it

func begin_header() -> void:
	if not header.active: header.begin(movement)

func action_state() -> int:
	return interruption.action_state if interruption.action_state != 0 else header.action_state

func interrupt(kind: String) -> void:
	# The parent action stays on the source stack until recovery has finished.
	if interruption.action_state != 0: return
	owner = -1
	interruption.begin(kind)

func begin(action: Dictionary) -> void:
	pending = action.duplicate()
	mode = "action_start"

func begin_ground(ball: OriginalBallMotion, context: Dictionary) -> void:
	context.projections = Tactics.shot_projections(ball.position_fixed)
	var player := _position()
	var own := Recipients.build(player,context.teammates,7056,490000,int(context.self_index))
	var opposing := Recipients.build(player,context.opponents,0,490000)
	var delta := player-Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	var state := {"position":player,"direction":movement.direction,"desired_direction":desired_direction,
		"ball_distance_squared":delta.length_squared(),"sector":Tactics.ball_sector(ball.position_fixed),
		"side":int(context.side),"goal_y":int(context.goal_y),"preference_goal_y":int(context.preference_goal_y),
		"projection_left":int(context.projections.x),"projection_right":int(context.projections.z)}
	begin(Ground.choose(state,own,opposing,context.teammates,context.opponents,context.null_position))
	if pending.route != "pursuit": action_player = int(context.self_index) # $1b8bc

func _position() -> Vector2i:
	return Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)

func acquire(context: Dictionary) -> void:
	# Uncontrolled $1abe8 -> $1ac52; the caller then executes tick_action.
	owner = int(context.self_index)
	last_contact = owner
	contact_team_side = int(context.side)
	flags_byte &= 254
	speed_cap = movement.maximum_speed
	possession_action = true
	mode = "owner"

func _pursue(ball: OriginalBallMotion, limit: int = -1) -> void:
	var delta := _position()-Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	var metrics := Pursuit.ball_metrics(ball.velocity_fixed)
	var difference := (desired_direction-movement.direction)&7
	if difference > 4: difference = 8-difference
	var state := {"speed":movement.speed_fixed>>16,"direction":movement.direction,"maximum":movement.maximum_speed,
		"desired_direction":desired_direction,"requested_speed":(speed_cap if limit < 0 else limit)>>difference,"quadrant":quadrant,"timer":pursuit_timer}
	state = Pursuit.chase(_position(),ball.position_fixed,ball.velocity_fixed,ball.height_fixed,delta.length_squared(),int(metrics.direction),int(metrics.speed_word),state)
	desired_direction = int(state.desired_direction)
	requested_speed = int(state.requested_speed)
	quadrant = int(state.quadrant)
	pursuit_timer = int(state.timer)

func _recipient(ball: OriginalBallMotion, random: OriginalShooting, context: Dictionary) -> void:
	# $1a420: a pass-designated player still uses the normal dispatcher.
	receive_countdown = Motion.signed_word(receive_countdown-1)
	if receive_countdown <= 0:
		owner = -1
		mode = "normal"
		return
	var height := Motion.signed_word(ball.height_fixed>>16)
	var delta := _position()-Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	if cooldown <= 0 and height <= 22 and delta.length_squared() <= (81 if height <= 17 else 64):
		contact_ball = Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
		receive_countdown = 0
		acquire(context)
		return
	var difference := (desired_direction-movement.direction)&7
	if difference > 4: difference = 8-difference
	requested_speed = movement.maximum_speed>>difference
	# $1ab7e consumes RNG even when the difficulty gate skips pursuit.
	var gate := Motion.signed_word((random.next_word()&255)*int(context.difficulty))
	if gate <= 5000: _pursue(ball,movement.maximum_speed)

func _owner(ball: OriginalBallMotion, context: Dictionary) -> void:
	if owner != int(context.self_index):
		possession_action = false
		mode = "normal"
		return
	var height := Motion.signed_word(ball.height_fixed>>16)
	var delta := _position()-Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	var distance := delta.length_squared()
	if height > 22 or distance > 2500:
		owner = -1
		possession_action = false
		mode = "normal"
		return
	# v2: player 2's kept tap kicks from as far as player 1's does (GoalSimulation.v2_tap_kick; 22 Dec).
	if distance > 81 and distance <= 400 and height <= 10 and cooldown <= 0 and bool(human.get("fire_edge",false)) and bool(human.get("kept",false)):
		_human_ground(ball,context)
		return
	if star > 0 and distance <= StarTouch.REACH[star] and height <= 10 and int(human.get("dir",-1)) >= 0 and not bool(human.get("fire_edge",false)) \
			and StarTouch.turns(star,movement.direction,int(human.dir)):
		last_contact = int(context.self_index)
		contact_team_side = int(context.side)
		contact_ball = Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
		events.append("contact")
		desired_direction = int(human.dir)
		requested_speed = movement.maximum_speed
		speed_cap = movement.maximum_speed
		var speed := movement.speed_fixed>>16   # he's touched before he and the ball move on, player 1 after: so from where he'll be two updates on (by measurement)
		StarTouch.touch(ball,movement.fixed_position+Movement.VECTORS[desired_direction]*speed*2,speed,desired_direction,star)
		return
	if distance > (81 if height <= 17 else 64):
		if distance < 144: speed_cap = movement.maximum_speed
		_pursue(ball)
		return
	last_contact = int(context.self_index)
	contact_team_side = int(context.side)
	contact_ball = Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	events.append("contact")
	if cooldown > 0:
		_pursue(ball)
		return
	if height <= 10:
		if not human.is_empty():
			_human_ground(ball,context)
			return
		var steady := action_player
		begin_ground(ball,context)
		if on_ball < shot_wait and pending.route in ["action_1be3e","action_1be48"]:
			ControlBall.close_control(ball,movement.fixed_position,movement.speed_fixed>>16,movement.direction)   # he steadies himself
			action_player = steady
			cooldown = 1
			mode = "owner"
		return
	var result := OwnerContact.high_contact(ball,movement.fixed_position,{"direction":movement.direction,"desired_direction":desired_direction,
		"speed_fixed":movement.speed_fixed,"requested_speed":requested_speed,"cooldown":cooldown,"receive_countdown":receive_countdown})
	movement.speed_fixed = int(result.speed_fixed)
	desired_direction = int(result.desired_direction)
	requested_speed = int(result.requested_speed)
	cooldown = int(result.cooldown)
	receive_countdown = int(result.receive_countdown)
	if result.get("clear_owner",false): owner = -1
	if result.get("action_contact",false): action_player = int(context.self_index)
	if result.route != "unchanged":
		possession_action = false
		timer = int(result.timer)
		mode = str(result.route)

func _recover(starting: bool) -> void:
	if starting: possession_action = false
	var result := Wait.recovery_step(timer,starting)
	timer = int(result.remaining)
	mode = "normal" if result.normal else "recovery"

func _kick_metadata(context: Dictionary, clocked: bool) -> void:
	owner = -1
	cooldown = 10
	requested_speed = 0
	if clocked:
		action_player = int(context.self_index)
		kick_update = int(context.clock)
	events.append("kick")
	_recover(true)

func _wait(ball: OriginalBallMotion, random: OriginalShooting, context: Dictionary) -> void:
	var recipient: Dictionary = context.teammates[int(pending.get("player",0))]
	wait_state.has_ball = owner == int(context.self_index)
	var delta := _position()-Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	wait_state.distance_squared = delta.length_squared()
	wait_state.position = _position()
	wait_state.recipient = Vector2i(recipient.position_fixed.x>>16,recipient.position_fixed.y>>16)
	wait_state.requested_speed = requested_speed
	wait_state.desired_direction = desired_direction
	wait_state = Wait.step(wait_state,random)
	requested_speed = int(wait_state.requested_speed)
	desired_direction = int(wait_state.desired_direction)
	match wait_state.route:
		"close_control":
			ControlBall.close_control(ball,movement.fixed_position,movement.speed_fixed>>16,movement.direction)
			cooldown = 1
		"recovery_wait": _recover(true)
		"shot":
			# $1bb8c -> $14a4a is an aimed CHIP, not the ordinary shot.
			var goal := Vector2i(456,120 if int(context.side) != 0 else 1272)
			OriginalShooting.chip(ball,int(Recipients.preference(_position(),goal)[0]))
			_kick_metadata(context,false)
		"pass":
			ControlBall.pass_to(ball,movement.fixed_position,recipient.position_fixed,int(recipient.speed),int(recipient.direction))
			if int(context.get("pass_error",0)) > 0:
				_misplace(ball,int(context.pass_error),random)
			if int(recipient.role) != 0: owner = int(pending.player)
			cooldown = 10
			receiver_cooldown = 0
			receiver_timer = 100
			movement.phase = 256
			requested_speed = 0
			events.append("pass")
			_recover(true)

func tick_action(ball: OriginalBallMotion, random: OriginalShooting, touch: OriginalAftertouch, context: Dictionary) -> void:
	events.clear()
	interruption_update = interruption.mode != "normal"
	if interruption_update:
		interruption.tick_action(movement,bool(context.get("referee_wait",false)),int(context.get("control_counter",0)))
		if interruption.animation == "getup": requested_speed = 0
		return
	if header.active:
		var delta := _position()-Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
		if Header.contact_allowed(cooldown,delta.length_squared(),ball.vertical_velocity_fixed,ball.height_fixed,movement.phase):
			var result := Header.contact(ball,movement,int(context.goal_y),bool(context.get("controlled",false)),int(context.get("joy",-1)),int(context.get("fire",0)))
			cooldown = int(result.cooldown)
			owner = -1
			last_contact = int(context.self_index)
			contact_team_side = int(context.side)
			contact_ball = Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
			action_player = last_contact
			kick_update = int(context.clock)
			events.append("header")
		header.tick_action(movement)
		return
	if mode == "recipient":
		_recipient(ball,random,context)
		if mode != "owner": return
	if mode == "control_wait" or mode == "deflect_wait":
		timer = Motion.signed_word(timer-1)
		if timer <= 0: mode = "normal"
		return
	if mode == "owner":
		_owner(ball,context)
		if mode != "action_start": return
	if mode == "recovery":
		_recover(false)
		return
	if mode == "waiting":
		_wait(ball,random,context)
		return
	if mode != "action_start": return
	match pending.route:
		"pursuit":
			_pursue(ball)
			mode = "owner" if possession_action else "normal"
		"pass", "shot_decision":
			wait_state = {"kind":"pass" if pending.route == "pass" else "shot","starting":true,"difficulty":int(context.difficulty),"remaining":0}
			mode = "waiting"
			_wait(ball,random,context)
		"chip":
			OriginalShooting.chip(ball,int(pending.direction))
			_kick_metadata(context,false)
		"action_1be3e":
			var fractions: Vector2i = context.target_fractions
			if pending.has("fraction_x"): fractions = Vector2i(int(pending.fraction_x),int(pending.fraction_y))
			Shooting.close_goal_shot(ball,int(context.keeper_x),int(context.goal_y),fractions)
			_kick_metadata(context,true)
		"action_1be48":
			automatic_direction = random.goal_shot(ball,movement,touch,int(context.keeper_x),int(context.side),context.projections,absi(_position().y-int(context.goal_y)),int(context.skill))
			events.append("automatic_aftertouch")
			_kick_metadata(context,true)
		"human_shot":
			automatic_direction = random.goal_shot(ball,movement,touch,int(context.keeper_x),int(context.side),context.projections,absi(_position().y-int(context.goal_y)),int(context.skill))
			events.append("automatic_aftertouch")
			_kick_metadata(context,true)
		"human_long":
			automatic_direction = random.long_goal_kick(ball,movement,touch,int(context.goal_y),int(context.skill),false)
			events.append("automatic_aftertouch")
			_kick_metadata(context,true)
		"long_kick", "central_kick":
			automatic_direction = random.long_goal_kick(ball,movement,touch,int(context.goal_y),int(context.skill),pending.route == "central_kick")
			if int(context.get("pass_error",0)) > 0:
				# v2: long balls and clearances go astray too, but (owner, 8 Dec: "their defenders
				# will just kick the ball off for a corner or own goal") by LONG_ERROR at most, and
				# never so far that the ball turns back towards his own goal line.
				var aimed := ball.velocity_fixed
				_misplace(ball,mini(int(context.pass_error),LONG_ERROR),random)
				var forward := 1 if int(context.goal_y) > 696 else -1
				if aimed.y * forward > 0 and ball.velocity_fixed.y * forward < absi(aimed.y) / 2:
					ball.velocity_fixed = aimed
			events.append("automatic_aftertouch")
			_kick_metadata(context,true)
		"dribble":
			_dribble(ball,int(pending.direction))
			mode = "owner" if possession_action else "normal"

const LONG_ERROR := 20   # v2: degrees a long kick or clearance can stray at most

## v2 (GoalSimulation.v2_tuning): the pass goes up to `degrees` either way and 15% long or short.
func _misplace(ball: OriginalBallMotion, degrees: int, random: OriginalShooting) -> void:
	var angle := deg_to_rad(float(int(random.next_word() % (2 * degrees + 1)) - degrees))
	var scale := 0.85 + float(random.next_word() % 31) / 100.0
	var v := Vector2(ball.velocity_fixed).rotated(angle) * scale
	ball.velocity_fixed = Vector2i(roundi(v.x), roundi(v.y))


func _dribble(ball: OriginalBallMotion, direction: int) -> void:
	if direction < 0:
		Dribble.stop_ball(ball,movement.fixed_position,movement.speed_fixed>>16,movement.direction)
		cooldown = 1
		requested_speed = 0
	else:
		var result := Dribble.choose({"x":_position().x,"y":_position().y,"direction":movement.direction,"desired_direction":direction,"speed":movement.speed_fixed>>16,"maximum_speed":movement.maximum_speed,"cooldown":cooldown,"turn_timer":movement.turn_delay})
		desired_direction = int(result.desired_direction)
		requested_speed = int(result.requested_speed)
		speed_cap = int(result.cap)
		if result.route == "running_touch":
			ControlBall.running_touch(ball,movement.fixed_position,movement.speed_fixed>>16,int(result.control_direction))
			cooldown = 10
		elif result.route == "close_control":
			ControlBall.close_control(ball,movement.fixed_position,movement.speed_fixed>>16,int(result.control_direction))
			cooldown = 1

## v2, player 2 on the ball (two players on one computer): the stick dribbles with the computer
## side's own dribble; fire shoots when within SHOOT_RANGE of the goal and facing it (the computer's
## own shot, random.goal_shot), else passes to the nearest team-mate within 45 degrees of the way
## he is facing (as the computer's pass), else kicks it long up the pitch. v2's choices.
const SHOOT_RANGE := 380
const PASS_RANGE := 420

func _human_ground(ball: OriginalBallMotion, context: Dictionary) -> void:
	var d := int(human.get("dir",-1))
	if not bool(human.get("fire_edge",false)):
		_dribble(ball,d)
		mode = "owner"
		return
	var facing := d if d >= 0 else movement.direction
	var forward := Vector2(Movement.VECTORS[facing]).normalized()
	var me := _position()
	var to_goal := Vector2(456 - me.x, int(context.goal_y) - me.y)
	if absi(int(context.goal_y) - me.y) < SHOOT_RANGE and forward.dot(to_goal.normalized()) > 0.5:
		pending = {"route":"human_shot"}
		mode = "action_start"
		return
	var best := -1
	var best_d := INF
	for i in range(1,(context.teammates as Array).size()):
		if i == int(context.self_index):
			continue
		var mate: Dictionary = context.teammates[i]
		var delta := Vector2(mate.position - me)
		if delta.length() < 24.0 or delta.length() > PASS_RANGE or forward.dot(delta.normalized()) < 0.707:
			continue
		if delta.length() < best_d:
			best_d = delta.length()
			best = i
	if bool(human.get("keeper_pass",false)):   # v2: back to his keeper, no team-mate nearer that way
		var him: Dictionary = context.teammates[0]
		var delta := Vector2(him.position - me)
		if delta.length() >= 36.0 and delta.length() <= GoalSimulation.KEEPER_PASS and delta.length() < best_d and forward.dot(delta.normalized()) >= 0.9:
			ControlBall.pass_to(ball,movement.fixed_position,him.position_fixed,0,0)
			owner = -1
			cooldown = 10
			movement.phase = 256
			requested_speed = 0
			events.append("keeper_pass")
			_recover(true)
			return
	if best > 0:
		var mate: Dictionary = context.teammates[best]
		ControlBall.pass_to(ball,movement.fixed_position,mate.position_fixed,int(mate.speed),int(mate.direction))
		owner = best
		cooldown = 10
		receiver_cooldown = 0
		receiver_timer = 100
		movement.phase = 256
		requested_speed = 0
		events.append("pass")
		_recover(true)
		return
	pending = {"route":"human_long"}
	mode = "action_start"

func animate() -> void:
	if interruption_update:
		interruption.animate(movement,desired_direction,requested_speed)
	elif header.active:
		header.animate(movement)
	else:
		movement.tick_direction(desired_direction,requested_speed)
