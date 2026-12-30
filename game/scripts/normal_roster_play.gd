extends RefCounted
## Normal outfield callbacks attached to the existing resumable 22-slot sweep.
## Unconnected keeper/collision/aerial routes are visible per-player boundaries.
const Dispatch = preload("res://scripts/original_normal_dispatch.gd")
const Acquisition = preload("res://scripts/original_acquisition.gd")
const Free = preload("res://scripts/original_controlled_free.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")
const OffBall = preload("res://scripts/original_off_ball.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
var roster: RefCounted
var touch: OriginalAftertouch
var random: OriginalShooting
var sample: Dictionary
var world := {"owners":[-1,-1],"controlled":[-1,-1],"controller_present":[false,false],"controllers":[{},{}],"nearest":[-1,-1],"tested_index":0,"last_contact":-1,"last_team":0,"contact_ball":Vector2i.ZERO,"action_player":-1,"kick_clock":0,"speed_cap":0}
var clock := 0
var events: Array = []
var boundaries: Dictionary = {}
var actions := 0
var counts: Dictionary = {}
var keeper_event: RefCounted
var saving_keeper := -1
var referee_busy := 0
var referee_threshold := 85 # Captured Wet A5-$4b0; configurable match input.
var foul_requests: Array = []
var accepted_foul_callback: Callable # Match owner supplies complete live foul state.

func _emit(index: int, kind: String) -> void:
	events.append({"index":index,"kind":kind})
	counts[kind] = int(counts.get(kind,0))+1
	if events.size()>128: events.pop_front()

func snapshot() -> Dictionary:
	return {"actions":actions,"owners":world.owners.duplicate(),"controlled":world.controlled.duplicate(),"boundaries":boundaries.duplicate(),"counts":counts.duplicate(),"events":events.duplicate(true),"keeper_event":keeper_event.mode if keeper_event!=null else ""}

func _init(match_roster: RefCounted, aftertouch: OriginalAftertouch, shooting: OriginalShooting) -> void:
	roster = match_roster
	touch = aftertouch
	random = shooting
	sample = OriginalAssets.json("res://assets/original/tactics/sample-team.json")
	for row in roster.rows:
		row.controlled = false
		row.flags_byte = 0
		row.maximum = row.movement.maximum_speed
		row.normal_kind = "dispatch"
		row.owner_action = preload("res://scripts/original_controlled_owner.gd").new()
		row.ai_action = preload("res://scripts/original_outfield_actor.gd").new()
		row.ai_action.movement = row.movement
		row.interruption = preload("res://scripts/original_interruption.gd").new()
		row.interruption_update = false
		row.normal_wait = 0
		row.aerial_action = preload("res://scripts/original_aerial_action.gd").new()
		row.aerial_victim = -1
		row.aerial_action.referee_callback = _notice_aerial_foul.bind(int(row.team)*11+int(row.role))
		row.overhead_action = preload("res://scripts/original_overhead_action.gd").new()
		row.catch_formation_pending = false
		if int(row.role)==0:
			row.keeper_action = preload("res://scripts/original_keeper_actor.gd").new(int(roster.team_sides[int(row.team)]))
			row.keeper_action.movement = row.movement
			row.keeper_action.mode = "normal_entry"
			row.keeper_action.catch_callback = _caught.bind(int(row.team)*11)
		_cache(row)
	roster.normal_action = action
	roster.normal_animation = animate
	roster.state_override = _keeper_states
	roster.normal_formation_ready = catch_formation_ready

func _caught(index: int) -> void:
	saving_keeper = index
	keeper_event = preload("res://scripts/original_keeper_event.gd").new()
	keeper_event.team = int(roster.rows[index].team)
	for row in roster.rows: keeper_event.active.append(bool(row.active))
	keeper_event.step(0,index)
	roster.rows[index].keeper_action.control_counter = 0
	world.owners[0] = -1
	world.owners[1] = -1
	keeper_event.owners = world.owners
	roster.team_states = keeper_event.team_states
	for other in range(22):
		if int(keeper_event.callbacks[other])==0: continue
		# Source pushes a formation callback even if its address matches an
		# earlier restart's callback; address equality cannot detect this push.
		roster.rows[other].callback = int(keeper_event.callbacks[other])
		roster.rows[other].mode = "formation"
		if not roster.callback_list.is_empty(): roster.callback_list[other] = int(keeper_event.callbacks[other])
		var row: Dictionary = roster.rows[other]
		if _special_active(row):
			# $1824c/$18280 replace the BASE stack cell at +$148. A special
			# callback below it must finish and pop before formation can run.
			row.catch_formation_pending = true
			row.mode = "normal_request"
		else:
			# $12d8a jumps to normal entry when team state clears; it does not
			# resume the previous owner's wait/recovery callback underneath.
			row.normal_kind = "dispatch"
	_emit(index,"keeper_catch_root")

func _special_active(row: Dictionary) -> bool:
	return row.ai_action.header.active or row.aerial_action.active or row.overhead_action.mode!="normal" or row.interruption.mode!="normal"

func catch_formation_ready(index: int) -> bool:
	var row: Dictionary = roster.rows[index]
	if not row.catch_formation_pending or _special_active(row): return false
	row.catch_formation_pending = false
	row.normal_kind = "dispatch"
	return true

func _keeper_states(previous: Vector2i) -> Vector2i:
	if keeper_event==null or keeper_event.mode=="normal_entry": return previous
	keeper_event.step(int(roster.rows[saving_keeper].keeper_action.control_counter),roster.contact)
	return keeper_event.team_states

func _keeper(index: int) -> void:
	var row: Dictionary = roster.rows[index]
	var keeper: OriginalKeeperActor = row.keeper_action
	var team := int(row.team)
	var before := keeper.mode
	var was_normal := before in ["normal","normal_entry"]
	keeper.desired_direction = int(row.desired_direction)
	keeper.requested_speed = int(row.requested_speed)
	keeper.quadrant = int(row.quadrant)
	# The source sweep already decremented this word. The combined keeper
	# adapter decrements internally, so compensate without changing its result.
	keeper.cooldown = int(row.cooldown)+1 if int(row.cooldown)>=0 else int(row.cooldown)
	var contact_team := int(roster.rows[roster.contact].team) if roster.contact>=0 else -1
	var side := int(roster.team_sides[team])
	var elapsed := Motion.signed_word(int(world.kick_clock)-clock) if int(world.action_player)>=0 else 25
	if before=="run_up_start":
		world.owners[team] = index
		world.owners[1-team] = -1
	var recipients: Dictionary = roster.ai_context(team,0)
	var requests := keeper.step(roster.ball,{"elapsed":elapsed,"aftertouch_remaining":touch.remaining,"last_touch_side":int(roster.team_sides[contact_team]) if contact_team>=0 else -1,"opponent_owner":int(world.owners[1-team])>=0,"owns_ball":int(world.owners[team])==index,"receive_timer":int(row.receive_timer),"controlled_keeper":bool(world.controller_present[team]),"controller":world.controllers[team],"touch":touch,"teammates":recipients.teammates,"opponents":recipients.opponents,"flag_4a0":keeper_event!=null and keeper_event.foul_busy!=0},random)
	if was_normal:
		row.receive_timer = keeper.decision_receive_timer
		if int(world.owners[team])==index and not keeper.decision_owner: world.owners[team] = -1
	for request in requests:
		_emit(index,"keeper_"+str(request))
		if request in ["contact","clearance"]:
			world.last_contact = index
			world.last_team = team
			world.contact_ball = Vector2i(roster.ball.position_fixed.x>>16,roster.ball.position_fixed.y>>16)
		if request=="clearance":
			world.owners[0] = -1
			world.owners[1] = -1
			world.action_player = index
			world.kick_clock = clock
		if request=="control_request":
			var previous := int(world.controlled[team])
			if previous>=0: roster.rows[previous].controlled = false
			world.controlled[team] = index
			row.controlled = true
	for request in keeper.receiver_requests:
		var recipient := team*11+int(request.index)
		world.owners[team] = recipient # $19e80 commits even before $13ef2.
		world.owners[1-team] = -1
		roster.rows[recipient].receive_timer = int(request.receive_timer)
		roster.rows[recipient].cooldown = int(request.cooldown)
	row.cooldown = keeper.cooldown
	row.desired_direction = keeper.desired_direction
	row.requested_speed = keeper.requested_speed
	row.quadrant = keeper.quadrant
	row.movement.pose = keeper.pose
	row.anchor = keeper.anchor
	row.action_state = keeper.action_state()
	roster.contact = int(world.last_contact)
	_cache(row)

func bind_controller(team: int, index: int, controller: Dictionary, enabled: bool = true) -> void:
	world.controller_present[team] = enabled
	world.controllers[team] = controller
	if enabled and int(world.controlled[team])<0 and index>=0:
		world.controlled[team] = index
		roster.rows[index].controlled = true

func _cache(row: Dictionary) -> void:
	row.position_fixed = row.movement.fixed_position
	row.position = Vector2i(row.position_fixed.x>>16,row.position_fixed.y>>16)
	row.speed_fixed = row.movement.speed_fixed
	row.speed = row.speed_fixed>>16
	row.direction = row.movement.direction

func _context(index: int) -> Dictionary:
	var row: Dictionary = roster.rows[index]
	var team := int(row.team)
	var side := int(roster.team_sides[team])
	var context: Dictionary = roster.ai_context(team,int(row.role))
	# Cached actor distances retain the source sweep's per-slot update order.
	for group in [context.teammates,context.opponents]:
		for candidate in group: candidate.speed = int(candidate.speed_fixed)>>16
	context.merge({"team":team,"side":side,"self_index":int(row.role),"self_role":int(row.role),"clock":clock,"difficulty":25,"goal_y":1391 if side==0 else 0,"preference_goal_y":1415 if side==0 else -24,"keeper_x":int(roster.rows[(1-team)*11].movement.fixed_position.x)>>16,"skill":int(sample.shooting_skills[int(row.role)]),"target_fractions":Vector2i.ZERO,"null_position":Vector2i.ZERO,"distance_squared":int(row.distance_squared),"controlled":bool(row.controlled),"joy":int(world.controllers[team].get("direction",-1)),"fire":int(world.controllers[team].get("fire_word",0))},true)
	return context

func _boundary(index: int, route: String) -> void:
	boundaries[index] = route
	roster.rows[index].normal_kind = "boundary"

func _nearest(team: int, scheduler_context: Dictionary) -> int:
	# $137a2-$137b4 commits each team's ranking before the next team runs.
	if scheduler_context.teams.size()>team: return int(scheduler_context.teams[team].nearest[0])
	return int(roster.team_nearest[team][0])

func _controlled_owner(index: int, context: Dictionary) -> void:
	var row: Dictionary = roster.rows[index]
	var owner: RefCounted = row.owner_action
	owner.cooldown = int(row.cooldown)
	owner.receive_timer = int(row.receive_timer)
	context.self_index = index
	owner.step(roster.ball,row.movement,touch,random,world.controllers[int(row.team)],context,world)
	for request in owner.receiver_requests:
		var receiver: Dictionary = roster.rows[int(request.index)]
		receiver.receive_timer = int(request.receive_timer)
		receiver.cooldown = int(request.cooldown)
	for event in owner.events: _emit(index,str(event))
	for key in ["cooldown","receive_timer","flags_byte","desired_direction","requested_speed"]: row[key] = owner.get(key)
	if owner.mode=="normal_start": row.normal_kind = "dispatch"

func _ai(index: int, context: Dictionary) -> void:
	var row: Dictionary = roster.rows[index]
	var actor: OriginalOutfieldActor = row.ai_action
	var team := int(row.team)
	actor.owner = int(world.owners[team])%11 if int(world.owners[team])>=0 else -1
	actor.cooldown = int(row.cooldown)
	actor.receive_countdown = int(row.receive_timer)
	actor.speed_cap = int(world.speed_cap)
	# These fields report source writes to shared globals, not persistent actor RAM.
	actor.last_contact = -1
	actor.action_player = -1
	actor.tick_action(roster.ball,random,touch,context)
	world.speed_cap = actor.speed_cap
	world.owners[team] = team*11+actor.owner if actor.owner>=0 else -1
	if actor.last_contact>=0:
		world.last_contact = team*11+actor.last_contact
		world.last_team = team
		world.contact_ball = actor.contact_ball
	if actor.action_player>=0:
		world.action_player = team*11+actor.action_player
		world.kick_clock = actor.kick_update
	for event in actor.events:
		_emit(index,str(event))
		if event=="header": world.owners[1-team] = -1
		if event=="pass":
			# A keeper recipient retains the passer's owner pointer at $13fa0.
			# Receiver metadata still targets the selected player, not that owner.
			var recipient := team*11+int(actor.pending.player)
			roster.rows[recipient].receive_timer = actor.receiver_timer
			roster.rows[recipient].cooldown = actor.receiver_cooldown
	for key in ["cooldown","flags_byte","desired_direction","requested_speed","quadrant"]: row[key] = actor.get(key)
	row.receive_timer = actor.receive_countdown
	row.action_state = actor.action_state()
	if actor.mode=="normal" and not actor.header.active: row.normal_kind = "dispatch"

func _header(index: int, context: Dictionary) -> void:
	var row: Dictionary = roster.rows[index]
	row.normal_kind = "ai_action"
	row.ai_action.mode = "normal"
	row.ai_action.desired_direction = int(row.desired_direction)
	row.ai_action.requested_speed = int(row.requested_speed)
	row.ai_action.begin_header()
	_ai(index,context)

func _notice_aerial_foul(index: int) -> void:
	var busy := referee_busy
	if keeper_event!=null and keeper_event.foul_busy!=0: busy = keeper_event.foul_busy
	var decision := OriginalReferee.notice_foul(busy,referee_threshold,random)
	referee_busy = int(decision.busy)
	if decision.accepted:
		var row: Dictionary = roster.rows[index]
		var request := {"fouler":index,"victim":int(row.aerial_victim),"direction":row.aerial_action.foul_direction,"position":row.aerial_action.foul_position,"callback":int(decision.callback)}
		foul_requests.append(request)
		_boundary(index,"accepted_foul")
		# $180f2 calls $17fe0, executing $1854e before notice returns.
		if accepted_foul_callback.is_valid(): accepted_foul_callback.call(request)
		_emit(index,"foul_accepted")
	else:
		_emit(index,"foul_rejected")

func _aerial(index: int, context: Dictionary, starting: bool = false) -> void:
	var row: Dictionary = roster.rows[index]
	var aerial: OriginalAerialAction = row.aerial_action
	var team := int(row.team)
	var enemy_index := int(world.owners[1-team])
	var enemy: Dictionary = {"owner":false} if enemy_index<0 else _record(enemy_index)
	var old_enemy_state := int(enemy.get("action_state",-1))
	enemy.owner = enemy_index>=0
	if starting:
		row.normal_kind = "aerial_action"
		aerial.begin(row.movement)
		row.aerial_victim = enemy_index
		aerial.own_owner = int(world.owners[team])==index
	context.collision_enabled = 1 # Explicit research match input.
	context.referee_busy = referee_busy
	if keeper_event!=null and keeper_event.foul_busy!=0: context.referee_busy = keeper_event.foul_busy
	aerial.cooldown = int(row.cooldown)
	aerial.step(roster.ball,row.movement,touch,context,enemy)
	row.cooldown = aerial.cooldown
	row.action_state = aerial.action_state
	if enemy_index>=0:
		if not enemy.owner: world.owners[1-team] = -1
		roster.rows[enemy_index].cooldown = int(enemy.cooldown)
		if old_enemy_state==0 and int(enemy.action_state)==1:
			roster.rows[enemy_index].interruption.begin("fall")
			roster.rows[enemy_index].action_state = 1
	if not aerial.own_owner and int(world.owners[team])==index: world.owners[team] = -1
	if "contact" in aerial.events:
		world.last_contact = index
		world.last_team = team
		world.contact_ball = Vector2i(roster.ball.position_fixed.x>>16,roster.ball.position_fixed.y>>16)
	if "strike" in aerial.events:
		world.owners[team] = -1
		world.action_player = index
		world.kick_clock = aerial.kick_clock
	for event in aerial.events: _emit(index,"aerial_"+str(event))
	if not aerial.active and not boundaries.has(index): row.normal_kind = "dispatch"

func _overhead(index: int, context: Dictionary, starting: bool = false) -> void:
	var row: Dictionary = roster.rows[index]
	var overhead: OriginalOverheadAction = row.overhead_action
	if starting:
		row.normal_kind = "overhead_action"
		overhead.begin(row.movement)
	overhead.cooldown = int(row.cooldown)
	overhead.last_contact = false
	overhead.action_contact = false
	overhead.clear_owners = false
	overhead.tick_action(roster.ball,row.movement,random,touch,context)
	row.cooldown = overhead.cooldown
	row.requested_speed = overhead.requested_speed
	row.action_state = overhead.action_state
	if overhead.last_contact:
		world.last_contact = index
		world.last_team = int(row.team)
		world.contact_ball = Vector2i(roster.ball.position_fixed.x>>16,roster.ball.position_fixed.y>>16)
	if overhead.clear_owners:
		world.owners[0] = -1
		world.owners[1] = -1
	if overhead.action_contact:
		world.action_player = index
		world.kick_clock = overhead.kick_clock
		_emit(index,"overhead_strike")
	if overhead.mode=="normal": row.normal_kind = "dispatch"

func action(index: int, scheduler_context: Dictionary) -> bool:
	var row: Dictionary = roster.rows[index]
	_cache(row)
	world.owners = roster.owners
	world.last_contact = roster.contact
	world.nearest = [_nearest(0,scheduler_context),_nearest(1,scheduler_context)]
	world.tested_index = roster.tested_index
	if row.normal_kind=="boundary": return true
	if int(row.role)==0:
		_keeper(index)
		return true
	actions += 1
	row.interruption_update = row.interruption.mode!="normal"
	if row.interruption_update:
		row.interruption.tick_action(row.movement)
		if row.interruption.animation=="getup": row.requested_speed = 0
		row.action_state = row.interruption.action_state
		return true
	if int(row.normal_wait)>0:
		row.normal_wait = Motion.signed_word(int(row.normal_wait)-1)
		return true
	var context := _context(index)
	var team := int(row.team)
	var actor: OriginalOutfieldActor = row.ai_action
	if row.normal_kind=="controlled_owner": _controlled_owner(index,context)
	elif row.normal_kind=="aerial_action": _aerial(index,context)
	elif row.normal_kind=="overhead_action": _overhead(index,context)
	elif row.normal_kind=="ai_action": _ai(index,context)
	else:
		var metrics := Pursuit.ball_metrics(roster.ball.velocity_fixed)
		var ball_xy := Vector2i(roster.ball.position_fixed.x>>16,roster.ball.position_fixed.y>>16)
		var route := Dispatch.step(roster.rows,index,team,ball_xy,roster.ball.height_fixed>>16,int(metrics.direction),int(metrics.speed_word),world)
		if route=="contested_control":
			var enemy_index := int(world.owners[1-team])
			var state := _record(index)
			state.height = roster.ball.height_fixed>>16
			state.fire_latch = int(world.controllers[team].remembered_direction)
			var enemy := _record(enemy_index)
			enemy.owner = true
			enemy.interruption = "none"
			var result := preload("res://scripts/original_contested_control.gd").resolve(state,enemy,ball_xy,random)
			_apply_collision(index,enemy_index,result)
			world.controllers[team].remembered_direction = int(result.actor.fire_latch)
			route = str(result.route)
		if route=="primary_pursuit":
			var enemy_index := int(world.owners[1-team])
			var enemy: Dictionary = {} if enemy_index<0 else _record(enemy_index)
			var state: Dictionary = _record(index)
			var enemy_nearest := _nearest(1-team,scheduler_context)
			state.merge({"ball":ball_xy,"height":roster.ball.height_fixed>>16,"speed_word":int(metrics.speed_word),"side":int(roster.team_sides[team]),"stat184":int(sample.aerial_skills[int(row.role)]),"stat188":int(sample.contact_skills[int(row.role)]),"difficulty":25,"opponent":enemy,"opponent_nearest_distance":int(roster.rows[enemy_nearest].distance_squared) if enemy_nearest>=0 else 4000000},true)
			var choice := OffBall.choose(state,random)
			route = str(choice.route)
			if route=="collision":
				enemy.owner = true
				enemy.interruption = "none"
				var result := preload("res://scripts/original_collision.gd").resolve(int(choice.outcome),state,enemy,random)
				_apply_collision(index,enemy_index,result)
				route = str(result.route)
		if route in ["acquire","receive_acquire","steal"]:
			Acquisition.apply(roster.rows,index,team,world,route=="receive_acquire")
			_emit(index,"acquire")
			if row.controlled:
				row.normal_kind = "controlled_owner"
				for key in ["desired_direction","requested_speed","flags_byte"]: row.owner_action.set(key,row[key])
				row.owner_action.mode = "owner_entry"
				_controlled_owner(index,context)
			else:
				row.normal_kind = "ai_action"
				actor.desired_direction = int(row.desired_direction)
				actor.requested_speed = int(row.requested_speed)
				actor.flags_byte = int(row.flags_byte)
				actor.quadrant = int(row.quadrant)
				actor.acquire(context)
				_ai(index,context)
		elif route=="formation": roster._formation(index,scheduler_context)
		elif route in ["pursuit","secondary_pursuit"]:
			var turn: int = (int(row.desired_direction)-row.movement.direction)&7
			if turn>4: turn = 8-turn
			row.requested_speed = row.movement.maximum_speed>>turn
			if route=="secondary_pursuit" or Motion.signed_word((random.next_word()&255)*25)<=5000:
				var state := {"speed":row.movement.speed_fixed>>16,"direction":row.movement.direction,"maximum":row.movement.maximum_speed,"desired_direction":row.desired_direction,"requested_speed":row.requested_speed,"quadrant":row.quadrant,"timer":actor.pursuit_timer}
				state = Pursuit.update(row.position,roster.ball.position_fixed,roster.ball.velocity_fixed,roster.ball.height_fixed,int(row.distance_squared),int(metrics.direction),int(metrics.speed_word),state,{} if int(world.owners[1-team])<0 else _record(int(world.owners[1-team])))
				for key in ["desired_direction","requested_speed","quadrant"]: row[key] = int(state[key])
				actor.pursuit_timer = int(state.timer)
		elif route in ["controller","controller_callback","controlled_free"]:
			if route=="controlled_free":
				var choice := Free.choose({"height":roster.ball.height_fixed>>16,"distance_squared":row.distance_squared,"direction":row.direction,"desired_direction":row.desired_direction},world.controllers[team])
				world.controllers[team].merge(choice.controller,true)
				row.movement.direction = int(choice.actor.direction)
				row.desired_direction = int(choice.actor.desired_direction)
				if choice.route!="controller": route = str(choice.route)
			if route in ["controller","controller_callback","controlled_free"]:
				var enemy_position: Variant = null if int(world.owners[1-team])<0 else _record(int(world.owners[1-team])).position
				var request := Free.movement_request({"position":row.position,"direction":row.direction,"speed_fixed":row.movement.speed_fixed,"desired_direction":row.desired_direction,"requested_speed":row.requested_speed},int(world.controllers[team].direction),row.movement.maximum_speed,enemy_position)
				row.movement.speed_fixed = int(request.speed_fixed)
				row.desired_direction = int(request.desired_direction)
				row.requested_speed = int(request.requested_speed)
			elif route=="header": _header(index,context)
			elif route=="aerial_kick": _aerial(index,context,true)
			elif route=="overhead": _overhead(index,context,true)
			else: _boundary(index,route)
		elif route=="header":
			_header(index,context)
		elif route=="aerial_kick": _aerial(index,context,true)
		elif route=="overhead": _overhead(index,context,true)
		elif route=="collision_wait": row.normal_wait = 9
		elif not route in ["expired","normal_start","normal"]: _boundary(index,route)
	roster.contact = int(world.last_contact)
	return true

func _apply_collision(index: int, enemy_index: int, result: Dictionary) -> void:
	for pair in [[index,result.actor],[enemy_index,result.opponent]]:
		var row: Dictionary = roster.rows[int(pair[0])]
		var state: Dictionary = pair[1]
		row.movement.speed_fixed = int(state.speed_fixed)
		row.requested_speed = int(state.requested_speed)
	if not bool(result.opponent.owner): world.owners[int(roster.rows[enemy_index].team)] = -1
	if str(result.opponent.interruption) in ["stun","fall"]:
		var enemy: Dictionary = roster.rows[enemy_index]
		enemy.interruption.begin(str(result.opponent.interruption))
		enemy.action_state = int(result.opponent.action_state)
	_emit(index,"collision")

func _record(index: int) -> Dictionary:
	var row: Dictionary = roster.rows[index]
	_cache(row)
	var record := row.duplicate()
	record.stat188 = int(sample.contact_skills[int(row.role)])
	return record

func animate(index: int, _context: Dictionary) -> void:
	var row: Dictionary = roster.rows[index]
	if int(row.role)==0: return # Keeper adapter already animates once in slot.
	if row.normal_kind=="boundary": return
	if row.interruption_update:
		row.interruption.animate(row.movement,int(row.desired_direction),int(row.requested_speed))
		row.anchor = row.interruption.anchor
	elif row.normal_kind=="aerial_action":
		row.aerial_action.animate(row.movement)
		row.anchor = row.aerial_action.anchor
	elif row.normal_kind=="overhead_action":
		row.overhead_action.animate(row.movement)
		row.anchor = row.overhead_action.anchor
	elif row.normal_kind=="ai_action":
		row.ai_action.animate()
		row.anchor = row.ai_action.header.anchor if row.ai_action.header.active else Vector2i(8,17)
	else:
		row.movement.tick_direction(int(row.desired_direction),int(row.requested_speed))
		row.anchor = Vector2i(8,17)
	_cache(row)
