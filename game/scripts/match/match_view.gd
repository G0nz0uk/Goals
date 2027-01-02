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
var crowd_sound                           # v2 crowd atmosphere (scripts/audio/crowd_atmosphere.gd)
var message_label: Label
var test_shot_at := 0
var _lob_top := -1
var test_lob_at := 0   # --test-lob=N: from update N, the highest lob as soon as the ball is in reach
var test_save_at := 0
var test_out_at := 0
var _last_message := ""
var _last_state := -1
var _state_ticks := 0
var _break_layer: CanvasLayer     # half-time / full-time match screen and report
var controls := PlayerInput.new()
## v2: player 2's controls (two players on one computer, OriginalAssets.away_human): the second
## pad, or the arrows with Numpad 0 or / ; player 1 then has the first pad, or WASD with Space or K.
var controls2: PlayerInput = null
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
var _replay_fire_was := true    # fire as last seen in a replay (a held kick doesn't skip it)
var replay_pos := 0.0
var replay_end := -1       # last history index to show (-1: to the end)
var _replay_after_snapshot := false
var replay_speed := 1.0
var replay_label: Label
var replay_text := "REPLAY"  # as the original shows it (text.eng, InGameMessages)
var replay_test_at := 0
## v2 option match/highlights (owner, 13 Dec: "at the end of the game show the goal highlights in
## slow motion"): each goal's clip (HIGHLIGHT_BEFORE updates before it to MatchFlow.REPLAY_AFTER
## after) kept as it happens, and played at HIGHLIGHT_SPEED one after another at full time,
## before the full-time screen. Enter skips to the next goal, Esc skips them all.
const HIGHLIGHT_BEFORE := 220
const HIGHLIGHT_SPEED := 0.5
const WOODWORK_BEFORE := 150      # updates before the bar or post is hit
var _hl_swapped := false          # the view's ends at full time, put back after the highlights
var _highlights: Array = []        # [{clip: Array of history entries, text}]
var _hl_index := -1                # the clip playing, -1 none
var _hl_done := false
var _hl_horizontal := false        # the view the match was played in
var _hl_history: Array = []        # the match's own history while they play
var _clip_due := -1                # the update the next clip is taken at
var _clip_text := ""
var _wood_waits := false          # a ball has come off the bar or a post, its clip still to be kept (match/highlights_woodwork)
var _wood_goals := 0              # the goals there had been
var _wood_text := ""
var _wood_left := 0
var _seen_goal_frame := -1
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
## v2 practice (OriginalAssets.practice, the Practice menu; --practice=kind for tests): "keeper"
## is MatchFlow's; the set pieces come round again: the next one after PRACTICE_PLAY updates of
## play, or as soon as play restarts after a goal or the ball going out.
var practice := ""
## Practice at the bottom goal (Settings match/practice_goal; the owner, 14 Dec): the same practice
## at the top goal, the view drawn half a turn round (as at a change of ends).
var _practice_flip := false
var _practice_play := 0
var _log_practice := "--log-practice" in OS.get_cmdline_user_args()   # tests
var _log_practice_state := 0
var _practice_count := 0
var _practice_arg := false
var _practice_fire := 0   # smoke runs: the scripted penalty taker's press
const PRACTICE_PLAY := 200
const PRACTICE_FIRST := 60
const PRACTICE_AFTER := 125   # updates (2.5 s) the ball runs on once it is out
var _practice_after := 0
const PRACTICE_SET_PIECES := ["penalty", "penalty_save", "free_kick", "corner", "throw_in"]
## Free kicks around the edge of the box (the top goal, which the home side attacks).
## All outside the box (y < 216 with x 192-720, OriginalReferee.penalty; the owner, 13 Dec: "some free
## kicks in practice are in the penalty box": 456,215 and the two wide ones were).
const PRACTICE_FREE_KICKS := [Vector2(456, 236), Vector2(330, 242), Vector2(590, 246), Vector2(400, 282),
	Vector2(520, 272), Vector2(172, 200), Vector2(742, 205), Vector2(456, 312)]
const PRACTICE_THROWS := [300.0, 180.0, 480.0, 640.0]
var shot_done := false
## Demonstrations, for recording (owner, 14 Dec: "for the free kick curls and shooting at diagonal
## and curving can you record it so I can see you test?"), with --smoke:
##   --demo-curl=x,y,kick,rel[,bend[,hold]]: at update DEMO_AT the controlled player is put at
##     x,y with the ball, shoots in direction kick (0 up ... 7), and holds the stick rel eighths
##     from the shot's direction (1 forward-right ... 7 forward-left) for hold updates (30); bend:
##     the shot_bend factor (1 the original's).
##   --demo-fk=yaw,loft,power,rel[,wait] (with --practice=free_kick): the first free kick
##     (456,236) aimed so, the aim shown for a second, then taken with a tap; the stick held at
##     rel after wait updates.
var _demo := ""
var _demo_args: PackedStringArray = []
var _demo_step := 0
var _demo_touch := 0
const DEMO_AT := 150
func _demo_input() -> Array:
	var stick := Vector2.ZERO
	if flow.state == MatchFlow.State.KICK_OFF and flow.kicking_team == 0:
		# The kick-off, as the ordinary test runs take it: run onto the ball.
		var to_ball := model.ball - model.movement.position_pixels()
		return [Vector2(signf(roundf(to_ball.x / 4.0)), signf(roundf(to_ball.y / 4.0))), model.frame < 30]
	if _demo == "curl":
		if _demo_step == 0 and model.frame >= DEMO_AT and flow.state == MatchFlow.State.PLAY:
			_demo_step = 1
			var at := Vector2i(int(_demo_args[0]), int(_demo_args[1]))
			model.v2_shot_bend = float(_demo_args[4]) if _demo_args.size() > 4 else 1.0
			model.movement.fixed_position = Vector2i(at.x << 16, at.y << 16)
			model.movement.direction = int(_demo_args[2])
			model.ball_motion.position_fixed = model.movement.fixed_position
			model.ball_motion.height_fixed = 0
			model.ball_motion.velocity_fixed = Vector2i.ZERO
			model.ball_motion.vertical_velocity_fixed = 0
			model.opposing_keeper.movement.fixed_position = Vector2i((440 if at.x < 456 else 472) << 16, 16 << 16)   # a little to the near post (as the owner drew him)
			model.kick_ball(int(_demo_args[2]), false)
			flow.last_toucher = [0, model.controlled_index + 1]
			_demo_touch = int(_demo_args[5]) if _demo_args.size() > 5 else 30   # how long the stick is held
		if _demo_step == 1 and "--log-demo" in OS.get_cmdline_user_args() and model.frame % 3 == 0:
			print("DEMO f%d state %d ball %s h %d v %s keeper %s %s ev %s" % [model.frame, flow.state, model.ball_motion.position_fixed / 65536, model.ball_motion.height_fixed >> 16, model.ball_motion.velocity_fixed / 65536, model.opposing_keeper.mode, model.opposing_keeper.movement.fixed_position / 65536, model.keeper_events])
		if _demo_touch > 0:
			_demo_touch -= 1
			stick = _demo_dir((model.aftertouch.shot_direction + int(_demo_args[3])) & 7)
		return [stick, false]
	if "--log-demo" in OS.get_cmdline_user_args() and model.frame % 3 == 0 and _demo_step < 0:
		print("DEMO f%d state %d ball %s h %d keeper %s ev %s msg %s score %s hold %s kp %s" % [model.frame, flow.state, model.ball_motion.position_fixed / 65536, model.ball_motion.height_fixed >> 16, model.opposing_keeper.mode, model.keeper_events, flow.message, flow.score, model.opposing_keeper.holds_ball(), model.opposing_keeper.movement.fixed_position / 65536])
	# "fk": the practice free kick's aim set, shown, then a tap.
	if flow.state == MatchFlow.State.FREE_KICK and flow._set_piece.get("aim") != null:
		var aim = flow._set_piece.aim
		_demo_step += 1
		if _demo_step == 2:
			aim.state.yaw = int(_demo_args[0])
			aim.state.elevation = int(_demo_args[1])
			aim.state.power = int(_demo_args[2])
		if "--log-demo" in OS.get_cmdline_user_args() and _demo_step == 63:
			var near := []
			for a in model.opponents.actors:
				var q: Vector2i = a.movement.fixed_position / 65536
				if (Vector2(q) - Vector2(456, 236)).length() < 260:
					near.append(q)
			print("DEMO near ", near, " keeper ", model.opposing_keeper.movement.fixed_position / 65536)
		if "--log-demo" in OS.get_cmdline_user_args() and _demo_step in [1, 2, 3, 30, 61, 63]:
			print("DEMO aim step %d %s ball %s" % [_demo_step, aim.selection(), model.ball])
		# The aim stays still (no stick, fire held long, which changes nothing) until a tap.
		if _demo_step < 60:
			return [Vector2.ZERO, true]
		if _demo_step < 64:
			return [Vector2.ZERO, false] if _demo_step < 62 else [Vector2.ZERO, true]
		return [Vector2.ZERO, false]
	if _demo_step >= 60 and _demo_touch == 0 and flow.state == MatchFlow.State.PLAY:
		_demo_touch = 40
		_demo_step = -1000
	if _demo_touch > 0:
		_demo_touch -= 1
		var wait := int(_demo_args[4]) if _demo_args.size() > 4 else 0   # updates before the stick is held
		if 40 - _demo_touch > wait:
			stick = _demo_dir((model.aftertouch.shot_direction + int(_demo_args[3])) & 7)
	return [stick, false]

static func _demo_dir(d: int) -> Vector2:
	return Vector2(roundf(sin(d * PI / 4.0)), roundf(-cos(d * PI / 4.0)))

var _fps_time := 0.0
var _frames := 0
var _fps := 0.0
var varied_looks := false
## v2 test (owner, 26 Nov): a chip button, L or pad B. It plays the original's own chip gesture
## for you (stick one way, then straight to the opposite way, without fire: simulation.gd
## chip_direction, within 20 px of a low ball), so the simulation is unchanged and replays
## record it as ordinary stick input.
## Owner, 28 Nov: "chip button doesn't work": the gesture only chips when, at that update, the
## ball is within 20 px, low, and the touch cooldown is over, which a two-update gesture at
## the moment of the press rarely met while dribbling. Now the press waits up to CHIP_WAIT
## updates for those, and the gesture's steps only count on updates the simulation runs.
const CHIP_WAIT := 25
var _chip_pending := 0
var _chip_step := 0
var _chip_dir := 0
## v2 lob button (owner, 8 Dec; option match/lob "hold", "original" is the gesture above): hold
## B or L and let go. Under LOB_HIGH updates (0.2 s) it is the original's chip; to LOB_HIGHEST
## (0.5 s) a high lob; longer, or held to LOB_FULL, the highest. The simulation waits for the
## ball to be in reach (GoalSimulation.v2_lob). A bar above the player shows the height.
const LOB_HIGH := 10
const LOB_HIGHEST := 25
const LOB_FULL := 40
var _lob_on := true
var _lob_hold := 0        # updates held so far (0: not held)
var _lob_spent := false   # held to LOB_FULL: asked already, wait for the button to be let go
var _lob_shown := 0       # the level shown on the bar after the press (fades)
var _lob_shown_time := 0.0
var _hair_masks := {}     # sheet name -> [Looks.hair_mask, Looks.eye_mask]
var _looks := {}          # movement instance id -> Vector4i look (Looks.look_for)
## v2 substitution panel (MatchFlow.substitute): U or the left-stick click at a stoppage. The
## match waits while it is open. Step 0 picks the player going off, step 1 who comes on.
var _sub_open := false
var _sub_test_n := 0
var _quit_ask := false   # 17 Dec: "are you sure?" before Esc / Back leaves the match
var _quit_last_fire := true
var _sub_forced := false   # 17 Dec: open for an injured player's substitute (MatchFlow.injury_sub_choice)
var _sub_step := 0
var _sub_cursor := 0
var _sub_off := 0
var _sub_last_y := 0
var _sub_last_x := 0
var _tactic := -1          # v2: side 0's tactic now (TeamFile.TACTICS), changed on the panel
var _sub_last_fire := true
var _sub_tested := false
var _subs_seen := 0       # MatchFlow.subs_log entries already applied to the looks
var _tails := {}          # movement instance id -> true for a ponytail (Looks.ponytail)
var _marks = preload("res://scripts/match/v2_marks.gd").new()
var _marks_on := false
var _marks_image: Image = null
var _marks_tex: ImageTexture = null
var _marks_keepers := {}  # keeper actor id -> his mode last update (a dive's landing: save -> recovery)
var _marks_slide := 0     # updates into the human side's slide
var _touchline = preload("res://scripts/match/v2_touchline.gd").new()
## v2: paper thrown from the stand after a goal, and the cheering figures in the dugouts (owner, 18-20 Dec).
const V2Cheer := preload("res://scripts/match/v2_cheer.gd")
const V2GoalPaper := preload("res://scripts/match/v2_goal_paper.gd")
var _paper = V2GoalPaper.new()
var _paper_on := false
var _paper_goal := 0             # the goals seen so far
var _fan_colours := [[], []]    # each club's [main, second]


## How fierce this fixture is (Derbies.heat), 0 with the option off or in practice.
func _derby_heat() -> float:
	if original_look or OriginalAssets.practice != "" or Settings.get_value("match", "derbies") != true:
		return 0.0
	var a = OriginalAssets.side_team(0)
	var b = OriginalAssets.side_team(1)
	return Derbies.heat(String(a.name), String(b.name)) if a and b else 0.0


## Each club's colours, for the paper.
func _paper_setup() -> void:
	_paper_on = (Settings.get_value("match", "pitch_fans") == true and smoke_frames == 0 or "--goal-paper" in OS.get_cmdline_user_args()) \
		and not original_look and OriginalAssets.practice == "" and not (_ground != null and _ground.kind == _ground.Kind.TRAINING)
	var pal := Kits.palette(OriginalBinary.file("master.dex"))
	if pal.size() != Kits.COLOURS:
		_paper_on = false
		return
	for side in 2:
		var kit := OriginalAssets.side_kit(side)
		_fan_colours[side] = [] if kit.is_empty() else [pal[kit.main & 15].colour, pal[kit.second & 15].colour]


## c, or `other` (or a plain dark top) where it is too like a steward's or a policeman's coat.
static func _off_duty(c: Color, other: Color) -> Color:
	for top: Color in [c, other]:
		var near := func(coat: Color) -> bool: return Vector3(top.r - coat.r, top.g - coat.g, top.b - coat.b).length() < REFEREE_CLASH
		if not near.call(STEWARD_TOP) and not near.call(POLICE_COAT):
			return top
	return Color8(0x38, 0x40, 0x58)


func _paper_tick() -> void:
	var count := flow.goals.size()
	var going: bool = flow.state == MatchFlow.State.GOAL
	if count > _paper_goal and going and not bool(flow.goals.back().get("shootout", false)):
		var g: Dictionary = flow.goals.back()
		var side := int(g.side)
		var spot: Vector2 = Vector2(flow._celebration.target) if flow._celebration.has("target") else Vector2(_fan_spot(side, Vector2i(model.ball)))
		var late: bool = flow.progress() > 0.85 and absi(int(flow.score[0]) - int(flow.score[1])) <= 1
		var wild := 0.4 + 0.6 * flow.derby + (0.5 if late else 0.0) + (1.0 if "--goal-paper" in OS.get_cmdline_user_args() else 0.0)
		var big: float = [1.0, 0.65, 0.3, 0.1][clampi(_ground_level, 0, 3)] if _ground != null and _ground.kind != 0 else 0.8
		_paper.start(spot, wild, big * (1.0 if side == _home_side() else 0.6), _fan_colours[side], _touchline.people if _touchline_on else [], hash([count, model.frame]))
	_paper_goal = count
	_paper.tick(going)


var _touchline_on := false
var _cards_seen := 0   # MatchFlow.card_log entries the referee has shown
var _referee = preload("res://scripts/match/v2_referee.gd").new()   # v2: the referee on the pitch
var _referee_on := false
var _referee_look := Vector4i(-1, -1, -1, -1)   # set on first use (Looks.referee_look)
var _weather_at := -1.0   # tests: --weather-at=
var _weather = preload("res://scripts/match/v2_weather.gd").new()   # v2: rain, snow, stand shadow
var _rain_sound: Node = null                                            # v2: its hiss (rain_sound.gd)
const REFEREE_KIT := Color8(0x14, 0x14, 0x14)   # v2's pick: black shirt and shorts
## v2 (owner, 6 Dec: a team in all black "clashed with the referee"): the referee's shirt is black
## unless a side wears something close to it, then the First Division's other referee colours:
## yellow, sky blue, lime, orange, pink (owner's picture). Shorts stay black.
const REFEREE_SHIRTS := [Color8(0x14, 0x14, 0x14), Color8(0xf2, 0xe2, 0x2e), Color8(0x3c, 0xc8, 0xe8),
	Color8(0xb4, 0xf0, 0x28), Color8(0xf2, 0x78, 0x1e), Color8(0xd8, 0x5a, 0xc8)]
const REFEREE_CLASH := 0.45   # RGB distance under which two colours clash (v2's figure)
const POLICE_UNIFORM := Color8(0x1a, 0x1e, 0x2e)   # v2's pick: dark navy trousers
const POLICE_COAT := Color8(0xdd, 0xee, 0x22)      # v2's pick: a police hi-vis yellow coat
const STEWARD_TOP := Color8(0xff, 0x88, 0x11)      # v2's pick: a steward's hi-vis orange coat
const TRACKSUIT_TOP := Color8(0x2a, 0x3c, 0x6a)      # v2's pick: the practice coach's tracksuit
const TRACKSUIT_BOTTOM := Color8(0x1c, 0x22, 0x36)
const SUIT := Color8(0x22, 0x24, 0x2c)             # v2's pick: the managers' and coaches' suits
var _dugouts = preload("res://scripts/match/v2_dugouts.gd").new()
var _dugouts_on := false
var _dugout_kits: Array = []
var _coach_tops := [Color.WHITE, Color.WHITE]
var _kit_details = preload("res://scripts/match/v2_kit_details.gd").new()
var _kit_images := {}     # sheet name -> Image (kit details' torso search)
var _kit_info := []       # per team: [main, second, sponsor] (v2_kit_details.gd)
var _draw_scale := 4.0    # screen pixels per sprite pixel this frame
var _hair_boxes := {}     # sheet name -> Array of Rect2i, hair box in each cell
var _worst_ms := 0.0      # slowest frame in the last half second (stutter), for the fps readout
var _worst_now := 0.0
var _shown_worst := 0.0
var _toast := ""          # a short notice in the top-right corner (radar size)
var _toast_time := 0.0
var motion_log_path := ""
var motion_log: Array = []


## v2 sounds the original has records for but whose triggers aren't traced (NOTES, 22 Nov: effects
## 9-16 play bounce1, 17-18 ouch; nothing in the traced code requests them, so the ball landed
## silently). Assumptions, presentation only (owner, 5 Dec: "full testing of ... sound"):
##  - the ball landing: when its fall (faster than 50000/65536 px an update; slower bounces
##    are silent) turns into a rise at the ground, effects 16 (volume 7) to 9 (volume 64) by how
##    fast it came down, as the kicks' 32-25 go by strength;
##  - a foul: ouch (17 or 18) as the referee's whistle goes.
var _ball_vz_was := 0
var _state_was := -1
## Listening tests (owner, 18 Dec: "i can't test the goal sound for my team as I can't score"): with --sound-keys
## the number keys play the crowd without touching the match: 1 a home goal, 2 a save, 3 a near miss, 4 a foul
## on the home side, 5 a song, 6 goes on to the half-time or full-time whistle.
var _sound_keys := "--sound-keys" in OS.get_cmdline_user_args() or "--sound-goals" in OS.get_cmdline_user_args()
var _sound_key_was := 0
var _sound_goal_in := 300
func _test_sounds() -> void:
	var key := 0
	for k in 6:
		if Input.is_physical_key_pressed(KEY_1 + k):
			key = k + 1
	if "--sound-goals" in OS.get_cmdline_user_args() and flow.state == MatchFlow.State.PLAY:   # a goal every 25 s
		_sound_goal_in -= 1
		if _sound_goal_in <= 0:
			_sound_goal_in = 1250
			key = 1
			_sound_key_was = 0
			print("TEST GOAL")
	if key != _sound_key_was:
		match key:
			1:
				sound.play(2, 0)
				sound.play(3, 1)
				crowd_sound.test_goal()
			2: flow.crowd_events.append(["save"])
			3: flow.crowd_events.append(["near_miss", true])
			4:
				sound.play(1, 17)
				flow.crowd_events.append(["foul", 1 - crowd_sound.home_side])
			5: crowd_sound._chant()
			6: flow.clock.elapsed_counter = mini(int(flow.clock.elapsed_counter), 5)   # on to the whistle
	_sound_key_was = key


## N (not F8, which stops a game run from the Godot editor; owner, 19 Dec: "I hear an odd boo sound mid game, not sure which file it is"): names the sounds that began in the
## last HEARD_S seconds, the newest first, and the crowd's layers now playing; added to "sounds heard.txt" (HEARD_FILE's folder).
const HEARD_S := 15.0
const HEARD_FILE := "sounds heard.txt"
var _heard: Array = []        # [msec, name]
var _heard_counts := {}
func _hear() -> void:
	var now := Time.get_ticks_msec()
	for k in SoundBank.played:
		var n := int(SoundBank.played[k])
		if n != int(_heard_counts.get(k, 0)):
			_heard_counts[k] = n
			_heard.append([now, String(k)])
	while not _heard.is_empty() and now - int(_heard[0][0]) > HEARD_S * 1000.0:
		_heard.pop_front()


func _note_sounds() -> String:
	_hear()
	var now := Time.get_ticks_msec()
	var lines := []
	var names := []
	for i in range(_heard.size() - 1, -1, -1):
		var k: String = _heard[i][1]
		lines.append("  %4.1f s before: %s" % [(now - int(_heard[i][0])) / 1000.0, k])
		var short := k.trim_prefix("clip ")
		if not k.begins_with("crowd rec:") and not short in names and not "kick1" in k and not "bounce1" in k:
			names.append(short)
	if crowd_sound and crowd_sound._rec:
		for layer in crowd_sound._rec._layers:
			var l: Dictionary = crowd_sound._rec._layers[layer]
			var p: AudioStreamPlayer = l.players[l.on]
			if p.stream and float(l.gain) > 0.02:
				lines.append("  playing under it: %s, loudness %.2f" % [p.stream.resource_path.get_file().get_basename(), float(l.gain)])
	var path: String = TeamCsv.folder().path_join(HEARD_FILE)
	DirAccess.make_dir_recursive_absolute(TeamCsv.folder())
	var f := FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line("%s, score %d-%d" % [Time.get_datetime_string_from_system(false, true), int(flow.score[0]), int(flow.score[1])])
		for t in lines:
			f.store_line(t)
		f.close()
	return ", ".join(names.slice(0, 4)).to_upper() if not names.is_empty() else "ONLY KICKS AND THE CROWD"


func _v2_sounds(advanced: bool) -> void:
	if advanced:
		var vz: int = model.ball_motion.vertical_velocity_fixed
		if _ball_vz_was < -50000 and vz > 0 and (model.ball_motion.height_fixed >> 16) <= 3:
			sound.play(2, 16 - clampi((-_ball_vz_was - 50000) / 30000, 0, 7))
		_ball_vz_was = vz
		# v2 (owner, 14 Dec: "when the keeper saves the ball or kicks it he has no sound fx"):
		# the keepers' touches had none. A kick out of his hands or off the ground, the kicks'
		# loudest thud (25); a catch, tip or block, a softer one (30); a throw, softest (32).
		for ev: Array in [model.keeper_events, model.v2_home_keeper_events]:
			if "clearance" in ev or "rush_clear" in ev:
				sound.play(3, 25)
			elif "contact" in ev or "deflected" in ev or "tipped" in ev:
				sound.play(3, 30)
			elif "pass" in ev:
				sound.play(3, 32)
	if flow.state == MatchFlow.State.FOUL and _state_was != MatchFlow.State.FOUL and model.frame - flow.last_fall_frame > 75:
		sound.play(1, 17 + model.frame % 2)   # the cry, unless he cried out as he went down
	_state_was = flow.state


## Tests: --log-sounds prints how often each sound was started when the match view closes.
func _exit_tree() -> void:
	for t in _numbered:
		BestLineup.keep_numbers(t, false)
	if Lan.active():   # LAN friendly over (full time, Escape or the other player gone)
		Lan.close()
		Lan.restore_settings()
	if "--log-sounds" in OS.get_cmdline_user_args():
		var keys := SoundBank.played.keys()
		keys.sort()
		print("SOUNDS: " + ", ".join(keys.map(func(k): return "%s %d" % [k, SoundBank.played[k]])))


