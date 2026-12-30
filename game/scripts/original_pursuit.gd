class_name OriginalPursuit
extends RefCounted
## SR $1446c-$14718: pursuit decisions, including carrier approach tables.
## Isolated research kernel; caller/action arbitration is not yet ported.
const BallControl = preload("res://scripts/original_ball_control.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
const LEAD_WEIGHTS := [24, 22, 20, 16, 15]
static var CARRIER_NORMAL: Array = OriginalBinary.table("original_pursuit.gd:CARRIER_NORMAL")
static var CARRIER_CLOSE: Array = OriginalBinary.table("original_pursuit.gd:CARRIER_CLOSE")

static func ball_metrics(velocity: Vector2i) -> Dictionary:
	# $9aa6-$9b0a computes a separate ball direction (zero velocity gives 1)
	# and a squared-speed longword. Pursuit reads its signed HIGH word, not
	# a square-root speed or the velocity magnitude used by the HUD.
	var x := Motion.signed_word(velocity.x >> 16)
	var y := Motion.signed_word(velocity.y >> 16)
	var direction: int
	if absi(x) * 2 < absi(y):
		direction = 4 if y > 0 else 0
	elif absi(y) * 2 < absi(x):
		direction = 2 if x >= 0 else 6
	else:
		direction = (3 if y > 0 else 1) if x >= 0 else (5 if y > 0 else 7)
	var sx := Motion.signed_word(velocity.x >> 8)
	var sy := Motion.signed_word(velocity.y >> 8)
	var squared := Motion.signed_long(sx * sx + sy * sy)
	return {"direction": direction, "speed_squared": squared, "speed_word": squared >> 16}

static func predict(ball: Vector2i, velocity: Vector2i, height: int, distance_squared: int, angle_difference: int) -> Dictionary:
	# Caller folds the eight-way direction difference into 0..4; zero bypasses
	# this block at $14518. Only the non-zero path is represented here.
	assert(angle_difference >= 1 and angle_difference <= 4)
	var distance := (BallControl.original_sqrt(distance_squared) & 0xffff) >> 2
	var lead: int = (LEAD_WEIGHTS[angle_difference] * distance) & 0xffff
	var height_word := Motion.signed_word(height >> 16)
	if height_word > 11:
		lead = (lead - height_word + (height_word << 3)) & 0xffff
	# MULS uses only the low signed word after shifting velocity. Retain the
	# original longword wrap before extracting integer target coordinates.
	var dx := Motion.signed_word(velocity.x >> 5) * Motion.signed_word(lead)
	var dy := Motion.signed_word(velocity.y >> 5) * Motion.signed_word(lead)
	var target := Vector2i(Motion.signed_long(ball.x + dx) >> 16,
		Motion.signed_long(ball.y + dy) >> 16)
	return {"target": target, "lead_word": lead}

static func quadrant_of(delta: Vector2i) -> int:
	if delta.x >= 0:
		return (0 if -delta.y >= delta.x else 1) if delta.y < 0 else (2 if delta.y <= delta.x else 3)
	return (7 if -delta.y >= -delta.x else 6) if delta.y < 0 else (5 if delta.y <= -delta.x else 4)

static func steer(player: Vector2i, target: Vector2i, state: Dictionary) -> void:
	# $14218-$142be retains the old direction when adjacent sectors share
	# the same quadrant. +$168 is part of that hysteresis, not an action flag.
	var delta := target - player
	var quadrant := quadrant_of(delta)
	var desired := BallControl.direction_sector(delta)
	if ((int(state.desired_direction) - desired + 1) & 7) > 2 or int(state.quadrant) != quadrant:
		state.quadrant = quadrant
		state.desired_direction = desired

static func decide(player: Vector2i, ball: Vector2i, velocity: Vector2i, height: int, distance_squared: int, ball_direction: int, ball_speed: int, initial: Dictionary, opponent: Dictionary = {}) -> Dictionary:
	# $1446c-$144f4: near an opponent carrier, steer using two sixteen-entry
	# tables rotated by their direction; -1 entries fall through to ball chase.
	if not opponent.is_empty() and int(opponent.distance_squared) <= 1296 and distance_squared <= 576:
		var delta: Vector2i = opponent.position - player
		var sector := BallControl.direction_sector(delta)
		var cell := sector * 2
		if sector != quadrant_of(delta): cell = (cell - 1) & 15
		cell = (cell - int(opponent.direction) * 2) & 15
		var offset: int = CARRIER_CLOSE[cell] if distance_squared < 212 else CARRIER_NORMAL[cell]
		if offset >= 0:
			var state := initial.duplicate()
			state.desired_direction = (offset + int(opponent.direction)) & 7
			return state
	return chase(player, ball, velocity, height, distance_squared, ball_direction, ball_speed, initial)

static func update(player: Vector2i, ball: Vector2i, velocity: Vector2i, height: int, distance_squared: int, ball_direction: int, ball_speed: int, initial: Dictionary, opponent: Dictionary = {}) -> Dictionary:
	# $1b106-$1b128: speed request uses the previous desired direction before
	# calling pursuit. Reversing the order changes acceleration during turns.
	var state := initial.duplicate()
	var difference := (int(state.desired_direction) - int(state.direction)) & 7
	if difference > 4: difference = 8 - difference
	state.requested_speed = int(state.maximum) >> difference
	return decide(player, ball, velocity, height, distance_squared, ball_direction, ball_speed, state, opponent)

static func chase(player: Vector2i, ball: Vector2i, velocity: Vector2i, height: int, distance_squared: int, ball_direction: int, ball_speed: int, initial: Dictionary) -> Dictionary:
	# $144f6-$14718, excluding the preceding opponent-owner avoidance tables.
	# Input/output words: speed +$a, requested_speed +$e, direction +$8,
	# desired_direction +$10, quadrant +$168, timer +$40a, maximum +$17c.
	var state := initial.duplicate()
	var ball_pixels := Vector2i(ball.x >> 16, ball.y >> 16)
	var bearing := BallControl.direction_sector(ball_pixels - player)
	var difference := (ball_direction - bearing) & 7
	if difference > 4: difference = 8 - difference
	var height_word := Motion.signed_word(height >> 16)
	if difference == 0:
		steer(player, ball_pixels, state)
		return state
	var approach := (difference - 3) & 7
	if approach <= 3:
		if distance_squared <= 576 and approach == 1 and ball_direction == int(state.direction):
			state.desired_direction = ball_direction
			state.requested_speed = 0
			return state
		if height_word > 36 and ball_speed > 15:
			state.requested_speed = mini(250, int(state.maximum))
			state.desired_direction = ball_direction
			return state
	var target: Vector2i = predict(ball, velocity, height, distance_squared, difference).target
	var delta := target - player
	if absi(delta.x) + absi(delta.y) >= 8:
		state.timer = Motion.signed_word(int(state.timer) - 1)
		if int(state.timer) > 0:
			var predicted_bearing := BallControl.direction_sector(delta)
			if ((predicted_bearing - int(state.direction) - 3) & 7) < 3:
				state.requested_speed = 0
				state.quadrant = -1
				steer(player, ball_pixels, state)
				return state
		state.timer = 0
		steer(player, target, state)
		if ((int(state.direction) - int(state.desired_direction) - 3) & 7) >= 3:
			return state
		state.quadrant = -1
		state.requested_speed = 0
		if int(state.speed) > 100:
			state.desired_direction = ball_direction
			return state
	elif int(state.timer) == 0:
		state.quadrant = -1
		state.timer = 50
	# The near-target branch joins the final ball-facing path after its own
	# distance/height/direction checks; the far-target branch above also joins it.
	if absi(delta.x) + absi(delta.y) < 8:
		if distance_squared < 100:
			if height_word >= 22:
				state.requested_speed = 0
				state.quadrant = -1
		elif height_word > 60:
			state.requested_speed = 0
			state.quadrant = -1
		elif ((bearing - int(state.direction) - 3) & 7) < 3:
			state.requested_speed = 0
			state.quadrant = -1
			if int(state.speed) > 75:
				state.desired_direction = ball_direction
				return state
		elif height_word > 22:
			state.requested_speed = 0
			state.quadrant = -1
	steer(player, ball_pixels, state)
	return state
