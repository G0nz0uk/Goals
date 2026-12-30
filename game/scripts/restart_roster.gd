extends RefCounted
## Research composition of restart callbacks and the recovered resumable sweep.
## Normal-match dispatch is exposed as a request, not replaced with invented AI.
const Movement = preload("res://scripts/original_locomotion.gd")
const KeeperMovement = preload("res://scripts/original_keeper_locomotion.gd")
const Kernel = preload("res://scripts/original_goalkeeper.gd")
const Tactics = preload("res://scripts/original_tactics.gd")
const Formation = preload("res://scripts/original_formation.gd")
const Support = preload("res://scripts/original_throw_support.gd")
const Sweep = preload("res://scripts/original_scheduler_cursor.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
var rows: Array = []
var roles: Array = []
var ball: OriginalBallMotion
var nearest := [-1,-1]
var team_nearest := [[2,3],[13,14]]
var team_states := Vector2i.ZERO
var owners: Array = [-1,-1]
var exit_position := Vector2i.ZERO
var contact := -1
var moved_count := 0
var tested_index := 0 # Explicit exercise input; match selection must supply it.
var team_sides := Vector2i(0,1)
var selected_index := -1
var actor_action: Callable
var actor_animation: Callable
var normal_action: Callable
var normal_animation: Callable
var state_override: Callable
var normal_formation_ready: Callable
var formation_target_override: Callable # Explicit synthetic tactics for CPU comparisons.
var callback_list: Array = []
var sweep := Sweep.new()

func _init(orientations: Vector2i = Vector2i(0,1)) -> void:
	team_sides = orientations
	roles = OriginalAssets.json("res://assets/original/tactics/4-4-2.json").roles
	var sample: Dictionary = OriginalAssets.json("res://assets/original/tactics/sample-team.json")
	for index in range(22):
		var team := 0 if index<11 else 1
		var side := int(team_sides[team])
		var role := index%11
		var movement: OriginalLocomotion = KeeperMovement.new() if role==0 else Movement.new()
		movement.maximum_speed = int(sample.maximum_speeds[role])
		movement.direction = 4 if side==0 else 0
		movement.pose = (560 if role==0 else 0)+movement.direction
		movement.fixed_position = (Vector2i(456,6 if side==0 else 1386) if role==0 else Tactics.target(roles,role,6,side))*65536
		rows.append({"movement":movement,"anchor":Vector2i(8,17),"active":true,"position_fixed":movement.fixed_position,"role":role,"team":team,"action_state":0,"cooldown":0,"distance_squared":0,"receive_timer":0,"callback":0,"mode":"idle","requested_speed":0,"desired_direction":movement.direction,"quadrant":-1,"support":null})

func _owner_role(side: int) -> int:
	return int(owners[side])%11 if int(owners[side])>=0 else -1

func _formation(index: int, context: Dictionary) -> void:
	var row: Dictionary = rows[index]
	var movement: OriginalLocomotion = row.movement
	var side := int(row.team)
	var state := int(team_states[side])
	var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	var destination := Tactics.state_target(roles,int(row.role),Tactics.ball_sector(ball.position_fixed),int(team_sides[side]),state,exit_position.x,_owner_role(side),int(owners[1-side])>=0)
	var initial := {"speed":movement.speed_fixed>>16,"maximum":movement.maximum_speed,"desired_direction":row.desired_direction,"requested_speed":row.requested_speed,"quadrant":row.quadrant,"moved_count":moved_count,"tested_index":tested_index,"player_index":int(row.role)}
	var ordinary := state==0 or (state>8 and state!=10)
	if formation_target_override.is_valid(): destination = formation_target_override.call(index,destination)
	var result := Formation.ordinary(position,destination,Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16),ball.height_fixed if ordinary else 0,contact>=0 and (0 if contact<11 else 1)==side if ordinary else false,initial,Vector2i(Motion.signed_word(int(context.dx_squared)),Motion.signed_word(int(context.distance_squared))))
	for key in ["requested_speed","desired_direction","quadrant"]: row[key] = int(result[key])
	moved_count = int(result.moved_count)