func _ready() -> void:
	var hold = preload("res://scripts/ui/hold_repeat.gd").new()   # up or down held keeps moving, on the breaks' pages only
	hold.when = func() -> bool: return _break_layer != null or _sheet_layer != null
	add_child(hold)
	# A saved replay chosen on the Replays screen: its teams and pitch decide the textures.
	var saved: Dictionary = ReplayStore.pending
	ReplayStore.pending = {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--watch-replay="):
			saved = ReplayStore.load_file(arg.get_slice("=", 1))
		if arg.begins_with("--save-replay-at="):
			save_replay_at = int(arg.get_slice("=", 1))
	if not saved.is_empty():
		ReplayStore.select(saved)
	controls.load_settings()
	if OriginalAssets.away_human or "--two-players" in OS.get_cmdline_user_args():
		controls.fixed_pad = 0
		controls.key_set = "p1"
		controls2 = PlayerInput.new()
		controls2.load_settings()
		controls2.fixed_pad = 1
		controls2.key_set = "p2"
	zoom = float(Settings.get_value("match", "zoom"))
	original_look = bool(Settings.get_value("match", "original_look"))
	interpolate = bool(Settings.get_value("match", "interpolation"))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--smoke="): smoke_frames = int(arg.get_slice("=", 1))
		if arg.begins_with("--demo-curl=") or arg.begins_with("--demo-fk="):
			_demo = "curl" if arg.begins_with("--demo-curl=") else "fk"
			_demo_args = arg.get_slice("=", 1).split(",")
		if arg.begins_with("--shot="): shot_path = arg.get_slice("=", 1)
		if arg == "--no-interpolation": interpolate = false
		if arg == "--original-look": original_look = true
		if arg.begins_with("--test-shot="): test_shot_at = int(arg.get_slice("=", 1))
		if arg.begins_with("--test-lob="): test_lob_at = int(arg.get_slice("=", 1))
		if arg.begins_with("--perf="): perf_seconds = float(arg.get_slice("=", 1))
		if arg.begins_with("--test-save="): test_save_at = int(arg.get_slice("=", 1))
		if arg.begins_with("--test-out="): test_out_at = int(arg.get_slice("=", 1))
		if arg.begins_with("--test-corner="): test_corner_at = int(arg.get_slice("=", 1))
		if arg.begins_with("--test-restart="): test_restart = arg.get_slice("=", 1)
		if arg.begins_with("--practice="):
			OriginalAssets.practice = arg.get_slice("=", 1)
			_practice_arg = true   # tests: practice in a smoke run too
		if arg.begins_with("--replay-at="): replay_test_at = int(arg.get_slice("=", 1))
		if arg.begins_with("--look-at="): _look_at = Vector2(float(arg.get_slice("=", 1).get_slice(",", 0)), float(arg.get_slice(",", 1)))
		if arg.begins_with("--zoom="): zoom = clampf(float(arg.get_slice("=", 1)), 0.5, 4.0)
		if arg.begins_with("--intl-file="): Tournament.CURRENT = arg.substr(12)   # screenshots: a test tournament
		if arg.begins_with("--intl-match="): OriginalAssets.intl_match = int(arg.get_slice("=", 1))
		if arg.begins_with("--motion-log="): motion_log_path = arg.get_slice("=", 1)
	OriginalAssets.snow_melts = false
	if Settings.get_value("match", "heated_pitches") and not Lan.active() and not bool(Settings.get_value("match", "original_look")) and OriginalAssets.practice == "" and OriginalAssets.surface() == "snow":
		var host := OriginalAssets.side_team(OriginalAssets.home_side())
		OriginalAssets.snow_melts = Stadiums.heated(host, OriginalAssets.c26_heated and not OriginalAssets.c26_match.is_empty() or _televised())
	for key in ["s1a", "s1b", "s2a", "s2b", "ball", "shadow"]:
		tex[key] = OriginalAssets.texture("res://assets/original/%s.png" % key)
	if OriginalAssets.surface() == "snow" and tex["ball"] and not bool(Settings.get_value("match", "original_look")):
		tex["ball"] = ImageTexture.create_from_image(V2Surfaces.orange_ball(tex["ball"].get_image()))  # owner, 6 Dec
	if V2Surfaces.is_v2(OriginalAssets.surface()) and tex["shadow"]:
		tex["shadow"] = ImageTexture.create_from_image(V2Surfaces.shadow(tex["shadow"].get_image(), OriginalAssets.surface()))
	tex["keeper"] = OriginalAssets.texture("res://assets/original/keeper/keeper.png")
	tex["keeperwb"] = OriginalAssets.texture("res://assets/original/keeper/keeperwb.png")
	var args := OS.get_cmdline_user_args()  # screenshots: --gloves, --varied-looks
	if Settings.get_value("match", "keeper_gloves") or "--gloves" in args:  # v2 option (Looks)
		for key in ["keeper", "keeperwb"]:
			if tex[key]:
				tex[key] = ImageTexture.create_from_image(Looks.gloves(tex[key].get_image(), Looks.KEEP_SKIN.get(key, [])))
	if Settings.get_value("match", "keeper_kits") == "varied" or "--keeper-kits" in args:  # v2 option (Looks)
		_keeper_kits()
	# v2 kit shading (V2KitShade; screenshots: --kit-shading / --no-kit-shading).
	if (Settings.get_value("match", "kit_shading") or "--kit-shading" in args) and not "--no-kit-shading" in args:
		for key in ["s1a", "s1b", "s2a", "s2b"]:
			if tex[key]:
				var kit_mask := OriginalAssets.mask_sheet("res://assets/original/%s.png" % key)
				tex[key] = ImageTexture.create_from_image(V2KitShade.shade(tex[key].get_image(), kit_mask))
	varied_looks = bool(Settings.get_value("match", "varied_looks")) or "--varied-looks" in args
	horizontal = Settings.get_value("match", "view") == "horizontal"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--view="): horizontal = arg.get_slice("=", 1) == "horizontal"
	_pick_season()
	_setup_ground()
	_setup_pitch_wear()
	_setup_evening()
	V2Crowd.fan_scale = clampf(float(Settings.get_value("match", "crowd_size")), 0.5, 2.0)
	var flag_home := OriginalAssets.side_team(OriginalAssets.home_side())
	var flag_away := OriginalAssets.side_team(1 - OriginalAssets.home_side())
	V2Crowd.scarves = [AlteredClubs.team_name(flag_home) if flag_home else "", AlteredClubs.team_name(flag_away) if flag_away else ""] if not original_look else ["", ""]
	V2Crowd.winter = OriginalAssets.surface() in ["snow", "thaw"] or Season.now == "winter" and not _village.is_empty()      # wrapped up at a small ground
	V2Crowd.nations = ["", ""]
	for k in 2:   # the home end, then the away end
		var spec := OriginalAssets.side_spec(OriginalAssets.home_side() if k == 0 else 1 - OriginalAssets.home_side())
		V2Crowd.faces[k] = V2Crowd.Faces.of(OriginalAssets.side_country(OriginalAssets.home_side() if k == 0 else 1 - OriginalAssets.home_side()) if spec.begins_with("c26:") else spec)
	if OriginalAssets.intl_match >= 0 or (flag_home and flag_away and _is_nation(OriginalAssets.home_side()) and _is_nation(1 - OriginalAssets.home_side())):
		V2Crowd.flags = V2Crowd.FLAG_TOURNAMENT
		V2Crowd.flag_big = 1.4
		V2Crowd.nations = [flag_home.name if flag_home else "", flag_away.name if flag_away else ""]
	else:
		var share: Array = V2Crowd.flag_share(_ground_language(), _ground_level, flag_home.name if flag_home else "")
		V2Crowd.flags = share[0]
		V2Crowd.flag_big = share[1]
	for arg in OS.get_cmdline_user_args():  # screenshots: --crowd-size=1.2
		if arg.begins_with("--crowd-size="): V2Crowd.fan_scale = float(arg.get_slice("=", 1))
		if arg.begins_with("--crowd-px="): V2Crowd.SCALE = int(arg.get_slice("=", 1))
	_load_pitch()
	_marks_on = Settings.get_value("match", "pitch_marks") and not original_look
	if _marks_on:
		var muddy: Texture2D = OriginalAssets.texture("res://assets/original/pitches/vmuddy1.png")
		_marks.find_brown(muddy.get_image() if muddy else null, Rect2i(Vector2i(524, 100), Vector2i(312, 140)))
		if OriginalAssets.surface() == "snow":
			# Owner, 6 Dec: on snow a slide or a dive scrapes the snow away to the grass underneath:
			# the normal pitch's commonest grass green, more solid than mud.
			var normal: Texture2D = OriginalAssets.texture("res://assets/original/pitches/vnorm1.png")
			_marks.find_grass(normal.get_image() if normal else null, Rect2i(Vector2i(524, 300), Vector2i(312, 140)))
		_marks_new_overlay()
	_touchline_on = Settings.get_value("match", "touchline_people") and smoke_frames == 0 or "--touchline" in OS.get_cmdline_user_args()
	if OriginalAssets.practice != "":
		_touchline_on = false   # practice: no police or stewards at an empty ground
	if not _village.is_empty():
		_touchline_on = false   # nor at a non-league one
	if _touchline_on:
		var big: bool = _ground != null and _ground.attendance >= 1.0
		_touchline.setup(big, hash(flow.names_fallback(0) + flow.names_fallback(1)) if flow else 1, _ground != null and _ground.kind != 0)
		var police: Image = _touchline.coat_sheet(OriginalBinary.file("s1a.iff"), POLICE_COAT, POLICE_UNIFORM)
		var steward: Image = _touchline.coat_sheet(OriginalBinary.file("s1a.iff"), STEWARD_TOP, POLICE_UNIFORM)
		if police and steward:
			tex["policea"] = ImageTexture.create_from_image(police)
			tex["stewarda"] = ImageTexture.create_from_image(steward)
		else:
			_touchline_on = false
	_paper_setup()
	# v2 dugouts (v2_dugouts.gd; 7 Dec): the managers and coaches in a dark suit.
	_dugouts_on = (Settings.get_value("match", "dugouts") and smoke_frames == 0 or "--dugouts" in OS.get_cmdline_user_args()) and not original_look
	if _dugouts_on:
		_dugouts.grade = clampi(_ground_level, 0, 2) if _ground != null and _ground.kind != 0 else 1
		var suit := Kits.player_sheet(OriginalBinary.file("s1a.iff"), SUIT, SUIT)
		if suit:
			tex["managera"] = ImageTexture.create_from_image(suit)
			var pal := Kits.palette(OriginalBinary.file("master.dex"))
			_dugout_kits = []
			for side in 2:
				var kit := OriginalAssets.side_kit(side)
				_dugout_kits.append([] if kit.is_empty() or pal.size() != Kits.COLOURS else [pal[kit.main & 15].colour, pal[kit.second & 15].colour])
				var top: Color = _off_duty(_dugout_kits[side][0], SUIT) if not _dugout_kits[side].is_empty() else SUIT
				_coach_tops[side] = top   # his sleeves when he points or cheers
				var coach: Image = _touchline.coat_sheet(OriginalBinary.file("s1a.iff"), top, SUIT, top.lightened(0.5) if top.get_luminance() < 0.6 else SUIT)
				tex["coach%da" % side] = ImageTexture.create_from_image(coach if coach else suit)
		else:
			_dugouts_on = false
	_referee_on = Settings.get_value("match", "referee_on_pitch") and smoke_frames == 0 or "--referee-on-pitch" in OS.get_cmdline_user_args()
	if _referee_on:
		var kit := Kits.player_sheet(OriginalBinary.file("s1a.iff"), referee_shirt(), REFEREE_KIT)
		if OriginalAssets.practice != "":
			# Practice (owner, 13 Dec: "make the ref just a coach in training gear"): a tracksuit,
			# long sleeves and trousers (the stewards' coat sheet), with a white stripe.
			# (13 Dec: the coat sheet left green patches on the referee's own poses: the player
			# sheet's shirt and shorts in training colours instead.)
			kit = Kits.player_sheet(OriginalBinary.file("s1a.iff"), TRACKSUIT_TOP, TRACKSUIT_BOTTOM)
		if kit:
			tex["refereea"] = ImageTexture.create_from_image(kit)
			_referee.reset()
		else:
			_referee_on = false
	var args_w := OS.get_cmdline_user_args()
	var weather_seed := hash((flow.names_fallback(0) + " v " + flow.names_fallback(1)) if flow else "match")
	var weather_changes: bool = (Settings.get_value("match", "weather_changes") != false and smoke_frames == 0) or "--weather-change" in args_w
	_weather.setup(OriginalAssets.surface(), (Settings.get_value("match", "weather") or "--weather" in args_w) and not original_look,
		(Settings.get_value("match", "stadium_shadow") or "--shadow" in args_w) and not original_look and (smoke_frames == 0 or "--shadow" in args_w),
		weather_seed, weather_changes and not original_look)
	# Each ground's own stand shadow (style and reach), from the home club's name (14 Dec).
	var home_ground := OriginalAssets.side_team(OriginalAssets.home_side())
	var ground_seed := hash(home_ground.name if home_ground else (flow.names_fallback(0) if flow else "ground"))
	_weather.ground_look(ground_seed)
	if _ground != null and _ground.kind != _ground.Kind.TRAINING:
		_weather.ground_size(_ground_level, _ground.tiers, ground_seed)
	for a in args_w:   # tests: --shadow-reach=0.8-1.8, --shadow-seed=n
		if a.begins_with("--shadow-seed="):
			_weather.ground_look(int(a.get_slice("=", 1)))
		if a.begins_with("--shadow-reach="):
			_weather.shadow_reach = float(a.get_slice("=", 1))
	for a in args_w:   # tests: --weather-at=<0-1>, the weather as it is at that point of the match
		if a.begins_with("--weather-at="):
			_weather_at = float(a.get_slice("=", 1))
		if a.begins_with("--weather-seed="):
			_weather.setup(OriginalAssets.surface(), true, true, int(a.get_slice("=", 1)), true)
	if OriginalAssets.practice != "" and _ground != null and _ground.kind == _ground.Kind.TRAINING:
		_weather.shadow = false   # no stand to cast one
	if _evening:
		_weather.shadow = false   # no sun
	if not _village.is_empty():
		_weather.shadow = false   # no roof
	if _weather.sky == _weather.Weather.RAIN and smoke_frames == 0:
		_rain_sound = preload("res://scripts/audio/rain_sound.gd").new()
		add_child(_rain_sound)
		_rain_sound.start()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(12, 8)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 4)
	layer.add_child(hud)
	# The match's own copies, kept: with Best eleven off side_team() read the team files again each time it was asked,
	# some 20 times an update (160 ms; 21 Dec, the second long test).
	home = OriginalAssets.match_team_copy(0)
	away = OriginalAssets.match_team_copy(1)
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
	model.v2_keeper_roll = Settings.get_value("match", "keeper_roll") != false
	model.v2_shot_bend = model.SHOT_BEND if Settings.get_value("match", "shot_bend") == true else 1.0
	flow = MatchFlow.new(OriginalAssets.match_length())
	sound = SoundBank.new()
	add_child(sound)
	crowd_sound = preload("res://scripts/audio/crowd_atmosphere.gd").new()
	crowd_sound.bank = sound
	# The home supporters: the fixture's home side (a league or career match may have the
	# human side away).
	crowd_sound.home_side = OriginalAssets.home_side()
	# The crowd's size from the home club's level (as the ground picture's), internationals big.
	# 17 Dec (owner: Allan v Porfor "sound like a 50000 seater stadium"): from the day's crowd
	# (Stadiums.crowd), not the club's level: crowd_atmosphere.people_size().
	crowd_sound.crowd_size = crowd_sound.CROWD_INTERNATIONAL if OriginalAssets.intl_match >= 0 \
		else crowd_sound.people_size(int(Stadiums.crowd(OriginalAssets.side_team(crowd_sound.home_side), OriginalAssets.side_team(1 - crowd_sound.home_side)).attendance))
	crowd_sound.derby = _derby_heat()
	crowd_sound.village = not _village.is_empty()
	# Practice: an empty training ground, no crowd at all (owner, 14 Dec: "no practice session
	# should have fans ... no crowd sounds even when scoring"); the disks' crowd samples too.
	crowd_sound.empty = OriginalAssets.practice != "" and smoke_frames == 0
	sound.crowd_db = 0.6 * crowd_sound.size_db(minf(crowd_sound.crowd_size, 1.0))   # 17 Dec: the disks' roar quieter at a small ground
	add_child(crowd_sound)
	sound.mute_crowd = crowd_sound.empty or crowd_sound.own_goals()   # 18 Dec: a small ground has its own goal, not the disks' roar
	for arg in OS.get_cmdline_user_args():  # tests: --record-audio=<wav>, the match's sound to the smoke run's end
		if arg.begins_with("--record-audio="):
			_record_path = arg.get_slice("=", 1)
			_recorder = AudioEffectRecord.new()
			AudioServer.add_bus_effect(0, _recorder)
			_recorder.set_recording_active(true)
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
	model.v2_close_down = bool(Settings.get_value("match", "close_down")) and not "--no-close-down" in OS.get_cmdline_user_args()  # v2 option (Rules); tests: --no-close-down
	model.v2_mates_close_down = bool(Settings.get_value("match", "mates_close_down"))
	model.v2_pass_to_keeper = bool(Settings.get_value("match", "pass_to_keeper"))
	model.v2_mates_loose = bool(Settings.get_value("match", "mates_loose_ball"))
	model.v2_shot_delay = bool(Settings.get_value("match", "computer_shot_delay"))
	model.v2_tuning = Settings.get_value("match", "tuning") == "v2"
	model.v2_skill_effects = bool(Settings.get_value("match", "skill_effects"))
	flow.penalty_pause = bool(Settings.get_value("match", "penalty_pause"))
	flow.throw_retake = bool(Settings.get_value("match", "throw_retake"))
	flow.no_double_touch = bool(Settings.get_value("match", "no_double_touch")) and not original_look
	flow.free_kick_distance = bool(Settings.get_value("match", "free_kick_distance")) and not original_look
	flow.free_kick_aftertouch = Settings.get_value("match", "free_kick_aftertouch") != false and not original_look
	flow.free_kick_target = str(Settings.get_value("match", "free_kick_aim")) == "target" and not original_look
	flow.corner_aim_colours = Settings.get_value("match", "corner_aim_colours") != false and not original_look
	flow.penalty_guess = Settings.get_value("match", "penalty_guess") != false and not original_look
	model.v2_levels = str(Settings.get_value("match", "levels")) == "v2"
	model.v2_bar_rebound = bool(Settings.get_value("match", "bar_rebound"))  # v2 option (Rules)
	model.v2_stars = []
	if Settings.get_value("match", "star_control"):   # v2 option (Rules): stars' close control
		var home_team := OriginalAssets.side_team(0)
		if home_team:
			var xi := home_team.lineup()
			for i in range(1, 11):   # players[0] is slot 1 (slot 0 the keeper)
				model.v2_stars.append(GoalSimulation.star_grade(PlayerRating.of(xi[i])) if i < xi.size() else 0)
		var away_team := OriginalAssets.side_team(1)
		if away_team:   # player 2's, when a person plays the other side
			var xi := away_team.lineup()
			for i in range(1, mini(11, xi.size())):
				if i - 1 < model.opponents.actors.size():
					model.opponents.actors[i - 1].star = GoalSimulation.star_grade(PlayerRating.of(xi[i]))
	# The scripted tests (--smoke) play the same whatever the player has in Options.
	var own_options := not (original_look or smoke_frames > 0 and not Lan.active())
	var through_mode := "off" if not own_options else V2ThroughBall.mode()
	model.v2_through_all = through_mode == "all"
	model.through.on = through_mode == "all" or (through_mode == "one" and not Lan.active() and controls2 == null)
	model.v2_slide.bicycle.on = Settings.get_value("match", "bicycle_button") == true and own_options and not Lan.active() and controls2 == null
	model.v2_nearest_control = Settings.get_value("match", "control") == "nearest"  # v2 option
	model.v2_release_fire = true  # the original's fire-on-release ball control ($1aeba)
	model.v2_tap_buffer_on = Settings.get_value("match", "tap_buffer") != false  # v2 (8 Dec): a tap just before the ball is in reach still shoots
	for arg in OS.get_cmdline_user_args():  # test: --test-referee=threshold,m1,m2,m3
		if arg.begins_with("--test-referee="):
			flow.referee = Array(arg.get_slice("=", 1).split(",")).map(func(v): return int(v))
	flow.ball_stops_at_stand = Settings.get_value("match", "ball_stops_at_stand") and _ground != null
	flow.kickoff_aim_held = Settings.get_value("match", "kickoff_aim_held")
	flow.kickoff_pass = Settings.get_value("match", "kickoff_pass") and not original_look
	flow.added_time = Settings.get_value("match", "added_time") and not original_look
	flow.celebrate_extra = MatchFlow.LONG_CELEBRATION if Settings.get_value("match", "long_celebration") else 0
	# The Options screen's COMPUTER LEVEL and KEEPER LEVEL, as the original turns them into play.
	# v2 (28 Dec): a competition's own, chosen as it was started (MatchLevels).
	var play_levels := MatchLevels.for_match()
	model.set_levels(int(play_levels[0]), int(play_levels[1]))
	# v2 keeper tips: a third of the qualifying diving catches (v2's choice); --keeper-tips=N (%) for tests.
	OriginalKeeperActor.tip_chance = 33 if Settings.get_value("match", "keeper_tips") else 0
	V2Woodwork.on = bool(Settings.get_value("match", "more_woodwork")) and not original_look
	OriginalKeeperActor.rush = bool(Settings.get_value("match", "keeper_rush"))
	OriginalKeeperActor.gathers = bool(Settings.get_value("match", "keeper_gathers"))
	OriginalKeeperActor.wide = bool(Settings.get_value("match", "keeper_wide"))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--keeper-tips="): OriginalKeeperActor.tip_chance = int(arg.get_slice("=", 1))
	if flow.referee.size() == 4:
		model.v2_slide.referee_threshold = int(flow.referee[0])
	for side in 2:
		var t := OriginalAssets.side_team(side)
		flow.player_names[side] = t.lineup().map(func(p): return p.name.to_upper()) if t else []
		flow.squads[side] = t.players.duplicate() if t else []
		flow.on_pitch[side] = t.lineup().duplicate() if t else []
		BestLineup.keep_numbers(t, true)
		_numbered.append(t)
	flow.substitutions = Settings.get_value("match", "substitutions") != "off"
	flow.injury_subs = bool(Settings.get_value("match", "injury_subs"))  # v2 option (Rules)
	flow.test_injury = "--test-injury" in OS.get_cmdline_user_args()
	# v2 (17 Dec): the player picks his injured player's substitute (not in LAN or test runs).
	flow.human_picks_injury_sub = not Lan.active() and (smoke_frames == 0 or "--pick-injury-sub" in OS.get_cmdline_user_args() or "--pick-injury-sub-panel" in OS.get_cmdline_user_args())
	if flow.test_injury:
		flow.injury_subs = true
	flow.corner_runup = bool(Settings.get_value("match", "corner_runup"))
	flow.corner_walk = bool(Settings.get_value("match", "corner_walk"))
	flow.fatigue_rate = MatchFlow.TIRING_STRONGER if str(Settings.get_value("match", "tiring")) == "stronger" else 1
	flow.tired_effects = Settings.get_value("match", "tired_effects") != false
	flow.computer_tactics = bool(Settings.get_value("match", "computer_tactics")) and not original_look
	flow.start_energy = OriginalAssets.start_energy if not OriginalAssets.c26_match.is_empty() else [{}, {}]
	flow.derby = _derby_heat()
	flow.rough_play = Settings.get_value("match", "rough_play") != false
	flow.shooter_credit = bool(Settings.get_value("match", "keeper_touch_scorer"))
	flow.card_scale = MatchFlow.FEWER_CARDS if Settings.get_value("match", "cards") == "fewer" else [1, 1, 1]
	flow.injury_scale = MatchFlow.FEWER_INJURIES if Settings.get_value("match", "injuries") == "fewer" else 1
	flow.first = OriginalAssets.first_side()
	_condition_on = bool(Settings.get_value("match", "condition_marks"))
	_lob_on = Settings.get_value("match", "lob") != "original"
	# Options SINGLE MATCH: normal, extra time, or extra time then penalties (MatchFlow.extra).
	# Single matches only: a league or career match is always normal. Tests: --extra=1 or 2.
	flow.extra = ["normal", "extra_time", "penalties"].find(str(Settings.get_value("match", "single_match"))) if OriginalAssets.league_fixture < 0 else 0
	flow.extra = maxi(flow.extra, 0)
	if not OriginalAssets.cup_match.is_empty():  # the Cup: the tie's rule (Cup.match_rule), home side first
		var cup := Cup.load_from()
		if cup:
			var rule := cup.match_rule(OriginalAssets.cup_match)
			var sw := OriginalAssets.cup_swapped
			flow.extra = int(rule.extra)
			flow.carried = [int(rule.carried[1]), int(rule.carried[0])] if sw else [int(rule.carried[0]), int(rule.carried[1])]
			flow.second_leg = bool(rule.get("second_leg", false))
			if bool(rule.away_goals):
				flow.away_side = 0 if sw else 1
				flow.carried_away = [int(rule.carried_away[1]), int(rule.carried_away[0])] if sw else [int(rule.carried_away[0]), int(rule.carried_away[1])]
	if OriginalAssets.intl_match >= 0:  # International: knockout matches go to extra time then penalties
		var tour := Tournament.load_from()
		flow.extra = 2 if tour and OriginalAssets.intl_match < tour.fixtures.size() and tour.is_knockout(OriginalAssets.intl_match) else 0
		if tour and OriginalAssets.intl_match < tour.fixtures.size():
			flow.occasion = tour.occasion(OriginalAssets.intl_match)
			if int(tour.fixtures[OriginalAssets.intl_match].get("leg", 0)) == 2:   # the Nations Series's ties
				var first := tour.carried(OriginalAssets.intl_match)
				flow.carried = [int(first[1]), int(first[0])] if OriginalAssets.intl_swapped else [int(first[0]), int(first[1])]
				flow.second_leg = true
	if not OriginalAssets.c26_match.is_empty():  # 2026/27 career: the tie's rule (C26Career.match_extra)
		var setup := C26Career.match_extra(OriginalAssets.c26_match, OriginalAssets.c26_swapped)
		flow.extra = int(setup.extra)
		flow.carried = setup.carried
		flow.second_leg = bool(setup.get("second_leg", false))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--extra="): flow.extra = int(arg.get_slice("=", 1))
	# The original Options screen's Replays row: auto / auto save / off. Smoke tests skip it
	# unless --goal-replay.
	# v2 (7 Dec): after a goal the scorer and a few team-mates run to their own fans (option).
	flow.celebrate_to_fans = str(Settings.get_value("match", "celebration")) == "fans" and not original_look
	flow.fan_spot = _fan_spot
	flow.auto_replay = Settings.get_value("match", "replays") != "off" and (smoke_frames == 0 or "--goal-replay" in OS.get_cmdline_user_args())
	flow.walk_out = (smoke_frames == 0 or "--shot-on-walkout" in OS.get_cmdline_user_args() or "--walk-out" in OS.get_cmdline_user_args()) and saved.is_empty() and Settings.get_value("match", "walk_out")
	if OriginalAssets.home_computer or "--cvc" in OS.get_cmdline_user_args():
		flow.names = ["COMPUTER 1", "COMPUTER 2"]  # v2 words for a computer v computer match
	if controls2 != null:
		flow.names = ["COMPUTER" if OriginalAssets.home_computer else "PLAYER 1", "PLAYER 2"]   # two players (7 Dec)
	if Lan.active():
		flow.names = ["PLAYER 1", "PLAYER 2"]   # LAN friendly: the host is player 1, the other computer player 2
		flow.player2 = true
	# v2 option match/team_names (owner, 11 Dec: "when the ball goes out don't say player 1, say
	# the team's name"): the messages name the teams ("THROW-IN TO GRANITE CITY RED", "GOAL! - GRANITE CITY RED").
	# The original says PLAYER 1 and COMPUTER; scripted test matches keep its words.
	if Settings.get_value("match", "team_names") and not original_look and smoke_frames == 0:
		for side in 2:
			var named := OriginalAssets.side_team(side)
			if named and String(named.name).strip_edges() != "":
				flow.names[side] = AlteredClubs.team_name(named).strip_edges().to_upper()
	practice = OriginalAssets.practice if smoke_frames == 0 or _practice_arg else ""
	OriginalAssets.practice = ""   # this match only
	flow.practice = practice
	_practice_play = PRACTICE_PLAY - PRACTICE_FIRST
	if practice != "":
		flow.walk_out = false
		flow.swap_ends = false   # practice: no halves to change ends at (see _practice_flip)
		_practice_flip = Settings.get_value("match", "practice_goal") == "bottom" or "--practice-bottom" in OS.get_cmdline_user_args()
		if _demo != "":
			_practice_flip = false
	flow.start(model, toss)
	if "--test-shootout" in OS.get_cmdline_user_args():  # test: straight to a penalty shoot-out
		flow.half = 4
		flow._begin_shootout(model)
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
		_ends_swapped = bool(saved.get("swapped", false))   # the way round it was seen
		if _worn != null:
			_worn.swapped = _ends_swapped
		_start_replay(1.0)
		if ReplayStore.offered != "":
			replay_note = KEEP_NOTE
		get_window().files_dropped.connect(_on_files_dropped)
	# In play, half time and full time open the original's match screen (scripted runs don't).
	flow.hold_for_screen = smoke_frames == 0 and not viewing
	flow.scripted = smoke_frames > 0 and not "--human-set-pieces" in OS.get_cmdline_user_args()
	# Computer v computer (Single Match home C, or --cvc): the home side and its set pieces by
	# the computer; the stick and fire do nothing in play.
	if OriginalAssets.home_computer or "--cvc" in OS.get_cmdline_user_args():
		model.set_home_computer(true)
		flow.scripted = true
	if (smoke_frames == 0 or "--team-sheet" in OS.get_cmdline_user_args()) and perf_seconds <= 0.0 and not viewing and (Settings.get_value("match", "team_sheet") or Settings.get_value("match", "lineup_pages")) \
			and not practice in PRACTICE_SET_PIECES:   # set-piece practice: straight in
		_open_team_sheet()


## v2: both line-ups before kick-off (TeamSheetScreen); the match waits until fire.
var _sheet_layer: CanvasLayer
func _open_team_sheet() -> void:
	_sheet_layer = CanvasLayer.new()
	_sheet_layer.layer = 10
	add_child(_sheet_layer)
	var pages := []      # both sides together, then (27 Dec, the owner) each on a pitch (LineupScreen), the home side first
	if Settings.get_value("match", "team_sheet"):
		pages.append(load("res://scripts/ui/modern/modern_team_sheet.gd").new() if AmigaScreen.modern() else TeamSheetScreen.new())
	if Settings.get_value("match", "lineup_pages"):
		for side in [OriginalAssets.first_side(), 1 - OriginalAssets.first_side()]:
			if OriginalAssets.side_team(side) == null:
				continue
			var page: LineupScreen = load("res://scripts/ui/modern/modern_lineup.gd").new() if AmigaScreen.modern() else LineupScreen.new()
			page.side = side
			pages.append(page)
	_next_sheet(pages)


func _next_sheet(pages: Array) -> void:
	for old in _sheet_layer.get_children():
		_sheet_layer.remove_child(old)
		old.queue_free()
	if pages.is_empty():
		_sheet_layer.queue_free()
		_sheet_layer = null
		return
	var sheet: TeamSheetScreen = pages.pop_front()
	sheet.backdrop = _overlay_backdrop()
	sheet.done.connect(_next_sheet.bind(pages), CONNECT_ONE_SHOT)
	_sheet_layer.add_child(sheet)


## HALF TIME / FULL TIME: the match screen with CONTINUE / MATCH REPORT / QUIT (session 4
## frame 10800). Half time waits for CONTINUE. Full time has no QUIT and CONTINUE goes to the
## main menu (session 6 frames 12232-12238). A league match goes back to the league table
## instead (v2: the original's league full time isn't recorded). Escape at full time does the
## same as CONTINUE.
func _open_break_screen() -> void:
	_break_layer = CanvasLayer.new()
	_break_layer.layer = 10
	add_child(_break_layer)
	var screen: MatchScreen = (load("res://scripts/ui/modern/modern_match_screen.gd").new() if AmigaScreen.modern() else MatchScreen.new())
	screen.backdrop = _overlay_backdrop()
	screen.state = MatchScreen.State.BREAK
	screen.score = flow.score.duplicate()
	screen.break_text = flow.message if flow.message != "" else "HALF TIME"
	screen.aggregate = flow.aggregate_text()
	var full := flow.state == MatchFlow.State.FULL_TIME
	screen.full_time = full
	if full:
		var best := flow.man_of_the_match()
		if not best.is_empty():
			screen.motm = "MAN OF THE MATCH: %s (%.1f)" % [String(best.name), float(best.rating)]
	# v2 (owner, 19 Dec): the heatmap, and at half time changes to the team (and player 2's).
	screen.can_heat = OriginalAssets.practice == ""
	screen.can_change = not full and not Lan.active() and not OriginalAssets.home_computer and OriginalAssets.practice == ""
	_break_layer.add_child(screen)
	screen.heatmap.connect(func(): _open_break_page("heatmap", screen))
	screen.changes.connect(func(): _open_break_page("changes", screen))
	screen.can_advise = screen.can_change and bool(Settings.get_value("match", "assistant")) and controls2 == null
	screen.assistant.connect(func(): _open_assistant(screen))
	screen.can_score = not full and _scores_on()
	screen.scores.connect(func(): _open_scores(screen))
	screen.resume.connect(func():
		if full:
			_finish(screen)
		else:
			if Lan.active():
				_lan_ready = true   # the second half starts when both have pressed CONTINUE (_lan_step)
				_toast = "WAITING FOR THE OTHER PLAYER"
				_toast_time = 3.0
			else:
				flow.resume_after_screen()
			_break_layer.queue_free()
			_break_layer = null
			_colours_cache = []
			_kit_info = [])
	screen.quit.connect(func():
		if full:
			_finish(screen)
			return
		_leave(OriginalAssets.leave_match()))   # left early: a competition's match stays to play
	screen.report.connect(func():
		var report := MatchReport.new()
		report.backdrop = _overlay_backdrop()
		report.names = flow.names.duplicate()
		report.score = flow.score.duplicate()
		report.stats = flow.report_stats()
		report.scorers = [flow.scorers_text(0), flow.scorers_text(1)]
		report.ratings = flow.player_ratings()
		report.players = flow.squads
		for side in 2:
			var team := OriginalAssets.side_team(side)
			report.team_names[side] = team.name if team else ""
		report.match_minutes = maxi(flow.minute(), 1)   # 45 at half time, 90 or 120 at the end
		var home_side: int = crowd_sound.home_side if crowd_sound else 0
		report.aggregate = flow.aggregate_text()
		report.attendance = Stadiums.attendance(OriginalAssets.side_team(home_side), OriginalAssets.side_team(1 - home_side))
		screen.visible = false  # the report replaces it (it showed round the report's edges)
		_break_layer.add_child(report)
		report.done.connect(func():
			report.queue_free()
			screen.visible = true
			screen.back_to_continue()))


## The time of year (v2_season.gd): a career match's date, else as Options has it. Over LAN both have the same.
const Season := preload("res://scripts/match/v2_season.gd")
func _pick_season() -> void:
	var month := 0
	if not OriginalAssets.c26_match.is_empty():
		var c := C26Career.load_slot(C26Career.slot)
		if c != null:
			month = int(C26Calendar.of(c.season.s, int(c.season.s.day)).month)
	var own := RandomNumberGenerator.new()      # its own chance: the shared one is the match's
	own.randomize()
	var luck := int(own.randi()) if not Lan.active() else absi(hash([OriginalAssets.pitch_surface, OriginalAssets.match_wind, OriginalAssets.side_spec(0), OriginalAssets.side_spec(1)]))
	Season.pick(OriginalAssets.surface(), month, String(Settings.get_value("match", "season")) if smoke_frames == 0 else "summer", luck)


## The career's other matches as they stand (owner, 22 Dec: "at half time can we view the league's other results being played").
func _scores_on() -> bool:
	if OriginalAssets.c26_match.is_empty() or Lan.active():
		return false
	var c := C26Career.load_slot(C26Career.slot)
	return c != null and c.season.matches_on(int(c.season.s.day)).size() > 1


func _open_scores(screen: Control) -> void:
	var c := C26Career.load_slot(C26Career.slot)
	if c == null:
		return
	var known: int = c.season.s.get("latest", {}).get("matches", {}).size()
	var all := c.latest_scores()
	if c.season.s.latest.matches.size() != known:
		c.save(C26Career.slot)   # full time has these results
	var modern := AmigaScreen.modern()
	var list = load("res://scripts/ui/%s.gd" % ("modern/modern_list" if modern else "amiga/c26_list")).new()
	list.title = "LATEST SCORES"
	var m: Dictionary = OriginalAssets.c26_match
	var sw := OriginalAssets.c26_swapped
	list.rows = C26View.latest_rows(c, all, m, [int(flow.score[1 if sw else 0]), int(flow.score[0 if sw else 1])], modern)
	if modern:
		list.columns = [{"title": "HOME", "w": 1.5, "align": 2}, {"title": "", "px": 80, "align": 1}, {"title": "AWAY", "w": 1.5}, {"title": "SCORERS", "w": 3.2}]
	list.footer = ["HALF TIME"]
	list.buttons = [["exit", "BACK"]]
	screen.visible = false
	_break_layer.add_child(list)
	list.chosen.connect(func(_id: String):
		list.queue_free()
		screen.visible = true
		screen.back_to_continue())


## The assistant's advice at half time (owner, 22 Dec).
func _open_assistant(screen: Control) -> void:
	var page := AssistantPage.new()
	var t := OriginalAssets.side_team(0)
	page.advice = Assistant.half_time(flow, 0, _tactic if _tactic >= 0 else (TacticList.valid(t.default_tactic) if t else 2))
	page.title = "Assistant: half time"
	page.backdrop = _overlay_backdrop()
	page.set_tactic = func(i: int): _set_tactic(i, 0)
	page.make_sub = func(s: Dictionary) -> bool: return flow.substitute(model, 0, int(s.slot), s.on)
	screen.visible = false
	_break_layer.add_child(page)
	page.done.connect(func():
		page.queue_free()
		screen.visible = true
		screen.back_to_continue())


func _open_break_page(mode: String, screen: Control) -> void:
	var page := BreakPage.new()
	page.mode = mode
	page.flow = flow
	page.model = model
	page.backdrop = _overlay_backdrop()
	page.sides = [0, 1] if controls2 != null else [0]
	for s in 2:
		var t := OriginalAssets.side_team(s)
		page.tactics[s] = TacticList.valid(t.default_tactic) if t else 2
	if _tactic >= 0:
		page.tactics[0] = _tactic
	page.set_tactic = func(s: int, i: int): _set_tactic(i, s)
	screen.visible = false
	_break_layer.add_child(page)
	page.done.connect(func():
		page.queue_free()
		screen.visible = true
		screen.back_to_continue())


## v2: the screens that open over a match let it show through (owner's request; the original
## replaces the display with a black screen). Settings match/overlay_alpha: 1.0 = black.
func _overlay_backdrop() -> Color:
	return Color(0, 0, 0, clampf(float(Settings.get_value("match", "overlay_alpha")), 0.0, 1.0))


## Full time: a league or career match's score goes where it belongs; the screen to go back to.
func _record_result() -> String:
	if OriginalAssets.intl_match >= 0:
		var i := OriginalAssets.intl_match
		OriginalAssets.intl_match = -1
		var tour := Tournament.load_from()
		if tour and i < tour.fixtures.size():
			var pens := [0, 0]
			for g in flow.goals:
				if bool(g.get("shootout", false)):
					pens[int(g.side)] += 1
			var goals := [int(flow.score[0]) - pens[0], int(flow.score[1]) - pens[1]]
			var sw := OriginalAssets.intl_swapped
			var p := []
			if pens[0] + pens[1] > 0:
				p = [pens[1], pens[0]] if sw else pens
			tour.record(i, goals[1] if sw else goals[0], goals[0] if sw else goals[1], flow.half >= 3, p, MatchDetails.from_flow(flow, sw))
			tour.save()
			if TrophyScreen.won(tour) and Settings.get_value("match", "trophy_scene"):
				OriginalAssets.intl_away = false
				return "trophy"
		OriginalAssets.intl_away = false
		return "intl_table"
	if not OriginalAssets.cup_match.is_empty():
		var at: Array = OriginalAssets.cup_match
		OriginalAssets.cup_match = []
		var cup := Cup.load_from()
		if cup:
			var pens := [0, 0]
			for g in flow.goals:
				if bool(g.get("shootout", false)):
					pens[int(g.side)] += 1
			var goals := [int(flow.score[0]) - pens[0], int(flow.score[1]) - pens[1]]
			var sw := OriginalAssets.cup_swapped
			var p := []
			if pens[0] + pens[1] > 0:
				p = [pens[1], pens[0]] if sw else pens
			cup.record(at, goals[1] if sw else goals[0], goals[0] if sw else goals[1], flow.half >= 3, p, MatchDetails.from_flow(flow, sw))
			cup.save()
		return "cup_table"
	if not OriginalAssets.c26_match.is_empty():
		var m: Dictionary = OriginalAssets.c26_match
		var ground: int = OriginalAssets.home_side()
		m.crowd = Stadiums.attendance(OriginalAssets.side_team(ground), OriginalAssets.side_team(1 - ground))   # as the match report said
		OriginalAssets.c26_match = {}
		var pens := [0, 0]
		for g in flow.goals:
			if bool(g.get("shootout", false)):
				pens[int(g.side)] += 1
		var goals := [int(flow.score[0]) - pens[0], int(flow.score[1]) - pens[1]]
		var shootout: bool = pens[0] + pens[1] > 0
		# Who scored (own goals count for nobody) and who was hurt, for the career (side 0 = the club).
		var scorers := []
		for g in flow.goals:
			if not bool(g.get("shootout", false)) and int(g.scorer) >= 0 and int(g.scorer_side) == int(g.side):
				scorers.append([int(g.side), flow.scorer_name(g)])
		m.scorers = scorers
		# Every goal with its minute (own goals too, under the side they count for) and the man
		# of the match (MatchFlow.player_ratings), for the results.
		m.goals = flow.goals.filter(func(g): return not bool(g.get("shootout", false)) and String(g.get("name", "")) != "").map(
			func(g): return [int(g.side), String(g.name), flow.goal_minute(g), 0, int(g.scorer_side) != int(g.side), bool(g.get("penalty", false))])
		var best := flow.man_of_the_match()
		m.motm = [int(best.side), String(best.name)] if not best.is_empty() else []
		# Everyone's rating and what he did, as the ratings page showed them (21 Dec; C26Stats.record).
		m.ratings = flow.player_ratings().map(func(e): return [int(e.side), String(e.name), roundi(float(e.rating) * 10.0), int(e.goals), int(e.assists), int(e.passes_ok), int(e.won), int(e.position), int(e.own_goals)])
		if flow.fatigue_rate > 1:   # how tired each man is, for the next match (C26Fitness)
			m.energy = flow.player_ratings().filter(func(e): return e.has("energy")).map(func(e): return [int(e.side), String(e.name), float(e.energy)])
		m.injuries = flow.injury_log.map(func(e): return [int(e.side), String(e.name), bool(e.serious)])
		m.cards = flow.card_log.map(func(e): return [int(e.side), String(e.name), int(e.minute), bool(e.red)])   # suspensions
		C26Career.record_played(m, OriginalAssets.c26_swapped, goals, flow.half >= 3, pens if shootout else [])
		# Back to the remembered single-match teams (the career's teams aren't in a team file).
		OriginalAssets.select_teams(Settings.get_value("match", "home"), Settings.get_value("match", "away"))
		return "c26"
	return _record_league() if OriginalAssets.league_fixture >= 0 else "title"


## Full time in a league match: the score goes into the league (home, away as the fixture
## has them); returns the screen to go back to.
func _record_league() -> String:
	var i := OriginalAssets.league_fixture
	OriginalAssets.league_fixture = -1
	if OriginalAssets.career_match:  # v2 career (career.gd): the same, in the club's division
		OriginalAssets.career_match = false
		var c := Career.load_from()
		if c and i >= 0 and i < c.league().fixtures.size():
			var g: Array = flow.score
			if OriginalAssets.league_swapped:
				c.record(i, int(g[1]), int(g[0]))
			else:
				c.record(i, int(g[0]), int(g[1]))
			c.save()
		return "career"
	var l := League.load_from()
	if l and i >= 0 and i < l.fixtures.size():
		var s: Array = flow.score
		var details := MatchDetails.from_flow(flow, OriginalAssets.league_swapped)
		if OriginalAssets.league_swapped:
			l.record(i, int(s[1]), int(s[0]), details)
		else:
			l.record(i, int(s[0]), int(s[1]), details)
		l.save()
	return "league_table"


## CONTINUE at full time. Keeping the result takes a moment (a career plays the day's other matches), and pressed again meanwhile
## it must not count twice: the button says so first.
func _finish(screen: Control) -> void:
	if screen.saving:
		return
	screen.saving = true
	for i in 2:
		await get_tree().process_frame
	_leave(_record_result())


func _leave(screen_name: String) -> void:
	ReplayStore.return_screen = screen_name
	get_tree().change_scene_to_file("res://scenes/main.tscn")


## --perf=SECONDS (8 Dec, the owner: "check the game and match run very smoothly"): times each
## display frame, simulation update and _draw for that many seconds of play, then prints a summary
## (PERF ...) and quits. With --cvc the computer plays both sides.
var perf_seconds := 0.0
var _perf := {}


## F4's readout (owner, 12 Dec: "when there is a corner or throw in the fps goes down"): what a
## frame costs, smoothed: the match update, the drawing, the crowd's sound.
var _cost_sim := 0.0
var _cost_draw := 0.0
var _draw_t0 := 0

func _physics_process(_delta: float) -> void:
	if perf_seconds <= 0.0 or _perf.is_empty():
		if Settings.get_value("match", "show_fps"):
			var t := Time.get_ticks_usec()
			_physics_step()
			_cost_sim = lerpf(_cost_sim, (Time.get_ticks_usec() - t) / 1000.0, 0.1)
			return
		_physics_step()
		return
	var t0 := Time.get_ticks_usec()
	_physics_step()
	(_perf.sim as Array).append(Time.get_ticks_usec() - t0)


