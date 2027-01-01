extends Node
## Presses at random through the real menus and matches (the owner, 21 Dec: a long test). Run it with APPDATA set to a copy of the
## player's folder: it changes options, plays matches and starts careers there. Stays out of the pages that open Windows' own.
##   godot --headless --fixed-fps 50 --audio-driver Dummy --path game res://tests/monkey.tscn -- <seed> <seconds> [screen]
## Prints "MONKEY <seed>: n presses, m screens, k matches"; script errors show in the output.

const AWAY := ["import", "import_data", "replays", "options", "original_options", "browser", "lan", "quit", "teams", "edit_teams", "controls"]
const START := ["title", "single", "league", "league_design", "league_table", "cup", "cup_design", "cup_table", "intl", "intl_pick", "intl_table", "c26_menu", "c26", "c26",
	"c26_squad", "c26_sell", "c26_team", "c26_fixtures", "c26_stats", "c26_stats", "c26_club_season", "c26_seasons", "c26_transfers", "c26_clubs", "c26_table", "c26_cups", "c26_results", "c26_scorers",
	"c26_free", "c26_wishlist", "c26_deals", "c26_news", "c26_assistant", "c26_board", "c26_finances", "c26_money", "c26_stadium", "c26_history", "c26_jobs", "c26_intl", "match_screen", "comp_stats", "practice"]
var r := RandomNumberGenerator.new()
var until := 0
var seen := {}
var presses := 0
var matches := 0
var ended := 0
var in_match := 0
var last := []
var only := ""


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	r.seed = int(a[0])
	until = Time.get_ticks_msec() + int(a[1]) * 1000
	only = a[2] if a.size() > 2 and not a[2].begins_with("--") else ""
	assert(ProjectSettings.globalize_path("user://").contains("goals-soak"))
	if not ProjectSettings.globalize_path("user://").contains("goals-soak"):
		print("MONKEY: refused, not in a copy")
		get_tree().quit()
		return
	if "--shuffle" in a:
		print("settings: ", preload("res://tests/shuffle_settings.gd").shuffle(r))
	Settings.set_value("match", "length", 0)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_begin.call_deferred()


## Under the root, so it stays when the scene changes to a match and back.
func _begin() -> void:
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _process(_d: float) -> void:
	if Time.get_ticks_msec() > until:
		print("MONKEY %d: %d presses, %d screens, %d matches started, %d back from one  %s" % [r.seed, presses, seen.size(), matches, ended, seen])
		set_process(false)
		get_tree().quit()
		return
	var now := get_tree().current_scene
	if now == null:
		return
	if "_current" in now:
		if in_match > 0:
			in_match = 0
			ended += 1
			if OriginalAssets.competition():
				print("FAIL back from a match with a competition's still in hand, on %s" % now._current)
			for k in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SPACE, KEY_KP_0, KEY_W, KEY_A, KEY_S, KEY_D]:
				_key(k, false)
		var at := String(now._current)
		seen[at] = int(seen.get(at, 0)) + 1
		if now._screen != null and now._screen.has_signal("start_match") and r.randf() < 0.05:   # kick off, whatever it's for
			now._screen.start_match.emit()
			return
		if at == "c26" and r.randf() < 0.02 and now._screen != null and now._screen.has_signal("chosen") \
				and "top_buttons" in now._screen and now._screen.top_buttons.any(func(b): return b[0] == "play"):
			now._screen.chosen.emit("play")
			return
		if at in AWAY or r.randf() < (0.2 if at == "title" else 0.01):
			OriginalAssets.leave_match()   # as the match page's Back does: this jump goes round it
			now._show(START[r.randi() % START.size()] if only == "" or r.randf() < 0.3 else only)
			return
		if Engine.get_process_frames() % 2 == 0:
			return
		_press(["ui_accept", "ui_accept", "ui_accept", "ui_down", "ui_down", "ui_up", "ui_left", "ui_right", "ui_right", "ui_page_down", "ui_cancel"][r.randi() % 11])
		if r.randf() < 0.1:
			_click(now)
	else:
		if in_match == 0:
			matches += 1
			print("MATCH %s v %s" % [OriginalAssets.side_team(0).name if OriginalAssets.side_team(0) else "?", OriginalAssets.side_team(1).name if OriginalAssets.side_team(1) else "?"])
		in_match += 1
		_play(now)
		if in_match % 5000 == 0:
			var f = now.get("flow")
			print("  %d frames: state %s half %s clock %s score %s quit asked %s break %s" % [in_match, f.state, f.half, f.minute(), f.score, now._quit_ask, now._break_layer != null])
			if f.state == MatchFlow.State.KICK_OFF and f._ko_actor != null:
				var ko = f._ko_actor
				print("  kick-off: team %d %s wants %d faces %d speed %d controlled %s sub panel %s replaying %s paused %s input %s %s, man %s ball %s, updates %d" % [f.kicking_team, ko.mode, ko.desired_direction, f._kicker.direction, f._kicker.speed_fixed, ko.controlled, now._sub_open, now.replaying, get_tree().paused, f.input_direction, f.input_fire, f._kicker.position_pixels(), now.model.ball, now.model.frame])
		if in_match > 120000:   # a match that never ends
			print("FAIL a match still going after %d frames" % in_match)
			in_match = 1


