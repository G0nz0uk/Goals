extends RefCounted
## Test composition of touchline root, controlled/AI thrower, roster and physics.
## Normal-match dispatch remains an external boundary, not a full match adapter.
const Event = preload("res://scripts/original_throw_in_event.gd")
const Thrower = preload("res://scripts/original_thrower.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
const Boundaries = preload("res://scripts/original_ball_boundaries.gd")
const Movement = preload("res://scripts/original_locomotion.gd")
const Aim = preload("res://scripts/original_modal_aim.gd")
const Clock = preload("res://scripts/original_controller_clock.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")
const Roster = preload("res://scripts/restart_roster.gd")
var event := Event.new()
var actor := Thrower.new()
var movement := Movement.new()
var ball := Motion.new()
var aim := Aim.new()
var roster := Roster.new()
var controller: Dictionary = {}
var boundary: Dictionary = {}
var frame := 0
var polls := 0
var contact := -1
var actor_started := false
var right := false
var throwing_team := 0
var accepted := false
var ball_direction := 1
var automatic := false
var release_committed := false
var normal_play: RefCounted
var touch := preload("res://scripts/original_aftertouch.gd").new()
var random := preload("res://scripts/original_shooting.gd").new()

func enable_normal_play() -> void:
	if normal_play==null: normal_play = preload("res://scripts/normal_roster_play.gd").new(roster,touch,random)

func _init(on_right: bool = false, team: int = 0, ai: bool = false) -> void:
	right = on_right
	throwing_team = team
	automatic = ai
	actor.controlled = not ai
	event.active.resize(22)
	event.active.fill(true)
	event.last_team = team
	event.selected_roles = Vector2i(2,2)
	actor.exit_position = Vector2i(912 if right else -1,696)
	movement.fixed_position = Vector2i(876 if right else 36,680)*65536
	movement.direction = 6 if right else 2
	actor.desired_direction = movement.direction
	roster.rows[team*11+2].movement = movement
	roster.rows[team*11+2].position_fixed = movement.fixed_position
	roster.rows[team*11+2].desired_direction = movement.direction
	ball.position_fixed = Vector2i(actor.exit_position.x,696)*65536
	ball.height_fixed = 0
	boundary = {"status":1,"exit_position":actor.exit_position,"hit_timer":0}
	for key in Clock.KEYS: controller[key] = 0
	controller.direction = -1
	controller.previous_direction = -1
	controller.remembered_direction = -1
	controller.held_ticks = 20000

func poll(direction: int, fire: bool) -> void:
	# Kept explicit: real VBL polls and match updates need not have equal cadence.
	controller = Clock.sample(controller,direction,fire)
	if normal_play!=null: normal_play.bind_controller(throwing_team,-1,controller,not automatic)
	polls += 1

func _apply_actor(index: int) -> void:
	var row: Dictionary = roster.rows[index]
	row.cooldown = actor.cooldown
	row.anchor = actor.anchor
	if actor.last_contact: roster.contact = event.thrower
	if actor.control_counter==2 and not release_committed:
		release_committed = true
		accepted = true
		if actor.controlled:
			event.owners[0] = -1
			event.owners[1] = -1
	for request in actor.receiver_requests:
		var receiver := throwing_team*11+int(request.index)
		roster.rows[receiver].cooldown = int(request.cooldown)
		roster.rows[receiver].receive_timer = int(request.receive_timer)
		if bool(request.owner): event.owners[throwing_team] = receiver

func _actor_action(index: int, _context: Dictionary) -> bool:
	actor.cooldown = int(roster.rows[index].cooldown)
	actor.tick_action(ball,movement,ball_direction,roster.contact==event.thrower,null,roster.ai_context(throwing_team,2))
	_apply_actor(index)
	if normal_play!=null and actor.mode=="normal_start":
		roster.rows[index].mode = "normal_request"
		for key in ["desired_direction","requested_speed"]: roster.rows[index][key] = actor.get(key)
		return normal_play.action(index,_context)
	return actor.mode!="modal"

func _actor_animation(index: int, _context: Dictionary) -> void:
	actor.animate(ball,movement)
	roster.rows[index].anchor = actor.anchor

func step() -> void:
	if actor.mode == "modal":
		aim.step(int(controller.direction),int(controller.fire_word)!=0,int(controller.held_ticks))
		if not aim.complete: return # Original modal loop suspends match updates.
		accepted = true
		var impulse := preload("res://scripts/original_set_piece_aim.gd").impulse(aim.selection().x,aim.selection().y,aim.selection().z)
		ball_direction = int(Pursuit.ball_metrics(impulse.velocity).direction)
		actor.tick_action(ball,movement,ball_direction,roster.contact==event.thrower,aim.selection())
		_apply_actor(event.thrower)
		roster.resume()
		controller.held_ticks = 20000
		contact = roster.contact
		frame += 1
		return
	var previous_position := ball.position_fixed
	var previous_velocity := ball.velocity_fixed
	if normal_play!=null:
		normal_play.clock = 32767-frame
		normal_play.bind_controller(throwing_team,event.thrower,controller,not automatic)
		touch.tick(ball,int(controller.direction))
	ball.tick()
	boundary = Boundaries.step(ball,previous_position,previous_velocity,boundary)
	ball_direction = int(Pursuit.ball_metrics(ball.velocity_fixed).direction)
	event.step(actor.control_counter,int(boundary.status),contact)
	contact = event.last_contact
	if event.thrower>=0 and not actor_started:
		actor_started = true
	if not roster.step(ball,event.callbacks,event.team_states,event.owners,actor.exit_position,contact,event.thrower,_actor_action,_actor_animation):
		aim.begin(actor.modal_parameters)
		controller.held_ticks = 20000
		return
	contact = roster.contact
	frame += 1

func drawables() -> Array:
	return roster.rows

func state() -> Dictionary:
	return {"frame":frame,"polls":polls,"event":event.mode,"actor":actor.mode,"counter":actor.control_counter,"ball_status":boundary.status,"gravity":ball.gravity,"ball":[ball.position_fixed.x,ball.position_fixed.y,ball.height_fixed],"velocity":[ball.velocity_fixed.x,ball.velocity_fixed.y,ball.vertical_velocity_fixed],"position":[movement.fixed_position.x,movement.fixed_position.y],"phase":movement.phase,"pose":movement.pose,"accepted":accepted,"automatic":automatic,"roster":roster.snapshot(),"nearest":roster.team_nearest.duplicate(true),"normal":normal_play.snapshot() if normal_play!=null else {}}
