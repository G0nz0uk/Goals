extends RefCounted
## $1c696-$1c834 supporting throw-in actors. Tactics target/ranking external.
const Motion = preload("res://scripts/original_ball_motion.gd")
const BallControl = preload("res://scripts/original_ball_control.gd")
const Kernel = preload("res://scripts/original_goalkeeper.gd")
const Formation = preload("res://scripts/original_formation.gd")
var mode := "start"
var attacking := false
var target := Vector2i.ZERO
var desired_direction := 0
var requested_speed := 0
var quadrant := -1

static func radius_point(origin: Vector2i, destination: Vector2i, radius: int) -> Vector2i:
	# $13bfa: reflect against field limits before the caller's tighter clamp.
	var dx := Motion.signed_word(destination.x-origin.x)
	var dy := Motion.signed_word(destination.y-origin.y)
	var length := Motion.signed_word(BallControl.original_sqrt(Motion.signed_long(dx*dx+dy*dy)))
	if length<4:
		dx = 12
		dy = 0
		length = 12
	var x := Motion.signed_word(int(float(dx*radius)/length)+origin.x)
	var y := Motion.signed_word(int(float(dy*radius)/length)+origin.y)
	if x<0 or x>911: x = Motion.signed_word(origin.x-(x-origin.x))
	if y<0 or y>1391: y = Motion.signed_word(origin.y-(y-origin.y))
	return Vector2i(x,y)

func tick_action(movement: OriginalLocomotion, ball: OriginalBallMotion, exit_position: Vector2i, formation_target: Vector2i, is_nearest: bool, scheduler_dx_squared: int, team_state: int) -> void:
	if mode=="start":
		var delta := formation_target-exit_position
		# Attacking source compares inherited scheduler D2, NOT its just-computed
		# full formation distance. Preserve this asymmetry with defending players.
		if not is_nearest and (scheduler_dx_squared>=3600 if attacking else delta.length_squared()>=17424):
			mode = "ordinary_entry"
			return
		target = radius_point(exit_position,formation_target,60 if attacking else 132)
		target = Vector2i(clampi(target.x,60,852),clampi(target.y,60,1332))
		mode = "approach"
	var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	if mode=="approach":
		if team_state!=0:
			var ball_xy := Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
			var state := Kernel.target_motion(position,target,ball_xy,{"speed":movement.speed_fixed>>16,"maximum":movement.maximum_speed,"desired_direction":desired_direction,"requested_speed":requested_speed,"quadrant":quadrant})
			desired_direction = int(state.desired_direction)
			requested_speed = int(state.requested_speed)
			quadrant = int(state.quadrant)
			if (movement.speed_fixed>>16)!=0 or requested_speed!=0: return
		desired_direction = int(Formation.word_bearing(position,exit_position).direction)
		mode = "wait"
	if mode=="wait" and team_state==0: mode = "normal_start"

func animate(movement: OriginalLocomotion) -> void:
	movement.tick_direction(desired_direction,requested_speed)
