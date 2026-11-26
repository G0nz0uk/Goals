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
const MatchScreen = preload("res://scripts/ui/amiga/match_screen.gd")
const MatchReport = preload("res://scripts/ui/amiga/match_report.gd")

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
var test_out_at := 0
var _last_message := ""
var _last_state := -1
var _state_ticks := 0
var _break_layer: CanvasLayer     # half-time / full-time match screen and report
var controls := PlayerInput.new()
var camera_motion := CameraMotion.new()

var tex := {}
var prev: Dictionary = {}
var curr: Dictionary = {}
var prev_camera := Vector2.ZERO
var curr_camera := Vector2.ZERO
var interpolate := true
var show_debug := false  # F1: frame rate and view details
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
var replay_end := -1       # last history index to show (-1: to the end)
var _replay_after_snapshot := false
var replay_speed := 1.0
var replay_label: Label
var replay_text := "REPLAY"  # as the original shows it (text.eng, InGameMessages)
var replay_test_at := 0
var replay_test_done := false
var viewing := false          # playing a saved replay; the simulation never runs
var replay_note := ""
var save_replay_at := 0  # test: save the buffer at this update
var zoom := 1.0
var auto_zoom := 1.0              # eased factor: 0.5 for goal kicks and penalties (_auto_zoom)
var hud: Label
var pitch: PitchMap
var scoreboard: Label
var home: TeamFile.Team
var away: TeamFile.Team
var smoke_frames := 0
var shot_path := ""
var test_corner_at := 0
## Test: --test-restart=kind,team,x,y[,fouler_side] sets that restart up at tick 120.
var test_restart := ""
var shot_done := false
var _fps_time := 0.0
var _frames := 0
var _fps := 0.0
var varied_looks := false
## v2 test (owner, 26 Nov): a chip button, L or pad B. It plays the original's own chip gesture
## for you (stick one way, then straight to the opposite way, without fire: simulation.gd
## chip_direction, within 20 px of a low ball), so the simulation is unchanged and replays
## record it as ordinary stick input.
var _chip_pending := false
var _chip_step := 0
var _chip_dir := 0
var _hair_masks := {}     # sheet name -> [Looks.hair_mask, Looks.eye_mask]
var _looks := {}          # movement instance id -> Vector4i look (Looks.look_for)
var _worst_ms := 0.0      # slowest frame in the last half second (stutter), for the fps readout
var _worst_now := 0.0
var _shown_worst := 0.0
var _toast := ""          # a short notice in the top-right corner (radar size)
var _toast_time := 0.0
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
		if arg.begins_with("--test-out="): test_out_at = int(arg.get_slice("=", 1))
		if arg.begins_with("--test-corner="): test_corner_at = int(arg.get_slice("=", 1))
		if arg.begins_with("--test-restart="): test_restart = arg.get_slice("=", 1)
		if arg.begins_with("--replay-at="): replay_test_at = int(arg.get_slice("=", 1))
		if arg.begins_with("--zoom="): zoom = clampf(float(arg.get_slice("=", 1)), 0.5, 4.0)
		if arg.begins_with("--motion-log="): motion_log_path = arg.get_slice("=", 1)
	for key in ["s1a", "s1b", "s2a", "s2b", "ball", "shadow"]:
		tex[key] = OriginalAssets.texture("res://assets/original/%s.png" % key)
	tex["keeper"] = OriginalAssets.texture("res://assets/original/keeper/keeper.png")
	tex["keeperwb"] = OriginalAssets.texture("res://assets/original/keeper/keeperwb.png")
	var args := OS.get_cmdline_user_args()  # screenshots: --gloves, --varied-looks
	if Settings.get_value("match", "keeper_gloves") or "--gloves" in args:  # v2 option (Looks)
		for key in ["keeper", "keeperwb"]:
			if tex[key]:
				tex[key] = ImageTexture.create_from_image(Looks.gloves(tex[key].get_image()))
	varied_looks = bool(Settings.get_value("match", "varied_looks")) or "--varied-looks" in args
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
	# Toss: from the match screen, else random; --toss=0/1 fixes the winner, and scripted runs default to the
	# computer winning (so the human side kicks off) to keep tests repeatable.
	var toss := 1 if smoke_frames > 0 else OriginalAssets.toss_winner
	OriginalAssets.toss_winner = -1  # the match screen's toss counts for this match only
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--toss="): toss = int(arg.get_slice("=", 1))
	# The match screen's referee and wind (Options: "Referee and wind affect play").
	if Settings.get_value("match", "conditions_in_play") and smoke_frames == 0:
		flow.wind = OriginalAssets.match_wind
		var refs := Referees.decode(OriginalBinary.file("master.dex"))
		if OriginalAssets.match_referee >= 0 and OriginalAssets.match_referee < refs.size():
			flow.referee = refs[OriginalAssets.match_referee].values
	# Slide tackles and the referee (v2_slide.gd); the match referee's foul threshold.
	model.v2_slide.enabled = true
	model.v2_ai_slide.enabled = true  # computer slides (v2_ai_slide.gd)
	model.v2_dribble = true  # the original owner dribble ($1ac52/$1af68)
	model.v2_nearest_control = Settings.get_value("match", "control") == "nearest"  # v2 option
	model.v2_release_fire = true  # the original's fire-on-release ball control ($1aeba)
	if flow.referee.size() == 4:
		model.v2_slide.referee_threshold = int(flow.referee[0])
	for side in 2:
		var t := OriginalAssets.side_team(side)
		flow.player_names[side] = t.lineup().map(func(p): return p.name.to_upper()) if t else []
	# The original Options screen's Replays row: auto / auto save / off. Smoke tests skip it
	# unless --goal-replay.
	flow.auto_replay = Settings.get_value("match", "replays") != "off" and (smoke_frames == 0 or "--goal-replay" in OS.get_cmdline_user_args())
	flow.walk_out = (smoke_frames == 0 or "--shot-on-walkout" in OS.get_cmdline_user_args()) and saved.is_empty() and Settings.get_value("match", "walk_out")
	flow.start(model, toss)
	for request in flow.sounds:
		sound.play(int(request[0]), int(request[1]))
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
	# In play, half time and full time open the original's match screen (scripted runs don't).
	flow.hold_for_screen = smoke_frames == 0 and not viewing
	flow.scripted = smoke_frames > 0 and not "--human-set-pieces" in OS.get_cmdline_user_args()


