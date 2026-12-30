class_name OriginalFreeKickEvent
extends RefCounted
## $1d404-$1d7f8 match coroutine. Actor movement/kicks are external callbacks.
const SetPieces = preload("res://scripts/original_set_pieces.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
var mode := "start"
var side := 0
var kicker_role := 1
var nearest_roles := Vector2i(1,2)
var players: Array = [] # 22 records, role/active/stack_high_word.
var callbacks: Array = []
var targets: Array = []
var foul := Vector2i.ZERO
var goal_y := 1391
var ball: OriginalBallMotion
var random: OriginalShooting
var owners := [false,false]
var team_states := Vector2i.ZERO
var control_counter := 0
var timer := 0
var next_mode := ""
var wall_state: Dictionary = {}
var wall_centre := Vector2i.ZERO
var wall_rebuilds := 0
var focus_point := Vector2i.ZERO
var focus_ball := false
var flag_2d1e := 0
var foul_busy := 1
var cached_audio_mode := -1
var current_audio_mode := 3
var restored_wind := Vector2i.ZERO
var clock_value := -4320000
var saved_clock := 0
var saved_elapsed := 0
var elapsed_counter := 0

func _wait(count: int, after: String) -> void:
	timer = count-1
	next_mode = after
	mode = "wait" if timer > 0 else after

func _wall(reset_defenders: bool) -> void:
	var defending: Array = []
	for role in range(1,11):
		var index := (1-side)*11+role
		defending.append(players[index])
		if reset_defenders and players[index].active: callbacks[index] = 0x1d192
	var result := SetPieces.wall(foul,goal_y,int(wall_state.depth),int(wall_state.count),defending)
	wall_centre = result.centre
	for row in result.targets:
		var index := (1-side)*11+int(row.index)+1
		callbacks[index] = int(row.callback)
		targets[index] = row.target
	wall_rebuilds += 1

func _wall_input(direction: int, controller_present: bool) -> void:
	wall_state = SetPieces.wall_input(wall_state,direction,controller_present)
	if wall_state.rebuild: _wall(true)
	if wall_state.finished: _wait(5,"wall_return")

func step(counter_input: int, moved_count: int, wall_direction: int, wall_controller_present: bool) -> void:
	control_counter = counter_input
	if mode == "start":
		assert(players.size() == 22 and players[side*11+kicker_role].active)
		callbacks.resize(22)
		callbacks.fill(0)
		targets.resize(22)
		targets.fill(Vector2i.ZERO)
		team_states[side] = 53
		team_states[1-side] = 54
		if (foul.y<216 or foul.y>=1176) and foul.x>=192 and foul.x<=720: team_states[1-side] = 4
		for index in range(22):
			if not players[index].active: continue
			var role := index%11
			callbacks[index] = 0x1a31e if role==0 else 0x1d192 if (0 if index<11 else 1) != side else 0x1d138 if role in [nearest_roles.x,nearest_roles.y] else 0x1d18e
		control_counter = 0
		owners[side] = true
		if cached_audio_mode < 0: cached_audio_mode = current_audio_mode
		if SetPieces.direct_free_kick(foul,goal_y):
			team_states[side] = 9
			team_states[1-side] = 10
			owners[1-side] = false
			callbacks[side*11+kicker_role] = 0x1cdd6
			focus_point = SetPieces.free_kick_focus(foul,goal_y)
			wall_state = SetPieces.wall_parameters(wall_controller_present,random)
			wall_state.merge({"timer":300,"last_direction":-1 if wall_controller_present else 0})
			_wall(false)
			if wall_controller_present:
				mode = "wall_input"
				_wall_input(wall_direction,true)
			else: _wait(5,"wall_return")
		else:
			flag_2d1e = 1
			callbacks[side*11+kicker_role] = 0x1ce3a
			ball.wind_fixed = restored_wind
			mode = "wait_kick"
	elif mode == "wall_input": _wall_input(wall_direction,wall_controller_present)
	elif mode == "wait":
		timer -= 1
		if timer <= 0: mode = next_mode
	elif mode == "wall_return": mode = "wait_settled" if moved_count != 0 else "settled_return"
	elif mode == "wait_settled":
		if moved_count == 0: mode = "settled_return"
	elif mode == "settled_return": _wait(50,"take_return")
	elif mode == "take_return":
		callbacks[side*11+kicker_role] = 0x1cffc
		ball.wind_fixed = restored_wind
		mode = "wait_kick"
		if counter_input != 0: mode = "kick_return"
	elif mode == "wait_kick":
		if counter_input != 0: mode = "kick_return"
	elif mode == "kick_return":
		team_states = Vector2i.ZERO
		focus_ball = true
		flag_2d1e = 0
		foul_busy = 0
		_wait(25,"finish")
	elif mode == "finish":
		cached_audio_mode = -1
		clock_value = Motion.signed_long(saved_clock-Motion.signed_long(saved_elapsed-elapsed_counter))
		mode = "complete"
