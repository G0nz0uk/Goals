class_name OriginalFreeKickDirectAIWait
extends RefCounted
## SR $1cffc -> $1ce3a/$1ce4c, then $1cf7e before AI shot selection.
const Keeper = preload("res://scripts/original_goalkeeper.gd")

var mode := "start"
var target := Vector2i.ZERO
var desired_direction := 0
var requested_speed := 0
var quadrant := 0
var moved_count := 0
var timer := 0
var owns_ball := false
var ball_anchor := Vector2i.ZERO

func step(ball: OriginalBallMotion, movement: OriginalLocomotion) -> bool:
	moved_count = 0
	if mode == "start":
		target = Vector2i(ball.position_fixed.x >> 16, ball.position_fixed.y >> 16)
		mode = "approach"
	if mode == "timer":
		timer -= 1
		return timer <= 0 # $1cf86 AI shot-selection boundary.
	assert(mode == "approach")
	var position := Vector2i(movement.fixed_position.x >> 16, movement.fixed_position.y >> 16)
	var ball_pixels := Vector2i(ball.position_fixed.x >> 16, ball.position_fixed.y >> 16)
	var state := Keeper.target_motion(position, target, ball_pixels, {"speed":movement.speed_fixed >> 16,"maximum":movement.maximum_speed,"desired_direction":desired_direction,"requested_speed":requested_speed,"quadrant":quadrant})
	for key in ["requested_speed", "desired_direction", "quadrant"]: set(key, int(state[key]))
	if (target - position).length_squared() >= 4: moved_count = 1
	if movement.speed_fixed >> 16 != 0 or requested_speed != 0: return false
	ball_anchor = ball_pixels
	owns_ball = true
	mode = "timer"
	timer = 24 # $1cf72 stores 25 and $1cf7e decrements in the same action.
	return false

func animate(movement: OriginalLocomotion) -> void:
	movement.tick_direction(desired_direction, requested_speed)