## HALF TIME / FULL TIME: the match screen with CONTINUE / MATCH REPORT / QUIT (session 4
## frame 10800). Half time waits for CONTINUE. Full time has no QUIT and CONTINUE goes to the
## main menu (session 6 frames 12232-12238). A league match goes back to the league table
## instead (v2: the original's league full time isn't recorded). Escape at full time does the
## same as CONTINUE.
func _open_break_screen() -> void:
	_break_layer = CanvasLayer.new()
	_break_layer.layer = 10
	add_child(_break_layer)
	var screen := MatchScreen.new()
	screen.backdrop = _overlay_backdrop()
	screen.state = MatchScreen.State.BREAK
	screen.score = flow.score.duplicate()
	screen.break_text = flow.message if flow.message != "" else "HALF TIME"
	var full := flow.state == MatchFlow.State.FULL_TIME
	screen.full_time = full
	_break_layer.add_child(screen)
	screen.resume.connect(func():
		if full:
			_leave(_record_league() if OriginalAssets.league_fixture >= 0 else "title")
		else:
			flow.resume_after_screen()
			_break_layer.queue_free()
			_break_layer = null)
	screen.quit.connect(func():
		if full:
			_leave(_record_league() if OriginalAssets.league_fixture >= 0 else "title")
			return
		OriginalAssets.league_fixture = -1
		_leave("title"))
	screen.report.connect(func():
		var report := MatchReport.new()
		report.backdrop = _overlay_backdrop()
		report.names = flow.names.duplicate()
		report.score = flow.score.duplicate()
		report.stats = flow.report_stats()
		report.scorers = [flow.scorers_text(0), flow.scorers_text(1)]
		_break_layer.add_child(report)
		report.done.connect(func():
			report.queue_free()
			screen.grab_focus()))


## v2: the screens that open over a match let it show through (owner's request; the original
## replaces the display with a black screen). Settings match/overlay_alpha: 1.0 = black.
func _overlay_backdrop() -> Color:
	return Color(0, 0, 0, clampf(float(Settings.get_value("match", "overlay_alpha")), 0.0, 1.0))


## Full time in a league match: the score goes into the league (home, away as the fixture
## has them); returns the screen to go back to.
func _record_league() -> String:
	var l := League.load_from()
	var i := OriginalAssets.league_fixture
	OriginalAssets.league_fixture = -1
	if l and i >= 0 and i < l.fixtures.size():
		var s: Array = flow.score
		if OriginalAssets.league_swapped:
			l.record(i, int(s[1]), int(s[0]))
		else:
			l.record(i, int(s[0]), int(s[1]))
		l.save()
	return "league_table"


