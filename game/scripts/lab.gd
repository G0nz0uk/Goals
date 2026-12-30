extends Node2D
## Original graphics and recovered movement/ball routines; match state machine WIP.
const Simulation = preload("res://scripts/simulation.gd")
const CameraMotion = preload("res://scripts/original_camera.gd")
const PlayerInput = preload("res://scripts/player_input.gd")
const BallSpin = preload("res://scripts/ball_spin_preview.gd")
var ball_spin := BallSpin.new()
var show_ball_spin := true # Owner-requested visual trial; V restores original pixels.
var controls := PlayerInput.new()
var control_label: Label
var hint_label: Label
var help_panel: Control
var compact_label: Label
var show_help := false
var focused := true
var model := Simulation.new(true)
var player_texture: Texture2D = OriginalAssets.texture("res://assets/original/s1a.png")
var player_extra_texture: Texture2D = OriginalAssets.texture("res://assets/original/s1b.png")
var opponent_texture: Texture2D = OriginalAssets.texture("res://assets/original/s2a.png")
var opponent_extra_texture: Texture2D = OriginalAssets.texture("res://assets/original/s2b.png")
var ball_texture: Texture2D = OriginalAssets.texture("res://assets/original/ball.png")
var ball_shadow_texture: Texture2D = OriginalAssets.texture("res://assets/original/shadow.png")
var pitch_texture: Texture2D = OriginalAssets.texture("res://assets/original/pitches/vnorm1.png")
var keeper_texture: Texture2D = OriginalAssets.texture("res://assets/original/keeper/keeper.png")
var keeper_ball_texture: Texture2D = OriginalAssets.texture("res://assets/original/keeper/keeperwb.png")
var camera := Vector2.ZERO
var camera_motion := CameraMotion.new()
var atlas_frame := 0
var atlas_view := false
var paused := false
var smoke_frames := 0
var shot_path := ""
var trace_path := ""
var trace: Array = []
var input_script: Array = []
var input_index := 0
var input_remaining := 0
var move_direction := Vector2.ZERO
var fire_now := false
var shot_done := false
var keeper_smoke := false
var control_debug := false # Detailed investigation overlay is opt-in with F3.
var diagnostic_panel: ColorRect
var diagnostic_label: Label
var sampled_direction := Vector2.ZERO
var applied_direction := Vector2.ZERO
var active_movement_delta := Vector2.ZERO
var advanced_this_tick := false
var last_key_event := "none"
var diagnostic_trace_path := ""
var diagnostic_trace: Array = []
static var restart_argument_consumed := false

