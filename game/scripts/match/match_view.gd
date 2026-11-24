extends Node2D
## v2 match view: runs v1's simulation (GoalSimulation) at its fixed tick rate and draws
## every display frame, interpolating sprites and camera between the last two ticks.
## The view is scaled to the window height (the original shows 256 lines) and widened to
## the window's aspect, so widescreen shows more pitch at the sides.
##
## Keys: arrows/WASD + K/Space as in v1, F2 interpolation on/off, -/= zoom, Esc back.
## Test args: --smoke=N (scripted input for N ticks), --shot=<png> (screenshot at tick 60).

const Simulation = preload("res://scripts/simulation.gd")
const CameraMotion = preload("res://scripts/original_camera.gd")
const PlayerInput = preload("res://scripts/player_input.gd")

const ORIGINAL_SIZE := Vector2(320, 256)
const PITCH_OFFSET := Vector2(-224, -112)  # pitch image origin in world pixels (v1 lab)
const H_PITCH_OFFSET := Vector2(-112, -224)  # horizontal pitch images, in turned coordinates
const TELEPORT := 48.0                      # don't interpolate jumps larger than this

var model := Simulation.new(true)
var flow: MatchFlow
var sound: SoundBank
var message_label: Label
var test_shot_at := 0
var test_save_at := 0
var _last_message := ""
var controls := PlayerInput.new()
var camera_motion := CameraMotion.new()

var tex := {}
var prev: Dictionary = {}
var curr: Dictionary = {}
var prev_camera := Vector2.ZERO
var curr_camera := Vector2.ZERO
var interpolate := true
## F3: original look - whole pixels, updated only at the 50 Hz tick, like the Amiga.
var original_look := false
## Horizontal view (H key / Options).
var horizontal := false

## Action replay: the last REPLAY_TICKS draw lists, played back through the same
## interpolation (so slow motion stays smooth). The simulation pauses meanwhile.
const REPLAY_TICKS := 500  # 10 s at 50 Hz
var history: Array = []    # [{list, camera, frame}]
var replaying := false
var replay_pos := 0.0
var replay_speed := 1.0
var replay_label: Label
var replay_text := "REPLAY"  # as the original shows it (text.eng, InGameMessages)
var replay_test_at := 0
var replay_test_done := false
var viewing := false          # playing a saved replay; the simulation never runs
var replay_note := ""
var save_replay_at := 0  # test: save the buffer at this update
var zoom := 1.0
var hud: Label
var pitch: PitchMap
var scoreboard: Label
var home: TeamFile.Team
var away: TeamFile.Team
var smoke_frames := 0
var shot_path := ""
var shot_done := false
var _fps_time := 0.0
var _frames := 0
var _fps := 0.0
var motion_log_path := ""
var motion_log: Array = []


