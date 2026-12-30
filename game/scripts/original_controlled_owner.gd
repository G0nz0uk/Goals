extends RefCounted
## $1ac52-$1af60 controlled owner, $1af68-$1b086 waits/shot/trap/dribble.
## Normal re-entry and other actors' pending callbacks are explicit boundaries.
const Motion = preload("res://scripts/original_ball_motion.gd")
const ControlBall = preload("res://scripts/original_ball_control.gd")
const Controller = preload("res://scripts/original_controlled_free.gd")
const Contact = preload("res://scripts/original_owner_contact.gd")
const Recipients = preload("res://scripts/original_recipient_ai.gd")
const Shooting = preload("res://scripts/original_shooting.gd")
var mode := "owner_entry"
var desired_direction := 0
var requested_speed := 0
var cooldown := 0
var receive_timer := 0
var flags_byte := 0
var timer := 0
var speed_cap := 0
var sounds: Array = []
var receiver_requests: Array = []
var events: Array = []

func _recover(shot: bool) -> void:
	timer = 19 # Source sets20, then immediately decrements on entry.
	mode = "shot_wait" if shot else "recovery"

func _shoot(ball: OriginalBallMotion, movement: OriginalLocomotion, touch: OriginalAftertouch, random: OriginalShooting, controller: Dictionary, context: Dictionary, world: Dictionary) -> void:
	controller.held_ticks = 20000
	var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
	var delta := Vector2i(456,int(context.goal_y))-position
	if delta.length_squared()<11664:
		Shooting.close_goal_shot(ball,int(context.keeper_x),int(context.goal_y),context.target_fractions)
	else:
		touch.begin(movement.direction)
		random.shoot(ball,movement,movement.direction,int(context.skill))
		requested_speed = 0
		sounds.append([3,25])
	world.owners[int(context.team)] = -1
	world.action_player = int(context.self_index)
	world.kick_clock = int(context.clock)
	cooldown = 10
	events.append("shot")
	_recover(true)

func _trap(ball: OriginalBallMotion, movement: OriginalLocomotion) -> void:
	var vx := Motion.signed_word(ball.velocity_fixed.x>>16)
	var vy := Motion.signed_word(ball.velocity_fixed.y>>16)
	ControlBall.close_control(ball,movement.fixed_position,movement.speed_fixed>>16,movement.direction)
	vx = Motion.signed_word(vx-(ball.velocity_fixed.x>>16))
	vy = Motion.signed_word(vy-(ball.velocity_fixed.y>>16))
	if Motion.signed_word(vx*vx+vy*vy)>9: sounds.append([3,32])
	cooldown = 1
	requested_speed = 0

func _move(ball: OriginalBallMotion, movement: OriginalLocomotion, controller: Dictionary) -> void:
	var joy := Motion.signed_word(int(controller.direction))
	if joy<0:
		_trap(ball,movement)
		return
	requested_speed = movement.maximum_speed
	desired_direction = joy
	if ((joy-movement.direction+1)&7)<3:
		if cooldown<=0: sounds.append([3,32-mini((movement.speed_fixed>>16&65535)>>6,7)])
		ControlBall.running_touch(ball,movement.fixed_position,movement.speed_fixed>>16,desired_direction)
		cooldown = 10
	else:
		ControlBall.pull_back(ball,movement.fixed_position,movement.speed_fixed>>16,movement.direction)
		cooldown = 1

func _controller(movement: OriginalLocomotion, controller: Dictionary, context: Dictionary) -> void:
	var result := Controller.movement_request({"position":Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16),"direction":movement.direction,"speed_fixed":movement.speed_fixed,"desired_direction":desired_direction,"requested_speed":requested_speed},int(controller.direction),movement.maximum_speed,context.get("enemy_owner_position",null))
	movement.speed_fixed = int(result.speed_fixed)
	desired_direction = int(result.desired_direction)
	requested_speed = int(result.requested_speed)

