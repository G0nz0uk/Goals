extends RefCounted
## Goal-kick exercise with restart formation. Later normal-match AI external.
const Event = preload("res://scripts/original_goal_kick_event.gd")
const Actor = preload("res://scripts/original_goal_kick_actor.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
const Boundaries = preload("res://scripts/original_ball_boundaries.gd")
const Movement = preload("res://scripts/original_keeper_locomotion.gd")
const Clock = preload("res://scripts/original_controller_clock.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")
var event := Event.new()
var actor := Actor.new()
var movement := Movement.new()
var ball := Motion.new()
var touch := preload("res://scripts/original_aftertouch.gd").new()
var random := preload("res://scripts/original_shooting.gd").new()
var aim := preload("res://scripts/original_modal_aim.gd").new()
var roster := preload("res://scripts/restart_roster.gd").new()
var controller: Dictionary = {}
var boundary: Dictionary = {}
var frame := 0
var polls := 0
var contact := -1
var right := false
var throwing_team := 0
var automatic := false
var accepted := false
var normal_play: RefCounted
var match_owners := [-1,-1]

func enable_normal_play() -> void:
	if normal_play==null: normal_play = preload("res://scripts/normal_roster_play.gd").new(roster,touch,random)

func _init(on_right: bool = false, team: int = 0, ai: bool = false) -> void:
	right = on_right
	throwing_team = team
	automatic = ai
	event.active.resize(22)
	event.active.fill(true)
	event.kicking_team = team
	actor.side = team
	actor.controlled = not ai
	actor.exit_x = 913 if right else -1
	movement.maximum_speed = 245
	movement.fixed_position = Vector2i(456,6 if team==0 else 1386)*65536
	movement.direction = 4 if team==0 else 0
	movement.pose = 560+movement.direction
	actor.desired_direction = movement.direction
	roster.rows[team*11].movement = movement
	roster.rows[team*11].position_fixed = movement.fixed_position
	roster.rows[team*11].desired_direction = movement.direction
	ball.position_fixed = Vector2i(actor.exit_x,-1 if team==0 else 1393)*65536
	ball.height_fixed = 0
	boundary = {"status":2,"exit_position":Vector2i(actor.exit_x,-1 if team==0 else 1393),"hit_timer":0}
	for key in Clock.KEYS: controller[key] = 0
	controller.direction = -1
	controller.previous_direction = -1
	controller.remembered_direction = -1
	controller.held_ticks = 20000

func poll(direction: int, fire: bool) -> void:
	controller = Clock.sample(controller,direction,fire)
	if normal_play!=null: normal_play.bind_controller(throwing_team,-1,controller,not automatic)
	polls += 1

func _actor_action(index: int, context: Dictionary) -> bool:
	if normal_play!=null and actor.mode=="normal_entry":
		roster.rows[index].mode = "normal_request"
		return normal_play.action(index,context)
	actor.cooldown = int(roster.rows[index].cooldown)
	actor.tick_action(ball,movement,touch,random,int(context.distance_squared),roster.contact==event.kicker)
	roster.rows[index].cooldown = actor.cooldown
	if actor.last_contact: roster.contact = event.kicker
	accepted = actor.struck
	return true

func _actor_animation(_index: int, context: Dictionary) -> void:
	var metrics := Pursuit.ball_metrics(ball.velocity_fixed)
	movement.tick_context(Vector2(OriginalLocomotion.VECTORS[actor.desired_direction])/1000.0,actor.requested_speed,{"distance_squared":context.distance_squared,"team_state":event.team_states[throwing_team],"opponent_owner":false,"speed_word":metrics.speed_word,"ball_direction":metrics.direction,"side":actor.side})

func step() -> void:
	var previous_position := ball.position_fixed
	var previous_velocity := ball.velocity_fixed
	if normal_play!=null:
		normal_play.clock = 32767-frame
		normal_play.bind_controller(throwing_team,event.kicker,controller,not automatic)
	touch.tick(ball,int(controller.direction))
	ball.tick()
	boundary = Boundaries.step(ball,previous_position,previous_velocity,boundary)
	event.step(actor.control_counter,contact)
	contact = event.last_contact
	roster.step(ball,event.callbacks,event.team_states,match_owners if normal_play!=null else [-1,-1],Vector2i(actor.exit_x,-1 if throwing_team==0 else 1393),contact,event.kicker,_actor_action,_actor_animation)
	contact = roster.contact
	frame += 1

func drawables() -> Array:
	return roster.rows

func state() -> Dictionary:
	return {"frame":frame,"polls":polls,"event":event.mode,"actor":actor.mode,"counter":actor.control_counter,"ball_status":boundary.status,"gravity":ball.gravity,"ball":[ball.position_fixed.x,ball.position_fixed.y,ball.height_fixed],"velocity":[ball.velocity_fixed.x,ball.velocity_fixed.y,ball.vertical_velocity_fixed],"position":[movement.fixed_position.x,movement.fixed_position.y],"phase":movement.phase,"pose":movement.pose,"accepted":accepted,"aftertouch":touch.remaining,"random":[random.random_words.x,random.random_words.y,random.random_words.z],"roster":roster.snapshot(),"moved_count":roster.moved_count,"normal":normal_play.snapshot() if normal_play!=null else {}}
