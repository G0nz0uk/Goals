class_name OriginalContestedControl
extends RefCounted
## $1a4a4-$1a6f2 controlled contested-ball responses, to handler boundaries.
## Controller movement/input, acquisition body and collision-wait follow separately.
const Motion = preload("res://scripts/original_ball_motion.gd")
const ControlBall = preload("res://scripts/original_ball_control.gd")
const Contact = preload("res://scripts/original_team_decision.gd")

static func _reachable(actor: Dictionary) -> bool:
	var height := Motion.signed_word(int(actor.height))
	return Motion.signed_word(int(actor.cooldown)) <= 0 and height <= 22 and Motion.signed_long(int(actor.distance_squared)) <= (81 if height<=17 else 64)

static func _steal(actor: Dictionary, ball: Vector2i) -> String:
	var direction := ControlBall.direction_sector(ball-Vector2i(actor.position))
	if ((direction-int(actor.direction)+1)&7) >= 3: return "controlled_free"
	actor.fire_latch = -1
	return "steal"

static func resolve(initial: Dictionary, enemy_initial: Dictionary, ball: Vector2i, random: OriginalShooting) -> Dictionary:
	var actor := initial.duplicate()
	var enemy := enemy_initial.duplicate()
	var route := "controlled_free"
	var delta: Vector2i = enemy.position-actor.position
	var outcome := 0
	if delta.length_squared() <= 196:
		outcome = Contact.contact_outcome(actor.position,int(actor.direction),int(actor.speed_fixed),enemy.position,int(enemy.direction),int(enemy.speed_fixed))
	if outcome > 0:
		if outcome == 2:
			enemy.speed_fixed = int(enemy.speed_fixed)&65535
			enemy.requested_speed = 0
			if int(enemy.action_state) == 0:
				enemy.action_state = 2
				enemy.interruption = "stun"
			# Unlike the AI collision adapter, this caller retains enemy ownership
			# until actual acquisition or a later owner callback clears it.
			actor.speed_fixed = int(actor.speed_fixed)&65535
		else:
			var difference := Motion.signed_long(int(enemy.speed_fixed)-int(actor.speed_fixed))
			enemy.speed_fixed = int(enemy.speed_fixed)&65535
			enemy.requested_speed = 0
			if difference >= 0: actor.speed_fixed = Motion.signed_long(int(actor.speed_fixed)+difference)
		if _reachable(actor): route = _steal(actor,ball)
	elif outcome == -2:
		actor.speed_fixed = int(actor.speed_fixed)&65535
		actor.requested_speed = 0
		actor.timer = 9
		route = "collision_wait"
	elif outcome == -1:
		var difference := Motion.signed_long(int(actor.speed_fixed)-int(enemy.speed_fixed))
		actor.speed_fixed = int(actor.speed_fixed)&65535
		actor.requested_speed = 0
		if difference >= 0: enemy.speed_fixed = Motion.signed_long(int(enemy.speed_fixed)+difference)
		route = "controller_callback"
		if Motion.signed_word(difference>>16) > 20:
			var denominator := 40 if Motion.signed_word(int(enemy.speed_fixed)>>16) < 20 else 100
			if random.next_word()%denominator <= 10:
				var own_sample := random.next_word()%((int(actor.stat188)+50)&65535)
				var enemy_sample := random.next_word()%((int(enemy.stat188)+1)&65535)
				if Motion.signed_word(own_sample) > Motion.signed_word(enemy_sample):
					enemy.owner = false
					if int(enemy.action_state) == 0:
						enemy.action_state = 1
						enemy.interruption = "fall"
					route = "normal_start"
	elif _reachable(actor):
		var own_score := Motion.signed_long(int(actor.distance_squared)-Motion.signed_word(int(actor.stat188)))
		var enemy_score := Motion.signed_long(int(enemy.distance_squared)-Motion.signed_word(int(enemy.stat188)))
		if enemy_score > own_score: route = _steal(actor,ball)
	return {"actor":actor,"opponent":enemy,"route":route}
