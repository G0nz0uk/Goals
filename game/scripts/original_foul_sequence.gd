extends RefCounted
## Composed $1854e foul root and fouler callback/animation.
## Other roster actors, ball physics and restart bodies remain external.
var event: OriginalFoulEvent
var movement: OriginalLocomotion
var formation_callback: Callable
var actor = preload("res://scripts/original_foul_actor.gd").new()

func _init(match_event: OriginalFoulEvent, fouler: OriginalLocomotion, desired_direction: int, quadrant: int = 0) -> void:
	event = match_event
	movement = fouler
	actor.mode = "hold"
	actor.desired_direction = desired_direction
	actor.quadrant = quadrant

func step() -> void:
	step_match()
	step_actor()
	animate_actor()

func at_boundary() -> bool:
	return event.mode in ["restart","injury_pending"]

func step_match() -> void:
	if event.mode in ["restart","injury_pending"]: return
	event.fouler_x = movement.fixed_position.x>>16
	var previous: String = event.fouler_action
	event.step()
	if event.fouler_action!=previous:
		match event.fouler_action:
			"protest","send_off": actor.begin(event.fouler_action,movement)
			"formation":
				actor.stand(movement)
				actor.mode = "formation"

func step_actor() -> void:
	if at_boundary() or actor.mode=="inactive": return
	if actor.mode=="formation":
		assert(formation_callback.is_valid(),"Foul stand-down requires original formation callback")
		formation_callback.call()
	actor.step(movement)

func animate_actor(final_scheduled_update: bool = false) -> void:
	if at_boundary(): return
	actor.animate(movement,final_scheduled_update)