func _perf_frame(delta: float) -> void:
	if _perf.is_empty():
		_perf = {"frames": [], "sim": [], "draw": [], "gpu": [], "cpu": [], "start": Time.get_ticks_msec(), "skip": 60}
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
		return
	if int(_perf.skip) > 0:   # the first second: loading, the team sheet
		_perf.skip = int(_perf.skip) - 1
		(_perf.sim as Array).clear()
		(_perf.draw as Array).clear()
		_perf.laps = {}
		_perf.lap_max = {}
		return
	(_perf.frames as Array).append(delta * 1000.0)
	var vp := get_viewport().get_viewport_rid()
	(_perf.gpu as Array).append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	(_perf.cpu as Array).append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
	if Time.get_ticks_msec() - int(_perf.start) < int(perf_seconds * 1000.0):
		return
	var f: Array = _perf.frames
	var stat := func(a: Array, scale := 1.0) -> String:
		if a.is_empty():
			return "-"
		var b := a.duplicate()
		b.sort()
		var total := 0.0
		for v in b:
			total += float(v)
		return "avg %.2f p99 %.2f max %.2f" % [total / b.size() * scale, float(b[int(b.size() * 0.99)]) * scale, float(b[-1]) * scale]
	var target := 1000.0 / maxf(DisplayServer.screen_get_refresh_rate(), 1.0)
	var late := f.filter(func(v): return v > target * 1.5).size()
	print("PERF display %.0f Hz, %d frames in %.1f s (%.1f fps), late frames (over 1.5 x %.1f ms): %d" % [DisplayServer.screen_get_refresh_rate(), f.size(), perf_seconds, f.size() / perf_seconds, target, late])
	print("PERF frame ms: ", stat.call(f))
	print("PERF simulation update ms: ", stat.call(_perf.sim, 0.001))
	print("PERF _draw ms: ", stat.call(_perf.draw, 0.001))
	print("PERF render cpu ms: ", stat.call(_perf.cpu), "  gpu ms: ", stat.call(_perf.gpu))
	var laps: Dictionary = _perf.get("laps", {})
	for k in laps:
		var most: Array = _perf.get("lap_max", {}).get(k, [0, 0])
		print("PERF   _draw %s: avg %.2f ms, longest %.2f ms (update %d)" % [k, float(laps[k]) / 1000.0 / maxf((_perf.draw as Array).size(), 1.0), most[0] / 1000.0, most[1]])
	get_tree().quit()


## --perf: the time since the last lap, added up under its name ("" starts the laps).
var _lap_at := 0
func _lap(name: String) -> void:
	if perf_seconds <= 0.0 or _perf.is_empty():
		return
	var now := Time.get_ticks_usec()
	if name != "":
		var laps: Dictionary = _perf.get_or_add("laps", {})
		laps[name] = int(laps.get(name, 0)) + now - _lap_at
		var most: Dictionary = _perf.get_or_add("lap_max", {})
		if now - _lap_at > int(most.get(name, [0])[0]):
			most[name] = [now - _lap_at, model.frame if model else 0]
	_lap_at = now


var _numbered := []   # the teams whose numbers are kept for this match


func _physics_step() -> void:
	if Lan.active():
		Lan.keep_up()   # always, or the other computer waits, or thinks this one has gone (21 and 22 Dec)
	crowd_sound.pause(replaying or _sheet_layer != null)
	if _rain_sound:
		_rain_sound.pause(replaying or _sheet_layer != null)
	if replaying or _sheet_layer != null:
		_lan_bot_waits()
		return
	var test_hl := flow.state == MatchFlow.State.FULL_TIME and not _hl_done and "--test-highlights" in OS.get_cmdline_user_args()
	if _break_layer == null and (flow.screen_due() or test_hl) and not _lan_ready:
		if flow.state == MatchFlow.State.FULL_TIME and _wood_waits:
			_keep_woodwork()   # hit just before the whistle
		if flow.state == MatchFlow.State.FULL_TIME and not _hl_done and not _highlights.is_empty() and not viewing \
				and not Lan.active() and Settings.get_value("match", "highlights") and (smoke_frames == 0 or "--test-highlights" in OS.get_cmdline_user_args()):
			_hl_done = true
			_hl_history = history
			_hl_swapped = _ends_swapped
			_hl_horizontal = horizontal
			# v2 (owner, 18 Dec: "maybe also show the goal on the virtual view as an option"): option
			# match/highlights_view: "same" view as the match, the "other" one, or "both", the goals in
			# this view and then all again in the other (one change of view, as it takes a moment).
			var which := str(Settings.get_value("match", "highlights_view"))
			for h in _highlights:
				h["horizontal"] = horizontal if which != "other" else not horizontal
			if which == "both":
				_highlights.append_array(_highlights.map(func(h): return (h as Dictionary).merged({"horizontal": not horizontal}, true)))
			_hl_index = -1
			_next_highlight()
			return
		_open_break_screen()
	flow.swap_ends = not "--fixed-ends" in OS.get_cmdline_user_args() and practice == ""
	# Ends change every period, extra time too. Over LAN the away player (the joining computer)
	# sees the match from his own end: the view half-turned the other way round from the host's.
	if _worn != null:
		_worn.swapped = flow.swap_ends and flow.half % 2 == 0
	_ends_swapped = (flow.swap_ends and flow.half % 2 == 0) != (Lan.role == "client") != _practice_flip
	if replay_test_at > 0 and model.frame == replay_test_at and not replay_test_done:
		replay_test_done = true
		_start_replay(0.25)
		return
	var direction := Vector2.ZERO
	var fire := false
	if smoke_frames > 0 and _demo != "":
		var d := _demo_input()
		direction = d[0]
		fire = d[1]
	elif (smoke_frames > 0 or _lan_bot) and Lan.active():
		# LAN tests: each side's own made-up stick, changing every half second, and taps of fire.
		var hand := _lan_n if _lan_bot else model.frame   # the match's own count stands still at a set piece
		var r := hash([hand / 25, Lan.role])
		var k := posmod(r, 9)
		direction = Vector2.ZERO if k == 8 else Vector2(roundf(sin(k * PI / 4.0)), roundf(-cos(k * PI / 4.0)))
		fire = posmod(r >> 4, 7) == 0 and hand % 25 < 3
		if flow.state == MatchFlow.State.KICK_OFF and flow.kicking_team == 0 and Lan.role == "host":
			var ko_to := model.ball - model.movement.position_pixels()
			direction = Vector2(signf(roundf(ko_to.x / 4.0)), signf(roundf(ko_to.y / 4.0)))
			fire = Engine.get_physics_frames() % 40 < 3
	elif smoke_frames > 0 and practice in ["penalty", "penalty_save"]:
		# Tests (--practice=penalty): each penalty taken with a short press, aimed by turns
		# a little left, straight and a little right; saving, the keeper dives by turns.
		if flow.state == MatchFlow.State.PENALTY and int(flow._set_piece.get("timer", 1)) == 0:
			_practice_fire += 1
			fire = _practice_fire <= 8
			direction = [Vector2(-1, -1), Vector2.ZERO, Vector2(1, -1)][_practice_count % 3] if _practice_fire <= 4 else Vector2.ZERO
		elif flow.penalty_keeper_waiting():
			direction = [Vector2.LEFT, Vector2.ZERO, Vector2.RIGHT][_practice_count % 3]
		else:
			_practice_fire = 0
	elif smoke_frames > 0 and practice == "free_kick":
		# Tests (--practice=free_kick): each free kick aimed a little by turns (left, power up,
		# right, as it is), then taken with a short press.
		if flow.free_kick_shot() != null:
			# The mark moved a little by turns, then the line stopped in the green.
			_practice_fire += 1
			var to: Vector2 = [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2(-1, -1), Vector2(1, -1), Vector2.DOWN, Vector2.ZERO][_practice_count % 7]
			direction = to if _practice_fire < 22 else Vector2.ZERO
			fire = _practice_fire == 30
			if "--aim-hold" in OS.get_cmdline_user_args():
				fire = false   # screenshots
			elif fire:
				flow.free_kick_shot().put(720)
		elif flow.state == MatchFlow.State.FREE_KICK and flow._set_piece.get("aim") != null:
			_practice_fire += 1
			var k := _practice_count % 7
			var steer: Vector2 = [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.ZERO, Vector2.DOWN, Vector2(-1, 1), Vector2(1, 1)][k]
			direction = steer if _practice_fire < 6 + k * 3 else Vector2.ZERO
			fire = _practice_fire >= 30 and _practice_fire < 34
		else:
			_practice_fire = 0
	elif smoke_frames > 0:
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
		# The field is drawn half a turn round at a change of ends: the stick turned with it, for
		# running. Not while aiming a set piece (owner, 14 Dec: free kicks "go wrong sometimes"):
		# there up/down is power (loft with fire held) and left/right turns the aim clockwise or
		# back, the same however the field is drawn; turned, they worked backwards in the second
		# half and at the bottom goal in practice.
		if _ends_swapped and flow and flow.free_kick_shot(1 if Lan.role == "client" else 0) != null:
			direction.x = -direction.x   # v2_free_kick.gd: left and right as running, up is higher
		elif _ends_swapped and not (flow and flow.human_aiming()):
			direction = -direction
	if "--open-subs" in OS.get_cmdline_user_args() and flow.state == MatchFlow.State.KICK_OFF and not _sub_tested:
		_sub_tested = true  # screenshots: the substitution panel at the kick-off
		_toggle_sub_panel()
	if "--open-tactics" in OS.get_cmdline_user_args() and flow.state == MatchFlow.State.PLAY and not _sub_tested:
		_sub_tested = true  # screenshots: the panel in play
		_toggle_sub_panel()
	if not _sub_open and not replaying and (_sub_after_replay or _sub_wanted and flow.state in SUB_STATES):
		_toggle_sub_panel()
	if not flow.injury_sub_choice.is_empty() and not _sub_open and not replaying:
		# The injured player's substitute: straight to the bench, for his slot.
		_sub_open = true
		_sub_live = false
		_sub_forced = true
		_sub_step = 1
		_sub_off = int(flow.injury_sub_choice.slot)
		_sub_cursor = 0
		_sub_last_fire = true
		_sub_last_y = 0
		if "--pick-injury-sub" in OS.get_cmdline_user_args() and smoke_frames > 0 and not "--pick-injury-sub-panel" in OS.get_cmdline_user_args():
			flow.choose_injury_sub(flow.bench(0)[flow.bench(0).size() - 1])   # tests: the last on the bench
			_sub_open = false
			_sub_forced = false
	if _sub_open and _sub_forced and smoke_frames > 0 and "--pick-injury-sub-panel" in OS.get_cmdline_user_args():
		# Tests: the panel answered as a player would, the stick down once and fire tapped.
		_sub_test_n += 1
		direction = Vector2.DOWN if _sub_test_n in range(5, 8) else Vector2.ZERO
		fire = _sub_test_n in range(15, 19)
		if _sub_test_n == 15:
			print("injury panel answered: %s" % String(flow.bench(0)[_sub_cursor].name).to_upper())
	for qa in OS.get_cmdline_user_args():
		if qa.begins_with("--ask-quit=") and model.frame >= int(qa.get_slice("=", 1)) and not _quit_ask and _quit_last_fire:
			_quit_ask = true   # screenshots: the quit question
			_quit_last_fire = false
	if _quit_ask:
		# v2 (owner, 17 Dec: "the button to quit a match should pop up with a warning"): the
		# match waits; fire leaves, Esc / Back or B carries on.
		if fire and not _quit_last_fire:
			_quit_ask = false
			_leave(OriginalAssets.leave_match())
		_quit_last_fire = fire
		return
	if _sub_open:
		# The match waits. The stick as pressed (not turned with the ends).
		_sub_input(-direction if _ends_swapped and smoke_frames == 0 else direction, fire)
		return
	if _fire_wait:
		_fire_wait = fire
		fire = false
	if save_replay_at > 0 and model.frame == save_replay_at:
		save_replay_at = 0
		print("replay saved: ", _save_replay())
	if flow.test_injury and flow.state == MatchFlow.State.FOUL and flow._foul_state.get("victim_mover") != null:
		var vm: OriginalLocomotion = flow._foul_state.victim_mover
		var va = flow._actor_of(model, vm)
		print("injury f%d mode %s pose %d at %s anchor %s int %s" % [model.frame, flow._foul_state.event.mode, vm.pose, vm.position_pixels(), va.interruption.anchor if va else null, va.interruption.mode if va else ""])
	if practice in PRACTICE_SET_PIECES:
		var S := MatchFlow.State
		if _log_practice and flow.state != _log_practice_state:
			print("practice f%d #%d %s -> %s ball %s restart %s" % [model.frame, _practice_count, S.keys()[_log_practice_state], S.keys()[flow.state], model.ball.round(), flow._restart.get("kind", "")])
			_log_practice_state = flow.state
		if flow.state != S.PLAY:
			# The ball out, a foul, or the kick-off after a goal: not a corner or goal kick of
			# their own but straight on to the next one (owner, 13 Dec: "practising penalties
			# seems to enable corners if it goes out ... just go back to taking the next penalty").
			# The first one at once, at the first update (owner, 13 and 14 Dec: "practise penalties
			# should not have kick offs"; with no kick-off the clock never starts: no time limit).
			# After a goal, not the walk back to places for a kick-off: the next one.
			if flow.state == S.OUT and not flow._restart.get("practice", false) and _practice_after < PRACTICE_AFTER:
				# 19 Dec (owner: "cuts off your shot too quick so you never see how far you have missed, it
				# needs to carry for 2-3 seconds after"): the ball runs on before the next one.
				_practice_after += 1
				flow._timer = maxi(flow._timer, 3)
				flow.message = ""
			elif not flow.state in [S.GOAL, S.HALF_TIME, S.FULL_TIME] \
					and (flow.state in [S.KICK_OFF, S.WALK_OUT] or not flow._restart.get("practice", false)):
				_practice_restart()
		elif flow._restart.get("practice", false) and _practice_play < PRACTICE_PLAY:
			_practice_play += 1
		else:
			_practice_play = PRACTICE_PLAY   # play restarted another way: straight to the next one
			_practice_restart()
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
	if test_save_at > 0 and model.frame == test_save_at and (flow.half == 2 or not "--shot-in-second-half" in OS.get_cmdline_user_args()):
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
	if not flow.controls_active():
		# A chip pressed or under way when play stops (a foul, the ball out) is called off: its
		# steps only count down while play runs, so it held the stick and fire for the whole
		# set piece (owner, 29 Nov: "had a freekick ... i could not take the freekick").
		_chip_pending = 0
		_chip_step = 0
	var lob_ask := _lob_input() if _lob_on else 0
	if not flow.controls_active():
		model.v2_lob = 0
		if not flow.free_kick_switch():
			lob_ask = 0
	if _chip_pending > 0 and _chip_step == 0 and flow.controls_active():
		_chip_pending -= 1
		if model.integer_ball_distance_squared() <= 300 and model.contact_cooldown == 0 and (model.ball_motion.height_fixed >> 16) <= 10:
			_chip_pending = 0
			_chip_step = 2
			_chip_dir = model.movement.direction if direction == Vector2.ZERO else posmod(roundi(atan2(direction.x, -direction.y) / (PI / 4.0)), 8)
	var chip_now := _chip_step > 0
	if chip_now:
		var a := float(_chip_dir if _chip_step == 2 else (_chip_dir + 4) & 7) * PI / 4.0
		direction = Vector2(roundf(sin(a)), roundf(-cos(a)))
		fire = false
	var through_held := _through_button()
	if _lan_bot and "--lan-through" in OS.get_cmdline_user_args():   # LAN tests: held a third of the time
		through_held = posmod(_lan_n + (0 if Lan.role == "host" else 20), 45) < 18
	if Lan.active():
		var lan := _lan_step(direction, fire, lob_ask, through_held)
		if lan.is_empty():
			return   # waiting for the other computer's input
		var p1: Array = lan.p1
		var p2: Array = lan.p2
		direction = Vector2.ZERO if int(p1[0]) < 0 else Vector2(roundf(sin(int(p1[0]) * PI / 4.0)), roundf(-cos(int(p1[0]) * PI / 4.0)))
		fire = bool(p1[1])
		lob_ask = int(p1[3]) if p1.size() > 3 else 0
		through_held = p1.size() > 4 and bool(p1[4])
		model.player2 = {"dir": int(p2[0]), "fire": bool(p2[1]), "through": p2.size() > 4 and bool(p2[4])} if flow.controls_active() else {}
		flow.player2 = true
		flow.input2_direction = int(p2[0])
		flow.input2_fire = bool(p2[1])
		flow.input_lob[1] = p2.size() > 3 and int(p2[3]) > 0
	else:
		model.player2 = _player2_input()
		# Player 2's set pieces (MatchFlow.human_side): the stick and fire whatever the state.
		flow.player2 = controls2 != null
		var p2_raw := _player2_stick()
		flow.input2_direction = int(p2_raw.get("dir", -1))
		flow.input2_fire = bool(p2_raw.get("fire", false))
	flow.input_direction = -1 if direction == Vector2.ZERO else posmod(roundi(atan2(direction.x, -direction.y) / (PI / 4.0)), 8)
	flow.input_fire = fire
	flow.input_lob[0] = lob_ask > 0
	if flow.free_kick_switch():
		lob_ask = 0   # the button changes the aim, it is no lob
	var advance := flow.before_tick(model)
	if not flow.controls_active():
		direction = Vector2.ZERO  # goal celebrations and restarts run on without your controls
		fire = false
	if lob_ask > 0:
		model.v2_lob_input = lob_ask
	model.through.held = flow.controls_active() and through_held
	if not flow.controls_active():
		model.v2_slide.bicycle.clear()
		model.through.clear()
		model.opponents.through.clear()
		if model.home_cpu != null:
			model.home_cpu.through.clear()
	if advance:
		if chip_now:
			_chip_step -= 1
		_apply_pitch()
		var kicks_before := model.last_kick_frame
		model.tick(direction, fire)
		_apply_pitch()
		flow.after_tick(model)
		if "--log-lob" in OS.get_cmdline_user_args():
			if model.last_kick_frame != kicks_before and model.pass_kind == "chip":
				_lob_top = 0
				print("LOB kicked at update %d, rising at %d" % [model.frame, model.ball_motion.vertical_velocity_fixed])
			if _lob_top >= 0:
				_lob_top = maxi(_lob_top, model.ball_motion.height_fixed >> 16)
				if "--log-lob-path" in OS.get_cmdline_user_args(): print("  h %d v %d ball %s" % [model.ball_motion.height_fixed >> 16, model.ball_motion.vertical_velocity_fixed, model.ball])
				if model.ball_motion.vertical_velocity_fixed < 0 or ((model.ball_motion.height_fixed >> 16) == 0 and model.frame - model.last_kick_frame > 5):
					print("LOB top %d px" % _lob_top)
					_lob_top = -1
	for request in flow.sounds:
		var effect := int(request[1])
		# the owner, 13 Dec, after hearing the disks' sounds: "don't use 13_chant10". The post's
		# "oooh" (effects 41-42, chant10) is the clang (39-40) instead, but for the original crowd.
		if effect in [41, 42] and str(Settings.get_value("match", "crowd_style")) != "original":
			effect -= 2
		sound.play(int(request[0]), effect)
		if int(request[1]) in [39, 40, 41, 42]:
			flow.crowd_events.append(["post"])   # the ball off the post or bar: the stadium crowd's swell
			_note_woodwork(int(request[1]) in [39, 41])
	_v2_sounds(advance)
	_hear()
	if _sound_keys:
		_test_sounds()
	# The human side (0) always attacks the top goal in the simulation.
	crowd_sound.progress = flow.progress()
	crowd_sound.tick(model.ball, flow.state, flow.score, crowd_sound.home_side == 0, flow.saves, flow.crowd_events, int(flow.last_toucher[0]))
	flow.crowd_events.clear()
	if flow.replay_due:
		flow.replay_due = false
		_replay_after_snapshot = true
		# Options REPLAYS Auto+Save: after a goal the original asks for its replay with key $0d
		# instead of Auto's $72 ($190cc -> $106d2 -> A5-$19d0); what $0d does in the replay
		# isn't traced. v2 takes it as the option's name says: each goal's replay is saved
		# (to Replays, as F-key saving does) as well as shown.
		if Settings.get_value("match", "replays") == "auto_save":
			_save_replay()
			_toast = "REPLAY SAVED"
			_toast_time = 2.0
	_off_ticks = _off_ticks + 1 if flow.state in [MatchFlow.State.HALF_TIME, MatchFlow.State.FULL_TIME] else 0
	var focus = flow.camera_focus()
	camera_motion.tick(model.ball_motion.position_fixed if focus == null else Vector2i(focus) * 65536)
	prev = curr
	prev_camera = curr_camera
	if _marks_on and not replaying:
		_update_marks()
	if _touchline_on:
		_touchline.tick(flow.state in [MatchFlow.State.HALF_TIME, MatchFlow.State.FULL_TIME, MatchFlow.State.WALK_OUT])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test-goal=") and model.frame == int(a.get_slice("=", 1)):   # pictures: a home goal then
			flow.last_toucher = [0, 9]
			model.ball_motion.position_fixed = Vector2i(456, 2) * 65536
			model.ball_motion.velocity_fixed = Vector2i(0, -4 * 65536)
		if a.begins_with("--test-post=") and model.frame == int(a.get_slice("=", 1)):   # tests: off a post then
			flow.last_toucher = [0, 9]
			model.ball_motion.position_fixed = Vector2i(408, 6) * 65536
			model.ball_motion.height_fixed = 0
			model.ball_motion.velocity_fixed = Vector2i(0, -5 * 65536)
	if _paper_on:
		_paper_tick()
	if _referee_on:
		# He walks out at the head of the teams and runs to his place with them (7 Dec: hidden
		# for the whole walk-out before, and so missing at the kick-off and after goals).
		var line: Dictionary = flow.referee_walk(model)
		if not line.is_empty():
			_referee.lead(line.at, int(line.facing), bool(line.moving))
		else:
			var off: bool = flow.state in [MatchFlow.State.HALF_TIME, MatchFlow.State.FULL_TIME]
			if _referee.hidden and not off:
				_referee.reset()  # back on for the kick-off
			# v2 (owner, 18 Dec): he holds the card up (option match/referee_cards).
			for k in range(_cards_seen, flow.card_log.size()):
				if Settings.get_value("match", "referee_cards"):
					var booked: OriginalLocomotion = flow._foul_state.get("mover") if not flow._foul_state.is_empty() else null
					_referee.book(bool(flow.card_log[k].red), Vector2(booked.position_pixels()) if booked else model.ball)
			_cards_seen = flow.card_log.size()
			for a in OS.get_cmdline_user_args():   # screenshots: --show-card=1 (yellow) or 2 (red)
				if a.begins_with("--show-card=") and _referee.card() == 0:
					_referee.book(a.get_slice("=", 1) == "2", model.ball)
			_referee.tick(model.ball, off)
	_snapshot()
	history.append({"list": curr, "camera": curr_camera, "frame": model.frame})
	if history.size() > REPLAY_TICKS:
		history.pop_front()
	_keep_highlight()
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
	if "--log-keeper" in OS.get_cmdline_user_args() or "--log-home-keeper" in OS.get_cmdline_user_args():
		var ok: OriginalKeeperActor = model.v2_keeper if "--log-home-keeper" in OS.get_cmdline_user_args() else model.opposing_keeper
		print("keeper t=%d state=%d ball=%s h=%d keeper=%s mode=%s holds=%s dir=%d want=%d speed=%d pose=%d events=%s" % [model.frame, flow.state,
			(Vector2(model.ball_motion.position_fixed) / 65536.0).round(), model.ball_motion.height_fixed >> 16,
			ok.movement.position_pixels().round(), ok.mode, ok.holds_ball(), ok.movement.direction, ok.desired_direction,
			ok.movement.speed_fixed >> 16, ok.pose, model.v2_events])
	if "--log-opponents" in OS.get_cmdline_user_args() and model.frame % 10 == 0:
		var rows := []
		for a in model.opponents.actors:
			var q: Vector2 = a.movement.position_pixels()
			rows.append("%d,%d" % [q.x, q.y])
		print("opp t=%d state=%d ball=%s %s" % [model.frame, flow.state, model.ball.round(), " ".join(rows)])
	if _lan_bot and _break_layer != null and flow.state == MatchFlow.State.HALF_TIME:
		_break_layer.get_child(0).resume.emit()
	if (smoke_frames > 0 and (model.frame >= smoke_frames or flow.finished) or _lan_bot and (flow.finished or flow.state == MatchFlow.State.FULL_TIME)) and not ("--test-highlights" in OS.get_cmdline_user_args() and not (_hl_done and _hl_index < 0)):
		if Lan.active():   # tests: both computers print the same line if they stayed in step
			print("LAN END %s update %d frame %d score %s ball %s out_of_step %s checks %d" % [Lan.role, _lan_n, model.frame, flow.score, model.ball_motion.position_fixed, lan_out_of_step, lan_checked])
			print("LAN THROUGH %s (%s): %d and %d" % [Lan.role, model.v2_through_all, model.through.played, model.opponents.through.played])
			print("LAN WAITS %s: %d of %d updates, longest %d, sending %d ahead" % [Lan.role, _lan_stalls, _lan_n, _lan_longest, Lan.delay])
		if motion_log_path != "":
			var f := FileAccess.open(motion_log_path, FileAccess.WRITE)
			f.store_string(JSON.stringify(motion_log))
		if _recorder:
			_recorder.set_recording_active(false)
			var rec := _recorder.get_recording()
			if rec:
				rec.save_to_wav(_record_path)
				print("recorded %.1f s of sound to %s" % [rec.get_length(), _record_path])
		get_tree().quit()


func _process(delta: float) -> void:
	if perf_seconds > 0.0:
		_perf_frame(delta)
	if not _look_queue.is_empty():
		var next: Array = _look_queue.pop_front()
		_look_texture(next[0], next[1])
	if replaying:
		replay_pos += delta * Engine.physics_ticks_per_second * replay_speed
		# v2 (owner, 13 Dec: "if you want to skip replays hit the kick button"): a new press of
		# fire ends the replay (at full time, on to the next goal's highlight). Not for a saved
		# replay being watched (Esc leaves those) or the tests.
		var kick := false
		if not viewing and smoke_frames == 0:
			kick = bool(controls.sample().fire) or bool(Settings.extra_keys().fire)
		var skip := kick and not _replay_fire_was
		_replay_fire_was = kick
		if skip or replay_pos >= (history.size() - 1 if replay_end < 0 else replay_end):
			_replay_fire_was = true   # held through into the next one: a new press needed
			_stop_replay()
		else:
			replay_label.text = "%s  %s%s" % [replay_text, "" if replay_speed == 1.0 else "x%s" % str(replay_speed), replay_note]
			replay_label.position = Vector2(get_viewport_rect().size.x - replay_label.get_minimum_size().x - 20, 40)
	_pad_zoom(delta)
	_auto_zoom(delta)
	_goal_zoom(delta)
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
	_lob_shown_time = maxf(_lob_shown_time - delta, 0.0)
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
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot-frame="):   # pictures: at this update
			shot_now = model.frame >= int(a.get_slice("=", 1))
	if "--shot-on-kickoff" in OS.get_cmdline_user_args():
		shot_now = flow.state == MatchFlow.State.KICK_OFF and model.frame >= 2
	if "--shot-second-half" in OS.get_cmdline_user_args():  # change of ends: the second kick-off
		shot_now = flow.half == 2 and flow.state == MatchFlow.State.KICK_OFF
	if "--shot-on-message" in OS.get_cmdline_user_args():
		shot_now = flow.state == MatchFlow.State.GOAL and flow._timer < MatchFlow.CELEBRATE + flow.celebrate_extra - 100
	if "--shot-on-corner" in OS.get_cmdline_user_args():
		shot_now = flow.state == MatchFlow.State.CORNER and not flow.aim_preview(model).is_empty() and Engine.get_physics_frames() % 40 == 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot-on-state="):  # state number, then updates spent in it
			var want := a.get_slice("=", 1).split(",")
			_state_ticks = _state_ticks + 1 if flow.state == int(want[0]) else 0
			shot_now = _state_ticks == int(want[1])
	if "--shot-on-sheet" in OS.get_cmdline_user_args():
		shot_now = _sheet_layer != null and Engine.get_process_frames() > 40
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot-at="):  # on this simulation update
			shot_now = model.frame >= int(a.get_slice("=", 1)) and not flow.state in [MatchFlow.State.WALK_OUT, MatchFlow.State.HALF_TIME, MatchFlow.State.KICK_OFF]
	if "--shot-on-walkout" in OS.get_cmdline_user_args():
		shot_now = flow.state == MatchFlow.State.WALK_OUT and flow._walk.get("phase", "") == "lined_up" and int(flow._walk.timer) < 50
	if "--shot-on-subs" in OS.get_cmdline_user_args():   # pictures: the substitution panel
		shot_now = _sub_open and (not "--pick-injury-sub-panel" in OS.get_cmdline_user_args() or _sub_test_n >= 9)
	if "--shot-on-quit" in OS.get_cmdline_user_args():
		shot_now = _quit_ask and Engine.get_process_frames() % 30 == 0
	if "--shot-in-second-half" in OS.get_cmdline_user_args():
		shot_now = shot_now and flow.half == 2
	if shot_path != "" and not shot_done and shot_now:
		shot_done = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_path)


## v2 rolling ball (owner, 26 Nov: "update the ball so it spins realistically"). The original's
## ball doesn't turn: six sprites of growing size for its height ($9d66). v2 draws it each frame
## at the same size and in the same three shades: a sphere lit from the top left with a
## football's twelve dark patches (an icosahedron's corners), turned as it travels: about the
## axis across its path, by the distance rolled over its radius on the ground, capped so a hard
## shot doesn't blur; in the air it keeps turning and slows. Option match/rolling_ball; F3
## (original look) shows the original sprite.
const SPIN_MAX := 0.45                 # radians an update
## Patch size: about 16 degrees from its centre, so the patches cover a fifth of the ball (a real
## football: about a seventh; a little larger so they still show at 5 pixels across).
const PATCH_COS := 0.96
var _spin := Quaternion.IDENTITY
var _spin_rate := Vector3.ZERO          # axis * radians an update
var _ball_shades: Array = []            # light, mid, dark, from the original sprite
var _ball_image: Image
var _ball_tex: ImageTexture
var _patches: Array[Vector3] = []
var _ball_shapes: Array[Image] = []    # the original sprites, for outline and centre


func _roll_ball(height_fixed: int) -> Quaternion:
	var v := Vector2(model.ball_motion.velocity_fixed) / 65536.0
	if (height_fixed >> 16) <= 1:
		var radius := 2.5   # the ground sprite is 5 pixels across
		var d := Vector3(-v.y, v.x, 0.0)
		_spin_rate = Vector3.ZERO if d.length() < 0.01 else d.normalized() * minf(v.length() / radius, SPIN_MAX)
	else:
		_spin_rate *= 0.99
	if _spin_rate.length() > 0.0001:
		_spin = (Quaternion(_spin_rate.normalized(), _spin_rate.length()) * _spin).normalized()
	return _spin


func _rolling_ball_texture(frame: int, q: Quaternion) -> Texture2D:
	if _ball_shades.is_empty():
		_ball_shades = _sample_ball_shades()
		var phi := (1.0 + sqrt(5.0)) / 2.0
		for a in [-1.0, 1.0]:
			for b in [-phi, phi]:
				_patches.append(Vector3(0, a, b).normalized())
				_patches.append(Vector3(a, b, 0).normalized())
				_patches.append(Vector3(b, 0, a).normalized())
		_ball_image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
		var sheet: Image = tex["ball"].get_image()
		for f in sheet.get_width() / 16:
			var cell := sheet.get_region(Rect2i(f * 16, 0, 16, 16))
			cell.convert(Image.FORMAT_RGBA8)
			_ball_shapes.append(cell)
	_ball_image.fill(Color(0, 0, 0, 0))
	# The original sprite's own outline and centre for this size.
	var shape: Image = _ball_shapes[frame]
	var used := shape.get_used_rect()
	var centre := Vector2(used.position) + Vector2(used.size) / 2.0
	var r := maxf(used.size.x, used.size.y) / 2.0
	var light := Vector3(-0.55, -0.6, 0.58).normalized()
	var back := q.inverse()
	for y in 16:
		for x in 16:
			if shape.get_pixel(x, y).a < 0.5:
				continue
			var dx := (x + 0.5 - centre.x) / r
			var dy := (y + 0.5 - centre.y) / r
			var dd := minf(dx * dx + dy * dy, 1.0)
			var n := Vector3(dx, dy, sqrt(1.0 - dd))
			var on_ball := back * n
			var patch := false
			for c in _patches:
				if on_ball.dot(c) > PATCH_COS:
					patch = true
					break
			var lit := n.dot(light)
			var shade: Color = _ball_shades[2] if patch else (_ball_shades[0] if lit > 0.45 else _ball_shades[1])
			_ball_image.set_pixel(x, y, shade)
	if _ball_tex == null:
		_ball_tex = ImageTexture.create_from_image(_ball_image)
	else:
		_ball_tex.update(_ball_image)
	return _ball_tex


## The original ball's lightest, middle and darkest colours (largest sprite).
func _sample_ball_shades() -> Array:
	var img: Image = tex["ball"].get_image()
	var counts := {}
	for y in 16:
		for x in range(80, 96):
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				counts[c] = int(counts.get(c, 0)) + 1
	var colours := counts.keys()
	if colours.size() < 3:
		return [Color.WHITE, Color(0.6, 0.6, 0.6), Color(0.1, 0.1, 0.1)]
	colours.sort_custom(func(a, b): return a.get_luminance() > b.get_luminance())
	var mid: Color = colours[1]
	for c in colours.slice(1, colours.size() - 1):
		if counts[c] > counts[mid]:
			mid = c
	return [colours[0], mid, colours[colours.size() - 1]]


## v2 animated crowd (owner, 26 Nov: "animated crowds", "lots of colour"; 27 Nov: "close to the
## sensible soccer ones", home and away sections, plain tops, flags). The original's stands down
## the long sides are a still speckle of six palette colours. v2 finds that speckle (pixels in
## the outer CROWD_BAND whose 3x3 neighbourhood has 4+ colours: the stands' lines and steps
## have fewer) and draws its own fans over it (v2_crowd.gd, shaders/crowd.gdshader): each stand
## band is drawn into its own picture three times finer than the pitch, animated from the crowd
## atmosphere's swell, joy and chants (crowd_atmosphere.gd). Option match/animated_crowd.
const CROWD_BAND := 64
const TUNNEL_SCORE := 10
const TUNNEL_WALL_SHARE := 3   # per cent of a stand band in #444455 past which it is the crowd's colour
const GRASS_LIGHT := 0x669944   # the pitches' two grass colours ($694, $392)
const GRASS_DARK := 0x339922
var _crowd_band := CROWD_BAND         # wider when a v2 ground has moved the stands in
var _crowd_bands: Array = []           # per stand band {viewport, material, texture, rect}
var _crowd_built := false
var _crowd_joy := [0.0, 0.0]           # last drawn; _at: when each end last began to celebrate
var _crowd_joy_at := [-100.0, -100.0]
var _crowd_ripple := Vector2.ZERO      # where the ball was then, in the pitch picture
var _look_at := Vector2.INF
var _recorder: AudioEffectRecord = null
var _record_path := ""
var _goals = null                      # v2 goals (v2_goal.gd); null with the original look
var _flags = null                      # v2 corner flags (v2_flags.gd); the same
var _flag_wind := Vector2.ZERO
var _attendance := 1.0                 # share of seats taken (the v2 ground's, by club)
const V2Crowd := preload("res://scripts/match/v2_crowd.gd")


