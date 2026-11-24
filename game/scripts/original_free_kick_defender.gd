class_name OriginalFreeKickDefender
extends RefCounted
## SR $1d192-$1d25c ordinary defender during a direct free kick (team state 10).
const ThrowSupport = preload("res://scripts/original_throw_support.gd")
const Keeper = preload("res://scripts/original_goalkeeper.gd")
const Formation = preload("res://scripts/original_formation.gd")

var mode := "start"
var target := Vector2i.ZERO
var requested_speed := 0
var desired_direction := 0
var quadrant := 0
var moved_count := 0

func step(movement: OriginalLocomotion, formation_target: Vector2i, foul: Vector2i, ball: Vector2i, team_state: int, role: int, tested_role: int = -1) -> void:
	moved_count = 0
	var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	if mode=="start":
		assert(team_state==10)
		if (formation_target-foul).length_squared()>=17424:
			mode = "formation"
		else:
			target = ThrowSupport.radius_point(foul,position,132)
			target = Vector2i(clampi(target.x,60,852),clampi(target.y,60,1332))
			mode = "approach"
	if mode=="wait":
		if team_state==0: mode = "done"
		return
	if mode=="formation":
		var initial := {"speed":movement.speed_fixed>>16,"maximum":movement.maximum_speed,"desired_direction":desired_direction,"requested_speed":requested_speed,"quadrant":quadrant,"moved_count":0,"tested_index":tested_role,"player_index":role}
		var state := Formation.ordinary(position,formation_target,ball,0,false,initial,Vector2i.ZERO)
		requested_speed = int(state.requested_speed)
		desired_direction = int(state.desired_direction)
		quadrant = int(state.quadrant)
		moved_count = int(state.moved_count)
		return
	assert(mode=="approach")
	var state := Keeper.target_motion(position,target,ball,{"speed":movement.speed_fixed>>16,"maximum":movement.maximum_speed,"desired_direction":desired_direction,"requested_speed":requested_speed,"quadrant":quadrant})
	requested_speed = int(state.requested_speed)
	desired_direction = int(state.desired_direction)
	quadrant = int(state.quadrant)
	if (target-position).length_squared()>=4: moved_count = 1
	if movement.speed_fixed>>16==0 and requested_speed==0:
		desired_direction = int(Formation.word_bearing(position,foul).direction)
		mode = "wait"

func animate(movement: OriginalLocomotion) -> void:
	movement.tick_direction(desired_direction,requested_speed)
