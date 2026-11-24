class_name OriginalFreeKickDirectShot
extends RefCounted
## SR $1cffc modal entry and $1d104-$1d134 controlled shot return.
## Modal polling/preview and the shared post-shot player callback are external.
const Pursuit = preload("res://scripts/original_pursuit.gd")

static func aim_parameters(pitch_side: int) -> Array:
	assert(pitch_side in [0,1])
	return [180 if pitch_side==0 else 0,25,400,350,-350,45,0,550,100]

static func finish(ball: OriginalBallMotion, touch: OriginalAftertouch, velocity: Vector2i, vertical_velocity: int) -> Dictionary:
	ball.velocity_fixed = velocity
	ball.vertical_velocity_fixed = vertical_velocity
	var direction := int(Pursuit.ball_metrics(velocity).direction)
	touch.shot_direction = direction
	touch.remaining = 25
	touch.cutoff = 0
	return {"ball_direction":direction,"ball_anchor":Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16),"control_counter":1,"cooldown":10,"owners":[-1,-1]}