func _ready() -> void:
	var restart_scene := ""
	for arg in OS.get_cmdline_user_args():
		if arg in ["--restart-test","--restart-smoke","--keeper-distribution-smoke"]: restart_scene = "res://v1/throw_in_test.tscn"
		elif arg in ["--corner-test","--corner-smoke"]: restart_scene = "res://v1/corner_test.tscn"
		elif arg in ["--goal-kick-test","--goal-kick-smoke"]: restart_scene = "res://v1/goal_kick_test.tscn"
		elif arg in ["--control-test","--control-smoke"]: restart_scene = "res://v1/controlled_ball_test.tscn"
	if not restart_argument_consumed and not restart_scene.is_empty():
		restart_argument_consumed = true
		set_physics_process(false)
		get_tree().call_deferred("change_scene_to_file",restart_scene)
		return
	controls.load_settings()
	Input.joy_connection_changed.connect(_controller_connection)
	for arg in OS.get_cmdline_user_args():
		if arg == "--practice": model.set_practice_mode(true)
		if arg.begins_with("--control-debug-trace="): diagnostic_trace_path = arg.trim_prefix("--control-debug-trace=")
		if arg == "--keeper-smoke": keeper_smoke = true
		if arg.begins_with("--smoke="): smoke_frames = int(arg.get_slice("=", 1))
		if arg.begins_with("--shot="): shot_path = arg.get_slice("=", 1)
		if arg.begins_with("--trace="): trace_path = arg.get_slice("=", 1)
		if arg.begins_with("--input="):
			input_script = JSON.parse_string(FileAccess.get_file_as_string(arg.get_slice("=", 1)))
	if keeper_smoke:
		model.movement.fixed_position = Vector2i(456 << 16,110 << 16)
		model.movement.direction = 0
		model.player = Vector2(456,110)
		model.ball = Vector2(456,100)
		camera_motion.position_fixed = Vector2i((456-160) << 16,-(48 << 16))
	var hud := CanvasLayer.new()
	add_child(hud)
	help_panel = Control.new()
	help_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(help_panel)
	var bar := ColorRect.new()
	bar.color = Color(0.025, 0.04, 0.035, 0.95)
	bar.size = Vector2(320, 52)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help_panel.add_child(bar)
	var label := Label.new()
	label.position = Vector2(6, 2)
	label.add_theme_font_size_override("font_size", 8)
	label.text = "GOAL! v1 | opposing outfield AI; aerial/rules WIP\nWASD / arrows | K / fire: shoot, hold/pass, reverse/chip"
	help_panel.add_child(label)
	control_label = Label.new()
	control_label.position = Vector2(6,28)
	control_label.add_theme_font_size_override("font_size",8)
	help_panel.add_child(control_label)
	hint_label = Label.new()
	hint_label.position = Vector2(6,40)
	hint_label.add_theme_font_size_override("font_size",8)
	hint_label.text = "After kick: bend/lift/dip | F9: possession practice"
	help_panel.add_child(hint_label)
	compact_label = Label.new()
	compact_label.position = Vector2(3,2)
	compact_label.add_theme_font_size_override("font_size",5)
	compact_label.add_theme_color_override("font_color",Color(0.85,0.9,0.85,0.85))
	compact_label.add_theme_color_override("font_outline_color",Color.BLACK)
	compact_label.add_theme_constant_override("outline_size",2)
	compact_label.text = "WASD/arrows  K/Space: fire  F1: help"
	compact_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(compact_label)
	diagnostic_panel = ColorRect.new()
	diagnostic_panel.position = Vector2(0,52)
	diagnostic_panel.size = Vector2(320,57)
	diagnostic_panel.color = Color(0.01,0.02,0.01,0.86)
	diagnostic_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(diagnostic_panel)
	diagnostic_label = Label.new()
	diagnostic_label.position = Vector2(4,54)
	diagnostic_label.add_theme_font_size_override("font_size",7)
	diagnostic_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(diagnostic_label)
	diagnostic_panel.visible = false
	diagnostic_label.visible = false
	_update_hud()
	queue_redraw()

func _update_hud() -> void:
	help_panel.visible = show_help or paused or controls.learning_fire
	compact_label.visible = not help_panel.visible
	compact_label.text = ("PRACTICE  " if model.practice_mode else "")+"Fire: K/Space  F5/6/7: restarts  F9: possession  F1: help"

func _input(event: InputEvent) -> void:
	if event is InputEventKey: last_key_event = "%s %s" % [OS.get_keycode_string(event.physical_keycode),"down" if event.pressed else "up"]
	if not focused or smoke_frames > 0 or not input_script.is_empty():
		return
	controls.handle_event(event)
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START and not controls.learning_fire and not controls.wait_for_release and controls.fire_button != JOY_BUTTON_START:
		paused = not paused
		model.cancel_held_input()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused = false
		model.cancel_held_input()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = true
		controls.wait_for_release = true

func _controller_connection(device: int, connected: bool) -> void:
	if not connected and controls.device == device:
		paused = true
		model.cancel_held_input()
		controls.device = -1

