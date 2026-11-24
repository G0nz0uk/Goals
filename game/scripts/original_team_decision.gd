class_name OriginalTeamDecision
extends RefCounted
## SR pursuit-priority $1b12a and player-contact table $1b198.
## Scheduler integration remains incomplete; raw contact outcomes are not fouls.
const BallControl = preload("res://scripts/original_ball_control.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
static var CONTACT_TABLE: Array = OriginalBinary.table("original_team_decision.gd:CONTACT_TABLE")

static func rank_team(players: Array, ball: Vector2i, previous_nearest: Array) -> Dictionary:
	# Ranking/cooldown portions of $1364a-$137ba. Real scheduler interleaves
	# each record with its action and animation callbacks; this helper does not.
	var actors := players.duplicate(true)
	var nearest := [int(previous_nearest[0]), int(previous_nearest[1])]
	var distances := [4000000, 4000000]
	for index in range(actors.size()):
		var actor: Dictionary = actors[index]
		if not actor.active: continue
		var delta := ball - Vector2i(actor.position)
		actor.distance_squared = delta.x * delta.x + delta.y * delta.y
		if int(actor.role) != 0 and int(actor.action_state) == 0:
			if int(actor.distance_squared) < int(distances[0]):
				nearest[1] = nearest[0]
				distances[1] = distances[0]
				nearest[0] = index
				distances[0] = int(actor.distance_squared)
			elif int(actor.distance_squared) < int(distances[1]):
				nearest[1] = index
				distances[1] = int(actor.distance_squared)
		if int(actor.cooldown) > 0: actor.cooldown = int(actor.cooldown) - 1
	return {"players": actors, "nearest": nearest, "distances": distances}

static func pursuit_priority(players: Array, candidate: int, ball: Vector2i, ball_direction: int, speed_word: int) -> bool:
	# Caller supplies ten outfield players; goalkeeper is excluded by +$422.
	# The tested candidate is not re-filtered for activity by this routine.
	if speed_word == 0: return false
	var actor: Dictionary = players[candidate]
	var bearing := BallControl.direction_sector(ball - Vector2i(actor.position))
	if ((bearing - ball_direction + 5) & 7) >= 3: return false
	for index in range(players.size()):
		if index == candidate or not players[index].active: continue
		var other: Dictionary = players[index]
		if int(other.distance_squared) >= int(actor.distance_squared): continue
		bearing = BallControl.direction_sector(ball - Vector2i(other.position))
		if ((bearing - ball_direction + 5) & 7) < 3: return false
	return true

static func contact_outcome(player: Vector2i, direction: int, speed_fixed: int, opponent: Vector2i, opponent_direction: int, opponent_speed_fixed: int) -> int:
	# $1b198-$1b1dc. Code 3 delegates to full fixed-point speed comparison;
	# equal speed selects -2. Meaning of each outcome is assigned by callers.
	var bearing := BallControl.direction_sector(opponent - player)
	var row := (bearing - direction + 4) & 7
	var column := (opponent_direction - direction) & 7
	var outcome: int = CONTACT_TABLE[row * 8 + column]
	if outcome == 3:
		return 2 if Motion.signed_long(speed_fixed) > Motion.signed_long(opponent_speed_fixed) else -2
	return outcome

static func dispatch(players: Array, candidate: int, ball: Vector2i, height: int, own_owner: int, opponent_owner: bool, nearest: int, tested_role: int, ball_direction: int, speed_word: int, fire_latch: int) -> Dictionary:
	# $1a388-$1a4a4 up to the selected handler entry, not those handlers.
	var actor: Dictionary = players[candidate]
	var controlled: bool = actor.controlled
	if own_owner >= 0:
		if own_owner == candidate: return {"route": "owner", "fire_latch": fire_latch}
		if int(actor.receive_timer) >= 0:
			return {"route": "controller" if controlled else "formation", "fire_latch": fire_latch}
	elif opponent_owner:
		if controlled: return {"route": "contested_control", "fire_latch": fire_latch}
		return {"route": off_ball_route(players, candidate, ball, nearest, tested_role, ball_direction, speed_word), "fire_latch": fire_latch}
	# Ordinary low-ball acquisition before off-ball selection. Height 18..22
	# uses a smaller radius; positive action cooldown blocks acquisition.
	var reachable := int(actor.cooldown) <= 0 and height <= 22 and int(actor.distance_squared) <= (81 if height <= 17 else 64)
	if reachable:
		return {"route": "acquire", "fire_latch": -1 if controlled else fire_latch}
	if controlled: return {"route": "controlled_free", "fire_latch": fire_latch}
	return {"route": off_ball_route(players, candidate, ball, nearest, tested_role, ball_direction, speed_word), "fire_latch": fire_latch}

static func off_ball_route(players: Array, candidate: int, ball: Vector2i, nearest: int, tested_role: int, ball_direction: int, speed_word: int) -> String:
	if candidate == nearest: return "primary_pursuit"
	if int(players[candidate].role) == tested_role and pursuit_priority(players, candidate, ball, ball_direction, speed_word):
		return "secondary_pursuit"
	return "formation"
