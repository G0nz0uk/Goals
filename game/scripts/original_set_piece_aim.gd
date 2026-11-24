class_name OriginalSetPieceAim
extends RefCounted
## $1e3c0 impulse and $1e4bc-$1e5ec aiming input. Modal display loop is separate.
const Motion = preload("res://scripts/original_ball_motion.gd")
const Table = preload("res://scripts/original_aim_table.gd")

static func _index(angle: int) -> int:
	var value := Motion.signed_word(angle)
	if value < 0: value = Motion.signed_word(value+360)
	assert(value >= 0 and value < 360)
	return value*2

static func impulse(yaw: int, elevation: int, power: int) -> Dictionary:
	var vertical_index := _index(elevation)
	var horizontal_index := _index(yaw)
	var strength := Motion.signed_word(power)
	var vertical: int = Table.VALUES[vertical_index]*strength
	var horizontal := Motion.signed_word(int(float(Motion.signed_word(-Table.VALUES[vertical_index+1])*strength)/1000.0))
	return {"velocity":Vector2i(Table.VALUES[horizontal_index]*horizontal,Table.VALUES[horizontal_index+1]*horizontal),"vertical_velocity":vertical}

static func adjust(initial: Dictionary, direction: int, fire: bool) -> Dictionary:
	var state := initial.duplicate()
	state.acceleration = mini(int(state.acceleration),80)
	var joy := Motion.signed_word(direction)
	if joy < 0:
		state.latch = 0
		state.acceleration = 16
		return state
	var right := ((joy-1)&7) < 3
	var left := ((joy-5)&7) < 3
	if right or left:
		if fire:
			if int(state.latch) == 0:
				state.pending_key = 32
				state.latch = 1
			return state
		state.yaw = Motion.signed_word(int(state.yaw)+((int(state.acceleration)>>4)*(1 if right else -1)))
		state.acceleration = Motion.signed_word(int(state.acceleration)+1)
		state.yaw = mini(int(state.yaw),int(state.yaw_max)) if right else maxi(int(state.yaw),int(state.yaw_min))
	var north := ((joy+1)&7) < 3
	var south := ((joy-3)&7) < 3
	if north or south:
		var key := "elevation" if fire else "power"
		var amount := int(state.acceleration)>>(4 if fire else 1)
		state[key] = Motion.signed_word(int(state[key])+amount*(1 if north else -1))
		state.acceleration = Motion.signed_word(int(state.acceleration)+1)
		state[key] = mini(int(state[key]),int(state[key+"_max"])) if north else maxi(int(state[key]),int(state[key+"_min"]))
	return state
