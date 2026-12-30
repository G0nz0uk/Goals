class_name OriginalKeeperLocomotion
extends "res://scripts/original_locomotion.gd"
const BallMotion = preload("res://scripts/original_ball_motion.gd")
var carry_offsets: Dictionary = OriginalAssets.json("res://assets/original/keeper/animation.json").carry_offsets
var ball_draw_order := 0
var throw_table: Dictionary = OriginalAssets.json("res://assets/original/keeper/animation.json").tables.throw
var throw_anchor := Vector2i(8,17)
## SR $1195a-$11a8a normal keeper locomotion, excluding readiness selection.
## Speed, turning and translation share the outfield arithmetic; the keeper
## has a seven-frame cycle and atlas base 560 instead of an eight-frame cycle.

func tick(request: Vector2, stop: bool = false, requested_speed: int = -1) -> void:
	var old_phase := phase
	super.tick(request, stop, requested_speed)
	var speed_word := speed_fixed >> 16
	if speed_word == 0:
		phase = old_phase
		pose = 560 + direction
		return
	var amount := speed_word
	var quarter := amount >> 2
	amount -= quarter
	quarter >>= 1
	amount -= quarter
	quarter >>= 1
	amount -= quarter
	phase = old_phase + amount
	if phase >= 1792: phase -= 1792
	pose = 568 + direction * 7 + (phase >> 8)

func tick_context(request: Vector2, requested_speed: int, context: Dictionary) -> void:
	# $1190e selects the ready/shuffling animation $11af4 near a live ball.
	var ready := int(context.distance_squared) < 32400 and int(context.team_state) == 0
	if ready and not bool(context.opponent_owner) and int(context.speed_word) >= 16:
		var incoming := ((int(context.ball_direction) + 1) & 7) if int(context.side) != 0 else ((int(context.ball_direction) - 3) & 7)
		if incoming < 3: ready = false
	if not ready:
		tick(request, false, requested_speed)
		return
	if request != Vector2.ZERO:
		direction = posmod(roundi(atan2(request.x,-request.y)/(TAU/8.0)),8)
	var speed_word := requested_speed - (requested_speed >> 3)
	speed_fixed = (speed_word << 16) | (speed_fixed & 65535)
	if speed_word == 0:
		var standing := OriginalBinary.table("original_keeper_locomotion.gd:standing") if int(context.side) != 0 else [0,1,1,1,0,3,3,3]
		pose = 688 + int(standing[direction])
		return
	phase += speed_word >> 1
	if phase >= 1024: phase -= 1024
	pose = 688 + int(context.side) * 4 + (phase >> 8)
	fixed_position += VECTORS[direction] * speed_word

func tick_carry(request: Vector2, requested_speed: int, ball: OriginalBallMotion) -> void:
	# $11c0c-$11dc4. Standing copies full player coordinates and clears motion;
	# running replaces only integer ball words and height's high word.
	tick(request, false, requested_speed)
	pose += 160
	ball_draw_order = 68 if ((direction + 1) & 7) < 3 else 100
	var index := direction
	var offsets: Array = carry_offsets.standing
	if (speed_fixed >> 16) != 0:
		offsets = carry_offsets.running
		index = direction * 7 + (phase >> 8)
	else:
		ball.position_fixed = fixed_position
		ball.height_fixed = 0
		ball.velocity_fixed = Vector2i.ZERO
		ball.vertical_velocity_fixed = 0
	var offset: Array = offsets[index]
	var bx := BallMotion.signed_word((fixed_position.x >> 16) + int(offset[0]))
	var by := BallMotion.signed_word((fixed_position.y >> 16) + int(offset[1]))
	ball.position_fixed = Vector2i(BallMotion.signed_long((bx << 16) | (ball.position_fixed.x & 65535)),
		BallMotion.signed_long((by << 16) | (ball.position_fixed.y & 65535)))
	ball.height_fixed &= 65535

func tick_throw(requested_direction: int, requested_speed: int, ball: OriginalBallMotion) -> void:
	# $1231a-$1243c shares speed/turn arithmetic but never translates the keeper.
	var old_position := fixed_position
	var old_phase := phase
	tick_direction(requested_direction,requested_speed)
	fixed_position = old_position
	phase = old_phase
	ball_draw_order = 100
	if phase>=0:
		phase = BallMotion.signed_word(phase+requested_speed)
		if phase>=768: phase = -1
	var index := direction*3+((512 if phase<0 else phase)>>8)
	pose = int(throw_table.poses[index])
	throw_anchor = Vector2i(int(throw_table.anchors[index][0]),int(throw_table.anchors[index][1]))
	if phase>=0:
		var offset: Array = throw_table.ball_offsets[index]
		ball.position_fixed = Vector2i(BallMotion.signed_long((((fixed_position.x>>16)+int(offset[0]))<<16)|(ball.position_fixed.x&65535)),BallMotion.signed_long((((fixed_position.y>>16)+int(offset[1]))<<16)|(ball.position_fixed.y&65535)))
		ball.height_fixed = (6<<16)|(ball.height_fixed&65535)
