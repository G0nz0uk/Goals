class_name OriginalHeader
extends RefCounted
## SR $1b626-$1b73c header action, $12730 animation, $1471a/$1478c strikes.
## Vertical view and zero sprite base; normal parent scheduling is the caller's job.
const Movement = preload("res://scripts/original_locomotion.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
const Tables = preload("res://scripts/original_header_tables.gd")
const BallControl = preload("res://scripts/original_ball_control.gd")
var active := false
var action_state := 0
var anchor := Vector2i.ZERO

func begin(movement: OriginalLocomotion) -> void:
	active = true
	action_state = 3
	movement.phase = 0

func tick_action(movement: OriginalLocomotion) -> void:
	# $1b71e: restore the parent on the update AFTER animation reaches -1.
	if movement.phase < 0:
		active = false
		action_state = 0
		movement.phase = 0

static func contact_allowed(cooldown: int, distance_squared: int, vertical_velocity: int, height_fixed: int, phase: int) -> bool:
	var high_byte := (Motion.signed_word(phase)>>8)
	var height := Motion.signed_word(height_fixed>>16)
	return Motion.signed_word(cooldown) <= 0 and Motion.signed_long(distance_squared) <= 225 and Motion.signed_long(vertical_velocity) <= 0 and height >= 16 and height <= 32 and high_byte >= 0 and high_byte <= 7

func animate(movement: OriginalLocomotion) -> void:
	assert(active)
	var phase := movement.phase
	if phase >= 0:
		phase = Motion.signed_word(phase+64)
		movement.phase = -1 if phase >= 2048 else phase
	if movement.phase < 0: phase = 1792
	var index := movement.direction*8+(phase>>8)
	movement.pose = Tables.POSES[index]
	anchor = Vector2i(Tables.ANCHORS[index*2],Tables.ANCHORS[index*2+1])
	var delta: Vector2i = Movement.VECTORS[movement.direction]*Motion.signed_word(movement.speed_fixed>>16)
	movement.fixed_position = Vector2i(Motion.signed_long(movement.fixed_position.x+delta.x),Motion.signed_long(movement.fixed_position.y+delta.y))

static func contact(ball: OriginalBallMotion, movement: OriginalLocomotion, goal_y: int, controlled: bool = false, joy: int = -1, fire: int = 0) -> Dictionary:
	# Caller must pass contact_allowed first. $13814 uses the original octant split.
	var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	var delta := Vector2i(Motion.signed_word(456-position.x),Motion.signed_word(goal_y-position.y))
	var aim := BallControl.direction_sector(delta)
	var driven := false
	if controlled:
		aim = joy if joy >= 0 else movement.direction
		driven = Motion.signed_long(delta.length_squared()) < 20736 or fire != 0
	return strike(ball,movement.speed_fixed,movement.direction,aim,driven)

static func strike(ball: OriginalBallMotion, speed_fixed: int, facing: int, aim: int, driven: bool) -> Dictionary:
	var speed := Motion.signed_word(speed_fixed>>16)
	if not driven: speed >>= 1
	var carry: Vector2i = Movement.VECTORS[facing&7]*speed
	var impulse: Vector2i = Movement.VECTORS[aim&7]*(300 if driven else 200)
	ball.velocity_fixed = Vector2i(Motion.signed_long(carry.x+impulse.x),Motion.signed_long(carry.y+impulse.y))
	ball.vertical_velocity_fixed = -5000 if driven else 90000
	return {"cooldown":10 if driven else 15,"clear_own_owner":true,"clear_opponent_owner":true}

