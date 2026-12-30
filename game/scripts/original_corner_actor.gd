extends RefCounted
## $1ca78-$1cbdc corner taker. Modal choice and parent-stack identity external.
const Keeper = preload("res://scripts/original_goalkeeper.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
const Parameters = preload("res://scripts/original_corner_kick.gd")
const Aim = preload("res://scripts/original_set_piece_aim.gd")
var mode := "start"
var controlled := true
var exit_position := Vector2i.ZERO
var target := Vector2i.ZERO
var desired_direction := 0
var requested_speed := 0
var quadrant := -1
var timer := 0
var control_counter := 0
var action_state := 0
var flag_2d1e := 0
var controller_charge := 0
var handover_count := 0
var last_contact := false
var struck := false
var shot_position := Vector2i.ZERO
var modal_parameters: Array = []
var modal_requests: Array = []
var sounds: Array = []
var anchor := Vector2i(8,17)

func tick_action(ball: OriginalBallMotion, movement: OriginalLocomotion, touch: OriginalAftertouch, random: OriginalShooting, distance_squared: int, own_contact: bool, selection: Variant = null, parent_matches: bool = true) -> void:
	modal_requests.clear()
	sounds.clear()
	last_contact = own_contact
	var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	var ball_xy := Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	if mode=="start":
		if controlled: handover_count += 1
		target = Vector2i(-24 if exit_position.x<=456 else 936,-24 if exit_position.y<=696 else 1416)
		mode = "approach"
	if mode=="approach":
		var state := Keeper.target_motion(position,target,ball_xy,{"speed":movement.speed_fixed>>16,"maximum":movement.maximum_speed,"requested_speed":requested_speed,"desired_direction":desired_direction,"quadrant":quadrant})
		requested_speed = int(state.requested_speed)
		desired_direction = int(state.desired_direction)
		quadrant = int(state.quadrant)
		if (movement.speed_fixed>>16)!=0 or requested_speed!=0: return
		timer = 37
		mode = "wait"
	if mode=="wait":
		timer = Motion.signed_word(timer-1)
		if timer>0: return
		if controlled: handover_count += 1
		flag_2d1e = 1
		mode = "runup"
	if mode=="runup":
		if distance_squared>81:
			requested_speed = movement.maximum_speed
			var state := {"desired_direction":desired_direction,"quadrant":quadrant}
			Pursuit.steer(position,ball_xy,state)
			desired_direction = int(state.desired_direction)
			quadrant = int(state.quadrant)
			return
		requested_speed = 0
		if controlled:
			modal_parameters = Parameters.human_parameters(ball_xy)
			controller_charge = 20000
			modal_requests.append(modal_parameters.duplicate())
			mode = "modal"
		else:
			var plan := Parameters.automatic_plan(ball_xy,random)
			selection = Vector3i(int(plan.angle),int(plan.loft),int(plan.power))
			mode = "strike"
	if mode=="modal":
		if selection==null: return
		mode = "strike"
	if mode=="strike":
		var impulse := Aim.impulse(selection.x,selection.y,selection.z)
		ball.velocity_fixed = impulse.velocity
		ball.vertical_velocity_fixed = int(impulse.vertical_velocity)
		if controlled:
			touch.remaining = 25
			touch.shot_direction = 6 if Motion.signed_word(ball.velocity_fixed.x>>16)<0 else 2
			touch.cutoff = 0
		sounds.append([3,28])
		flag_2d1e = 0
		last_contact = true
		shot_position = ball_xy
		control_counter = 1
		action_state = 5
		struck = true
		mode = "protected_wait"
	if mode=="protected_wait":
		if not parent_matches or not last_contact:
			action_state = 0
			mode = "normal_start" if parent_matches else "parent_changed"

func animate(movement: OriginalLocomotion) -> void:
	if mode!="modal": movement.tick_direction(desired_direction,requested_speed)
