extends SceneTree
## Option match/through_ball "all" (28 Dec; V2ThroughTeam): player 2's through ball, the computer's own, and the inputs LAN sends.
##   godot --headless --path game --script res://tests/through_all_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func sim(seed: int, all: bool) -> GoalSimulation:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_seed = seed
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_release_fire = true
	m.v2_tap_buffer_on = true
	m.v2_tuning = true
	m.v2_skill_effects = true
	m.v2_through_all = all
	return m


## Player 2's man at the middle, going down the pitch, a team-mate ahead of him.
func two(seed: int, passing: int, on := true, dir := 4, hold := 20) -> Dictionary:
	var m := sim(seed, on)
	var f := MatchFlow.new(2)
	f.start(m, 0)
	f.state = MatchFlow.State.PLAY
	m.shooting.random_words = Vector3i(seed * 7919 & 0xffff, seed * 104729 & 0xffff, (seed * 31337 & 0xffff) | 1)
	for i in 10:   # the rest out of the way
		m.players[i].fixed_position = Vector2i(40 + 20 * i, 60) * 65536
		m.opponents.actors[i].movement.fixed_position = Vector2i(860, 100 + 30 * i) * 65536
	var o = m.opponents
	o.sample = o.sample.duplicate()   # it is shared with later matches
	o.sample.passing_skills = range(11).map(func(_i): return passing)
	o.actors[5].movement.fixed_position = Vector2i(456, 632) * 65536
	o.actors[5].movement.direction = 4
	o.actors[8].movement.fixed_position = Vector2i(456 + (seed % 5 - 2) * 25, 800 + seed % 4 * 15) * 65536
	var from: int = 800 + seed % 4 * 15
	m.ball_motion.height_fixed = 0
	m.ball = Vector2(456, 638)
	m.ball_velocity = Vector2.ZERO
	m.has_ball = false
	o.actors[5].acquire({"self_index": 6, "side": 0})
	o.owner = 6
	o.nearest = 6
	var out := {"played": -1, "ran": 0, "got": -1, "down": true, "end": Vector2i.ZERO}
	for t in 200:
		m.player2 = {"dir": dir, "fire": false, "through": t >= 4 and t < 4 + hold}
		var y: int = o.actors[8]._position().y
		m.tick(Vector2.ZERO, false)
		if o.through.played > 0 and out.played < 0:
			out.played = t
			out.ran = y - from
			out.down = m.ball_velocity.y > 0.0
		if out.played >= 0 and o.owner == 9 and o.actors[8].receive_countdown <= 0:
			out.got = t - out.played
			break
	out.end = m.ball_motion.position_fixed
	return out


## A computer match; [through balls by the away side, by the home side, a fingerprint, goals].
func computers(seed: int, all: bool, updates := 9000) -> Array:
	var m := sim(seed, all)
	m.set_home_computer(true)
	var f := MatchFlow.new(3)
	f.scripted = true
	f.start(m, seed % 2)
	m.shooting.random_words = Vector3i(seed * 7919 & 0xffff, seed * 104729 & 0xffff, (seed * 31337 & 0xffff) | 1)
	var reached := 0
	var was := [0, 0]
	var waiting := []
	for t in updates:
		if f.before_tick(m):
			m.tick(Vector2.ZERO, false)
			f.after_tick(m)
		var teams := [m.opponents, m.home_cpu]
		for k in 2:
			if teams[k].through.by_computer > was[k]:
				was[k] = teams[k].through.by_computer
				waiting = [k, teams[k].through.runner + 1, 150]
		if not waiting.is_empty():
			waiting[2] -= 1
			var team = teams[waiting[0]]
			if team.owner == waiting[1] and team.actors[waiting[1] - 1].receive_countdown <= 0:
				reached += 1
				waiting = []
			elif waiting[2] <= 0:
				waiting = []
	return [was[0], was[1], hash([m.ball_motion.position_fixed, f.score, m.frame]), f.score, reached]


func _init() -> void:
	OriginalAssets.as_filed = false
	OriginalAssets.select_teams("c26_first_division.tms:North London Red", "c26_first_division.tms:Manchester Blue")
	var one := two(2, 95)
	print("      ", one)
	check(one.played > 20 and one.ran > 20 and one.down, "player 2: his man runs down the pitch, then the ball is played ahead of him")
	check(two(2, 95).hash() == one.hash(), "the same presses, the same ball")
	check(two(2, 95, false).played < 0, "\"one\" or off: player 2's button does nothing")
	check(two(2, 95, true, 0).played < 0, "not back towards his own goal")
	var share := {}
	for passing in [95, 65]:
		share[passing] = range(1, 31).filter(func(s): return two(s, passing).got >= 0).size()
		print("      player 2, passing %d: %d of 30 reach him" % [passing, share[passing]])
	check(share[95] >= 25 and share[65] < share[95] - 8, "a very good passer finds him, a poor one much less often")
	var balls := [0, 0]
	var reached := 0
	for s in range(1, 5):
		var r := computers(s, true)
		balls[0] += int(r[0])
		balls[1] += int(r[1])
		reached += int(r[4])
		print("      computer match %d: %s" % [s, r])
	check(balls[0] > 0 and balls[1] > 0, "computer teams play them, both ways up the pitch (%s, %d reached their man)" % [balls, reached])
	check(computers(1, true) == computers(1, true), "and the same match comes out the same")
	check(computers(1, false).slice(0, 2) == [0, 0], "not with the option off")
	# LAN: the button goes with the other inputs, and none of them is changed by it.
	var same := true
	for input in [[-1, false, false, 0, false], [7, true, true, 3, true], [3, false, true, 2, true], [0, true, false, 1, false]]:
		Lan._restart_inputs()
		Lan.put_input(Lan.DELAY, input)
		Lan._receive(["i", Lan.DELAY, PackedInt32Array([Lan._sent[Lan.DELAY]]), 0, 0, 99])
		same = same and Lan.inputs.get(Lan.DELAY, []) == input
	check(same, "LAN sends and reads the button")
	print("THROUGH ALL: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
