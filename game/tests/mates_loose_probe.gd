extends SceneTree
## 22 Dec, match/mates_loose_ball: while the player slides, the nearest team-mate goes for a loose ball and takes it away from goal.
## Loose balls near a person's goal just after a slide that missed, with one opponent near, the option off and on: who gets there first.
##   godot --headless --path game --script res://tests/mates_loose_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func once(n: int, on: bool, after := 40) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = n
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_seed = n
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_slide.enabled = true
	m.v2_dribble = true
	m.v2_tap_buffer_on = true
	m.v2_release_fire = true
	m.v2_nearest_control = true
	m.v2_mates_loose = on
	m.v2_loose_after = after
	var f := MatchFlow.new(2)
	f.start(m, 0)
	f.state = MatchFlow.State.PLAY
	for i in 10:
		m.opponents.actors[i].movement.fixed_position = Vector2i(Vector2(60 + 80 * i, 300) * 65536.0)
		m.players[i].fixed_position = Vector2i(Vector2(60 + 80 * i, 400) * 65536.0)
	var ball := Vector2(rng.randf_range(300, 600), rng.randf_range(1150, 1300))
	var place := func(mover, d: float) -> void:
		mover.fixed_position = Vector2i((ball + Vector2(d, 0).rotated(rng.randf_range(0, TAU))) * 65536.0)
	m.players[5].fixed_position = Vector2i((ball + Vector2(24, 0)) * 65536.0)
	m.players[5].direction = 2   # sliding away from it
	m.controlled_index = 5
	m.movement = m.players[5]
	place.call(m.players[2], rng.randf_range(35, 75) if n <= 90 else rng.randf_range(12, 26))
	place.call(m.opponents.actors[8].movement, rng.randf_range(35, 100))
	m.ball_motion.height_fixed = 0
	m.ball = ball
	m.ball_velocity = Vector2.ZERO
	m.has_ball = false
	m.passing_target = -1
	m.opponents.owner = -1
	m.last_touch_side = 2
	var out := {"slid": false, "first": "none", "mate": 0, "long": 0, "goal": false, "own": false, "ended": false}
	for t in 100:
		var to := m.ball - Vector2(m.movement.position_pixels())
		var up: bool = out.slid and not m.v2_slide.active()
		m.tick(Vector2.RIGHT if not up else (Vector2.UP if m.has_ball else to.normalized()), t < 3)   # up again, the person runs at the ball
		if m.v2_slide.active():
			out.slid = true
			out.long += 1
		if m.v2_mate_on_ball >= 0:
			out.mate += 1
			out.own = out.own or m.ball.y > ball.y + 8.0   # taken towards his own goal
		if out.first == "none":
			if m.v2_mate_on_ball >= 0 or m.has_ball or (m.last_touch_side == 1 and m.ball.distance_to(ball) > 2.0): out.first = "ours"
			elif m.opponents.owner > 0: out.first = "theirs"
		if "goal" in m.v2_events:
			out.goal = true
			break
	out.at = m.ball
	return out


func _init() -> void:
	OriginalAssets.as_filed = false
	OriginalAssets.select_teams("c26_first_division.tms:North London Red", "c26_first_division.tms:West London Blue")
	var sums := []
	for on in [false, true]:
		var s := {"n": 0, "slid": 0, "ours": 0, "theirs": 0, "none": 0, "mate": 0, "goals": 0, "own": 0, "updates": 0}
		for n in range(1, 121):
			var r := once(n, on)
			s.n += 1
			s.slid += int(r.slid)
			s[r.first] += 1
			s.mate += int(r.mate > 0)
			s.goals += int(r.goal)
			s.updates += r.long
			s.own += int(r.own)
		print("      option %s: %s" % ["on " if on else "off", s])
		sums.append(s)
	check(sums[1].slid >= 110, "the player slides (now and then another is nearer)")
	check(sums[0].mate == 0, "off: nobody goes, as in the original")
	check(sums[1].ours > sums[0].ours and sums[1].theirs < sums[0].theirs, "on: ours more often, theirs less")
	check(sums[1].mate > 5 and sums[1].own == 0, "a team-mate there first takes it, never towards his own goal")
	check(sums[1].goals < sums[0].goals, "fewer goals against")
	check(once(7, true) == once(7, true), "the same twice")
	print("MATES LOOSE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
