class_name OriginalTactics
extends RefCounted
const Motion = preload("res://scripts/original_ball_motion.gd")

static func shot_projections(ball: Vector2i) -> Vector3i:
	# $9b42-$9b6c: three crossing X values from the current ball position.
	var x := Motion.signed_word(ball.x>>16)
	var distance_y := Motion.signed_word(ball.y>>16)
	if distance_y >= 696: distance_y = Motion.signed_word(1392-distance_y)
	return Vector3i(Motion.signed_word(x-distance_y),x,Motion.signed_word(x+distance_y))

static func ball_sector(ball: Vector2i) -> int:
	# $9b0a-$9b3e: three columns of four sectors.
	@warning_ignore("integer_division")
	var column: int = clampi((ball.x >> 16) / 304, 0, 2)
	@warning_ignore("integer_division")
	var row: int = clampi((ball.y >> 16) / 348, 0, 3)
	return column * 4 + row

static func target(roles: Array, role: int, sector: int, side: int, own_owner_role: int = -1, opponent_possession: bool = false) -> Vector2i:
	# $142c0-$142fc. The file loader $165ac mirrors both axes for side zero.
	var cell := (11 - sector) if side != 0 else sector
	if own_owner_role >= 0:
		cell += (own_owner_role + 1) * 12
	elif opponent_possession:
		cell += 12
	var xy: Array = roles[role-1][cell]
	var result := Vector2i(int(xy[0]),int(xy[1]))
	return result if side != 0 else Vector2i(912,1392)-result

static func requested_speed(player: Vector2i, destination: Vector2i, speed_word: int, maximum: int) -> int:
	# Ordinary off-ball movement $14398-$143de, excluding set-piece/height states.
	var delta := destination - Vector2i(player.x >> 16, player.y >> 16)
	var distance := delta.x * delta.x + delta.y * delta.y
	if distance < 64:
		return 0
	var braking_distance := (speed_word * speed_word) >> 3
	braking_distance += braking_distance >> 6
	return 10 if distance < braking_distance else maximum

static func state_target(roles: Array, role: int, sector: int, side: int, team_state: int, exit_x: int, own_owner_role: int = -1, opponent_possession: bool = false) -> Vector2i:
	# $142fe-$14350 selects the eight restart cells at the end of each role.
	if team_state==0 or (team_state>8 and team_state!=10):
		return target(roles,role,sector,side,own_owner_role,opponent_possession)
	var cell: int
	if team_state==10:
		# Source enters $14370 directly: fixed cell 4 has NO side-sector inversion.
		cell = 4
		if own_owner_role>=0: cell += (own_owner_role+1)*12
		elif opponent_possession: cell += 12
	elif team_state>=3 and team_state<=6:
		cell = 148+team_state-3
	else:
		assert(team_state in [1,2,7,8])
		var state := team_state-6 if team_state>=7 else team_state
		var offset := (2-state)*2+(1 if exit_x>456 else 0)
		if side==0: offset ^= 1
		cell = 144+offset
	var xy: Array = roles[role-1][cell]
	var result := Vector2i(int(xy[0]),int(xy[1]))
	return result if side!=0 else Vector2i(912,1392)-result
