extends SceneTree
## Kick-off pass probe (andre, 11 Dec: "you can pass but the player you pass to immediately kicks
## the ball"). The human taps fire (TAP updates) with the stick left; prints the 60 updates after
## the kick: who is controlled, the ball, and every kick.
##   godot --headless --path game --script res://tests/ko_pass_probe.gd -- [tap] [dir]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var tap := int(args[0]) if args.size() > 0 else 4
	var dir := int(args[1]) if args.size() > 1 else 6
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_release_fire = true
	m.v2_tap_buffer_on = true
	var f := MatchFlow.new(0)
	f.kickoff_aim_held = true
	f.kickoff_pass = true
	f.start(m, 1)
	var pressed := -1
	var kicked := -1
	var kicks := m.last_kick_frame
	for t in 400:
		if pressed < 0 and f.state == MatchFlow.State.KICK_OFF and f.controls_active() and t > 30:
			pressed = t
		var fire := pressed >= 0 and t - pressed < tap
		f.input_direction = dir if kicked < 0 else -1
		f.input_fire = fire
		var adv := f.before_tick(m)
		if adv:
			m.tick(Vector2.ZERO if kicked < 0 else Vector2.ZERO, fire)
		f.after_tick(m)
		if kicked < 0 and f.state == MatchFlow.State.PLAY:
			kicked = t
			print("kick-off struck at t=%d (pressed %d), target %d" % [t, pressed, m.passing_target])
		if kicked >= 0:
			if m.last_kick_frame != kicks:
				kicks = m.last_kick_frame
				print("  t=%d KICK by controlled %d pass_kind %s" % [t, m.controlled_index, m.pass_kind])
			if t - kicked < 40:
				print("  t=%d fire=%s ctl=%d has=%s ball=%s v=%s hold=%d tapwait=%d" % [t, fire, m.controlled_index, m.has_ball, m.ball, Vector2(m.ball_motion.velocity_fixed) / 65536.0, m.v2_fire_hold, m.v2_tap_wait])
			if t - kicked > 60:
				break
	quit()