func _unhandled_key_input(event: InputEvent) -> void:
	if smoke_frames > 0 or not input_script.is_empty():
		return
	if not event.is_pressed() or event.is_echo(): return
	if event.keycode == KEY_F5:
		get_tree().change_scene_to_file("res://v1/throw_in_test.tscn")
		return
	if event.keycode == KEY_F6:
		get_tree().change_scene_to_file("res://v1/corner_test.tscn")
		return
	if event.keycode == KEY_F7:
		get_tree().change_scene_to_file("res://v1/goal_kick_test.tscn")
		return
	if event.keycode == KEY_F9:
		get_tree().change_scene_to_file("res://v1/controlled_ball_test.tscn")
		return
	if event.keycode == KEY_R:
		model.reset()
		ball_spin.reset()
		camera_motion = CameraMotion.new()
	if event.keycode == KEY_F2:
		controls.learning_fire = true
		model.cancel_held_input()
	if event.keycode == KEY_ESCAPE and controls.learning_fire:
		controls.learning_fire = false
		controls.wait_for_release = true
	if event.keycode == KEY_TAB: atlas_view = not atlas_view
	if event.keycode == KEY_F1: show_help = not show_help
	if event.keycode == KEY_F4: model.set_practice_mode(not model.practice_mode)
	if event.keycode == KEY_F3: control_debug = not control_debug
	if event.keycode == KEY_V:
		show_ball_spin = not show_ball_spin
		hint_label.text = "After kick: bend/lift/dip | V: spin test " + ("ON" if show_ball_spin else "OFF")
	if event.keycode == KEY_P:
		paused = not paused
		model.cancel_held_input()
	if event.keycode == KEY_BRACKETRIGHT: atlas_frame = (atlas_frame + 1) % 140
	if event.keycode == KEY_BRACKETLEFT: atlas_frame = posmod(atlas_frame - 1, 140)
	queue_redraw()

func _physics_process(_delta: float) -> void:
	var physical := controls.sample()
	sampled_direction = physical.direction
	applied_direction = Vector2.ZERO
	active_movement_delta = Vector2.ZERO
	advanced_this_tick = false
	var direction: Vector2 = physical.direction
	var fire: bool = physical.fire
	control_label.text = controls.status()
	if paused:
		control_label.text = "PAUSED | P / Start: resume | " + controls.status().left(40)
	_update_hud()
	var scripted := not input_script.is_empty() or smoke_frames > 0
	if not input_script.is_empty():
		if input_remaining == 0:
			if input_index >= input_script.size():
				_finish()
				return
			var step: Array = input_script[input_index]
			input_remaining = int(step[0])
			move_direction = Vector2(step[1], step[2])
			fire_now = bool(step[3])
			input_index += 1
		input_remaining -= 1
		direction = move_direction
		fire = fire_now
	elif smoke_frames > 0:
		if keeper_smoke:
			direction = Vector2.UP if model.frame == 0 else Vector2.ZERO
			fire = model.frame == 0
		else:
			direction = Vector2.RIGHT if model.frame < 80 else Vector2.DOWN
			fire = model.frame < 30
	if not paused and not atlas_view and (scripted or (focused and not controls.learning_fire and not controls.wait_for_release)):
		var previous_positions: Array = []
		for actor in model.players: previous_positions.append(actor.fixed_position)
		var previous_ball := model.ball
		var previous_kick := model.last_kick_frame
		model.tick(direction, fire)
		advanced_this_tick = true
		applied_direction = direction
		active_movement_delta = Vector2(model.movement.fixed_position-Vector2i(previous_positions[model.controlled_index]))/65536.0
		ball_spin.advance(model.ball-previous_ball,model.ball_motion.height_fixed,model.ball_motion.velocity_fixed,
			model.opposing_keeper.holds_ball(),model.last_kick_frame != previous_kick,model.aftertouch)
		camera_motion.tick(model.ball_motion.position_fixed)
		if not trace_path.is_empty(): trace.append(model.state())
	camera = camera_motion.position_pixels()
	_update_control_debug(scripted)
	queue_redraw()
	if not shot_path.is_empty() and model.frame >= 60 and not shot_done:
		shot_done = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_path)
	if smoke_frames > 0 and model.frame >= smoke_frames: _finish()

