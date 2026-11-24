extends RefCounted
## Isolated possession exercise. Only the designated recipient chases;
## formations, opponents and unclaimed-ball actions remain external boundaries.
const Clock = preload("res://scripts/original_controller_clock.gd")
var actor = preload("res://scripts/original_controlled_owner.gd").new()
var movement = preload("res://scripts/original_locomotion.gd").new()
var ball = preload("res://scripts/original_ball_motion.gd").new()
var touch = preload("res://scripts/original_aftertouch.gd").new()
var random = preload("res://scripts/original_shooting.gd").new()
var controller: Dictionary = {}
var world := {"owners":[2,-1],"last_contact":2,"last_team":0,"contact_ball":Vector2i(456,696),"action_player":2,"kick_clock":0,"speed_cap":0}
var teammates: Array = []
var frame := 0
var actions: Array = []
var right := false
var throwing_team := 0
var selected := 2
var recipient := -1
var receiver: RefCounted
var receiver_movement: OriginalLocomotion
var handovers := 0
var players: Array = []
var pending := ""
var special: RefCounted
var special_kind := ""
var anchor := Vector2i(8,17)

func _init() -> void:
	movement.fixed_position = Vector2i(456,696)*65536
	movement.direction = 4
	actor.desired_direction = 4
	ball.position_fixed = Vector2i(456,701)*65536
	for key in Clock.KEYS: controller[key] = 0
	controller.direction = -1
	controller.previous_direction = -1
	controller.remembered_direction = -1
	controller.held_ticks = 20000
	for role in range(11):
		var position := Vector2i(456,696) if role==2 else Vector2i(456,6) if role==0 else Vector2i(456,696)+Vector2i(roundi(sin(role*TAU/10.0)*180),roundi(cos(role*TAU/10.0)*180))
		teammates.append({"active":role!=0,"role":role,"position":position,"position_fixed":position*65536,"speed":0,"direction":0,"action_state":0,"distance_squared":0})
		players.append({"controlled":role==2,"flags_byte":0,"maximum":235,"role":role,"cooldown":0,"receive_timer":0,"distance_squared":0})
	world.controlled = [2,-1]
	world.controller_present = [true,false]
	world.controllers = [controller,{}]

func poll(direction: int, fire: bool) -> void:
	controller = Clock.sample(controller,direction,fire)
	world.controllers[0] = controller

func step() -> void:
	if not pending.is_empty(): return
	touch.tick(ball,int(controller.direction))
	ball.tick()
	if actor.cooldown>0: actor.cooldown -= 1
	var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	var ball_xy := Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	teammates[selected].position_fixed = movement.fixed_position
	teammates[selected].position = position
	teammates[selected].speed = movement.speed_fixed>>16
	teammates[selected].direction = movement.direction
	for row in teammates: row.distance_squared = (row.position-ball_xy).length_squared()
	var context := {"team":0,"self_index":selected,"self_role":selected,"goal_y":1391,"keeper_x":456,"target_fractions":Vector2i.ZERO,"skill":32,"distance_squared":(position-ball_xy).length_squared(),"clock":32767-frame,"teammates":teammates}
	if special!=null:
		_special_step(context)
	elif actor.mode!="normal_start":
		actor.step(ball,movement,touch,random,controller,context,world)
		for action in actor.events: actions.append(action)
		for request in actor.receiver_requests: _begin_recipient(int(request.index),int(request.receive_timer),int(request.cooldown))
		actor.animate(movement)
		teammates[selected].position_fixed = movement.fixed_position
		teammates[selected].position = Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
		teammates[selected].speed = movement.speed_fixed>>16
		teammates[selected].direction = movement.direction
	else: _normal_control(context)
	_step_recipient()
	frame += 1

func _normal_control(context: Dictionary) -> void:
	var row: Dictionary = players[selected]
	row.cooldown = actor.cooldown
	row.receive_timer = actor.receive_timer
	row.flags_byte = actor.flags_byte
	row.distance_squared = int(context.distance_squared)
	var metrics := preload("res://scripts/original_pursuit.gd").ball_metrics(ball.velocity_fixed)
	var ball_xy := Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	var route := preload("res://scripts/original_normal_dispatch.gd").step(players,selected,0,ball_xy,ball.height_fixed>>16,int(metrics.direction),int(metrics.speed_word),world)
	actor.receive_timer = int(row.receive_timer)
	if route in ["acquire","receive_acquire"]:
		preload("res://scripts/original_acquisition.gd").apply(players,selected,0,world,route=="receive_acquire")
		actor.flags_byte = int(row.flags_byte)
		actor.mode = "owner_entry"
		actor.step(ball,movement,touch,random,controller,context,world)
		for action in actor.events: actions.append(action)
		for request in actor.receiver_requests: _begin_recipient(int(request.index),int(request.receive_timer),int(request.cooldown))
	elif route in ["controlled_free","controller"]:
		var free = preload("res://scripts/original_controlled_free.gd")
		if route=="controlled_free":
			var choice: Dictionary = free.choose({"height":ball.height_fixed>>16,"distance_squared":row.distance_squared,"direction":movement.direction,"desired_direction":actor.desired_direction},controller)
			controller = choice.controller
			world.controllers[0] = controller
			if choice.route!="controller":
				if choice.route=="header":
					special = preload("res://scripts/original_outfield_actor.gd").new()
					special.movement = movement
					special.desired_direction = actor.desired_direction
					special.requested_speed = actor.requested_speed
					special.begin_header()
					special_kind = "header"
					_special_step(context)
				elif choice.route=="aerial_kick":
					special = preload("res://scripts/original_aerial_action.gd").new()
					special.begin(movement)
					special_kind = "aerial_kick"
					_special_step(context)
				else: pending = str(choice.route)
				return
		var request: Dictionary = free.movement_request({"position":Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16),"direction":movement.direction,"speed_fixed":movement.speed_fixed,"desired_direction":actor.desired_direction,"requested_speed":actor.requested_speed},int(controller.direction),movement.maximum_speed)
		movement.speed_fixed = int(request.speed_fixed)
		actor.desired_direction = int(request.desired_direction)
		actor.requested_speed = int(request.requested_speed)
	actor.animate(movement)
	teammates[selected].position_fixed = movement.fixed_position
	teammates[selected].position = Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	teammates[selected].speed = movement.speed_fixed>>16
	teammates[selected].direction = movement.direction

