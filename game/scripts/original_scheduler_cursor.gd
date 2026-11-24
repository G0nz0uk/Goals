extends RefCounted
## Resumable $1364a-$137ba sweep: modal actions can suspend before animation.
const Motion = preload("res://scripts/original_ball_motion.gd")
var players: Array = []
var ball: OriginalBallMotion
var action: Callable
var animation: Callable
var cursor := 0
var scratch: Dictionary = {}
var teams: Array = []
var pending: Dictionary = {}

func begin(actors: Array, match_ball: OriginalBallMotion, previous_nearest: Array, action_callback: Callable, animation_callback: Callable) -> void:
	assert(actors.size()==22 and previous_nearest.size()==2)
	players = actors
	ball = match_ball
	action = action_callback
	animation = animation_callback
	cursor = 0
	scratch = {"nearest":previous_nearest.duplicate(),"distances":[4000000,4000000]}
	teams = []
	pending = {}

func _advance() -> void:
	cursor += 1
	if cursor%11==0:
		teams.append({"nearest":scratch.nearest.duplicate(),"distances":scratch.distances.duplicate()})
		scratch.distances = [4000000,4000000]

func run() -> bool:
	if not pending.is_empty(): return false
	while cursor<22:
		var actor: Dictionary = players[cursor]
		if not bool(actor.active):
			_advance()
			continue
		var position: Vector2i = actor.position_fixed
		var dx := Motion.signed_word((ball.position_fixed.x>>16)-(position.x>>16))
		var dy := Motion.signed_word((ball.position_fixed.y>>16)-(position.y>>16))
		var dx_squared := dx*dx
		var distance := Motion.signed_long(dx_squared+dy*dy)
		actor.distance_squared = distance
		if Motion.signed_word(int(actor.role))!=0 and Motion.signed_word(int(actor.action_state))==0:
			if distance<int(scratch.distances[0]):
				scratch.nearest[1] = scratch.nearest[0]
				scratch.distances[1] = scratch.distances[0]
				scratch.nearest[0] = cursor
				scratch.distances[0] = distance
			elif distance<int(scratch.distances[1]):
				scratch.nearest[1] = cursor
				scratch.distances[1] = distance
		if Motion.signed_word(int(actor.cooldown))>0: actor.cooldown = Motion.signed_word(int(actor.cooldown)-1)
		var side := 0 if cursor<11 else 1
		var context := {"side":side,"sprite_base":0 if side==0 else 280,"dx_squared":dx_squared,"distance_squared":distance,"scratch":scratch,"teams":teams}
		if action.is_valid():
			var result: Variant = action.call(cursor,context)
			if result is bool and not result:
				pending = context
				return false
		if animation.is_valid(): animation.call(cursor,context)
		_advance()
	return true

func resume() -> bool:
	assert(not pending.is_empty())
	if animation.is_valid(): animation.call(cursor,pending)
	pending = {}
	_advance()
	return run()

func result() -> Dictionary:
	assert(cursor==22 and pending.is_empty())
	return {"teams":teams,"nearest":scratch.nearest.duplicate()}
