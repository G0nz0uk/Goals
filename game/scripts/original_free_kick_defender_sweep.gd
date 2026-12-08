class_name OriginalFreeKickDefenderSweep
extends RefCounted
## Bounded $1364a sweep for ordinary defenders under direct free-kick state 10.
const Defender = preload("res://scripts/original_free_kick_defender.gd")

var roster: RefCounted
var formation_targets: Dictionary
var foul: Vector2i
var actors: Dictionary = {}

func _init(match_roster: RefCounted, targets: Dictionary, foul_position: Vector2i) -> void:
	roster = match_roster
	formation_targets = targets
	foul = foul_position

func step(team_state: int) -> void:
	for index in range(22):
		if roster.rows[index].active: assert(formation_targets.has(index), "Ordinary-defender sweep received another active callback")
	roster.moved_count = 0
	roster.sweep.begin(roster.rows, roster.ball, roster.nearest, _action.bind(team_state), _animate)
	var ran: bool = roster.sweep.run()   # outside the assert: release builds leave asserts out
	assert(ran, "Ordinary defender must not suspend the sweep")
	roster._finish()

func _action(index: int, _context: Dictionary, team_state: int) -> bool:
	var row: Dictionary = roster.rows[index]
	var actor: RefCounted = actors.get(index)
	if actor == null:
		actor = Defender.new()
		actor.desired_direction = int(row.desired_direction)
		actor.requested_speed = int(row.requested_speed)
		actor.quadrant = int(row.quadrant)
		actors[index] = actor
	assert(actor.mode != "done", "Defender callback left its bounded sweep")
	var ball_pixels := Vector2i(roster.ball.position_fixed.x >> 16, roster.ball.position_fixed.y >> 16)
	actor.step(row.movement, formation_targets[index], foul, ball_pixels, team_state, int(row.role), roster.tested_index)
	for key in ["requested_speed", "desired_direction", "quadrant"]: row[key] = actor.get(key)
	roster.moved_count += actor.moved_count
	return true

func _animate(index: int, _context: Dictionary) -> void:
	var row: Dictionary = roster.rows[index]
	actors[index].animate(row.movement)
	row.position_fixed = row.movement.fixed_position
