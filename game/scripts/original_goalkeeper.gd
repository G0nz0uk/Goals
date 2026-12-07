class_name OriginalGoalkeeper
extends RefCounted
## SR $19f98 trajectory projection and $1a14a-$1a19c goal-line targets.
## Includes isolated catch/dive kernels; full action lifecycle integration pending.
const Motion = preload("res://scripts/original_ball_motion.gd")
const BallControl = preload("res://scripts/original_ball_control.gd")
const Movement = preload("res://scripts/original_locomotion.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")
const RecipientAI = preload("res://scripts/original_recipient_ai.gd")

static func crossing_x(ball: Vector2i, velocity: Vector2i, line_y: int) -> int:
	var dy := Motion.signed_word(line_y - (ball.y >> 16))
	var vy_integer := Motion.signed_word(velocity.y >> 16)
	if (dy < 0 and vy_integer >= 0) or (dy >= 0 and vy_integer < 0): return -1
	var vx := Motion.signed_word(velocity.x >> 8)
	var vy := Motion.signed_word(velocity.y >> 8)
	if vy == 0: return -1
	@warning_ignore("integer_division")
	var quotient: int = (dy * vx) / vy
	if quotient < -32768 or quotient > 32767: return -1
	return Motion.signed_word(quotient + (ball.x >> 16))

static func target(ball: Vector2i, velocity: Vector2i, side: int, project: bool = true) -> Vector2i:
	var line_y := 6 if side == 0 else 1386
	var x := crossing_x(ball, velocity, line_y) if project else -1
	if x < 392 or x > 520:
		x = clampi(ball.x >> 16, 440, 472)
	return Vector2i(x, line_y)

static func adjust_crossing(x: int, speed_word: int, skill: int, clock_difference: int, random) -> int:
	# $19fd0-$1a028: high-speed keeper error uses two signed HIGH bytes
	# from the shared original RNG, then skill and a clamped clock difference.
	if speed_word < 36: return x
	var noise := 0
	for sample in range(2):
		var value: int = (random.next_word() >> 8) & 255
		noise += value - 256 if value >= 128 else value
	var coefficient := Motion.signed_word(200 - skill - (clampi(clock_difference, 0, 25) << 2))
	var correction := (coefficient * noise) >> 9
	return Motion.signed_word(x + correction)

static func dive_start(crossing: int, player_x: int, vy: int, vz: int, height: int, speed_word: int) -> Dictionary:
	# $1935e-$193cc: lateral impulse and low/high dive classification only.
	var delta := clampi(Motion.signed_word(crossing - player_x), -60, 60)
	var speed := maxi(absi(Motion.signed_word(vy >> 16)), 6)
	var lateral := clampi(Motion.signed_long(delta * speed * 900), -300000, 300000)
	var vertical := Motion.signed_long(vz - 65536) if speed_word < 16 else vz
	var projected_height := Motion.signed_word(Motion.signed_long(Motion.signed_long(vertical << 3) + height) >> 16)
	return {"lateral": lateral, "high": projected_height > 16}

static func drift(position: int, lateral: int) -> Dictionary:
	# $1a1a2-$1a1ae, called throughout dive/catch/recovery states.
	return {"position": Motion.signed_long(position + lateral),
		"lateral": Motion.signed_long(lateral - (lateral >> 4))}

static func half_high_word(value: int) -> int:
	# ASR.W on the high word leaves the fractional low word untouched.
	return Motion.signed_long(((Motion.signed_word(value >> 16) >> 1) << 16) | (value & 65535))

static func save_window(kind: String, phase: int, height: int, distance_squared: int, cooldown: int, flag_4ce: bool, flag_4a0: bool, reach_squared := 144) -> bool:
	# $19416/$19608/$1972a: animation-dependent catch reach. Global flag
	# meanings remain unresolved; preserve their boolean combination verbatim.
	if not flag_4ce and flag_4a0: return false
	if cooldown > 0: return false
	var reach := 10
	var phase_byte := (phase >> 8) & 255
	if phase_byte >= 128: phase_byte -= 256
	var index := phase_byte + 1
	if kind == "high_standing":
		assert(index >= 0 and index < 8)
		reach = [10,10,22,24,24,22,10,0][index]
	elif kind == "high_diving":
		assert(index >= 0 and index < 6)
		reach = [10,10,22,24,10,0][index]
	else:
		assert(kind == "low")
	var difference := Motion.signed_word(reach - height)
	return Motion.signed_long(difference * difference + distance_squared) <= reach_squared  # 144: the original's; v2 may widen it

