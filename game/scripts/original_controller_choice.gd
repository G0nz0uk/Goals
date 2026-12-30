class_name OriginalControllerChoice
extends RefCounted
## Original $1be92-$1bfda controller selection, with cached nearest records.
const BallControl = preload("res://scripts/original_ball_control.gd")

static func select(players: Array, current: int, nearest: int, second: int, ball: Vector2i, joystick: int, ball_direction: int, own_owner: int = -1, disabled: bool = false, controller_present: bool = true) -> int:
	if disabled or not controller_present or current == own_owner or int(players[current].action_state) == 3: return current
	var distance := int(players[current].distance_squared)
	if distance < 3600: return current
	if distance < 6400 and current == nearest and int(players[second].distance_squared) > 14400: return current
	if joystick < 0:
		return current if bool(players[current].field_40e) else nearest
	if bool(players[nearest].field_40e):
		var bearing := BallControl.direction_sector(ball-Vector2i(players[nearest].position))
		if bearing == joystick or ((bearing-ball_direction+5)&7) < 3: return nearest
		var first_difference := (bearing-joystick+1)&7
		bearing = BallControl.direction_sector(ball-Vector2i(players[second].position))
		if bearing == joystick: return second
		if first_difference < 3: return nearest
		if ((bearing-joystick+1)&7) < 3: return second
	var selected := -1
	var best := 0x7fffffff
	for index in range(players.size()):
		if not bool(players[index].active): continue
		var bearing := BallControl.direction_sector(ball-Vector2i(players[index].position))
		var score := int(players[index].distance_squared)
		if bearing != joystick:
			if ((bearing-joystick+1)&7) >= 3: continue
			score += 200000
		if score < best:
			best = score
			selected = index
	# $1bfba MOVEA does not change flags after a null candidate, so the BNE
	# falls through to the cached nearest player even with an existing controller.
	return nearest if selected < 0 else selected