## visible: the part of the picture on screen (pitch-picture coordinates offset as drawn); bands
## off screen aren't redrawn.
func _draw_crowd(visible: Rect2) -> void:
	if not Settings.get_value("match", "animated_crowd"):
		return
	if _ground != null and _ground.kind == _ground.Kind.TRAINING and not _ground.crowded:
		return   # practice: an empty ground (its bare terraces would otherwise be taken for crowd)
	if not _crowd_built:
		_crowd_built = true
		_crowd_bands = _build_crowd()
		_hide()
	var level := 0.3
	var joy := [0.0, 0.0]
	var chant := 0.0
	if crowd_sound:
		level = crowd_sound.level
		joy = crowd_sound.joy
		chant = crowd_sound.chant
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--leave="):   # screenshots: this share of the home fans gone
			crowd_sound.leave[0] = float(a.get_slice("=", 1))
	var applaud: Array = crowd_sound.applaud if crowd_sound else [0.0, 0.0]
	var clapping: Array = crowd_sound.clapping if crowd_sound else [0.0, 0.0]
	if "--clapping" in OS.get_cmdline_user_args():  # screenshots: a save applauded
		clapping = [0.85, 0.5]
	if "--applaud" in OS.get_cmdline_user_args():  # screenshots: the players going off
		applaud = [0.9, 0.9]
	if "--excited" in OS.get_cmdline_user_args():  # screenshots: just after a home goal
		level = 1.0
		joy = [1.0, 0.0]
	var now := Time.get_ticks_msec() / 1000.0
	# A goal runs through the crowd from where the ball went in (crowd.gdshader ripple).
	for k in 2:
		if float(joy[k]) > _crowd_joy[k] + 0.3:
			_crowd_joy_at[k] = now
			_crowd_ripple = _world(model.ball) - _pitch_offset()
		_crowd_joy[k] = float(joy[k])
	# The stands' crowd is redrawn on alternate frames, half of them each frame (owner, 13 Dec:
	# the Steam Deck slowed at corners, where the zoomed-out view shows the most crowd; each band
	# is a SubViewport running the crowd shader). A band off screen isn't redrawn at all; one
	# between redraws shows its last picture.
	_crowd_frame += 1
	for bi in _crowd_bands.size():
		var band = _crowd_bands[bi]
		var at := Rect2(_pitch_offset() + (band.rect as Rect2).position, (band.rect as Rect2).size)
		var on := at.intersects(visible)
		var vp := band.viewport as SubViewport
		if not on:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			band.shown = false
			continue
		# Just come into view (or a part of it that wasn't drawn): drawn at once; then every other frame.
		var seen := Rect2(visible.position - at.position, visible.size)
		var due := not bool(band.get("shown", false)) or (_crowd_frame + bi) % 2 == 0 or not V2Crowd.part_drawn(band, seen)
		band.shown = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE if due else SubViewport.UPDATE_DISABLED
		if due and not "--crowd-whole" in OS.get_cmdline_user_args():
			V2Crowd.show_part(band, seen)
		var mat: ShaderMaterial = band.material
		mat.set_shader_parameter("time", now)
		mat.set_shader_parameter("level", level)
		mat.set_shader_parameter("joy", Vector2(joy[0], joy[1]))
		mat.set_shader_parameter("joy_age", Vector2(now - _crowd_joy_at[0], now - _crowd_joy_at[1]))
		mat.set_shader_parameter("ripple_from", _crowd_ripple - (band.rect as Rect2).position)
		mat.set_shader_parameter("chant", chant)
		mat.set_shader_parameter("applaud", Vector2(applaud[0], applaud[1]))
		mat.set_shader_parameter("applause", Vector2(clapping[0], clapping[1]))
		mat.set_shader_parameter("leave", Vector2(crowd_sound.leave[0], crowd_sound.leave[1]))
		draw_texture_rect(band.texture, at, false)


var _crowd_frame := 0


## Somebody to spot (v2_hidden.gd): who is about this match, kept when the view changes, and where those out of the stands are.
const Hidden := preload("res://scripts/match/v2_hidden.gd")
var _hiding = null
var _hidden_out := []           # [who, where (world px)]
func _hide() -> void:
	var asked := "--hidden" in OS.get_cmdline_user_args()      # screenshots: all of them
	if _hiding == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		if smoke_frames == 0:
			rng.randomize()
		_hiding = Hidden.pick(rng, asked) if (smoke_frames == 0 or asked) and not original_look and OriginalAssets.practice == "" else []
	_hidden_out = []
	for q in _hiding:
		var ways: PackedVector2Array = _stands.way_at if _stands != null else PackedVector2Array()
		if q[1] and not ways.is_empty():
			_hidden_out.append([q[0], ways[q[2] % ways.size()]])
		elif q[0] != Hidden.Who.DOG and not _crowd_bands.is_empty():
			var band: Dictionary = _crowd_bands[(q[2] >> 8) % _crowd_bands.size()]
			var at := V2Crowd.hide(band, q[0], q[2])
			if asked:
				print("hidden: %d sits at %s" % [q[0], _pitch_offset() + (band.rect as Rect2).position + at])
	if asked:
		print("hidden outside: ", _hidden_out)
		print("hidden places: ", _stands.way_at if _stands != null else [])


## Who serves in the car parks' vans (v2_van.gd). By the clock, picture only.
const Van := preload("res://scripts/match/v2_van.gd")
const People := preload("res://scripts/match/v2_people.gd")
const Country := preload("res://scripts/match/v2_country.gd")
var _dog_walkers := []
var _people := []
var _people_of = null        # the stands they were picked for
var _people_club := [0xc02828, 0xf0f0f0]   # the home crowd's two colours
func _draw_vans(visible: Rect2) -> void:
	if _stands == null:
		return
	for q in _stands.vans:
		if visible.grow(10.0).intersects(Rect2(q[1], Vector2(46, 32))):
			var him := Van.server(q[0], Engine.get_physics_frames() / 50.0, q[2])
			draw_texture(him[0], (q[1] as Vector2).round() + him[1], Color(0.62, 0.6, 0.7) if _evening else Color.WHITE)
	if _people_of != _stands:   # who is about, picked once a match (a view with other stands picks again)
		_people_of = _stands
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		if smoke_frames == 0:
			rng.randomize()
		_dog_walkers = Country.walkers(rng, OriginalAssets.surface() != "snow") if _stands.trail.size() > 60 and not original_look else []
		_people = People.pick(rng, _stands.lanes, _stands.counters) if (smoke_frames == 0 or "--people" in OS.get_cmdline_user_args()) and not original_look else []
		if _stands.club_house and not _people.is_empty() or _stands.club_house and smoke_frames == 0 and not original_look:
			_people.append_array(People.at_rail(rng, _stands.rail_at, _stands.rail_faces))
		if (smoke_frames == 0 or "--people" in OS.get_cmdline_user_args()) and not original_look:
			for q in _stands.peep_at:      # watching for nothing, through a hole in the fence
				_people.append(People._one(rng, q[2], q[2], q[3]))
	var shown := []
	for who in _people:
		var it := People.now(who, Engine.get_physics_frames(), _people_club, V2Crowd.winter)
		if visible.grow(20.0).has_point(it[0]):
			shown.append(it)
	var dim := Color(0.5, 0.5, 0.62) if _evening else Color.WHITE
	for who in _dog_walkers:
		var party := Country.now(who, _stands.trail, _stands.trail_open, Engine.get_physics_frames())
		if party.is_empty() or not visible.grow(40.0).has_point(party.people[0][0]):
			continue
		for p in party.people:
			if party.bike:
				var ride := Country.bike_picture(p[1], p[2], p[3])
				var under := (p[0] as Vector2).round() - Vector2(ride.get_width() / 2, ride.get_height() - 2)
				draw_rect(Rect2(under + Vector2(2, ride.get_height() - 3), Vector2(ride.get_width() - 2, 3)), Color(0, 0, 0, 0.28))
				draw_texture(ride, under, dim)
			elif p[1] in ["right", "left"]:
				shown.append([p[0], People.side_on(p[3], p[1] == "left", p[2], _people_club, V2Crowd.winter)])
			else:
				shown.append([p[0], People.picture(p[3], p[1] == "back", p[2], _people_club, V2Crowd.winter, false, 0)])
		for q in party.dogs:
			var dog: Vector2 = (q[0] as Vector2).round()
			var hand: Vector2 = (party.people[q[4]][0] as Vector2).round() + Vector2(3 * q[1], -5)
			if q[5] in ["front", "back"]:
				draw_rect(Rect2(dog + Vector2(-2, -1), Vector2(7, 2)), Color(0, 0, 0, 0.28))
				draw_line(hand, dog + Vector2(0, -6 if q[5] == "front" else -9), Color(0.7, 0.12, 0.1), 1.0)
				draw_texture(Country.dog_picture(q[3], q[1], q[2], q[5]), dog - Vector2(4, 14), dim)
				continue
			draw_rect(Rect2(dog + Vector2(-4, -1), Vector2(10, 2)), Color(0, 0, 0, 0.28))
			draw_line(hand, dog + Vector2(2 * q[1], -6), Color(0.7, 0.12, 0.1), 1.0)
			draw_texture(Country.dog_picture(q[3], q[1], q[2]), dog - Vector2(6, 9), dim)
	if Season.now == "winter":
		_draw_steam(visible)
	shown.sort_custom(func(a, b): return a[0].y < b[0].y)
	for it in shown:
		var at: Vector2 = (it[0] as Vector2).round() - Vector2(6, 16)
		draw_rect(Rect2(at + Vector2(4, 14), Vector2(9, 3)), Color(0, 0, 0, 0.28))
		draw_texture(it[1], at, Color(0.5, 0.5, 0.62) if _evening else Color.WHITE)


## The heating on in the club houses in winter (the owner, 29 Dec): puffs from the pipe that spread, drift off to the right and thin out.
const PUFFS := 6
func _draw_steam(visible: Rect2) -> void:
	for top: Vector2 in _stands.flues:
		if not visible.grow(60.0).has_point(top):
			continue
		for i in PUFFS:
			var age := fposmod(Engine.get_physics_frames() / 150.0 + float(i) / PUFFS + top.x * 0.01, 1.0)
			var at := top + Vector2(age * 15.0 + sin(age * 7.0 + i * 1.7) * 2.0, -age * 30.0)
			var wide := 1.5 + age * 4.5
			var ink := Color(0.62, 0.64, 0.74) if _evening else Color(0.95, 0.96, 0.98)
			ink.a = 0.62 * (1.0 - age) * smoothstep(0.0, 0.08, age)
			for y in range(-int(wide), int(wide) + 1):      # in whole pixels, as everything else
				var half := roundf(sqrt(maxf(wide * wide - y * y, 0.0)))
				draw_rect(Rect2(at.round() + Vector2(-half, y), Vector2(half * 2.0 + 1.0, 1.0)), ink)


func _draw_hidden(visible: Rect2) -> void:
	for q in _hidden_out:
		if not visible.grow(20.0).has_point(q[1]):
			continue
		var t := (Engine.get_physics_frames() + int(q[1].x) * 7) % 300
		var pic := Hidden.picture(q[0], t < 90 and t / 12 % 2 == 0)
		var at: Vector2 = (q[1] as Vector2).round() - Vector2(6, 16)
		draw_rect(Rect2(at + Vector2(4, 14), Vector2(9, 3)), Color(0, 0, 0, 0.28))
		draw_texture(pic, at, Color(0.5, 0.5, 0.62) if _evening else Color.WHITE)


func _free_crowd() -> void:
	for band in _crowd_bands:
		(band.viewport as Node).queue_free()
	_crowd_bands.clear()
	_crowd_built = false


func _build_crowd() -> Array:
	var img: Image = tex["pitch"].get_image()
	if img == null:
		return []
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var bands: Array[Rect2i] = []
	if _stands != null and not _stands.is_village:
		_crowd_band = maxi(_crowd_band, _ground.depth + 50)   # round the corners
	if horizontal:
		bands = [Rect2i(0, 0, w, _crowd_band), Rect2i(0, h - _crowd_band, w, _crowd_band)]
	else:
		bands = [Rect2i(0, 0, _crowd_band, h), Rect2i(w - _crowd_band, 0, _crowd_band, h)]
	if _stands != null:   # and behind the goals: the top (or right) one first, as _stands.end_seats
		var deep := STANDS_END
		bands.append_array([Rect2i(w - deep, 0, deep, h), Rect2i(0, 0, deep, h)] if horizontal else [Rect2i(0, 0, w, deep), Rect2i(0, h - deep, w, deep)])
	# The fans' colours (v2_crowd.gd): each team's [main, second]; empty seats in the home colour.
	var teams := [[], []]
	var seats := Color8(0xcc, 0x55, 0x11)
	var pal := Kits.palette(OriginalBinary.file("master.dex"))
	if pal.size() == Kits.COLOURS:
		var home := _home_side()
		for side in 2:
			var kit := OriginalAssets.side_kit(home if side == 0 else 1 - home)
			if not kit.is_empty():
				teams[side] = [pal[kit.main & 15].colour, pal[kit.second & 15].colour]
		if teams[0].size() == 2:
			_people_club = teams[0].map(func(c): return (c as Color).to_rgba32() >> 8)
			# Seats in the home colour, the second if the first is too dark to show on the concrete.
			var c: Color = teams[0][0]
			if c.get_luminance() < 0.15:
				c = teams[0][1]
			if c.get_luminance() >= 0.15:
				seats = c.darkened(0.15)
	# 17 Dec (owner: "crowd in the old format and not animated", on a wet pitch): the grass is
	# the picture's own (the wet, muddy, Wembley and v2 pitches have other greens than $694 and
	# $392): the two commonest colours at the centre of the pitch.
	var grass := {}
	var mid := Vector2i(w / 2, h / 2)
	for y in range(mid.y - 32, mid.y + 32):
		for x in range(mid.x - 32, mid.x + 32):
			var g := img.get_pixel(x, y)
			var gc := (g.r8 << 16) | (g.g8 << 8) | g.b8
			grass[gc] = int(grass.get(gc, 0)) + 1
	var greens := grass.keys()
	greens.sort_custom(func(a, b): return grass[a] > grass[b])
	var grass_light: int = greens[0] if greens.size() > 0 else GRASS_LIGHT
	var grass_dark: int = greens[1] if greens.size() > 1 else GRASS_DARK
	var out := []
	# The way the fans face (towards the pitch), and the roofs (v2_ground.gd) whose shadows fall on them.
	var views := [V2Crowd.View.FRONT, V2Crowd.View.BACK] if horizontal else [V2Crowd.View.RIGHT, V2Crowd.View.LEFT]
	var roofs: Array = _ground.roofs if _ground != null and _ground.kind != 0 else [0, 0]
	if _stands != null:
		views = views + ([V2Crowd.View.LEFT, V2Crowd.View.RIGHT] if horizontal else [V2Crowd.View.FRONT, V2Crowd.View.BACK])
		roofs = [0, 0, 0, 0] if _stands.is_village else roofs + _stands.end_seats.map(func(n): return STANDS_END - _stands.FE - int(n))
	for bi in bands.size():
		if _stands != null and (bi >= 2 or _stands.is_village):
			# A stand drawn by v2_stands.gd says itself where its fans sit.
			var own := _stands_crowd(bands[bi], 1 if bi >= 2 else 2, w)
			if not own.is_empty():
				var made := _crowd_band_of(img.get_region(bands[bi]), own, bands[bi], bi, views[bi], teams, seats, int(roofs[bi]), _stands_crowd(bands[bi], 3, w))
				if not made.is_empty():
					out.append(made)
			continue
		var r := bands[bi]
		var region := img.get_region(r)
		var src := region.get_data()
		var rw := r.size.x
		var rh := r.size.y
		# Each pixel's colour as one bit (the picture has few colours; past 62 they share a bit),
		# so a 3x3 neighbourhood's colours are the OR of nine numbers.
		var bit := PackedInt64Array()
		bit.resize(rw * rh)
		var index := {grass_light: 0, grass_dark: 1}
		for i in rw * rh:
			# Not the roof's (19 Dec): a rusty one has so many colours that the crowd's shared the last bit and no fans were drawn
			# (small grounds' top stand in the view across).
			var at_x := i % rw
			var at_y := i / rw
			if ((at_y if bi == 0 else rh - 1 - at_y) if horizontal else (at_x if bi == 0 else rw - 1 - at_x)) < int(roofs[bi]):
				bit[i] = 1 << 62
				continue
			if _stands != null and _stands.mask[(at_y + r.position.y) * w + at_x + r.position.x] != 0:
				bit[i] = 1 << 62   # a corner's, told by its mask (below)
				continue
			var c: int = src[i * 4] << 16 | src[i * 4 + 1] << 8 | src[i * 4 + 2]
			var k: int = index.get(c, -1)
			if k < 0:
				k = mini(index.size(), 62)
				index[c] = k
			bit[i] = 1 << k
		# Not the players' tunnel (owner, 14 Dec, a photo: fans sat on its roof): its roof is
		# mostly the light blue #88aacc, which in the stands is only thin rails, and its walls
		# have a colour the stands don't (#444455). A pixel whose 7x7 around
		# scores TUNNEL_SCORE or more (light blue 1, the others 3) is no crowd. v2's figures.
		# The upright view only (owner, 14 Dec: "they are the old crowds now"): the view across's
		# stands are drawn in those colours too, and it took away nearly all its fans.
		# 17 Dec: the wet, muddy and Wembley pictures draw the crowd itself in #444455 (the normal
		# pitch's #444477): there, with that colour a large share of the stand, it isn't the
		# tunnel's and scores nothing (it took away nearly all the fans: the disks' crowd showed).
		var wall_count := 0
		for i in rw * rh:
			if src[i * 4] == 0x44 and src[i * 4 + 1] == 0x44 and src[i * 4 + 2] == 0x55:
				wall_count += 1
		var wall_score := 3 if wall_count * 100 < rw * rh * TUNNEL_WALL_SHARE else 0
		var tun := PackedInt32Array()
		tun.resize((rw + 1) * (rh + 1))
		for y in rh:
			var row := 0
			for x in rw:
				var o := (y * rw + x) * 4
				var c: int = src[o] << 16 | src[o + 1] << 8 | src[o + 2]
				row += 1 if c == 0x88aacc else (wall_score if c == 0x444455 else 0)
				tun[(y + 1) * (rw + 1) + x + 1] = tun[y * (rw + 1) + x + 1] + row
		# Not on the roof (owner, 14 Dec: "what has happened to the stadium roofs?"): a roof in the
		# club's colour with rust patches has colours enough to pass for crowd.
		var roof_at: int = roofs[bi]
		var crowd := PackedInt32Array()
		for y in range(1, rh - 1):
			for x in range(1, rw - 1):
				if _stands != null:
					var own: int = _stands.mask[(y + r.position.y) * w + x + r.position.x]
					if own != 0:
						if own == 2:
							crowd.append(y * rw + x)
						continue
					if ((y if bi == 0 else rh - 1 - y) if horizontal else (x if bi == 0 else rw - 1 - x)) > _ground.fronts[bi] + 1:
						continue
				if roof_at > 0:
					var depth_in: int = (y if bi == 0 else rh - 1 - y) if horizontal else (x if bi == 0 else rw - 1 - x)
					if depth_in < roof_at:
						continue
				var i := y * rw + x
				var x0 := maxi(x - 3, 0)
				var y0 := maxi(y - 3, 0)
				var x1 := mini(x + 4, rw)
				var y1 := mini(y + 4, rh)
				if not horizontal and tun[y1 * (rw + 1) + x1] - tun[y0 * (rw + 1) + x1] - tun[y1 * (rw + 1) + x0] + tun[y0 * (rw + 1) + x0] >= TUNNEL_SCORE:
					continue
				var m: int = bit[i - rw - 1] | bit[i - rw] | bit[i - rw + 1] | bit[i - 1] | bit[i] | bit[i + 1] \
					| bit[i + rw - 1] | bit[i + rw] | bit[i + rw + 1]
				# Not the grass verge beside the stand (its noise has 4 colours too).
				if m & 3:
					continue
				var n := 0
				while m and n < 4:
					m &= m - 1
					n += 1
				if n >= 4:
					crowd.append(i)
		if "--log-crowd" in OS.get_cmdline_user_args():
			print("crowd band %d %s: %d of %d px" % [bi, r, crowd.size(), rw * rh])
		if crowd.is_empty():
			continue
		var band := _crowd_band_of(region, crowd, r, bi, views[bi], teams, seats, int(roofs[bi]), _stands_crowd(r, 3, w) if _stands != null else PackedInt32Array())
		if not band.is_empty():
			out.append(band)
	return out


## One stand's fans (V2Crowd.band), added to the match. which: 0 and 1 the side stands, 2 and 3 those behind
## the goals; roof: how deep its roof is from the picture's edge.
func _crowd_band_of(region: Image, crowd: PackedInt32Array, r: Rect2i, which: int, facing: int, teams: Array, seats: Color, roof: int, bare := PackedInt32Array()) -> Dictionary:
	# The away fans get a stretch of the first stand, towards one corner.
	var away_end := _away_section() if which == 0 else Vector2.ZERO
	if OriginalAssets.intl_match >= 0:
		away_end = Vector2(0.5, 1.0)   # a tournament: each nation's fans along half of each stand
	var shadow := Rect2i()
	if roof > 0:
		var sh: int = _ground.shadow_px
		# The roof is along the picture's edge: the top, the bottom, the left or the right.
		match facing:
			V2Crowd.View.FRONT: shadow = Rect2i(0, roof, r.size.x, sh)
			V2Crowd.View.BACK: shadow = Rect2i(0, r.size.y - roof - sh, r.size.x, sh)
			V2Crowd.View.RIGHT: shadow = Rect2i(roof, 0, sh, r.size.y)
			_: shadow = Rect2i(r.size.x - roof - sh, 0, sh, r.size.y)
	V2Crowd.packed = _ground != null and _ground.kind == _ground.Kind.STADIUM and _ground.tiers == 3 and _attendance > 0.8
	var band: Dictionary = V2Crowd.band(region, crowd, facing, teams[0], teams[1], seats, 1.0 if V2Crowd.packed else _attendance, r.position.x * 31 + r.position.y, away_end, shadow, bare,
		_stands.curve(which, facing == V2Crowd.View.BACK, r.size.y) if _stands != null and not _stands.is_village else V2Crowd.STRAIGHT, _stands != null and _stands.angled)
	if band.is_empty():
		return {}
	add_child(band.viewport)
	band.rect = Rect2(r)
	var spots := PackedVector2Array()   # some of the places fans sit (_draw_phone_flashes)
	for i in range(0, crowd.size(), maxi(crowd.size() / 1500, 1)):
		spots.append(Vector2(crowd[i] % r.size.x, crowd[i] / r.size.x))
	band["spots"] = spots
	return band


## The pixels of r (a band of the picture, w wide) whose fans are `whose` in v2_stands.gd's mask.
func _stands_crowd(r: Rect2i, whose: int, w: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for y in range(1, r.size.y - 1):
		var from := (y + r.position.y) * w + r.position.x
		for x in range(1, r.size.x - 1):
			if _stands.mask[from + x] == whose:
				out.append(y * r.size.x + x)
	return out


## v2 pitch condition (scripts/match/v2_pitch.gd): the home club's level picks it; the
## simulation gets the mud and bumps, the picture gets them painted on. Off for now (owner,
## 27 Nov: "revert the pitches as the mud and other bits look terrible"): every match is on the
## original pitch whatever match/pitch_wear says; --pitch-condition=good/worn/poor still turns it
## on, for work on it.
const MUD_COLOURS := [Color8(0x88, 0x66, 0x44), Color8(0x66, 0x55, 0x33), Color8(0x77, 0x77, 0x33)]
var _worn = null                # v2_pitch.gd, the worn patches and bumpy spots here; the picture's, and the ball's when the options say so
var _effects := false           # match/pitch_effects: the ball feels the weather and the bare patches
func _setup_pitch_wear() -> void:
	model.v2_pitch = null
	_worn = null
	# v2 (owner, 19 Dec): not over LAN, where the two computers' options may differ, nor in scripted runs unless asked.
	_effects = (bool(Settings.get_value("match", "pitch_effects")) and smoke_frames == 0 and not Lan.active() or "--pitch-effects" in OS.get_cmdline_user_args()) and not original_look
	var forced := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pitch-condition="): forced = a.get_slice("=", 1)
	if forced == "":
		# Bumps are for non-league pitches alone (owner, 19 Dec: "no league two should have bumpy pitches"; until then option
		# match/small_ground_bumps gave them to small league grounds too).
		if not _village.is_empty():
			# A non-league ground's own pitch: the grass of the disks' pitches wears; snow, plastic, a burnt or an all-mud pitch is as it is.
			var surface := OriginalAssets.surface()
			_worn = preload("res://scripts/match/v2_pitch.gd").new()
			_worn.setup_worn(String(_village.pitch) if surface in ["norm", "wet", "wembl"] else "", String(_village.name), surface == "wet", [45, 2], surface != "plastic")
			model.v2_pitch = _worn if _effects else null
		return
	var wear = preload("res://scripts/match/v2_pitch.gd").new()
	var home_team := OriginalAssets.side_team(0)
	var condition: int = ["good", "worn", "poor"].find(forced) if forced != "" else wear.level(home_team)
	wear.setup(maxi(condition, 0), home_team.name if home_team else "pitch")
	model.v2_pitch = wear


## v2 grounds (scripts/match/v2_ground.gd): no running track; smaller clubs' grounds are
## smaller and emptier. Option match/ground; scripted runs keep the original stadium unless
## --ground=original/stadium/half/small.
var _ground = null
var _ground_level := 2
var _led_score := [0, 0]
var _led = null   # v2 LED boards at a big club's ground (v2_led_boards.gd), or null
## v2 (owner, 19 Dec): the stands behind the goals and the non-league grounds (v2_stands.gd), or null: the
## picture then goes on STANDS_MORE px past each goal.
var _stands = null
var _village := {}              # Stadiums.village and the club's name, at a non-league ground
const STANDS_MORE := 124        # v2_stands.gd EXT
const STANDS_END := 236         # px of the picture behind each goal line then
static var _stands_kept := {}   # pictures made this session
func _setup_ground() -> void:
	_ground = null
	_village = {}
	var forced := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ground="): forced = a.get_slice("=", 1)
	var choice: String = Settings.get_value("match", "ground")
	if forced == "" and (choice == "original" or smoke_frames > 0):
		return
	_ground = preload("res://scripts/match/v2_ground.gd").new()
	if forced == "" and OriginalAssets.intl_match >= 0:
		forced = "stadium"
	if forced == "" and OriginalAssets.practice != "":
		forced = "training"   # practice: a training pitch, no stands (owner, 13 Dec)   # a tournament: a full stadium (owner, 11 Dec: "WC and Euro presentation needs ramping up")
	match forced:
		"original": _ground = null
		"stadium": _ground.by_club(0)
		"half": _ground.by_club(1)
		"small", "tiny": _ground.by_club(2)
		"training":
			_ground.by_club(2)
			_ground.kind = _ground.Kind.TRAINING
			if OriginalAssets.practice in ["penalty", "penalty_save"]:
				_ground.seat_rows = 4   # four rows of seats, empty (owner, 14 Dec)
		_:
			_ground.by_club(0 if choice == "no_track" else _ground_size_level())
	# Each club's own roof and levels (v2_ground.gd choose()), from its name, level and kit.
	var home_team := OriginalAssets.side_team(OriginalAssets.home_side())
	var level: int = 0 if _ground.kind == _ground.Kind.STADIUM and _ground.attendance >= 1.0 else (1 if _ground.kind == _ground.Kind.STADIUM else 2)
	if _ground.kind == _ground.Kind.SMALL and (forced == "tiny" or (forced in ["", "by_club"] and choice != "no_track" and _ground_size_level() >= 3)):
		level = 3
	var colour := Color8(0x8a, 0x90, 0x9a)
	var kit := OriginalAssets.side_kit(OriginalAssets.home_side())   # the home club's ground (17 Dec; was the human side's)
	var pal := Kits.palette(OriginalBinary.file("master.dex"))
	if not kit.is_empty() and pal.size() == Kits.COLOURS:
		colour = pal[kit.main & 15].colour
	var ground_seats := 80000 if OriginalAssets.intl_match >= 0 else (int(Stadiums.crowd(home_team, OriginalAssets.side_team(1 - OriginalAssets.home_side())).capacity) if home_team else 0)
	_ground.choose(home_team.name if home_team else "ground", level, colour, ground_seats)
	_ground.snow = OriginalAssets.surface() in ["snow", "thaw"]
	# A career club that has rebuilt its two sides: no rust on them (18 Dec, as StadiumPicture shows).
	if level > 0 and home_team and not OriginalAssets.c26_match.is_empty():
		var built: Array = Stadiums.bonus.get(home_team.name, [])
		if built.size() > 2 and built[2]:
			_ground.renew()
			level = mini(level, 2)
	_ground_level = level
	if forced == "" and choice != "no_track" and Stadiums.is_village(home_team):
		_village = Stadiums.village(home_team.name)
	for a in OS.get_cmdline_user_args():   # screenshots: --village=best/little,grass/dry/bare/muddy[,broad/mixed/pines/autumn]
		if a.begins_with("--village="):
			_village = {"ground": a.get_slice("=", 1).get_slice(",", 0), "pitch": a.get_slice("=", 1).get_slice(",", 1), "wood": a.get_slice("=", 1).get_slice(",", 2) if a.count(",") > 1 else ""}
	if not _village.is_empty():
		_village.name = home_team.name if home_team else "ground"
		for a in OS.get_cmdline_user_args():   # screenshots: --village-of=<club>, whose surroundings
			if a.begins_with("--village-of="): _village.name = a.get_slice("=", 1)
		_ground.by_club(2)
		_ground_level = 3
	for a in OS.get_cmdline_user_args():  # screenshots: --roof=sheet/colour/white, --tiers=1-3
		if a.begins_with("--roof="): _ground.roof_style = a.get_slice("=", 1)
		if a.begins_with("--tiers="): _ground.tiers = int(a.get_slice("=", 1))
		if a == "--weathered": _ground.weathered = true   # screenshots: an old roof (13 Dec)


## A kit colour as an LED would show it: dark colours lifted so they read on the black panel.
func _led_bright(c: Color) -> Color:
	return c.lerp(Color.WHITE, 0.35) if c.get_luminance() < 0.25 else c


## The pitch picture with the mud (dithered browns, lines kept) and bumps (darker grass specks).
func _worn_pitch(img: Image) -> Image:
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var wear = model.v2_pitch
	var cell: int = wear.CELL
	for row in wear.ROWS:
		for col in wear.COLS:
			var i: int = row * wear.COLS + col
			var b: int = wear.bumps[i]
			if not _mud_near(wear, col, row) and b == 0:
				continue
			for y in cell:
				for x in cell:
					var field := Vector2(col * cell + x, row * cell + y)
					var at := Vector2i((_world(field) - _pitch_offset()).floor())
					if at.x < 0 or at.y < 0 or at.x >= img.get_width() or at.y >= img.get_height():
						continue
					var c := img.get_pixelv(at)
					if c.r8 > 180:
						continue  # the white lines stay
					var hsh: int = ((at.x * 73856093) ^ (at.y * 19349663)) & 0x7fffffff
					var m := _mud_smooth(wear, field)
					if m > 0 and hsh % 256 < m * 9 / 10:
						img.set_pixelv(at, MUD_COLOURS[(hsh >> 8) % MUD_COLOURS.size()])
					elif b > 0 and (x - 8) * (x - 8) + (y - 8) * (y - 8) < 12 and hsh % 3 == 0:
						img.set_pixelv(at, c.darkened(0.25))
	return img


## Mud between cell centres, blended, so patches have soft ragged edges rather than squares.
func _mud_smooth(wear, field: Vector2) -> int:
	var cell: int = wear.CELL
	var g := field / cell - Vector2(0.5, 0.5)
	var c0 := Vector2i(g.floor())
	var f := g - Vector2(c0)
	var total := 0.0
	for dy in 2:
		for dx in 2:
			var col := clampi(c0.x + dx, 0, wear.COLS - 1)
			var row := clampi(c0.y + dy, 0, wear.ROWS - 1)
			var wgt := (f.x if dx == 1 else 1.0 - f.x) * (f.y if dy == 1 else 1.0 - f.y)
			total += wear.mud[row * wear.COLS + col] * wgt
	return int(total)


func _mud_near(wear, col: int, row: int) -> bool:
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var c := clampi(col + dx, 0, wear.COLS - 1)
			var r := clampi(row + dy, 0, wear.ROWS - 1)
			if wear.mud[r * wear.COLS + c] > 0:
				return true
	return false


## v2 (owner, 17 Dec: "show empty seats and small stadiums"): the home ground's size from its
## capacity (Stadiums.crowd; estimated from the side's overall when not listed): 35,000 and up a
## big stadium, 12,000 and up a middling one, else a small ground. Before, the human side's
## players' skill picked it (v2_pitch.gd level()). v2's figures.
func _ground_size_level() -> int:
	var h := OriginalAssets.home_side()
	var home := OriginalAssets.side_team(h)
	if home == null:
		return preload("res://scripts/match/v2_pitch.gd").level(OriginalAssets.side_team(0))
	return Stadiums.ground_level(home, int(Stadiums.crowd(home, OriginalAssets.side_team(1 - h)).capacity))


## The home ground's language (v2_adverts.gd): for its boards and how many flags its fans wave.
const Adverts := preload("res://scripts/match/v2_adverts.gd")
func _ground_language() -> String:
	for a in OS.get_cmdline_user_args():   # screenshots: --ground-language=es
		if a.begins_with("--ground-language="):
			return a.get_slice("=", 1)
	var spec := OriginalAssets.side_spec(OriginalAssets.home_side())
	return Adverts.language(OriginalAssets.side_country(OriginalAssets.home_side()) if spec.begins_with("c26:") else spec)


## A national team's side (its file holds nations), for the flags.
func _is_nation(side: int) -> bool:
	return OriginalAssets.side_spec(side).to_lower().contains("nation")


## v2 (owner, 18 Dec: "explore evening games with floodlights and the crowds and roofs are darker, this
## is experimental"): option match/evening: "off" (the default), "sometimes" (one fixture in four,
## always the same ones) or "always". Presentation only: the stands and roofs go dark, the pitch is
## lit from the four corners, and there is no sun to cast the stand's shadow.
var _evening := false
func _setup_evening() -> void:
	var choice := str(Settings.get_value("match", "evening"))
	var fixture := absi(hash([flow.names_fallback(0), flow.names_fallback(1), "evening"])) % 4 if flow else 1
	_evening = (choice == "always" or (choice == "sometimes" and fixture == 0)) and smoke_frames == 0 or OriginalAssets.evening or "--evening" in OS.get_cmdline_user_args()
	if original_look or OriginalAssets.practice != "":
		_evening = false


static var _pool: ImageTexture = null
const EVENING_SIDE := 46.0        # px of verge round the pitch still in the light
const EVENING_SOFT := 14.0        # px over which it goes dark
var _evening_edge := []           # the lit part's outline, and where the dark is full
var _evening_across := false


func _lit_shape(size: Vector2) -> Array:
	var turns := [26.0, 26.0, 26.0, 26.0]   # the corners' radius, clockwise from the top left
	if _stands != null and not _stands.is_village:
		var P := Stadiums.Part
		var order: Array = [P.SW, P.NW, P.NE, P.SE] if horizontal else [P.NW, P.NE, P.SE, P.SW]
		for i in 4:
			if _stands.corner_parts.has(order[i]):
				turns[i] = _stands.corner_r - 20.0
	var out := [PackedVector2Array(), PackedVector2Array()]
	for k in 2:
		var box := Rect2(Vector2.ZERO, size).grow(EVENING_SIDE + EVENING_SOFT * k)
		for i in 4:
			var at: Vector2 = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)][i]
			var r: float = turns[i] + EVENING_SOFT * k
			var mid: Vector2 = at + [Vector2(r, r), Vector2(-r, r), Vector2(-r, -r), Vector2(r, -r)][i]
			var cut: bool = _stands != null and _stands.angled and turns[i] > 30.0
			for m in 9:
				var a := PI + PI / 2.0 * (i + m / 8.0)
				var p := mid + Vector2.from_angle(a) * r
				if cut:   # the stand's own cut corner (v2_stands.gd _league_row)
					var way := Vector2.from_angle(a).abs()
					p = mid + Vector2.from_angle(a) * r / maxf(maxf(way.x, way.y), (way.x + way.y) / 1.41421)
				out[k].append(p)
	return out


