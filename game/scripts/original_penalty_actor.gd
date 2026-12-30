class_name OriginalPenaltyActor
extends RefCounted
## $1d7fa-$1da44: prepare, controller handover boundary, run-up and penalty strike.
## Match referee/keeper event and post-kick team-state release are separate.
const Keeper = preload("res://scripts/original_goalkeeper.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")
const SetPieces = preload("res://scripts/original_set_pieces.gd")
var mode := "normal"
var side := 0
var controlled := false
var requested_speed := 0
var desired_direction := 0
var quadrant := -1
var control_counter := 0
var cooldown := 0
var charge := 0
var lateral := 0
var controller_charge := 0
var automatic_direction := -1
var struck := false

func prepare(movement: OriginalLocomotion) -> void:
	mode = "prepare"
	quadrant = -1
	desired_direction = movement.direction

func begin_take() -> void:
	mode = "take_start"
	control_counter = 0 # Match root $1dfd0, outside the actor coroutine.

func _steer(movement: OriginalLocomotion, target: Vector2i) -> void:
	var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	var state := {"desired_direction":desired_direction,"quadrant":quadrant}
	Pursuit.steer(position,target,state)
	desired_direction = int(state.desired_direction)
	quadrant = int(state.quadrant)

func _strike(ball: OriginalBallMotion, movement: OriginalLocomotion, touch: OriginalAftertouch, random: OriginalShooting) -> void:
	var result := SetPieces.penalty_strike(ball,touch,side,charge,lateral,controlled,movement.direction,random)
	automatic_direction = int(result.automatic_direction)
	cooldown = int(result.cooldown)
	control_counter = 1
	requested_speed = 0
	struck = true
	mode = "recovery"

func tick_action(ball: OriginalBallMotion, movement: OriginalLocomotion, touch: OriginalAftertouch, random: OriginalShooting, fire: bool, button_charge: int, direction: int, distance_squared: int) -> void:
	controller_charge = button_charge
	var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	var ball_xy := Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	if mode == "prepare":
		var destination := Vector2i(456,1221 if side == 0 else 170)
		var state := Keeper.target_motion(position,destination,ball_xy,{"speed":movement.speed_fixed>>16,"maximum":movement.maximum_speed,"desired_direction":desired_direction,"requested_speed":requested_speed,"quadrant":quadrant})
		desired_direction = int(state.desired_direction)
		requested_speed = int(state.requested_speed)
		quadrant = int(state.quadrant)
		if requested_speed == 0 and (movement.speed_fixed>>16) == 0: mode = "prepare_return"
		return
	if mode == "prepare_return":
		control_counter = 1
		mode = "ready"
		return
	if mode == "take_start":
		requested_speed = 0 if controlled else movement.maximum_speed
		mode = "press" if controlled else "ai_runup"
	if mode == "press":
		if not fire: return
		mode = "release"
	if mode == "release":
		if fire: return
		var result := SetPieces.penalty_release_charge(button_charge)
		charge = int(result.charge)
		controller_charge = int(result.controller_charge)
		lateral = 0
		requested_speed = movement.maximum_speed
		mode = "runup"
	if mode in ["ai_runup","runup"]:
		_steer(movement,ball_xy)
		if distance_squared <= 81:
			if mode == "ai_runup":
				var result := SetPieces.penalty_parameters(random)
				charge = int(result.charge)
				lateral = int(result.lateral)
			_strike(ball,movement,touch,random)
		elif mode == "runup":
			lateral = SetPieces.penalty_steer(lateral,direction)

func animate(movement: OriginalLocomotion) -> void:
	movement.tick_direction(desired_direction,requested_speed)
