extends RefCounted
## Foul-root/fouler adapter for the existing 22-slot sweep.
## Qualified third-actor special actions compose here; restart bodies remain external.
var roster: RefCounted
var sequence: RefCounted
var fouler: int
var victim: int
var victim_active := false
var bystander := -1
var header_overlay := false
var header: OriginalHeader
var aerial_overlay := false
var aerial: OriginalAerialAction
var aerial_touch: OriginalAftertouch
var overhead_overlay := false
var overhead: OriginalOverheadAction
var overhead_random: OriginalShooting
var overhead_touch: OriginalAftertouch
var interruption_entry := ""
var interruption: OriginalInterruption

func _init(match_roster: RefCounted, foul_sequence: RefCounted, fouler_index: int, victim_index: int, include_victim: bool = false, bystander_index: int = -1) -> void:
	roster = match_roster
	sequence = foul_sequence
	fouler = fouler_index
	victim = victim_index
	victim_active = include_victim
	bystander = bystander_index
	assert(fouler>=0 and fouler<22 and victim>=0 and victim<22)
	assert(roster.rows[fouler].movement==sequence.movement)
	roster.rows[fouler].mode = "selected"
	if victim_active: roster.rows[victim].mode = "selected"
	if bystander>=0: roster.rows[bystander].mode = "selected"
	roster.actor_action = _action
	roster.actor_animation = _animate
	if not sequence.formation_callback.is_valid(): sequence.formation_callback = _formation

func begin_header_overlay() -> void:
	assert(bystander>=0 and not header_overlay)
	header = OriginalHeader.new()
	header.begin(roster.rows[bystander].movement)
	roster.rows[bystander].action_state = 3
	header_overlay = true

func begin_aerial_overlay() -> void:
	assert(bystander>=0 and not aerial_overlay)
	aerial = OriginalAerialAction.new()
	aerial_touch = OriginalAftertouch.new()
	aerial.begin(roster.rows[bystander].movement)
	# The external entry call runs $1b5fa once before this update's roster sweep.
	aerial.tick_action(roster.rows[bystander].movement)
	roster.rows[bystander].action_state = 4
	aerial_overlay = true

func begin_overhead_overlay() -> void:
	assert(bystander>=0 and not overhead_overlay)
	overhead = OriginalOverheadAction.new()
	overhead_random = OriginalShooting.new()
	overhead_touch = OriginalAftertouch.new()
	overhead.begin(roster.rows[bystander].movement)
	# External $1b73e entry decays speed before the same update's roster sweep.
	overhead.tick_action(roster.ball,roster.rows[bystander].movement,overhead_random,overhead_touch,{"distance_squared":int(roster.rows[bystander].distance_squared),"controlled":false,"joy":-1,"skill":50,"clock":0})
	roster.rows[bystander].requested_speed = overhead.requested_speed
	roster.rows[bystander].action_state = overhead.action_state
	overhead_overlay = true

func begin_stun_entry() -> void:
	_begin_interruption("stun")

func begin_fall_entry() -> void:
	_begin_interruption("fall")

func _begin_interruption(kind: String) -> void:
	assert(bystander>=0 and interruption_entry=="")
	interruption = OriginalInterruption.new()
	interruption.begin(kind)
	roster.rows[bystander].action_state = interruption.action_state
	interruption_entry = kind

func _formation() -> void:
	var row: Dictionary = roster.rows[fouler]
	for key in ["desired_direction","requested_speed","quadrant"]: row[key] = sequence.actor.get(key)
	var dx := OriginalBallMotion.signed_word((roster.ball.position_fixed.x>>16)-(sequence.movement.fixed_position.x>>16))
	roster._formation(fouler,{"dx_squared":dx*dx,"distance_squared":row.distance_squared})
	for key in ["desired_direction","requested_speed","quadrant"]: sequence.actor.set(key,int(row[key]))

