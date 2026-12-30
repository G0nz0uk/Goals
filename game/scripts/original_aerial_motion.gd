class_name OriginalAerialMotion
extends RefCounted
## $1b3d6 entry, $1b5fa decay/return, $126bc animation. Contact handled separately.
## Not wired to live play: opponent fall and referee/foul dependencies remain.
const Motion = preload("res://scripts/original_ball_motion.gd")
const Movement = preload("res://scripts/original_locomotion.gd")
const Tables = preload("res://scripts/original_aerial_tables.gd")
var active := false
var action_state := 0
var anchor := Vector2i.ZERO

func begin(movement: OriginalLocomotion) -> void:
	active = true
	action_state = 4
	movement.phase = 0
	movement.speed_fixed = Motion.signed_long(movement.speed_fixed*3)
	if Motion.signed_word(movement.speed_fixed>>16) > 520:
		movement.speed_fixed = (520<<16)|(movement.speed_fixed&65535)

func tick_action(movement: OriginalLocomotion) -> void:
	# Caller must execute the original contact/foul body before this decay.
	movement.speed_fixed = Motion.signed_long(movement.speed_fixed-(movement.speed_fixed>>4))
	if Motion.signed_word(movement.speed_fixed>>16) < 50:
		active = false
		action_state = 0
		movement.phase = 0

func animate(movement: OriginalLocomotion) -> void:
	assert(active)
	movement.pose = Tables.POSES[movement.direction]
	anchor = Vector2i(Tables.ANCHORS[movement.direction*2],Tables.ANCHORS[movement.direction*2+1])
	var delta: Vector2i = Movement.VECTORS[movement.direction]*Motion.signed_word(movement.speed_fixed>>16)
	movement.fixed_position = Vector2i(Motion.signed_long(movement.fixed_position.x+delta.x),Motion.signed_long(movement.fixed_position.y+delta.y))

static func contact_allowed(cooldown: int, distance_squared: int, skill: int, height_fixed: int) -> bool:
	# $1b4c2; distance is compared with a SIGNED word skill+32, without squaring.
	return Motion.signed_word(cooldown) <= 0 and Motion.signed_long(distance_squared) <= Motion.signed_word(skill+32) and Motion.signed_word(height_fixed>>16) <= 11

static func strike(ball: OriginalBallMotion, speed_fixed: int, direction: int) -> Dictionary:
	# $147fc: high-speed slide strike. Low-speed close control is separate.
	ball.velocity_fixed = Movement.VECTORS[direction&7]*Motion.signed_word(speed_fixed>>16)
	ball.vertical_velocity_fixed = 90000
	return {"cooldown":10,"clear_own_owner":true,"clear_opponent_owner":true}
