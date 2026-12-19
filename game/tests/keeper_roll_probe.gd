extends SceneTree
## Keeper roll-out (option match/keeper_roll, the owner 14 Dec: "when the keeper has the ball he should
## be able to roll it out to a defender"): the human side's keeper is given the ball, then fire is
## pressed with each stick direction (and none); prints who it went to, whether it stayed on the
## ground, and whether that player then had it.
##   godot --headless --path game --script res://tests/keeper_roll_probe.gd

func _init() -> void:
	OriginalAssets.as_filed = true
	OriginalAssets.select_teams("english.tms:Arsenal", "english.tms:Leeds United")
	var ok := 0
	for stick in [-1, 0, 1, 7, 2, 6]:
		var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		m.v2_goal_frame = true
		m.v2_home_keeper = true
		m.v2_keeper_roll = true
		var f := MatchFlow.new(0)
		f.start(m, 1)
		f.before_tick(m)
		f.state = MatchFlow.State.PLAY
		for t in 5:
			m.tick(Vector2.ZERO, false)
		# The home keeper (side 1, the bottom goal) holding the ball on his line.
		var k := m.v2_keeper
		var at := Vector2i(456, 1330)
		k.movement.fixed_position = Vector2i(at.x << 16, at.y << 16)
		m.ball_motion.position_fixed = k.movement.fixed_position
		m.ball_motion.velocity_fixed = Vector2i.ZERO
		m.ball_motion.height_fixed = 0
		m.ball_motion.vertical_velocity_fixed = 0
		m.ball_motion.gravity = 0
		k.mode = "holding_delay"
		k.timer = 400
		var dir := Vector2.ZERO if stick < 0 else Vector2(sin(stick * TAU / 8.0), -cos(stick * TAU / 8.0))
		m.tick(dir, true)
		var target := m.passing_target
		var top := 0
		var got := false
		var tpos := Vector2i.ZERO
		if target >= 0:
			tpos = Vector2i(m.players[target].fixed_position.x >> 16, m.players[target].fixed_position.y >> 16)
		for t in 200:
			m.tick(Vector2.ZERO, false)
			top = maxi(top, m.ball_motion.height_fixed >> 16)
			if m.controlled_index == target and m.has_ball:
				got = true
				break
		print("stick %2d: to player %d at %s, ball's top %d px, received %s (keeper %s)" % [stick, target, tpos, top, got, k.mode])
		if target >= 0 and got and top <= 12:
			ok += 1
	print("KEEPER ROLL: %d of 6 OK" % ok)
	quit()