static func recover(kind: String, caught: bool, initial: Dictionary) -> Dictionary:
	# Post-save branches $194e2/$1954c, $1964a/$196b4, $1976a/$197cc.
	# Initial action's drift/window check precedes this kernel. On animation
	# completion the original enters recovery and performs another drift that call.
	var state := initial.duplicate()
	if str(state.stage) == "animation":
		if int(state.phase) >= 0: return state
		state.timer = (25 if kind == "high_standing" else 100) if caught else (12 if kind == "high_standing" else 25)
		state.stage = "recovery"
	var movement := drift(int(state.position),int(state.lateral))
	state.position = movement.position
	state.lateral = movement.lateral
	state.timer = Motion.signed_word(int(state.timer) - 1)
	if int(state.timer) <= 0:
		state.phase = 0
		state.stage = "holding" if caught else "home"
	return state

static func clearance(player: Vector2i, speed_fixed: int, target_y: int, random) -> Dictionary:
	# $14990-$14a48 aims towards X=456 at the team's opposite goal line.
	var delta := Vector2i(456,target_y) - player
	var direction := BallControl.direction_sector(delta)
	var distance := BallControl.original_sqrt(delta.x * delta.x + delta.y * delta.y)
	var strength := Motion.signed_word(distance) >> 1
	strength -= strength >> 2
	var spread_range := (strength & 65535) >> 1
	assert(spread_range > 0)
	var spread: int = Motion.signed_word((random.next_word() % spread_range) - (spread_range >> 1))
	var velocity: Vector2i = Movement.VECTORS[direction] * strength + Movement.VECTORS[(direction + 2) & 7] * spread
	var vertical: int = (500 + random.next_word() % 50) * strength
	var speed_word := (speed_fixed >> 16) & 65535
	speed_word = (speed_word - (speed_word >> 2)) & 65535
	return {"velocity": velocity, "vertical_velocity": vertical,
		"speed_fixed": Motion.signed_long((speed_word << 16) | (speed_fixed & 65535)), "cooldown": 4}

static func holding_bounds(player: Vector2i, ball: Vector2i, direction: int, speed_word: int, side: int) -> Dictionary:
	# $19b18-$19baa: carrying bounds, goal-line turn and integer ball attachment.
	var position := Vector2i(player.x >> 16,player.y >> 16)
	var attached := Vector2i((position.x << 16) | (ball.x & 65535), (position.y << 16) | (ball.y & 65535))
	if position.x < 216 or position.x > 696 or (side == 0 and position.y > 192) or (side != 0 and position.y < 1200):
		return {"route": "outside", "direction": direction, "ball": attached}
	if side != 0 and position.y > 1368 and ((direction - 3) & 7) < 3:
		direction = 6 if direction > 4 else 2
	elif side == 0 and position.y < 24 and ((direction + 1) & 7) < 3:
		direction = 6 if direction > 1 else 2
	return {"route": "stopped" if speed_word == 0 else "moving", "direction": direction, "ball": attached}

static func run_up_target(side: int, random) -> Vector2i:
	# $19dbc-$19de6. Subsequent action follows the waypoint for three animation
	# cycles; do not replace that duration with three simulation updates.
	return Vector2i(276 + (random.next_word() % 3) * 180, 190 if side == 0 else 1202)

static func waypoint(player: Vector2i, destination: Vector2i, ball: Vector2i, phase: int, initial: Dictionary) -> Dictionary:
	# $1a336-$1a380 calls $1440e: duration counts animation-cycle boundaries.
	var state := initial.duplicate()
	state.done = false
	var cycle := (phase >> 8) & 3
	if not bool(state.waiting_boundary) and cycle == 0:
		state.cycles = Motion.signed_word(int(state.cycles) - 1)
		if int(state.cycles) < 0:
			state.done = true
			return state
		state.waiting_boundary = true
	elif bool(state.waiting_boundary) and cycle != 0:
		state.waiting_boundary = false
	state = target_motion(player,destination,ball,state)
	if int(state.requested_speed) == 0 and int(state.speed) == 0: state.done = true
	return state