## The floodlights' work on the pitch in an evening match (owner, 22 Dec: "players have 4 shadows as each corner of the stadium
## has a floodlight ... the 4 shadows are faint"): each man and the ball has a faint shadow away from each corner, longer and
## fainter the further the light. The sprites' own sun shadow is taken off (_night_sheet). Presentation only; v2's figures.
const FLOOD_OUT := 150.0          # px past the corner of the pitch
const FLOOD_HIGH := 850.0         # the shadow's length is the height times the distance over this
func _flood_shadows(at: Vector2) -> Array:
	var size := Vector2(1391, 912) if horizontal else Vector2(912, 1391)
	var out := []
	for c: Vector2 in [Vector2(-FLOOD_OUT, -FLOOD_OUT), Vector2(size.x + FLOOD_OUT, -FLOOD_OUT), size + Vector2(FLOOD_OUT, FLOOD_OUT), Vector2(-FLOOD_OUT, size.y + FLOOD_OUT)]:
		var away := at - c
		var far := away.length()
		out.append([away / maxf(far, 1.0) * clampf(far / FLOOD_HIGH, 0.45, 1.1), clampf(0.24 - far / 9000.0, 0.09, 0.2)])
	return out


var _night := {}                  # a sheet -> the same without its sun shadows
var _night_made := 0              # this frame's: two at most, so none is felt
func _night_sheet(sheet: Texture2D) -> Texture2D:
	if _night.has(sheet):
		return _night[sheet]
	if _night_made >= 2:
		return sheet
	_night_made += 1
	var img := sheet.get_image()
	img.convert(Image.FORMAT_RGBA8)
	var d := img.get_data()
	for i in range(3, d.size(), 4):
		if d[i] != 255 and d[i] != 0:
			d[i] = 0
	_night[sheet] = ImageTexture.create_from_image(Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d))
	return _night[sheet]


func _draw_flood_shadows(placed: Array, base: Transform2D) -> void:
	for item in placed:
		if item.size() < 4 or item[1].has("dot"):
			continue
		var e: Dictionary = item[1]
		if e.has("raw"):
			var src: Rect2 = item[3][1]
			var sheet := _night_sheet(tex[item[3][0]])
			if src.end.x > sheet.get_width() or (item.size() > 4 and not replaying and _shades.get(item[4], 0.0) > 0.0):
				continue
			var feet: Vector2 = item[2] - item[3][2] + Vector2(0, 2)
			for f in _flood_shadows(feet):
				var away: Vector2 = f[0]
				# His own outline laid on the grass: up the sprite is along the shadow.
				draw_set_transform_matrix(base * Transform2D(away.orthogonal().normalized() * -0.85, -away, feet))
				draw_texture_rect_region(sheet, Rect2(item[3][2] - Vector2(0, 2), src.size), src, Color(0, 0, 0, f[1]))
	draw_set_transform_matrix(base)
	if curr.has("ball") and tex.get("shadow"):
		for item in placed:
			if item.size() > 3 and item[1].get("tex", "") == "shadow":
				var ground: Vector2 = item[2] - item[3][2]
				var up: float = maxf(0.0, -(curr["ball"].off.y + 8.0))
				for f in _flood_shadows(ground):
					draw_texture_rect_region(tex["shadow"], Rect2(ground + Vector2(-8, -8) + f[0] * (up + 2.0), item[3][1].size), item[3][1], Color(1, 1, 1, f[1] * 2.0))


## Now and then a fan takes a picture with his phone (owner, 22 Dec: "the odd fan might be taking a photo so you'd see the
## flashlight"), more of them after a goal. Over the dark, where fans sit (each crowd band's spots).
var _flashes := []                # [where, seconds left]
var _flash_wait := 1.0
var _flash_rng := RandomNumberGenerator.new()
const FLASH := 0.16
## The odd bird, and the odd leaf coming down from the trees round a ground (the owner, 28 Dec: "have odd leave falling down too"), many more in an autumn
## wood: Forest.leaves says where they are at this moment. Picture only.
func _draw_leaves(visible: Rect2) -> void:
	var stands = _stands
	for leaf in stands.Forest.leaves(stands.wood, stands.wood_trees, stands.wood_at, Engine.get_physics_frames(), visible.grow(8.0), Rect2(0, 0, 1392, 912) if horizontal else Rect2(0, 0, 912, 1392)):
		var at: Vector2 = leaf[0]
		if leaf[2] > 0.5:      # its shadow, on the ground below it
			draw_rect(Rect2(at.round() + Vector2(1, 1), Vector2(2, 1)), Color(0, 0, 0, 0.25 * float(leaf[4])))
		draw_rect(Rect2((at - Vector2(0, leaf[2])).round(), leaf[3]), Color(leaf[1], float(leaf[4])))
	if _evening:
		return      # the birds have gone to roost
	for bird in stands.Forest.birds(stands.wood_trees, stands.wood_at, Engine.get_physics_frames(), visible.grow(12.0), Rect2(0, 0, 1392, 912) if horizontal else Rect2(0, 0, 912, 1392)):
		var pic: Texture2D = stands.Forest.bird_picture(bird[3], bird[2], bird[4])
		var at: Vector2 = bird[0].round() - Vector2(9, 9)
		var up := roundf(bird[1])
		if up > 1.0:      # its shadow, further from it the higher it is
			draw_texture(pic, at + Vector2(up * 0.35, up * 0.3).round(), Color(0, 0, 0, 0.22))
		draw_texture(pic, at - Vector2(0, up))
	if stands.dead_at.x > 0 and visible.grow(60.0).has_point(stands.dead_from):      # a woodpecker or a squirrel at the dead tree
		for q in stands.DeadTree.visitors(stands.dead_luck, Engine.get_physics_frames()):
			var pic: Texture2D = stands.DeadTree.visitor_picture(q[2], q[3], q[4])
			var at: Vector2 = (stands.dead_from + q[0]).round() - Vector2(11, 11)
			if q[1] > 6.0:
				draw_texture(pic, at + Vector2(q[1] * 0.35, q[1] * 0.3).round(), Color(0, 0, 0, 0.22))
			draw_texture(pic, at - Vector2(0, roundf(q[1])))


func _draw_phone_flashes(visible: Rect2) -> void:
	var dt := get_process_delta_time()
	_flash_wait -= dt
	if "--phones" in OS.get_cmdline_user_args():   # screenshots: many at once
		_flash_wait = minf(_flash_wait, 0.0)
	if _flash_wait <= 0.0 and not _crowd_bands.is_empty():
		var goal: bool = flow != null and flow.state == MatchFlow.State.GOAL
		_flash_wait = _flash_rng.randf_range(0.05, 0.25) if goal else _flash_rng.randf_range(0.5, 2.6)
		for tries in 24:
			var band: Dictionary = _crowd_bands[_flash_rng.randi() % _crowd_bands.size()]
			var spots: PackedVector2Array = band.get("spots", PackedVector2Array())
			if spots.is_empty():
				continue
			var at: Vector2 = _pitch_offset() + (band.rect as Rect2).position + spots[_flash_rng.randi() % spots.size()]
			if visible.has_point(at):
				_flashes.append([at, FLASH])
				break
	for f in _flashes:
		var k: float = clampf(f[1] / FLASH, 0.0, 1.0)
		if _pool:
			draw_texture_rect(_pool, Rect2(f[0] - Vector2(13, 13), Vector2(26, 26)), false, Color(0.85, 0.92, 1.0, 0.55 * k))
		draw_rect(Rect2(f[0].floor() - Vector2(3, 0), Vector2(7, 1)), Color(1, 1, 1, 0.7 * k))
		draw_rect(Rect2(f[0].floor() - Vector2(0, 3), Vector2(1, 7)), Color(1, 1, 1, 0.7 * k))
		draw_rect(Rect2(f[0].floor() - Vector2(1, 1), Vector2(3, 3)), Color(1, 1, 1, k))
		f[1] -= dt
	_flashes = _flashes.filter(func(f): return f[1] > 0.0)
func _draw_evening(visible: Rect2) -> void:
	var size := Vector2(1391, 912) if horizontal else Vector2(912, 1391)
	var dark := Color(0.01, 0.02, 0.09, 0.56)
	var dim := Color(0.02, 0.05, 0.14, 0.20)
	# The dark over the stands goes round the lit pitch, bent at the corners as the stands are (owner, 22 Dec, a drawing: "right
	# angle ... should be curve"), with a soft edge.
	if _evening_edge.is_empty() or _evening_across != horizontal:
		_evening_across = horizontal
		_evening_edge = _lit_shape(size)
	draw_colored_polygon(_evening_edge[0], dim)
	var middle := size / 2.0
	var n: int = _evening_edge[0].size()
	for i in n:
		var j := (i + 1) % n
		var p0: Vector2 = _evening_edge[0][i]
		var p1: Vector2 = _evening_edge[0][j]
		var q0: Vector2 = _evening_edge[1][i]
		var q1: Vector2 = _evening_edge[1][j]
		draw_polygon(PackedVector2Array([p0, p1, q1, q0]), PackedColorArray([dim, dim, dark, dark]))
		draw_colored_polygon(PackedVector2Array([q0, q1, middle + (q1 - middle) * 3.0, middle + (q0 - middle) * 3.0]), dark)
	if _pool == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d := clampf(1.0 - Vector2(x - 31.5, y - 31.5).length() / 31.5, 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 1.0, 0.92, d * d * (3.0 - 2.0 * d)))
		_pool = ImageTexture.create_from_image(img)
	for at: Vector2 in [Vector2(0.2, 0.2), Vector2(0.8, 0.2), Vector2(0.2, 0.8), Vector2(0.8, 0.8)]:
		var r := Vector2(size.x * 0.46, size.y * 0.40)
		draw_texture_rect(_pool, Rect2(size * at - r, r * 2.0), false, Color(1, 1, 1, 0.13))


## The share of the home ground's seats taken today (Stadiums.crowd).
func _crowd_share() -> float:
	var h := OriginalAssets.home_side()
	var c := Stadiums.crowd(OriginalAssets.side_team(h), OriginalAssets.side_team(1 - h))
	if "--log-crowd" in OS.get_cmdline_user_args():
		print("crowd today: %d of %d (%.2f)" % [int(c.attendance), int(c.capacity), float(c.share)])
	return clampf(float(c.share), 0.1, 1.0) if int(c.capacity) > 0 else 0.9


## Loads the pitch for the current view: v<surface>1 or h<surface>1 (same physics header).
func _load_pitch() -> void:
	var pitch_name := ("h" if horizontal else "v") + OriginalAssets.surface() + "1"
	tex["pitch"] = OriginalAssets.texture("res://assets/original/pitches/%s.png" % pitch_name)
	_free_crowd()
	_stands = null
	_crowd_band = CROWD_BAND
	_attendance = 1.0
	if _ground != null and _ground.kind != 0 and tex["pitch"]:
		# With the fans drawn (v2_crowd.gd), empty seats are theirs to show: the ground keeps its
		# stands full and the crowd leaves seats empty.
		# Owner, 28 Nov: "the stadiums need to be full up": nearly full at every club. 17 Dec
		# (owner: "lower division games and the crowds are too full, show empty seats"): as full
		# as the day's crowd (Stadiums.crowd: a big ground 80-100%, a small one a quarter to a
		# half); a tournament full.
		_attendance = 1.0 if OriginalAssets.intl_match >= 0 else _crowd_share()
		if Settings.get_value("match", "animated_crowd"):
			_ground.attendance = 1.0
		if OriginalAssets.practice != "":
			_attendance = 0.9 if _ground.crowded else 0.0
			_ground.attendance = 0.0
		if _village.is_empty():
			tex["pitch"] = ImageTexture.create_from_image(_ground.apply(tex["pitch"].get_image(), horizontal))
			_crowd_band = maxi(CROWD_BAND, _ground.depth)
		else:
			_attendance = maxf(_attendance, 0.5)
			_crowd_band = 170
	if model.v2_pitch != null and model.v2_pitch.condition != 0 and not model.v2_pitch.worn_on:
		tex["pitch"] = ImageTexture.create_from_image(_worn_pitch(tex["pitch"].get_image()))
	_goals = null
	_flags = null
	if not original_look and tex["pitch"]:
		_goals = preload("res://scripts/match/v2_goal.gd").new(horizontal)
		_flags = preload("res://scripts/match/v2_flags.gd").new()   # corner flags (7 Dec)
		var grass: Image = tex["pitch"].get_image()
		grass.convert(Image.FORMAT_RGBA8)
		_goals.erase(grass, _pitch_offset())
		_flags.erase(grass, _pitch_offset(), _world)
		tex["pitch"] = ImageTexture.create_from_image(grass)
	_make_stands()   # after the goals are taken off, so the mud goes under them
	# v2 (owner, 13 Dec): LED boards. Option match/led_boards (14 Dec, the owner: "an option for led
	# adverts or not"): false off, true at the big clubs' grounds, "all" at every ground.
	_led = null
	var led_forced := "--led-boards" in OS.get_cmdline_user_args()
	var led_setting = Settings.get_value("match", "led_boards")
	var led_here: bool = led_forced or (led_setting is String and led_setting == "all") or (led_setting is bool and led_setting and (_ground_level == 0 or _televised()))
	var printed_here: bool = not led_here and (Settings.get_value("match", "ground_adverts") and smoke_frames == 0 or "--printed-boards" in OS.get_cmdline_user_args())
	if not original_look and tex["pitch"] and _ground != null and _ground.kind != _ground.Kind.TRAINING and _village.is_empty() and (led_here or printed_here):
		_led = preload("res://scripts/match/v2_led_boards.gd").new(_ground_language(), randi() % 100000 if smoke_frames == 0 else 0)
		_led.find(tex["pitch"].get_image())
		if "--log-boards" in OS.get_cmdline_user_args():
			for found in _led.boards: print("board ", found)
		if not led_here:
			var club := OriginalAssets.side_team(OriginalAssets.home_side())
			_led.print_boards(clampi(_ground_level - 1, 0, 2), hash(club.name if club else "ground"))
			var lit: Array = OriginalAssets.c26_led if OriginalAssets.side_spec(OriginalAssets.home_side()).begins_with("c26:") else []
			for a in OS.get_cmdline_user_args():   # screenshots: --led-sides=w,n
				if a.begins_with("--led-sides="):
					lit = Array(a.get_slice("=", 1).split(","))
			if not (led_setting is bool and not led_setting):
				_led.light(lit, horizontal, tex["pitch"].get_size())
		var pal := Kits.palette(OriginalBinary.file("master.dex"))
		for side in 2:
			var team := OriginalAssets.side_team(side)
			var nm: String = AlteredClubs.team_name(team) if team else (flow.names[side] if flow else "")
			if side == 0:
				_led.home_name = _led.clean(nm)
			else:
				_led.away_name = _led.clean(nm)
			var kit := OriginalAssets.side_kit(side)
			if not kit.is_empty() and pal.size() == Kits.COLOURS:
				_led.colours[side] = [_led_bright(pal[kit.main & 15].colour), _led_bright(pal[kit.second & 15].colour)]
	# The bounce and roll: a v2 surface plays on its base pitch's (V2Surfaces).
	pitch = PitchMap.decode(OriginalBinary.file(("h" if horizontal else "v") + V2Surfaces.base(OriginalAssets.surface()) + "1.pit"))
	for a in OS.get_cmdline_user_args():  # --dump-pitch=<png>: the whole pitch picture as drawn
		if a.begins_with("--dump-pitch=") and tex["pitch"]:
			var whole: Image = tex["pitch"].get_image()
			whole.convert(Image.FORMAT_RGBA8)
			# The drawn crowd isn't in it: it is drawn on the graphics card (v2_crowd.gd); --shot shows it.
			whole.save_png(a.get_slice("=", 1))
	if _marks_on:
		_marks_new_overlay()  # the marks on the new view's picture


func _televised() -> bool:
	if OriginalAssets.intl_match >= 0 or not _village.is_empty():
		return false
	if not OriginalAssets.c26_match.is_empty() or OriginalAssets.side_spec(OriginalAssets.home_side()).begins_with("c26:"):   # a kept replay has only the team
		return OriginalAssets.c26_televised
	return OriginalAssets.side_spec(OriginalAssets.home_side()).get_slice(":", 0) in Stadiums.TELEVISED


## The stands behind the goals, or the whole of a non-league ground, and the pitch's worn patches, on the
## picture (v2_stands.gd). About a second's work the first time, so kept for the session, like v2_ground.gd's.
## The board behind the top goal, in the upright view: the wet, muddy and Wembley pictures (and dry, made from Wembley's) have it 16 px
## further back than the normal one, where v2's stand covered half of it (22 Dec, the owner at Munich Red on a dry pitch: "the top
## advertising is not led and looks odd"). Changes places with the grass in front of it, so it's where the normal pitch has it.
const END_BOARD := Rect2i(194, 18, 972, 16)
static func end_board_forward(img: Image) -> void:
	var lit := 0
	for x in range(END_BOARD.position.x, END_BOARD.end.x, 4):
		var c := img.get_pixel(x, END_BOARD.position.y + 2)
		lit += int(c.r8 == 0xcc and c.g8 == 0xcc and c.b8 == 0xee)
	if lit * 4 < END_BOARD.size.x / 2:
		return
	var front := Rect2i(END_BOARD.position + Vector2i(0, END_BOARD.size.y), END_BOARD.size)
	var grass := img.get_region(front)
	# Its lettering in the normal picture's colour, which V2LedBoards knows. Not taught there: #444455 is the players' tunnel's too, and
	# its roof was taken for a board (22 Dec, 1.3.22).
	for y in range(END_BOARD.position.y, END_BOARD.end.y):
		for x in range(END_BOARD.position.x, END_BOARD.end.x):
			var c := img.get_pixel(x, y)
			if c.r8 == 0x44 and c.g8 == 0x44 and c.b8 == 0x55:
				img.set_pixel(x, y, Color8(0x44, 0x44, 0x77))
	img.blit_rect(img.get_region(END_BOARD), Rect2i(Vector2i.ZERO, END_BOARD.size), front.position)
	img.blit_rect(grass, Rect2i(Vector2i.ZERO, END_BOARD.size), END_BOARD.position)


func _make_stands() -> void:
	_stands = null
	_weather.clip = PackedVector2Array()
	_weather.gap_end = true
	_weather.bends = [0.0, 0.0]
	_evening_edge = []
	if _ground == null or _ground.kind in [_ground.Kind.ORIGINAL, _ground.Kind.TRAINING] or original_look or tex.get("pitch") == null:
		return
	var t0 := Time.get_ticks_msec()
	var img: Image = tex["pitch"].get_image()
	if not horizontal and _village.is_empty():
		end_board_forward(img)
	var home_team := OriginalAssets.side_team(OriginalAssets.home_side())
	var club: String = home_team.name if home_team else "ground"
	var parts := {"corners": {}, "fresh": {}}
	if OriginalAssets.intl_match >= 0:   # a tournament's full stadium
		for p in Stadiums.CORNERS:
			parts.corners[p] = true
	else:
		var built: Array = Stadiums.bonus.get(club, []) if not OriginalAssets.c26_match.is_empty() else []
		var seats: int = int(built[0]) if not built.is_empty() and int(built[0]) > 0 else (Stadiums.seats_of(home_team) if home_team else 20000)
		parts = Stadiums.parts(club, seats, built[3] if built.size() > 3 else [])
	for a in OS.get_cmdline_user_args():   # screenshots: --corners=0 none, 1 all, or the parts by number; --new-parts the same
		if a.begins_with("--corners=") or a.begins_with("--new-parts="):
			var what := {}
			var v := a.get_slice("=", 1)
			for p in (Stadiums.CORNERS if v == "1" else (Array(v.split(",")).map(func(n): return int(n)) if v != "0" else [])):
				what[p] = true
			parts["corners" if a.begins_with("--corners=") else "fresh"] = what
	var worn_key := [_worn.look, _worn.wet, _worn.spots] if _worn != null else []
	var corners: String = "round" if OriginalAssets.intl_match >= 0 else preload("res://scripts/match/v2_stands.gd").corner_style(club, _ground.kind == _ground.Kind.STADIUM)
	var trees: String = Stadiums.corner_wood(club) if _village.is_empty() and _ground.kind == _ground.Kind.SMALL and OriginalAssets.intl_match < 0 and parts.corners.size() < 4 else ""
	for a in OS.get_cmdline_user_args():   # screenshots: --corner-trees=broad/mixed/pines/autumn
		if a.begins_with("--corner-trees="):
			trees = a.get_slice("=", 1)
	var key := str([Season.now, horizontal, _village, parts, trees, corners, worn_key, _ground.kind, _ground.roof_style, _ground.tiers, _ground.club_colour, _ground.weathered, _ground.rust_from, _ground.snow, _ground.fronts, _ground.roofs, hash(img.get_data())])
	if not _stands_kept.has(key):
		if _stands_kept.size() >= 4:
			_stands_kept.erase(_stands_kept.keys()[0])
		var made = preload("res://scripts/match/v2_stands.gd").new()
		if _village.is_empty():
			made.league(img, horizontal, _ground, parts, corners)
			if trees != "":
				made.corner_trees(trees)
		else:
			made.seat_colour = _ground.club_colour.darkened(0.15).to_rgba32() >> 8
			made.village(img, horizontal, String(_village.ground), String(_village.name), String(_village.get("wood", "")))
		if _worn != null:
			made.pitch(_worn)
		_stands_kept[key] = [made, made.done()]
		made.ground = null
	_stands = _stands_kept[key][0]
	if not _stands.is_village:   # the stand's shadow keeps to the grass
		_weather.clip = _stands.grass_shape()
		_weather.seats = _stands.seats_shape()
		_weather.gap_end = _stands.sunny_gap()
		_weather.bends = _stands.shadow_bends()
		_weather.bend_cut = _stands.angled
	if "--log-crowd" in OS.get_cmdline_user_args():
		print("stands: %d ms" % (Time.get_ticks_msec() - t0))
	for a in OS.get_cmdline_user_args():   # pictures: --whole-ground=<file.png>, all of it from above, before the crowd comes in
		if a.begins_with("--whole-ground="):
			_stands_kept[key][1].save_png(a.get_slice("=", 1))
	tex["pitch"] = ImageTexture.create_from_image(_stands_kept[key][1])


## Test hook (--test-shot=N): at tick N, fire the ball at the top goal with the keeper moved
## aside, to exercise the original goal-frame and scoring path.
func _test_shot() -> void:
	model.opposing_keeper.movement.fixed_position = Vector2i(300 << 16, 40 << 16)
	for a in OS.get_cmdline_user_args():  # --test-keeper=x,y: where the keeper stands instead
		if a.begins_with("--test-keeper="):
			var k := a.get_slice("=", 1).split(",")
			model.opposing_keeper.movement.fixed_position = Vector2i(int(k[0]) << 16, int(k[1]) << 16)
	model.has_ball = false
	model.ball_motion.position_fixed = Vector2i(440 << 16, 40 << 16)
	model.ball_motion.height_fixed = 0
	model.ball_motion.velocity_fixed = Vector2i(0, -(6 << 16))
	flow.last_toucher = [0, model.controlled_index + 1]  # credited, so the scorer celebrates


## Ball physics come from the displayed pitch's header, as in the original ($9c82 copies
## bounce, friction and bump from the loaded .pit). reset() replaces ball_motion, so reapply.
## How far the match has gone: 0 at kick-off, 1 at full time.
func _match_share() -> float:
	if _weather_at >= 0.0:
		return _weather_at
	var period := maxf(float(flow.period_length()), 1.0)
	var elapsed := period - float(flow.clock.get("elapsed_counter", period))
	return clampf((float(mini(flow.half, 2) - 1) + clampf(elapsed / period, 0.0, 1.0)) / 2.0, 0.0, 1.0)


## Whether the ball skids now: a wet pitch, or one the weather has made wet or dried since kick-off (option match/weather_pitch, 24 Dec;
## with match/pitch_effects). Mud, snow and plastic play as they are.
func _wet_now() -> bool:
	var surface := OriginalAssets.surface()
	if flow == null or not Settings.get_value("match", "weather_pitch") or not surface in ["norm", "wembl", "dry", "wet"]:
		return surface in ["wet", "thaw"]
	return _weather.wetness(_match_share()) > 0.5


func _apply_pitch() -> void:
	if pitch and pitch.ok():
		var play := [pitch.bounce_multiplier, pitch.friction_shift]
		if _effects and _wet_now():
			play = preload("res://scripts/match/v2_pitch.gd").WET   # v2 (19 Dec): the disks' wet pitch plays as the dry one
		model.ball_motion.bounce_multiplier = play[0]
		model.ball_motion.friction_shift = play[1]
		if _worn != null:
			_worn.base = play


## Who plays in each match slot of a side now (substitutes included: MatchFlow.on_pitch).
func _xi(side: int) -> Array:
	if flow and not (flow.on_pitch[side] as Array).is_empty():
		return flow.on_pitch[side]
	var t: TeamFile.Team = home if side == 0 else away
	return t.lineup() if t else []


## Human side's match slots are shirts 1-11 in order (team loader $bb7e), so the
## controlled slot gives the shirt number and name. Score and clock will be added when
## v1 wires its goal-event and match-clock modules into the match flow.
var _shades := {}     # actor id -> how dark he is drawn in the tunnel (MatchFlow.tunnel_shade)
var _name_side := 0   # whose player _controlled_name() last named (the bar's colour)


func _controlled_name() -> String:
	if home == null:
		return ""
	# v2 (owner, 8 Dec: "when the opposition player has the ball his name isn't shown"): the
	# opponents' man on the ball, or their keeper holding it, instead of your controlled player.
	var opp := -1
	_name_side = 0
	# 22 Dec: at a set piece, the man taking it.
	var taker: Array = flow.set_piece_taker() if flow else []
	if not taker.is_empty():
		_name_side = int(taker[0])
		var side_xi := _xi(_name_side)
		if int(taker[1]) < 0 or int(taker[1]) >= side_xi.size():
			return ""
		return "%d  %s" % [BestLineup.number(side_xi[int(taker[1])], OriginalAssets.side_team(_name_side)), side_xi[int(taker[1])].name]
	if model.opponents and model.opponents.owner > 0:
		opp = model.opponents.owner
	elif model.opposition_keeper_holds():
		opp = 0
	elif Lan.role == "client" and model.opponents and not model.has_ball:
		opp = model.opponents.controlled if model.opponents.controlled > 0 else model.opponents.nearest   # your own man, on the computer that joined
	if opp >= 0:
		var their := _xi(1)
		if opp < their.size():
			_name_side = 1
			return "%d  %s" % [BestLineup.number(their[opp], OriginalAssets.side_team(1)), their[opp].name]
	var xi := _xi(0)
	# players[] holds roles 1-10 (the keeper, slot 0, is not in it), so slot = index + 1.
	var i: int = model.controlled_index + 1
	if i < 0 or i >= xi.size():
		return ""
	return "%d  %s" % [BestLineup.number(xi[i], OriginalAssets.side_team(0)), xi[i].name]


## v2 option match/both_names (28 Dec, the owner: "at the top of the screen not have just the last player who touched the ball but
## the last on both sides, so each team has their own"): a side's man taking the set piece, else its last on the ball; before it
## has touched the ball, your own controlled player ("" for the computer's side). short: his surname only.
func _side_name(side: int, short := false) -> String:
	var slot: int = flow.last_man[side]
	var taker: Array = flow.set_piece_taker()
	if not taker.is_empty() and int(taker[0]) == side and int(taker[1]) >= 0:
		slot = int(taker[1])
	elif slot < 0 and side == 0 and model.home_cpu == null:
		slot = model.controlled_index + 1
	var xi := _xi(side)
	if slot < 0 or slot >= xi.size():
		return ""
	var name := String(xi[slot].name)
	if short:
		name = name.replace(".", ". ").strip_edges()
		name = name.get_slice(" ", name.get_slice_count(" ") - 1)
	return "%d  %s" % [BestLineup.number(xi[slot], OriginalAssets.side_team(side)), name]


## The side with the ball, or that had it last: its name the brighter.
func _names_lit() -> int:
	var taker: Array = flow.set_piece_taker()
	return int(taker[0]) if not taker.is_empty() else int(flow.last_toucher[0])


## Both names on the floating display: the home team's left of the middle, the away team's right, each in its colour; clear of the radar.
func _draw_both_names(size: Vector2, k: float, fs: int, font: Font, colours: Array) -> void:
	var gap := 9.0 * k
	var room := size.x / 2.0 - gap - 4.0 * k
	if Settings.get_value("match", "scanner") != "off" and _radar_slot % 3 == 0:
		var kr := maxf(floorf(size.y / 256.0), 1.0)   # as _draw_hud places it
		room -= 13.0 * kr + (48.0 if not horizontal else 74.0) * kr * float(Settings.get_value("match", "radar_size"))
	for i in 2:
		var side: int = flow.first if i == 0 else 1 - flow.first
		var text := _side_name(side).to_upper()
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
			text = _side_name(side, true).to_upper()
		var small := fs
		while small > 8 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x > room:
			small -= 1
		if text == "":
			continue
		var c: Color = (colours[side] as Color).lerp(Color.WHITE, 0.35)
		if side != _names_lit():
			c.a = 0.8
		var x := size.x / 2.0 - gap - room if i == 0 else size.x / 2.0 + gap
		_shadow_string(font, Vector2(x, 13.0 * k), text, HORIZONTAL_ALIGNMENT_RIGHT if i == 0 else HORIZONTAL_ALIGNMENT_LEFT, room, small, c, k)


func _input(event: InputEvent) -> void:
	controls.handle_event(event)  # pad selection (v1 GoalPlayerInput)
	# Pad buttons (Steam Deck): A is fire (GoalPlayerInput). Y replay, X save replay,
	# L1/R1 zoom (replay speed while replaying), Back/Select leaves.
	if event is InputEventJoypadButton and event.pressed:
		var key := KEY_NONE
		match event.button_index:
			# Y: the replay, or with its option on a bicycle kick while the ball is in play.
			JOY_BUTTON_Y: key = KEY_I if _bicycle_live() and controls.fire_button != JOY_BUTTON_Y else KEY_ENTER
			JOY_BUTTON_X: key = KEY_S
			JOY_BUTTON_LEFT_SHOULDER: key = KEY_3 if replaying else KEY_NONE  # zoom: see _pad_zoom()
			JOY_BUTTON_RIGHT_SHOULDER: key = KEY_1 if replaying else KEY_NONE
			JOY_BUTTON_BACK: key = KEY_ESCAPE
			# R3: the radar's size, or the replay at any time when Y is the bicycle kick (the owner, 29 Dec).
			JOY_BUTTON_RIGHT_STICK: key = KEY_ENTER if model.v2_slide.bicycle.on else KEY_R
			# B: v2 test chip; with the substitution panel open, it closes the panel.
			JOY_BUTTON_B: key = KEY_H if _hl_index >= 0 else KEY_ESCAPE if _quit_ask else (KEY_U if _sub_open else KEY_L)
			# Substitutions (owner, 7 Dec): Start or L3. At a stoppage (throw-in, corner, free kick,
			# goal kick, kick-off) the panel opens; in play it opens for the tactic, where one can be booked for
			# the next stoppage; during a replay it opens after that. Pressed again, it closes. (D-pad left was tried and
			# dropped: it took over passing left at the kick-off.) Start was the radar size, now R3.
			JOY_BUTTON_LEFT_STICK, JOY_BUTTON_START:
				if event.device == controls.device:
					key = KEY_U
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
		KEY_H when _hl_index >= 0:
			# v2 (owner, 18 Dec: "can the highlighted goals at the end be seen vertically and also horizontally?"):
			# this goal again from its start in the other view; the match's own view is put back after them.
			_highlights[_hl_index]["horizontal"] = not horizontal
			_hl_index -= 1
			_next_highlight()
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
		KEY_U:
			_toggle_sub_panel()
		KEY_I when _bicycle_live():
			model.v2_slide.bicycle.asked = true
		KEY_L:
			if not replaying and not _lob_on:
				_chip_pending = CHIP_WAIT
		KEY_N:
			_toast = "SOUNDS NOTED: " + _note_sounds()
			_toast_time = 6.0
		KEY_F4:
			Settings.set_value("match", "show_fps", not Settings.get_value("match", "show_fps"))
		KEY_F3:
			original_look = not original_look
			Settings.set_value("match", "original_look", original_look)
		KEY_EQUAL, KEY_KP_ADD when replaying:
			_replay_zoom = minf(_replay_zoom * 1.25, REPLAY_ZOOM.y)
		KEY_MINUS, KEY_KP_SUBTRACT when replaying:
			_replay_zoom = maxf(_replay_zoom / 1.25, REPLAY_ZOOM.x)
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
				_save_replay()
				replay_note = "  SAVED"
			elif viewing and ReplayStore.offered != "":
				replay_note = "  KEPT" if ReplayStore.keep(ReplayStore.offered) != "" else "  COULD NOT BE KEPT"
				ReplayStore.offered = ""
		KEY_ESCAPE:
			if viewing:
				ReplayStore.return_screen = "replays"
				ReplayStore.offered = ""
				OriginalAssets.select_teams(Settings.get_value("match", "home"), Settings.get_value("match", "away"))   # not the replay's
				get_tree().change_scene_to_file("res://scenes/main.tscn")
			elif replaying:
				if _hl_index >= 0:
					_hl_index = _highlights.size() - 1   # Esc: skip the rest of the highlights
				_stop_replay()
			else:
				_quit_ask = not _quit_ask   # asked first; Esc / Back again carries on
				_quit_last_fire = true      # fire must be let go first


func _scale() -> float:
	return get_viewport_rect().size.y / ORIGINAL_SIZE.y * zoom * auto_zoom * (_replay_zoom if replaying else goal_zoom)


## The original's Scale: Auto (Options, text.eng $4e), from the footage: the view is zoomed out
## for goal kicks (session 1 frame 653, session 6 frame 950) and penalties (session 6 frame
## 830), and back to normal once the ball is kicked (session 6 frame 965). A keeper's save
## doesn't zoom out (session 6 frames 1200, 2040). v2 zooms out from the out-of-play pause
## before a goal kick and from the penalty set-up until play restarts.
## Traced 1 Dec (SR): Scale (options.men buttons 80-82, A5-$4c56) Auto sets the auto flag A5-$4a6
## ($14f82); each set piece's match routine then saves the scale and, with the flag, zooms out
## ($78de(1)), and puts the saved scale back when it ends: corners ($17812/$1792c), goal kicks
## ($184b0/$18516), throw-ins ($1c8cc/$1ca5a), free kicks ($1d542 and $1d750/$1d7d8) and
## penalties ($1df3c/$1e03c). The keeper-catch routine ($182f0) zooms out only when the keeper's
## +$166 word is above 0, not for every catch, as the footage shows; v2 leaves catches alone.
## v2 zooms out for the corner and throw-in from the out-of-play pause, as it does for goal kicks.
## The original switches between its two pitch scales at once; v2 eases over
## AUTO_ZOOM_SECONDS instead (owner, 25 Nov: 0.33 s linear was too quick).
const AUTO_ZOOM_SECONDS := 1.5
var _auto_zoom_t := 0.0             # 0 = normal zoom, 1 = zoomed out; auto_zoom follows it eased