func _ready() -> void:
	# A saved replay chosen on the Replays screen: its teams and pitch decide the textures.
	var saved: Dictionary = ReplayStore.pending
	ReplayStore.pending = {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--watch-replay="):
			saved = ReplayStore.load_file(arg.get_slice("=", 1))
		if arg.begins_with("--save-replay-at="):
			save_replay_at = int(arg.get_slice("=", 1))
	if not saved.is_empty():
		OriginalAssets.select_teams(saved.home, saved.away)
		OriginalAssets.pitch_surface = saved.pitch
	controls.load_settings()
	zoom = float(Settings.get_value("match", "zoom"))
	original_look = bool(Settings.get_value("match", "original_look"))
	interpolate = bool(Settings.get_value("match", "interpolation"))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--smoke="): smoke_frames = int(arg.get_slice("=", 1))
		if arg.begins_with("--shot="): shot_path = arg.get_slice("=", 1)
		if arg == "--no-interpolation": interpolate = false
		if arg == "--original-look": original_look = true
		if arg.begins_with("--test-shot="): test_shot_at = int(arg.get_slice("=", 1))
		if arg.begins_with("--test-save="): test_save_at = int(arg.get_slice("=", 1))
		if arg.begins_with("--replay-at="): replay_test_at = int(arg.get_slice("=", 1))
		if arg.begins_with("--zoom="): zoom = clampf(float(arg.get_slice("=", 1)), 0.5, 4.0)
		if arg.begins_with("--motion-log="): motion_log_path = arg.get_slice("=", 1)
	for key in ["s1a", "s1b", "s2a", "s2b", "ball", "shadow"]:
		tex[key] = OriginalAssets.texture("res://assets/original/%s.png" % key)
	tex["keeper"] = OriginalAssets.texture("res://assets/original/keeper/keeper.png")
	tex["keeperwb"] = OriginalAssets.texture("res://assets/original/keeper/keeperwb.png")
	horizontal = Settings.get_value("match", "view") == "horizontal"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--view="): horizontal = arg.get_slice("=", 1) == "horizontal"
	_load_pitch()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(12, 8)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 4)
	layer.add_child(hud)
	home = OriginalAssets.side_team(0)
	away = OriginalAssets.side_team(1)
	scoreboard = Label.new()
	scoreboard.add_theme_font_override("font", GoalFont.get_font(GoalFont.Style.BIG_SILVER))
	scoreboard.add_theme_font_size_override("font_size", 30)  # 3x the original 10-px font
	scoreboard.add_theme_constant_override("line_spacing", 6)
	scoreboard.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scoreboard.add_theme_color_override("font_outline_color", Color.BLACK)
	scoreboard.add_theme_constant_override("outline_size", 6)
	scoreboard.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	scoreboard.position = Vector2(14, get_viewport_rect().size.y - 76)
	layer.add_child(scoreboard)
	replay_label = Label.new()
	replay_label.add_theme_font_override("font", GoalFont.get_font(GoalFont.Style.BIG_ORANGE))
	replay_label.add_theme_font_size_override("font_size", 40)  # 4x
	replay_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	replay_label.add_theme_color_override("font_outline_color", Color.BLACK)
	replay_label.add_theme_constant_override("outline_size", 8)
	replay_label.visible = false
	layer.add_child(replay_label)
	model.v2_goal_frame = true
	model.v2_home_keeper = true
	flow = MatchFlow.new(OriginalAssets.match_length())
	sound = SoundBank.new()
	add_child(sound)
	message_label = Label.new()
	message_label.add_theme_font_override("font", GoalFont.get_font(GoalFont.Style.BIG_ORANGE))
	message_label.add_theme_font_size_override("font_size", 60)  # 6x
	message_label.add_theme_color_override("font_outline_color", Color.BLACK)
	message_label.add_theme_constant_override("outline_size", 10)
	message_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.add_child(message_label)
	_snapshot()
	prev = curr
	prev_camera = curr_camera
	if not saved.is_empty():
		viewing = true
		history = saved.history
		flow.score = saved.score
		_start_replay(1.0)


func _physics_process(_delta: float) -> void:
	if replaying:
		return
	if replay_test_at > 0 and model.frame == replay_test_at and not replay_test_done:
		replay_test_done = true
		_start_replay(0.25)
		return
	var direction := Vector2.ZERO
	var fire := false
	if smoke_frames > 0:
		direction = Vector2.RIGHT if model.frame < 80 else Vector2.DOWN
		fire = model.frame < 30
	else:
		var physical: Dictionary = controls.sample()
		direction = physical.direction
		fire = physical.fire
		var extra := Settings.extra_keys()  # the player's own key bindings (Options)
		if extra.direction != Vector2.ZERO:
			direction = extra.direction
		fire = fire or extra.fire
	if save_replay_at > 0 and model.frame == save_replay_at:
		save_replay_at = 0
		print("replay saved: ", ReplayStore.save(history, OriginalAssets.side_spec(0), OriginalAssets.side_spec(1),
			OriginalAssets.surface(), flow.score))
	if test_save_at > 0 and model.frame == test_save_at:
		test_save_at = 0
		# Ball driven at the bottom goal with the home keeper in place: he should deal with it.
		model.has_ball = false
		model.ball_motion.position_fixed = Vector2i(470 << 16, 1250 << 16)
		model.ball_motion.height_fixed = 0
		model.ball_motion.velocity_fixed = Vector2i(0, 5 << 16)
	if test_shot_at > 0 and model.frame == test_shot_at:
		test_shot_at = 0  # once: the frame number stands still during pauses
		_test_shot()
	var advance := flow.before_tick(model)
	if advance:
		_apply_pitch()
		model.tick(direction, fire)
		_apply_pitch()
		flow.after_tick(model)
	for request in flow.sounds:
		sound.play(int(request[0]), int(request[1]))
	camera_motion.tick(model.ball_motion.position_fixed)
	prev = curr
	prev_camera = curr_camera
	_snapshot()
	history.append({"list": curr, "camera": curr_camera, "frame": model.frame})
	if history.size() > REPLAY_TICKS:
		history.pop_front()
	if smoke_frames > 0 and flow.message != "" and flow.message != _last_message:
		print("match: %s after %d clock updates, half %d, score %d-%d" % [flow.message,
			flow.duration - int(flow.clock.elapsed_counter), flow.half, flow.score[0], flow.score[1]])
	_last_message = flow.message
	if smoke_frames > 0 and (model.frame >= smoke_frames or flow.finished):
		if motion_log_path != "":
			var f := FileAccess.open(motion_log_path, FileAccess.WRITE)
			f.store_string(JSON.stringify(motion_log))
		get_tree().quit()


