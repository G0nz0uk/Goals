class_name OriginalShooting
extends RefCounted
## SR $14bc0-$14cf8 shooting, $14a52 chip, $21cc2 random generator.
const Movement = preload("res://scripts/original_locomotion.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
const BallControl = preload("res://scripts/original_ball_control.gd")
const ShotTable = preload("res://scripts/original_shot_table.gd")
const Recipients = preload("res://scripts/original_recipient_ai.gd")
var random_words := Vector3i(0x26d6,0x6c5a,0xa027) # Captured sample state.

func next_word() -> int:
	var feedback := ((random_words.y >> 3) ^ random_words.z) & 1
	var carry_x := (random_words.x >> 15) & 1
	var carry_y := (random_words.y >> 15) & 1
	random_words = Vector3i(((random_words.x << 1) | feedback) & 65535,
		((random_words.y << 1) | carry_x) & 65535,((random_words.z << 1) | carry_y) & 65535)
	return random_words.x

func shoot(ball: OriginalBallMotion, movement: OriginalLocomotion, direction: int, skill: int) -> void:
	assert(skill >= 0 and skill <= 100)
	var spread := 101-skill
	var lateral := next_word()%spread
	lateral -= next_word()%spread
	lateral += next_word()%spread
	lateral -= next_word()%spread
	lateral *= 4
	ball.velocity_fixed = Movement.VECTORS[direction & 7] * 550 + Movement.VECTORS[(direction+2) & 7] * lateral
	var height_spread := (108-skill) >> 1
	var loft := next_word()%height_spread
	loft -= next_word()%height_spread
	loft += next_word()%height_spread
	loft -= next_word()%height_spread
	if loft < 0:
		loft >>= 1
	ball.vertical_velocity_fixed = (loft+60-(ball.height_fixed >> 16))*1900
	if (movement.speed_fixed >> 16) == 0:
		movement.phase = 256
		movement.speed_fixed = (80 << 16) | (movement.speed_fixed & 65535)

static func chip(ball: OriginalBallMotion, direction: int) -> void:
	ball.velocity_fixed = Movement.VECTORS[direction & 7] * 400
	ball.vertical_velocity_fixed = 120000

static func close_goal_shot(ball: OriginalBallMotion, keeper_x: int, goal_y: int, target_fractions: Vector2i) -> void:
	# $14cfa: target fractions come from the entry D1/D2 high words, which
	# survive MOVE.W then SWAP. Callers must supply them rather than zeroing them.
	var target_x := 456 if keeper_x < 408 or keeper_x > 504 else (422 if keeper_x > 456 else 490)
	var dx := Motion.signed_long(((target_x << 16) | (target_fractions.x & 65535)) - ball.position_fixed.x)
	var dy := Motion.signed_long(((goal_y << 16) | (target_fractions.y & 65535)) - ball.position_fixed.y)
	var sx := Motion.signed_word(dx >> 12)
	var sy := Motion.signed_word(dy >> 12)
	var distance := maxi(BallControl.original_sqrt(sx*sx+sy*sy),1)
	ball.velocity_fixed = Vector2i(Motion.signed_word(int(float(dx)/distance)) << 7, Motion.signed_word(int(float(dy)/distance)) << 7)
	var divisor := mini(distance,4000)+20
	var strength := Motion.signed_word(1000000/divisor)
	var loft := Motion.signed_word(80-Motion.signed_word((ball.height_fixed >> 16) << 3))
	ball.vertical_velocity_fixed = Motion.signed_long(strength*loft+100000)

static func goal_shot_plan(player_x: int, keeper_x: int, side: int, projections: Vector3i, goal_distance_y: int) -> Dictionary:
	# $14df2-$14f20, before the runtime aftertouch lookup and ordinary shot.
	var target := 456
	if keeper_x >= 408 and keeper_x <= 504:
		target = 422
		if keeper_x < 440:
			target = 490
		elif keeper_x <= 472:
			var delta := player_x-456
			if absi(delta) < 288:
				if keeper_x < 456: target = 490
			elif delta >= 0:
				target = 490
	var crossing := projections.x
	var direction := 7
	if target >= crossing:
		if target < projections.y:
			if target >= (((projections.x+projections.y)&65535)>>1):
				crossing = projections.y
				direction = 0
		else:
			crossing = projections.z
			direction = 1
			if target <= crossing and target <= (((projections.y+projections.z)&65535)>>1):
				crossing = projections.y
				direction = 0
	if side == 0: direction = (direction ^ 2) if direction != 0 else 4
	var error := Motion.signed_word(crossing-target)
	var bend_direction := (2 if error < 0 else 6)
	if side == 0: bend_direction = (bend_direction+4)&7
	bend_direction = (bend_direction+direction)&7
	var table_offset := mini(absi(error),119)*2
	if (direction&3) == 0:
		table_offset += 2400
	elif ((direction^bend_direction)&4) == 0:
		table_offset += 1200
	if goal_distance_y <= 186: table_offset += 960
	elif goal_distance_y <= 222: table_offset += 720
	elif goal_distance_y <= 252: table_offset += 480
	elif goal_distance_y <= 288: table_offset += 240
	return {"direction":direction,"bend_direction":bend_direction,"table_offset":table_offset}

func goal_shot(ball: OriginalBallMotion, movement: OriginalLocomotion, touch: OriginalAftertouch, keeper_x: int, side: int, projections: Vector3i, goal_distance_y: int, skill: int) -> int:
	var plan := goal_shot_plan(movement.fixed_position.x >> 16,keeper_x,side,projections,goal_distance_y)
	touch.shot_direction = int(plan.direction)
	touch.remaining = 32
	touch.cutoff = 32-int(ShotTable.VALUES[int(plan.table_offset)/2])
	shoot(ball,movement,int(plan.direction),skill)
	return int(plan.bend_direction)

func long_goal_kick(ball: OriginalBallMotion, movement: OriginalLocomotion, touch: OriginalAftertouch, goal_y: int, skill: int, central: bool) -> int:
	# $1bbbc/$1bc02 via $14bb8: first goal-preferred sector, ordinary shot.
	var player := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	var order := Recipients.preference(player,Vector2i(456,goal_y))
	shoot(ball,movement,int(order[0]),skill)
	if central and absi(Motion.signed_word((ball.position_fixed.y>>16)-696)) < 168:
		ball.velocity_fixed = Vector2i(Motion.signed_long(ball.velocity_fixed.x-(ball.velocity_fixed.x>>2)),Motion.signed_long(ball.velocity_fixed.y-(ball.velocity_fixed.y>>2)))
		ball.vertical_velocity_fixed = Motion.signed_long(ball.vertical_velocity_fixed-(ball.vertical_velocity_fixed>>2))
	touch.shot_direction = 0
	touch.remaining = 22 if central else 25
	touch.cutoff = next_word()%9
	return 4 # Original automatic-controller direction, unchanged by team side.
