class_name OriginalFoulMatch
extends RefCounted
## Owns the live normal-play -> foul-root -> restart-root transition.
## Match values absent from RestartRoster must be supplied by its caller.
const Handoff = preload("res://scripts/original_foul_handoff.gd")
const Sequence = preload("res://scripts/original_foul_sequence.gd")
const FoulRoster = preload("res://scripts/original_foul_roster.gd")
const FreeKick = preload("res://scripts/original_free_kick_event.gd")
const Penalty = preload("res://scripts/original_penalty_event.gd")
const PenaltyActor = preload("res://scripts/original_penalty_actor.gd")
const DirectFreeKickActor = preload("res://scripts/original_free_kick_direct_actor.gd")
const DirectFreeKickShot = preload("res://scripts/original_free_kick_direct_shot.gd")
const DirectFreeKickControl = preload("res://scripts/original_free_kick_direct_control.gd")
const DirectFreeKickAIWait = preload("res://scripts/original_free_kick_direct_ai_wait.gd")
const FreeKickAIShot = preload("res://scripts/original_free_kick_ai_shot.gd")
const ModalAim = preload("res://scripts/original_modal_aim.gd")
const SetPieceAim = preload("res://scripts/original_set_piece_aim.gd")

var roster: RefCounted
var normal: RefCounted
var state: Dictionary
var request: Dictionary = {}
var event: OriginalFoulEvent
var sequence: RefCounted
var foul_roster: RefCounted
var restart_event: RefCounted
var penalty_actor: OriginalPenaltyActor
var penalty_callback := 0
var direct_free_kick_actor: RefCounted
var direct_free_kick_control: RefCounted
var direct_free_kick_ai_wait: RefCounted
var direct_free_kick_ai_shot: RefCounted
var direct_free_kick_aim: RefCounted
var direct_shot_taken := false
var phase := "normal"

func _init(match_roster: RefCounted, normal_play: RefCounted, live_state: Dictionary) -> void:
	roster = match_roster
	normal = normal_play
	state = live_state
	for key in ["clock_value","elapsed_counter","fouls","pressure","points","denominator","multipliers","yellow_cards","dismissals","victim_resilience","victim_maximum_speed","victim_team_field_66","aerial_skill","minor_injuries","serious_injuries","kicker_role","penalty_count","restored_wind","cached_audio_mode","current_audio_mode","stack_high_words"]:
		assert(state.has(key),"Live match state missing %s" % key)
	assert(state.stack_high_words is Array and state.stack_high_words.size()==22)
	assert(normal.roster==roster and normal.random!=null)
	normal.accepted_foul_callback = accept

func accept(foul_request: Dictionary) -> void:
	assert(phase=="normal" and event==null,"An accepted foul already owns the match root")
	request = foul_request.duplicate()
	# NormalRosterPlay mutates this array during the active actor callback.
	state.owners = normal.world.owners.duplicate()
	event = Handoff.make_event(roster,normal.random,request,state)
	event.step() # $17fe0 dispatches $1854e before referee notice returns.
	_commit_event()
	phase = "finish_normal_sweep"

func step_normal() -> bool:
	assert(phase=="normal" and roster.ball!=null)
	assert(roster.sweep.pending.is_empty(),"Resume the suspended normal sweep after its modal action finishes")
	roster.moved_count = 0
	roster.sweep.begin(roster.rows,roster.ball,roster.nearest,roster._action,roster._animate)
	return _finish_sweep(roster.sweep.run())

func resume_normal_sweep() -> bool:
	assert(phase=="normal" and not roster.sweep.pending.is_empty())
	return _finish_sweep(roster.sweep.resume())

func _finish_sweep(complete: bool) -> bool:
	if not complete: return false
	roster._finish()
	if phase=="finish_normal_sweep": finish_normal_sweep()
	return true

func _commit_event() -> void:
	state.clock_value = event.clock_value
	state.elapsed_counter = event.elapsed_counter
	state.fouls = int(event.discipline.fouls)
	state.pressure = int(event.discipline.pressure)
	state.points = int(event.discipline.points)
	state.yellow_cards = event.yellow_cards
	state.dismissals = event.dismissals
	state.victim_resilience = event.victim_resilience
	state.victim_maximum_speed = event.victim_maximum_speed
	state.minor_injuries = event.minor_injuries
	state.serious_injuries = event.serious_injuries
	roster.team_states = event.team_states
	for team in range(2):
		roster.owners[team] = int(request.victim) if event.owners[team] and int(roster.rows[int(request.victim)].team)==team else -1
	state.owners = roster.owners.duplicate()