func _leave(screen_name: String) -> void:
	ReplayStore.return_screen = screen_name
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _physics_process(_delta: float) -> void:
	if replaying:
		return
	if _break_layer == null and flow.screen_due():
		_open_break_screen()
	if replay_test_at > 0 and model.frame == replay_test_at and not replay_test_done:
		replay_test_done = true
		_start_replay(0.25)
		return
	var direction := Vector2.ZERO
	var fire := false
	if smoke_frames > 0:
		direction = Vector2.RIGHT if model.frame < 80 else Vector2.DOWN
		fire = model.frame < 30
		if flow.state == MatchFlow.State.KICK_OFF and flow.kicking_team == 0:
			# Scripted kick-off: run onto the ball (a human would do the same).
			var to_ball := model.ball - model.movement.position_pixels()
			direction = Vector2(signf(roundf(to_ball.x / 4.0)), signf(roundf(to_ball.y / 4.0)))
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
	if test_restart != "" and model.frame >= 120 and flow.state == MatchFlow.State.PLAY:
		var t := test_restart.split(",")
		test_restart = ""
		var spot := Vector2(float(t[2]), float(t[3]))
		if t[0] == "foul":
			model.v2_slide.foul = {"fouler_side": int(t[1]), "fouler": 3, "victim": 4, "position": Vector2i(spot), "direction": 0}
			model.v2_events.append("foul")
			flow.after_tick(model)
		else:
			flow._restart = {"kind": t[0], "team": int(t[1]), "spot": spot, "exit": Vector2i(spot)}
			if t[0] == "free_kick":
				flow._start_free_kick(model)
			elif t[0] == "penalty":
				flow._start_penalty(model)
			else:
				flow.state = MatchFlow.State.OUT
				flow._timer = 1
	if test_corner_at > 0 and model.frame >= test_corner_at:
		test_corner_at = 0
		# Test: a corner to the home side at the top right (the goal it attacks).
		flow._restart = {"kind": "corner", "team": 0, "spot": Vector2(906.0, 6.0)}
		flow.state = MatchFlow.State.OUT
		flow.message = "CORNER TO %s" % flow.names[0]
		flow._timer = 1
	if test_out_at > 0 and model.frame == test_out_at and flow.state == MatchFlow.State.PLAY:
		test_out_at = 0
		# The opponents knock the ball over the right touchline: throw-in to the home side.
		model.has_ball = false
		model.last_touch_side = 0
		model.ball_motion.position_fixed = Vector2i(900 << 16, 500 << 16)
		model.ball_motion.height_fixed = 0
		model.ball_motion.velocity_fixed = Vector2i(5 << 16, 0)
	if test_save_at > 0 and model.frame == test_save_at:
		test_save_at = 0
		# Ball driven at the bottom goal with the home keeper in place: he should deal with it.
		# --test-save-top: at the top goal and the computer's keeper instead (a human shot).
		model.has_ball = false
		model.ball_motion.height_fixed = 0
		var top := ""
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--test-save-top"): top = a.get_slice("=", 1) if "=" in a else "0,0,10"
		# Clear the goalmouth so no outfield player gets in the way (where they stand depends on
		# how the kick-off went).
		var outfield: Array = model.players + model.opponents.actors.map(func(x): return x.movement)
		for m in outfield:
			var y: int = m.fixed_position.y >> 16
			if top != "" and y < 260:
				m.fixed_position.y = 360 << 16
			elif top == "" and y > 1132:
				m.fixed_position.y = 1032 << 16
		if top != "":
			# --test-save-top=dx,height,speed: from 150 px out, aimed dx px to the keeper's side.
			var p := top.split(",")
			var k: Vector2 = model.opposing_keeper.movement.position_pixels()
			var start := Vector2(k.x, 140.0)
			var aim := Vector2(k.x + float(p[0]), 40.0)
			var v := (aim - start).normalized() * float(p[2])
			model.ball_motion.position_fixed = Vector2i(int(start.x) << 16, int(start.y) << 16)
			model.ball_motion.velocity_fixed = Vector2i(int(v.x * 65536.0), int(v.y * 65536.0))
			model.ball_motion.height_fixed = int(p[1]) << 16
			model.last_touch_side = 1
		else:
			model.ball_motion.position_fixed = Vector2i(470 << 16, 1250 << 16)
			model.ball_motion.velocity_fixed = Vector2i(0, 5 << 16)
	if test_shot_at > 0 and model.frame == test_shot_at:
		test_shot_at = 0  # once: the frame number stands still during pauses
		_test_shot()
	if _chip_pending and flow.controls_active():
		_chip_pending = false
		_chip_step = 2
		_chip_dir = model.movement.direction if direction == Vector2.ZERO else posmod(roundi(atan2(direction.x, -direction.y) / (PI / 4.0)), 8)
	if _chip_step > 0:
		var a := float(_chip_dir if _chip_step == 2 else (_chip_dir + 4) & 7) * PI / 4.0
		direction = Vector2(roundf(sin(a)), roundf(-cos(a)))
		fire = false
		_chip_step -= 1
	flow.input_direction = -1 if direction == Vector2.ZERO else posmod(roundi(atan2(direction.x, -direction.y) / (PI / 4.0)), 8)
	flow.input_fire = fire
	var advance := flow.before_tick(model)
	if not flow.controls_active():
		direction = Vector2.ZERO  # goal celebrations and restarts run on without your controls
		fire = false
	if advance:
		_apply_pitch()
		model.tick(direction, fire)
		_apply_pitch()
		flow.after_tick(model)
	for request in flow.sounds:
		sound.play(int(request[0]), int(request[1]))
	if flow.replay_due:
		flow.replay_due = false
		_replay_after_snapshot = true
	var focus = flow.camera_focus()
	camera_motion.tick(model.ball_motion.position_fixed if focus == null else Vector2i(focus) * 65536)
	prev = curr
	prev_camera = curr_camera
	_snapshot()
	history.append({"list": curr, "camera": curr_camera, "frame": model.frame})
	if history.size() > REPLAY_TICKS:
		history.pop_front()
	if _replay_after_snapshot:
		_replay_after_snapshot = false
		_start_goal_replay()
	if smoke_frames > 0 and _last_state == MatchFlow.State.THROW_IN and flow.state == MatchFlow.State.PLAY:
		print("match: throw-in taken from %s, ball moving %s" % [model.ball.round(), (Vector2(model.ball_motion.velocity_fixed) / 65536.0).round()])
	_last_state = flow.state
	if smoke_frames > 0 and flow.message != "" and flow.message != _last_message:
		print("match: %s after %d clock updates, half %d, score %d-%d" % [flow.message,
			flow.duration - int(flow.clock.elapsed_counter), flow.half, flow.score[0], flow.score[1]])
	_last_message = flow.message
	if "--log-keeper" in OS.get_cmdline_user_args():
		var ok: OriginalKeeperActor = model.opposing_keeper
		print("keeper t=%d state=%d ball=%s h=%d keeper=%s mode=%s holds=%s events=%s" % [model.frame, flow.state,
			(Vector2(model.ball_motion.position_fixed) / 65536.0).round(), model.ball_motion.height_fixed >> 16,
			ok.movement.position_pixels().round(), ok.mode, ok.holds_ball(), model.v2_events])
	if "--log-opponents" in OS.get_cmdline_user_args() and model.frame % 10 == 0:
		var rows := []
		for a in model.opponents.actors:
			var q: Vector2 = a.movement.position_pixels()
			rows.append("%d,%d" % [q.x, q.y])
		print("opp t=%d state=%d ball=%s %s" % [model.frame, flow.state, model.ball.round(), " ".join(rows)])
	if smoke_frames > 0 and (model.frame >= smoke_frames or flow.finished):
		if motion_log_path != "":
			var f := FileAccess.open(motion_log_path, FileAccess.WRITE)
			f.store_string(JSON.stringify(motion_log))
		get_tree().quit()


