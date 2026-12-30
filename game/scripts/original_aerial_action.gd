class_name OriginalAerialAction
extends "res://scripts/original_aerial_motion.gd"
## $1b3d6-$1b624 caller, with explicit opponent and referee-request boundaries.
## Referee adjudication/set-piece execution belongs to the match scheduler.
const BallControl = preload("res://scripts/original_ball_control.gd")
var mode := "normal"
var timer := 0
var cooldown := 0
var own_owner := false
var last_contact := false
var action_contact := false
var kick_clock := 0
var foul_direction := 0
var foul_position := Vector2i.ZERO
var referee_requests := 0
var events: Array = []
var referee_callback: Callable

func begin(movement: OriginalLocomotion) -> void:
	super.begin(movement)
	referee_requests = 0
	foul_position = Vector2i.ZERO
	mode = "collision"

func _close(ball: OriginalBallMotion, movement: OriginalLocomotion) -> void:
	BallControl.close_control(ball,movement.fixed_position,Motion.signed_word(movement.speed_fixed>>16),movement.direction)
	cooldown = 1

func _contact(ball: OriginalBallMotion, movement: OriginalLocomotion, touch: OriginalAftertouch, context: Dictionary, enemy: Dictionary, after_referee: bool) -> void:
	if not contact_allowed(cooldown,int(context.distance_squared),int(context.skill),ball.height_fixed): return
	if not after_referee and enemy.owner:
		enemy.cooldown = 15
		if int(enemy.distance_squared) < 1024:
			if int(enemy.action_state) == 0:
				enemy.action_state = 1
				events.append("fall")
			enemy.owner = false
	last_contact = true
	events.append("contact")
	if after_referee or Motion.signed_word(movement.speed_fixed>>16) >= 300:
		strike(ball,movement.speed_fixed,movement.direction)
		cooldown = 10
		own_owner = false
		enemy.owner = false
		action_contact = true
		kick_clock = int(context.clock)
		events.append("strike")
		if not after_referee and bool(context.controlled):
			touch.remaining = 18
			touch.shot_direction = movement.direction
			touch.cutoff = 0
			events.append("aftertouch")
	else:
		_close(ball,movement)
	mode = "done"

func step(ball: OriginalBallMotion, movement: OriginalLocomotion, touch: OriginalAftertouch, context: Dictionary, enemy: Dictionary) -> void:
	events.clear()
	if mode == "collision" and enemy.owner:
		var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
		var delta: Vector2i = enemy.position-position
		if delta.length_squared() <= 196 and int(enemy.action_state) != 1 and int(context.collision_enabled) != 0 and int(context.referee_busy) == 0:
			var direction := BallControl.direction_sector(delta)
			if ((direction-movement.direction+1)&7) >= 3:
				mode = "contact"
			else:
				foul_direction = (direction-int(enemy.direction))&7
				foul_position = enemy.position
				if int(enemy.action_state) == 0:
					enemy.action_state = 1
					events.append("fall")
				own_owner = false
				enemy.owner = false
				timer = 1
				mode = "delay"
	if mode == "delay":
		timer = Motion.signed_word(timer-1)
		if timer < 0:
			referee_requests += 1
			events.append("referee")
			mode = "post_referee"
			if referee_callback.is_valid(): referee_callback.call()
	if mode in ["collision","contact","delay"]:
		_contact(ball,movement,touch,context,enemy,false)
	elif mode == "post_referee":
		_contact(ball,movement,touch,context,enemy,true)
	# $1b5c2 also runs after every contact callback and ignores cooldown here.
	var height := Motion.signed_word(ball.height_fixed>>16)
	if Motion.signed_word(movement.speed_fixed>>16) < 300 and height <= 22 and int(context.distance_squared) <= (81 if height <= 17 else 64):
		_close(ball,movement)
	super.tick_action(movement)
	if not active: mode = "normal"
