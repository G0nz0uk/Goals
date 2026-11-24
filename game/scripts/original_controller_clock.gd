class_name OriginalControllerClock
extends RefCounted
## $b08c-$b156 decoded joystick state, sampled by the original VBL callback.
## Call once per controller poll, not implicitly once per football update.
const Motion = preload("res://scripts/original_ball_motion.gd")
const KEYS := ["direction","fire_word","field_4","held_ticks","released_ticks","previous_fire","mode","previous_direction","stable_ticks","direction_ticks","remembered_direction"]

static func sample(initial: Dictionary, direction: int, fire: bool) -> Dictionary:
	var state := initial.duplicate()
	state.direction = Motion.signed_word(direction)
	if int(state.direction) == int(state.previous_direction):
		state.stable_ticks = Motion.signed_word(int(state.stable_ticks)+1)
		if int(state.stable_ticks) > 2:
			state.remembered_direction = state.direction
			state.direction_ticks = 0
		else:
			state.direction_ticks = Motion.signed_word(int(state.direction_ticks)+1)
			if int(state.direction_ticks) > 4: state.remembered_direction = -1
	else:
		state.previous_direction = state.direction
		state.stable_ticks = 0
		state.direction_ticks = Motion.signed_word(int(state.direction_ticks)+1)
		if int(state.direction_ticks) > 4: state.remembered_direction = -1
	state.fire_word = -1 if fire else 0
	if not fire: state.field_4 = 0
	var counter := "held_ticks" if fire else "released_ticks"
	if int(state.fire_word) != int(state.previous_fire):
		state[counter] = 0
		state.previous_fire = state.fire_word
	else:
		state[counter] = Motion.signed_word(int(state[counter])+1)
		if int(state[counter]) >= 30000: state[counter] = 30000
	return state
