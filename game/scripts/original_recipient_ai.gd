class_name OriginalRecipientAI
extends RefCounted
## SR $139ee sector/quadrant tables, $1390e preference order and $13c90.
const BallControl = preload("res://scripts/original_ball_control.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")
static var ORDERS: Array = OriginalBinary.table("original_recipient_ai.gd:ORDERS")

static func build(player: Vector2i, candidates: Array, minimum: int, maximum: int, self_index: int = -1) -> Dictionary:
	var result := {"sector_distances": [], "quadrant_distances": [], "sector_players": [], "quadrant_players": [], "quadrants": []}
	for key in ["sector_distances", "quadrant_distances", "sector_players", "quadrant_players"]:
		result[key].resize(8)
		result[key].fill(-1)
	for index in range(candidates.size()):
		var actor: Dictionary = candidates[index]
		result.quadrants.append(int(actor.get("quadrant", -1)))
		var distance := int(actor.distance_squared)
		if index == self_index or not bool(actor.active) or int(actor.action_state) != 0 or distance <= minimum or distance >= maximum: continue
		var delta: Vector2i = actor.position - player
		var sector := BallControl.direction_sector(delta)
		var quadrant := Pursuit.quadrant_of(delta)
		result.quadrants[index] = quadrant
		if int(result.sector_distances[sector]) < 0 or distance < int(result.sector_distances[sector]):
			result.sector_distances[sector] = distance
			result.sector_players[sector] = index
		if int(result.quadrant_distances[quadrant]) < 0 or distance < int(result.quadrant_distances[quadrant]):
			result.quadrant_distances[quadrant] = distance
			result.quadrant_players[quadrant] = index
	return result

static func preference(player: Vector2i, goal: Vector2i) -> Array:
	var delta := goal - player
	var sector := BallControl.direction_sector(delta)
	var quadrant := Pursuit.quadrant_of(delta)
	return ORDERS[quadrant * 2 + ((sector - quadrant) & 7)]

static func safe_choice(own: Dictionary, opposing: Dictionary, teammates: Array, opponents: Array, order: Array, null_position: Vector2i) -> Dictionary:
	# Preserve $13d42's sector-indexed opponent QUADRANT pointer lookup.
	# A null pointer reads address-zero coordinates in the original; that memory
	# content is explicit input here, not an assumed live Amiga value.
	for rank in range(8):
		var sector := int(order[rank])
		var distance := int(own.sector_distances[sector])
		if distance < 0: continue
		var recipient := int(own.sector_players[sector])
		var xy: Vector2i = teammates[recipient].position
		var enemy_distance := int(opposing.sector_distances[sector])
		if enemy_distance >= 0:
			if enemy_distance < distance: continue
			var enemy: Vector2i = opponents[int(opposing.sector_players[sector])].position
			if xy.distance_squared_to(enemy) < 2500: continue
		var adjacent_blocked := false
		for adjacent in [(sector+1)&7,(sector+7)&7]:
			var adjacent_distance := int(opposing.sector_distances[adjacent])
			if adjacent_distance >= 0 and adjacent_distance < 2500: adjacent_blocked = true
		if adjacent_blocked: continue
		var quadrant := int(own.quadrants[recipient])
		enemy_distance = int(opposing.quadrant_distances[quadrant])
		if enemy_distance >= 0:
			if enemy_distance < distance: continue
			var enemy_index := int(opposing.quadrant_players[sector])
			var enemy: Vector2i = null_position if enemy_index < 0 else Vector2i(opponents[enemy_index].position)
			if xy.distance_squared_to(enemy) < 2500: continue
		return {"player": recipient, "rank": rank, "direction": sector}
	return {"player": -1, "rank": 8, "direction": int(order[7])}

static func unmarked_choice(own: Dictionary, opposing: Dictionary, order: Array) -> Dictionary:
	# $13dc2: both the opponent sector and recipient quadrant must be empty.
	for rank in range(8):
		var sector := int(order[rank])
		if int(own.sector_distances[sector]) < 0: continue
		var recipient := int(own.sector_players[sector])
		var quadrant := int(own.quadrants[recipient])
		if int(opposing.sector_distances[sector]) >= 0 or int(opposing.quadrant_distances[quadrant]) >= 0: continue
		return {"player": recipient, "rank": rank, "direction": sector}
	return {"player": -1, "rank": 8, "direction": int(order[7])}

static func throw_choice(own: Dictionary, opposing: Dictionary, order: Array) -> Dictionary:
	# $1c838: only same-sector opposition is tested. Equality permits the throw.
	for rank in range(8):
		var sector := int(order[rank])
		var distance := int(own.sector_distances[sector])
		if distance<0: continue
		var enemy_distance := int(opposing.sector_distances[sector])
		if enemy_distance>=0 and enemy_distance<distance: continue
		return {"player":int(own.sector_players[sector]),"rank":rank,"direction":sector}
	return {"player":-1,"rank":8,"direction":int(order[7])}

static func directional_choice(own: Dictionary, direction: int) -> int:
	# $13c4c: exact sector, then the nearer adjacent sector (right wins ties).
	var sector := direction&7
	if int(own.sector_players[sector])>=0: return int(own.sector_players[sector])
	var left := (sector+7)&7
	var right := (sector+1)&7
	if int(own.sector_players[left])<0: return int(own.sector_players[right])
	if int(own.sector_players[right])<0: return int(own.sector_players[left])
	return int(own.sector_players[left] if int(own.sector_distances[left])<int(own.sector_distances[right]) else own.sector_players[right])

static func long_pass_choice(own: Dictionary, opposing: Dictionary, order: Array) -> Dictionary:
	# $13e1c: unsigned comparisons treat -1 table entries as clear space.
	# $13e5a masks the offset to $1c, so the final lookup is in OWN quadrants.
	for rank in range(8):
		var sector := int(order[rank])
		if int(own.sector_distances[sector]) < 57600: continue
		var blocked := false
		for distance in [opposing.sector_distances[sector], opposing.quadrant_distances[sector], own.quadrant_distances[(sector+7)&7]]:
			if int(distance) >= 0 and int(distance) < 7056: blocked = true
		if blocked: continue
		return {"player": int(own.sector_players[sector]), "rank": rank, "direction": sector}
	return {"player": -1, "rank": 8, "direction": int(order[7])}

static func direction_inside_field(player: Vector2i, direction: int) -> bool:
	var flags: int = OriginalBinary.table("original_recipient_ai.gd:flags")[direction]
	return not ((flags & 1 and player.y < 75) or (flags & 2 and player.y > 1317) or (flags & 4 and player.x > 837) or (flags & 8 and player.x < 75))

static func space_choice(player: Vector2i, opposing: Dictionary, order: Array, threshold: int = 90000, running: bool = false) -> Dictionary:
	# $13a8e/$13a92 quadrant clearance; $13b12 running sector clearance.
	for rank in range(8):
		var direction := int(order[rank])
		if not direction_inside_field(player,direction): continue
		var distances: Array = opposing.sector_distances if running else opposing.quadrant_distances
		var blocked := false
		var checks: Array = [[direction,90000],[(direction+7)&7,22500],[(direction+1)&7,22500]] if running else [[direction,threshold],[(direction+7)&7,threshold]]
		for check in checks:
			var distance := int(distances[int(check[0])])
			if distance >= 0 and (distance < int(check[1]) if running else distance <= int(check[1])): blocked = true
		if not blocked: return {"rank": rank, "direction": direction}
	return {"rank": 8, "direction": int(order[7])}
