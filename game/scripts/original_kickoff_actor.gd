class_name OriginalKickoffActor
extends RefCounted
## $132ca-$134c8 kickoff approach, control/AI aim, kick and protected release wait.
## Match/team-state changes and later normal dispatch are supplied externally.
const Keeper = preload("res://scripts/original_goalkeeper.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")
const BallControl = preload("res://scripts/original_ball_control.gd")
const Aim = preload("res://scripts/original_set_piece_aim.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
const Tables = preload("res://scripts/original_kickoff_tables.gd")
var mode := "approach"
var side := 0
var controlled := false
var desired_direction := 0
var requested_speed := 0
var quadrant := -1
var selected_direction := 0
var controller_charge := 0
var control_counter := 0
var action_state := 0
var timer := 0
var struck := false
var last_contact := false
var sounds: Array = []

func _steer(movement: OriginalLocomotion, ball_xy: Vector2i) -> void:
	var state := {"desired_direction":desired_direction,"quadrant":quadrant}
	Pursuit.steer(Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16),ball_xy,state)
	desired_direction = int(state.desired_direction)
	quadrant = int(state.quadrant)

func _kick(ball: OriginalBallMotion, movement: OriginalLocomotion, touch: OriginalAftertouch, direction: int, human: bool) -> void:
	var table: Array = Tables.KICKS[side]
	var index := direction*3
	var result := Aim.impulse(int(table[index]),int(table[index+1]),int(table[index+2]))
	ball.velocity_fixed = result.velocity
	ball.vertical_velocity_fixed = int(result.vertical_velocity)
	sounds.append([3,28])
	if human:
		if int(table[index+2])>150:
			touch.remaining = 25
			touch.shot_direction = selected_direction
			touch.cutoff = 0
		movement.phase = 256
		movement.speed_fixed = (80<<16)|(movement.speed_fixed&65535)
	control_counter = 1
	requested_speed = 0
	action_state = 5
	struck = true
	mode = "release_wait"
	timer = 5

func tick_action(ball: OriginalBallMotion, movement: OriginalLocomotion, touch: OriginalAftertouch, random: OriginalShooting, direction: int, fire: bool, button_charge: int, distance_squared: int, team_state: int, last_contact_own: bool) -> void:
	sounds.clear()
	controller_charge = button_charge
	last_contact = last_contact_own
	var ball_xy := Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	if mode == "approach":
		var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
		var state := Keeper.target_motion(position,ball_xy,ball_xy,{"speed":movement.speed_fixed>>16,"maximum":movement.maximum_speed,"requested_speed":requested_speed,"desired_direction":desired_direction,"quadrant":quadrant})
		desired_direction = int(state.desired_direction)
		quadrant = int(state.quadrant)
		requested_speed = 100 # Source overrides the ordinary braking request.
		var height := Motion.signed_word(ball.height_fixed>>16)
		if height>22 or distance_squared>(81 if height<=17 else 64): return
		last_contact = true
		if not controlled:
			_kick(ball,movement,touch,random.next_word()%8,false)
		else:
			requested_speed = 0
			mode = "brake"
	if mode == "brake":
		if Motion.signed_word(movement.speed_fixed>>16)!=0:
			_steer(movement,ball_xy)
			return
		mode = "aim"
	if mode == "aim":
		if not fire:
			selected_direction = direction if direction>=0 else 4 if side==0 else 0
			desired_direction = int(Tables.HEADINGS[side][selected_direction])
			return
		controller_charge = 20000
		mode = "face"
	if mode == "face":
		if movement.direction!=desired_direction: return
		_kick(ball,movement,touch,selected_direction,true)
	if mode == "release_wait":
		timer = Motion.signed_word(timer-1)
		if timer>0: return
		if team_state==0 and last_contact: return
		action_state = 0
		mode = "normal_start"

func animate(movement: OriginalLocomotion) -> void:
	movement.tick_direction(desired_direction,requested_speed)