## The keys a match reads. At its own kick-off it runs to the ball, as a person would; else a way for a while, fire now and
## then, and sometimes a key that opens something (Esc asks about leaving). The break's screens take the menus' presses.
func _play(now: Node) -> void:
	var f = now.get("flow")
	if f == null:
		return
	if now._quit_ask:   # fire: leave; Esc: carry on
		if in_match % 20 == 0:
			var k: int = KEY_SPACE if r.randf() < 0.5 else KEY_ESCAPE
			_key(k, true)
		elif in_match % 20 == 10:
			_key(KEY_SPACE, false)
			_key(KEY_ESCAPE, false)
		return
	if now._break_layer != null:
		if in_match % 10 == 0:
			_press(["ui_accept", "ui_accept", "ui_down", "ui_up", "ui_right", "ui_left", "ui_cancel"][r.randi() % 7])
		return
	if f.state == MatchFlow.State.KICK_OFF and f.kicking_team == 0:
		var to: Vector2 = now.model.ball - now.model.movement.position_pixels()
		if in_match % 600 > 500:   # the field drawn the other way round
			to = -to
		_key(KEY_LEFT, to.x < -2.0)
		_key(KEY_RIGHT, to.x > 2.0)
		_key(KEY_UP, to.y < -2.0)
		_key(KEY_DOWN, to.y > 2.0)
	elif in_match % 25 == 0:
		for k in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			_key(k, r.randf() < 0.35)
	if in_match % 9 == 0:
		_key(KEY_SPACE, r.randf() < 0.4)
	if in_match % 11 == 0:   # and player 2, when the match page was left with two
		_key(KEY_KP_0, r.randf() < 0.4)
		_key([KEY_W, KEY_A, KEY_S, KEY_D][r.randi() % 4], r.randf() < 0.3)
	if r.randf() < 0.001:
		var k: int = [KEY_ESCAPE, KEY_L, KEY_U, KEY_H, KEY_P, KEY_1, KEY_2, KEY_3, KEY_TAB][r.randi() % 9]
		_key(k, true)
		_key(k, false)


func _key(code: int, pressed: bool) -> void:
	if Input.is_physical_key_pressed(code) == pressed:
		return
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.keycode = code as Key
	e.pressed = pressed
	Input.parse_input_event(e)


func _action(name: String, pressed: bool) -> void:
	var e := InputEventAction.new()
	e.action = name
	e.pressed = pressed
	Input.parse_input_event(e)


func _press(name: String) -> void:
	presses += 1
	_action(name, true)
	_action(name, false)


func _click(_now: Node) -> void:
	var at := Vector2(r.randf() * 1280.0, r.randf() * 720.0)
	var m := InputEventMouseMotion.new()
	m.position = at
	Input.parse_input_event(m)
	var b := InputEventMouseButton.new()
	b.position = at
	b.button_index = MOUSE_BUTTON_LEFT if r.randf() < 0.85 else MOUSE_BUTTON_RIGHT
	b.pressed = true
	Input.parse_input_event(b)
	var u: InputEventMouseButton = b.duplicate()
	u.pressed = false
	Input.parse_input_event(u)