static func target_motion(player: Vector2i, destination: Vector2i, ball: Vector2i, initial: Dictionary) -> Dictionary:
	# Shared $1440e movement calculation, also used by goal-line positioning.
	var state := initial.duplicate()
	var delta := destination - player
	var distance := delta.x * delta.x + delta.y * delta.y
	if distance < 4:
		state.requested_speed = 0
		state.desired_direction = BallControl.direction_sector(ball-player)
	else:
		var braking := (int(state.speed) * int(state.speed)) >> 3
		braking += braking >> 6
		state.requested_speed = 10 if distance < braking else int(state.maximum)
		Pursuit.steer(player, destination, state)
	return state

static func carry_input(player_y: int, side: int, stick_direction: int, fire: bool, controlled: bool, initial: Dictionary) -> Dictionary:
	# $19d1e-$19d8c up to pass selection/clearance entry. Keeper carrying
	# permits movement in its area but blocks retreat towards its own goal.
	var state := initial.duplicate()
	state.route = "carry"
	if not controlled:
		state.route = "clearance"
		return state
	if fire:
		state.button_clock = 20000
		state.route = "clearance" if stick_direction < 0 else "pass_selection"
		return state
	if stick_direction < 0:
		state.requested_speed = 0
		return state
	var retreat := ((stick_direction + 1) & 7) < 3 if side == 0 else ((stick_direction - 3) & 7) < 3
	if retreat and ((side == 0 and player_y < 108) or (side != 0 and player_y > 1284)):
		state.requested_speed = 0
	else:
		state.desired_direction = stick_direction
		state.requested_speed = int(state.maximum)
	return state

static func controlled_hold(player: Vector2i, side: int, phase: int, stick_direction: int, fire: bool, initial: Dictionary) -> Dictionary:
	# $19cbc-$19d82: holding timeout/cycle gate before the controller branch.
	var state := initial.duplicate()
	var release_now := false
	if bool(state.waiting_boundary):
		state.remaining = Motion.signed_word(int(state.remaining) - 1)
		release_now = int(state.remaining) < 0
		if not release_now and ((phase >> 8) & 3) != 0: state.waiting_boundary = false
	else:
		release_now = player.x < 216 or player.x > 696 or (side == 0 and player.y > 192) or (side != 0 and player.y < 1200)
		if not release_now:
			state.remaining = Motion.signed_word(int(state.remaining) - 1)
			release_now = int(state.remaining) <= 0
		if not release_now and ((phase >> 8) & 3) == 0:
			state.cycles = Motion.signed_word(int(state.cycles) - 1)
			release_now = int(state.cycles) < 0
			if not release_now:
				state.waiting_boundary = true
				# Original falls into $19d08 immediately, consuming another
				# timeout update when it first enters the boundary wait.
				state.remaining = Motion.signed_word(int(state.remaining) - 1)
				release_now = int(state.remaining) < 0
	if release_now:
		state.route = "clearance" if stick_direction < 0 else "pass_selection"
		return state
	return carry_input(player.y,side,stick_direction,fire,true,state)

static func controlled_distribution(player: Vector2i, teammates: Array, opponents: Array, target_y: int, desired_direction: int, random) -> Dictionary:
	# $19d8c-$19db8: use the keeper's requested facing, not the current stick.
	# An absent directional recipient falls through to the AI policy at $19e0e,
	# which consumes RNG and can select a different recipient or clear the ball.
	var own := RecipientAI.build(player,teammates,3600,160000,0)
	var recipient := RecipientAI.directional_choice(own,desired_direction)
	if recipient >= 0:
		return {"route":"pass","player":recipient,"direction":desired_direction}
	return distribution(player,teammates,opponents,target_y,random)

static func distribution(player: Vector2i, teammates: Array, opponents: Array, target_y: int, random) -> Dictionary:
	# $19e0c-$19e5e: $139b0 argument order is own minimum, opposing
	# minimum, own maximum, opposing maximum. Keeper's ranges intentionally
	# disable the opposing table here; own recipients are 60..400 pixels away.
	var own := RecipientAI.build(player,teammates,3600,160000,0)
	var opposing := RecipientAI.build(player,opponents,4000000,4000000)
	if random.next_word() % 100 < 50: return {"route": "clearance"}
	var order := RecipientAI.preference(player,Vector2i(456,target_y))
	var choice := RecipientAI.safe_choice(own,opposing,teammates,opponents,order,Vector2i.ZERO)
	if int(choice.rank) >= 5: return {"route": "clearance"}
	return {"route": "pass", "player": int(choice.player), "direction": int(choice.direction), "rank": int(choice.rank)}