func _action(index: int, _context: Dictionary) -> bool:
	if (victim_active and index==victim) or index==bystander:
		if overhead_overlay and index==bystander and overhead.mode!="normal":
			var row: Dictionary = roster.rows[bystander]
			overhead.cooldown = int(row.cooldown)
			overhead.tick_action(roster.ball,row.movement,overhead_random,overhead_touch,{"distance_squared":row.distance_squared,"controlled":false,"joy":-1,"skill":50,"clock":0})
			row.cooldown = overhead.cooldown
			row.requested_speed = overhead.requested_speed
			row.action_state = overhead.action_state
			return true
		if interruption_entry!="" and index==bystander and interruption.mode!="normal":
			if sequence.event.team_reset:
				# $18a52 replaces the base action callback before this roster sweep.
				interruption.mode = "normal"
			else:
				interruption.tick_action(roster.rows[bystander].movement)
				roster.rows[bystander].action_state = interruption.action_state
				return true
		if aerial_overlay and index==bystander and aerial.active:
			var row: Dictionary = roster.rows[bystander]
			aerial.step(roster.ball,row.movement,aerial_touch,{"distance_squared":row.distance_squared,"skill":50,"clock":0,"controlled":false,"collision_enabled":0,"referee_busy":1},{"owner":false})
			if not aerial.active: row.action_state = 0
			return true
		if header_overlay and index==bystander and header.active:
			header.tick_action(roster.rows[bystander].movement)
			if not header.active: roster.rows[bystander].action_state = 0
			return true
		if sequence.event.team_reset: roster._formation(index,_context)
		return true
	assert(index==fouler,"Foul adapter received a different selected actor")
	sequence.step_actor()
	var row: Dictionary = roster.rows[fouler]
	for key in ["desired_direction","requested_speed","quadrant","action_state"]: row[key] = sequence.actor.get(key)
	if sequence.actor.mode=="inactive": row.active = false
	return true

func _animate(index: int, _context: Dictionary) -> void:
	if (victim_active and index==victim) or index==bystander:
		var row: Dictionary = roster.rows[index]
		if overhead_overlay and index==bystander and overhead.mode!="normal":
			overhead.animate(row.movement)
			row.anchor = overhead.anchor
			row.position_fixed = row.movement.fixed_position
			return
		if interruption_entry=="fall" and index==bystander:
			# The base action is reset, but the fall animation callback survives.
			interruption.animate(row.movement,int(row.desired_direction),int(row.requested_speed))
			row.anchor = interruption.anchor
			row.position_fixed = row.movement.fixed_position
			return
		if aerial_overlay and index==bystander and aerial.active:
			aerial.animate(row.movement)
			row.anchor = aerial.anchor
			row.position_fixed = row.movement.fixed_position
			return
		if header_overlay and index==bystander and header.active:
			header.animate(row.movement)
			row.anchor = header.anchor
			row.position_fixed = row.movement.fixed_position
			return
		row.movement.tick_direction(int(row.desired_direction),int(row.requested_speed))
		row.position_fixed = row.movement.fixed_position
		return
	assert(index==fouler)
	sequence.animate_actor(true)
	# Protest renderer $12aa2/$12aa4 subtracts8 on both axes.
	roster.rows[index].anchor = Vector2i(8,8) if sequence.actor.mode=="protest" else Vector2i(8,17)
	roster.rows[index].position_fixed = sequence.movement.fixed_position

func step() -> bool:
	sequence.step_match()
	roster.ball = sequence.event.ball
	roster.team_states = sequence.event.team_states
	for team in range(2): roster.owners[team] = victim if bool(sequence.event.owners[team]) and int(roster.rows[victim].team)==team else -1
	if sequence.at_boundary(): return false
	roster.moved_count = 0
	roster.sweep.begin(roster.rows,roster.ball,roster.nearest,roster._action,roster._animate)
	var complete: bool = roster.sweep.run()
	assert(complete,"Foul callback unexpectedly suspended the sweep")
	if not complete: return false
	roster._finish()
	return true
