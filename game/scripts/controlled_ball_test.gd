extends "res://scripts/throw_in_test.gd"
## Uses the shared renderer, bindings and focus/disconnect handling.
var smoke_action := "pass"
var saw_special := false

func _reset(_right: bool, _team: int) -> void:
	kind = "possession"
	session = preload("res://scripts/controlled_ball_session.gd").new()
	camera_motion.position_fixed = Vector2i(296,568)*65536
	controls.wait_for_release = true
	for arg in OS.get_cmdline_user_args():
		if arg=="--control-smoke": smoke = true
		if arg.begins_with("--control-action="): smoke_action = arg.trim_prefix("--control-action=")
	if smoke and smoke_action in ["header","aerial"]:
		session.actor.mode = "normal_start"
		session.world.owners[0] = -1
		session.controller.mode = 1
		session.controller.held_ticks = 4
		session.controller.previous_fire = -1
		if smoke_action=="header":
			session.ball.position_fixed = session.movement.fixed_position
			session.ball.height_fixed = 40<<16
			session.ball.vertical_velocity_fixed = -40000
		else:
			session.movement.speed_fixed = 200<<16
			session.ball.position_fixed = session.movement.fixed_position+Vector2i(0,30)*65536

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_Y: return
	super._input(event)

func _physics_process(_delta: float) -> void:
	var input := controls.sample()
	if smoke:
		input = {"direction":Vector2.DOWN,"fire":ticks>=4 and ticks<24} if smoke_action=="pass" else {"direction":Vector2.ZERO,"fire":false}
	if smoke or (focused and not paused and not controls.learning_fire and not controls.wait_for_release):
		var direction := -1 if input.direction==Vector2.ZERO else posmod(roundi(atan2(input.direction.x,-input.direction.y)/(TAU/8.0)),8)
		session.poll(direction,bool(input.fire))
		session.step()
		if not session.special_kind.is_empty(): saw_special = true
		ticks += 1
		if not trace_path.is_empty(): trace.append(session.state())
		camera_motion.tick(session.ball.position_fixed)
	label.text = "POSSESSION | player %d | %s\n%s" % [session.selected+1,"PAUSED" if paused else "free" if session.actor.mode=="normal_start" else session.actor.mode,"Receiver chasing pass" if session.recipient>=0 else "Collect the ball or R to repeat" if session.actor.mode=="normal_start" else "Hold fire, aim, release to pass"]
	if not session.pending.is_empty(): label.text = "POSSESSION | %s handover\nOutside this exercise: R to repeat" % session.pending
	elif not session.special_kind.is_empty(): label.text = "POSSESSION | %s\nOriginal action and recovery" % session.special_kind
	hint.text = "Move: arrows/stick | tap fire: shoot | hold/release: pass\nReverse direction: chip | R: repeat | P: pause | Esc: play"
	if controls.learning_fire: hint.text = controls.status()
	queue_redraw()
	if smoke and smoke_action!="pass" and ticks==8 and not shot_path.is_empty():
		shot_taken = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_path)
	if smoke and ticks==100:
		if not trace_path.is_empty(): FileAccess.open(trace_path,FileAccess.WRITE).store_string(JSON.stringify(trace))
		if not shot_path.is_empty() and not shot_taken:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(shot_path)
		var success: bool = "pass" in session.actions and session.handovers>=1 if smoke_action=="pass" else saw_special and session.special==null and ("header" if smoke_action=="header" else "aerial_strike") in session.actions
		if not success:
			push_error("Possession practice failed to pass: "+str(session.state()))
			get_tree().quit(1)
		else:
			if smoke_action=="pass": print("PASS: interactive original possession pass, recipient pursuit and human control handover.")
			else: print("PASS: interactive original %s entry, strike, animation and recovery." % smoke_action)
			get_tree().quit()
