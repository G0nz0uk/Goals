class_name OriginalOffBall
extends RefCounted
## Uncontrolled primary pursuit $1a7ae-$1ab7c up to action entry points.
const BallControl = preload("res://scripts/original_ball_control.gd")
const TeamDecision = preload("res://scripts/original_team_decision.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")

static func _reachable(state: Dictionary) -> bool:
	return int(state.cooldown) <= 0 and int(state.height) <= 22 and int(state.distance_squared) <= (81 if int(state.height) <= 17 else 64)

static func choose(state: Dictionary, random: OriginalShooting) -> Dictionary:
	var height := int(state.height)
	var distance := int(state.distance_squared)
	if height > 12 and height <= 56 and distance <= 900:
		if random.next_word()%10000 <= 200: return {"route":"header"}
	var contested := not Dictionary(state.opponent).is_empty()
	if distance <= 1296 and int(state.speed_word) >= 4 and height <= 12:
		var denominator := (Motion.signed_word((int(state.difficulty)<<3)+200)<<3)&65535
		var sample := random.next_word()%denominator
		if Motion.signed_word(sample) < int(state.stat184):
			var bearing := BallControl.direction_sector(Vector2i(state.ball)-Vector2i(state.position))
			if ((bearing-int(state.direction)+1)&7) < 3:
				if contested:
					var opponent: Dictionary = state.opponent
					if Motion.signed_word(sample) < (int(state.stat184)>>3): return {"route":"aerial_kick"}
					var enemy_bearing := BallControl.direction_sector(Vector2i(opponent.position)-Vector2i(state.position))
					if ((enemy_bearing-int(state.direction)+1)&7) >= 3 or ((enemy_bearing-int(opponent.direction)-3)&7) < 3:
						return {"route":"aerial_kick"}
				elif int(state.opponent_nearest_distance) <= distance:
					var facing := ((int(state.direction)-2)&7) if int(state.side) == 0 else ((int(state.direction)+2)&7)
					if facing <= 4: return {"route":"aerial_kick"}
	if not contested: return {"route":"acquire" if _reachable(state) else "pursuit"}
	var opponent: Dictionary = state.opponent
	var enemy_delta: Vector2i = opponent.position-state.position
	if enemy_delta.length_squared() <= 196:
		var outcome := TeamDecision.contact_outcome(state.position,int(state.direction),int(state.speed_fixed),opponent.position,int(opponent.direction),int(opponent.speed_fixed))
		if outcome != 0: return {"route":"collision","outcome":outcome}
	if _reachable(state) and int(opponent.distance_squared)-int(opponent.stat188) > distance-int(state.stat188):
		return {"route":"steal"}
	return {"route":"pursuit"}