static func catch_ball(ball: Vector2i, velocity: Vector2i, vertical_velocity: int, player_x: int, skill: int, cooldown: int, random) -> Dictionary:
	# $1a02a-$1a148: catch versus deflection arithmetic only. Caller handles
	# animation/possession; peripheral sound and last-contact pointers omitted.
	var dx := absi(Motion.signed_word((ball.x >> 16) - player_x))
	var denominator := (Motion.signed_word(dx * 10) * Motion.signed_word(dx * 10) + 3200) & 65535
	assert(denominator > 0)
	var result := {"caught": false, "velocity": velocity, "vertical_velocity": vertical_velocity,
		"cooldown": cooldown, "save_count": 0}
	if Motion.signed_word(random.next_word() % denominator) < 3200:
		result.caught = true
		result.save_count = 1
		return result
	var vx := velocity.x
	var vy := velocity.y
	if random.next_word() % 110 < skill:
		vy = Motion.signed_long(-vy)
		result.save_count = 1
	vx = half_high_word(vx)
	vy = half_high_word(vy)
	var absolute_y := Motion.signed_long(-vy) if vy < 0 else vy
	var divisor := (absolute_y >> 8) & 65535
	if divisor != 0:
		var spread: int = random.next_word() % divisor
		spread = Motion.signed_word(spread - (Motion.signed_word(divisor) >> 1))
		vx = Motion.signed_long(vx + spread * 300)
		vy = half_high_word(vy)
		result.vertical_velocity = Motion.signed_long(vertical_velocity + (random.next_word() % 1000) * 50)
		result.cooldown = 15
	result.velocity = Vector2i(vx, vy)
	return result

static func choose(ball: Vector2i, velocity: Vector2i, initial: Dictionary) -> Dictionary:
	# $19838-$199aa, stopping before dive, close-play or positioning handlers.
	var state := {"route": "home", "receive_timer": int(initial.receive_timer), "owns_ball": bool(initial.owns_ball), "crossing": int(initial.crossing)}
	var distance := int(initial.distance_squared)
	var height := int(initial.height)
	if distance >= 9216 or height > 64: return state
	if distance < 144:
		state.route = "close_play"
		return state
	if state.owns_ball:
		state.receive_timer = Motion.signed_word(int(state.receive_timer) - 1)
		if int(state.receive_timer) > 0:
			state.route = "close_play"
			return state
		state.owns_ball = false
	state.crossing = crossing_x(ball, velocity, int(initial.line_y))
	var speed := int(initial.speed_word)
	var side := int(initial.side)
	if int(state.crossing) < 396 or int(state.crossing) > 516:
		if distance >= 7056: return state
		if speed < 4:
			state.route = "close_play"
			return state
		var direction := int(initial.ball_direction)
		if side == 0:
			state.route = "close_play" if ((direction + 1) & 7) < 3 else "home"
		else:
			state.route = "close_play" if ((direction - 3) & 7) < 3 else "home"
		return state
	if int(initial.clock_delta) < 4:
		state.route = "projected_home"
		return state
	var by := ball.y >> 16
	var py := int(initial.player_y)
	if (side != 0 and py <= 1368 and by > py) or (side == 0 and py >= 24 and by < py):
		state.route = "close_play"
		return state
	if speed >= 36:
		state.route = "dive" if distance < 3600 or int(initial.aftertouch_remaining) < 10 else "projected_home"
		return state
	if height > 16:
		if distance >= 2304 or (speed <= 4 and distance >= 324):
			state.route = "crossing_target" if int(state.crossing) >= 0 else "home"
			return state
		if (side == 0 and py < 24) or (side != 0 and py > 1368):
			state.route = "dive"
			return state
	if distance > 20736:
		state.route = "projected_home"
	elif bool(initial.opponent_owner) or (height <= 12 and distance < 7056):
		state.route = "close_play"
	else:
		state.route = "crossing_target" if int(state.crossing) >= 0 else "home"
	return state