func step(ball: OriginalBallMotion, movement: OriginalLocomotion, touch: OriginalAftertouch, random: OriginalShooting, controller: Dictionary, context: Dictionary, world: Dictionary) -> void:
	sounds.clear()
	receiver_requests.clear()
	events.clear()
	var team := int(context.team)
	var index := int(context.self_index)
	var distance := int(context.distance_squared)
	var height := Motion.signed_word(ball.height_fixed>>16)
	if mode in ["shot_wait","recovery","control_wait","deflect_wait"]:
		timer = Motion.signed_word(timer-1)
		if timer<=0: mode = "normal_start"
		return
	if mode=="normal_start": return
	if mode=="owner_entry":
		speed_cap = movement.maximum_speed
		world.speed_cap = speed_cap
		mode = "owner"
	if mode=="owner":
		if int(world.owners[team])!=index or height>22 or distance>2500:
			if int(world.owners[team])==index: world.owners[team] = -1
			mode = "normal_start"
			return
		var close := distance<=121
		if close:
			world.last_contact = index
			world.last_team = team
			world.contact_ball = Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
			if height>10:
				var result := Contact.high_contact(ball,movement.fixed_position,{"direction":movement.direction,"desired_direction":desired_direction,"speed_fixed":movement.speed_fixed,"requested_speed":requested_speed,"cooldown":cooldown,"receive_countdown":receive_timer})
				movement.speed_fixed = int(result.speed_fixed)
				for key in ["desired_direction","requested_speed","cooldown"]: set(key,int(result[key]))
				receive_timer = int(result.receive_countdown)
				if result.get("clear_owner",false): world.owners[team] = -1
				if result.get("action_contact",false): world.action_player = index
				if result.route!="unchanged":
					mode = str(result.route)
					timer = int(result.timer)
				return
		if distance<=400:
			if int(controller.mode)!=2:
				controller.held_ticks = 20000
				controller.mode = 2
			if int(controller.fire_word)==0 and int(controller.held_ticks)<10 and int(controller.released_ticks)<16:
				_shoot(ball,movement,touch,random,controller,context,world)
				return
			var joy := int(controller.direction)
			var remembered := int(controller.remembered_direction)
			if joy>=0 and remembered>=0 and ((joy-remembered+4)&7)==0:
				controller.remembered_direction = -1
				touch.begin(remembered)
				Shooting.chip(ball,remembered)
				world.owners[team] = -1
				cooldown = 10
				requested_speed = 0
				sounds.append([3,27])
				events.append("chip")
				_recover(false)
				return
		if not close:
			_controller(movement,controller,context)
			return
		world.action_player = index
		var previous_bit := flags_byte&1
		flags_byte |= 1
		if previous_bit!=0 and desired_direction==int(controller.direction) and distance>64:
			_controller(movement,controller,context)
			return
		if int(controller.fire_word)==0:
			_move(ball,movement,controller)
			return
		mode = "held"
	if mode=="held":
		if distance>144 or int(world.owners[team])!=index:
			mode = "normal_start"
			return
		if int(controller.fire_word)!=0:
			if int(controller.direction)>=0: desired_direction = int(controller.direction)
			_trap(ball,movement)
			return
		if int(controller.held_ticks)<10:
			_shoot(ball,movement,touch,random,controller,context,world)
			return
		var own := Recipients.build(Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16),context.teammates,1296,490000,int(context.self_role))
		var recipient := -1 if int(controller.direction)<0 else Recipients.directional_choice(own,int(controller.direction))
		if recipient<0:
			mode = "owner_entry"
			return
		var receiver: Dictionary = context.teammates[recipient]
		var leading: Vector2i = receiver.position_fixed+OriginalLocomotion.VECTORS[int(receiver.direction)]*Motion.signed_word(int(receiver.speed)<<3)
		var delta := Vector2i((leading.x>>16)-(movement.fixed_position.x>>16),(leading.y>>16)-(movement.fixed_position.y>>16))
		var strength := (mini(ControlBall.original_sqrt(delta.length_squared()),400)>>3)+70
		sounds.append([3,32-clampi((strength>>4)-3,0,7)])
		var passed := ControlBall.pass_to(ball,movement.fixed_position,receiver.position_fixed,int(receiver.speed),int(receiver.direction))
		assert(passed)
		if int(receiver.role)!=0: world.owners[team] = team*11+recipient
		receiver_requests.append({"index":team*11+recipient,"receive_timer":100,"cooldown":0})
		cooldown = 10
		movement.phase = 256
		events.append("pass")
		_recover(false)

func animate(movement: OriginalLocomotion) -> void:
	movement.tick_direction(desired_direction,requested_speed)