func _finish() -> void:
	if not trace_path.is_empty():
		FileAccess.open(trace_path, FileAccess.WRITE).store_string(JSON.stringify(trace))
	get_tree().quit()

func control_diagnostics(scripted: bool = false) -> Dictionary:
	var assigned := model.controlled_index >= 0 and model.controlled_index < model.players.size() and model.movement != null
	var world := model.movement.position_pixels() if assigned else Vector2.ZERO
	var screen := world-camera
	var nearest := -1
	var distance := INF
	for index in range(model.players.size()):
		var candidate: float = model.players[index].position_pixels().distance_to(model.ball)
		if candidate < distance:
			nearest = index
			distance = candidate
	var gate := "RUN" if advanced_this_tick else ("PAUSED" if paused else ("ATLAS" if atlas_view else ("FOCUS" if not focused else ("BINDING" if controls.learning_fire else ("FIRE RELEASE" if controls.wait_for_release else "IDLE")))))
	if scripted and advanced_this_tick: gate = "SCRIPT"
	return {"frame":model.frame,"active_player_id":model.controlled_index+1,"active_player_index":model.controlled_index,"team":1,
		"assigned":assigned,"pointer_matches":assigned and model.movement == model.players[model.controlled_index],
		"world":[world.x,world.y],"screen":[screen.x,screen.y],"inside_viewport":assigned and get_viewport_rect().has_point(screen),
		"camera":[camera.x,camera.y],"ball":[model.ball.x,model.ball.y],"nearest_player_id":nearest+1,"nearest_distance":distance,
		"keyboard":[controls.last_keyboard_direction.x,controls.last_keyboard_direction.y],"sampled_input":[sampled_direction.x,sampled_direction.y],
		"applied_input":[applied_direction.x,applied_direction.y],"movement_delta":[active_movement_delta.x,active_movement_delta.y],
		"input_received":sampled_direction != Vector2.ZERO,"tick_advanced":advanced_this_tick,"gate":gate,"key_event":last_key_event,
		"facing":model.movement.direction if assigned else -1,"pose":model.pose,"turn_delay":model.movement.turn_delay if assigned else 0,
		"fire":controls.last_raw_fire,"held_ball":model.trapped,
		"speed":model.movement.speed_fixed>>16 if assigned else 0,"switch_reason":model.control_switch_reason}

func _update_control_debug(scripted: bool) -> void:
	var data := control_diagnostics(scripted)
	# Keep the temporary panel away from the active player while testing.
	var panel_y := 52.0 if float(data.screen[1]) >= 180.0 else 198.0
	diagnostic_panel.position.y = panel_y
	diagnostic_label.position.y = panel_y+2.0
	diagnostic_panel.visible = control_debug
	diagnostic_label.visible = control_debug
	var headings := ["N","NE","E","SE","S","SW","W","NW"]
	var heading: String = headings[data.facing] if data.facing >= 0 else "none"
	diagnostic_label.text = "F3 P%d T%d assigned:%s in view:%s facing:%s pose:%d\nworld %.1f,%.1f screen %.1f,%.1f\nkeys %s sampled %s applied %s\nfire:%s hold:%s turn:%d speed:%d gate:%s\nnearest P%d %.1fpx | %s" % [
		data.active_player_id,data.team,data.assigned,data.inside_viewport,heading,data.pose,
		data.world[0],data.world[1],data.screen[0],data.screen[1],data.keyboard,data.sampled_input,data.applied_input,
		data.fire,data.held_ball,data.turn_delay,data.speed,data.gate,data.nearest_player_id,data.nearest_distance,data.switch_reason]
	if not diagnostic_trace_path.is_empty(): diagnostic_trace.append(data)