func _process(delta: float) -> void:
	if replaying:
		replay_pos += delta * Engine.physics_ticks_per_second * replay_speed
		if replay_pos >= (history.size() - 1 if replay_end < 0 else replay_end):
			_stop_replay()
		else:
			replay_label.text = "%s  %s%s" % [replay_text, "" if replay_speed == 1.0 else "x%s" % str(replay_speed), replay_note]
			replay_label.position = Vector2(get_viewport_rect().size.x - replay_label.get_minimum_size().x - 20, 40)
	_pad_zoom(delta)
	_auto_zoom(delta)
	_frames += 1
	_fps_time += delta
	_worst_now = maxf(_worst_now, delta * 1000.0)
	if _fps_time >= 0.5:
		_fps = _frames / _fps_time
		_shown_worst = _worst_now
		_worst_now = 0.0
		_frames = 0
		_fps_time = 0.0
	_toast_time = maxf(_toast_time - delta, 0.0)
	var size := get_viewport_rect().size
	hud.text = "%d fps   sim %d Hz   %s   view %dx%d original px   -/= zoom   H: view   Esc: back" % [
		roundi(_fps), Engine.physics_ticks_per_second,
		"original look: whole pixels at 50 Hz (F3)" if original_look else "smooth: interpolation %s (F2), sub-pixel (F3)" % ("on" if interpolate else "off"),
		roundi(size.x / _scale()), roundi(size.y / _scale())]
	scoreboard.visible = false   # replaced by the original-style bar drawn in _draw_hud()
	message_label.visible = false
	hud.visible = show_debug
	queue_redraw()
	var shot_now := (replaying and replay_pos > 60) if replay_test_at > 0 else model.frame >= 60
	if "--shot-on-kickoff" in OS.get_cmdline_user_args():
		shot_now = flow.state == MatchFlow.State.KICK_OFF and model.frame >= 2
	if "--shot-on-message" in OS.get_cmdline_user_args():
		shot_now = flow.state == MatchFlow.State.GOAL and flow._timer < MatchFlow.CELEBRATE - 100
	if "--shot-on-corner" in OS.get_cmdline_user_args():
		shot_now = flow.state == MatchFlow.State.CORNER and not flow.aim_preview(model).is_empty() and Engine.get_physics_frames() % 40 == 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot-on-state="):  # state number, then updates spent in it
			var want := a.get_slice("=", 1).split(",")
			_state_ticks = _state_ticks + 1 if flow.state == int(want[0]) else 0
			shot_now = _state_ticks == int(want[1])
	if "--shot-on-walkout" in OS.get_cmdline_user_args():
		shot_now = flow.state == MatchFlow.State.WALK_OUT and flow._walk.get("phase", "") == "lined_up" and int(flow._walk.timer) < 50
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
	flow.last_toucher = [0, model.controlled_index + 1]  # credited, so the scorer celebrates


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
	# Pad buttons (Steam Deck): A is fire (GoalPlayerInput). Y replay, X save replay,
	# L1/R1 zoom (replay speed while replaying), Back/Select leaves.
	if event is InputEventJoypadButton and event.pressed:
		var key := KEY_NONE
		match event.button_index:
			JOY_BUTTON_Y: key = KEY_ENTER
			JOY_BUTTON_X: key = KEY_S
			JOY_BUTTON_LEFT_SHOULDER: key = KEY_3 if replaying else KEY_NONE  # zoom: see _pad_zoom()
			JOY_BUTTON_RIGHT_SHOULDER: key = KEY_1 if replaying else KEY_NONE
			JOY_BUTTON_BACK: key = KEY_ESCAPE
			JOY_BUTTON_RIGHT_STICK: key = KEY_R  # radar size
			JOY_BUTTON_B: key = KEY_L  # v2 test: chip
		if key != KEY_NONE:
			var k := InputEventKey.new()
			k.keycode = key
			k.pressed = true
			_unhandled_key_input(k)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed:
		return
	match event.keycode:
		KEY_F1:
			show_debug = not show_debug
		KEY_F2:
			interpolate = not interpolate
			Settings.set_value("match", "interpolation", interpolate)
		KEY_H:
			horizontal = not horizontal
			Settings.set_value("match", "view", "horizontal" if horizontal else "vertical")
			_load_pitch()
		KEY_R:
			var sizes := [1.0, 1.5, 2.0, 2.5]
			var i := sizes.find(float(Settings.get_value("match", "radar_size")))
			var next: float = sizes[(i + 1) % sizes.size()]
			Settings.set_value("match", "radar_size", next)
			_toast = "RADAR %sX" % str(next)
			_toast_time = 1.5
		KEY_L:
			if not replaying:
				_chip_pending = true
		KEY_F4:
			Settings.set_value("match", "show_fps", not Settings.get_value("match", "show_fps"))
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
	return get_viewport_rect().size.y / ORIGINAL_SIZE.y * zoom * auto_zoom


