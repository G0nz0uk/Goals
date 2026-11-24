class_name OriginalBallMotion
extends RefCounted
## SR master.chp $9ee6-$9fa0: free-flight/ground-contact arithmetic only.
## Used by the playable simulation. Spin input,
## pitch boundaries, goal collisions, possession and sounds belong to other code.
## One call is one original routine update; wall-clock frequency remains unverified.
var position_fixed := Vector2i(456 << 16, 696 << 16)
var velocity_fixed := Vector2i.ZERO
var height_fixed: int = 0
var vertical_velocity_fixed: int = 0
var gravity: int = 0x0d84 # $9bfe/$9c18.
var bounce_multiplier: int = 45 # Normal .pit offset 16; copied by $9c82.
var friction_shift: int = 2 # Normal .pit offset 18; copied by $9c88.
var wind_fixed := Vector2i.ZERO

static func signed_long(value: int) -> int:
	var low := value & 0xffffffff
	return low - 0x100000000 if low >= 0x80000000 else low

static func signed_word(value: int) -> int:
	var low := value & 0xffff
	return low - 0x10000 if low >= 0x8000 else low

static func air_resistance(velocity: int, wind: int) -> int:
	# Two ASR instructions: rounding each shift independently matters for negatives.
	var delta := signed_long(wind - velocity) >> 8
	return signed_long(signed_long(velocity + delta) + (delta >> 1))

func tick() -> void:
	# $9eea bypasses the entire integration path if gravity is disabled.
	if gravity == 0:
		return
	var vz_before_drag := signed_long(vertical_velocity_fixed - gravity)
	var wind := wind_fixed if signed_word(height_fixed >> 16) > 4 else Vector2i.ZERO
	var vx := air_resistance(velocity_fixed.x, wind.x)
	var vy := air_resistance(velocity_fixed.y, wind.y)
	var vz := air_resistance(vz_before_drag, 0)
	height_fixed = signed_long(height_fixed + vz)
	if height_fixed < 0:
		# $9f3c/$9f74 reflects this step's displacement, not the whole height.
		vz = signed_long(-vz)
		height_fixed = signed_long(height_fixed + vz)
		# MULS.W uses the low signed word of each operand, yielding a long.
		vz = signed_word(vz >> 6) * signed_word(bounce_multiplier)
		vx = ground_resistance(vx)
		vy = ground_resistance(vy)
	position_fixed = Vector2i(signed_long(position_fixed.x + vx), signed_long(position_fixed.y + vy))
	velocity_fixed = Vector2i(vx, vy)
	vertical_velocity_fixed = vz

func ground_resistance(velocity: int) -> int:
	# $9f7e-$9fa0: both terms use the incoming velocity, not the first result.
	return signed_long(signed_long(velocity - (velocity >> 5)) - ((velocity >> 2) >> (friction_shift & 63)))
