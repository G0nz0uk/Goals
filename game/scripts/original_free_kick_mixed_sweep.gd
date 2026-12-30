class_name OriginalFreeKickMixedSweep
extends RefCounted
## Bounded $1364a sweep with taker, keeper, wall and supporting outfield callbacks.
const WallActor = preload("res://scripts/original_free_kick_wall_actor.gd")
const Defender = preload("res://scripts/original_free_kick_defender.gd")
const Attacker = preload("res://scripts/original_free_kick_attacker.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")
const Formation = preload("res://scripts/original_formation.gd")
const Keeper = preload("res://scripts/original_goalkeeper.gd")
const Movement = preload("res://scripts/original_locomotion.gd")
const DirectActor = preload("res://scripts/original_free_kick_direct_actor.gd")

var roster: RefCounted
var wall_targets: Dictionary
var formation_targets: Dictionary
var attackers: Dictionary
var unselected_targets: Dictionary
var keepers: Dictionary
var takers: Dictionary
var foul: Vector2i
var actors: Dictionary = {}
var ai_wait_enabled := false
var ai_waiters: Dictionary = {}
var ai_release_enabled := false
var normal_release: RefCounted
var normal_slots: Dictionary = {}
var ai_shooters: Dictionary = {}
var owned_unselected_targets: Dictionary = {}
var contact_index := -1

func _init(match_roster: RefCounted, walls: Dictionary, defenders: Dictionary, foul_position: Vector2i, attacking_slots: Dictionary = {}, unselected: Dictionary = {}, keeper_slots: Dictionary = {}, taker_slots: Dictionary = {}) -> void:
	roster = match_roster
	wall_targets = walls
	formation_targets = defenders
	attackers = attacking_slots
	unselected_targets = unselected
	keepers = keeper_slots
	takers = taker_slots
	foul = foul_position

func step(team_states: Vector2i) -> void:
	roster.team_states = team_states
	contact_index = -1
	for index in range(22):
		if not roster.rows[index].active: continue
		assert(int(wall_targets.has(index)) + int(formation_targets.has(index)) + int(attackers.has(index)) + int(unselected_targets.has(index)) + int(keepers.has(index)) + int(takers.has(index)) == 1, "Mixed sweep needs one known callback per active slot")
	roster.moved_count = 0
	roster.sweep.begin(roster.rows, roster.ball, roster.nearest, _action.bind(team_states), _animate)
	var ran: bool = roster.sweep.run()   # outside the assert: release builds leave asserts out
	assert(ran, "Defender callbacks must not suspend this sweep")
	roster._finish()