## The original's Scale: Auto (Options, text.eng $4e), from the footage: the view is zoomed out
## for goal kicks (session 1 frame 653, session 6 frame 950) and penalties (session 6 frame
## 830), and back to normal once the ball is kicked (session 6 frame 965). A keeper's save
## doesn't zoom out (session 6 frames 1200, 2040). v2 zooms out from the out-of-play pause
## before a goal kick and from the penalty set-up until play restarts. Not seen yet: corners,
## free kicks, throw-ins (v2 stays at normal zoom). The original's code isn't traced.
## The original switches between its two pitch scales at once; v2 eases over
## AUTO_ZOOM_SECONDS instead (owner, 25 Nov: 0.33 s linear was too quick).
const AUTO_ZOOM_SECONDS := 1.5
var _auto_zoom_t := 0.0             # 0 = normal zoom, 1 = zoomed out; auto_zoom follows it eased


## True while the original's Scale: Auto would show the zoomed-out view.
func auto_zoom_wanted() -> bool:
	if flow.state in [MatchFlow.State.GOAL_KICK, MatchFlow.State.PENALTY]:
		return true
	return flow.state == MatchFlow.State.OUT and flow._restart.get("kind", "") == "goal_kick"


func _auto_zoom(delta: float) -> void:
	var out: bool = auto_zoom_wanted() and Settings.get_value("match", "auto_zoom") and not viewing
	_auto_zoom_t = move_toward(_auto_zoom_t, 1.0 if out else 0.0, delta / AUTO_ZOOM_SECONDS)
	auto_zoom = lerpf(1.0, 0.5, smoothstep(0.0, 1.0, _auto_zoom_t))