## True while the original's Scale: Auto would show the zoomed-out view.
func auto_zoom_wanted() -> bool:
	if flow.state in [MatchFlow.State.GOAL_KICK, MatchFlow.State.PENALTY, MatchFlow.State.CORNER,
			MatchFlow.State.THROW_IN, MatchFlow.State.FREE_KICK]:
		return true
	return flow.state == MatchFlow.State.OUT and flow._restart.get("kind", "") in ["goal_kick", "corner", "throw_in"]


func _auto_zoom(delta: float) -> void:
	var out: bool = auto_zoom_wanted() and Settings.get_value("match", "auto_zoom") and not viewing
	_auto_zoom_t = move_toward(_auto_zoom_t, 1.0 if out else 0.0, delta / AUTO_ZOOM_SECONDS)
	auto_zoom = lerpf(1.0, _auto_zoom_out(), smoothstep(0.0, 1.0, _auto_zoom_t))


## v2 option match/goal_zoom (owner, 22 Dec: "when a goal is scored maybe zoom in a bit to the scorers and fans"): once the camera
## follows the scorer it eases in to GOAL_ZOOM, and back out as play returns. Presentation only.
const GOAL_ZOOM := 1.6
const GOAL_ZOOM_SECONDS := 1.2
const GOAL_LOOK := 55.0     # px the view moves past him towards the stand, so his fans are in it
var goal_zoom := 1.0
var _goal_zoom_t := 0.0


func _goal_zoom(delta: float) -> void:
	var near: bool = flow != null and flow.state == MatchFlow.State.GOAL and flow.camera_focus() != null \
			and Settings.get_value("match", "goal_zoom") and not viewing and not original_look
	_goal_zoom_t = 0.0 if replaying else move_toward(_goal_zoom_t, 1.0 if near else 0.0, delta / GOAL_ZOOM_SECONDS)
	goal_zoom = lerpf(1.0, GOAL_ZOOM, smoothstep(0.0, 1.0, _goal_zoom_t))


## The middle of the view (simulation pixels) moved from where the camera is to the scorer and his fans, as the zoom goes in.
func _goal_centre(centre: Vector2, t: float) -> Vector2:
	if _goal_zoom_t <= 0.0 or flow._celebration.is_empty() or not flow._celebration.has("target"):
		return centre
	var id: int = flow._celebration.movement.get_instance_id()
	if not prev.has(id) or not curr.has(id):
		return centre
	var to := Vector2(flow._celebration.target)
	var edges := {Vector2(-1, 0): to.x, Vector2(1, 0): FIELD_W - to.x, Vector2(0, -1): to.y, Vector2(0, 1): FIELD_H - to.y}
	var out := Vector2(-1, 0)
	for e in edges:
		if edges[e] < edges[out]:
			out = e
	return centre.lerp(_lerp(prev[id].at, curr[id].at, t) + out * GOAL_LOOK, smoothstep(0.0, 1.0, _goal_zoom_t))


## How far Scale: Auto zooms out: the original's half scale, but a free kick close enough to
## shoot from (OriginalSetPieces.direct_free_kick, the edge of the box) only to FREE_KICK_NEAR_ZOOM, so the
## wall, the keeper and the goal stay big (owner, 13 Dec: "too zoomed out"; v2, presentation only).
const FREE_KICK_NEAR_ZOOM := 0.8


func _auto_zoom_out() -> float:
	if flow and flow.state == MatchFlow.State.FREE_KICK and flow._restart.has("spot"):
		var team := int(flow._restart.get("team", 0))
		if OriginalSetPieces.direct_free_kick(Vector2i(flow._restart.spot), MatchFlow._goal_y(team)):
			return FREE_KICK_NEAR_ZOOM
	return 0.5


## One tick's draw list: id -> {at (world point), and either tex + src + off (ball, shadow) or
## raw pose + anchor (players, keepers; resolved per view by _sprite)}.
func _snapshot() -> void:
	# A substitute gets his own look (the name's pick, or the one set for him).
	while flow and _subs_seen < flow.subs_log.size():
		var sub: Dictionary = flow.subs_log[_subs_seen]
		_subs_seen += 1
		var slot := int(sub.slot)
		var mover = null
		if int(sub.side) == 0 and slot - 1 >= 0 and slot - 1 < model.v2_stars.size():
			model.v2_stars[slot - 1] = GoalSimulation.star_grade(PlayerRating.of(sub.on))   # the substitute's own control
		if int(sub.side) == 0 and slot - 1 < model.players.size():
			mover = model.players[slot - 1]
		elif int(sub.side) == 1 and slot - 1 < model.opponents.actors.size():
			mover = model.opponents.actors[slot - 1].movement
			if not model.v2_stars.is_empty():
				model.opponents.actors[slot - 1].star = GoalSimulation.star_grade(PlayerRating.of(sub.on))
		if mover:
			_looks.erase(mover.get_instance_id())
			_tails.erase(mover.get_instance_id())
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
		if location.x < -1000.0 or flow.in_tunnel(actor):
			continue  # sent off (MatchFlow.SENT_OFF_X), or gone down the tunnel at the break
		var id: int = actor.get_instance_id()
		_shades[id] = flow.tunnel_shade(actor)
		if actor == model.opposing_keeper.movement or actor == model.v2_keeper.movement:
			var keeper: OriginalKeeperActor = model.opposing_keeper if actor == model.opposing_keeper.movement else model.v2_keeper
			# The shoot-out's away kicks: the keeper in the one goal is the home side's (MatchFlow.shootout_swap).
			var kside := (1 if keeper == model.opposing_keeper else 0) ^ (1 if flow and flow.shootout_swap else 0)
			list[id] = {"raw": keeper.pose, "keeper": true, "anchor": Vector2(keeper.anchor), "at": location,
				"save": String(keeper.save_kind) if keeper.mode in ["save", "recovery"] else "",
				"kside": kside, "who": Vector2i(kside, 0)}
			if varied_looks:
				list[id]["look"] = _keeper_look(kside)
			continue
		var enemy := enemy_movements.find(actor) >= 0
		var anchor := Vector2(8, 21)
		var action_actor: OriginalOutfieldActor = model.opponents.actors[enemy_movements.find(actor)] if enemy else model.player_actors[model.players.find(actor)]
		if action_actor.interruption.animation != "normal":
			anchor = Vector2(action_actor.interruption.anchor)
		elif enemy and model.v2_ai_slide.active(enemy_movements.find(actor)):
			anchor = model.v2_ai_slide.anchor(enemy_movements.find(actor))
		elif not enemy and model.v2_home_slide.active(model.players.find(actor)):
			anchor = model.v2_home_slide.anchor(model.players.find(actor))   # computer v computer
		elif action_actor.header.active:
			anchor = Vector2(action_actor.header.anchor)
		elif not enemy and model.v2_slide.active() and actor == model.v2_slide.movement:
			anchor = model.v2_slide.anchor()
		elif flow and flow.set_piece_anchor(actor) != null:
			anchor = flow.set_piece_anchor(actor)
		list[id] = {"raw": actor.pose, "side": "s2" if enemy else "s1", "anchor": anchor, "at": location,
			"marker": actor == model.movement,
			"who": Vector2i(1 if enemy else 0, (enemy_movements.find(actor) if enemy else model.players.find(actor)) + 1)}
		var kit_xi := _xi(1 if enemy else 0)
		var kit_slot: int = (enemy_movements.find(actor) if enemy else model.players.find(actor)) + 1
		if kit_slot < kit_xi.size():
			list[id]["kit"] = Vector2i(1 if enemy else 0, BestLineup.number(kit_xi[kit_slot], OriginalAssets.side_team(1 if enemy else 0)))
		if varied_looks:
			if not _looks.has(id):
				var slot: int = (enemy_movements.find(actor) if enemy else model.players.find(actor)) + 1
				var side := 1 if enemy else 0
				# A look set in the team editor or a data pack wins over the name's pick.
				var lineup: Array = _xi(1 if enemy else 0)
				# The club and the player's name (PlayerFaces.look_key), as the menus' heads use
				# (8 Dec; before, the side's label and the name, so menus couldn't match).
				var club: TeamFile.Team = home if side == 0 else away
				var who := PlayerFaces.look_key(club.name if club else str(side), lineup[slot].name if slot < lineup.size() else (flow._player_name(side, slot) if flow else str(slot)))
				var set_look: Dictionary = lineup[slot].look if slot < lineup.size() else {}
				_looks[id] = Looks.with_set(Looks.look_for(who), set_look)
				_queue_look("s2" if enemy else "s1", _looks[id])
				_tails[id] = Looks.has_tail(set_look, who) or "--ponytails" in OS.get_cmdline_user_args()  # screenshots: all
			var look: Vector4i = _looks[id]
			list[id]["look"] = Vector4i(look.x, look.y, look.z, 1 if Looks.blinking(look, Engine.get_physics_frames()) else 0)
			if _tails.get(id, false):
				list[id]["tail"] = true
	if _touchline_on:
		for i in _touchline.people.size():
			var person: Dictionary = _touchline.people[i]
			if person.get("hidden", false):
				continue
			var police: bool = person.kind == "police"
			list["tl%d" % i] = {"raw": _touchline.cell(person), "side": "police" if police else "steward",
				"anchor": Vector2(8, 21), "at": person.at, "touchline": true, "helmet": police}
			if varied_looks:
				var tl_look := Looks.look_for("touchline:%d:%s" % [i, flow.names_fallback(0) if flow else ""])
				list["tl%d" % i]["look"] = Vector4i(tl_look.x, tl_look.y, tl_look.z, 0)
	if _dugouts_on:
		# The managers and coaches in front of their dugouts (v2_dugouts.gd staff()): they turn to the
		# ball, or to the player they point at. Worked out in first-half pixels, then turned with the ends
		# (_view_pose turns every pose with the view and the change of ends).
		var turned := func(p: Vector2) -> Vector2: return Vector2(FIELD_W - p.x, FIELD_H - p.y) if _ends_swapped else p
		var goal_by := int(flow.goals.back().side) if flow and flow.state == MatchFlow.State.GOAL and not flow.goals.is_empty() else -1
		if "--test-cheer" in OS.get_cmdline_user_args():
			goal_by = 0
		_dugouts.cheer = goal_by
		for side in 2:
			for who in _dugouts.staff_count():
				var st: Dictionary = _dugouts.staff(side, who, model.frame)
				var to: Vector2 = turned.call(Vector2(model.ball))
				if goal_by >= 0:
					st.walk = 0
					st.arms = _dugouts.Arms.NONE if goal_by == side else (_dugouts.Arms.WIDE if who != 2 else _dugouts.Arms.NONE)
					st.shout = goal_by == side
				elif flow and not flow.state in [MatchFlow.State.PLAY, MatchFlow.State.CORNER, MatchFlow.State.FREE_KICK, MatchFlow.State.THROW_IN, MatchFlow.State.GOAL_KICK]:
					st.arms = _dugouts.Arms.NONE
					st.shout = false
				elif st.arms == _dugouts.Arms.POINT:
					var mates: Array = enemy_movements if side == 1 else model.players
					if int(st.player) < mates.size():
						var mate: Vector2 = mates[int(st.player)].position_pixels()
						if mate.x > -100.0:
							to = turned.call(mate)
				var way: Vector2 = to - st.at
				var facing := posmod(int(roundf(atan2(way.x, -way.y) / (PI / 4.0))), 8)
				if int(st.walk) != 0:
					facing = 4 if int(st.walk) > 0 else 0
				var raw := posmod(facing - (4 if _ends_swapped else 0), 8)
				if int(st.walk) != 0:
					raw = 8 + raw * 8 + (int(st.step) / 6) % 8
				var key := "staff%d%d" % [side, who]
				var glad := -1.0
				if goal_by == side:   # he claps where he stands
					glad = V2Cheer.clap(500 + side * 10 + who, model.frame)
				var spot: Vector2 = turned.call(st.at)   # _world turns it back
				list[key] = {"raw": raw, "side": "manager" if who == 0 else "coach%d" % side, "anchor": Vector2(8, 21), "at": spot, "touchline": true}
				list[key]["sleeve"] = SUIT if who == 0 else _coach_tops[side]     # as he claps
				if goal_by == side:
					list[key]["cheer"] = glad
				elif int(st.arms) != _dugouts.Arms.NONE:
					list[key]["arms"] = [int(st.arms), _world(turned.call(to)) - _world(spot), bool(st.shout),
						SUIT if who == 0 else _coach_tops[side]]
				if varied_looks:
					var boss: TeamFile.Team = (home if side == 0 else away) if who == 0 else null    # the same man in the line-ups and with the cup
					var sl := Looks.look_for(PlayerFaces.manager_key(boss) if boss else "staff:%d:%d:%s" % [side, who, flow.names_fallback(side) if flow else ""])
					list[key]["look"] = Vector4i(sl.x, sl.y, sl.z, 0)
	if _referee_on and not _referee.hidden:
		list["referee"] = {"raw": _referee.cell(), "side": "referee", "anchor": Vector2(8, 21), "at": _referee.at, "touchline": true}
		if _referee.card() > 0:
			list["referee"]["card"] = _referee.card()
		if varied_looks:
			# His own skin and hair, some bald (Looks.referee_look; 7 Dec): the original's named
			# referee always looks the same, a random one by the fixture.
			if _referee_look == Vector4i(-1, -1, -1, -1):
				_referee_look = Looks.referee_look(str(OriginalAssets.match_referee) if OriginalAssets.match_referee >= 0
					else "%s v %s" % [flow.names[0], flow.names[1]])
			var rl := _referee_look
			list["referee"]["look"] = Vector4i(rl.x, rl.y, rl.z, 1 if Looks.blinking(rl, Engine.get_physics_frames()) else 0)
	var height: int = model.ball_motion.height_fixed
	if (height >> 16) > 1:
		list["shadow"] = {"tex": "shadow", "src": Rect2(0, 0, 16, 16), "layer": -1,
			"at": model.ball, "off": Vector2(-8, -8) + CameraMotion.shadow_height_offset(height)}
	# Corner / throw-in aim: the original's four preview marks along the ball's flight.
	var marks := flow.aim_preview(model) if flow else []
	var hint: Color = Color(0, 0, 0, 0)
	if flow and not marks.is_empty():
		hint = flow.corner_hint(model) if flow.state == MatchFlow.State.CORNER else flow.free_kick_hint(model)
	for i in marks.size():
		var at := Vector2(marks[i].position) / 65536.0
		list["aim%d" % i] = {"dot": true, "layer": 1, "at": at, "off": CameraMotion.ball_height_offset(int(marks[i].height))}
		if hint.a > 0.0:
			list["aim%d" % i]["colour"] = hint
	list["ball"] = {"tex": "ball", "src": Rect2(CameraMotion.ball_frame(height) * 16, 0, 16, 16), "layer": 1,
		"at": model.ball, "off": Vector2(-8, -8) + CameraMotion.ball_height_offset(height), "spin": _roll_ball(height)}
	var held: Array = _held_ball()
	if not held.is_empty():
		list["ball"].at = held[0]
		list["ball"].off += held[1]
	curr = list
	# The camera's fixed-point position keeps its 1/8 easing fraction; the original
	# displays whole pixels (camera_motion.position_pixels()), which original_look restores.
	curr_camera = Vector2(camera_motion.position_fixed) / 65536.0


## Horizontal view: the pitch turned a quarter clockwise, so the human side attacks to the
## right. The horizontal pitch images match world (x, y) -> image (1503 - y, x + 224).
func _world(p: Vector2) -> Vector2:
	if _ends_swapped:
		p = Vector2(FIELD_W - p.x, FIELD_H - p.y)
	return Vector2(1391.0 - p.y, p.x) if horizontal else p


## The simulation side whose supporters fill the home sections (the crowd's teams[0]): 1 when a
## League or 2026/27 fixture has the sides swapped.
func _home_side() -> int:
	return OriginalAssets.home_side()


## v2 (7 Dec, MatchFlow.fan_spot): where a side's scorer runs to celebrate with his own fans, in
## simulation pixels: FAN_IN px inside the touchline in front of them. The away fans have their
## section of the first stand (_build_crowd's away_end, 70-92% along it); the home fans the rest,
## so a home scorer goes to the touchline nearer him, level with him but at least FAN_END from
## either goal line, on the far side when that place is in front of the away section. On the
## screen: the stands stay put when the ends change, so this is worked out as drawn.
const FAN_IN := 24.0
const FAN_END := 160.0
const AWAY_SECTION := Vector2(0.7, 0.92)
## The same stretch of touchline on a picture carried on past the goals (_stands).
func _away_section() -> Vector2:
	if _stands == null:
		return AWAY_SECTION
	var was := 1600.0 if horizontal else 1616.0
	return (AWAY_SECTION * was + Vector2.ONE * STANDS_MORE) / (was + 2.0 * STANDS_MORE)
func _fan_spot(side: int, at: Vector2i) -> Vector2i:
	if Lan.active():
		# The run is part of the match, so both computers must work out the same one: as the scoring side's own player sees the
		# ground (side 0 the host's, 1 the other computer's, who has the ends the other way round), whatever this one shows. Before
		# 21 Dec each used its own picture and they went out of step at the first goal.
		var turned := (flow.swap_ends and flow.half % 2 == 0) != (side == 1)
		return fan_spot_seen(at, String(Lan.views[side]) == "horizontal", turned, side == _home_side(), Vector2.ZERO)
	var size: Vector2 = tex["pitch"].get_size() if tex.get("pitch") else Vector2(1360, 1616)
	var offset := _pitch_offset()
	# The away section along the first stand, in drawn pixels along the touchline.
	var pic_len := size.x if horizontal else size.y
	var pic_off := offset.x if horizontal else offset.y
	return fan_spot_seen(at, horizontal, _ends_swapped, side == _home_side(), Vector2(pic_off + _away_section().x * pic_len, pic_off + _away_section().y * pic_len))


## _fan_spot on a pitch shown across (or up) the screen, the ends turned or not. away: the away section, drawn pixels along the
## first stand; ZERO: a ground picture's as made (1600 px long across the screen, 1616 up it).
static func fan_spot_seen(at: Vector2i, horizontal: bool, turned: bool, home_fans: bool, away: Vector2) -> Vector2i:
	if away == Vector2.ZERO:
		away = Vector2.ONE * (H_PITCH_OFFSET.x if horizontal else PITCH_OFFSET.y) + AWAY_SECTION * (1600.0 if horizontal else 1616.0)
	var p := Vector2(FIELD_W - at.x, FIELD_H - at.y) if turned else Vector2(at)
	var drawn := Vector2(1391.0 - p.y, p.x) if horizontal else p
	var length := 1391.0 if horizontal else 1392.0          # the touchlines' length as drawn
	var width := 912.0
	var along := drawn.x if horizontal else drawn.y
	var across := drawn.y if horizontal else drawn.x
	var first_stand := 0.0                                   # the first stand's touchline (drawn across)
	var spot_along: float
	var spot_across: float
	if not home_fans:
		spot_along = clampf((away.x + away.y) / 2.0, FAN_END, length - FAN_END)
		spot_across = first_stand + FAN_IN
	else:
		spot_along = clampf(along, FAN_END, length - FAN_END)
		var near_first := across < width / 2.0
		if near_first and spot_along > away.x - 40.0 and spot_along < away.y + 40.0:
			near_first = false
		spot_across = FAN_IN if near_first else width - FAN_IN
	var d := Vector2(spot_along, spot_across) if horizontal else Vector2(spot_across, spot_along)
	p = Vector2(d.y, 1391.0 - d.x) if horizontal else d
	if turned:
		p = Vector2(FIELD_W - p.x, FIELD_H - p.y)
	return Vector2i(p.round())


## First-half simulation pixels to drawn pixels, the same place on the screen in every half (the
## stands, tunnel and dugouts don't move when the ends change).
func _world_fixed(p: Vector2) -> Vector2:
	if _ends_swapped:
		p = Vector2(FIELD_W - p.x, FIELD_H - p.y)   # _world turns it back
	return _world(p)


## Change of ends at half time. The original's teams change ends (session 5 frames 480 and
## 3360: red attacks up in the first half and down in the second). v2's simulation always has
## the human side attacking the top goal, so for the second half the view turns the field half
## a turn instead: positions mirror about the centre spot (456, 696), direction poses turn by
## four directions, and the player's controls turn with it. The pitch picture is symmetric
## about the centre spot, so it is drawn as it is; the stands stay where they are.
## Keeper dives depend on the side, not a direction: half_turned covers the change of ends, V2KeeperAcross the view across. Not turned
## (an approximation): the walk-out comes from the far touchline's side of the picture.
const FIELD_W := 912.0
const FIELD_H := 1392.0
var _ends_swapped := false


## The clapping pictures (V2Cheer.poses) from player sheet `sheet`: made one a frame before they are needed, or at once when `now`.
var _claps := {}
var _claps_made := -1
func _clap_poses(sheet: String, sleeve: Color, skin: int, bare: bool, now: bool) -> Array:
	var key := "%s %s" % [sheet, sleeve.to_html(false)]
	if not _claps.has(key):
		if not now and _claps_made == Engine.get_process_frames():
			return []
		_claps_made = Engine.get_process_frames()
		_claps[key] = V2Cheer.poses((tex[sheet] as Texture2D).get_image(), sleeve, Looks.SKINS[clampi(skin, 0, Looks.SKINS.size() - 1)], bare)
	return _claps[key]


## A substitute in his dugout (v2_dugouts.gd): a player's sprite facing the pitch.
func _draw_sub(side: int, seat: int, feet: Vector2, cheering: bool) -> void:
	var e := {"raw": 6 if _ends_swapped else 2, "side": "s2" if side == 1 else "s1", "anchor": Vector2(8, 21)}
	if varied_looks:
		var look := Looks.look_for("sub:%d:%d:%s" % [side, seat, flow.names_fallback(side) if flow else ""])
		e["look"] = Vector4i(look.x, look.y, look.z, 0)
	var sprite: Array = _sprite(e)
	var claps := _clap_poses(sprite[0], SUIT if _dugout_kits[side].is_empty() else _dugout_kits[side][0], e.get("look", Vector4i.ZERO).x, true, cheering)
	if cheering:      # he turns to us
		draw_texture(claps[V2Cheer.pose(V2Cheer.clap(side * 40 + seat, model.frame))], (feet + sprite[2]).floor())
		return
	draw_texture_rect_region(tex[sprite[0]], Rect2((feet + sprite[2]).floor(), sprite[1].size), sprite[1])


## A pose for this view: turned two directions (a quarter) for the horizontal view, four for
## the second half's change of ends. [raw pose, anchor or null].
func _view_pose(raw: int, save_kind := "") -> Array:
	var turns := (1 if horizontal else 0) + (2 if _ends_swapped else 0)
	var anchor: Variant = null
	for i in turns:
		var t: Array = PoseTurn.turned(raw)
		raw = t[0]
		if t[1] != null:
			anchor = t[1]
	if _ends_swapped:
		var h: Array = PoseTurn.half_turned(raw, save_kind)
		if int(h[0]) != raw:
			raw = h[0]
			anchor = h[1]
	return [raw, anchor]


# ---- v2 LAN friendly (Lan): lockstep ----
## Tests (--lan-play): a LAN match as it's really played (walk-out, team sheet, goal replays, half time), a made-up hand on each
## computer's stick; the joining one is slow to leave the team sheet (--lan-slow=SECONDS). Ends at full time with the LAN END line.
var _lan_bot := "--lan-play" in OS.get_cmdline_user_args()
var _lan_bot_wait := 0


func _lan_bot_waits() -> void:
	if not _lan_bot or not Lan.active():
		return
	_lan_bot_wait += 1
	var slow := 2.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lan-slow=") and Lan.role == "client":
			slow = float(a.get_slice("=", 1))
	if _sheet_layer != null and _lan_bot_wait > slow * 50.0:
		_sheet_layer.get_child(0).done.emit()
	elif Lan.left:
		print("LAN LEFT %s while waiting, after %d" % [Lan.role, _lan_bot_wait])
		get_tree().quit()


var _lan_n := 0                 # the update both computers are on
var _lan_sent := Lan.DELAY - 1  # the last update this computer has sent its input for
var _lan_local := {}            # update -> [direction, fire, ready] sent
var _lan_ready := false         # CONTINUE pressed at half time
var _lan_fire := false          # fire and the lob pressed since the last input sent
var _lan_lob := 0
var _lan_wait := 0
var _lan_stalls := 0             # updates spent waiting, and the longest wait (LAN END, F4's readout)
var _lan_longest := 0
var _lan_mine := {}             # update -> this computer's fingerprint
var _lan_gone := 0


## This update's inputs once both computers' are in: {p1, p2} as [direction, fire, ready]; {}
## while waiting. Also the half-time CONTINUE of both, and the fingerprints.
func _lan_step(direction: Vector2, fire: bool, lob := 0, through := false) -> Dictionary:
	Lan.poll()
	if Lan.left:
		_lan_gone += 1
		flow.message = "THE OTHER PLAYER HAS LEFT"
		if smoke_frames > 0 or _lan_bot:
			print("LAN LEFT %s at update %d, score %s, half %d" % [Lan.role, _lan_n, flow.score, flow.half])
			get_tree().quit()   # tests
		elif _lan_gone > 150:
			_leave("title")
		return {}
	var d := -1 if direction == Vector2.ZERO else posmod(roundi(atan2(direction.x, -direction.y) / (PI / 4.0)), 8)
	# A press while waiting for the other computer goes with the next input (22 Dec: quick taps in a wait were lost).
	_lan_fire = _lan_fire or fire
	_lan_lob = maxi(_lan_lob, lob)
	while _lan_sent < _lan_n + Lan.delay:
		_lan_sent += 1
		# The lob goes with the first update sent after the button was let go.
		_lan_local[_lan_sent] = [d, _lan_fire, _lan_ready, _lan_lob, through]
		Lan.put_input(_lan_sent, _lan_local[_lan_sent])
		_lan_fire = fire
		_lan_lob = 0
	Lan.send_inputs()
	if "--lan-debug" in OS.get_cmdline_user_args() and Engine.get_physics_frames() % 100 == 0:
		print("LANDBG %s n=%d sent=%d have=%s keys=%d state=%d frame=%d linked=%s status=%d ko=%s ctl=%s kick=%d" % [Lan.role, _lan_n, _lan_sent, Lan.inputs.has(_lan_n), Lan.inputs.size(), flow.state, model.frame, Lan.linked, Lan.peer.get_connection_status(), flow._ko_actor.mode if flow._ko_actor else "-", flow._ko_actor.controlled if flow._ko_actor else false, flow.kicking_team])
	var none := [-1, false, false, 0]
	var theirs: Array = none
	if _lan_n >= Lan.DELAY:
		if not Lan.inputs.has(_lan_n):
			_lan_wait += 1
			if _lan_n > Lan.DELAY:   # not while the other computer is still loading the match
				_lan_stalls += 1
				_lan_longest = maxi(_lan_longest, _lan_wait)
				Lan.needed(_lan_n, _lan_wait)
			# Standing still: between the same two pictures again, everything would jump back and forth (22 Dec).
			prev = curr
			prev_camera = curr_camera
			if _lan_wait > 100:
				_toast = "WAITING FOR THE OTHER PLAYER"
				_toast_time = 0.5
			return {}
		theirs = Lan.inputs[_lan_n]
		Lan.needed(_lan_n, 0)
	_lan_wait = 0
	var mine: Array = _lan_local.get(_lan_n, none)
	_lan_local.erase(_lan_n)
	Lan.inputs.erase(_lan_n)
	if _lan_n % Lan.CHECK_EVERY == 0:
		var h := hash([model.ball_motion.position_fixed, model.ball_motion.height_fixed, model.ball_motion.velocity_fixed, flow.score, flow.state, model.frame,
			model.players.map(func(m): return m.fixed_position), model.opponents.actors.map(func(a): return a.movement.fixed_position)])
		_lan_mine[_lan_n] = h
		Lan.send(["h", _lan_n, h])
	for k in Lan.checks.keys():
		if _lan_mine.has(k):
			lan_checked += 1
			if int(Lan.checks[k]) != int(_lan_mine[k]):
				lan_out_of_step = true
				push_warning("LAN: out of step at update %d" % k)
			_lan_mine.erase(k)
			Lan.checks.erase(k)
	if lan_out_of_step:
		_toast = "OUT OF STEP WITH THE OTHER COMPUTER"
		_toast_time = 0.5
	# Half time: the second half starts on the update where both had pressed CONTINUE.
	if bool(mine[2]) and bool(theirs[2]) and flow.screen_due():
		flow.resume_after_screen()
		_lan_ready = false
		if _break_layer != null:
			_break_layer.queue_free()
			_break_layer = null
	_lan_n += 1
	var host := Lan.role == "host"
	return {"p1": mine if host else theirs, "p2": theirs if host else mine}


var lan_out_of_step := false
var lan_checked := 0


## Player 2's stick (as player 1's, turned with the change of ends) and fire, for the away side
## (GoalSimulation.player2); {} with one player, or while the controls are the match's own.
func _player2_input() -> Dictionary:
	if not flow.controls_active():
		return {}
	return _player2_stick()


func _player2_stick() -> Dictionary:
	if controls2 == null:
		return {}
	var s: Dictionary = controls2.sample()
	var d: Vector2 = s.direction
	if _ends_swapped:
		d = Vector2(-d.x, d.y) if flow and flow.free_kick_shot(1) != null else -d
	return {"dir": -1 if d == Vector2.ZERO else posmod(roundi(atan2(d.x, -d.y) / (PI / 4.0)), 8), "fire": bool(s.fire), "through": _through_button2()}


## A ball in a keeper's hands, in a turned view (owner, 7 Dec: "the goal keeper at the bottom the
## ball drags behind him"): the original puts it 6-13 px up the screen from his feet, at his chest
## (OriginalKeeperLocomotion.carry_offsets), a height rather than a place on the pitch. With the
## pitch turned (the change of ends, the view across) that offset turned too and the ball showed
## below his feet, trailing. Here it is drawn from his place with the offset for the way he is
## shown facing (his direction turned as _view_pose turns his pose). [world place, offset] or [].
func _held_ball() -> Array:
	var turns := (1 if horizontal else 0) + (2 if _ends_swapped else 0)
	if turns == 0 or model.practice_mode:
		return []
	for k in [model.v2_keeper, model.opposing_keeper]:
		if k == null or not k.holds_ball():
			continue
		var m: OriginalKeeperLocomotion = k.movement
		var at: Vector2 = m.position_pixels()
		if k.mode in ["save", "recovery"]:
			# Caught in a save: the ball where the original puts it for the frame drawn (before,
			# its place on the pitch, turned with the pitch: below his feet; the owner, 10 Dec).
			var save := V2KeeperAcross.frame(String(k.save_kind), k.pose, _ends_swapped) if horizontal else {}
			var off = save.ball if not save.is_empty() else PoseTurn.save_ball(String(k.save_kind), k.pose, _ends_swapped)
			return [at, off if off != null else Vector2(model.ball) - at]
		var d: int = (m.direction + 2 * turns) & 7
		var offset: Array = m.carry_offsets.standing[d] if (m.speed_fixed >> 16) == 0 else m.carry_offsets.running[d * 7 + (m.phase >> 8)]
		return [at, Vector2(float(offset[0]), float(offset[1]))]
	return []


## Kept for tests: the locomotion part of the horizontal turn (PoseTurn covers all tables).
static func turn_pose(cell: int) -> int:
	return int(PoseTurn.turned(cell)[0]) if cell < 72 else cell


## v2 keeper kits (V2KeeperKits): keeper_0/keeperwb_0 for the home keeper, _1 for the away one.
## The kit colours compared are the ones each side wears (OriginalAssets.side_kit).
func _keeper_kits() -> void:
	keeper_colours = V2KeeperKits.for_match()
	for side in 2:
		for key in ["keeper", "keeperwb"]:
			if tex[key]:
				tex["%s_%d" % [key, side]] = ImageTexture.create_from_image(V2KeeperKits.recolour(tex[key].get_image(), keeper_colours[side]))
var keeper_colours: Array = []


## Texture, source rectangle and screen offset for a player or keeper entry in this view.
## Raw poses: bit 15 = 32 px wide; outfield cells 140+ are in the "b" sheets; keeper poses
## 560-719 are keeper.iff and 720+ keeperwb.iff ($116e2/$11722, v1 lab).
func _sprite(e: Dictionary) -> Array:
	var raw: int = e.raw
	var anchor: Vector2 = e.anchor
	var save := V2KeeperAcross.frame(String(e.get("save", "")), raw, _ends_swapped) if horizontal and e.get("keeper", false) else {}
	var turned: Array = _view_pose(raw, String(e.get("save", ""))) if save.is_empty() else [save.raw, save.anchor]
	raw = turned[0]
	if turned[1] != null:
		anchor = turned[1]
	var width := 32 if raw & 32768 else 16
	var cell := raw & 32767
	var tex_name := ""
	if e.get("keeper", false):
		var with_ball := cell >= 720
		cell -= 720 if with_ball else 560
		tex_name = "keeperwb" if with_ball else "keeper"
		var own := "%s_%d" % [tex_name, int(e.get("kside", 0))]
		if tex.has(own):
			tex_name = own
		var skin := int(e.get("look", Vector4i.ZERO).x)
		if skin > 0:
			tex_name = _look_texture(tex_name, Vector4i(skin, 0, 0, 0))
		if save.has("cell"):
			return [_across_texture(tex_name), Rect2(Vector2(save.cell) * V2KeeperAcross.CELL, Vector2.ONE * V2KeeperAcross.CELL), -anchor]
	else:
		var extra := cell >= 140
		if extra:
			cell -= 140
		tex_name = e.side + ("b" if extra else "a")
		var look: Vector4i = e.get("look", Vector4i.ZERO)
		if look != Vector4i.ZERO:
			tex_name = _look_texture(tex_name, look)
	return [tex_name, Rect2((cell % 20) * 16, (cell / 20) * 24, width, 24), -anchor]


## His dives up and down the screen (V2KeeperAcross), from the keeper sheet he is drawn with.
func _across_texture(sheet: String) -> String:
	var key := sheet + "_across"
	if not tex.has(key):
		tex[key] = ImageTexture.create_from_image(V2KeeperAcross.sheet(tex[sheet].get_image(), tex["keeper"].get_image()))
	return key


## A ponytail behind the head, in the player's hair colour, for the standing (cells 0-7) and
## running (8-71, eight frames a direction) frames, where the facing is known from the cell.
## Facing away: it hangs down the back of the head; sideways: behind the head; towards the
## camera it's hidden. Shape and size are v2's.
func _draw_tail(e: Dictionary, p: Vector2) -> void:
	var raw: int = _view_pose(e.raw)[0]
	var cell := raw & 32767
	if raw & 32768 or cell >= 72:
		return
	var facing := cell if cell < 8 else (cell - 8) / 8
	var box := _hair_box(e.side + "a", cell)
	if not box.has_area():
		return
	var mid := box.position.x + box.size.x / 2
	var r: Rect2i
	match facing:
		0: r = Rect2i(mid - 1, box.end.y, 2, 3)
		1: r = Rect2i(mid - 2, box.end.y, 2, 3)
		7: r = Rect2i(mid, box.end.y, 2, 3)
		2, 3: r = Rect2i(box.position.x - 1, box.position.y + 2, 2, 4)
		6, 5: r = Rect2i(box.end.x - 1, box.position.y + 2, 2, 4)
		_: return
	var look: Vector4i = e.get("look", Vector4i.ZERO)
	draw_rect(Rect2(p + Vector2(r.position), Vector2(r.size)), Looks.hair_colour(look))


