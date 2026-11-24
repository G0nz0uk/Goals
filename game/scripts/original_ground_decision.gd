class_name OriginalGroundDecision
extends RefCounted
## Original $1b8a6 low-ball AI policy, stopping before action coroutines.
const Recipients = preload("res://scripts/original_recipient_ai.gd")

static func choose(state: Dictionary, own: Dictionary, opposing: Dictionary, teammates: Array, opponents: Array, null_position: Vector2i) -> Dictionary:
	if int(state.direction) == int(state.desired_direction) and int(state.ball_distance_squared) > 64:
		return {"route": "pursuit"}
	var player: Vector2i = state.position
	var sector := int(state.sector) if int(state.side) != 0 else 11-int(state.sector)
	var group: int = [0,1,2,5,3,1,2,4,0,1,2,5][sector]
	var order := Recipients.preference(player,Vector2i(456,int(state.preference_goal_y)))
	var safe := Recipients.safe_choice(own,opposing,teammates,opponents,order,null_position)
	var unmarked := Recipients.unmarked_choice(own,opposing,order)
	var long_pass := Recipients.long_pass_choice(own,opposing,order)
	var threshold: int = [27648,20736,36864,9216,129600,129600][group]
	var space := Recipients.space_choice(player,opposing,order,threshold)
	var actual_distance := player.distance_squared_to(Vector2i(456,int(state.goal_y)))
	var shot_distance := actual_distance
	if actual_distance > 129600 or int(state.projection_left) > 552 or int(state.projection_right) < 360:
		shot_distance = 5760000
	if group == 3:
		if actual_distance < 11664:
			# Table-builder maximum 490000 retains D2 high word seven; the
			# close-range squared Y difference leaves D1 high word zero.
			return {"route":"action_1be3e","fraction_x":0,"fraction_y":7}
		if space.rank < 2: return action("dribble",space)
		if safe.rank < 1: return action("pass",safe)
		if shot_distance < 69696: return {"route":"action_1be48"}
		if long_pass.rank < 1: return action("chip",long_pass)
		if space.rank < 3: return action("dribble",space)
		if shot_distance < 129600: return {"route":"action_1be48"}
		if space.rank < 8: return action("dribble",space)
		return {"route":"shot_decision"}
	if group == 0:
		if safe.rank < 3: return action("pass",safe)
		if shot_distance < 69696: return {"route":"action_1be48"}
		if long_pass.rank < 1: return action("chip",long_pass)
		if space.rank < 3: return action("dribble",space)
		if shot_distance < 129600: return {"route":"action_1be48"}
		if space.rank < 8: return action("dribble",space)
		return {"route":"shot_decision"}
	if group == 1 or group == 2:
		var recipient: Dictionary = safe if group == 1 else unmarked
		if recipient.rank < 3: return action("pass",recipient)
		if space.rank < 3: return action("dribble",space)
		if recipient.rank < 5: return action("pass",recipient)
		if space.rank < (7 if group == 1 else 5): return action("dribble",space)
		if long_pass.rank < 3: return action("chip",long_pass)
		if space.rank < 8: return action("dribble",space)
		return {"route":"shot_decision" if group == 1 else "central_kick"}
	if group == 4:
		if unmarked.rank < 3: return action("pass",unmarked)
		if space.rank < 5: return action("dribble",space)
		if unmarked.rank < 8: return action("pass",unmarked)
		return {"route":"long_kick"}
	if unmarked.rank < 2: return action("pass",unmarked)
	if safe.rank < 2: return action("pass",safe)
	if space.rank < 5: return action("dribble",space)
	if long_pass.rank < 2: return action("chip",long_pass)
	return {"route":"central_kick"}

static func action(route: String, choice: Dictionary) -> Dictionary:
	var result := {"route":route}
	if route == "dribble" or route == "chip": result.direction = int(choice.direction)
	if route == "pass" or route == "chip": result.player = int(choice.player)
	return result
