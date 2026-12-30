extends RefCounted
## $1a382-$1a4a4, including recipient expiry/contact metadata before owner entry.
## Selected movement/contact handlers remain separate; cached ranking explicit.
const Motion = preload("res://scripts/original_ball_motion.gd")
const Team = preload("res://scripts/original_team_decision.gd")

static func step(players: Array, index: int, team: int, ball_xy: Vector2i, height: int, ball_direction: int, speed_word: int, state: Dictionary) -> String:
	var actor: Dictionary = players[index]
	var own_owner := int(state.owners[team])
	var enemy_owner := int(state.owners[1-team])
	var can_acquire := Motion.signed_word(int(actor.cooldown))<=0 and Motion.signed_word(height)<=22 and Motion.signed_long(int(actor.distance_squared))<=(81 if Motion.signed_word(height)<=17 else 64)
	if own_owner==index:
		actor.receive_timer = Motion.signed_word(int(actor.receive_timer)-1)
		if int(actor.receive_timer)<=0:
			state.owners[team] = -1
			return "expired"
		if not can_acquire: return "pursuit"
		state.last_contact = index
		state.last_team = team
		state.contact_ball = ball_xy
		actor.receive_timer = 0
		return "receive_acquire"
	if own_owner>=0:
		if Motion.signed_word(int(actor.receive_timer))>=0: return "controller" if bool(actor.controlled) else "formation"
	elif enemy_owner>=0:
		if bool(actor.controlled): return "contested_control"
		return _off_ball(players,index,team,ball_xy,ball_direction,speed_word,state)
	if can_acquire:
		if bool(actor.controlled): state.controllers[team].remembered_direction = -1
		return "acquire"
	if bool(actor.controlled): return "controlled_free"
	return _off_ball(players,index,team,ball_xy,ball_direction,speed_word,state)

static func _off_ball(players: Array, index: int, team: int, ball_xy: Vector2i, ball_direction: int, speed_word: int, state: Dictionary) -> String:
	if index==int(state.nearest[team]): return "primary_pursuit"
	if Motion.signed_word(int(actor_role(players,index)))==Motion.signed_word(int(state.tested_index)):
		var outfield: Array = []
		var candidate := -1
		for role in range(1,11):
			var actor_index := team*11+role
			if actor_index==index: candidate = outfield.size()
			outfield.append(players[actor_index])
		if candidate>=0 and Team.pursuit_priority(outfield,candidate,ball_xy,ball_direction,speed_word): return "secondary_pursuit"
	return "formation"

static func actor_role(players: Array, index: int) -> int:
	return int(players[index].role)
