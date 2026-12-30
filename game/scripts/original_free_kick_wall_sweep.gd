class_name OriginalFreeKickWallSweep
extends RefCounted
## Bounded wall-actor adapter for the shared $1364a 22-slot scheduler.
## Other active restart callbacks require their own dispatch before live use.
const WallActor = preload("res://scripts/original_free_kick_wall_actor.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")

var roster: RefCounted
var targets: Dictionary
var actors: Dictionary = {}
var team_state := 9
var contact_index := -1

func _init(match_roster: RefCounted, wall_targets: Dictionary) -> void:
	roster = match_roster
	targets = wall_targets

func step(next_team_state: int) -> void:
	team_state = next_team_state
	contact_index = -1
	for index in range(22):
		if roster.rows[index].active: assert(targets.has(index),"Wall-only sweep received another active restart callback")
	roster.moved_count = 0
	roster.sweep.begin(roster.rows,roster.ball,roster.nearest,_action,_animate)
	var ran: bool = roster.sweep.run()   # outside the assert: release builds leave asserts out
	assert(ran,"Wall action must not suspend the sweep")
	roster._finish()

func _action(index: int, context: Dictionary) -> bool:
	var row: Dictionary = roster.rows[index]
	var actor: RefCounted = actors.get(index)
	if actor==null:
		actor = WallActor.new()
		actor.desired_direction = int(row.desired_direction)
		actor.requested_speed = int(row.requested_speed)
		actor.quadrant = int(row.quadrant)
		actors[index] = actor
	assert(actor.mode not in ["done","contact_pending"],"Wall callback left its bounded sweep")
	var ball_pixels := Vector2i(roster.ball.position_fixed.x>>16,roster.ball.position_fixed.y>>16)
	actor.step(row.movement,targets[index],ball_pixels,team_state)
	if actor.mode=="release":
		var metrics: Dictionary = Pursuit.ball_metrics(roster.ball.velocity_fixed)
		if actor.tick_release(row.movement,roster.ball.position_fixed,roster.ball.velocity_fixed,roster.ball.height_fixed,int(metrics.direction),int(metrics.speed_word),int(context.distance_squared),int(row.cooldown)):
			contact_index = index
	for key in ["requested_speed","desired_direction","quadrant"]: row[key] = actor.get(key)
	roster.moved_count += actor.moved_count
	return true

func _animate(index: int, _context: Dictionary) -> void:
	var row: Dictionary = roster.rows[index]
	actors[index].animate(row.movement)
	row.position_fixed = row.movement.fixed_position
