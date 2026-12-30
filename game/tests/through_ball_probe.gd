extends SceneTree
## Option match/through_ball (28 Dec; V2ThroughBall): the button held sends a team-mate on a run, let go plays the ball ahead of
## him; a very good passer finds him, a poor one often doesn't; off, the button does nothing.
##   godot --headless --path game --script res://tests/through_ball_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func once(seed: int, passing: int, on := true, stick := Vector2.UP, hold := 20, mate := Vector2(500, 560), at := Vector2(456, 760), foe := Vector2.ZERO, turn := Vector2.INF) -> Dictionary:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_seed = seed
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_dribble = true
	m.v2_release_fire = true
	m.v2_tap_buffer_on = true
	m.v2_tuning = true
	m.v2_skill_effects = true
	m.through.on = on
	var f := MatchFlow.new(2)
	f.start(m, 0)
	f.state = MatchFlow.State.PLAY
	m.shooting.random_words = Vector3i(seed * 7919 & 0xffff, seed * 104729 & 0xffff, (seed * 31337 & 0xffff) | 1)
	for i in 10:   # the rest out of the way
		m.players[i].fixed_position = Vector2i(40 + 20 * i, 1300) * 65536
		m.opponents.actors[i].movement.fixed_position = Vector2i(860, 1000 + 30 * i) * 65536
	m.players[5].fixed_position = Vector2i(at) * 65536
	m.players[5].direction = OriginalBallControl.direction_sector(Vector2i(stick * 100))
	m.players[8].fixed_position = Vector2i(mate) * 65536
	if foe != Vector2.ZERO:
		m.opponents.actors[5].movement.fixed_position = Vector2i(foe) * 65536
	m.passing_skills = range(11).map(func(_i): return passing)
	m.controlled_index = 5
	m.movement = m.players[5]
	m.ball_motion.height_fixed = 0
	m.ball = at + stick * 6.0
	m.ball_velocity = Vector2.ZERO
	m.passing_target = -1
	m.has_ball = true
	var out := {"runner": -1, "ran": 0.0, "played": -1, "got": -1, "at": Vector2.ZERO, "ahead": 0.0, "stray": 0, "kick": 0.0, "arrives": 0.0, "pace": 0.0, "front": 0.0, "touched": 0, "over": 0.0, "chip": false, "msec": 0.0, "due": 0, "late": false}
	for t in 260:
		m.through.held = t >= 4 and t < 4 + hold
		if foe != Vector2.ZERO and out.played < 0:   # he holds his ground until it is played
			m.opponents.actors[5].movement.fixed_position = Vector2i(foe) * 65536
		var before: Vector2 = m.players[8].position_pixels()
		var clock := Time.get_ticks_usec()
		m.tick(turn if turn != Vector2.INF and out.played >= 0 and t > out.played + 10 else stick, false)
		if out.played < 0 and m.through.played > 0:
			out.msec = (Time.get_ticks_usec() - clock) / 1000.0
			out.chip = m.through.chipped
			out.due = m.through.flight - V2ThroughBall.AFTER
		elif out.played >= 0 and not m.has_ball:
			out.front = maxf(out.front, m.players[8].position_pixels().y - m.ball.y)
			if foe != Vector2.ZERO and absf(m.ball.y - foe.y) < 6.0:
				out.over = maxf(out.over, m.ball_motion.height_fixed / 65536.0)
		if m.through.played > 0 and out.played < 0 and m.controlled_index != 8: out.late = true
		if m.through.runner >= 0 and out.runner < 0: out.runner = m.through.runner
		if m.through.played > 0 and out.played < 0:
			out.played = t
			out.ran = mate.y - before.y
			out.ahead = before.distance_to(m.through.meet)
			out.stray = m.through.last_stray
			out.kick = m.ball_velocity.length()
		if out.played >= 0 and m.controlled_index == 8 and m.has_ball:
			out.got = t - out.played
			out.arrives = m.through.weight.y
			out.pace = m.players[8].position_pixels().distance_to(before)
			out.at = m.ball
			break
		if out.played >= 0 and m.passing_target < 0:
			break
	return out


