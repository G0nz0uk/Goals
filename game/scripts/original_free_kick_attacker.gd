class_name OriginalFreeKickAttacker
extends RefCounted
## SR $1d138-$1d18e: selected attacking support player at a direct free kick.
const ThrowSupport = preload("res://scripts/original_throw_support.gd")
const Keeper = preload("res://scripts/original_goalkeeper.gd")
const Formation = preload("res://scripts/original_formation.gd")

var mode := "start"
var target := Vector2i.ZERO
var requested_speed := 0
var desired_direction := 0
var quadrant := 0
var moved_count := 0

func step(movement: OriginalLocomotion, foul: Vector2i, ball: Vector2i, team_state: int) -> void:
	moved_count = 0
	if mode == "start":
		var position := Vector2i(movement.fixed_position.x >> 16, movement.fixed_position.y >> 16)
		target = ThrowSupport.radius_point(foul, position, 84)
		target = Vector2i(clampi(target.x, 60, 852), clampi(target.y, 60, 1332))
		mode = "approach"
	if mode == "hold": return
	assert(mode == "approach")
	var position := Vector2i(movement.fixed_position.x >> 16, movement.fixed_position.y >> 16)
	if team_state != 0:
		var state := Keeper.target_motion(position, target, ball, {"speed":movement.speed_fixed >> 16,"maximum":movement.maximum_speed,"desired_direction":desired_direction,"requested_speed":requested_speed,"quadrant":quadrant})
		requested_speed = int(state.requested_speed)
		desired_direction = int(state.desired_direction)
		quadrant = int(state.quadrant)
		if (target - position).length_squared() >= 4: moved_count = 1
		if movement.speed_fixed >> 16 != 0 or requested_speed != 0: return
	desired_direction = int(Formation.word_bearing(position, foul).direction)
	mode = "hold"

func animate(movement: OriginalLocomotion) -> void:
	movement.tick_direction(desired_direction, requested_speed)
