class_name OriginalLocomotion
extends RefCounted
## SR master.chp $1163e-$11788. Integer port of speed, turn, phase and translation.
## Aberdeen player 3 maximum (235) comes from captures/chip-wet.bin +$17c.
static var VECTORS: Array = OriginalBinary.table("original_locomotion.gd:VECTORS")
var fixed_position := Vector2i(456 << 16, 696 << 16)
var speed_fixed: int = 0
var maximum_speed: int = 235
var direction: int = 4
var turn_delay: int = 0
var phase: int = 0
var pose: int = 4

func tick(request: Vector2, stop: bool = false, requested_speed: int = -1) -> void:
	var requested_direction := direction
	var target_speed := 0
	if request != Vector2.ZERO:
		requested_direction = posmod(roundi(atan2(request.x, -request.y) / (TAU / 8.0)), 8)
		if not stop: target_speed = maximum_speed
	if requested_speed >= 0:
		target_speed = requested_speed
	tick_direction(requested_direction,target_speed)

func tick_direction(requested_direction: int, target_speed: int) -> void:
	# Preserve raw original requests, including the AI wait's direction eight.
	# $1163e: speed is a 16.16 longword; target and maximum are signed words.
	var speed_word := speed_fixed >> 16
	var difference := maximum_speed - speed_word
	if target_speed < speed_word:
		speed_fixed = maxi(0, speed_fixed - ((difference + 350) << 10))
	else:
		speed_fixed += difference << 12
		if (speed_fixed >> 16) > target_speed:
			speed_fixed = (target_speed << 16) | (speed_fixed & 65535)
	# $11680: one eighth-turn at a time, followed by two delay ticks.
	if requested_direction == direction:
		turn_delay = 0
	elif turn_delay > 0:
		turn_delay -= 1
	else:
		var turn := (requested_direction - direction) & 7
		if turn & 4: turn -= 8
		direction = (direction + (1 if turn >= 0 else -1)) & 7
		turn_delay = 2
		speed_fixed -= speed_fixed >> 3
	speed_word = speed_fixed >> 16
	if speed_word == 0:
		pose = direction
		return
	# $11702: animation accumulator, including the original integer rounding.
	var amount := speed_word
	var quarter := amount >> 2
	amount -= quarter
	quarter >>= 1
	amount -= quarter
	quarter >>= 1
	amount -= quarter
	phase = (phase + amount) & 2047
	pose = 8 + (direction << 3) + (phase >> 8)
	# $1174c: signed word multiplication into the two 16.16 coordinates.
	fixed_position += VECTORS[direction] * speed_word

func position_pixels() -> Vector2:
	return Vector2(fixed_position) / 65536.0

func facing_vector() -> Vector2:
	return Vector2(VECTORS[direction]) / 1000.0