func finish_normal_sweep() -> void:
	assert(phase=="finish_normal_sweep")
	assert(roster.sweep.cursor==22 and roster.sweep.pending.is_empty(),"Finish the current 22-slot sweep before switching actor callbacks")
	var fouler := int(request.fouler)
	var victim := int(request.victim)
	var row: Dictionary = roster.rows[fouler]
	sequence = Sequence.new(event,row.movement,int(row.desired_direction),int(row.quadrant))
	foul_roster = FoulRoster.new(roster,sequence,fouler,victim,bool(roster.rows[victim].active))
	normal.accepted_foul_callback = Callable()
	phase = "foul"

func step_foul() -> bool:
	assert(phase=="foul")
	var swept: bool = foul_roster.step()
	_commit_event()
	if event.mode=="injury_pending": phase = "injury_pending"
	elif event.mode=="restart": _prepare_restart()
	return swept

func _prepare_restart() -> void:
	var side := int(request.victim)/11
	var kicker_role := int(state.kicker_role)
	assert(kicker_role>0 and kicker_role<11 and roster.rows[side*11+kicker_role].active)
	if event.restart=="free_kick":
		var free := FreeKick.new()
		free.side = side
		free.kicker_role = kicker_role
		free.foul = event.foul_position
		free.goal_y = 1391 if int(roster.team_sides[side])==0 else 0
		free.ball = event.ball
		free.random = event.random
		free.team_states = event.team_states
		free.owners = event.owners.duplicate()
		free.saved_clock = event.saved_clock
		free.saved_elapsed = event.saved_elapsed
		free.elapsed_counter = event.elapsed_counter
		free.clock_value = event.clock_value
		free.restored_wind = state.restored_wind
		free.cached_audio_mode = int(state.cached_audio_mode)
		free.current_audio_mode = int(state.current_audio_mode)
		free.nearest_roles = Vector2i(int(roster.team_nearest[side][0])%11,int(roster.team_nearest[side][1])%11)
		for index in range(22): free.players.append({"role":index%11,"active":bool(roster.rows[index].active),"stack_high_word":int(state.stack_high_words[index])})
		restart_event = free
	elif event.restart=="penalty":
		assert(state.has("kicker_controlled"),"Live penalty taker control state is required")
		var penalty := Penalty.new()
		penalty.side = side
		penalty.pitch_side = int(roster.team_sides[side])
		penalty.kicker_role = kicker_role
		penalty.ball = event.ball
		penalty.team_states = event.team_states
		penalty.penalty_count = int(state.penalty_count)
		penalty.restored_wind = state.restored_wind
		penalty.cached_audio_mode = int(state.cached_audio_mode)
		penalty.current_audio_mode = int(state.current_audio_mode)
		for row in roster.rows: penalty.active.append(bool(row.active))
		restart_event = penalty
		penalty_actor = PenaltyActor.new()
		penalty_actor.side = penalty.pitch_side
		penalty_actor.controlled = bool(state.kicker_controlled)
	else: assert(false,"Foul ended without a supported restart")
	phase = event.restart

func step_restart(counter_input: int, moved_count: int, wall_direction: int = -1, wall_controller_present: bool = false) -> void:
	assert(phase in ["free_kick","direct_free_kick_ai_shot_pending","penalty"] and restart_event!=null)
	if phase in ["free_kick","direct_free_kick_ai_shot_pending"]:
		restart_event.elapsed_counter = int(state.elapsed_counter)
		restart_event.step(counter_input,moved_count,wall_direction,wall_controller_present)
		state.clock_value = restart_event.clock_value
		state.cached_audio_mode = restart_event.cached_audio_mode
		for team in range(2): roster.owners[team] = int(restart_event.side)*11+int(restart_event.kicker_role) if restart_event.owners[team] and team==int(restart_event.side) else -1
		state.owners = roster.owners.duplicate()
	else:
		restart_event.step(counter_input,moved_count)
		state.penalty_count = restart_event.penalty_count
		state.cached_audio_mode = restart_event.cached_audio_mode
	roster.team_states = restart_event.team_states
	state.control_counter = restart_event.control_counter
	state.restart_callbacks = restart_event.callbacks.duplicate()
	if restart_event.mode=="complete": phase = "restart_complete"

