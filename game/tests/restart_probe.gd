extends SceneTree
## Hundreds of corners and goal kicks (22 Dec, the owner: the other side's corner went "immediately ... in the goal keepers arms, you
## don't even see it kicked", and a goal kick left the ball "spinning on the spot" to the end of the half). Shots just past the
## posts and over the bar, off either side, at every kind of height and speed, with the keeper going for them; then whatever the
## game gives is followed until the ball is well away. Both ends, a person playing and the computer alone.
##   godot --headless --path game --script res://tests/restart_probe.gd [-- count first]
## Prints "RESTARTS: n checks, m failures".
var checks := 0
var failures := 0
var tally := {}


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func note(what: String) -> void:
	tally[what] = int(tally.get(what, 0)) + 1


func one(seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919 + 13
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_seed = seed
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_ai_slide.enabled = true
	m.v2_dribble = true
	m.v2_tuning = true
	m.v2_release_fire = true
	m.v2_shot_delay = true
	OriginalKeeperActor.tip_chance = 33
	OriginalKeeperActor.rush = true
	OriginalKeeperActor.gathers = true
	OriginalKeeperActor.wide = true
	var person := seed % 2 == 0
	var f := MatchFlow.new(2)
	f.scripted = not person
	f.no_double_touch = true
	f.corner_runup = true
	f.corner_walk = true
	for s in 2:
		var t := OriginalAssets.side_team(s)
		if t:
			f.player_names[s] = t.lineup().map(func(p): return p.name.to_upper())
			f.squads[s] = t.players.duplicate()
			f.on_pitch[s] = t.lineup().duplicate()
	f.start(m, seed & 1)
	if not person:
		m.set_home_computer(true)
	var n := 0
	while (f.state != MatchFlow.State.PLAY or n < 60) and n < 1500:
		step(m, f, n)
		n += 1
	# The shot: at the top goal (the other side's) or the bottom one, going out beside or over it.
	var top := rng.randi() % 2 == 0
	var from := Vector2(456 + rng.randi_range(-160, 160), rng.randi_range(60, 220))
	var out_x := 456 + (rng.randi_range(54, 150) if rng.randi() % 2 == 0 else -rng.randi_range(54, 150))
	var over := rng.randi() % 4 == 0
	if over:
		out_x = 456 + rng.randi_range(-44, 44)
	var speed := rng.randf_range(1.5, 7.0)
	if seed % 3 > 0:   # close to a post and close in: the ones he gets to, some as they cross the line
		out_x = 456 + (rng.randi_range(40, 80) if rng.randi() % 2 == 0 else -rng.randi_range(40, 80))
		from = Vector2(out_x + rng.randi_range(-90, 90), rng.randi_range(14, 110))
		speed = rng.randf_range(0.6, 4.5)
		over = false
	var v := (Vector2(out_x, -6) - from).normalized() * speed
	if not top:
		from.y = 1391 - from.y
		v.y = -v.y
	m.ball = from
	m.ball_motion.gravity = 0x0d84
	m.ball_motion.velocity_fixed = Vector2i(v * 65536.0)
	m.ball_motion.height_fixed = (rng.randi_range(40, 60) if over else rng.randi_range(0, 30)) << 16
	m.ball_motion.vertical_velocity_fixed = rng.randi_range(0, 160000)
	m.has_ball = false
	m.trapped = false
	m.passing_target = -1
	m.opponents.owner = -1
	for a in m.opponents.actors:
		a.owner = -1
	if m.home_cpu != null:
		m.home_cpu.owner = -1
		for a in m.home_cpu.actors:
			a.owner = -1
	m.last_touch_side = rng.randi() % 2
	m.last_kick_frame = m.frame
	for i in 10:   # nobody else in the way
		if m.players[i].position_pixels().distance_to(from) < 60:
			m.players[i].fixed_position = Vector2i(Vector2(100 + 60 * i, 696) * 65536.0)
		if m.opponents.actors[i].movement.position_pixels().distance_to(from) < 60:
			m.opponents.actors[i].movement.fixed_position = Vector2i(Vector2(100 + 60 * i, 640) * 65536.0)
	var kind := ""
	var gathered := false
	n = 0
	while n < 900:
		step(m, f, n)
		n += 1
		if f.state == MatchFlow.State.OUT and seed % 4 == 1 and not gathered:   # he gathers it as it's given out (it happened on its own about once in 100 corners)
			gathered = true
			var k: OriginalKeeperActor = m.opposing_keeper if m.ball.y < 696 else m.v2_keeper
			k._holding_start(m.ball_motion)
		if f.state == MatchFlow.State.CORNER:
			kind = "corner"
			break
		if f.state == MatchFlow.State.GOAL_KICK:
			kind = "goal kick"
			break
		if f.state in [MatchFlow.State.GOAL, MatchFlow.State.THROW_IN]:
			return
	if kind == "":
		return
	var side: int = f._corner.team if kind == "corner" else f._set_piece.team
	if gathered:
		note(kind + " after the keeper gathered it")
	var who := kind + (", by the person's side" if side == 0 and person else "")
	note(who)
	if f.state == MatchFlow.State.CORNER or f.state == MatchFlow.State.GOAL_KICK:
		note("  keeper as it's given: " + String((m.opposing_keeper if m.ball.y < 696 else m.v2_keeper).mode))
	var held: bool = m.v2_keeper.holds_ball() or m.opposing_keeper.holds_ball()
	if held:
		note(kind + " given with the ball in a keeper's hands")
	if m.ball_motion.gravity == 0:
		note(kind + " given with the ball frozen")
	var waiting := f.state
	n = 0
	while f.state == waiting and n < 2500:
		step(m, f, n)
		n += 1
	if f.state != MatchFlow.State.PLAY:
		note("BAD %s: never taken" % kind)
		return
	var at: Vector2 = m.ball
	var last := at
	var far := 0.0
	var jump := 0.0
	var caught := -1
	for i in 150:
		step(m, f, i)
		if f.state != MatchFlow.State.PLAY:
			far = 999.0   # in, or out again: it moved
			break
		jump = maxf(jump, m.ball.distance_to(last))
		last = m.ball
		far = maxf(far, m.ball.distance_to(at))
		if caught < 0 and (m.v2_keeper.holds_ball() or m.opposing_keeper.holds_ball()):
			caught = i
	if caught >= 0:
		note(kind + " caught")
	if caught >= 0 and caught < 12 or jump > 40.0:
		note("BAD %s: straight into a keeper's hands" % kind)
		if int(tally["BAD %s: straight into a keeper's hands" % kind]) <= 3:
			print("  seed %d %s: caught after %d updates, the ball jumped %.0f px" % [seed, who, caught, jump])
	if far < 60.0:
		note("BAD %s: the ball stays where it was kicked" % kind)
		if int(tally["BAD %s: the ball stays where it was kicked" % kind]) <= 3:
			print("  seed %d %s: %.0f px in 150 updates, gravity %d, speed %s" % [seed, who, far, m.ball_motion.gravity, Vector2(m.ball_motion.velocity_fixed) / 65536.0])


func step(m: GoalSimulation, f: MatchFlow, n: int) -> void:
	f.input_direction = -1
	f.input_fire = f.human_aiming() and n % 40 < 3   # the person takes his corner with a tap
	if f.before_tick(m):
		m.tick(Vector2.ZERO, false)
	f.after_tick(m)


func _init() -> void:
	OriginalAssets.select_teams("c26_first_division.tms:North London Red", "c26_first_division.tms:West London Blue")
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() > 0 else 240
	var first := int(args[1]) if args.size() > 1 else 0
	for i in count:
		one(first + i)
	var keys := tally.keys()
	keys.sort()
	for k in keys:
		print("  %4d  %s" % [tally[k], k])
	var corners := int(tally.get("corner", 0)) + int(tally.get("corner, by the person's side", 0))
	var kicks := int(tally.get("goal kick", 0)) + int(tally.get("goal kick, by the person's side", 0))
	check(corners >= count / 10 and kicks >= count / 10, "enough of each: %d corners, %d goal kicks" % [corners, kicks])
	for bad in ["corner: straight into a keeper's hands", "corner: the ball stays where it was kicked", "corner: never taken", "goal kick: straight into a keeper's hands", "goal kick: the ball stays where it was kicked", "goal kick: never taken"]:
		check(int(tally.get("BAD " + bad, 0)) == 0, "no " + bad + " (%d)" % int(tally.get("BAD " + bad, 0)))
	print("RESTARTS: %d checks, %d failures" % [checks, failures])
	quit()
