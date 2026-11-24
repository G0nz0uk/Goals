extends RefCounted
## $1a1b0-$1a31c goal-kick keeper, helpers $137bc and $14990.
## Normal keeper animation only; scheduler readiness and later AI external.
const Motion = preload("res://scripts/original_ball_motion.gd")
const Kernel = preload("res://scripts/original_goalkeeper.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")
const Formation = preload("res://scripts/original_formation.gd")
var mode := "start"
var side := 0
var controlled := false
var exit_x := 0
var target := Vector2i.ZERO
var desired_direction := 0
var requested_speed := 0
var quadrant := -1
var delay := 0
var timer := 0
var control_counter := 0
var cooldown := 0
var flag_2d1e := 0
var owner := false
var last_contact := false
var struck := false
var sounds: Array = []
var anchor := Vector2i(8,17)

func tick_action(ball: OriginalBallMotion, movement: OriginalKeeperLocomotion, touch: OriginalAftertouch, random: OriginalShooting, distance_squared: int, own_contact: bool) -> void:
	sounds.clear()
	last_contact = own_contact
	var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	var ball_xy := Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	if mode=="start":
		flag_2d1e = 1
		owner = true
		target = Vector2i(348 if exit_x<456 else 564,12 if side==0 else 1380)
		quadrant = -1
		mode = "approach"
	if mode=="approach":
		var state := Kernel.target_motion(position,target,ball_xy,{"speed":movement.speed_fixed>>16,"maximum":movement.maximum_speed,"requested_speed":requested_speed,"desired_direction":desired_direction,"quadrant":quadrant})
		requested_speed = int(state.requested_speed)
		desired_direction = int(state.desired_direction)
		quadrant = int(state.quadrant)
		if requested_speed==0 and (movement.speed_fixed>>16)==0: mode = "approach_return"
		return
	if mode=="approach_return":
		delay = 25
		mode = "wait25"
	if mode=="wait25":
		delay -= 1
		if delay<=0: mode = "place"
		return
	if mode=="place":
		ball.position_fixed = Vector2i(((348 if exit_x<456 else 564)<<16)|(ball.position_fixed.x&65535),((66 if side==0 else 1326)<<16)|(ball.position_fixed.y&65535))
		ball.height_fixed = 0
		ball.velocity_fixed = Vector2i.ZERO
		ball.vertical_velocity_fixed = 0
		ball_xy = Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
		desired_direction = int(Formation.word_bearing(position,ball_xy).direction)
		delay = 50
		mode = "wait50"
	if mode=="wait50":
		delay -= 1
		if delay<=0: mode = "runup_start"
		return
	if mode=="runup_start":
		requested_speed = movement.maximum_speed
		mode = "runup"
	if mode=="runup":
		var state := {"desired_direction":desired_direction,"quadrant":quadrant}
		Pursuit.steer(position,ball_xy,state)
		desired_direction = int(state.desired_direction)
		quadrant = int(state.quadrant)
		if distance_squared>144: return
		last_contact = true
		var result := Kernel.clearance(position,movement.speed_fixed,1415 if side==0 else -24,random)
		ball.velocity_fixed = result.velocity
		ball.vertical_velocity_fixed = int(result.vertical_velocity)
		movement.speed_fixed = int(result.speed_fixed)
		cooldown = int(result.cooldown)
		owner = false
		sounds.append([3,25])
		if controlled:
			touch.remaining = 25
			touch.shot_direction = desired_direction
			touch.cutoff = 0
		control_counter = 1
		requested_speed = 0
		flag_2d1e = 0
		timer = 15
		struck = true
		mode = "recovery"
	if mode=="recovery":
		timer = Motion.signed_word(timer-1)
		if timer<=0: mode = "normal_entry"

func animate(movement: OriginalKeeperLocomotion) -> void:
	movement.tick(Vector2(OriginalLocomotion.VECTORS[desired_direction])/1000.0,false,requested_speed)