func step_direct_free_kick(moved_count: int, wall_direction: int, wall_controller_present: bool) -> bool:
	assert(phase=="free_kick")
	step_restart(int(state.get("control_counter",0)),moved_count,wall_direction,wall_controller_present)
	if phase!="free_kick": return false
	var index := int(restart_event.side)*11+int(restart_event.kicker_role)
	var callback := int(restart_event.callbacks[index])
	if direct_shot_taken: return true
	if callback in [0x1cffc,0x1ce4c,0x1cf7e] and not bool(normal.world.controller_present[int(restart_event.side)]):
		assert(direct_free_kick_actor!=null and direct_free_kick_actor.owns_ball)
		var ai_row: Dictionary = roster.rows[index]
		if direct_free_kick_ai_wait==null:
			direct_free_kick_ai_wait = DirectFreeKickAIWait.new()
			direct_free_kick_ai_wait.desired_direction = int(ai_row.desired_direction)
			direct_free_kick_ai_wait.requested_speed = int(ai_row.requested_speed)
			direct_free_kick_ai_wait.quadrant = int(ai_row.quadrant)
		var ai_shot_pending: bool = direct_free_kick_ai_wait.step(roster.ball,ai_row.movement)
		for key in ["desired_direction","requested_speed","quadrant"]: ai_row[key] = direct_free_kick_ai_wait.get(key)
		restart_event.callbacks[index] = 0x1ce4c if direct_free_kick_ai_wait.mode=="approach" else 0x1cf7e
		state.restart_callbacks[index] = restart_event.callbacks[index]
		if direct_free_kick_ai_wait.owns_ball:
			roster.owners[int(ai_row.team)] = index
			roster.owners[1-int(ai_row.team)] = -1
			state.owners = roster.owners.duplicate()
		if ai_shot_pending:
			phase = "direct_free_kick_ai_shot_pending"
			return false # The next action update enters $1cf86.
		direct_free_kick_ai_wait.animate(ai_row.movement)
		ai_row.position_fixed = ai_row.movement.fixed_position
		return true
	if callback in [0x1cffc,0x1d046]:
		assert(direct_free_kick_actor!=null and direct_free_kick_actor.owns_ball)
		var taker: Dictionary = roster.rows[index]
		var delta := Vector2i(taker.movement.fixed_position.x>>16,taker.movement.fixed_position.y>>16)-Vector2i(roster.ball.position_fixed.x>>16,roster.ball.position_fixed.y>>16)
		if direct_free_kick_control==null:
			direct_free_kick_control = DirectFreeKickControl.new()
			direct_free_kick_control.desired_direction = int(taker.desired_direction)
			direct_free_kick_control.requested_speed = int(taker.requested_speed)
			direct_free_kick_control.quadrant = int(taker.quadrant)
		var ready: bool = direct_free_kick_control.step(roster.ball,taker.movement,int(taker.cooldown),delta.length_squared())
		for key in ["desired_direction","requested_speed","quadrant"]: taker[key] = direct_free_kick_control.get(key)
		restart_event.callbacks[index] = 0x1d046
		state.restart_callbacks[index] = 0x1d046
		if not ready:
			direct_free_kick_control.animate(taker.movement)
			taker.position_fixed = taker.movement.fixed_position
			return true
		direct_free_kick_aim = ModalAim.new()
		direct_free_kick_aim.begin(DirectFreeKickShot.aim_parameters(int(roster.team_sides[int(restart_event.side)])))
		phase = "direct_free_kick_modal"
		return true
	if callback!=0x1cdd6: return false
	var row: Dictionary = roster.rows[index]
	if direct_free_kick_actor==null:
		direct_free_kick_actor = DirectFreeKickActor.new()
		direct_free_kick_actor.desired_direction = int(row.desired_direction)
		direct_free_kick_actor.requested_speed = int(row.requested_speed)
		direct_free_kick_actor.quadrant = int(row.quadrant)
	direct_free_kick_actor.step(roster.ball,row.movement,int(roster.team_sides[int(row.team)]))
	direct_free_kick_actor.animate(row.movement)
	row.desired_direction = direct_free_kick_actor.desired_direction
	row.requested_speed = direct_free_kick_actor.requested_speed
	row.quadrant = direct_free_kick_actor.quadrant
	row.position_fixed = row.movement.fixed_position
	if direct_free_kick_actor.owns_ball:
		roster.owners[int(row.team)] = index
		roster.owners[1-int(row.team)] = -1
		state.owners = roster.owners.duplicate()
	return true

