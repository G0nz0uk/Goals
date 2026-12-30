class_name OriginalAIWait
extends RefCounted
## $1bdac/$1bdc8 delayed pass; $1bb4a/$1bb68 delayed shot.
## Stops before close-control, kick or recovery-wait action calls.
const Motion = preload("res://scripts/original_ball_motion.gd")
const BallControl = preload("res://scripts/original_ball_control.gd")

static func step(state: Dictionary, random: OriginalShooting) -> Dictionary:
	var result := state.duplicate()
	var firing: String = "pass" if state.kind == "pass" else "shot"
	if bool(state.starting):
		result.starting = false
		if int(state.difficulty) == 0:
			result.route = firing
			return result
		result.remaining = (int(state.difficulty)&65535)>>1
		result.requested_speed = 0
	if not bool(state.has_ball) or int(state.distance_squared) > 169:
		result.route = "recovery_wait"
		return result
	result.remaining = Motion.signed_word(int(result.remaining)-1)
	if result.remaining <= 0:
		result.route = firing
		return result
	if state.kind == "pass" and (int(result.remaining)&15) == 0:
		if result.remaining < 18:
			result.desired_direction = BallControl.direction_sector(Vector2i(state.recipient)-Vector2i(state.position))
		else:
			var direction := random.next_word()%50
			if direction <= 8: result.desired_direction = direction
	result.route = "close_control"
	return result

static func recovery_step(remaining: int, starting: bool) -> Dictionary:
	# $1be76 falls straight into $1be82: the entry update leaves 24, not 25.
	var next := Motion.signed_word((25 if starting else remaining)-1)
	return {"remaining":next,"normal":next <= 0}