## v2 pitch marks (v2_marks.gd): a keeper's dive where he lands, a slide along its path.
func _update_marks() -> void:
	var painted := false
	if model.v2_slide.active():
		_marks_slide += 1
		if _marks_slide % 2 == 0:
			_marks.add(_ground_point(model.v2_slide.movement.position_pixels()), "slide")
	else:
		_marks_slide = 0
	for i in model.opponents.actors.size():
		if model.v2_ai_slide.active(i) and Engine.get_physics_frames() % 2 == 0:
			_marks.add(_ground_point(model.opponents.actors[i].movement.position_pixels()), "slide")
	for i in model.players.size():
		if model.v2_home_slide.active(i) and Engine.get_physics_frames() % 2 == 0:
			_marks.add(_ground_point(model.players[i].position_pixels()), "slide")
	for keeper in [model.opposing_keeper, model.v2_keeper]:
		var id: int = keeper.get_instance_id()
		var was: String = _marks_keepers.get(id, "")
		if was == "save" and keeper.mode != "save" and String(keeper.save_kind).ends_with("diving"):
			_marks.add(_ground_point(keeper.movement.position_pixels()), "dive")
		_marks_keepers[id] = keeper.mode
	if _marks_image:
		painted = _marks.paint(_marks_image, _marks_picture)
	if painted:
		_marks_tex.update(_marks_image)


## The physical ground's point for a field point (the teams change ends, the pitch doesn't).
func _ground_point(p: Vector2) -> Vector2:
	return Vector2(FIELD_W - p.x, FIELD_H - p.y) if _ends_swapped else p


func _marks_picture(g: Vector2) -> Vector2:
	var turned := Vector2(1391.0 - g.y, g.x) if horizontal else g
	return turned - _pitch_offset()


## A clear overlay the size of the pitch picture, with every mark so far (after a view change).
func _marks_new_overlay() -> void:
	if not tex.get("pitch"):
		return
	var size: Vector2i = tex["pitch"].get_size()
	_marks_image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	_marks.paint(_marks_image, _marks_picture, true)
	_marks_tex = ImageTexture.create_from_image(_marks_image)


## v2: a policeman's helmet (v2_touchline.gd), a dark dome over his hair, a little taller.
func _draw_helmet(e: Dictionary, p: Vector2) -> void:
	var raw: int = _view_pose(e.raw)[0]
	var box := _hair_box("policea", raw & 32767)
	if not box.has_area():
		return
	var c := Color8(0x10, 0x12, 0x1c)
	draw_rect(Rect2(p + Vector2(box.position.x + 1, box.position.y - 2), Vector2(maxi(box.size.x - 2, 1), 1)), c)
	draw_rect(Rect2(p + Vector2(box.position.x, box.position.y - 1), Vector2(box.size.x, 3)), c)
	draw_rect(Rect2(p + Vector2(box.position.x + box.size.x / 2.0 - 0.25, box.position.y), Vector2(0.5, 0.5)), Color8(0xcc, 0xcc, 0xd0))


## v2 kit details (v2_kit_details.gd): the number on the back, the badge and sponsor on the
## front, for the standing and running frames (cells 0-71), where the facing is known.
func _draw_kit(e: Dictionary, p: Vector2) -> void:
	var raw: int = _view_pose(e.raw)[0]
	var cell := raw & 32767
	if raw & 32768 or cell >= 72:
		return
	var facing := cell if cell < 8 else (cell - 8) / 8
	if facing == 2 or facing == 6:
		return  # side on: nothing to see
	var sheet: String = e.side + "a"
	if not _kit_images.has(sheet):
		var base: Texture2D = tex.get(sheet)
		if base == null:
			return
		_kit_images[sheet] = base.get_image()
	if _kit_info.is_empty():
		var colours := _team_colours()
		var pal := Kits.palette(OriginalBinary.file("master.dex"))
		for side in 2:
			var kit := OriginalAssets.side_kit(side)
			var second: Color = pal[kit.second & 15].colour if pal.size() == Kits.COLOURS and not kit.is_empty() else Color.WHITE
			var team := OriginalAssets.side_team(side)
			_kit_info.append([colours[side], second, _kit_details.sponsor_for(team.name if team else str(side))])
	var kit: Vector2i = e.kit
	var info: Array = _kit_info[kit.x]
	var dark_kit: bool = (info[0] as Color).get_luminance() < 0.08 or (info[1] as Color).get_luminance() < 0.08
	var torso: Rect2i = _kit_details.torso(sheet + ("d" if dark_kit else ""), _kit_images[sheet], cell, _hair_box(sheet, cell), dark_kit)
	if not torso.has_area():
		return
	# A quarter sprite pixel (one screen pixel at the usual 4x), at least one screen pixel.
	var unit := maxf(0.25, 1.0 / _draw_scale)
	var ink: Color = _kit_details.ink(info[0])
	# Over a second colour too close to the ink (stripes, hoops), an edge in the main colour.
	var edge: Color = info[0] if _kit_details.clash(ink, info[1]) else Color(0, 0, 0, 0)
	var mid := p.x + torso.position.x + torso.size.x / 2.0
	var top := p.y + torso.position.y
	# Only the number on the back (facing away). The sponsor and badge on the front were taken
	# off (owner, 29 Nov: "the advert on the front look silly so remove", "remove the badges
	# too on the tops"; "number on the back are ok").
	if facing in [0, 1, 7]:
		_kit_details.draw_text(self, str(kit.y), Vector2(mid, top + 1.5), unit, ink, edge)


## The hair's bounding box in one cell of a player sheet (from Looks.hair_mask).
func _hair_box(sheet: String, cell: int) -> Rect2i:
	if not _hair_boxes.has(sheet):
		var base: Texture2D = tex.get(sheet)
		if base == null:
			return Rect2i()
		var img := base.get_image()
		var mask: PackedByteArray = _masks(sheet, img)[0]
		var w := img.get_width()
		var boxes := []
		for c in (w / 16) * (img.get_height() / 24):
			var ox := (c % (w / 16)) * 16
			var oy := (c / (w / 16)) * 24
			var box := Rect2i()
			for y in 24:
				for x in 16:
					if mask[(oy + y) * w + ox + x]:
						box = Rect2i(x, y, 1, 1) if not box.has_area() else box.expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
			boxes.append(box)
		_hair_boxes[sheet] = boxes
	var list: Array = _hair_boxes[sheet]
	return list[cell] if cell < list.size() else Rect2i()


## [hair mask, eye mask] for a player sheet, found on OriginalAssets.mask_sheet (the kit in
## colours that are never black), so black kit stripes aren't taken for hair.
func _masks(sheet: String, img: Image) -> Array:
	if sheet.begins_with("keeper"):   # only his skin changes (_keeper_look)
		var none := PackedByteArray()
		none.resize(img.get_width() * img.get_height())
		return [none, PackedByteArray()]
	if not _hair_masks.has(sheet):
		var plain := OriginalAssets.mask_sheet("res://assets/original/%s.png" % sheet)
		if sheet in ["refereea", "policea", "stewarda", "managera"]:
			# His sheet is s1a.iff in his kit, mostly black: the hair is found on the plain sheet
			# in bright colours instead, as for the players (OriginalAssets.mask_sheet).
			plain = Kits.player_sheet(OriginalBinary.file("s1a.iff"), Color8(0x20, 0x40, 0xf0), Color8(0xf0, 0x20, 0xf0))
		if plain == null or plain.get_size() != img.get_size():
			plain = img
		var eyes := Looks.eye_mask(plain)
		_hair_masks[sheet] = [Looks.hair_mask(plain, eyes), eyes]
	return _hair_masks[sheet]


## A recoloured copy of a player sheet for a look (Looks), made the first time it's needed.
## look: skin, hair, eye colour, eyes shut (1).
func _look_texture(sheet: String, look: Vector4i) -> String:
	var key := "%s_%d_%d_%d_%d" % [sheet, look.x, look.y, look.z, look.w]
	if not tex.has(key):
		var base: Texture2D = tex.get(sheet)
		if base == null:
			return sheet
		if not _look_plans.has(sheet):
			var img := base.get_image()
			var masks := _masks(sheet, img)
			_look_plans[sheet] = Looks.plan(img, masks[0], masks[1])
		var plan: Dictionary = _look_plans[sheet]
		for shut in 2:  # open and shut together, so a first blink doesn't hitch
			tex["%s_%d_%d_%d_%d" % [sheet, look.x, look.y, look.z, shut]] = ImageTexture.create_from_image(Looks.planned(plan,
				Looks.SKINS[look.x], Looks.hair_colour(look), Looks.EYES[look.z], shut == 1))
	return key


## Looks to make before they are drawn (8 Dec): [sheet, look], one a frame from _process, so a
## player coming into view for the first time doesn't hold up that frame.
var _look_queue: Array = []
var _look_plans := {}


## v2 (the owner, 26 Dec: "African team keepers should be black please check"): the look of a side's keeper, picked as the other
## players' are. Until then every keeper was drawn with the original's fair skin. On the pitch only his skin is used: the rule
## that finds the hair (Looks.hair_mask) takes his black shorts for it in many poses, so his hair stays black.
var _keeper_looks := {}   # side -> [his name, look]
func _keeper_look(side: int) -> Vector4i:
	var lineup := _xi(side)
	if lineup.is_empty():
		return Vector4i.ZERO
	var man: TeamFile.Player = lineup[0]
	if not _keeper_looks.has(side) or _keeper_looks[side][0] != man.name:
		var club: TeamFile.Team = home if side == 0 else away
		var look := Looks.with_set(Looks.look_for(PlayerFaces.look_key(club.name if club else str(side), man.name)), man.look)
		_keeper_looks[side] = [man.name, Vector4i(look.x, look.y, look.z, 0)]
		for key in ["keeper", "keeperwb"]:
			var own := "%s_%d" % [key, side]
			if look.x > 0:
				_look_queue.append([own if tex.has(own) else key, Vector4i(look.x, 0, 0, 0)])
	return _keeper_looks[side][1]


func _queue_look(side_sheet: String, look: Vector4i) -> void:
	for half in ["a", "b"]:
		var item := [side_sheet + half, Vector4i(look.x, look.y, look.z, 0)]
		if not tex.has("%s_%d_%d_%d_0" % [item[0], look.x, look.y, look.z]) and not _look_queue.has(item):
			_look_queue.append(item)


func _lerp(a: Vector2, b: Vector2, t: float) -> Vector2:
	if original_look:
		return b.floor()
	if not interpolate or a.distance_to(b) > TELEPORT:
		return b
	return a.lerp(b, t)


func _pitch_offset() -> Vector2:
	if _stands != null:   # the picture goes on past the goals
		return H_PITCH_OFFSET - Vector2(STANDS_MORE, 0) if horizontal else PITCH_OFFSET - Vector2(0, STANDS_MORE)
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
	_replay_fire_was = true   # a kick held as it starts does not skip it
	replay_pos = 0.0
	replay_end = -1
	replay_speed = speed
	replay_label.visible = true


## The original's automatic goal replay (MatchFlow.REPLAY_AT): the history from REPLAY_BEFORE
## updates before the goal to REPLAY_AFTER after it, at normal speed; play carries on after.
## A goal's clip, once MatchFlow.REPLAY_AFTER updates have passed since it (match/highlights).
func _keep_highlight() -> void:
	if flow.goal_frame != _seen_goal_frame and flow.state == MatchFlow.State.GOAL and not flow.in_shootout():
		_seen_goal_frame = flow.goal_frame
		_clip_due = flow.goal_frame + MatchFlow.REPLAY_AFTER
		var g: Dictionary = flow.goals[-1] if not flow.goals.is_empty() else {}
		var team: String = String(flow.names[int(g.get("side", 0))]) if not g.is_empty() else ""
		_clip_text = "%d'  %s%s  (%s)" % [flow.goal_minute(g), String(g.get("name", "")), " PEN" if bool(g.get("penalty", false)) else "", team] if not g.is_empty() else ""
	if _clip_due >= 0 and model.frame >= _clip_due:
		_clip_due = -1
		var clip := history.filter(func(h): return int(h.frame) >= flow.goal_frame - HIGHLIGHT_BEFORE)
		if clip.size() > 10:
			# 17 Dec (owner: the highlights at full time showed the goal going in at the wrong
			# end): the view is turned at the change of ends, and a first-half goal played back
			# at full time was drawn the second half's way round. Each clip keeps its own.
			_highlights.append({"clip": clip, "text": _clip_text, "swapped": _ends_swapped})
	if _wood_waits:
		_wood_left -= 1   # not by the frame, which stands still at a restart and begins again at a kick-off
		if _wood_left <= 0 or flow.goals.size() > _wood_goals:
			_keep_woodwork()


## v2 option match/highlights_woodwork (the owner, 31 Dec: "can you include shots that hit the bar or post"): the ball has come off the bar
## or a post in play. One clip for a ball that comes off twice, and none if it goes in soon after: the goal's shows it.
func _note_woodwork(bar: bool) -> void:
	if flow.in_shootout() or flow.state in [MatchFlow.State.GOAL, MatchFlow.State.HALF_TIME, MatchFlow.State.FULL_TIME] or _wood_waits or not Settings.get_value("match", "highlights_woodwork"):
		return
	_wood_waits = true
	_wood_goals = flow.goals.size()
	_wood_left = MatchFlow.REPLAY_AFTER
	var who: Array = flow.last_toucher
	if int(who[1]) == 0 and int(flow._before_keeper[0]) == 1 - int(who[0]) and int(flow._before_keeper[1]) > 0:
		who = flow._before_keeper   # the keeper's fingers were on it last
	var name := flow._player_name(int(who[0]), int(who[1])) if int(who[0]) >= 0 and int(who[1]) >= 0 else ""
	var team := "  (%s)" % String(flow.names[int(who[0])]) if name != "" else ""
	_wood_text = "%d'  OFF THE %s  %s%s" % [flow.goal_minute({"half": flow.half, "elapsed": flow.period_length() - int(flow.clock.elapsed_counter)}), "BAR" if bar else "POST", name, team]


func _keep_woodwork() -> void:
	_wood_waits = false
	if flow.goals.size() > _wood_goals:
		return
	var clip := history.slice(maxi(history.size() - WOODWORK_BEFORE - MatchFlow.REPLAY_AFTER + _wood_left, 0))
	if clip.size() > 10:
		_highlights.append({"clip": clip, "text": _wood_text, "swapped": _ends_swapped})
		if smoke_frames > 0:
			print("highlight kept: %s, %d updates" % [_wood_text, clip.size()])


## The next highlight, or back to the match (its full-time screen) after the last.
func _next_highlight() -> void:
	_hl_index += 1
	if _hl_index >= _highlights.size():
		_hl_index = -1
		history = _hl_history
		_ends_swapped = _hl_swapped
		_show_view(_hl_horizontal)
		replay_text = "REPLAY"
		replaying = false
		replay_label.visible = false
		var last: Dictionary = history[history.size() - 1]
		prev = last.list
		curr = last.list
		prev_camera = last.camera
		curr_camera = last.camera
		return
	var h: Dictionary = _highlights[_hl_index]
	history = h.clip
	_ends_swapped = bool(h.get("swapped", _hl_swapped))
	if smoke_frames > 0:
		print("highlight %d of %d, view %s" % [_hl_index + 1, _highlights.size(), "across" if h.get("horizontal", horizontal) else "upright"])
	_show_view(bool(h.get("horizontal", horizontal)))
	replay_text = "HIGHLIGHTS %d/%d  %s   H OR B: OTHER VIEW" % [_hl_index + 1, _highlights.size(), String(h.text)]
	replaying = true
	_replay_fire_was = true   # a kick held as it starts does not skip it
	replay_pos = 0.0
	replay_end = -1
	replay_speed = HIGHLIGHT_SPEED
	replay_label.visible = true


## Changes the view without changing the player's option (the highlights).
func _show_view(across: bool) -> void:
	if horizontal != across:
		horizontal = across
		_load_pitch()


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


const KEEP_NOTE := "  S OR X: KEEP IT"


## The history as a replay file, with what a friend's game needs to draw it the same (ReplayStore).
func _save_replay() -> String:
	return ReplayStore.save(history, OriginalAssets.side_spec(0), OriginalAssets.side_spec(1), OriginalAssets.surface(), flow.score, {
		"teams": [ReplayStore.team_data(OriginalAssets.side_spec(0), OriginalAssets.side_team(0)), ReplayStore.team_data(OriginalAssets.side_spec(1), OriginalAssets.side_team(1))],
		"swapped": _ends_swapped, "home_side": OriginalAssets.home_side(), "country": OriginalAssets.side_country(OriginalAssets.home_side()), "televised": _televised()})


## Another saved goal dropped on the window while watching one.
func _on_files_dropped(paths: PackedStringArray) -> void:
	var said := ReplayStore.open_dropped(paths)
	if said != "":
		replay_note = "  " + said.to_upper()
	elif not ReplayStore.pending.is_empty():
		get_tree().change_scene_to_file("res://scenes/match.tscn")


func _stop_replay() -> void:
	if not replaying:
		return
	if _hl_index >= 0:
		_next_highlight()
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
	_draw_t0 = Time.get_ticks_usec()
	if perf_seconds <= 0.0 or _perf.is_empty():
		_draw_frame()
		return
	var t0 := Time.get_ticks_usec()
	_draw_frame()
	(_perf.draw as Array).append(Time.get_ticks_usec() - t0)


## As the players go off, the picture moves on to the stand by the tunnel, its fans on their feet clapping
## (owner, 18 Dec: "show the fans clapping when the players come off for half time or full time"): field pixels
## across, from LOOK_FROM updates after the whistle, over LOOK_TIME. Not with the original look or no crowd.
const LOOK_FROM := 90
const LOOK_TIME := 90.0
const LOOK_ACROSS := 190.0
var _off_ticks := 0
func _stand_look() -> float:
	if _off_ticks <= LOOK_FROM or original_look or crowd_sound.empty or not Settings.get_value("match", "animated_crowd"):
		return 0.0
	return (LOOK_ACROSS if flow.tunnel_right() else -LOOK_ACROSS) * smoothstep(0.0, 1.0, (_off_ticks - LOOK_FROM) / LOOK_TIME)


func _draw_frame() -> void:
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
	if not replaying:
		centre.x += _stand_look()
		centre = _goal_centre(centre, t)
	elif _replay_zoom > 1.0 and curr.has("ball"):
		# Zoomed in on a replay: the closer, the more the camera keeps to the ball.
		var ball: Vector2 = _lerp(prev["ball"].at, curr["ball"].at, t) if prev.has("ball") else curr["ball"].at
		centre = centre.lerp(ball, clampf((_replay_zoom - 1.0) / 0.5, 0.0, 1.0))
	if _look_at != Vector2.INF:  # screenshots: --look-at=x,y (field pixels, as the camera)
		centre = _look_at
	var cam := _clamp_view(_world(centre) - view / 2, view)
	if original_look:
		cam = cam.floor()
	# Whole screen pixels: at fractional zoom (auto zoom easing, pad zoom) a fractional offset
	# makes the nearest-pixel pitch shimmer and crawl as the camera moves.
	draw_set_transform((-cam * s).round(), 0.0, Vector2(s, s))
	_draw_scale = s
	_lap("")
	draw_texture(tex["pitch"], _pitch_offset())
	if _marks_on and _marks_tex:
		draw_texture(_marks_tex, _pitch_offset())
	_lap("pitch")
	if flow and not original_look:   # the pitch wetter or drier than at kick-off (24 Dec)
		var tint: Color = _weather.grass_tint(_match_share())
		if tint.a > 0.004:
			var grass: PackedVector2Array = _weather.clip
			if grass.is_empty():
				var f := Vector2(1392, 912) if horizontal else Vector2(912, 1392)
				grass = PackedVector2Array([Vector2.ZERO, Vector2(f.x, 0), f, Vector2(0, f.y)])
			draw_colored_polygon(grass, tint)
	_draw_crowd(Rect2(cam, view))
	for poly in _weather.crowd_polygons(horizontal):   # before the LED boards, which are lit
		draw_colored_polygon(poly[0], Color(0.02, 0.04, 0.10, float(poly[1])))
	if _evening:
		_draw_evening(Rect2(cam, view))   # before the LED boards, which glow
		_draw_phone_flashes(Rect2(cam, view))
		_night_made = 0
	if _led != null and flow:
		var scored := -1
		for side in 2:
			if int(flow.score[side]) > int(_led_score[side]):
				scored = side
		_led_score = flow.score.duplicate()
		if not replaying:
			_led.tick(get_process_delta_time(), flow.score, scored >= 0, maxi(scored, 0))
		_led.evening = _evening
		_led.draw(self, _pitch_offset(), Rect2(cam, view), Transform2D(0.0, Vector2(s, s), 0.0, (-cam * s).round()))
	_lap("crowd")
	if _goals != null and curr.has("ball"):
		var b: Dictionary = curr["ball"]
		var at: Vector2 = _lerp(prev["ball"].at, b.at, t) if prev.has("ball") else b.at
		_goals.ends_swapped = _ends_swapped
		_goals.update(_world(at), float(model.ball_motion.height_fixed >> 16), get_process_delta_time())
		if not _evening:
			_goals.draw_shadows(self)
	if _flags != null:
		_flags.tick(get_process_delta_time())
		if not _evening:
			_flags.draw_shadows(self, _world)
	if _dugouts_on:
		if tex["pitch"]:
			_dugouts.clear_boards(self, _world_fixed, tex["pitch"], _pitch_offset())
		_dugouts.draw(self, _world_fixed, _dugout_kits, _draw_sub)
	_lap("goals, flags, dugouts")
	var placed := []
	for id in curr:
		var e: Dictionary = curr[id]
		var at: Vector2 = _lerp(prev[id].at, e.at, t) if prev.has(id) else e.at
		var sprite: Array = _sprite(e) if e.has("raw") else (["", Rect2(), e.off] if e.has("dot") else [e.tex, e.src, e.off])
		var p: Vector2 = _world(at) + sprite[2]
		if original_look:
			p = p.floor()
		placed.append([_world(at).y + float(e.get("layer", 0)) * 1e6, e, p, sprite, id])
	# v2 goals (v2_goal.gd): each goal's part behind and part in front, sorted in with the
	# players by how far down the field they stand. The ball (and the aim dots), drawn over the
	# players as in the original, go under a goal part in front of them that they overlap: in
	# the net, the ball is behind the bar, roof and netting.
	if _goals != null:
		var parts: Array = _goals.pieces()
		for item in placed:
			if item[0] < 5e5:
				continue
			var y: float = item[0] - 1e6
			var box := Rect2(item[2], Vector2(16, 16))
			var under := INF
			for piece in parts:
				if piece.key > y and piece.key < under and (piece.rect as Rect2).intersects(box):
					under = piece.key
			if under != INF:
				item[0] = under - 0.001
		# Only goals in view are drawn (8 Dec: each net is many lines).
		var seen := Rect2(cam, view).grow(8.0)
		for piece in parts:
			if (piece.rect as Rect2).intersects(seen):
				placed.append([piece.key, piece])
	if _flags != null:
		for piece in _flags.pieces(_world):
			placed.append([piece.key, piece, "flag"])
		# The wind as drawn (the view's turn and change of ends), for the way the flags fly.
		_flag_wind = _world(Vector2(456, 696) + Vector2(flow.wind) / 65536.0) - _world(Vector2(456, 696))
	placed.sort_custom(func(a, b): return a[0] < b[0])
	_lap("place and sort")
	if _evening:
		_draw_flood_shadows(placed, Transform2D(0.0, Vector2(s, s), 0.0, (-cam * s).round()))
	for item in placed:
		if item.size() == 3:
			_flags.draw_piece(self, item[1], _flag_wind)
			continue
		if item.size() == 2:
			_goals.draw_piece(self, item[1])
			continue
		var e: Dictionary = item[1]
		var p: Vector2 = item[2]
		var src: Rect2 = item[3][1]
		if e.has("dot"):
			# Aim preview: a clean white dot (owner's request) on a dark 1-pixel edge.
			draw_rect(Rect2(p.floor() - Vector2(2, 2), Vector2(4, 4)), Color(0.05, 0.05, 0.05))
			draw_rect(Rect2(p.floor() - Vector2(1, 1), Vector2(2, 2)), e.get("colour", Color.WHITE))
			continue
		var sheet: Texture2D = tex[item[3][0]]
		if _evening:
			if e.get("tex", "") == "shadow":
				continue   # _draw_flood_shadows
			if e.has("raw"):
				sheet = _night_sheet(sheet)
		if e.has("sleeve"):
			var claps := _clap_poses(item[3][0], e.sleeve, e.get("look", Vector4i.ZERO).x, false, e.has("cheer"))
			if e.has("cheer"):      # he turns to us
				sheet = claps[V2Cheer.pose(e.cheer)]
				if _evening:
					sheet = _night_sheet(sheet)
				src = Rect2(0, 0, 16, 24)
		if e.has("lift"):
			p.y = floorf(p.y - float(e.lift))
		if e.has("spin") and not original_look and Settings.get_value("match", "rolling_ball"):
			var q: Quaternion = e.spin
			if prev.has(item[4]) and prev[item[4]].has("spin"):
				q = (prev[item[4]].spin as Quaternion).slerp(e.spin, t)
			sheet = _rolling_ball_texture(int(src.position.x) / 16, q)
			src = Rect2(0, 0, 16, 16)
		if src.end.x > sheet.get_width():
			# A 32 px pose in a row's last cell (slide pose 99): the original's sheet is one
			# strip of 16 px cells, so its right half is the next cell, at the start of the
			# next row. Reading past the edge drew a stray line.
			var left := Rect2(src.position, Vector2(16, src.size.y))
			draw_texture_rect_region(sheet, Rect2(p, left.size), left)
			var right := Rect2(Vector2(0, src.position.y + 24), Vector2(src.size.x - 16, src.size.y))
			draw_texture_rect_region(sheet, Rect2(p + Vector2(16, 0), right.size), right)
		else:
			# _shades is how the players stand now: gone down the tunnel at full time they're all dark, and so they were in the
			# highlights too (owner, 22 Dec: "some kits went black").
			var shade: float = _shades.get(item[4], 0.0) if item.size() > 4 and not replaying else 0.0
			if replaying and "--test-highlights" in OS.get_cmdline_user_args() and _shades.get(item[4], 0.0) > 0.0 and not has_meta("dark_said"):
				set_meta("dark_said", true)
				print("highlights: a player dark in the tunnel now, drawn at %.2f" % shade)
			draw_texture_rect_region(sheet, Rect2(p, src.size), src, Color(1, 1, 1).darkened(shade * 0.92) if shade > 0.0 else Color.WHITE)
		if e.get("tail", false) and not horizontal:
			_draw_tail(e, p)
		if e.get("helmet", false):
			_draw_helmet(e, p)
		if e.has("arms"):
			_dugouts.draw_arms(self, p - item[3][2], e.arms[0], e.arms[1], e.arms[3], Looks.SKINS[clampi(e.get("look", Vector4i.ZERO).x, 0, Looks.SKINS.size() - 1)], model.frame, e.arms[2])
		if int(e.get("card", 0)) > 0:
			_draw_card(p - item[3][2], int(e.card), e.get("look", Vector4i.ZERO).x)
		if e.has("kit") and not horizontal and not original_look and _draw_scale >= 2.0 and Settings.get_value("match", "kit_details"):
			_draw_kit(e, p)
		if _condition_on and e.has("who") and flow and not replaying:
			_draw_condition(e.who, p - item[3][2])
		if not replaying and e.has("who"):   # each person's own runner
			if Lan.role != "client" and model.home_cpu == null and model.through.running() and e.who == Vector2i(0, model.through.runner + 1):
				_draw_runner(p - item[3][2], model.passing_skills, model.controlled_index + 1)
			elif (Lan.role == "client" or controls2 != null) and model.opponents.through.running() and e.who == Vector2i(1, model.opponents.through.runner + 1):
				_draw_runner(p - item[3][2], model.opponents.sample.get("passing_skills", []), model.opponents.owner)
		if e.get("marker", false) and motion_log_path != "":
			motion_log.append([model.frame, p.x - cam.x, p.y - cam.y])
		if e.get("marker", false):
			# Observed in the original: a short dark line under the controlled player's feet. At
			# the sprite's own (smoothed) place: from the last update's place it lagged and showed
			# as two lines (owner, 28 Nov: "fizzy like there are 2 lines").
			var feet: Vector2 = p - item[3][2]
			draw_rect(Rect2(feet + Vector2(-5, 3), Vector2(11, 1)), Color(0.05, 0.05, 0.05))
			if Settings.get_value("match", "player_marker") and not replaying:
				_draw_player_marker(feet)
			if _lob_on and not replaying and (_lob_hold > 0 or _lob_shown_time > 0.0):
				_draw_lob_bar(feet)
	if _paper_on and not replaying:
		_paper.draw(self, _world)
	_lap("players and ball")
	# v2: the stand's shadow over the pitch and the players in it (v2_weather.gd), and the weather as the match goes on (it may change).
	if flow:
		_weather.progress(_match_share())
		if _rain_sound:
			_rain_sound.level(_weather.amount)
	for poly in _weather.shadow_polygons(horizontal):
		draw_colored_polygon(poly[0], Color(0.02, 0.04, 0.10, float(poly[1])))
	if _stands != null and (_stands.wood != "" or _stands.is_village):
		_draw_vans(Rect2(cam, view))
		_draw_hidden(Rect2(cam, view))
		_draw_leaves(Rect2(cam, view))
	draw_set_transform(Vector2.ZERO)
	_weather.draw_sky(self, get_viewport_rect().size, float(Engine.get_physics_frames()) + t)
	_lap("shadow, weather")
	_draw_hud()
	_lap("hud")


## The lob button (see LOB_HIGH): which height this update asks for, when it is let go (or held
## to LOB_FULL). Read every update the simulation runs, from the pad's B or the L key.
func _lob_input() -> int:
	var held := not replaying and not _sub_open and smoke_frames == 0 and (Input.is_physical_key_pressed(KEY_L)
		or (controls.device >= 0 and Input.is_joy_button_pressed(controls.device, JOY_BUTTON_B)))
	if test_lob_at > 0 and model.frame >= test_lob_at and model.integer_ball_distance_squared() <= 400:
		test_lob_at = 0
		print("LOB asked at update %d" % model.frame)
		return 3
	var level := 0
	if held and not _lob_spent:
		_lob_hold += 1
		if _lob_hold >= LOB_FULL:
			level = 3
			_lob_spent = true
	elif not held:
		if _lob_hold > 0 and not _lob_spent:
			level = 1 if _lob_hold < LOB_HIGH else (2 if _lob_hold < LOB_HIGHEST else 3)
		_lob_spent = false
	if level > 0:
		_lob_hold = 0
		_lob_shown = level
		_lob_shown_time = 0.6
	elif not held:
		_lob_hold = 0
	return level


## The bicycle kick button (V2BicycleKick, Y or I) is for a person's match with the ball in play; at a stoppage Y is the replay.
func _bicycle_live() -> bool:
	return model.v2_slide.bicycle.on and model.home_cpu == null and flow.state == MatchFlow.State.PLAY and not replaying and not _sub_open and not _quit_ask


## The through ball button (V2ThroughBall): X, which saves a goal only during a replay, or J.
func _through_button() -> bool:
	return model.through.on and not replaying and not _sub_open and smoke_frames == 0 and (Input.is_physical_key_pressed(KEY_J)
		or (controls.device >= 0 and controls.fire_button != JOY_BUTTON_X and Input.is_joy_button_pressed(controls.device, JOY_BUTTON_X)))


## Player 2's on the same computer: X on his pad, or the numpad's full stop (his fire is Numpad 0).
func _through_button2() -> bool:
	return model.v2_through_all and not replaying and not _sub_open and (Input.is_physical_key_pressed(KEY_KP_PERIOD) or Input.is_physical_key_pressed(KEY_PERIOD)
		or (controls2.device >= 0 and controls2.fire_button != JOY_BUTTON_X and Input.is_joy_button_pressed(controls2.device, JOY_BUTTON_X)))


## An arrow over the man running on to a through ball while the button is held: green for a passer who plays it as meant, then
## yellow, then red the further it may stray.
func _draw_runner(feet: Vector2, skills: Array, slot: int) -> void:
	var astray := V2ThroughBall.stray(int(skills[slot]) if slot >= 0 and slot < skills.size() else 0)
	var c := Color(0.35, 0.95, 0.35) if astray == 0 else (Color(1.0, 0.85, 0.2) if astray <= 12 else Color(0.95, 0.35, 0.25))
	var top := (feet + Vector2(0, -30)).round()
	for i in 4:
		draw_rect(Rect2(top + Vector2(i - 4, i), Vector2(9 - 2 * i, 1)).grow(0.5), Color(0, 0, 0, 0.5))
	for i in 4:
		draw_rect(Rect2(top + Vector2(i - 4, i), Vector2(9 - 2 * i, 1)), c)


var _referee_colour := Color(0, 0, 0, 0)   # his shirt, worked out at the first card
## The referee's raised arm and the card in his hand (feet: where he stands). 1 yellow, 2 red.
func _draw_card(feet: Vector2, card: int, skin := 0) -> void:
	var f := feet.floor()
	if _referee_colour.a == 0.0:
		_referee_colour = referee_shirt()
	# The arm is 3 px shorter from 22 Dec (owner: "make the ref arm a little shorter").
	draw_rect(Rect2(f + Vector2(2, -17), Vector2(3, 5)), Color8(0x18, 0x18, 0x1c))      # the sleeve
	draw_rect(Rect2(f + Vector2(3, -16), Vector2(1, 3)), _referee_colour)
	draw_rect(Rect2(f + Vector2(2, -20), Vector2(3, 3)), Looks.SKINS[clampi(skin, 0, Looks.SKINS.size() - 1)])      # the hand
	# The card: 3 x 4 px with a shaded edge (owner, 18 Dec: "cards are too big"; it was 6 x 8 with a black one).
	var paint := Color8(0xff, 0xdd, 0x11) if card == 1 else Color8(0xe8, 0x18, 0x20)
	draw_rect(Rect2(f + Vector2(2, -24), Vector2(3, 4)), paint.darkened(0.4))
	draw_rect(Rect2(f + Vector2(2, -24), Vector2(2, 3)), paint)


## Three small steps over the controlled player while the lob button is held, filling as the
## lob gets higher; the chosen one stays a moment after the button is let go.
func _draw_lob_bar(feet: Vector2) -> void:
	var level := _lob_shown
	if _lob_hold > 0:
		level = 1 if _lob_hold < LOB_HIGH else (2 if _lob_hold < LOB_HIGHEST else 3)
	var base := feet + Vector2(9, -2)
	for k in 3:
		var h := 3 + 2 * k
		var r := Rect2(base + Vector2(3 * k, -h), Vector2(2, h))
		draw_rect(r.grow(0.5), Color(0, 0, 0, 0.6))
		draw_rect(r, Color(1.0, 0.85, 0.2) if k < level else Color(1, 1, 1, 0.25))


