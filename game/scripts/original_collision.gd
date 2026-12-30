class_name OriginalCollision
extends RefCounted
## $1a9ce-$1ab2c collision responses, stopping before pursuit/acquisition.
const Motion = preload("res://scripts/original_ball_motion.gd")

static func resolve(outcome: int, initial: Dictionary, enemy_initial: Dictionary, random: OriginalShooting) -> Dictionary:
	assert(outcome in [-2,-1,1,2])
	var actor := initial.duplicate()
	var enemy := enemy_initial.duplicate()
	var route := "pursuit"
	if outcome > 0:
		if outcome == 2:
			enemy.speed_fixed = int(enemy.speed_fixed)&65535
			enemy.requested_speed = 0
			if int(enemy.action_state) == 0:
				enemy.action_state = 2
				enemy.interruption = "stun"
				enemy.owner = false
			actor.speed_fixed = int(actor.speed_fixed)&65535
		else:
			var difference := Motion.signed_long(int(enemy.speed_fixed)-int(actor.speed_fixed))
			enemy.speed_fixed = int(enemy.speed_fixed)&65535
			enemy.requested_speed = 0
			if difference >= 0: actor.speed_fixed = Motion.signed_long(int(actor.speed_fixed)+difference)
		if int(actor.cooldown) <= 0 and int(actor.height) <= 22 and int(actor.distance_squared) <= (81 if int(actor.height) <= 17 else 64): route = "steal"
	elif outcome == -2:
		actor.speed_fixed = int(actor.speed_fixed)&65535
		actor.requested_speed = 0
		actor.timer = 9
		route = "collision_wait"
	else:
		var difference := Motion.signed_long(int(actor.speed_fixed)-int(enemy.speed_fixed))
		actor.speed_fixed = int(actor.speed_fixed)&65535
		actor.requested_speed = 0
		if difference >= 0: enemy.speed_fixed = Motion.signed_long(int(enemy.speed_fixed)+difference)
		if Motion.signed_word(difference>>16) > 20 and random.next_word()%100 <= 10:
			var own_sample := random.next_word()%((int(actor.stat188)+50)&65535)
			var enemy_sample := random.next_word()%((int(enemy.stat188)+1)&65535)
			if Motion.signed_word(own_sample) > Motion.signed_word(enemy_sample):
				enemy.owner = false
				if int(enemy.action_state) == 0:
					enemy.action_state = 1
					enemy.interruption = "fall"
				route = "normal"
	return {"actor":actor,"opponent":enemy,"route":route}
