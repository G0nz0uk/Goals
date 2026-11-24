class_name OriginalFreeKickDirectActor
extends RefCounted
## SR $1cdd6/$1cde8: direct-free-kick taker approach and ownership entry.
## Shot choice/release after this callback remains external.
const Keeper = preload("res://scripts/original_goalkeeper.gd")

var mode := "start"
var target := Vector2i.ZERO
var desired_direction := 0
var requested_speed := 0
var quadrant := 0
var ball_anchor := Vector2i.ZERO
var owns_ball := false
var moved_count := 0

func step(ball: OriginalBallMotion, movement: OriginalLocomotion, team_side: int) -> void:
	moved_count = 0
	if mode=="done": return
	if mode=="start":
		target = Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
		mode = "approach"
	var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	var state := {"speed":movement.speed_fixed>>16,"maximum":movement.maximum_speed,"desired_direction":desired_direction,"requested_speed":requested_speed,"quadrant":quadrant}
	state = Keeper.target_motion(position,target,Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16),state)
	desired_direction = int(state.desired_direction)
	requested_speed = int(state.requested_speed)
	quadrant = int(state.quadrant)
	var difference := target-position
	if difference.length_squared()>=4: moved_count += 1
	if requested_speed!=0 or movement.speed_fixed>>16!=0: return
	ball_anchor = Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	desired_direction = 4 if team_side==0 else 0
	owns_ball = true
	mode = "done"

func animate(movement: OriginalLocomotion) -> void:
	movement.tick_direction(desired_direction,requested_speed)
