class_name OriginalOwnerContact
extends RefCounted
## Uncontrolled high contact $1adaa-$1aeb6, after ordinary reach checks.
const Motion = preload("res://scripts/original_ball_motion.gd")
const ControlBall = preload("res://scripts/original_ball_control.gd")
const Movement = preload("res://scripts/original_locomotion.gd")

static func _incoming_size(velocity: Vector2i) -> int:
	var x := Motion.signed_word(velocity.x>>5)
	var y := Motion.signed_word(velocity.y>>5)
	return ControlBall.original_sqrt(x*x+y*y)

static func high_contact(ball: OriginalBallMotion, player: Vector2i, state: Dictionary) -> Dictionary:
	var result := state.duplicate()
	result.route = "unchanged"
	if int(state.cooldown) > 0: return result
	var delta := Vector2i((ball.position_fixed.x>>16)-(player.x>>16),(ball.position_fixed.y>>16)-(player.y>>16))
	var bearing := ControlBall.direction_sector(delta)
	if ((bearing-int(state.direction)-2)&7) < 5:
		ball.velocity_fixed = Vector2i(Motion.signed_long(-(ball.velocity_fixed.x>>2)),Motion.signed_long(-(ball.velocity_fixed.y>>2)))
		ball.vertical_velocity_fixed = Motion.signed_word(_incoming_size(ball.velocity_fixed))<<4
		result.cooldown = 15
		result.clear_owner = true
		result.desired_direction = (int(state.desired_direction)+4)&7
		result.route = "deflect_wait"
	else:
		var speed_word := Motion.signed_word(int(state.speed_fixed)>>16)
		var extra := Motion.signed_word(_incoming_size(ball.velocity_fixed))>>8
		var launch := Motion.signed_word(((speed_word&65535)>>1)+extra+10)
		ball.velocity_fixed = Movement.VECTORS[int(state.direction)]*launch
		ball.vertical_velocity_fixed = -65536
		var reduced := Motion.signed_word(speed_word-((speed_word&65535)>>2))
		result.speed_fixed = Motion.signed_long((reduced<<16)|(int(state.speed_fixed)&65535))
		result.requested_speed = 0
		result.receive_countdown = 100
		result.action_contact = true
		result.route = "control_wait"
	result.timer = 9 # Entry sets ten and immediately executes the first decrement.
	return result