## v2 (owner, 7 Dec): over a player's head, a small white square with a red cross while he plays
## on injured, and a bar of what energy he has left once he is tired (below MARK_TIRED of his
## top speed: green to red as it runs down). World pixels; feet: the sprite's anchor point.
const MARK_TIRED := 0.85   # 7 Dec: 0.88 marked too many by half time; 0.8 hardly any (owner: none in a friendly)
var _condition_on := true

func _draw_condition(who: Vector2i, feet: Vector2) -> void:
	var c: Dictionary = flow.condition(who.x, who.y)
	if "--marks" in OS.get_cmdline_user_args():   # screenshots: some injured, some tired
		c = {"injured": (who.x * 11 + who.y) % 5 == 2, "energy": [1.0, 0.85, 0.75, 0.65][(who.x * 11 + who.y) % 4]}
	var top := (feet + Vector2(0, -26)).round()
	if c.injured:
		var box := Rect2(top + Vector2(-4, -4), Vector2(9, 9))
		draw_rect(box.grow(1), Color(0.05, 0.05, 0.05))
		draw_rect(box, Color.WHITE)
		draw_rect(Rect2(top + Vector2(-1, -3), Vector2(3, 7)), Color(0.85, 0.08, 0.08))
		draw_rect(Rect2(top + Vector2(-3, -1), Vector2(7, 3)), Color(0.85, 0.08, 0.08))
		top.y -= 8
	var energy := float(c.energy)
	if energy < MARK_TIRED:
		# Full at MARK_TIRED, empty at 0.6 of top speed.
		var f := clampf((energy - 0.6) / (MARK_TIRED - 0.6), 0.0, 1.0)
		var bar := Rect2(top + Vector2(-4, 3), Vector2(9, 2))   # 7 Dec: smaller (13 x 3 was too big)
		draw_rect(bar.grow(1), Color(0.05, 0.05, 0.05))
		draw_rect(Rect2(bar.position, Vector2(maxf(1.0, round(bar.size.x * f)), bar.size.y)),
			Color(0.9, 0.15, 0.1).lerp(Color(0.95, 0.85, 0.1), f))


## v2 (owner, 26 Nov, after the Mega Drive version): the controlled player's shirt number under
## him, beside the original's feet line. The Mega Drive also has a bar there; v2 tried it as a
## fire-held bar and the owner dropped it ("offers nothing"). World pixels.
func _draw_player_marker(feet: Vector2) -> void:
	if home == null:
		return
	var xi := _xi(0)
	var i: int = model.controlled_index + 1
	if i <= 0 or i >= xi.size():
		return
	var small := GoalFont.get_font(GoalFont.Style.SMALL_SILVER)
	var at := (feet + Vector2(-4, 6)).round()
	var number := str(BestLineup.number(xi[i], OriginalAssets.side_team(0)))
	draw_string(small, at + Vector2(1, 9), number, HORIZONTAL_ALIGNMENT_CENTER, 8, 8, Color(0, 0, 0, 0.75))
	draw_string(small, at + Vector2(0, 8), number, HORIZONTAL_ALIGNMENT_CENTER, 8, 8, Color.WHITE)


## The original's match display, measured from recordings of the Amiga game (Amiga pixels on
## a 320x256 screen, scaled by k): a radar at (13, 15), 48x74, about 1/19 of the pitch, with
## a dot per player in team colours; a bottom bar from line 220 with the controlled player's
## number and name (small font, team colour), each side's score with its direction-of-play
## arrow (large font) and the time left (small font), and messages below in the large orange font.
func _draw_hud() -> void:
	if _sheet_layer != null:
		return  # the line-ups cover the match; the score and names wait for kick-off
	var size := get_viewport_rect().size
	var k := maxf(floorf(size.y / 256.0), 1.0)
	var origin := Vector2((size.x - 320.0 * k) / 2.0, size.y - 256.0 * k)  # 320x256 frame, bottom-aligned
	if replaying and viewing:
		pass
	if Settings.get_value("match", "hud") == "floating":
		_draw_floating_hud(size, k)
	else:
		_draw_bar_hud(size, k, origin)
	if Settings.get_value("match", "scanner") != "off":  # Options: SCANNER
		# The original puts it 13, 15 Amiga pixels from the screen's top-left corner: v2 keeps it
		# in the window's corner on wide screens. R / right-stick click changes its size.
		var rk := k * float(Settings.get_value("match", "radar_size"))
		_draw_radar(_radar_at(size, k, rk), rk, _team_colours())
	# v2: top-right corner notices (radar size) and the fps readout (F4 / Options). The
	# readout shows frames per second and the slowest frame of the last half second.
	var small := GoalFont.get_font(GoalFont.Style.SMALL_SILVER)
	var corner_y := 15.0 * k
	if _toast_time > 0.0:
		draw_string(small, Vector2(0, corner_y + 8.0 * k), _toast, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 13.0 * k, int(8 * k), Color(1, 1, 1, minf(_toast_time * 2.0, 1.0)))
		corner_y += 10.0 * k
	if Lan.active():   # always in a LAN match (owner, 22 Dec): the time to the other computer and back
		var ping := Lan.ping()
		if ping >= 0:
			draw_string(small, Vector2(0, corner_y + 8.0 * k), "LAN %d MS" % ping, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 13.0 * k, int(8 * k),
				Color(0.5, 1.0, 0.5) if ping < 40 else (Color(1, 0.85, 0.45) if ping < 90 else Color(1.0, 0.45, 0.4)))
			corner_y += 10.0 * k
	if Settings.get_value("match", "show_fps"):
		draw_string(small, Vector2(0, corner_y + 8.0 * k), "%d FPS  %d MS" % [roundi(_fps), ceili(_shown_worst)] + ("  LAN: %d AHEAD, WAITED %d" % [Lan.delay, _lan_stalls] if Lan.active() else ""), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 13.0 * k, int(8 * k), Color(1, 0.85, 0.45))
		_cost_draw = lerpf(_cost_draw, (Time.get_ticks_usec() - _draw_t0) / 1000.0, 0.1)
		var costs := "PLAY %.1f  DRAW %.1f  CROWD %.1f MS" % [_cost_sim, _cost_draw, (preload("res://scripts/audio/crowd_noise.gd").cost_ms as float)]
		draw_string(small, Vector2(0, corner_y + 18.0 * k), costs, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 13.0 * k, int(8 * k), Color(1, 0.85, 0.45))
	if _sub_open:
		_draw_sub_panel(size, k)
	if _quit_ask:
		var qlines := ["QUIT THE MATCH?", "", "FIRE (A): YES, LEAVE THE MATCH", "ESC, BACK OR B: NO, CARRY ON"]
		var qh := 10.0 * k
		var qbox := Rect2(Vector2(size.x / 2.0 - 100.0 * k, size.y / 2.0 - qlines.size() * qh / 2.0 - 6.0 * k), Vector2(200.0 * k, qlines.size() * qh + 12.0 * k))
		draw_rect(qbox, Color(0, 0, 0, 0.85))
		for i in qlines.size():
			draw_string(small, qbox.position + Vector2(0, 6.0 * k + (i + 1) * qh - 2.0 * k), qlines[i], HORIZONTAL_ALIGNMENT_CENTER, qbox.size.x, int(8 * k), Color(1, 0.85, 0.45) if i == 0 else Color.WHITE)
	if flow and flow.penalty_keeper_waiting():
		_shadow_string(small, Vector2(0, 40.0 * k), "SAVE: PUSH THE STICK WHERE YOU DIVE",
			HORIZONTAL_ALIGNMENT_CENTER, size.x, int(8 * k), Color(1, 0.85, 0.45), k)
	if flow and not replaying and (flow.free_kick_switch() or flow.free_kick_shot() != null):
		_draw_free_kick(size, k)


## v2 free kicks at goal (v2_free_kick.gd): the goal from the front with the mark, the ring the
## taker's kick may stray by, and the power bar. Left and right as the stick runs on the screen.
func _draw_free_kick(size: Vector2, k: float) -> void:
	var small := GoalFont.get_font(GoalFont.Style.SMALL_SILVER)
	var fs := int(8 * k)
	var gold := Color(1, 0.85, 0.45)
	var team := int(flow._set_piece.team)
	var at_top: bool = not horizontal and (team == 0) == _ends_swapped   # the goal is at the bottom of the screen
	var shot = flow.free_kick_shot()
	if flow._set_piece.get("timer", 0) > 0:
		return
	var wide := 172.0 * k
	var box := Rect2(Vector2((size.x - wide) / 2.0, 26.0 * k if at_top else size.y - 106.0 * k), Vector2(wide, 78.0 * k))
	if shot == null:
		_shadow_string(small, Vector2(0, box.position.y + (14.0 * k if at_top else 64.0 * k)), "B OR L: SHOOT AT GOAL", HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, gold, k)
		return
	draw_rect(box, Color(0, 0, 0, 0.55))
	var xi := _xi(team)
	var i := int(flow._set_piece.index) + 1
	var who: String = String(xi[i].name).to_upper() if i < xi.size() else ""
	draw_string(small, box.position + Vector2(0, 10.0 * k), "%s  SHOOTING %d%s" % [who, shot.skill, "  TIRED" if shot.tired >= 0.3 else ""], HORIZONTAL_ALIGNMENT_CENTER, wide, fs, gold)
	var ground := box.position + Vector2(wide / 2.0, 52.0 * k)   # the middle of the goal line
	var net := Color(1, 1, 1, 0.16)
	for n in range(-40, 44, 8):
		draw_rect(Rect2(ground + Vector2(n * k, -28.0 * k), Vector2(k, 28.0 * k)), net)
	for n in range(4, 28, 8):
		draw_rect(Rect2(ground + Vector2(-43.0 * k, -n * k), Vector2(86.0 * k, k)), net)
	draw_rect(Rect2(ground + Vector2(-80.0 * k, 0), Vector2(160.0 * k, k)), Color(1, 1, 1, 0.5))
	for x in [-45.0, 43.0]:
		draw_rect(Rect2(ground + Vector2(x * k, -30.0 * k), Vector2(2.0 * k, 30.0 * k)), Color.WHITE)
	draw_rect(Rect2(ground + Vector2(-45.0 * k, -30.0 * k), Vector2(90.0 * k, 2.0 * k)), Color.WHITE)
	# The keeper, where he stands.
	var turn := -1.0 if _ends_swapped else 1.0
	var keeper = model.opposing_keeper if team == 0 else model.v2_keeper
	var kx: float = (keeper.movement.position_pixels().x - shot.CENTRE) * turn
	draw_rect(Rect2(ground + Vector2((kx - 3.0) * k, -15.0 * k), Vector2(6.0 * k, 15.0 * k)), Color(1, 1, 1, 0.4))
	draw_rect(Rect2(ground + Vector2((kx - 2.0) * k, -20.0 * k), Vector2(4.0 * k, 4.0 * k)), Color(1, 1, 1, 0.4))
	var mark: Vector2 = ground + Vector2((shot.x / 16.0 - shot.CENTRE) * turn * k, -shot.height / 16.0 * k)
	var c: Color = shot.colour(shot.power()) if shot.held > 0 else gold
	draw_arc(mark, shot.spread() * k, 0.0, TAU, 32, Color(c, 0.45), k)
	draw_rect(Rect2(mark + Vector2(-5.0, -0.5) * k, Vector2(10.0, 1.0) * k), c)
	draw_rect(Rect2(mark + Vector2(-0.5, -5.0) * k, Vector2(1.0, 10.0) * k), c)
	# The bar: grey, the green, red, and the line running along it.
	var bar := Rect2(box.position + Vector2(16.0 * k, 57.0 * k), Vector2(wide - 32.0 * k, 7.0 * k))
	draw_rect(bar.grow(k), Color(0.05, 0.05, 0.05))
	var steps := 140
	for n in steps:
		var p := n * 1000 / steps
		draw_rect(Rect2(bar.position + Vector2(bar.size.x * n / steps, 0), Vector2(bar.size.x / steps + 0.5, bar.size.y)),
			Color(shot.colour(p), 1.0 if shot.error(p) == 0.0 else 0.6))
	var now: float = bar.position.x + bar.size.x * shot.power() / 1000.0
	draw_rect(Rect2(Vector2(now - k, bar.position.y - 2.0 * k), Vector2(2.0 * k, bar.size.y + 4.0 * k)), Color.WHITE)
	draw_string(small, box.position + Vector2(0, 75.0 * k), "LET GO, THEN CURL IT" if shot.held > 0 else "FIRE ON GREEN   B OR L: CROSS", HORIZONTAL_ALIGNMENT_CENTER, wide, fs, Color.WHITE)


const SUB_STATES := [MatchFlow.State.OUT, MatchFlow.State.CORNER, MatchFlow.State.GOAL_KICK, MatchFlow.State.THROW_IN,
	MatchFlow.State.FREE_KICK, MatchFlow.State.KICK_OFF, MatchFlow.State.WALK_OUT, MatchFlow.State.GOAL, MatchFlow.State.HALF_TIME]


var _sub_wanted := false
var _sub_live := false         # v2 (the owner, 2 Jan 2027: "be able to change tactics at any time in a game"): open while the ball is in play, the match waiting: the tactic, and a substitution booked for the next stoppage
var _sub_after_replay := false # asked for during a replay: opens when it ends
var _sub_still := false        # the stick was pushed as it opened: it chooses nothing until let go
var _fire_wait := false        # the button that closed it must be let go before it plays the ball
var _sub_rated := {}       # the match ratings so far, for the panel (_draw_sub_panel)
var _sub_rated_at := -1


func _toggle_sub_panel() -> void:
	if _sub_open and _sub_forced:
		# Cancelled while the injured player waits: the usual pick comes on.
		flow.choose_injury_sub(null)
		_sub_open = false
		_sub_forced = false
		return
	if _sub_open:
		_close_sub_panel()
		return
	if flow.state == MatchFlow.State.FULL_TIME:
		_sub_after_replay = false
		return
	if Lan.active():
		_toast = "NO SUBSTITUTIONS OR TACTICS IN LAN GAMES YET"
		_toast_time = 1.5
		return
	# v2 (owner, 13 Dec: "I should be able to change tactics during a game and at half time"):
	# the panel opens for the tactic even with no substitutions left.
	if replaying:
		# Asked for during a replay: the panel opens when that ends; pressed again, called off.
		_sub_after_replay = not _sub_after_replay
		_toast = "TACTICS AND SUBSTITUTIONS AFTER THE REPLAY" if _sub_after_replay else "CALLED OFF"
		_toast_time = 1.5
		return
	_sub_after_replay = false
	_sub_open = true
	_sub_live = not flow.state in SUB_STATES
	_sub_still = true
	if not _sub_live:
		_sub_wanted = false
	_sub_step = 0
	_sub_cursor = 0
	_sub_last_fire = true   # the button that opened it (pad) must be let go first
	_sub_last_y = 0


func _close_sub_panel() -> void:
	_sub_open = false
	if _sub_live:
		_fire_wait = true
	_sub_live = false


## Substitutions can be made now (the option on, one left, someone on the bench).
func _can_sub() -> bool:
	return flow.substitutions and flow.subs_left(0) > 0 and not flow.bench(0).is_empty()


## v2: side 0's tactic changed at a stoppage or half time: the new tactic file's roles for the
## human side (and the remembered choice for the team, as PICK/VIEW TEAMS keeps it).
func _set_tactic(i: int, side := 0) -> void:
	i = TacticList.valid(i)
	if side == 0:
		_tactic = i
	if not flow.set_tactic(model, side, i):
		return
	var t := OriginalAssets.side_team(side)
	if t:
		t.default_tactic = i
	_toast = "TACTIC " + TacticList.name_of(i)
	_toast_time = 1.5


## Slots 1-10 still on the pitch (step 0) or the bench (step 1).
func _sub_choices() -> Array:
	if _sub_live or not _can_sub():
		return []
	if _sub_step == 0:
		var out := []
		for slot in range(1, 11):
			if not flow.sent_off(0).has(slot) and slot < flow.on_pitch[0].size():
				out.append(slot)
		return out
	return flow.bench(0)


func _sub_input(direction: Vector2, fire: bool) -> void:
	if _sub_still:
		_sub_still = direction != Vector2.ZERO
		direction = Vector2.ZERO
	var choices := _sub_choices()
	var y := int(signf(direction.y))
	if y != 0 and y != _sub_last_y and not choices.is_empty():
		_sub_cursor = posmod(_sub_cursor + y, choices.size())
	elif _sub_live and y != 0 and y != _sub_last_y and _can_sub():
		_sub_wanted = not _sub_wanted   # the panel opens by itself at the next stoppage
	_sub_last_y = y
	var x := int(signf(direction.x)) if absf(direction.x) > 0.5 else 0
	if x != 0 and x != _sub_last_x and _sub_step == 0:
		if _tactic < 0:
			var t := OriginalAssets.side_team(0)
			_tactic = t.default_tactic if t else 2
		_set_tactic(TacticList.next(_tactic, x))
	_sub_last_x = x
	if fire and not _sub_last_fire and choices.is_empty():
		_close_sub_panel()   # tactics only: fire closes it
	elif fire and not _sub_last_fire and not choices.is_empty():
		if _sub_step == 0:
			_sub_off = int(choices[_sub_cursor])
			_sub_step = 1
			_sub_cursor = 0
		elif _sub_forced:
			flow.choose_injury_sub(choices[_sub_cursor])
			_sub_open = false
			_sub_forced = false
		else:
			flow.substitute(model, 0, _sub_off, choices[_sub_cursor])
			_sub_open = false
	_sub_last_fire = fire


func _draw_sub_panel(size: Vector2, k: float) -> void:
	var small := GoalFont.get_font(GoalFont.Style.SMALL_SILVER)
	var choices := _sub_choices()
	if _tactic < 0:
		var t := OriginalAssets.side_team(0)
		_tactic = t.default_tactic if t else 2
	var head := "SUBSTITUTION - %d LEFT" % flow.subs_left(0) if _can_sub() else ("NO SUBSTITUTES LEFT" if flow.substitutions else "TACTICS")
	var ask := ("WHO GOES OFF?" if _sub_step == 0 else "WHO COMES ON FOR %s?" % flow._player_name(0, _sub_off)) if _can_sub() else "FIRE: BACK TO THE GAME"
	if _sub_live:
		head = "TACTICS"
		ask = "FIRE: BACK TO THE GAME"
	if _sub_forced:
		head = "INJURY - %d SUBSTITUTION%s LEFT" % [flow.subs_left(0), "" if flow.subs_left(0) == 1 else "S"]
		ask = "%s IS INJURED: WHO COMES ON?" % flow._player_name(0, _sub_off)
	var lines := [head, ask, "TACTIC  < %s >  STICK LEFT/RIGHT" % TacticList.name_of(_tactic) if _sub_step == 0 else ""]
	if _sub_live and _can_sub():
		lines.append("SUB AT NEXT STOPPAGE  < %s >  STICK UP/DOWN" % ("YES" if _sub_wanted else "NO"))
	# v2 (owner, 21 Dec: "when your player gets injured and you need to choose a sub, you don't see their ratings"): each one's
	# overall, and for those on the pitch how fit he is and his rating in this match so far, as the half-time page has them.
	var cols := []   # per line: [fit, overall, match rating] ("" for none)
	if not choices.is_empty():
		lines.append("")
		cols.resize(lines.size())
		cols[-1] = ["FIT" if _sub_step == 0 else "", "OVR", "GAME" if _sub_step == 0 else ""]
	if _sub_rated_at != model.frame:
		_sub_rated_at = model.frame
		_sub_rated = {}
		for r in flow.player_ratings():
			_sub_rated["%d|%s" % [int(r.side), String(r.name)]] = float(r.rating)
	for i in choices.size():
		var p = flow.on_pitch[0][choices[i]] if _sub_step == 0 else choices[i]
		var note := ""
		if _sub_step == 0 and not flow.discipline.is_empty() and int(flow.discipline.speeds[0][choices[i]]) >= 0:
			note = "  (HURT)"
		lines.append("%s%2d %s %s%s" % ["> " if i == _sub_cursor else "  ", BestLineup.number(p, OriginalAssets.side_team(0)), TeamFile.POSITIONS[clampi(int(p.position), 0, 3)], String(p.name).to_upper(), note])
		var fit := ""
		var rated := ""
		if _sub_step == 0:
			var con: Dictionary = flow.condition(0, choices[i])
			fit = str(roundi(clampf((float(con.energy) - 0.6) / 0.4, 0.0, 1.0) * 100.0))
			var v: float = _sub_rated.get("0|%s" % String(p.name).to_upper(), 0.0)
			rated = "%.1f" % v if v > 0.0 else "-"
		cols.resize(lines.size())
		cols[-1] = [fit, str(PlayerRating.of(p)), rated]
	lines.append("")
	lines.append("THE MATCH WAITS WHILE YOU CHOOSE" if _sub_live else "STICK: CHOOSE   FIRE: PICK   " + ("B OR U: THE GAME PICKS" if _sub_forced else "START, B OR U: CANCEL"))
	var line_h := 10.0 * k
	var box := Rect2(Vector2(size.x / 2.0 - 145.0 * k, size.y / 2.0 - lines.size() * line_h / 2.0 - 6.0 * k), Vector2(290.0 * k, lines.size() * line_h + 12.0 * k))
	draw_rect(box, Color(0, 0, 0, 0.75))
	for i in lines.size():
		var colour := Color(1, 0.85, 0.45) if i < (4 if _sub_live else 3) else (Color.WHITE if String(lines[i]).begins_with(">") else Color(0.8, 0.8, 0.8))
		var y := box.position.y + 6.0 * k + (i + 1) * line_h - 2.0 * k
		var row: Array = cols[i] if i < cols.size() and cols[i] != null else []
		draw_string(small, Vector2(box.position.x + 8.0 * k, y), lines[i], HORIZONTAL_ALIGNMENT_LEFT, (box.size.x - 16.0 * k) if row.is_empty() else 180.0 * k, int(8 * k), colour)
		for c in row.size():   # right-aligned columns
			var ink := Color(1, 0.85, 0.45) if i == 3 else colour   # the heading over the columns
			if c == 2 and String(row[c]).is_valid_float():
				var v := float(row[c])
				ink = Color(0.5, 1.0, 0.5) if v >= 7.5 else (Color(1.0, 0.5, 0.45) if v < 5.5 else ink)
			draw_string(small, Vector2(box.position.x + (186.0 + c * 32.0) * k, y), String(row[c]), HORIZONTAL_ALIGNMENT_RIGHT, 30.0 * k, int(8 * k), ink)


## v2's floating display (owner, 26 Nov, after the Mega Drive version): no bar; the controlled
## player's number and name at the top, the message, the scores with their arrows and the
## clock along the bottom, all in the large font over the pitch with a dark shadow. The
## original's fonts; the layout is v2's.
func _draw_floating_hud(size: Vector2, k_bar: float) -> void:
	# Larger than the bar's text (the Mega Drive's is about a thirtieth of the screen height),
	# in whole-pixel steps so the bitmap font stays sharp.
	var k := maxf(floorf(size.y / 220.0), k_bar)
	var big := GoalFont.get_font(GoalFont.Style.BIG_SILVER)
	var orange := GoalFont.get_font(GoalFont.Style.BIG_ORANGE)
	var colours := _team_colours()
	var fs := int(10 * k)
	var both := bool(Settings.get_value("match", "both_names")) and not original_look and home != null
	var name_text := _controlled_name()
	if both and not viewing:
		_draw_both_names(size, k, fs, big, colours)
	elif name_text != "" and not viewing:
		_shadow_string(big, Vector2(0, 13.0 * k), name_text.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color.WHITE, k)
	var msg := "REPLAY" if replaying else flow.message
	if msg != "":
		_shadow_string(orange, Vector2(0, size.y - 17.0 * k), msg, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color.WHITE, k)
	var cx := size.x / 2.0
	var y := size.y - 5.0 * k
	var a := flow.first   # the home team on the left (22 Dec)
	var b := 1 - a
	_shadow_string(big, Vector2(cx - 70.0 * k, y), _arrow(a) + str(flow.score[a]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, colours[a], k)
	_shadow_string(big, Vector2(cx - 30.0 * k, y), flow.clock_text(Settings.get_value("match", "clock")), HORIZONTAL_ALIGNMENT_CENTER, 60.0 * k, fs, Color(1, 0.85, 0.45), k)
	_shadow_string(big, Vector2(cx + 48.0 * k, y), _arrow(b) + str(flow.score[b]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, colours[b], k)
	if flow.second_leg:   # v2 (17 Dec): a second leg's aggregate beside the score
		var agg := flow.aggregate()
		_shadow_string(GoalFont.get_font(GoalFont.Style.SMALL_SILVER), Vector2(cx + 78.0 * k, y - 1.0 * k), "AGG %d-%d" % [agg[a], agg[b]],
			HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 * k), Color(1, 0.85, 0.45), k)


## A side's direction-of-play arrow in the big font ('#' up, '$' down); they swap with the ends.
func _arrow(side: int) -> String:
	return "#" if (side == 0) != _ends_swapped else "$"


func _shadow_string(font: Font, at: Vector2, text: String, align: HorizontalAlignment, width: float, fs: int, colour: Color, k: float) -> void:
	draw_string(font, at + Vector2(k, k), text, align, width, fs, Color(0, 0, 0, 0.75))
	draw_string(font, at, text, align, width, fs, colour)


## The original's bottom bar (36 lines), see-through as match/bar_alpha says.
func _draw_bar_hud(size: Vector2, k: float, origin: Vector2) -> void:
	var bar_top := size.y - 36.0 * k
	# v2: see-through over the pitch (owner, 26 Nov; match/bar_alpha, 1.0 = the original's solid bar).
	draw_rect(Rect2(0, bar_top, size.x, 36.0 * k), Color(0.02, 0.04, 0.05, float(Settings.get_value("match", "bar_alpha"))))
	draw_rect(Rect2(0, bar_top, size.x, 2.0 * k), Color(0.42, 0.45, 0.62))
	var small := GoalFont.get_font(GoalFont.Style.SMALL_SILVER)
	var big := GoalFont.get_font(GoalFont.Style.BIG_SILVER)
	var orange := GoalFont.get_font(GoalFont.Style.BIG_ORANGE)
	var colours := _team_colours()
	var name_text := _controlled_name()
	if bool(Settings.get_value("match", "both_names")) and not original_look and home != null and not viewing:
		for i in 2:   # the home team's at the bar's left end, the away team's at its right
			var side: int = flow.first if i == 0 else 1 - flow.first
			draw_string(small, Vector2(origin.x + 4.0 * k, bar_top + 9.0 * k), _side_name(side, true).to_upper(), HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT,
				size.x - 2.0 * origin.x - 8.0 * k, int(8 * k), Color(colours[side], 1.0 if side == _names_lit() else 0.6))
	elif name_text != "" and not viewing:
		draw_string(small, Vector2(origin.x + 4.0 * k, bar_top + 9.0 * k), name_text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 * k), colours[_name_side])
	# Scores with direction arrows: the font has arrows at '#' (up) and '$' (down).
	var cx := size.x / 2.0
	var a := flow.first
	var b := 1 - a
	draw_string(big, Vector2(cx - 44.0 * k, bar_top + 11.0 * k), _arrow(a) + str(flow.score[a]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(10 * k), colours[a])
	draw_string(small, Vector2(cx - 14.0 * k, bar_top + 10.0 * k), flow.clock_text(Settings.get_value("match", "clock")), HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 * k), Color(1, 0.85, 0.45))
	draw_string(big, Vector2(cx + 18.0 * k, bar_top + 11.0 * k), _arrow(b) + str(flow.score[b]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(10 * k), colours[b])
	if flow.second_leg:
		var agg := flow.aggregate()
		draw_string(small, Vector2(cx + 44.0 * k, bar_top + 10.0 * k), "AGG %d-%d" % [agg[a], agg[b]], HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 * k), Color(1, 0.85, 0.45))
	var msg := "REPLAY" if replaying else flow.message
	if msg != "":
		draw_string(orange, Vector2(0, bar_top + 26.0 * k), msg, HORIZONTAL_ALIGNMENT_CENTER, size.x, int(10 * k))


## SCANNER Auto (traced 1 Dec, SR): at a corner ($1781e) or throw-in ($1c8d8) the original moves
## the radar away from the ball ($1112c) and puts it back when the set piece ends ($11100, the
## place saved in A5-$49b8). Six places (A5-$b54, drawn by $10f80): 0-2 down the left side, 3-5
## down the right, each top, middle or bottom. The ball right of the middle (x > 456) puts it on
## the left, else the right; the ball in the top third (y < 360) puts it at the bottom, the
## bottom third (y > 1032) at the top, and the middle third keeps its row. Fixed: it stays put.
## v2 applies the rule to the ball as seen on screen, so the horizontal view's thirds are of its
## height (v2's choice); places: v2's corner margins (13, 15) and the original's bottom edge 21
## lines up from the bottom of its 256.
var _radar_slot := 0
var _radar_saved := -1


func _radar_at(size: Vector2, k: float, rk: float) -> Vector2:
	var moving: bool = Settings.get_value("match", "scanner") == "auto" and flow.state in [MatchFlow.State.CORNER, MatchFlow.State.THROW_IN]
	if moving and _radar_saved < 0:
		_radar_saved = _radar_slot
		var b: Vector2 = _world(model.ball)
		var across := 912.0 if not horizontal else 1392.0
		var along := 1392.0 if not horizontal else 912.0
		var row := _radar_slot % 3
		if b.y < along * 360.0 / 1392.0:
			row = 2
		elif b.y > along * 1032.0 / 1392.0:
			row = 0
		_radar_slot = row + (0 if b.x > across / 2.0 else 3)
	elif not moving and _radar_saved >= 0:
		_radar_slot = _radar_saved
		_radar_saved = -1
	var box := (Vector2(48, 74) if not horizontal else Vector2(74, 48)) * rk
	var x := 13.0 * k if _radar_slot < 3 else size.x - 13.0 * k - box.x
	var y: float = [15.0 * k, (size.y - box.y) / 2.0, size.y - 21.0 * k - box.y][_radar_slot % 3]
	return Vector2(x, y)


func _draw_radar(at: Vector2, k: float, colours: Array) -> void:
	var dims := Vector2(48, 74) if not horizontal else Vector2(74, 48)
	var scale := k * dims.x / (912.0 if not horizontal else 1392.0)
	var line := Color(0.02, 0.05, 0.03)
	var box := Rect2(at, dims * k)
	draw_rect(box, line, false, k)
	var to_radar := func(w: Vector2) -> Vector2:
		if _ends_swapped:
			w = Vector2(FIELD_W - w.x, FIELD_H - w.y)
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
		if not e.has("raw") or e.get("touchline", false):
			continue
		var team := 0
		if e.get("keeper", false):
			team = 2
		elif e.side == "s2":
			team = 1
		var p: Vector2 = to_radar.call(e.at)
		draw_rect(Rect2(p - Vector2(k, k), Vector2(2.0 * k, 2.0 * k)), colours[team])
	# The ball (owner, 18 Dec: "ball doesn't show on the radar"): white with a dark edge, on top.
	if curr.has("ball"):
		var b: Vector2 = to_radar.call(curr["ball"].at)
		if box.grow(k).has_point(b):
			draw_rect(Rect2(b - Vector2(k, k) * 1.25, Vector2(k, k) * 2.5), line)
			draw_rect(Rect2(b - Vector2(k, k) * 0.75, Vector2(k, k) * 1.5), Color.WHITE)


## Kit colours for the HUD: home and away main colours, keepers orange as in the original radar.
## The referee's shirt: the first of REFEREE_SHIRTS that clashes with neither side's colours,
## else the one furthest from them.
func referee_shirt() -> Color:
	var worn := []
	var pal := Kits.palette(OriginalBinary.file("master.dex"))
	if pal.size() == Kits.COLOURS:
		for side in 2:
			var kit := OriginalAssets.side_kit(side)
			if not kit.is_empty():
				worn.append(pal[kit.main & 15].colour)
				worn.append(pal[kit.second & 15].colour)
	worn.append_array(keeper_colours)   # the owner, 18 Dec: a yellow referee by a yellow keeper
	return pick_referee_shirt(worn)


static func pick_referee_shirt(worn: Array) -> Color:
	var best: Color = REFEREE_SHIRTS[0]
	var best_gap := -1.0
	for c in REFEREE_SHIRTS:
		var gap := 9.0
		for w in worn:
			gap = minf(gap, Vector3(c.r - w.r, c.g - w.g, c.b - w.b).length())
		if gap >= REFEREE_CLASH:
			return c
		if gap > best_gap:
			best_gap = gap
			best = c
	return best


## Worked out once and kept: decoding the palette takes about 20 ms, and drawing every frame
## with it halved the frame rate (owner, 26 Nov: "not as smooth"). Cleared after the break
## screen, where kits can change.
var _colours_cache: Array = []
func _team_colours() -> Array:
	if _colours_cache.is_empty():
		_colours_cache = _work_out_team_colours()
	return _colours_cache


func _work_out_team_colours() -> Array:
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
## v2 (owner, 18 Dec: "should be able to zoom in and out on a replay"): in a replay or the highlights L2/R2 or
## - and = zoom too (L1/R1 are its speed there). Times the match's own zoom, which is back when play is.
const REPLAY_ZOOM := Vector2(0.5, 4.0)
var _replay_zoom := 1.0


func _pad_zoom(delta: float) -> void:
	if replaying:
		var pull := 0.0
		for device in Input.get_connected_joypads():
			pull += Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT)
		if absf(pull) > 0.05:
			_replay_zoom = clampf(_replay_zoom * exp(pull * delta * 1.2), REPLAY_ZOOM.x, REPLAY_ZOOM.y)
		return
	_replay_zoom = 1.0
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


## The next practice set piece (practice), to the home side at the goal it attacks.
func _practice_restart() -> void:
	_practice_play = 0
	_practice_after = 0
	_practice_count += 1
	var n := _practice_count - 1
	model.has_ball = false
	match practice:
		"penalty":
			model.ball = MatchFlow.PENALTY_SPOTS[0]
			flow._restart = {"kind": "penalty", "team": 0, "spot": MatchFlow.PENALTY_SPOTS[0], "practice": true}
			flow._start_penalty(model)
		"penalty_save":   # the owner, 13 Dec: "can we practise saving penalties too"
			model.ball = MatchFlow.PENALTY_SPOTS[1]
			flow._restart = {"kind": "penalty", "team": 1, "spot": MatchFlow.PENALTY_SPOTS[1], "practice": true}
			flow._start_penalty(model)
		"free_kick":
			var spot: Vector2 = PRACTICE_FREE_KICKS[n % PRACTICE_FREE_KICKS.size()]
			model.ball = spot
			flow._restart = {"kind": "free_kick", "team": 0, "spot": spot, "exit": Vector2i(spot), "practice": true}
			flow._start_free_kick(model)
			if _log_practice:
				print("practice free kick #%d at %s: kind %s direct %s human %s" % [n, spot, flow._set_piece.get("kind", ""), flow._set_piece.get("direct", "?"), flow._set_piece.get("human", "?")])
		"corner":
			var spot := Vector2(906.0 if n % 2 == 0 else 6.0, 6.0)
			flow._restart = {"kind": "corner", "team": 0, "spot": spot, "practice": true}
			flow.state = MatchFlow.State.OUT
			flow.message = "CORNER TO %s" % flow.names[0]
			flow._timer = 1
		"throw_in":
			var left := n % 2 == 1
			var y: float = PRACTICE_THROWS[(n / 2) % PRACTICE_THROWS.size()]
			var spot := Vector2(4.0 if left else 908.0, y)
			flow._restart = {"kind": "throw_in", "team": 0, "spot": spot, "exit": Vector2i(-1 if left else 912, int(y)), "practice": true}
			flow.state = MatchFlow.State.OUT
			flow.message = "THROW-IN TO %s" % flow.names[0]
			flow._timer = 1
