class_name OriginalMatchClock
extends RefCounted
## $17f00-$17f48 clock/sound portion before the match coroutine dispatch.
## Counters are original update counts, not assumed seconds or fixed-point time.
const Motion = preload("res://scripts/original_ball_motion.gd")

static func step(initial: Dictionary) -> Dictionary:
	var state := initial.duplicate()
	state.sounds = []
	state.end_period = false
	if Motion.signed_word(int(state.sound_timer)) > 0:
		state.sound_timer = Motion.signed_word(int(state.sound_timer)-1)
		if int(state.sound_timer) == 0: state.sounds.append([int(state.sound_channel),int(state.sound_sample)])
	state.update_counter = Motion.signed_word(int(state.update_counter)-1)
	if Motion.signed_word(int(state.clock_enabled)) != 0:
		state.elapsed_counter = Motion.signed_long(int(state.elapsed_counter)-1)
		if int(state.elapsed_counter) < Motion.signed_long(int(state.deadline)):
			state.clock_enabled = 0
			state.end_period = true
			state.sounds.append([3,8])
	return state
