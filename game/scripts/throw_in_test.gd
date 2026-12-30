extends Node2D
## Interactive restart exercise. The full match continues to live in lab.gd.
const Session = preload("res://scripts/throw_in_session.gd")
const CameraMotion = preload("res://scripts/original_camera.gd")
const PlayerInput = preload("res://scripts/player_input.gd")
@export var kind := "throw-in"
var session: Variant = Session.new()
var bottom := false
var automatic := false
var controls := PlayerInput.new()
var camera_motion := CameraMotion.new()
var pitch: Texture2D = OriginalAssets.texture("res://assets/original/pitches/vnorm1.png")
var players: Texture2D = OriginalAssets.texture("res://assets/original/s1a.png")
var opponents: Texture2D = OriginalAssets.texture("res://assets/original/s2a.png")
var player_actions: Texture2D = OriginalAssets.texture("res://assets/original/s1b.png")
var opponent_actions: Texture2D = OriginalAssets.texture("res://assets/original/s2b.png")
var ball_texture: Texture2D = OriginalAssets.texture("res://assets/original/ball.png")
var shadow_texture: Texture2D = OriginalAssets.texture("res://assets/original/shadow.png")
var keeper_texture: Texture2D = OriginalAssets.texture("res://assets/original/keeper/keeper.png")
var keeper_ball_texture: Texture2D = OriginalAssets.texture("res://assets/original/keeper/keeperwb.png")
var backing: ColorRect
var label: Label
var hint: Label
var focused := true
var paused := false
var smoke := false
var ticks := 0
var modal_ticks := 0
var trace: Array = []
var trace_path := ""
var shot_path := ""
var shot_taken := false
var release_shot_taken := false
var saw_release := false
var normal_shot_taken := false
var keeper_smoke := false
var keeper_probe_controller: Dictionary = {}
var keeper_probe_throw := false

func _ready() -> void:
	controls.load_settings()
	Input.joy_connection_changed.connect(_controller_connection)
	var start_right := false
	var start_team := 0
	for arg in OS.get_cmdline_user_args():
		if arg=="--keeper-distribution-smoke": keeper_smoke = true
		if arg in ["--restart-smoke","--corner-smoke","--goal-kick-smoke"]: smoke = true
		if arg=="--restart-right": start_right = true
		if arg=="--restart-team=1": start_team = 1
		if arg=="--restart-bottom": bottom = true
		if arg=="--restart-ai": automatic = true
		if arg.begins_with("--trace="): trace_path = arg.trim_prefix("--trace=")
		if arg.begins_with("--shot="): shot_path = arg.trim_prefix("--shot=")
	var hud := CanvasLayer.new()
	add_child(hud)
	backing = ColorRect.new()
	backing.size = Vector2(320,46)
	backing.color = Color(0.025,0.04,0.035,0.95)
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(backing)
	label = Label.new()
	label.position = Vector2(4,2)
	label.add_theme_font_size_override("font_size",8)
	hud.add_child(label)
	hint = Label.new()
	hint.position = Vector2(4,24)
	hint.add_theme_font_size_override("font_size",7)
	hud.add_child(hint)
	_reset(start_right,start_team)
	if keeper_smoke: _keeper_smoke_setup()

func _keeper_smoke_setup() -> void:
	# Synthetic starting state for a rendered/package check, not an Amiga replay.
	var roster: Variant = session.roster
	for row in roster.rows:
		row.active = int(row.team)==0 and int(row.role) in [0,2]
		row.mode = "normal_request"
	var keeper: Dictionary = roster.rows[0]
	keeper.movement.fixed_position = Vector2i(456,100)*65536
	keeper.position_fixed = keeper.movement.fixed_position
	keeper.movement.direction = 4
	keeper.desired_direction = 4
	keeper.keeper_action.mode = "controlled_hold"
	keeper.keeper_action.hold_state = {"cycles":3,"remaining":150,"waiting_boundary":false}
	keeper.keeper_action.control_counter = 1
	var target: Dictionary = roster.rows[2]
	target.movement.fixed_position = Vector2i(456,300)*65536
	target.position_fixed = target.movement.fixed_position
	target.distance_squared = 40000
	session.ball.position_fixed = keeper.movement.fixed_position
	session.ball.velocity_fixed = Vector2i.ZERO
	session.ball.gravity = 0
	session.movement = keeper.movement
	roster.ball = session.ball
	roster.owners[0] = 0
	roster.contact = 0
	for key in OriginalControllerClock.KEYS: keeper_probe_controller[key] = 0
	keeper_probe_controller.merge({"direction":4,"remembered_direction":-1,"fire_word":-1,"held_ticks":20000,"mode":2},true)
	session.normal_play.bind_controller(0,0,keeper_probe_controller)
	camera_motion.position_fixed = Vector2i(296,-28)*65536
	label.text = "KEEPER DISTRIBUTION SMOKE"
	hint.text = "Synthetic keeper throw and physical recipient handover"

