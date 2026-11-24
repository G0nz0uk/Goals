extends RefCounted
## SR $12da4 protest and $12eb2 send-off, including $12a50 protest motion.
## Adjudication and replacement of these callbacks belong to the match root.
const Motion = preload("res://scripts/original_ball_motion.gd")
const Formation = preload("res://scripts/original_formation.gd")
var mode := "stopping"
var requested_speed := 0
var desired_direction := 0
var quadrant := 0
var timer := 0
var action_state := 0

func begin(kind: String, movement: OriginalLocomotion) -> void:
	assert(kind in ["protest","send_off"])
	mode = "stopping" if kind=="protest" else "exit_first"
	if kind=="send_off":
		movement.phase = 0
		requested_speed = movement.maximum_speed
	else: requested_speed = 0

func stand(movement: OriginalLocomotion) -> void:
	mode = "hold"
	requested_speed = 0
	movement.phase = 0

func _pose_mode(next_mode: String, movement: OriginalLocomotion) -> void:
	mode = next_mode
	movement.phase = 0
	timer = 12

func _walk(movement: OriginalLocomotion, target: Vector2i) -> bool:
	var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	var bearing := Formation.word_bearing(position,target)
	if ((desired_direction-int(bearing.direction)+1)&7)>2 or quadrant!=int(bearing.quadrant):
		desired_direction = int(bearing.direction)
		quadrant = int(bearing.quadrant)
	var delta := Vector2i(Motion.signed_word(target.x-position.x),Motion.signed_word(target.y-position.y))
	return Motion.signed_long(delta.x*delta.x+delta.y*delta.y)<=576

func step(movement: OriginalLocomotion) -> void:
	if mode=="stopping":
		if Motion.signed_word(movement.speed_fixed>>16)!=0: return
		_pose_mode("protest",movement)
	if mode in ["protest","standing"]:
		timer = Motion.signed_word(timer-1)
		if timer<=0:
			_pose_mode("standing" if mode=="protest" else "protest",movement)
			timer -= 1 # Transition falls into the new callback in this update.
		return
	if mode=="exit_first":
		if not _walk(movement,Vector2i(0,696)): return
		mode = "exit_second"
		requested_speed = movement.maximum_speed
	if mode=="exit_second":
		if not _walk(movement,Vector2i(-204,696)): return
		movement.fixed_position.x = (-(10000<<16))|(movement.fixed_position.x&65535)
		timer = 50
		mode = "exit_wait"
	if mode=="exit_wait":
		timer = Motion.signed_word(timer-1)
		if timer<=0:
			mode = "inactive"
			action_state = -1

func animate(movement: OriginalLocomotion, final_scheduled_update: bool = false) -> void:
	# $136d2 stores the cleared action stack but $136dc still animates this slot.
	if mode=="inactive" and not final_scheduled_update: return
	if mode=="protest":
		movement.pose = 274
		var delta: Vector2i = OriginalLocomotion.VECTORS[movement.direction]*Motion.signed_word(movement.speed_fixed>>16)
		movement.fixed_position = Vector2i(Motion.signed_long(movement.fixed_position.x+delta.x),Motion.signed_long(movement.fixed_position.y+delta.y))
	else: movement.tick_direction(desired_direction,requested_speed)