## One tick's draw list: id -> {at (world point), and either tex + src + off (ball, shadow) or
## raw pose + anchor (players, keepers; resolved per view by _sprite)}.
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
		if location.x < -1000.0:
			continue  # sent off (MatchFlow.SENT_OFF_X)
		var id: int = actor.get_instance_id()
		if actor == model.opposing_keeper.movement or actor == model.v2_keeper.movement:
			var keeper: OriginalKeeperActor = model.opposing_keeper if actor == model.opposing_keeper.movement else model.v2_keeper
			list[id] = {"raw": keeper.pose, "keeper": true, "anchor": Vector2(keeper.anchor), "at": location}
			continue
		var enemy := enemy_movements.find(actor) >= 0
		var anchor := Vector2(8, 21)
		var action_actor: OriginalOutfieldActor = model.opponents.actors[enemy_movements.find(actor)] if enemy else model.player_actors[model.players.find(actor)]
		if action_actor.interruption.animation != "normal":
			anchor = Vector2(action_actor.interruption.anchor)
		elif enemy and model.v2_ai_slide.active(enemy_movements.find(actor)):
			anchor = model.v2_ai_slide.anchor(enemy_movements.find(actor))
		elif action_actor.header.active:
			anchor = Vector2(action_actor.header.anchor)
		elif not enemy and model.v2_slide.active() and actor == model.v2_slide.movement:
			anchor = Vector2(model.v2_slide.aerial.anchor)
		elif flow and flow.set_piece_anchor(actor) != null:
			anchor = flow.set_piece_anchor(actor)
		list[id] = {"raw": actor.pose, "side": "s2" if enemy else "s1", "anchor": anchor, "at": location,
			"marker": actor == model.movement}
		if varied_looks:
			if not _looks.has(id):
				var slot: int = (enemy_movements.find(actor) if enemy else model.players.find(actor)) + 1
				var side := 1 if enemy else 0
				_looks[id] = Looks.look_for("%d:%s:%s" % [side, flow.names_fallback(side) if flow else "", flow._player_name(side, slot) if flow else str(slot)])
			var look: Vector4i = _looks[id]
			list[id]["look"] = Vector4i(look.x, look.y, look.z, 1 if Looks.blinking(look, model.frame) else 0)
	var height: int = model.ball_motion.height_fixed
	if (height >> 16) > 1:
		list["shadow"] = {"tex": "shadow", "src": Rect2(0, 0, 16, 16), "layer": -1,
			"at": model.ball, "off": Vector2(-8, -8) + CameraMotion.shadow_height_offset(height)}
	# Corner / throw-in aim: the original's four preview marks along the ball's flight.
	var marks := flow.aim_preview(model) if flow else []
	for i in marks.size():
		var at := Vector2(marks[i].position) / 65536.0
		list["aim%d" % i] = {"dot": true, "layer": 1, "at": at, "off": CameraMotion.ball_height_offset(int(marks[i].height))}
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


## Kept for tests: the locomotion part of the horizontal turn (PoseTurn covers all tables).
static func turn_pose(cell: int) -> int:
	return int(PoseTurn.turned(cell)[0]) if cell < 72 else cell


## Texture, source rectangle and screen offset for a player or keeper entry in this view.
## Raw poses: bit 15 = 32 px wide; outfield cells 140+ are in the "b" sheets; keeper poses
## 560-719 are keeper.iff and 720+ keeperwb.iff ($116e2/$11722, v1 lab).
func _sprite(e: Dictionary) -> Array:
	var raw: int = e.raw
	var anchor: Vector2 = e.anchor
	if horizontal:
		var t: Array = PoseTurn.turned(raw)
		raw = t[0]
		if t[1] != null:
			anchor = t[1]
	var width := 32 if raw & 32768 else 16
	var cell := raw & 32767
	var tex_name := ""
	if e.get("keeper", false):
		var with_ball := cell >= 720
		cell -= 720 if with_ball else 560
		tex_name = "keeperwb" if with_ball else "keeper"
	else:
		var extra := cell >= 140
		if extra:
			cell -= 140
		tex_name = e.side + ("b" if extra else "a")
		var look: Vector4i = e.get("look", Vector4i.ZERO)
		if look != Vector4i.ZERO:
			tex_name = _look_texture(tex_name, look)
	return [tex_name, Rect2((cell % 20) * 16, (cell / 20) * 24, width, 24), -anchor]


## A recoloured copy of a player sheet for a look (Looks), made the first time it's needed.
## look: skin, hair, eye colour, eyes shut (1).
func _look_texture(sheet: String, look: Vector4i) -> String:
	var key := "%s_%d_%d_%d_%d" % [sheet, look.x, look.y, look.z, look.w]
	if not tex.has(key):
		var base: Texture2D = tex.get(sheet)
		if base == null:
			return sheet
		var img := base.get_image()
		if not _hair_masks.has(sheet):
			var eyes := Looks.eye_mask(img)
			_hair_masks[sheet] = [Looks.hair_mask(img, eyes), eyes]
		var masks: Array = _hair_masks[sheet]
		for shut in 2:  # open and shut together, so a first blink doesn't hitch
			tex["%s_%d_%d_%d_%d" % [sheet, look.x, look.y, look.z, shut]] = ImageTexture.create_from_image(Looks.recolour(img,
				masks[0], Looks.SKINS[look.x], Looks.HAIRS[look.y], masks[1], Looks.EYES[look.z], shut == 1))
	return key


func _lerp(a: Vector2, b: Vector2, t: float) -> Vector2:
	if original_look:
		return b.floor()
	if not interpolate or a.distance_to(b) > TELEPORT:
		return b
	return a.lerp(b, t)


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
	replay_end = -1
	replay_speed = speed
	replay_label.visible = true