func _keeper_smoke_tick() -> void:
	var roster: Variant = session.roster
	var normal: Variant = session.normal_play
	var keeper: Dictionary = roster.rows[0]
	if ticks>0: keeper_probe_controller.merge({"direction":-1,"fire_word":0},true)
	session.ball.tick()
	roster.sweep.begin(roster.rows,session.ball,[2,13],roster._action,roster._animate)
	if not roster.sweep.run():
		push_error("Keeper distribution smoke sweep suspended")
		get_tree().quit(1)
		return
	ticks += 1
	trace.append({"tick":ticks,"mode":keeper.keeper_action.mode,"pose":keeper.movement.pose,"gravity":session.ball.gravity,"owner":roster.owners[0],"controlled":normal.world.controlled[0],"recipient_position":[roster.rows[2].movement.fixed_position.x,roster.rows[2].movement.fixed_position.y]})
	queue_redraw()
	if keeper.keeper_action.mode=="throw_wait" and keeper.movement.phase>=256 and not keeper_probe_throw:
		keeper_probe_throw = true
		if not shot_path.is_empty():
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(shot_path)
	if int(normal.counts.get("acquire",0))>0:
		if not keeper_probe_throw or normal.world.controlled[0]!=2 or session.ball.gravity==0 or int(normal.counts.get("keeper_pass",0))!=1 or not normal.boundaries.is_empty():
			push_error("Keeper distribution smoke failed throw/flight/control handover")
			get_tree().quit(1)
			return
		if not trace_path.is_empty(): FileAccess.open(trace_path,FileAccess.WRITE).store_string(JSON.stringify(trace))
		print("PASS: keeper distribution rendered throw/atlas, flight and physical recipient/control handover in ",ticks," updates.")
		get_tree().quit()
	elif ticks>=100:
		push_error("Keeper distribution smoke exceeded100 updates")
		get_tree().quit(1)

func _reset(right: bool, team: int) -> void:
	if kind=="corner": session = preload("res://scripts/corner_session.gd").new(right,bottom,team,automatic)
	elif kind=="goal-kick": session = preload("res://scripts/goal_kick_session.gd").new(right,team,automatic)
	else: session = Session.new(right,team,automatic)
	session.enable_normal_play()
	var ball: OriginalBallMotion = session.ball
	# Exercise framing keeps the preparing keeper visible; original match camera
	# handover is outside this isolated restart composition.
	var focus: Vector2i = session.movement.fixed_position if kind=="goal-kick" else ball.position_fixed
	camera_motion.position_fixed = Vector2i(clampi(focus.x,96<<16,815<<16)-(160<<16),clampi(focus.y,48<<16,1343<<16)-(128<<16))
	modal_ticks = 0
	saw_release = false
	controls.wait_for_release = true

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused = false
		_cancel_fire()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = true
		controls.wait_for_release = true

func _cancel_fire() -> void:
	if not session.controller.is_empty():
		session.controller.held_ticks = 20000
		session.controller.previous_fire = 0
	controls.wait_for_release = true

func _controller_connection(device: int, connected: bool) -> void:
	if not connected and controls.device==device:
		paused = true
		controls.device = -1
		_cancel_fire()