func _init() -> void:
	OriginalAssets.as_filed = false
	OriginalAssets.select_teams("c26_first_division.tms:North London Red", "c26_first_division.tms:West London Blue")
	var one := once(1, 90)
	print("      ", one)
	check(one.runner == 8 and one.ran > 20.0, "the button held: he runs before the ball is played (%d px)" % one.ran)
	check(one.got > 0 and one.ahead > 50.0 and one.at.y < 560.0 - one.ran, "let go: played %d px ahead of him, and he runs on to it" % one.ahead)
	check(not one.late, "he is the player's as soon as it is played")
	var let_go := once(1, 90, true, Vector2.UP, 20, Vector2(500, 560), Vector2(456, 760), Vector2.ZERO, Vector2.ZERO)
	check(let_go.got == one.got, "with the stick let go he still runs on to it")
	check(once(1, 90, true, Vector2.UP, 20, Vector2(500, 560), Vector2(456, 760), Vector2.ZERO, Vector2.RIGHT).got < 0, "pull the stick another way and he goes that way")
	var again := once(1, 90)
	one.erase("msec")
	again.erase("msec")
	check(again.hash() == one.hash(), "the same presses, the same ball")
	check(once(1, 90, true, Vector2.UP, 90).played in range(50, 70), "held too long, it goes by itself")
	check(once(1, 90, false).played < 0, "off: the button does nothing")
	check(once(1, 90, true, Vector2.DOWN).played < 0, "not back towards his own goal")
	var near := once(1, 90, true, Vector2.UP, 20, Vector2(470, 130), Vector2(456, 330))
	check(near.played >= 0, "close to goal it is still played (%s)" % near)
	check(V2ThroughBall.stray(90) == 0 and V2ThroughBall.stray(89) > 0 and V2ThroughBall.stray(60) > V2ThroughBall.stray(75), "strays below 90 only, and more the worse he passes")
	var share := {}
	var softest := 0.0
	var slowest := 0.0
	var in_front := 0
	var time := {}
	for passing in [95, 90, 84, 77, 65]:
		var got := 0
		var took := 0
		var kicks := 0.0
		var fronts := 0.0
		var least_front := INF
		var meant := 0
		var good := 0
		var msec := 0.0
		var ahead := 0.0
		var arrives := 0.0
		for s in 60:
			var side := 1 if s % 2 else -1
			var r := once(s + 1, passing, true, Vector2.UP, 10 + s % 30, Vector2(456 + side * (20 + s * 2), 590 - s % 7 * 15))
			msec = maxf(msec, r.msec)
			if r.got >= 0:
				got += 1
				took += r.got
				kicks += r.kick / 50.0
				fronts += r.front
				good += int(r.front >= 25.0)
				meant += int(r.got <= r.due + 12)
				least_front = minf(least_front, r.front)
				ahead += r.ahead
				arrives += r.arrives
		share[passing] = meant
		if passing == 95:
			softest = kicks / maxi(got, 1)
			slowest = arrives / maxi(got, 1)
			in_front = good
			print("      it gets %.0f px in front of him on average, %.0f at least; worked out in %.1f ms at most" % [fronts / maxi(got, 1), least_front, msec])
		time[passing] = float(took) / maxi(got, 1)
		print("      passing %d: %d of 60 reach him, %d of them as meant, %.0f updates on average, struck at %.1f px an update, %.1f as he gets it, %.0f px ahead of him, strays up to %d degrees" % [passing, got, meant, time[passing], kicks / maxi(got, 1), arrives / maxi(got, 1), ahead / maxi(got, 1), V2ThroughBall.stray(passing)])
	check(in_front >= 54, "not to his feet: 25 px or more in front of him, and he runs on to it (%d of 60)" % in_front)
	var over := 0
	var chips := 0
	for s in 20:
		var side := 1 if s % 2 else -1
		var r := once(s + 1, 95, true, Vector2.UP, 14, Vector2(456 + side * (10 + s), 500), Vector2(456, 760), Vector2(456 + side * (4 + s / 2), 615 + s * 2))
		chips += int(r.chip)
		over += int(r.got >= 0)
	print("      a man in the way: %d of 20 chipped, %d reach him" % [chips, over])
	check(chips >= 10 and over >= 10, "with a man in the way it can be chipped over him")
	check(softest <= 8.0 and slowest <= 2.8, "weighted: struck at %.1f px an update, and slower than he runs as he gets it (%.1f)" % [softest, slowest])
	check(share[95] >= 55 and share[90] >= 55, "very good passers find him")
	check(share[84] < share[90] and share[77] < share[84] and share[65] < share[77], "the others less often")
	print("THROUGH BALL: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
