class_name OriginalBallBoundaries
extends RefCounted
## $9fbe-$a406 boundary/post/bar/net portion after free-ball integration.
## Match-event requests are returned; their referee/restart bodies are separate.
const Motion = preload("res://scripts/original_ball_motion.gd")
static var NORMALS: Array = OriginalBinary.table("original_ball_boundaries.gd:NORMALS")

static func _word(value: int) -> int:
	return Motion.signed_word(value>>16)

static func _high(value: int, high_word: int) -> int:
	return Motion.signed_long(((high_word&65535)<<16)|(value&65535))

static func _quotient(numerator: int) -> int:
	var quotient := int(float(numerator)/20000.0)
	return Motion.signed_word(numerator if quotient < -32768 or quotient > 32767 else quotient)

static func _reflect(a: int, b: int, index: int) -> Vector2i:
	var normal: Vector2i = NORMALS[index]
	var x := Motion.signed_word(Motion.signed_long(a)>>6)
	var y := Motion.signed_word(Motion.signed_long(b)>>6)
	return Vector2i(Motion.signed_long(_quotient(Motion.signed_long(x*normal.x+y*normal.y))<<6),Motion.signed_long(_quotient(Motion.signed_long(x*normal.y-y*normal.x))<<6))

static func _goal(ball: OriginalBallMotion, state: Dictionary) -> void:
	state.status = 3 if _word(ball.position_fixed.y)<0 else 4
	state.events.append("goal")

static func _end_line(ball: OriginalBallMotion, state: Dictionary) -> void:
	if int(state.status) == 0:
		state.status = 2
		state.exit_position = Vector2i(_word(ball.position_fixed.x),_word(ball.position_fixed.y))
		state.events.append("end_line")

static func _after_impact(ball: OriginalBallMotion, state: Dictionary, velocity: Dictionary, kind: String) -> void:
	var top := _word(ball.position_fixed.y)<696
	if (top and int(velocity.y)>0) or (not top and int(velocity.y)<0):
		state.events.append("rebound") # Original $1836a request.
		return
	var into_goal := int(velocity.z)<0 if kind=="bar" else int(velocity.x)>0 if kind=="left" else int(velocity.x)<0
	if into_goal: _goal(ball,state)
	else: _end_line(ball,state)

static func _net(ball: OriginalBallMotion, state: Dictionary, velocity: Dictionary, rotated: bool) -> void:
	var y := _word(ball.position_fixed.y)
	if int(state.status)==3 and y>=0: ball.position_fixed.y = _high(ball.position_fixed.y,-1)
	elif int(state.status)==4 and y<=1392: ball.position_fixed.y = _high(ball.position_fixed.y,1393)
	y = _word(ball.position_fixed.y)
	if y <= (-40 if rotated else -32):
		velocity.x = int(velocity.x)>>1
		velocity.y = 0
		ball.position_fixed.y = _high(ball.position_fixed.y,y+1)
	elif y >= (1432 if rotated else 1416):
		velocity.x = int(velocity.x)>>1
		velocity.y = 0
		ball.position_fixed.y = _high(ball.position_fixed.y,y-1)
	var x := _word(ball.position_fixed.x)
	if x<412:
		if int(velocity.x)<0: velocity.x = Motion.signed_long(-(int(velocity.x)>>1))
		velocity.y = int(velocity.y)>>1
		ball.position_fixed.x = _high(ball.position_fixed.x,x+1)
	elif x>=500:
		if int(velocity.x)>0: velocity.x = Motion.signed_long(-(int(velocity.x)>>1))
		velocity.y = int(velocity.y)>>1
		ball.position_fixed.x = _high(ball.position_fixed.x,x-1)
	if _word(ball.height_fixed)>=28:
		velocity.z = 0
		ball.height_fixed = _high(ball.height_fixed,_word(ball.height_fixed)-1)

