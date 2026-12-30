extends SceneTree
## the owner, 12 Dec: "from kickoff I can run in a straight line to the keeper and shoot, no
## midfielder or defender tries to block me". A scripted human who, with the ball, only runs
## straight at the goal and never shoots; prints where each run ends and why.
##   godot --headless --path game --script res://tests/run_through_probe.gd

func _init() -> void:
	if Teams.find("english.tms:Arsenal") == null:
		print("RUN THROUGH: teams not found, skipped")
		quit()
		return
	OriginalAssets.select_teams("english.tms:Arsenal", "english.tms:Liverpool")
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_seed = 3
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="): m.v2_seed = int(a.get_slice("=", 1))
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_ai_slide.enabled = true
	m.v2_dribble = true
	m.v2_close_down = not OS.get_cmdline_user_args().has("--original")
	var f := MatchFlow.new(0)
	f.scripted = true
	for side in 2:
		var t := OriginalAssets.side_team(side)
		f.player_names[side] = t.lineup().map(func(p): return p.name.to_upper())
		f.squads[side] = t.players.duplicate()
		f.on_pitch[side] = t.lineup().duplicate()
	f.start(m, 1)
	var n := 0
	var runs := 0
	var through := 0
	var start_y := 0.0
	var had := false
	var closest := 9999.0
	var chasers := {}
	var deepest := 9999.0
	var from_centre := 0
	var centre_through := 0
	while f.state != MatchFlow.State.FULL_TIME and n < 60000:
		var dir := Vector2.ZERO
		var to_ball := m.ball - m.player
		var playing := f.before_tick(m)
		if m.has_ball:
			dir = Vector2(0, -1)
			if not had:
				had = true
				start_y = m.ball.y
				closest = 9999.0
				chasers = {}
				deepest = 9999.0
			if (m.player - m.ball).length() < 20 and absf(m.ball.x - 456) < 180:
				deepest = minf(deepest, m.ball.y)
			for i in m.opponents.actors.size():
				var a = m.opponents.actors[i]
				var d: float = (Vector2(a._position()) - m.ball).length()
				closest = minf(closest, d)
				if d < 60: chasers[i + 1] = true
			if OS.get_cmdline_user_args().has("--trace") and (n % 5 == 0 or OS.get_cmdline_user_args().has("--every")):
				var k: int = m.opponents.closer if m.opponents.closer > 0 else m.opponents.nearest
				var a = m.opponents.actors[k - 1]
				var ap := Vector2(a._position())
				print("  n %5d c%2d ball (%3d,%4d) spd %3d | nearest %d at (%3d,%4d) d %3d spd %3d max %3d dir %d mode %s %s hd %d" % [n, m.opponents.closer, m.ball.x, m.ball.y, m.movement.speed_fixed >> 16, k, ap.x, ap.y, (ap - m.ball).length(), a.movement.speed_fixed >> 16, a.movement.maximum_speed, a.movement.direction, a.mode, m.opponents.closer_route, (m.player - m.ball).length()])
		else:
			dir = to_ball.normalized() if to_ball.length() > 4.0 else Vector2.ZERO
			if had:
				had = false
				var end_y: float = m.ball.y
				if start_y - end_y > 150:
					runs += 1
					var reached: bool = deepest < 200
					if reached: through += 1
					if absf(start_y - 696.0) < 80.0:
						from_centre += 1
						if reached: centre_through += 1
					print("run y %4d -> %4d (deepest on the ball, central %4d)  %s  closest defender %3d px, %d within 60 px, by %s" % [start_y, end_y, deepest, "REACHED GOAL AREA" if reached else "stopped", closest, chasers.size(), str(m.opponent_events.map(func(e): return e.kind))])
		f.input_direction = -1
		f.input_fire = false
		if playing:
			m.tick(dir, false)
		f.after_tick(m)
		n += 1
	print("RUN THROUGH: %d long runs, %d reached the goal area, score %s" % [runs, through, f.score])
	print("FROM THE CENTRE: %d runs, %d reached the goal area" % [from_centre, centre_through])
	quit()
