extends SceneTree
## 22 Dec, match/pass_to_keeper: a pass back towards the keeper reaches him and he kicks it up the pitch at once; off, as before.
## Player 1 (holds fire, lets go with the stick towards him) and player 2 (fire with the ball).
##   godot --headless --path game --script res://tests/keeper_pass_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func once(on: bool, two: bool, at: Vector2, mate := Vector2.ZERO) -> Dictionary:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_seed = int(at.x + at.y)
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_dribble = true
	m.v2_release_fire = true
	m.v2_tap_buffer_on = true
	m.v2_tuning = true
	m.v2_pass_to_keeper = on
	var f := MatchFlow.new(2)
	f.start(m, 0)
	f.state = MatchFlow.State.PLAY
	# Positions as player 1 sees them (his goal at y 1391); player 2's are turned round.
	var turn := func(p: Vector2) -> Vector2: return Vector2(912 - p.x, 1391 - p.y) if two else p
	var ours: Array = m.opponents.actors.map(func(a): return a.movement) if two else m.players
	var theirs: Array = m.players if two else m.opponents.actors.map(func(a): return a.movement)
	for i in 10:
		ours[i].fixed_position = Vector2i(turn.call(Vector2(60 + 80 * i, 500)) * 65536.0)
		theirs[i].fixed_position = Vector2i(turn.call(Vector2(60 + 80 * i, 300)) * 65536.0)
	var me: OriginalLocomotion = ours[5]
	me.fixed_position = Vector2i(turn.call(at) * 65536.0)
	if mate != Vector2.ZERO:
		ours[3].fixed_position = Vector2i(turn.call(mate) * 65536.0)
	var keeper = m.opposing_keeper if two else m.v2_keeper
	var home := Vector2(456, 1380)
	keeper.movement.fixed_position = Vector2i(turn.call(home) * 65536.0)
	var way: int = OriginalBallControl.direction_sector(Vector2i(turn.call(home) - turn.call(at)))
	me.direction = way
	m.ball_motion.height_fixed = 0
	m.ball = turn.call(at) + Vector2(OriginalLocomotion.VECTORS[way]).normalized() * 6.0
	m.ball_velocity = Vector2.ZERO
	m.passing_target = -1
	var stick := Vector2(OriginalLocomotion.VECTORS[way]).normalized()
	if two:
		m.opponents.owner = 6
		m.opponents.actors[5].owner = 6
		m.last_touch_side = 0
	else:
		m.controlled_index = 5
		m.movement = me
		m.has_ball = true
	var out := {"kicked": -1, "goal": false, "caught": false, "far": 1391.0, "passed": -1, "from": 0.0}
	for t in 260:
		var fire := t >= 2 and t < 16
		if two:
			m.player2 = {"dir": way, "fire": t >= 2 and t < 5}
			m.tick(Vector2.ZERO, false)
		else:
			m.tick(stick if t < 18 else Vector2.ZERO, fire)
		if keeper.back_pass > 0 and out.passed < 0: out.passed = t
		if keeper.events.has("back_pass"):
			out.kicked = t
			out.from = turn.call(m.ball).y
		if keeper.events.has("caught"): out.caught = true
		if "goal" in m.v2_events:
			out.goal = true
			break
		if out.kicked >= 0: out.far = minf(out.far, turn.call(m.ball).y)
		if out.kicked >= 0 and t > out.kicked + 200: break
	return out


func _init() -> void:
	OriginalAssets.as_filed = false
	OriginalAssets.select_teams("c26_first_division.tms:North London Red", "c26_first_division.tms:West London Blue")
	for two in [false, true]:
		var who := "player 2" if two else "player 1"
		var n := 0
		var got := 0
		var bad := 0
		var up := []
		var took := []
		for at in [Vector2(456, 1250), Vector2(456, 1100), Vector2(456, 960), Vector2(300, 1220), Vector2(620, 1210), Vector2(250, 1170), Vector2(700, 1130), Vector2(330, 1370), Vector2(600, 1375)]:
			var r := once(true, two, at)
			n += 1
			got += int(r.kicked >= 0)
			bad += int(r.goal or r.caught)
			if r.kicked >= 0:
				up.append(roundi(r.from - r.far))
				took.append(r.kicked - r.passed)
			else:
				print("      %s missed from %s: %s" % [who, at, r])
		print("      %s: %d of %d reached him, kicked %s px up the pitch, %s updates after the pass" % [who, got, n, up, took])
		check(got == n and bad == 0, "%s: he kicks every pass back away, none in his own net or his hands" % who)
		check(up.all(func(d): return d > 350), "%s: a long way up the pitch" % who)
		check(once(false, two, Vector2(456, 1100)).passed < 0, "%s: off, no pass to him" % who)
		check(once(true, two, Vector2(456, 1000), Vector2(456, 1200)).passed < 0, "%s: a team-mate nearer that way gets it" % who)
	print("KEEPER PASS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
