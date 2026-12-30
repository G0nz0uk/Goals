class_name OriginalFreeKickDirectControl
extends RefCounted
## SR $1cffc/$1d046 controlled direct-free-kick wait before modal aim.
const Keeper = preload("res://scripts/original_goalkeeper.gd")

var mode := "start"
var desired_direction := 0
var requested_speed := 0
var quadrant := 0
var moved_count := 0
var controller_attached := false

func step(ball: OriginalBallMotion, movement: OriginalLocomotion, cooldown: int, distance_squared: int) -> bool:
	moved_count = 0
	if mode == "start":
		controller_attached = true
		requested_speed = movement.maximum_speed
		mode = "wait"
	assert(mode == "wait")
	var position := Vector2i(movement.fixed_position.x >> 16, movement.fixed_position.y >> 16)
	var ball_pixels := Vector2i(ball.position_fixed.x >> 16, ball.position_fixed.y >> 16)
	var state := Keeper.target_motion(position, ball_pixels, ball_pixels, {"speed":movement.speed_fixed >> 16,"maximum":movement.maximum_speed,"desired_direction":desired_direction,"requested_speed":requested_speed,"quadrant":quadrant})
	for key in ["requested_speed", "desired_direction", "quadrant"]: set(key, int(state[key]))
	if (ball_pixels - position).length_squared() >= 4: moved_count = 1
	var height := ball.height_fixed >> 16
	return cooldown <= 0 and height <= 22 and distance_squared <= (81 if height <= 17 else 64)

func animate(movement: OriginalLocomotion) -> void:
	movement.tick_direction(desired_direction, requested_speed)
