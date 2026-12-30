class_name OriginalAIDribble
extends RefCounted
## $1bcb2-$1bdaa, valid selected direction; stop before ball-control calls.
const Motion = preload("res://scripts/original_ball_motion.gd")
const BallControl = preload("res://scripts/original_ball_control.gd")
static var LOOKAHEAD: Array = OriginalBinary.table("original_ai_dribble.gd:LOOKAHEAD")

static func choose(state: Dictionary) -> Dictionary:
	var desired := int(state.desired_direction)
	assert(desired >= 0 and desired < 8)
	var direction := int(state.direction)
	var speed := int(state.speed)
	var offset: Vector2i = LOOKAHEAD[direction]
	var x := Motion.signed_word(int(state.x)+(Motion.signed_word(speed*offset.x)>>4))
	var y := Motion.signed_word(int(state.y)+(Motion.signed_word(speed*offset.y)>>4))
	var cap := int(state.maximum_speed) if x >= 0 and y >= 0 and x < 912 and y < 1392 else 50
	var difference := desired-direction
	var folded := (-difference if difference&4 else difference)&7
	var requested := (cap&65535)>>folded
	var result := {"cap":cap,"requested_speed":requested,"desired_direction":desired,"route":"no_touch"}
	if difference == 0:
		if int(state.cooldown) > 0: return result
		result.route = "close_control" if Motion.signed_word(speed-requested) > 0 else "running_touch"
		result.control_direction = desired
		return result
	result.route = "close_control"
	if int(state.turn_timer) != 0:
		result.control_direction = direction
	else:
		var turn := difference&7
		if turn&4: turn -= 8
		result.control_direction = (direction+(-1 if turn < 0 else 1))&7
	return result

static func stop_ball(ball: OriginalBallMotion, player: Vector2i, speed: int, direction: int) -> Dictionary:
	# $1bc7a: the sound test deliberately uses velocity HIGH words and a
	# signed WORD sum of squared differences, then requests zero player speed.
	var previous := Vector2i(ball.velocity_fixed.x>>16,ball.velocity_fixed.y>>16)
	BallControl.close_control(ball,player,speed,direction)
	var dx := Motion.signed_word(previous.x-(ball.velocity_fixed.x>>16))
	var dy := Motion.signed_word(previous.y-(ball.velocity_fixed.y>>16))
	return {"requested_speed":0,"sound":Motion.signed_word(dx*dx+dy*dy)>9}
