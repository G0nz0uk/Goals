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
const TELEPORT := 48.0                      # don't interpolate jumps larger than this

var model := Simulation.new(true)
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
	controls.load_settings()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--smoke="): smoke_frames = int(arg.get_slice("=", 1))
		if arg.begins_with("--shot="): shot_path = arg.get_slice("=", 1)
		if arg == "--no-interpolation": interpolate = false
		if arg == "--original-look": original_look = true
		if arg.begins_with("--replay-at="): replay_test_at = int(arg.get_slice("=", 1))
		if arg.begins_with("--zoom="): zoom = clampf(float(arg.get_slice("=", 1)), 0.5, 4.0)
		if arg.begins_with("--motion-log="): motion_log_path = arg.get_slice("=", 1)
	for key in ["s1a", "s1b", "s2a", "s2b", "ball", "shadow"]:
		tex[key] = OriginalAssets.texture("res://assets/original/%s.png" % key)
	tex["keeper"] = OriginalAssets.texture("res://assets/original/keeper/keeper.png")
	tex["keeperwb"] = OriginalAssets.texture("res://assets/original/keeper/keeperwb.png")
	var pitch_name := OriginalAssets.pitch_file()
	tex["pitch"] = OriginalAssets.texture("res://assets/original/pitches/%s.png" % pitch_name)
	pitch = PitchMap.decode(OriginalBinary.file(pitch_name + ".pit"))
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
	_snapshot()
	prev = curr
	prev_camera = curr_camera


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
	_apply_pitch()
	model.tick(direction, fire)
	_apply_pitch()
	camera_motion.tick(model.ball_motion.position_fixed)
	prev = curr
	prev_camera = curr_camera
	_snapshot()
	history.append({"list": curr, "camera": curr_camera, "frame": model.frame})
	if history.size() > REPLAY_TICKS:
		history.pop_front()
	if smoke_frames > 0 and model.frame >= smoke_frames:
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
			replay_label.text = "%s  %s" % [replay_text, "" if replay_speed == 1.0 else "x%s" % str(replay_speed)]
			replay_label.position = Vector2(get_viewport_rect().size.x - replay_label.get_minimum_size().x - 20, 40)
	_frames += 1
	_fps_time += delta
	if _fps_time >= 0.5:
		_fps = _frames / _fps_time
		_frames = 0
		_fps_time = 0.0
	var size := get_viewport_rect().size
	hud.text = "%d fps   sim %d Hz   %s   view %dx%d original px   -/= zoom   Esc: back" % [
		roundi(_fps), Engine.physics_ticks_per_second,
		"original look: whole pixels at 50 Hz (F3)" if original_look else "smooth: interpolation %s (F2), sub-pixel (F3)" % ("on" if interpolate else "off"),
		roundi(size.x / _scale()), roundi(size.y / _scale())]
	scoreboard.position.y = size.y - scoreboard.get_minimum_size().y - 12
	scoreboard.text = "%s  v  %s   (%s pitch)
%s" % [home.name if home else "?", away.name if away else "?",
		pitch.name if pitch else "?", _controlled_name()]
	queue_redraw()
	var shot_now := (replaying and replay_pos > 60) if replay_test_at > 0 else model.frame >= 60
	if shot_path != "" and not shot_done and shot_now:
		shot_done = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_path)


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
	var i: int = model.controlled_index
	if i < 0 or i >= xi.size():
		return ""
	return "%d  %s" % [xi[i].shirt, xi[i].name]


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed:
		return
	match event.keycode:
		KEY_F2: interpolate = not interpolate
		KEY_F3: original_look = not original_look
		KEY_EQUAL, KEY_KP_ADD: zoom = minf(zoom * 1.25, 4.0)
		KEY_MINUS, KEY_KP_SUBTRACT: zoom = maxf(zoom / 1.25, 0.5)
		KEY_ENTER, KEY_KP_ENTER: _stop_replay() if replaying else _start_replay(1.0)
		KEY_1: replay_speed = 1.0
		KEY_2: replay_speed = 0.5
		KEY_3: replay_speed = 0.25
		KEY_ESCAPE: _stop_replay() if replaying else get_tree().change_scene_to_file("res://scenes/main.tscn")