func _special_step(context: Dictionary) -> void:
	special.cooldown = actor.cooldown
	if special_kind=="header":
		special.tick_action(ball,random,touch,{"goal_y":1391,"controlled":true,"joy":int(controller.direction),"fire":int(controller.fire_word),"self_index":selected,"side":0,"clock":32767-frame})
		if "header" in special.events:
			world.owners = [-1,-1]
			world.last_contact = selected
			world.last_team = 0
			world.contact_ball = special.contact_ball
			world.action_player = selected
			world.kick_clock = int(special.kick_update)
			actions.append("header")
		special.animate()
		anchor = special.header.anchor if special.header.active else Vector2i(8,17)
		actor.cooldown = int(special.cooldown)
		if not special.header.active:
			special = null
			special_kind = ""
	else:
		# No opponents in this practice: foul/referee branches are not exercised.
		special.step(ball,movement,touch,{"distance_squared":int(context.distance_squared),"skill":32,"clock":32767-frame,"controlled":true},{"owner":false})
		if "contact" in special.events:
			world.last_contact = selected
			world.last_team = 0
			world.contact_ball = Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
		if "strike" in special.events:
			world.owners = [-1,-1]
			world.action_player = selected
			world.kick_clock = int(special.kick_clock)
		for event in special.events: actions.append("aerial_"+str(event))
		actor.cooldown = int(special.cooldown)
		if special.active:
			special.animate(movement)
			anchor = special.anchor
		else:
			actor.animate(movement)
			anchor = Vector2i(8,17)
			special = null
			special_kind = ""
	teammates[selected].position_fixed = movement.fixed_position
	teammates[selected].position = Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	teammates[selected].speed = movement.speed_fixed>>16
	teammates[selected].direction = movement.direction

func _begin_recipient(index: int, countdown: int, cooldown: int) -> void:
	if index==0: return # Keeper recipient lifecycle is outside this exercise.
	recipient = index
	receiver = preload("res://scripts/original_outfield_actor.gd").new()
	receiver_movement = receiver.movement
	receiver_movement.fixed_position = teammates[index].position_fixed
	receiver_movement.direction = int(teammates[index].direction)
	receiver.desired_direction = receiver_movement.direction
	receiver.mode = "recipient"
	receiver.owner = index
	receiver.receive_countdown = countdown
	receiver.cooldown = cooldown

func _step_recipient() -> void:
	if recipient<0: return
	# Practice scheduler explicitly runs the passer before the receiver. The
	# full roster adapter must retain original slot order instead of this order.
	if receiver.cooldown>0: receiver.cooldown -= 1
	# Stop before the uncontrolled owner's body: acquisition binds the human
	# controller here, so the controlled owner must execute instead.
	receiver._recipient(ball,random,{"self_index":recipient,"side":0,"difficulty":32})
	if receiver.mode=="owner":
		world.contact_ball = receiver.contact_ball
		world.last_contact = recipient
		world.last_team = 0
		preload("res://scripts/original_acquisition.gd").apply(players,recipient,0,world,true)
		movement = receiver_movement
		selected = recipient
		actor = preload("res://scripts/original_controlled_owner.gd").new()
		actor.desired_direction = receiver.desired_direction
		actor.requested_speed = receiver.requested_speed
		var ball_xy := Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
		var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
		actor.step(ball,movement,touch,random,controller,{"team":0,"self_index":selected,"self_role":selected,"goal_y":1391,"keeper_x":456,"target_fractions":Vector2i.ZERO,"skill":32,"distance_squared":(position-ball_xy).length_squared(),"clock":32767-frame,"teammates":teammates},world)
		actor.animate(movement)
		recipient = -1
		handovers += 1
	elif receiver.mode=="normal":
		world.owners[0] = -1
		recipient = -1
	else:
		receiver.animate()
		teammates[recipient].position_fixed = receiver_movement.fixed_position
		teammates[recipient].position = Vector2i(receiver_movement.fixed_position.x>>16,receiver_movement.fixed_position.y>>16)
		teammates[recipient].speed = receiver_movement.speed_fixed>>16
		teammates[recipient].direction = receiver_movement.direction

func drawables() -> Array:
	var result: Array = []
	for row in teammates:
		if not row.active: continue
		var target = movement if int(row.role)==selected else receiver_movement if int(row.role)==recipient else preload("res://scripts/original_locomotion.gd").new()
		if int(row.role)!=selected and int(row.role)!=recipient:
			target.fixed_position = row.position_fixed
			target.pose = 0
		result.append({"movement":target,"anchor":anchor if int(row.role)==selected else Vector2i(8,17),"team":0,"role":int(row.role)})
	return result

func state() -> Dictionary:
	return {"frame":frame,"mode":actor.mode,"actions":actions.duplicate(),"pending":pending,"controlled":selected,"recipient":recipient,"handovers":handovers,"position":[movement.fixed_position.x,movement.fixed_position.y],"ball":[ball.position_fixed.x,ball.position_fixed.y,ball.height_fixed],"owners":world.owners.duplicate()}