func step_ai_direct_free_kick_shot(moved_count: int) -> bool:
	assert(phase=="direct_free_kick_ai_shot_pending" and direct_free_kick_ai_wait!=null)
	step_restart(int(state.get("control_counter",0)),moved_count)
	if phase!="direct_free_kick_ai_shot_pending": return false
	var side := int(restart_event.side)
	var index := side*11+int(restart_event.kicker_role)
	var row: Dictionary = roster.rows[index]
	if direct_free_kick_ai_shot==null:
		direct_free_kick_ai_shot = FreeKickAIShot.new()
		for key in ["desired_direction","requested_speed","quadrant"]: direct_free_kick_ai_shot.set(key, row[key])
	var context: Dictionary = roster.ai_context(side,int(row.role))
	var struck: bool = direct_free_kick_ai_shot.step(roster.ball,row.movement,context.teammates,context.opponents,int(context.goal_y),int(context.self_index))
	direct_free_kick_ai_shot.animate(row.movement)
	for key in ["desired_direction","requested_speed","quadrant"]: row[key] = direct_free_kick_ai_shot.get(key)
	row.position_fixed = row.movement.fixed_position
	restart_event.callbacks[index] = 0x1cfec if struck else 0x1cf7e if direct_free_kick_ai_shot.mode=="retry" else 0x1cfc8
	state.restart_callbacks[index] = restart_event.callbacks[index]
	if struck:
		var recipient_index := side*11+int(direct_free_kick_ai_shot.owner_index)
		roster.rows[recipient_index].receive_timer = direct_free_kick_ai_shot.recipient_timer
		roster.rows[recipient_index].cooldown = direct_free_kick_ai_shot.recipient_cooldown
		row.cooldown = direct_free_kick_ai_shot.passer_cooldown
		roster.owners[side] = recipient_index
		roster.owners[1-side] = -1
		state.owners = roster.owners.duplicate()
		normal.world.owners = roster.owners
		state.control_counter = direct_free_kick_ai_shot.counter
		direct_shot_taken = true
		phase = "free_kick"
	return struck

func poll_direct_free_kick_aim(direction: int, fire: bool, held_ticks: int) -> bool:
	assert(phase=="direct_free_kick_modal" and direct_free_kick_aim!=null)
	direct_free_kick_aim.step(direction,fire,held_ticks)
	if not direct_free_kick_aim.complete: return false
	var selection: Vector3i = direct_free_kick_aim.selection()
	var impulse: Dictionary = SetPieceAim.impulse(selection.x,selection.y,selection.z)
	var result: Dictionary = DirectFreeKickShot.finish(roster.ball,normal.touch,impulse.velocity,int(impulse.vertical_velocity))
	var index := int(restart_event.side)*11+int(restart_event.kicker_role)
	restart_event.callbacks[index] = 0x12d98
	state.restart_callbacks[index] = 0x12d98
	roster.rows[index].cooldown = int(result.cooldown)
	state.control_counter = int(result.control_counter)
	roster.owners = result.owners.duplicate()
	state.owners = roster.owners.duplicate()
	normal.world.owners = roster.owners
	direct_shot_taken = true
	phase = "free_kick"
	return true

func step_penalty(moved_count: int, fire: bool, button_charge: int, direction: int) -> void:
	assert(phase=="penalty" and penalty_actor!=null)
	# The match callback runs before the 22-slot actor sweep. The actor's
	# previous counter is the input to this update's match root.
	step_restart(penalty_actor.control_counter,moved_count)
	if phase!="penalty": return
	var index := int(restart_event.side)*11+int(restart_event.kicker_role)
	var callback := int(restart_event.callbacks[index])
	var row: Dictionary = roster.rows[index]
	var movement: OriginalLocomotion = row.movement
	if callback!=penalty_callback:
		if callback==0x1d7fa: penalty_actor.prepare(movement)
		elif callback==0x1d83c: penalty_actor.begin_take()
		else: assert(false,"Unexpected penalty taker callback")
		penalty_callback = callback
	if int(row.cooldown)>0: row.cooldown = OriginalBallMotion.signed_word(int(row.cooldown)-1)
	penalty_actor.cooldown = int(row.cooldown)
	var delta := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)-Vector2i(roster.ball.position_fixed.x>>16,roster.ball.position_fixed.y>>16)
	penalty_actor.tick_action(roster.ball,movement,normal.touch,event.random,fire,button_charge,direction,delta.length_squared())
	penalty_actor.animate(movement)
	row.cooldown = penalty_actor.cooldown
	row.desired_direction = penalty_actor.desired_direction
	row.requested_speed = penalty_actor.requested_speed
	row.quadrant = penalty_actor.quadrant
	row.position_fixed = movement.fixed_position
	state.control_counter = penalty_actor.control_counter
