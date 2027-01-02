extends Node
## A career match in the real match scene, worked with a pad's buttons from the kick-off to full time and back to the career
## (the owner, 23 Dec: "at the end of the game the continue would not work").
##   godot --headless --fixed-fps 50 --path game res://tests/full_time_probe.tscn -- [way=continue|tactic|play|report|heatmap|subs|ask|replay] [cup] [seed=N]
## Its saves and options are in a folder of its own. Prints "FULL TIME: n checks, m failures".

var dir := "user://full_time_test_%d" % OS.get_process_id()
var way := "continue"
var match_seed := 1
var checks := 0
var failures := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("way="): way = a.substr(4)
		if a.begins_with("seed="): match_seed = int(a.substr(5))
	seed(match_seed)
	DirAccess.make_dir_recursive_absolute(dir)
	Settings.PATH = dir + "/settings.cfg"
	Settings.reread()
	C26Career.DIR = dir + "/career26"
	ReplayStore.DIR = dir + "/replays"
	TacticList.PATH = dir + "/tactics.json"
	var packs := C26Pack.installed()
	if packs.is_empty() or not GameData.ready_to_play():
		print("FULL TIME: skipped (no game files or career pack)")
		get_tree().quit()
		return
	# This node outlives the change of scene.
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	await get_tree().process_frame
	await get_tree().process_frame
	await _run(C26Career.start(C26Pack.load_pack(packs.keys()[0]), "tottenham_hotspur", match_seed))
	print("FULL TIME: %d checks, %d failures" % [checks, failures])
	_clear(dir)
	while C26World.reading():
		await get_tree().process_frame
	get_tree().quit(1 if failures else 0)


func _clear(path: String) -> void:
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path + "/" + f)
	for d in DirAccess.get_directories_at(path):
		_clear(path + "/" + d)
	DirAccess.remove_absolute(path)


func _check(ok: bool, what: String) -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _button(b: int, held := 4) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(held)


var _keys := {}
func _key(k: Key, down: bool) -> void:
	if _keys.get(k, false) == down:
		return
	_keys[k] = down
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)


## Plays as someone might: after the ball, tapping fire.
func _play(v: Node, n: int) -> void:
	var to: Vector2 = v.model.ball - v.model.movement.position_pixels()
	if v._ends_swapped and not v.flow.human_aiming():
		to = -to
	if v.model.has_ball or v._sub_open:
		to = Vector2([-9, 0, 9][n / 60 % 3], -9 if v._sub_open == (n / 8 % 2 == 0) else 0)
	_key(KEY_LEFT, to.x < -3)
	_key(KEY_RIGHT, to.x > 3)
	_key(KEY_UP, to.y < -3)
	_key(KEY_DOWN, to.y > 3)
	_key(KEY_K, n % 30 < 4)


## A man moved on TEAM CHANGES' MOVE PLAYERS at half time: his side plays the second half by it.
func _half_time_tactic(v: Node) -> void:
	var screen: Control = v._break_layer.get_child(0)
	v._open_break_page("changes", screen)
	await _frames(20)
	var page: Control = v._break_layer.get_child(1)
	page.press("edit")
	await _frames(20)
	var editor: Control = v._break_layer.get_child(2)
	editor.press("shape")   # both pitches
	editor._put("without8", Vector2(300, 1200))
	editor.press("save")
	await _frames(20)
	_check(page.visible and page.tactics[0] == TacticList.MINE, "MOVE PLAYERS at half time: kept and chosen")
	_check(v.model.formation.roles.any(func(r): return int(r[TacticList.WITHOUT][0]) == 300 and int(r[TacticList.WITHOUT][1]) == 1200), "and in the match")
	page.press("done")
	await _frames(20)


## The tactic changed while the ball is in play (the owner, 2 Jan 2027): START opens the panel, the match waits, the stick changes it, up
## books a substitution, and the button that closes it doesn't play the ball.
func _tactic_in_play(v: Node) -> void:
	for k in _keys.keys():
		_key(k, false)
	_key(KEY_RIGHT, true)   # running as it opens
	await _frames(4)
	if v.flow.state != MatchFlow.State.PLAY or v._sub_open:
		return
	await _button(JOY_BUTTON_START)
	var at: int = v.model.frame
	var was: int = v._tactic
	var roles = v.model.formation.roles.duplicate(true)
	_check(v._sub_open and v._sub_live and v.flow.state == MatchFlow.State.PLAY, "START in play opens the tactics: " + _where(v))
	await _frames(20)
	_check(v.model.frame == at, "the match waits")
	_check(v._tactic == was, "the stick held as it opened changes nothing")
	_key(KEY_RIGHT, false)
	await _frames(4)
	_key(KEY_RIGHT, true)
	await _frames(4)
	_key(KEY_RIGHT, false)
	await _frames(4)
	_check(v._tactic >= 0 and v.model.formation.roles != roles, "right: another tactic, and the side plays it (%s)" % TacticList.name_of(v._tactic))
	var want: bool = v._sub_wanted
	_key(KEY_UP, true)
	await _frames(4)
	_key(KEY_UP, false)
	await _frames(4)
	_check(v._sub_wanted != want and v._sub_open, "up: a substitution booked")
	_key(KEY_UP, true)
	await _frames(4)
	_key(KEY_UP, false)
	await _frames(4)
	_key(KEY_K, true)
	await _frames(12)
	_check(not v._sub_open and v.model.frame > at and v._fire_wait, "fire: back to the game, and the ball isn't played by it")
	_key(KEY_K, false)
	await _frames(3)
	_check(not v._fire_wait, "until it is let go")
	_changed += 1


