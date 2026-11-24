extends RefCounted
## Corner exercise: recovered ball -> match coroutine -> corner-taker order.
## Supporting restart callbacks execute; later normal AI remains external.
const Event = preload("res://scripts/original_corner_event.gd")
const Actor = preload("res://scripts/original_corner_actor.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
const Boundaries = preload("res://scripts/original_ball_boundaries.gd")
const Movement = preload("res://scripts/original_locomotion.gd")
const Aim = preload("res://scripts/original_modal_aim.gd")
const Clock = preload("res://scripts/original_controller_clock.gd")
var event := Event.new()
var actor := Actor.new()
var movement := Movement.new()
var ball := Motion.new()
var aim := Aim.new()
var touch := preload("res://scripts/original_aftertouch.gd").new()
var random := preload("res://scripts/original_shooting.gd").new()
var roster := preload("res://scripts/restart_roster.gd").new()
var controller: Dictionary = {}
var boundary: Dictionary = {}
var frame := 0
var polls := 0
var contact := -1
var actor_started := false
var right := false
var bottom := false
var throwing_team := 0
var automatic := false
var accepted := false
var normal_play: RefCounted

func enable_normal_play() -> void:
	if normal_play==null: normal_play = preload("res://scripts/normal_roster_play.gd").new(roster,touch,random)

func _init(on_right: bool = false, at_bottom: bool = false, team: int = 0, ai: bool = false) -> void:
	right = on_right
	bottom = at_bottom
	throwing_team = team
	automatic = ai
	var attack_side := 0 if bottom else 1
	var orientations := Vector2i(attack_side,1-attack_side) if team==0 else Vector2i(1-attack_side,attack_side)
	roster = preload("res://scripts/restart_roster.gd").new(orientations)
	event.active.resize(22)
	event.active.fill(true)
	event.kicking_team = team
	event.selected_roles = Vector2i(2,2)
	event.exit_position = Vector2i(913 if right else -1,1393 if bottom else -1)
	event.ball = ball
	actor.exit_position = event.exit_position
	actor.controlled = not ai
	movement.fixed_position = Vector2i(858 if right else 54,1338 if bottom else 54)*65536
	movement.direction = 7 if right and not bottom else 5 if right else 3 if bottom else 1
	movement.pose = movement.direction
	actor.desired_direction = movement.direction
	roster.rows[team*11+2].movement = movement
	roster.rows[team*11+2].position_fixed = movement.fixed_position
	roster.rows[team*11+2].desired_direction = movement.direction
	ball.position_fixed = event.exit_position*65536
	ball.height_fixed = 0
	boundary = {"status":2,"exit_position":event.exit_position,"hit_timer":0}
	for key in Clock.KEYS: controller[key] = 0
	controller.direction = -1
	controller.previous_direction = -1
	controller.remembered_direction = -1
	controller.held_ticks = 20000

func poll(direction: int, fire: bool) -> void:
	controller = Clock.sample(controller,direction,fire)
	if normal_play!=null: normal_play.bind_controller(throwing_team,-1,controller,not automatic)
	polls += 1

func _apply_actor(index: int) -> void:
	roster.rows[index].action_state = actor.action_state
	if actor.last_contact: roster.contact = event.kicker
	accepted = actor.struck

func _actor_action(index: int, context: Dictionary) -> bool:
	actor.tick_action(ball,movement,touch,random,int(context.distance_squared),roster.contact==event.kicker)
	_apply_actor(index)
	if normal_play!=null and actor.mode=="normal_start":
		roster.rows[index].mode = "normal_request"
		for key in ["desired_direction","requested_speed","quadrant"]: roster.rows[index][key] = actor.get(key)
	return actor.mode!="modal"

func _actor_animation(_index: int, _context: Dictionary) -> void:
	actor.animate(movement)

func step() -> void:
	var delta := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)-Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
	if actor.mode=="modal":
		aim.step(int(controller.direction),int(controller.fire_word)!=0,int(controller.held_ticks))
		if not aim.complete: return
		actor.tick_action(ball,movement,touch,random,delta.length_squared(),roster.contact==event.kicker,aim.selection())
		_apply_actor(event.kicker)
		roster.resume()
		controller.held_ticks = 20000
		contact = roster.contact
		frame += 1
		return
	var previous_position := ball.position_fixed
	var previous_velocity := ball.velocity_fixed
	if normal_play!=null:
		normal_play.clock = 32767-frame
		normal_play.bind_controller(throwing_team,event.kicker,controller,not automatic)
	touch.tick(ball,int(controller.direction))
	ball.tick()
	boundary = Boundaries.step(ball,previous_position,previous_velocity,boundary)
	for side in range(2):
		if int(roster.team_nearest[side][0])>=0: event.selected_roles[side] = int(roster.team_nearest[side][0])%11
	event.step(roster.moved_count,actor.control_counter,contact)
	contact = event.last_contact
	if event.kicker>=0 and not actor_started:
		actor_started = true
		movement = roster.rows[event.kicker].movement
		for key in ["desired_direction","requested_speed","quadrant"]: actor.set(key,roster.rows[event.kicker][key])
	if not roster.step(ball,event.callbacks,event.team_states,event.owners,event.exit_position,contact,event.kicker,_actor_action,_actor_animation):
		aim.begin(actor.modal_parameters)
		controller.held_ticks = 20000
		return
	contact = roster.contact
	frame += 1

func drawables() -> Array:
	return roster.rows

func state() -> Dictionary:
	return {"frame":frame,"polls":polls,"event":event.mode,"actor":actor.mode,"counter":actor.control_counter,"ball_status":boundary.status,"gravity":ball.gravity,"ball":[ball.position_fixed.x,ball.position_fixed.y,ball.height_fixed],"velocity":[ball.velocity_fixed.x,ball.velocity_fixed.y,ball.vertical_velocity_fixed],"position":[movement.fixed_position.x,movement.fixed_position.y],"phase":movement.phase,"pose":movement.pose,"accepted":accepted,"aftertouch":touch.remaining,"random":[random.random_words.x,random.random_words.y,random.random_words.z],"roster":roster.snapshot(),"moved_count":roster.moved_count,"normal":normal_play.snapshot() if normal_play!=null else {}}
