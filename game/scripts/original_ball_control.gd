class_name OriginalBallControl
extends RefCounted
## SR $14840 (running touch), $148c2 (close control), $14930 (pull back),
## and $13ef2 (pass to an already selected recipient). Caller state machine WIP.
const Motion = preload("res://scripts/original_ball_motion.gd")
const Movement = preload("res://scripts/original_locomotion.gd")

static func close_control(ball: OriginalBallMotion, player: Vector2i, speed: int, direction: int) -> void:
	var vector: Vector2i = Movement.VECTORS[direction & 7]
	ball.velocity_fixed = control_velocity(ball.position_fixed, player, vector, speed, 0x4000)
	if speed != 0:
		ball.vertical_velocity_fixed = 0
		ball.height_fixed -= ball.height_fixed >> 4

static func running_touch(ball: OriginalBallMotion, player: Vector2i, speed: int, direction: int) -> void:
	var vector: Vector2i = Movement.VECTORS[direction & 7]
	var boosted_speed := speed + (speed >> 2)
	ball.velocity_fixed = control_velocity(ball.position_fixed, player, vector, boosted_speed, 0x800)
	if (ball.height_fixed >> 16) < 5:
		ball.vertical_velocity_fixed = 150 * mini(boosted_speed + 150, 350)

static func control_velocity(ball: Vector2i, player: Vector2i, vector: Vector2i, speed: int, strength: int) -> Vector2i:
	var dx := (ball.x >> 16) - (player.x >> 16) - (vector.x >> 8) - ((vector.x >> 8) >> 1)
	var dy := (ball.y >> 16) - (player.y >> 16) - (vector.y >> 8) - ((vector.y >> 8) >> 1)
	return Vector2i(vector.x * speed - dx * strength, vector.y * speed - dy * strength)

static func pull_back(ball: OriginalBallMotion, player: Vector2i, speed: int, direction: int) -> void:
	var vector: Vector2i = Movement.VECTORS[direction & 7]
	ball.velocity_fixed = Vector2i(-((ball.position_fixed.x >> 16) - (player.x >> 16) - (vector.x >> 7)) * 0x6003,
		-((ball.position_fixed.y >> 16) - (player.y >> 16) - (vector.y >> 7)) * 0x6003)
	if speed != 0:
		ball.vertical_velocity_fixed = 20000 if (ball.height_fixed >> 16) < 5 else 0

static func original_sqrt(value: int) -> int:
	# $1ecfe Newton iteration; rounding can differ from floor(sqrt(value)).
	var estimate := 16 if value <= 256 else (256 if value <= 65536 else (4096 if value < 16000000 else 16384))
	for iteration in range(64):
		@warning_ignore("integer_division")
		var next: int = ((value / estimate) + estimate) >> 1
		var difference := estimate - next
		estimate = next
		if difference >= -1 and difference <= 1:
			return estimate
	assert(false, "Original square-root iteration did not converge")
	return estimate

static func pass_to(ball: OriginalBallMotion, player: Vector2i, recipient: Vector2i, recipient_speed: int, recipient_direction: int) -> bool:
	var lead_speed := Motion.signed_word(recipient_speed << 3)
	var target: Vector2i = recipient + Movement.VECTORS[recipient_direction & 7] * lead_speed
	var integer_delta := Vector2i((target.x >> 16) - (player.x >> 16), (target.y >> 16) - (player.y >> 16))
	var distance := original_sqrt(integer_delta.x * integer_delta.x + integer_delta.y * integer_delta.y)
	# The original caller filters out near/identical recipients. Guard division
	# for incomplete laboratory team data rather than inventing a kick direction.
	if distance == 0:
		return false
	var delta := target - player
	var dx := delta.x >> 4
	var dy := delta.y >> 4
	@warning_ignore("integer_division")
	var vx: int = (absi(dx) / distance) * (-1 if dx < 0 else 1)
	@warning_ignore("integer_division")
	var vy: int = (absi(dy) / distance) * (-1 if dy < 0 else 1)
	var strength := (mini(distance, 400) >> 3) + 70
	ball.velocity_fixed = Vector2i(Motion.signed_word(vx) * strength, Motion.signed_word(vy) * strength)
	ball.vertical_velocity_fixed = Motion.signed_word(600 - ((ball.height_fixed >> 16) << 5)) * mini(strength, 130)
	return true

static func direction_sector(delta: Vector2i) -> int:
	# $13814/$1387a use 2:1 integer thresholds, not atan2 rounding.
	if absi(delta.y) * 2 < absi(delta.x):
		return 2 if delta.x >= 0 else 6
	if absi(delta.x) * 2 < absi(delta.y):
		return 4 if delta.y >= 0 else 0
	return (3 if delta.y >= 0 else 1) if delta.x >= 0 else (5 if delta.y >= 0 else 7)

static func select_recipient(player: Vector2i, ball: Vector2i, teammates: Array, direction: int) -> int:
	# Own-team table built by $139ee, then lookup $13c4c. Caller $1af26
	# supplies exclusive ball-distance bounds (1296,4000000). Records must omit
	# the passer. An unavailable or non-playing action state cannot receive.
	var nearest: Array = OriginalBinary.table("original_ball_control.gd:nearest")
	var distances: Array = [0x7fffffff,0x7fffffff,0x7fffffff,0x7fffffff,0x7fffffff,0x7fffffff,0x7fffffff,0x7fffffff]
	for index in range(teammates.size()):
		var candidate: Dictionary = teammates[index]
		if not candidate.get("active", true) or candidate.get("action_state", 0) != 0:
			continue
		var position: Vector2i = candidate.position_fixed
		var ball_delta := Vector2i((position.x >> 16) - (ball.x >> 16), (position.y >> 16) - (ball.y >> 16))
		var ball_distance := ball_delta.x * ball_delta.x + ball_delta.y * ball_delta.y
		if ball_distance <= 1296 or ball_distance >= 4000000:
			continue
		var delta := Vector2i((position.x >> 16) - (player.x >> 16), (position.y >> 16) - (player.y >> 16))
		var sector := direction_sector(delta)
		if ball_distance < distances[sector]:
			distances[sector] = ball_distance
			nearest[sector] = index
	var requested := direction & 7
	if nearest[requested] != -1:
		return nearest[requested]
	var left := (requested + 7) & 7
	var right := (requested + 1) & 7
	if nearest[left] == -1:
		return nearest[right]
	if nearest[right] == -1:
		return nearest[left]
	return nearest[left] if distances[left] < distances[right] else nearest[right]