var _changed := 0


func _view() -> Node:
	var s := get_tree().current_scene
	return s if s != null and "flow" in s else null


func _where(v: Node) -> String:
	var on := get_viewport().gui_get_focus_owner()
	return "state %s, break %s, focus %s, sub panel %s, quit asked %s, replaying %s, paused %s" % [MatchFlow.State.keys()[v.flow.state], v._break_layer != null, on, v._sub_open, v._quit_ask, v.replaying, get_tree().paused]


func _run(c: C26Career) -> void:
	if "cup" in OS.get_cmdline_user_args():
		while not c.season.finished() and (c.pending().is_empty() or c.pending().kind == "league"):
			if c.pending().is_empty():
				c.advance()
			else:
				c.quick_player(c.pending())
	while c.pending().is_empty():
		c.advance()
	print("the match: %s" % [c.pending()])
	c.save(C26Career.slot)
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await _frames(5)
	var before := C26View.club_last(c)
	get_tree().current_scene._play_c26_match(c, c.pending())
	await _frames(3)
	get_tree().change_scene_to_file("res://scenes/match.tscn")
	await _frames(5)
	var v := _view()
	_check(v != null, "the match opens")
	var n := 0
	var halves := 0
	while n < 120000 and not (v.flow.state == MatchFlow.State.FULL_TIME and v._break_layer != null):
		n += 1
		if v._break_layer != null:
			halves += 1
			for k in _keys.keys():
				_key(k, false)
			await _frames(20)
			if way == "tactic" and halves == 1:
				await _half_time_tactic(v)
			await _button(JOY_BUTTON_A)
			await _frames(10)
			if halves > 20:
				_check(false, "half time goes on: " + _where(v))
				return
		else:
			if way == "play" and n % 400 == 399 and _changed < 12 and v.flow.state == MatchFlow.State.PLAY and not v._sub_open and not v.replaying and not v._quit_ask:
				await _tactic_in_play(v)
				continue
			_play(v, n)
			await get_tree().process_frame
	for k in _keys.keys():
		_key(k, false)
	print("score %s, fouls %s, injuries %s, subs %d, half times %d" % [v.flow.score, v.flow.discipline.get("fouls"), v.flow.injury_log, v.flow.subs_log.size(), halves])
	_check(v.flow.state == MatchFlow.State.FULL_TIME and v._break_layer != null, "full time's screen opens: " + _where(v))
	await _frames(30)
	if way == "play":
		_check(_changed >= 6, "%d changes of tactic in play" % _changed)
	match way:
		"report":
			for i in 8:
				if v._break_layer.get_child(0)._hover == "report":
					break
				await _button(JOY_BUTTON_DPAD_RIGHT)
			for i in 3:   # the report, its ratings, and out of them
				await _button(JOY_BUTTON_A)
				await _frames(25)
		"heatmap":
			for i in 8:
				if v._break_layer.get_child(0)._hover == "heatmap":
					break
				await _button(JOY_BUTTON_DPAD_RIGHT)
			await _button(JOY_BUTTON_A)
			await _frames(25)
			await _button(JOY_BUTTON_A)
			await _frames(25)
		"subs":
			await _button(JOY_BUTTON_START)
		"ask":
			await _button(JOY_BUTTON_BACK)
		"replay":
			await _button(JOY_BUTTON_Y)
	await _frames(20)
	print("before CONTINUE: " + (_where(v) if is_instance_valid(v) else "the match has gone"))
	var t0 := Time.get_ticks_msec()
	await _button(JOY_BUTTON_A)
	await _frames(60)
	print("CONTINUE took %d ms" % (Time.get_ticks_msec() - t0))
	var left := _view() == null
	_check(left, "CONTINUE leaves the match" + ("" if left else ": " + _where(v)))
	if not left:
		return
	var main = get_tree().current_scene
	_check(main._current == "c26", "and goes to the career (%s)" % main._current)
	var after := C26View.club_last(C26Career.load_slot(C26Career.slot))
	_check(not after.is_empty() and after != before, "with the result kept")
	var hub = main._screen
	_check(get_viewport().gui_get_focus_owner() == hub, "and the pad works there (%s)" % get_viewport().gui_get_focus_owner())