## The original's automatic goal replay (MatchFlow.REPLAY_AT): the history from REPLAY_BEFORE
## updates before the goal to REPLAY_AFTER after it, at normal speed; play carries on after.
func _start_goal_replay() -> void:
	var first := -1
	var last := -1
	for i in history.size():
		var f: int = history[i].frame
		if first < 0 and f >= flow.goal_frame - MatchFlow.REPLAY_BEFORE:
			first = i
		if f <= flow.goal_frame + MatchFlow.REPLAY_AFTER:
			last = i
	if first < 0 or last <= first:
		return
	_start_replay(1.0)
	replay_pos = first
	replay_end = last
	if smoke_frames > 0:
		print("goal replay: %d updates" % (last - first))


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
	# Whole screen pixels: at fractional zoom (auto zoom easing, pad zoom) a fractional offset
	# makes the nearest-pixel pitch shimmer and crawl as the camera moves.
	draw_set_transform((-cam * s).round(), 0.0, Vector2(s, s))
	draw_texture(tex["pitch"], _pitch_offset())
	var placed := []
	for id in curr:
		var e: Dictionary = curr[id]
		var at: Vector2 = _lerp(prev[id].at, e.at, t) if prev.has(id) else e.at
		var sprite: Array = _sprite(e) if e.has("raw") else (["", Rect2(), e.off] if e.has("dot") else [e.tex, e.src, e.off])
		var p: Vector2 = _world(at) + sprite[2]
		if original_look:
			p = p.floor()
		placed.append([_world(at).y + float(e.get("layer", 0)) * 1e6, e, p, sprite])
	placed.sort_custom(func(a, b): return a[0] < b[0])
	for item in placed:
		var e: Dictionary = item[1]
		var p: Vector2 = item[2]
		var src: Rect2 = item[3][1]
		if e.has("dot"):
			# Aim preview: a clean white dot (owner's request) on a dark 1-pixel edge.
			draw_rect(Rect2(p.floor() - Vector2(2, 2), Vector2(4, 4)), Color(0.05, 0.05, 0.05))
			draw_rect(Rect2(p.floor() - Vector2(1, 1), Vector2(2, 2)), Color.WHITE)
			continue
		var sheet: Texture2D = tex[item[3][0]]
		if src.end.x > sheet.get_width():
			# A 32 px pose in a row's last cell (slide pose 99): the original's sheet is one
			# strip of 16 px cells, so its right half is the next cell, at the start of the
			# next row. Reading past the edge drew a stray line.
			var left := Rect2(src.position, Vector2(16, src.size.y))
			draw_texture_rect_region(sheet, Rect2(p, left.size), left)
			var right := Rect2(Vector2(0, src.position.y + 24), Vector2(src.size.x - 16, src.size.y))
			draw_texture_rect_region(sheet, Rect2(p + Vector2(16, 0), right.size), right)
		else:
			draw_texture_rect_region(sheet, Rect2(p, src.size), src)
		if e.get("marker", false) and motion_log_path != "":
			motion_log.append([model.frame, p.x - cam.x, p.y - cam.y])
		if e.get("marker", false):
			# Observed in the original: a short dark line under the controlled player's feet.
			var feet := _world(e.at)
			draw_rect(Rect2(feet + Vector2(-5, 3), Vector2(11, 1)), Color(0.05, 0.05, 0.05))
	draw_set_transform(Vector2.ZERO)
	_draw_hud()