func _input(event: InputEvent) -> void:
	if smoke: return
	controls.handle_event(event)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_ESCAPE and controls.learning_fire:
			controls.learning_fire = false
			_cancel_fire()
			return
		match event.physical_keycode:
			KEY_ESCAPE: get_tree().change_scene_to_file("res://v1/lab.tscn")
			KEY_F5: get_tree().change_scene_to_file("res://v1/throw_in_test.tscn")
			KEY_F6: get_tree().change_scene_to_file("res://v1/corner_test.tscn")
			KEY_F7: get_tree().change_scene_to_file("res://v1/goal_kick_test.tscn")
			KEY_F9: get_tree().change_scene_to_file("res://v1/controlled_ball_test.tscn")
			KEY_R: _reset(session.right,session.throwing_team)
			KEY_TAB: _reset(not session.right,session.throwing_team)
			KEY_T: _reset(session.right,1-session.throwing_team)
			KEY_B:
				if kind=="corner":
					bottom = not bottom
					_reset(session.right,session.throwing_team)
			KEY_Y:
				automatic = not automatic
				_reset(session.right,session.throwing_team)
			KEY_P:
				paused = not paused
				_cancel_fire()
			KEY_F2: controls.learning_fire = true
	if event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START and not controls.learning_fire and controls.fire_button!=JOY_BUTTON_START:
		paused = not paused
		_cancel_fire()

func _physics_process(_delta: float) -> void:
	if keeper_smoke:
		_keeper_smoke_tick()
		return
	var input := controls.sample()
	if smoke:
		input = {"direction":Vector2.ZERO,"fire":false}
		if session.actor.mode=="modal":
			modal_ticks += 1
			if modal_ticks<=12: input.direction = Vector2.UP
			if modal_ticks>16 and modal_ticks<=21: input.fire = true
	if smoke or (focused and not paused and not controls.learning_fire and not controls.wait_for_release):
		var direction := -1 if input.direction==Vector2.ZERO else posmod(roundi(atan2(input.direction.x,-input.direction.y)/(TAU/8.0)),8)
		session.poll(direction,bool(input.fire))
		session.step()
		ticks += 1
		if not trace_path.is_empty(): trace.append(session.state())
		camera_motion.tick(session.movement.fixed_position if kind=="goal-kick" and not session.accepted else session.ball.position_fixed)
		if session.actor.control_counter==(2 if kind=="throw-in" else 1): saw_release = true
	label.text = "%s TEST | %s | team %d%s\n%s" % [kind.to_upper(),"RIGHT" if session.right else "LEFT",session.throwing_team+1," AI" if automatic else "","PAUSED" if paused else "Ball released | R: repeat" if saw_release else "Preparing restart"]
	if not paused and session.actor.mode=="modal" and not session.aim.state.is_empty():
		label.text = "%s | aim %d  loft %d  power %d\nTap fire to take | hold fire + up/down for loft" % [kind.to_upper(),session.aim.state.yaw,session.aim.state.elevation,session.aim.state.power]
	hint.text = "Arrows/stick: aim & power | fire+up/down: loft\nR: repeat  Tab: side  T: team  Y: AI  Esc: play"
	if kind=="corner": hint.text = "Aim/power: stick | fire+up/down: loft | tap fire: take\nR: repeat  Tab: side  B: end  T: team  Y: AI  Esc: play"
	elif kind=="goal-kick": hint.text = "Keeper takes automatically; steer for aftertouch\nR: repeat  Tab: placement  T: end/team  Y: AI  Esc: play"
	if session.normal_play!=null and session.normal_play.actions>0:
		label.text = "%s | NORMAL OUTFIELD PLAY\nSome player actions remain unfinished" % kind.to_upper()
		hint.text = "Arrows/stick: move | fire: trap, shoot or pass\nR: repeat  Tab/T: side/team  Y: restart AI  Esc: play"
	if controls.learning_fire: hint.text = controls.status()
	var panel_y := 210.0 if session.movement.position_pixels().y-camera_motion.position_pixels().y<80.0 else 0.0
	backing.position.y = panel_y
	label.position.y = panel_y+2
	hint.position.y = panel_y+24
	queue_redraw()
	if not shot_path.is_empty() and (session.actor.mode=="modal" or (kind=="throw-in" and automatic and session.actor.mode=="ai_wait" and session.actor.timer<=15) or (kind=="goal-kick" and session.actor.mode=="wait50" and session.actor.delay<=15) or (kind=="corner" and automatic and session.actor.mode=="wait")) and not shot_taken:
		shot_taken = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_path)
	if not shot_path.is_empty() and (session.actor.mode=="animation_wait" if kind=="throw-in" else saw_release) and not release_shot_taken:
		release_shot_taken = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_path.get_basename()+"-release.png")
	if not shot_path.is_empty() and session.normal_play!=null and session.normal_play.actions>100 and not normal_shot_taken:
		normal_shot_taken = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_path.get_basename()+"-normal.png")
	if smoke and ticks>=(450 if kind=="throw-in" else 700):
		if not trace_path.is_empty(): FileAccess.open(trace_path,FileAccess.WRITE).store_string(JSON.stringify(trace))
		if not session.accepted or not saw_release or session.event.mode!="normal_entry":
			push_error(kind+" smoke failed to release and return: "+str(session.state()))
			get_tree().quit(1)
		else:
			print("PASS: %s exercise approach, release, flight and match-event return." % kind)
			get_tree().quit()

