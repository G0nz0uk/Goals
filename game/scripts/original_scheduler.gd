class_name OriginalScheduler
extends RefCounted
## $1364a-$137ba: 22 actor action/animation callbacks interleaved with ranking.
## Match root, ball physics and dispatch bodies are supplied by the caller.
const Motion = preload("res://scripts/original_ball_motion.gd")

static func step(players: Array, ball: OriginalBallMotion, previous_nearest: Array, action: Callable, animation: Callable) -> Dictionary:
	assert(players.size() == 22 and previous_nearest.size() == 2)
	var scratch := {"nearest":[int(previous_nearest[0]),int(previous_nearest[1])],"distances":[4000000,4000000]}
	var teams: Array = []
	for side in range(2):
		# Original resets the distances but RETAINS global nearest pointers.
		# Team one can therefore inherit team zero's pointers if nobody ranks.
		scratch.distances = [4000000,4000000]
		for role in range(11):
			var index := side*11+role
			var actor: Dictionary = players[index]
			if not bool(actor.active): continue
			var position: Vector2i = actor.position_fixed
			var dx := Motion.signed_word((ball.position_fixed.x>>16)-(position.x>>16))
			var dy := Motion.signed_word((ball.position_fixed.y>>16)-(position.y>>16))
			var dx_squared := dx*dx
			var distance := Motion.signed_long(dx_squared+dy*dy)
			actor.distance_squared = distance
			if Motion.signed_word(int(actor.role)) != 0 and Motion.signed_word(int(actor.action_state)) == 0:
				if distance < int(scratch.distances[0]):
					scratch.nearest[1] = scratch.nearest[0]
					scratch.distances[1] = scratch.distances[0]
					scratch.nearest[0] = index
					scratch.distances[0] = distance
				elif distance < int(scratch.distances[1]):
					scratch.nearest[1] = index
					scratch.distances[1] = distance
			if Motion.signed_word(int(actor.cooldown)) > 0: actor.cooldown = Motion.signed_word(int(actor.cooldown)-1)
			var context := {"side":side,"sprite_base":0 if side == 0 else 280,"dx_squared":dx_squared,"distance_squared":distance,"scratch":scratch,"teams":teams}
			# The source ranks BEFORE this actor's action, then animates immediately.
			# Changes to the ball/other actors reach the very next action this update.
			if action.is_valid(): action.call(index,context)
			if animation.is_valid(): animation.call(index,context)
		teams.append({"nearest":scratch.nearest.duplicate(),"distances":scratch.distances.duplicate()})
	return {"teams":teams,"nearest":scratch.nearest.duplicate()}
