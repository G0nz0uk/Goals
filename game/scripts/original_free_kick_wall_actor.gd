class_name OriginalFreeKickWallActor
extends RefCounted
## SR $1d260-$1d2e6: wall approach, release pursuit and timer.
## Ball contact and the shared 22-slot restart sweep are separate stages.
const Keeper = preload("res://scripts/original_goalkeeper.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")

var mode := "start"
var requested_speed := 0
var desired_direction := 0
var quadrant := 0
var moved_count := 0
var timer := 0
var pursuit_timer := 0

func step(movement: OriginalLocomotion, target: Vector2i, ball: Vector2i, team_state: int) -> void:
	moved_count = 0
	if mode in ["release","done","contact_pending"]: return
	if mode=="wait":
		if team_state==0:
			requested_speed = movement.maximum_speed
			timer = 25
			mode = "release"
		return
	mode = "approach"
	var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	var state := Keeper.target_motion(position,target,ball,{"speed":movement.speed_fixed>>16,"maximum":movement.maximum_speed,"requested_speed":requested_speed,"desired_direction":desired_direction,"quadrant":quadrant})
	requested_speed = int(state.requested_speed)
	desired_direction = int(state.desired_direction)
	quadrant = int(state.quadrant)
	if (target-position).length_squared()>=4: moved_count = 1
	if requested_speed==0:
		mode = "wait"
		if team_state==0:
			requested_speed = movement.maximum_speed
			timer = 25
			mode = "release"

func animate(movement: OriginalLocomotion) -> void:
	movement.tick_direction(desired_direction,requested_speed)

func tick_release(movement: OriginalLocomotion, ball_position: Vector2i, ball_velocity: Vector2i, ball_height: int, ball_direction: int, ball_speed: int, distance_squared: int, contact_cooldown: int = 1, opponent: Dictionary = {}) -> bool:
	assert(mode=="release")
	timer -= 1
	if timer<=0:
		mode = "done" # Source callback becomes A5-$7b0c, normal entry.
		return false
	var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	var state := Pursuit.decide(position,ball_position,ball_velocity,ball_height,distance_squared,ball_direction,ball_speed,{"speed":movement.speed_fixed>>16,"maximum":movement.maximum_speed,"requested_speed":requested_speed,"desired_direction":desired_direction,"direction":movement.direction,"quadrant":quadrant,"timer":pursuit_timer},opponent)
	requested_speed = int(state.requested_speed)
	desired_direction = int(state.desired_direction)
	quadrant = int(state.quadrant)
	pursuit_timer = int(state.timer)
	var height := ball_height>>16
	var contact_ready: bool = contact_cooldown<=0 and height<=22 and distance_squared<=(81 if height<=17 else 64)
	if contact_ready: mode = "contact_pending" # Shared $1abe8 acquisition must run next.
	return contact_ready