## The original's match display, measured from recordings of the Amiga game (Amiga pixels on
## a 320x256 screen, scaled by k): a radar at (13, 15), 48x74, about 1/19 of the pitch, with
## a dot per player in team colours; a bottom bar from line 220 with the controlled player's
## number and name (small font, team colour), each side's score with its direction-of-play
## arrow (large font) and the time left (small font), and messages below in the large orange font.
func _draw_hud() -> void:
	var size := get_viewport_rect().size
	var k := maxf(floorf(size.y / 256.0), 1.0)
	var origin := Vector2((size.x - 320.0 * k) / 2.0, size.y - 256.0 * k)  # 320x256 frame, bottom-aligned
	if replaying and viewing:
		pass
	# Bottom bar.
	var bar_top := size.y - 36.0 * k
	draw_rect(Rect2(0, bar_top, size.x, 36.0 * k), Color(0.02, 0.04, 0.05))
	draw_rect(Rect2(0, bar_top, size.x, 2.0 * k), Color(0.42, 0.45, 0.62))
	var small := GoalFont.get_font(GoalFont.Style.SMALL_SILVER)
	var big := GoalFont.get_font(GoalFont.Style.BIG_SILVER)
	var orange := GoalFont.get_font(GoalFont.Style.BIG_ORANGE)
	var colours := _team_colours()
	var name_text := _controlled_name()
	if name_text != "" and not viewing:
		draw_string(small, Vector2(origin.x + 4.0 * k, bar_top + 9.0 * k), name_text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 * k), colours[0])
	# Scores with direction arrows: the font has arrows at '#' (up) and '$' (down).
	var cx := size.x / 2.0
	draw_string(big, Vector2(cx - 44.0 * k, bar_top + 11.0 * k), "#" + str(flow.score[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(10 * k), colours[0])
	draw_string(small, Vector2(cx - 14.0 * k, bar_top + 10.0 * k), flow.clock_text(Settings.get_value("match", "clock")), HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 * k), Color(1, 0.85, 0.45))
	draw_string(big, Vector2(cx + 18.0 * k, bar_top + 11.0 * k), "$" + str(flow.score[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(10 * k), colours[1])
	var msg := "REPLAY" if replaying else flow.message
	if msg != "":
		draw_string(orange, Vector2(0, bar_top + 26.0 * k), msg, HORIZONTAL_ALIGNMENT_CENTER, size.x, int(10 * k))
	if Settings.get_value("match", "scanner") != "off":  # Options: SCANNER
		# The original puts it 13, 15 Amiga pixels from the screen's top-left corner: v2 keeps it
		# in the window's corner on wide screens. R / right-stick click changes its size.
		var rk := k * float(Settings.get_value("match", "radar_size"))
		_draw_radar(Vector2(13.0 * k, 15.0 * k), rk, colours)
	# v2: top-right corner notices (radar size) and the fps readout (F4 / Options). The
	# readout shows frames per second and the slowest frame of the last half second.
	var corner_y := 15.0 * k
	if _toast_time > 0.0:
		draw_string(small, Vector2(0, corner_y + 8.0 * k), _toast, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 13.0 * k, int(8 * k), Color(1, 1, 1, minf(_toast_time * 2.0, 1.0)))
		corner_y += 10.0 * k
	if Settings.get_value("match", "show_fps"):
		draw_string(small, Vector2(0, corner_y + 8.0 * k), "%d FPS  %d MS" % [roundi(_fps), ceili(_shown_worst)], HORIZONTAL_ALIGNMENT_RIGHT, size.x - 13.0 * k, int(8 * k), Color(1, 0.85, 0.45))


func _draw_radar(at: Vector2, k: float, colours: Array) -> void:
	var dims := Vector2(48, 74) if not horizontal else Vector2(74, 48)
	var scale := k * dims.x / (912.0 if not horizontal else 1392.0)
	var line := Color(0.02, 0.05, 0.03)
	var box := Rect2(at, dims * k)
	draw_rect(box, line, false, k)
	var to_radar := func(w: Vector2) -> Vector2:
		var v := w if not horizontal else Vector2(1391.0 - w.y, w.x)
		return at + v * scale
	# Halfway line, penalty and goal areas (world units as on the vertical pitch).
	for seg in [[Vector2(0, 696), Vector2(912, 696)]]:
		draw_line(to_radar.call(seg[0]), to_radar.call(seg[1]), line, k)
	for r in [Rect2(192, 0, 528, 156), Rect2(192, 1236, 528, 156), Rect2(336, 0, 240, 52), Rect2(336, 1340, 240, 52)]:
		var a: Vector2 = to_radar.call(r.position)
		var b: Vector2 = to_radar.call(r.end)
		draw_rect(Rect2(a.min(b), (b - a).abs()), line, false, k)
	for id in curr:
		var e: Dictionary = curr[id]
		if not e.has("raw"):
			continue
		var team := 0
		if e.get("keeper", false):
			team = 2
		elif e.side == "s2":
			team = 1
		var p: Vector2 = to_radar.call(e.at)
		draw_rect(Rect2(p - Vector2(k, k), Vector2(2.0 * k, 2.0 * k)), colours[team])


## Kit colours for the HUD: home and away main colours, keepers orange as in the original radar.
func _team_colours() -> Array:
	var out := [Color(0.85, 0.2, 0.1), Color.WHITE, Color(1.0, 0.6, 0.3)]
	var pal := Kits.palette(OriginalBinary.file("master.dex"))
	if pal.size() == Kits.COLOURS:
		for side in 2:
			var kit := OriginalAssets.side_kit(side)
			if not kit.is_empty():
				out[side] = pal[kit.main & 15].colour
	return out


## Owner's request: zoom to any distance with the pad. Holding L1/R1 zooms out/in smoothly; the
## analog triggers L2/R2 do the same, faster the harder they're pressed. The level is kept.
var _zoom_changed := false


func _pad_zoom(delta: float) -> void:
	if replaying:
		return
	var rate := 0.0
	for device in Input.get_connected_joypads():
		rate += Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT)
		rate += float(Input.is_joy_button_pressed(device, JOY_BUTTON_RIGHT_SHOULDER)) - float(Input.is_joy_button_pressed(device, JOY_BUTTON_LEFT_SHOULDER))
	if absf(rate) > 0.05:
		zoom = clampf(zoom * exp(rate * delta * 1.2), 0.4, 4.0)
		_zoom_changed = true
	elif _zoom_changed:
		_zoom_changed = false
		Settings.set_value("match", "zoom", zoom)