func _scale() -> float:
	return get_viewport_rect().size.y / ORIGINAL_SIZE.y * zoom


## One tick's draw list: id -> {tex, src, pos (world px, top-left), y (sort)}.
func _snapshot() -> void:
	var list := {}
	var ordered: Array = model.players.duplicate()
	var enemy_movements: Array = []
	if model.opponents_enabled and not model.practice_mode:
		for actor in model.opponents.actors:
			enemy_movements.append(actor.movement)
			ordered.append(actor.movement)
		ordered.append(model.opposing_keeper.movement)
	for actor in ordered:
		var location: Vector2 = actor.position_pixels()
		var id: int = actor.get_instance_id()
		if actor == model.opposing_keeper.movement:
			var raw: int = model.opposing_keeper.pose
			var with_ball := (raw & 32767) >= 720
			var cell := (raw & 32767) - (720 if with_ball else 560)
			var width := 32 if raw & 32768 else 16
			list[id] = {"tex": "keeperwb" if with_ball else "keeper", "src": Rect2((cell % 20) * 16, (cell / 20) * 24, width, 24),
				"pos": location - Vector2(model.opposing_keeper.anchor), "y": location.y}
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
		list[id] = {"tex": ("s2" if enemy else "s1") + ("b" if extra else "a"),
			"src": Rect2((cell % 20) * 16, floori(cell / 20.0) * 24, width, 24), "pos": location - anchor, "y": location.y,
			"marker": actor == model.movement}
	var height: int = model.ball_motion.height_fixed
	if (height >> 16) > 1:
		list["shadow"] = {"tex": "shadow", "src": Rect2(0, 0, 16, 16), "y": -1e9,
			"pos": model.ball - Vector2(8, 8) + CameraMotion.shadow_height_offset(height)}
	list["ball"] = {"tex": "ball", "src": Rect2(CameraMotion.ball_frame(height) * 16, 0, 16, 16), "y": 1e9,
		"pos": model.ball - Vector2(8, 8) + CameraMotion.ball_height_offset(height)}
	curr = list
	# The camera's fixed-point position keeps its 1/8 easing fraction; the original
	# displays whole pixels (camera_motion.position_pixels()), which original_look restores.
	curr_camera = Vector2(camera_motion.position_fixed) / 65536.0


func _lerp(a: Vector2, b: Vector2, t: float) -> Vector2:
	if original_look:
		return b.floor()
	if not interpolate or a.distance_to(b) > TELEPORT:
		return b
	return a.lerp(b, t)


## Keeps a wide or zoomed-out view inside the pitch image (centred if it's larger).
func _clamp_view(cam: Vector2, view: Vector2) -> Vector2:
	var size: Vector2 = tex["pitch"].get_size() if tex.get("pitch") else view
	for axis in 2:
		var lo: float = PITCH_OFFSET[axis]
		var hi: float = PITCH_OFFSET[axis] + size[axis] - view[axis]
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
	var cam := _lerp(prev_camera, curr_camera, t) + ORIGINAL_SIZE / 2 - view / 2
	cam = _clamp_view(cam, view)
	if original_look:
		cam = cam.floor()
	draw_set_transform(-cam * s, 0.0, Vector2(s, s))
	draw_texture(tex["pitch"], PITCH_OFFSET)
	var items := curr.keys()
	items.sort_custom(func(a, b): return curr[a].y < curr[b].y)
	for id in items:
		var e: Dictionary = curr[id]
		var p: Vector2 = _lerp(prev[id].pos, e.pos, t) if prev.has(id) else e.pos
		draw_texture_rect_region(tex[e.tex], Rect2(p, e.src.size), e.src)
		if e.get("marker", false) and motion_log_path != "":
			motion_log.append([model.frame, p.x - cam.x, p.y - cam.y])
		if e.get("marker", false):
			var m := p + Vector2(8, -6)
			var pts := PackedVector2Array([m + Vector2(-3, -4), m + Vector2(3, -4), m])
			draw_colored_polygon(pts, Color.WHITE)
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color.BLACK, 1.0 / s)
	draw_set_transform(Vector2.ZERO)
