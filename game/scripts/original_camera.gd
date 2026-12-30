class_name OriginalCamera
extends RefCounted
## Vertical, full-scale view: $7dda bounds, $88c6-$8972 follow calculation.
## Internal tile-buffer offset is removed; 16 hidden horizontal pixels are
## cropped, leaving the ball centred at (160,128) in the 320-pixel viewport.
var position_fixed := Vector2i((456-160) << 16,(706-128) << 16)

func tick(ball: Vector2i) -> void:
	var target := Vector2i(clampi(ball.x,96 << 16,815 << 16)-(160 << 16),
		clampi(ball.y,48 << 16,1343 << 16)-(128 << 16))
	var delta := target-position_fixed
	position_fixed += Vector2i(clampi(delta.x >> 3,-(16 << 16),16 << 16),clampi(delta.y >> 3,-(16 << 16),16 << 16))

func position_pixels() -> Vector2:
	return Vector2(position_fixed.x >> 16,position_fixed.y >> 16)

static func ball_height_offset(height_fixed: int) -> Vector2:
	# $9d66-$9d70: the BALL rises by height minus its arithmetic quarter.
	var height := height_fixed >> 16
	return Vector2(0,-(height-(height>>2)))

static func shadow_height_offset(height_fixed: int) -> Vector2:
	# $9ce6-$9cfa belongs to the separate SHADOW sprite, not the ball.
	var height := height_fixed >> 16
	return Vector2(height >> 2,-(height-(height >> 1)))

static func ball_frame(height_fixed: int, tiny: bool = false) -> int:
	# $9d66-$9d9a: six height/size variants, followed by six tiny-view variants.
	var height := height_fixed>>16
	return clampi((height-(height>>2))>>4,0,5)+(6 if tiny else 0)