func _process(delta: float) -> void:
	if replaying:
		replay_pos += delta * Engine.physics_ticks_per_second * replay_speed
		if replay_pos >= history.size() - 1:
			_stop_replay()
		else:
			replay_label.text = "%s  %s%s" % [replay_text, "" if replay_speed == 1.0 else "x%s" % str(replay_speed), replay_note]
			replay_label.position = Vector2(get_viewport_rect().size.x - replay_label.get_minimum_size().x - 20, 40)
	_frames += 1
	_fps_time += delta
	if _fps_time >= 0.5:
		_fps = _frames / _fps_time
		_frames = 0
		_fps_time = 0.0
	var size := get_viewport_rect().size
	hud.text = "%d fps   sim %d Hz   %s   view %dx%d original px   -/= zoom   H: view   Esc: back" % [
		roundi(_fps), Engine.physics_ticks_per_second,
		"original look: whole pixels at 50 Hz (F3)" if original_look else "smooth: interpolation %s (F2), sub-pixel (F3)" % ("on" if interpolate else "off"),
		roundi(size.x / _scale()), roundi(size.y / _scale())]
	scoreboard.position.y = size.y - scoreboard.get_minimum_size().y - 12
	scoreboard.text = "%s %d - %d %s   %d'   (%s pitch)
%s" % [home.name if home else "?", flow.score[0], flow.score[1],
		away.name if away else "?", flow.minute(), pitch.name if pitch else "?", _controlled_name()]
	if viewing:
		scoreboard.text = "%s %d - %d %s   (%s pitch)" % [home.name if home else "?", flow.score[0], flow.score[1],
			away.name if away else "?", pitch.name if pitch else "?"]
	message_label.text = flow.message
	message_label.visible = flow.message != ""
	if message_label.visible:
		message_label.position = (size - message_label.get_minimum_size()) / 2
	queue_redraw()
	var shot_now := (replaying and replay_pos > 60) if replay_test_at > 0 else model.frame >= 60
	if "--shot-on-message" in OS.get_cmdline_user_args():
		shot_now = flow.message != "" and flow._hold < MatchFlow.HOLD - 110
	if shot_path != "" and not shot_done and shot_now:
		shot_done = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_path)


## Loads the pitch for the current view: v<surface>1 or h<surface>1 (same physics header).
func _load_pitch() -> void:
	var pitch_name := ("h" if horizontal else "v") + OriginalAssets.surface() + "1"
	tex["pitch"] = OriginalAssets.texture("res://assets/original/pitches/%s.png" % pitch_name)
	pitch = PitchMap.decode(OriginalBinary.file(pitch_name + ".pit"))


## Test hook (--test-shot=N): at tick N, fire the ball at the top goal with the keeper moved
## aside, to exercise the original goal-frame and scoring path.
func _test_shot() -> void:
	model.opposing_keeper.movement.fixed_position = Vector2i(300 << 16, 40 << 16)
	model.has_ball = false
	model.ball_motion.position_fixed = Vector2i(440 << 16, 40 << 16)
	model.ball_motion.height_fixed = 0
	model.ball_motion.velocity_fixed = Vector2i(0, -(6 << 16))


## Ball physics come from the displayed pitch's header, as in the original ($9c82 copies
## bounce, friction and bump from the loaded .pit). reset() replaces ball_motion, so reapply.
func _apply_pitch() -> void:
	if pitch and pitch.ok():
		model.ball_motion.bounce_multiplier = pitch.bounce_multiplier
		model.ball_motion.friction_shift = pitch.friction_shift


## Human side's match slots are shirts 1-11 in order (team loader $bb7e), so the
## controlled slot gives the shirt number and name. Score and clock will be added when
## v1 wires its goal-event and match-clock modules into the match flow.
func _controlled_name() -> String:
	if home == null:
		return ""
	var xi := home.lineup()
	# players[] holds roles 1-10 (the keeper, slot 0, is not in it), so slot = index + 1.
	var i: int = model.controlled_index + 1
	if i < 0 or i >= xi.size():
		return ""
	return "%d  %s" % [xi[i].shirt, xi[i].name]