func _exit_tree() -> void:
	if not diagnostic_trace_path.is_empty(): FileAccess.open(diagnostic_trace_path,FileAccess.WRITE).store_string(JSON.stringify(diagnostic_trace))

func _draw() -> void:
	if atlas_view:
		draw_texture(player_texture, Vector2(0, 40))
		draw_rect(Rect2(Vector2((atlas_frame % 20) * 16, 40 + floori(atlas_frame / 20.0) * 24), Vector2(16, 24)), Color.YELLOW, false)
		return
	draw_texture(pitch_texture, Vector2(-224, -112) - camera)
	var ordered: Array = model.players.duplicate()
	var enemy_movements: Array = []
	if model.opponents_enabled:
		for actor in model.opponents.actors:
			enemy_movements.append(actor.movement)
			ordered.append(actor.movement)
	if model.practice_mode:
		ordered = model.players.duplicate()
		enemy_movements.clear()
	else:
		ordered.append(model.opposing_keeper.movement)
	ordered.sort_custom(func(a, b): return a.fixed_position.y < b.fixed_position.y)
	for actor in ordered:
		var location: Vector2 = actor.position_pixels().floor()
		if actor == model.opposing_keeper.movement:
			var raw: int = model.opposing_keeper.pose
			var cell := (raw & 32767) - (720 if (raw & 32767) >= 720 else 560)
			var width := 32 if raw & 32768 else 16
			var texture := keeper_ball_texture if (raw & 32767) >= 720 else keeper_texture
			draw_texture_rect_region(texture,Rect2(location-camera-Vector2(model.opposing_keeper.anchor),Vector2(width,24)),
				Rect2(Vector2((cell%20)*16,(cell/20)*24),Vector2(width,24)))
			continue
		# $116e2 standing direction; $11722 running direction and eight-step cycle.
		var cell: int = actor.pose
		var width := 32 if cell & 32768 else 16
		cell &= 32767
		var enemy_index := enemy_movements.find(actor)
		var extra := cell >= 140
		if extra: cell -= 140
		var texture := (opponent_extra_texture if extra else opponent_texture) if enemy_index >= 0 else (player_extra_texture if extra else player_texture)
		var anchor := Vector2(8,21)
		var action_actor: OriginalOutfieldActor = model.opponents.actors[enemy_index] if enemy_index >= 0 else model.player_actors[model.players.find(actor)]
		if action_actor.interruption.animation != "normal": anchor = Vector2(action_actor.interruption.anchor)
		elif action_actor.header.active: anchor = Vector2(action_actor.header.anchor)
		draw_texture_rect_region(texture,Rect2(location-camera-anchor,Vector2(width,24)),Rect2((cell%20)*16,floori(cell/20.0)*24,width,24))
		if actor == model.movement:
			var marker := location-camera-Vector2(0,27)
			var points := PackedVector2Array([marker+Vector2(-3,-4),marker+Vector2(3,-4),marker])
			draw_colored_polygon(points,Color.WHITE)
			draw_polyline(PackedVector2Array([points[0],points[1],points[2],points[0]]),Color.BLACK,1.0)
	var ball_height: int = model.ball_motion.height_fixed >> 16
	if ball_height > 1:
		draw_texture_rect_region(ball_shadow_texture,Rect2(model.ball.floor()-camera-Vector2(8,8)+CameraMotion.shadow_height_offset(model.ball_motion.height_fixed),Vector2(16,16)),Rect2(0,0,16,16))
	var ball_frame := CameraMotion.ball_frame(model.ball_motion.height_fixed)
	var display_texture := ball_spin.render(ball_frame) if show_ball_spin else ball_texture
	var source_frame := 0 if show_ball_spin else ball_frame
	draw_texture_rect_region(display_texture, Rect2(model.ball.floor() - camera - Vector2(8, 8) + CameraMotion.ball_height_offset(model.ball_motion.height_fixed), Vector2(16, 16)), Rect2(source_frame*16, 0, 16, 16))