static func _outside(ball: OriginalBallMotion, velocity: Dictionary) -> void:
	var x := _word(ball.position_fixed.x)
	var y := _word(ball.position_fixed.y)
	var height := _word(ball.height_fixed)
	if y < -24 or y > 1416 or x < 404 or x > 508 or height > 36: return
	if x>=414 and x<=498:
		if height<26:
			velocity.x = 0
			velocity.y = 0
		else:
			velocity.z = 0
			ball.height_fixed = _high(ball.height_fixed,height+1)
	elif x<414:
		velocity.x = 0
		ball.position_fixed.x = _high(ball.position_fixed.x,x-1)
	else:
		velocity.x = 0
		ball.position_fixed.x = _high(ball.position_fixed.x,x+1)

static func _process(ball: OriginalBallMotion, previous_position: Vector2i, previous_velocity: Vector2i, state: Dictionary, velocity: Dictionary, rotated: bool, random_word: int) -> void:
	# Source advances X, checks touchline, THEN advances Y. Exit coordinates
	# for a touchline therefore retain the previous Y integer word.
	ball.position_fixed.y = previous_position.y
	if (_word(ball.position_fixed.x)&65535) >= 912:
		if int(state.status)==0:
			state.status = 1
			state.exit_position = Vector2i(_word(ball.position_fixed.x),_word(ball.position_fixed.y))
			state.events.append("touchline")
	elif int(state.status)==1: state.status = 0
	ball.position_fixed.y = Motion.signed_long(ball.position_fixed.y+int(velocity.y))
	if (_word(ball.position_fixed.y)&65535) < 1392:
		state.hit_timer = 0
		if int(state.status)>=2: state.status = 0
		return
	if int(state.status) in [3,4]:
		_net(ball,state,velocity,rotated)
		return
	if int(state.status)==2:
		_outside(ball,velocity)
		return
	if int(state.hit_timer)>0:
		if (_word(ball.position_fixed.y)<696 and previous_velocity.y>32768) or (_word(ball.position_fixed.y)>=696 and previous_velocity.y < -32768): return
		state.hit_timer = Motion.signed_word(int(state.hit_timer)-1)
		if int(state.hit_timer)==0:
			if _word(ball.position_fixed.x)>=408 and _word(ball.position_fixed.x)<=504 and _word(ball.height_fixed)<=32: _goal(ball,state)
			else: _end_line(ball,state)
		return
	var x := _word(ball.position_fixed.x)
	var height := _word(ball.height_fixed)
	if x<404 or x>508 or height>36:
		_end_line(ball,state)
		return
	if x>412 and x<500 and height<28:
		_goal(ball,state)
		return
	var top := _word(ball.position_fixed.y)<696
	var index := height-28 if height>=28 else x-404 if x<=412 else x-500
	if top: index = 8-index
	if height>=28:
		var response := _reflect(int(velocity.z),int(velocity.y),index)
		velocity.z = response.x
		velocity.y = response.y
		state.sounds.append(41 if ((random_word>>8)&1)==0 else 39)
		ball.height_fixed = Motion.signed_long(ball.height_fixed+int(velocity.z))
		ball.position_fixed.y = Motion.signed_long(ball.position_fixed.y+int(velocity.y))
		state.hit_timer = 6
		_after_impact(ball,state,velocity,"bar")
	else:
		var response := _reflect(int(velocity.x),int(velocity.y),index)
		velocity.x = response.x
		velocity.y = response.y
		state.sounds.append(42 if ((random_word>>8)&1)==0 else 40)
		ball.position_fixed.x = Motion.signed_long(ball.position_fixed.x+int(velocity.x))
		ball.position_fixed.y = Motion.signed_long(ball.position_fixed.y+int(velocity.y))
		state.hit_timer = 6
		_after_impact(ball,state,velocity,"left" if x<=412 else "right")

static func step(ball: OriginalBallMotion, previous_position: Vector2i, previous_velocity: Vector2i, initial: Dictionary, rotated: bool = false, random_word: int = 0) -> Dictionary:
	var state := initial.duplicate()
	state.events = []
	state.sounds = []
	if ball.gravity == 0: return state
	var velocity := {"x":ball.velocity_fixed.x,"y":ball.velocity_fixed.y,"z":ball.vertical_velocity_fixed}
	_process(ball,previous_position,previous_velocity,state,velocity,rotated,random_word)
	ball.velocity_fixed = Vector2i(int(velocity.x),int(velocity.y))
	ball.vertical_velocity_fixed = int(velocity.z)
	return state