func _draw() -> void:
	var camera := camera_motion.position_pixels()
	draw_texture(pitch,Vector2(-224,-112)-camera)
	if session.actor.mode=="modal" and not session.aim.state.is_empty():
		for point in session.aim.preview(session.ball):
			var position := Vector2(point.position)/65536.0-camera+CameraMotion.ball_height_offset(int(point.height))
			draw_circle(position,1.5,Color.WHITE)
	if session.has_method("drawables"):
		var ordered: Array = session.drawables().duplicate()
		ordered.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.movement.fixed_position.y<b.movement.fixed_position.y)
		for row in ordered:
			var selected_movement: OriginalLocomotion = session.movement
			if session.get("normal_play")!=null:
				var controlled := int(session.normal_play.world.controlled[int(session.throwing_team)])
				if controlled>=0: selected_movement = session.roster.rows[controlled].movement
			_draw_actor(row.movement,row.anchor,int(row.team),int(row.role)==0,camera,row.movement==selected_movement)
	else: _draw_actor(session.movement,session.actor.anchor,int(session.throwing_team),kind=="goal-kick",camera,true)
	var ball: OriginalBallMotion = session.ball
	var ball_xy := Vector2(ball.position_fixed)/65536.0-camera
	if ball.height_fixed>65536:
		draw_texture_rect_region(shadow_texture,Rect2(ball_xy-Vector2(8,8)+CameraMotion.shadow_height_offset(ball.height_fixed),Vector2(16,16)),Rect2(0,0,16,16))
	var frame := CameraMotion.ball_frame(ball.height_fixed)
	draw_texture_rect_region(ball_texture,Rect2(ball_xy-Vector2(8,8)+CameraMotion.ball_height_offset(ball.height_fixed),Vector2(16,16)),Rect2(frame*16,0,16,16))

func _draw_actor(movement: OriginalLocomotion, anchor: Vector2i, team: int, keeper: bool, camera: Vector2, selected: bool) -> void:
	var raw: int = movement.pose
	var cell := raw&32767
	var width := 32 if raw&32768 else 16
	var location: Vector2 = movement.position_pixels().floor()-camera
	var texture := players if team==0 else opponents
	if keeper:
		texture = keeper_ball_texture if cell>=720 else keeper_texture
		cell -= 720 if cell>=720 else 560
	elif cell>=140:
		texture = player_actions if team==0 else opponent_actions
		cell -= 140
	draw_texture_rect_region(texture,Rect2(location-Vector2(anchor),Vector2(width,24)),Rect2((cell%20)*16,floori(cell/20.0)*24,width,24))
	if selected: draw_colored_polygon(PackedVector2Array([location+Vector2(-3,-30),location+Vector2(3,-30),location+Vector2(0,-26)]),Color.WHITE)
