extends Node
## The pad's Y in the real match scene (29 Dec): the replay with option match/bicycle_button off; with it on, a bicycle kick while
## the ball is in play and the replay when play has stopped.
##   godot --headless --fixed-fps 50 --path game res://tests/bicycle_button_probe.tscn
## Its options are in a folder of its own. Prints "BICYCLE BUTTON: n checks, m failures".

var dir := "user://bicycle_test_%d" % OS.get_process_id()
var checks := 0
var failures := 0


func _ready() -> void:
	seed(1)
	DirAccess.make_dir_recursive_absolute(dir)
	Settings.PATH = dir + "/settings.cfg"
	Settings.reread()
	if not GameData.ready_to_play():
		print("BICYCLE BUTTON: skipped (no game files)")
		get_tree().quit()
		return
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Settings.get_value("match", "bicycle_button") == false, "off to begin with")
	await _one(false)
	await _one(true)
	print("BICYCLE BUTTON: %d checks, %d failures" % [checks, failures])
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	DirAccess.remove_absolute(dir)
	get_tree().quit(1 if failures else 0)


func _check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print(("PASS " if ok else "FAIL ") + what)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _y(button := JOY_BUTTON_Y) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _one(on: bool) -> void:
	var how := "on: " if on else "off: "
	Settings.set_value("match", "bicycle_button", on)
	get_tree().change_scene_to_file("res://scenes/match.tscn")
	await _frames(10)
	var v := get_tree().current_scene
	var n := 0
	while v.flow.state != MatchFlow.State.PLAY and n < 3000:   # the walk-out, the kick-off
		n += 1
		if n % 40 == 0 or n % 40 == 4:
			var e := InputEventKey.new()
			e.physical_keycode = KEY_K
			e.keycode = KEY_K
			e.pressed = n % 40 == 0
			Input.parse_input_event(e)
		await get_tree().process_frame
	_check(v.flow.state == MatchFlow.State.PLAY, how + "the ball is in play")
	await _frames(100)
	# A ball dropping on to the player's man.
	var m = v.model
	m.has_ball = false
	m.opponents.owner = -1
	m.ball_motion.position_fixed = m.movement.fixed_position + Vector2i(0, -8 * 65536)
	m.ball_motion.velocity_fixed = Vector2i.ZERO
	m.ball_motion.height_fixed = 60 << 16
	m.ball_motion.vertical_velocity_fixed = 0
	await _y()
	if on:
		var struck := false
		for i in 40:
			struck = struck or m.v2_slide.overhead.kick_clock > 0
			await get_tree().process_frame
		_check(not v.replaying, how + "Y in play is no replay")
		_check(m.v2_slide.bicycle.started == 1 and struck, how + "Y in play is a bicycle kick")
		await _y(JOY_BUTTON_RIGHT_STICK)
		_check(v.replaying, how + "R3 in play is the replay")
		await _y(JOY_BUTTON_RIGHT_STICK)
	else:
		_check(v.replaying and m.v2_slide.bicycle.started == 0, how + "Y in play is the replay")
		await _y()
	_check(not v.replaying, how + "back in the match")
	n = 0
	while v.flow.state == MatchFlow.State.PLAY and n < 200:   # out for a throw-in
		n += 1
		m.ball_motion.position_fixed = Vector2i(m.ball_motion.position_fixed.x + (12 << 16), 700 << 16)
		m.ball_motion.velocity_fixed = Vector2i(6 << 16, 0)
		await get_tree().process_frame
	_check(v.flow.state != MatchFlow.State.PLAY, how + "play has stopped (%s)" % MatchFlow.State.keys()[v.flow.state])
	await _y()
	_check(v.replaying, how + "Y when play has stopped is the replay")
	await _y()
	_check(not v.replaying, how + "Y again leaves it")