func _input(event: InputEvent) -> void:
	controls.handle_event(event)  # pad selection (v1 GoalPlayerInput)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed:
		return
	match event.keycode:
		KEY_F2:
			interpolate = not interpolate
			Settings.set_value("match", "interpolation", interpolate)
		KEY_H:
			horizontal = not horizontal
			Settings.set_value("match", "view", "horizontal" if horizontal else "vertical")
			_load_pitch()
		KEY_F3:
			original_look = not original_look
			Settings.set_value("match", "original_look", original_look)
		KEY_EQUAL, KEY_KP_ADD:
			zoom = minf(zoom * 1.25, 4.0)
			Settings.set_value("match", "zoom", zoom)
		KEY_MINUS, KEY_KP_SUBTRACT:
			zoom = maxf(zoom / 1.25, 0.5)
			Settings.set_value("match", "zoom", zoom)
		KEY_ENTER, KEY_KP_ENTER: _stop_replay() if replaying else _start_replay(1.0)
		KEY_1: replay_speed = 1.0
		KEY_2: replay_speed = 0.5
		KEY_3: replay_speed = 0.25
		KEY_S:
			if replaying and not viewing:
				ReplayStore.save(history, OriginalAssets.side_spec(0), OriginalAssets.side_spec(1), OriginalAssets.surface(), flow.score)
				replay_note = "  SAVED"
		KEY_ESCAPE:
			if viewing:
				ReplayStore.return_screen = "replays"
				get_tree().change_scene_to_file("res://scenes/main.tscn")
			elif replaying:
				_stop_replay()
			else:
				get_tree().change_scene_to_file("res://scenes/main.tscn")


func _scale() -> float:
	return get_viewport_rect().size.y / ORIGINAL_SIZE.y * zoom


## One tick's draw list: id -> {tex, at (world point), off (screen offset from it), and either
## src (fixed rectangle) or cell + width (player pose, re-pointed in the horizontal view)}.
func _snapshot() -> void:
	var list := {}
	var ordered: Array = model.players.duplicate()
	var enemy_movements: Array = []
	if model.opponents_enabled and not model.practice_mode:
		for actor in model.opponents.actors:
			enemy_movements.append(actor.movement)
			ordered.append(actor.movement)
		ordered.append(model.opposing_keeper.movement)
		ordered.append(model.v2_keeper.movement)
	for actor in ordered:
		var location: Vector2 = actor.position_pixels()
		var id: int = actor.get_instance_id()
		if actor == model.opposing_keeper.movement or actor == model.v2_keeper.movement:
			var keeper: OriginalKeeperActor = model.opposing_keeper if actor == model.opposing_keeper.movement else model.v2_keeper
			var raw: int = keeper.pose
			var with_ball := (raw & 32767) >= 720
			var cell := (raw & 32767) - (720 if with_ball else 560)
			var width := 32 if raw & 32768 else 16
			list[id] = {"tex": "keeperwb" if with_ball else "keeper", "src": Rect2((cell % 20) * 16, (cell / 20) * 24, width, 24),
				"at": location, "off": -Vector2(keeper.anchor)}
			continue
		# Pose cells as in v1 lab ($116e2 standing, $11722 running).
		var cell: int = actor.pose
		var width := 32 if cell & 32768 else 16
		cell &= 32767
		var enemy := enemy_movements.find(actor) >= 0
		var extra := cell >= 140
		if extra:
			cell -= 140
		var anchor := Vector2(8, 21)
		var action_actor: OriginalOutfieldActor = model.opponents.actors[enemy_movements.find(actor)] if enemy else model.player_actors[model.players.find(actor)]
		if action_actor.interruption.animation != "normal":
			anchor = Vector2(action_actor.interruption.anchor)
		elif action_actor.header.active:
			anchor = Vector2(action_actor.header.anchor)
		list[id] = {"tex": ("s2" if enemy else "s1") + ("b" if extra else "a"), "cell": cell, "width": width,
			"turn": not extra, "at": location, "off": -anchor, "marker": actor == model.movement}
	var height: int = model.ball_motion.height_fixed
	if (height >> 16) > 1:
		list["shadow"] = {"tex": "shadow", "src": Rect2(0, 0, 16, 16), "layer": -1,
			"at": model.ball, "off": Vector2(-8, -8) + CameraMotion.shadow_height_offset(height)}
	list["ball"] = {"tex": "ball", "src": Rect2(CameraMotion.ball_frame(height) * 16, 0, 16, 16), "layer": 1,
		"at": model.ball, "off": Vector2(-8, -8) + CameraMotion.ball_height_offset(height)}
	curr = list
	# The camera's fixed-point position keeps its 1/8 easing fraction; the original
	# displays whole pixels (camera_motion.position_pixels()), which original_look restores.
	curr_camera = Vector2(camera_motion.position_fixed) / 65536.0


