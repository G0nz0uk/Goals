class_name OriginalOverheadAction
extends RefCounted
## $1b73e-$1b8a4 overhead action, $127cc animation, shared $12620 get-up.
## Sound boundary and post-strike aftertouch execution require integration checks.
const Motion = preload("res://scripts/original_ball_motion.gd")
const Movement = preload("res://scripts/original_locomotion.gd")
const Interruption = preload("res://scripts/original_interruption.gd")
const Tables = preload("res://scripts/original_overhead_tables.gd")
var mode := "normal"
var action_state := 0
var cooldown := 0
var requested_speed := 0
var anchor := Vector2i.ZERO
var last_contact := false
var action_contact := false
var clear_owners := false
var kick_clock := 0

func begin(movement: OriginalLocomotion) -> void:
	requested_speed = 0
	action_state = 6
	mode = "overhead"
	movement.phase = 0

func tick_action(ball: OriginalBallMotion, movement: OriginalLocomotion, random: OriginalShooting, touch: OriginalAftertouch, context: Dictionary) -> void:
	if mode == "overhead" and movement.phase < 0: mode = "slowing"
	if mode == "slowing":
		if Motion.signed_word(movement.speed_fixed>>16) >= 10:
			movement.speed_fixed = Motion.signed_long(movement.speed_fixed-(movement.speed_fixed>>4))
			return
		mode = "getting_up"
		movement.phase = 0
		requested_speed = 0
	if mode == "getting_up":
		if movement.phase < 0:
			mode = "normal"
			action_state = 0
			movement.phase = 0
		return
	if mode != "overhead": return
	var height := Motion.signed_word(ball.height_fixed>>16)
	if cooldown <= 0 and int(context.distance_squared) <= 225 and height >= 12 and height <= 32 and (Motion.signed_word(movement.phase)>>8) >= 1:
		last_contact = true
		clear_owners = true
		var aim := (movement.direction+4)&7
		var joy := int(context.joy)
		# Source uses plain absolute difference here, without wrapping 7<->0.
		if bool(context.controlled) and joy >= 0 and absi(joy-aim) <= 1: aim = joy
		random.shoot(ball,movement,aim,int(context.skill))
		ball.vertical_velocity_fixed = -32768
		cooldown = 10
		requested_speed = 0
		action_contact = true
		kick_clock = int(context.clock)
		if bool(context.controlled):
			# $1b81e reads D2 AFTER $14bc0. At this qualified sound boundary D2
			# retains the shot's Y velocity, not the pre-call joystick direction.
			touch.shot_direction = Motion.signed_word(ball.velocity_fixed.y)
			touch.remaining = 25
			touch.cutoff = 0
	movement.speed_fixed = Motion.signed_long(movement.speed_fixed-(movement.speed_fixed>>4))

func animate(movement: OriginalLocomotion) -> void:
	var phase := movement.phase
	if mode == "getting_up":
		if phase >= 0:
			phase = Motion.signed_word(phase+64)
			movement.phase = -1 if phase >= 768 else phase
		if movement.phase < 0: phase = 512
		var index := movement.direction*3+(phase>>8)
		movement.pose = Interruption.GETUP[index]
		anchor = Vector2i(Interruption.GETUP_ANCHORS[index*2],Interruption.GETUP_ANCHORS[index*2+1])
		var delta: Vector2i = Movement.VECTORS[movement.direction]*Motion.signed_word(movement.speed_fixed>>16)
		movement.fixed_position = Vector2i(Motion.signed_long(movement.fixed_position.x+delta.x),Motion.signed_long(movement.fixed_position.y+delta.y))
		return
	assert(mode in ["overhead","slowing"])
	if phase >= 0:
		phase = Motion.signed_word(phase+48)
		movement.phase = -1 if phase >= 1536 else phase
	if movement.phase < 0: phase = 1280
	var index := movement.direction*6+(phase>>8)
	movement.pose = Tables.POSES[index]
	anchor = Vector2i(Tables.ANCHORS[index*2],Tables.ANCHORS[index*2+1])
	var delta: Vector2i = Movement.VECTORS[movement.direction]*Motion.signed_word(movement.speed_fixed>>16)
	movement.fixed_position = Vector2i(Motion.signed_long(movement.fixed_position.x+delta.x),Motion.signed_long(movement.fixed_position.y+delta.y))