func _action(index: int, context: Dictionary) -> bool:
	var row: Dictionary = rows[index]
	if normal_formation_ready.is_valid() and normal_formation_ready.call(index): row.mode = "formation"
	if row.mode=="normal_request" and normal_action.is_valid(): return normal_action.call(index,context)
	var side := int(row.team)
	var state := int(team_states[side])
	var movement: OriginalLocomotion = row.movement
	if row.mode=="selected": return actor_action.call(index,context)
	if row.mode=="hold":
		if state==0: row.mode = "normal_request"
	elif row.mode=="keeper":
		if state==0: row.mode = "normal_request"
		else:
			var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
			var result := Kernel.target_motion(position,Vector2i(456,6 if int(team_sides[side])==0 else 1386),Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16),{"speed":movement.speed_fixed>>16,"maximum":movement.maximum_speed,"desired_direction":row.desired_direction,"requested_speed":row.requested_speed,"quadrant":row.quadrant})
			for key in ["desired_direction","requested_speed","quadrant"]: row[key] = int(result[key])
	elif row.mode=="support":
		var support: RefCounted = row.support
		var destination := Tactics.target(roles,int(row.role),Tactics.ball_sector(exit_position*65536),int(team_sides[side]),_owner_role(side),int(owners[1-side])>=0)
		support.tick_action(movement,ball,exit_position,destination,index in team_nearest[side],int(context.dx_squared),state)
		for key in ["desired_direction","requested_speed","quadrant"]: row[key] = support.get(key)
		if support.mode=="ordinary_entry": row.mode = "formation"
		elif support.mode=="normal_start": row.mode = "normal_request"
	if row.mode in ["formation","corner_attacking","corner_defending"]:
		var release_state := 7 if row.mode=="corner_attacking" else 8 if row.mode=="corner_defending" else 0
		if state==release_state: row.mode = "normal_request"
		else: _formation(index,context)
	return true

func _animate(index: int, context: Dictionary) -> void:
	var row: Dictionary = rows[index]
	var movement: OriginalLocomotion = row.movement
	if row.mode=="normal_request" and normal_animation.is_valid():
		normal_animation.call(index,context)
		return
	if row.mode in ["idle","normal_request"]: return # External dispatch boundary.
	if row.mode=="selected": actor_animation.call(index,context)
	elif int(row.role)==0:
		movement.tick(Vector2(Movement.VECTORS[int(row.desired_direction)])/1000.0,false,int(row.requested_speed))
	else: movement.tick_direction(int(row.desired_direction),int(row.requested_speed))
	row.position_fixed = movement.fixed_position

func _finish() -> void:
	var result := sweep.result()
	nearest = result.nearest
	for side in range(2): team_nearest[side] = result.teams[side].nearest.duplicate()

func step(match_ball: OriginalBallMotion, callbacks: Array, states: Vector2i, match_owners: Array, exit_xy: Vector2i, last_contact: int, selected: int, action_callback: Callable, animation_callback: Callable) -> bool:
	ball = match_ball
	team_states = states
	owners = match_owners
	exit_position = exit_xy
	contact = last_contact
	selected_index = selected
	actor_action = action_callback
	actor_animation = animation_callback
	callback_list = callbacks
	if state_override.is_valid(): team_states = state_override.call(team_states)
	moved_count = 0
	for index in range(22):
		var row: Dictionary = rows[index]
		var callback := int(callbacks[index])
		if callback==int(row.callback): continue
		row.callback = callback
		match callback:
			0: row.mode = "idle"
			0x23560:
				row.mode = "hold"
				row.requested_speed = 0
			0x1a31e: row.mode = "keeper"
			0x2355a: row.mode = "formation"
			0x1cbde: row.mode = "corner_attacking"
			0x1cc00: row.mode = "corner_defending"
			0x1c696,0x1c766:
				row.mode = "support"
				row.support = Support.new()
				row.support.attacking = callback==0x1c696
				for key in ["desired_direction","requested_speed","quadrant"]: row.support.set(key,row[key])
			_:
				assert(index==selected,"Unimplemented restart callback")
				row.mode = "selected"
	sweep.begin(rows,ball,nearest,_action,_animate)
	if not sweep.run(): return false
	_finish()
	return true

func resume() -> void:
	var complete := sweep.resume()
	assert(complete,"A second modal action is not expected in this exercise")
	_finish()

func ai_context(side: int, self_role: int) -> Dictionary:
	var context := {"self_index":self_role,"goal_y":1391 if int(team_sides[side])==0 else 0,"teammates":[],"opponents":[]}
	for other_side in [side,1-side]:
		var candidates: Array = context.teammates if other_side==side else context.opponents
		for role in range(11):
			var row: Dictionary = rows[other_side*11+role]
			var movement: OriginalLocomotion = row.movement
			candidates.append({"active":row.active,"action_state":row.action_state,"role":role,"distance_squared":row.distance_squared,"position_fixed":movement.fixed_position,"position":Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16),"speed_fixed":movement.speed_fixed,"direction":movement.direction})
	return context

func snapshot() -> Array:
	var result: Array = []
	for row in rows:
		var movement: OriginalLocomotion = row.movement
		result.append({"position":[movement.fixed_position.x,movement.fixed_position.y],"mode":row.mode,"callback":row.callback,"distance":row.distance_squared,"cooldown":row.cooldown,"receive_timer":row.receive_timer,"phase":movement.phase,"pose":movement.pose})
	return result