func _action(index: int, context: Dictionary, team_states: Vector2i) -> bool:
	var row: Dictionary = roster.rows[index]
	if normal_release != null and int(team_states[int(row.team)]) == 0 and not wall_targets.has(index) and not takers.has(index):
		if not normal_slots.has(index):
			normal_slots[index] = true
			row.callback = 0x19838 if keepers.has(index) else 0x1a388
			if keepers.has(index): row.movement.phase = 0
		if keepers.has(index):
			var xy := Vector2i(row.movement.fixed_position.x>>16,row.movement.fixed_position.y>>16)
			var home: Vector2i = Keeper.target(roster.ball.position_fixed,roster.ball.velocity_fixed,int(roster.team_sides[int(row.team)]),false)
			if (home-xy).length_squared() >= 4: roster.moved_count += 1
		return normal_release.action(index,context)
	if keepers.has(index):
		var movement: OriginalLocomotion = row.movement
		var position := Vector2i(movement.fixed_position.x >> 16, movement.fixed_position.y >> 16)
		var ball_pixels := Vector2i(roster.ball.position_fixed.x >> 16, roster.ball.position_fixed.y >> 16)
		var goal := Vector2i(456, 6 if int(row.team) == 0 else 1386)
		var state := Keeper.target_motion(position, goal, ball_pixels, {"speed":movement.speed_fixed >> 16,"maximum":movement.maximum_speed,"desired_direction":row.desired_direction,"requested_speed":row.requested_speed,"quadrant":row.quadrant})
		for key in ["requested_speed", "desired_direction", "quadrant"]: row[key] = int(state[key])
		if (goal - position).length_squared() >= 4: roster.moved_count += 1
		return true
	if unselected_targets.has(index):
		var movement: OriginalLocomotion = row.movement
		var position := Vector2i(movement.fixed_position.x >> 16, movement.fixed_position.y >> 16)
		var ball_pixels := Vector2i(roster.ball.position_fixed.x >> 16, roster.ball.position_fixed.y >> 16)
		var state := Formation.ordinary(position, (owned_unselected_targets[index] if owned_unselected_targets.has(index) and int(roster.owners[int(row.team)]) >= 0 else unselected_targets[index]), ball_pixels, roster.ball.height_fixed, false, {"speed":movement.speed_fixed >> 16,"maximum":movement.maximum_speed,"desired_direction":row.desired_direction,"requested_speed":row.requested_speed,"quadrant":row.quadrant,"moved_count":roster.moved_count,"tested_index":roster.tested_index,"player_index":int(row.role)}, Vector2i.ZERO)
		for key in ["requested_speed", "desired_direction", "quadrant"]: row[key] = int(state[key])
		roster.moved_count = int(state.moved_count)
		return true
	var actor: RefCounted = actors.get(index)
	if actor == null:
		actor = WallActor.new() if wall_targets.has(index) else Attacker.new() if attackers.has(index) else DirectActor.new() if takers.has(index) else Defender.new()
		actor.desired_direction = int(row.desired_direction)
		actor.requested_speed = int(row.requested_speed)
		actor.quadrant = int(row.quadrant)
		actors[index] = actor
	var ball_pixels := Vector2i(roster.ball.position_fixed.x >> 16, roster.ball.position_fixed.y >> 16)
	var team_state := int(team_states[int(row.team)])
	if wall_targets.has(index):
		assert(actor.mode not in ["done", "contact_pending"], "Wall callback left the bounded sweep")
		actor.step(row.movement, wall_targets[index], ball_pixels, team_state)
		if actor.mode == "release":
			var metrics: Dictionary = Pursuit.ball_metrics(roster.ball.velocity_fixed)
			if actor.tick_release(row.movement, roster.ball.position_fixed, roster.ball.velocity_fixed, roster.ball.height_fixed, int(metrics.direction), int(metrics.speed_word), int(context.distance_squared), int(row.cooldown)):
				contact_index = index
				if normal_release != null:
					for key in ["desired_direction","requested_speed","quadrant"]: row[key] = actor.get(key)
					normal_release.world.owners = roster.owners
					preload("res://scripts/original_acquisition.gd").apply(roster.rows,index,int(row.team),normal_release.world,false)
					row.normal_kind = "ai_action"
					for key in ["desired_direction","requested_speed","quadrant","flags_byte"]: row.ai_action.set(key,row[key])
					row.ai_action.acquire(normal_release._context(index))
					row.callback = 0x1ac5e
					normal_slots[index] = true
					return normal_release.action(index,context)
	elif takers.has(index):
		if ai_wait_enabled and actor.mode == "done":
			var waiter: RefCounted = ai_waiters.get(index)
			if waiter == null:
				waiter = preload("res://scripts/original_free_kick_direct_ai_wait.gd").new()
				for key in ["desired_direction","requested_speed","quadrant"]: waiter.set(key,row[key])
				ai_waiters[index] = waiter
			if ai_release_enabled and waiter.mode == "timer" and waiter.timer <= 1:
				var shooter: RefCounted = ai_shooters.get(index)
				if shooter == null:
					shooter = preload("res://scripts/original_free_kick_ai_shot.gd").new()
					for key in ["desired_direction","requested_speed","quadrant"]: shooter.set(key,row[key])
					ai_shooters[index] = shooter
				if shooter.mode in ["done","normal_pending"]:
					row.callback = shooter.recovery_callback(roster.contact == index)
					return true
				var context_ai: Dictionary = roster.ai_context(int(row.team),int(row.role))
				if shooter.step(roster.ball,row.movement,context_ai.teammates,context_ai.opponents,int(context_ai.goal_y),int(row.role)):
					roster.owners[int(row.team)] = int(row.team)*11+shooter.owner_index
					row.cooldown = shooter.passer_cooldown
					roster.contact = index
					var recipient_index: int = int(row.team)*11+shooter.selected_index
					roster.rows[recipient_index].receive_timer = shooter.recipient_timer
					roster.rows[recipient_index].cooldown = 0
				for key in ["desired_direction","requested_speed","quadrant"]: row[key] = shooter.get(key)
				return true
			var waited: bool = waiter.step(roster.ball,row.movement)   # outside the assert: release builds leave asserts out
			assert(not waited,"AI waiter reached shot boundary")
			for key in ["desired_direction","requested_speed","quadrant"]: row[key] = waiter.get(key)
			roster.moved_count += waiter.moved_count
			return true
		assert(actor.mode != "done", "Taker callback left the bounded sweep")
		actor.step(roster.ball, row.movement, int(roster.team_sides[int(row.team)]))
		if actor.owns_ball: roster.owners[int(row.team)] = index
	elif attackers.has(index):
		actor.step(row.movement, foul, ball_pixels, team_state)
	else:
		assert(actor.mode != "done", "Ordinary callback left the bounded sweep")
		var target_value: Variant = formation_targets[index]
		var tactical_target := Vector2i.ZERO
		if target_value is Dictionary:
			tactical_target = target_value.opponent_owned if int(roster.owners[1-int(row.team)]) >= 0 else target_value.base
		else: tactical_target = target_value
		actor.step(row.movement, tactical_target, foul, ball_pixels, team_state, int(row.role), roster.tested_index)
	for key in ["requested_speed", "desired_direction", "quadrant"]: row[key] = actor.get(key)
	roster.moved_count += actor.moved_count
	return true

func _animate(index: int, _context: Dictionary) -> void:
	var row: Dictionary = roster.rows[index]
	if normal_slots.has(index):
		normal_release.animate(index,_context)
		row.position_fixed = row.movement.fixed_position
		return
	if keepers.has(index): row.movement.tick(Vector2(Movement.VECTORS[int(row.desired_direction)]) / 1000.0, false, int(row.requested_speed))
	elif unselected_targets.has(index): row.movement.tick_direction(int(row.desired_direction), int(row.requested_speed))
	elif ai_shooters.has(index): ai_shooters[index].animate(row.movement)
	elif ai_waiters.has(index): ai_waiters[index].animate(row.movement)
	else: actors[index].animate(row.movement)
	row.position_fixed = row.movement.fixed_position