## Horizontal view: the pitch turned a quarter clockwise, so the human side attacks to the
## right. The horizontal pitch images match world (x, y) -> image (1503 - y, x + 224).
func _world(p: Vector2) -> Vector2:
	return Vector2(1391.0 - p.y, p.x) if horizontal else p


## Standing (0-7) and running (8 + direction*8 + phase) poses turned by two directions.
## Other poses (actions, keepers) keep their facing: an approximation in this view.
static func turn_pose(cell: int) -> int:
	if cell < 8:
		return (cell + 2) % 8
	if cell < 72:
		var d := (cell - 8) >> 3
		return 8 + ((d + 2) % 8) * 8 + ((cell - 8) & 7)
	return cell


func _lerp(a: Vector2, b: Vector2, t: float) -> Vector2:
	if original_look:
		return b.floor()
	if not interpolate or a.distance_to(b) > TELEPORT:
		return b
	return a.lerp(b, t)


## Keeps a wide or zoomed-out view inside the pitch image (centred if it's larger).
func _pitch_offset() -> Vector2:
	return H_PITCH_OFFSET if horizontal else PITCH_OFFSET


func _clamp_view(cam: Vector2, view: Vector2) -> Vector2:
	var size: Vector2 = tex["pitch"].get_size() if tex.get("pitch") else view
	var origin := _pitch_offset()
	for axis in 2:
		var lo: float = origin[axis]
		var hi: float = origin[axis] + size[axis] - view[axis]
		cam[axis] = (lo + hi) / 2.0 if hi < lo else clampf(cam[axis], lo, hi)
	return cam


func _start_replay(speed: float) -> void:
	if history.size() < 2:
		return
	replaying = true
	replay_pos = 0.0
	replay_speed = speed
	replay_label.visible = true


func _stop_replay() -> void:
	if not replaying:
		return
	if viewing:
		if smoke_frames > 0:
			print("replay watched: %d ticks" % history.size())
			get_tree().quit()
		replay_pos = 0.0  # saved replays loop until Esc
		return
	replay_note = ""
	replaying = false
	replay_label.visible = false
	var last: Dictionary = history[history.size() - 1]
	prev = last.list
	curr = last.list
	prev_camera = last.camera
	curr_camera = last.camera


func _draw() -> void:
	var t := Engine.get_physics_interpolation_fraction()
	if replaying:
		var i := mini(int(replay_pos), history.size() - 2)
		prev = history[i].list
		curr = history[i + 1].list
		prev_camera = history[i].camera
		curr_camera = history[i + 1].camera
		t = replay_pos - i
	var s := _scale()
	var view := get_viewport_rect().size / s
	# v1's camera is the top-left of a 320x256 view; keep its centre for wider views.
	var centre := _lerp(prev_camera, curr_camera, t) + ORIGINAL_SIZE / 2
	var cam := _clamp_view(_world(centre) - view / 2, view)
	if original_look:
		cam = cam.floor()
	draw_set_transform(-cam * s, 0.0, Vector2(s, s))
	draw_texture(tex["pitch"], _pitch_offset())
	var placed := []
	for id in curr:
		var e: Dictionary = curr[id]
		var at: Vector2 = _lerp(prev[id].at, e.at, t) if prev.has(id) else e.at
		var p: Vector2 = _world(at) + e.off
		if original_look:
			p = p.floor()
		placed.append([_world(at).y + float(e.get("layer", 0)) * 1e6, e, p])
	placed.sort_custom(func(a, b): return a[0] < b[0])
	for item in placed:
		var e: Dictionary = item[1]
		var p: Vector2 = item[2]
		var src: Rect2 = e.get("src", Rect2())
		if e.has("cell"):
			var cell: int = turn_pose(e.cell) if horizontal and e.turn else e.cell
			src = Rect2((cell % 20) * 16, (cell / 20) * 24, e.width, 24)
		draw_texture_rect_region(tex[e.tex], Rect2(p, src.size), src)
		if e.get("marker", false) and motion_log_path != "":
			motion_log.append([model.frame, p.x - cam.x, p.y - cam.y])
		if e.get("marker", false):
			var m := p + Vector2(8, -6)
			var pts := PackedVector2Array([m + Vector2(-3, -4), m + Vector2(3, -4), m])
			draw_colored_polygon(pts, Color.WHITE)
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color.BLACK, 1.0 / s)
	draw_set_transform(Vector2.ZERO)
