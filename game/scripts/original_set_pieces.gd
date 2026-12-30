class_name OriginalSetPieces
extends RefCounted
## SR free-kick range $1d3ce and defensive wall placement $1d2e8-$1d3cc.
## Match coroutine, kicker controls and restart completion remain separate.
const Motion = preload("res://scripts/original_ball_motion.gd")
const BallControl = preload("res://scripts/original_ball_control.gd")

static func direct_free_kick(foul: Vector2i, goal_y: int) -> bool:
	var dx := Motion.signed_word(456-foul.x)
	var dy := Motion.signed_word(goal_y-foul.y)
	return Motion.signed_long(dx*dx+dy*dy) <= 176400

static func free_kick_focus(foul: Vector2i, goal_y: int) -> Vector2i:
	var dx := Motion.signed_word(456-foul.x)
	var dy := Motion.signed_word(goal_y-foul.y)
	var distance := Motion.signed_word(BallControl.original_sqrt(Motion.signed_long(dx*dx+dy*dy)))
	return Vector2i(Motion.signed_word(_divide_word(dx*96,distance)+foul.x),Motion.signed_word(_divide_word(dy*96,distance)+foul.y))

static func wall_parameters(controlled: bool, random: OriginalShooting) -> Dictionary:
	if controlled: return {"count":5,"depth":144}
	return {"count":random.next_word()%3+4,"depth":random.next_word()%48+120}

static func penalty_setup(ball: OriginalBallMotion, side: int, penalty_count: int) -> Dictionary:
	# $1ddf2-$1de74: writes high position/height words, preserving fractions.
	var y := 1256 if Motion.signed_word(side) == 0 else 136
	ball.position_fixed = Vector2i((456<<16)|(ball.position_fixed.x&65535),(y<<16)|(ball.position_fixed.y&65535))
	ball.height_fixed = (12<<16)|(ball.height_fixed&65535)
	ball.velocity_fixed = Vector2i.ZERO
	ball.vertical_velocity_fixed = 0
	return {"team_states":Vector2i(56,56),"penalty_count":Motion.signed_word(penalty_count+1),"camera_target":Vector2i(456,((y+1391) if y>696 else y)>>1)}

static func wall_input(initial: Dictionary, direction: int, controller_present: bool) -> Dictionary:
	# $1d61e-$1d6ce: size changes only on a new E/W direction;
	# depth changes repeat while N/S is held. No fire-confirm shortcut.
	var state := initial.duplicate()
	state.rebuild = false
	state.finished = false
	if not controller_present:
		state.finished = true
		return state
	var joy := Motion.signed_word(direction)
	if joy != int(state.last_direction):
		state.last_direction = joy
		if joy == 2 and int(state.count) < 7:
			state.count = int(state.count)+1
			state.rebuild = true
		elif joy == 6 and int(state.count) > 0:
			state.count = int(state.count)-1
			state.rebuild = true
	if not state.rebuild:
		if joy == 0 and int(state.depth) < 204:
			state.depth = int(state.depth)+1
			state.rebuild = true
		elif joy == 4 and int(state.depth) > 120:
			state.depth = int(state.depth)-1
			state.rebuild = true
	state.timer = Motion.signed_word(int(state.timer)-1)
	state.finished = int(state.timer) <= 0
	return state

static func penalty_strike(ball: OriginalBallMotion, touch: OriginalAftertouch, side: int, charge: int, lateral: int, controlled: bool, facing: int, random: OriginalShooting) -> Dictionary:
	# $1d950-$1da44, before the common post-kick recovery callback.
	ball.velocity_fixed = Vector2i(Motion.signed_word(lateral)*28000,500000 if Motion.signed_word(side)==0 else -500000)
	ball.vertical_velocity_fixed = Motion.signed_word(charge)*11000
	var automatic_direction := -1
	if controlled:
		touch.shot_direction = Motion.signed_word(facing)
		touch.remaining = 25
		touch.cutoff = 0
	else:
		var bend := Motion.signed_word(random.next_word()%65-32+Motion.signed_word(lateral*6))
		bend = clampi(bend,-32,32)
		automatic_direction = 2 if bend < 0 else 6
		touch.shot_direction = 4 if Motion.signed_word(side)==0 else 0
		touch.remaining = 32
		touch.cutoff = maxi(32-absi(bend),0)
	return {"cooldown":10,"clear_own_owner":true,"control_counter":1,"automatic_direction":automatic_direction}

static func penalty_parameters(random: OriginalShooting) -> Dictionary:
	return {"charge":random.next_word()%10+4,"lateral":random.next_word()%15-7}

static func penalty_release_charge(charge: int) -> Dictionary:
	return {"charge":clampi(Motion.signed_word(charge),5,25),"controller_charge":20000,"lateral":0}

static func penalty_steer(lateral: int, direction: int) -> int:
	var joy := Motion.signed_word(direction)
	if joy <= 0 or joy == 4: return Motion.signed_word(lateral)
	return Motion.signed_word(lateral+(1 if joy < 4 else -1))

static func _divide_word(numerator: int, denominator: int) -> int:
	assert(denominator != 0)
	var quotient := int(float(numerator)/float(denominator))
	# DIVS overflow leaves the dividend unmodified, including its low word.
	return Motion.signed_word(numerator if quotient < -32768 or quotient > 32767 else quotient)

static func wall(foul: Vector2i, goal_y: int, depth: int, count: int, players: Array) -> Dictionary:
	var dx := Motion.signed_word(456-foul.x)
	var dy := Motion.signed_word(goal_y-foul.y)
	var distance := Motion.signed_word(BallControl.original_sqrt(Motion.signed_long(dx*dx+dy*dy)))
	var centre := Vector2i(Motion.signed_word(_divide_word(dx*Motion.signed_word(depth),distance)+foul.x),Motion.signed_word(_divide_word(dy*Motion.signed_word(depth),distance)+foul.y))
	var next_role := 10
	var remaining := Motion.signed_word(count)
	var lateral := Motion.signed_word((Motion.signed_word(count)>>1)*-16)
	var targets: Array = []
	while remaining > 0:
		remaining -= 1
		var selected := -1
		while next_role >= 0 and selected < 0:
			for index in range(players.size()):
				if int(players[index].role) == next_role and bool(players[index].active):
					selected = index
					break
			next_role -= 1
		if selected < 0: break
		# $1d35e tests the HIGH WORD of the action-stack pointer separately.
		if int(players[selected].stack_high_word) == 0: continue
		var target := Vector2i(Motion.signed_word(_divide_word(dy*lateral,distance)+centre.x),Motion.signed_word(-_divide_word(dx*lateral,distance)+centre.y))
		targets.append({"index":selected,"target":target,"callback":0x1d260})
		lateral = Motion.signed_word(lateral+16)
	return {"centre":centre,"targets":targets}
