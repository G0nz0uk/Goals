class_name OriginalControlledFree
extends RefCounted
## $1a6f2-$1a778 raw controller decision; $1b088/$1b0c8 movement requests.
## Aerial/header/overhead entry and locomotion are separate callbacks.
const Motion = preload("res://scripts/original_ball_motion.gd")
const BallControl = preload("res://scripts/original_ball_control.gd")

static func choose(initial: Dictionary, controller_initial: Dictionary) -> Dictionary:
	var actor := initial.duplicate()
	var controller := controller_initial.duplicate()
	var route := "controller"
	if int(controller.mode) != 1:
		controller.held_ticks = 20000
		controller.mode = 1
	if int(controller.fire_word) == 0:
		if int(controller.held_ticks) < 10 and int(controller.released_ticks) < 5:
			controller.held_ticks = 20000
			route = "aerial_kick" if Motion.signed_word(int(actor.height)) < 12 else "header"
		elif Motion.signed_word(int(actor.height)) >= 12 and Motion.signed_long(int(actor.distance_squared)) <= 7056:
			var joy := int(controller.direction)
			var remembered := int(controller.remembered_direction)
			if joy >= 0 and remembered >= 0 and ((joy-remembered+4)&7) == 0:
				controller.remembered_direction = -1
				actor.direction = (joy+4)&7
				actor.desired_direction = actor.direction
				route = "overhead"
	return {"actor":actor,"controller":controller,"route":route}

static func movement_request(initial: Dictionary, joystick_direction: int, maximum: int, enemy_position: Variant = null) -> Dictionary:
	var actor := initial.duplicate()
	var joy := Motion.signed_word(joystick_direction)
	if joy >= 0:
		actor.desired_direction = joy
		actor.requested_speed = Motion.signed_word(maximum)
	else: actor.requested_speed = 0
	if enemy_position != null:
		var bearing := BallControl.direction_sector(Vector2i(enemy_position)-Vector2i(actor.position))
		if ((bearing-int(actor.direction)+1)&7) < 3:
			actor.requested_speed = 0
			actor.speed_fixed = int(actor.speed_fixed)&65535
	return actor
