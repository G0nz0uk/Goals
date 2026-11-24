class_name OriginalFatigue
extends RefCounted
## $17e1e cursor and $17e70-$17e8a maximum-speed fatigue arithmetic.
## Match-root checksum/substitution handling and scheduler integration are separate.
const Motion = preload("res://scripts/original_ball_motion.gd")

static func next_actor(cursor: int, cycle_length: int) -> int:
	var next := Motion.signed_word(cursor+1)
	return 0 if (next&65535) >= (cycle_length&65535) else next

static func maximum_after_update(maximum_fixed: int, speed_fixed: int, stamina: int) -> int:
	if Motion.signed_word(maximum_fixed>>16) < 150: return Motion.signed_long(maximum_fixed)
	var speed := (speed_fixed>>16)&65535
	var loss := (100-stamina)&65535
	var amount := Motion.signed_long((speed*loss)<<2)
	# The source does not clamp to150 after subtraction; a final step can cross it.
	return Motion.signed_long(maximum_fixed-amount)
