class_name OriginalPenaltyEvent
extends RefCounted
## $1ddf2-$1e054 ordinary-match penalty orchestration.
## Actor completion counters/moved count are supplied by the 22-actor scheduler.
const SetPieces = preload("res://scripts/original_set_pieces.gd")
var mode := "start"
var timer := 0
var next_mode := ""
var side := 0
var pitch_side := -1 # Team+$8; separate from the team index used for callbacks.
var kicker_role := 1
var active: Array = [] # All 22 records; both keepers and kicker must exist.
var callbacks: Array = []
var ball: OriginalBallMotion
var team_states := Vector2i.ZERO
var penalty_count := 0
var camera_target := Vector2i.ZERO
var focus_ball := false
var control_counter := 0
var flag_2d1e := 0
var flag_4c6 := 1
var cached_audio_mode := -1
var current_audio_mode := 3
var restored_wind := Vector2i.ZERO

func _wait(count: int, after: String) -> void:
	timer = count-1
	next_mode = after
	mode = "wait" if timer > 0 else after

func step(counter_input: int, moved_count: int) -> void:
	control_counter = counter_input
	if mode == "start":
		assert(pitch_side in [0,1])
		assert(active.size() == 22 and active[0] and active[11] and active[side*11+kicker_role])
		var setup := SetPieces.penalty_setup(ball,pitch_side,penalty_count)
		team_states = setup.team_states
		penalty_count = int(setup.penalty_count)
		camera_target = setup.camera_target
		callbacks.resize(22)
		callbacks.fill(0)
		for index in range(22):
			if not active[index]: continue
			callbacks[index] = 0x1a31e if index%11==0 else 0x1d7fa if index==side*11+kicker_role else 0x1da56
		if cached_audio_mode < 0: cached_audio_mode = current_audio_mode
		flag_4c6 = 0
		control_counter = 0
		mode = "wait_ready"
		return
	if mode == "wait_ready":
		if counter_input != 0: mode = "ready_return"
	elif mode == "ready_return":
		control_counter = 0
		mode = "wait_settled" if moved_count != 0 else "settled_return"
	elif mode == "wait_settled":
		if moved_count == 0: mode = "settled_return"
	elif mode == "settled_return": _wait(25,"take_return")
	elif mode == "wait":
		timer -= 1
		if timer <= 0: mode = next_mode
	elif mode == "take_return":
		ball.wind_fixed = restored_wind
		flag_2d1e = 1
		callbacks[side*11+kicker_role] = 0x1d83c
		control_counter = 0
		mode = "wait_kick"
	elif mode == "wait_kick":
		if counter_input != 0: mode = "kick_return"
	elif mode == "kick_return":
		callbacks[(1-side)*11] = 0x19202
		team_states = Vector2i.ZERO
		_wait(12,"finish")
	elif mode == "finish":
		focus_ball = true
		flag_2d1e = 0
		cached_audio_mode = -1
		flag_4c6 = 1
		mode = "complete"
