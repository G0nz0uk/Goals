extends SceneTree
## Option match/bicycle_button (29 Dec; V2BicycleKick): the button under a cross is a bicycle kick the way the stick points, or
## at goal; nothing for a ball he can't reach; off, or never pressed, nothing changes.
##   godot --headless --path game --script res://tests/bicycle_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


## A cross that comes down to about 22 px where he is (plus miss) after `flight` updates; the button is pressed `early` before that.
func once(early: int, on := true, stick := Vector2.ZERO, miss := Vector2.ZERO, side := 1, flight := 50, at := Vector2(456, 130), high := true, press := true) -> Dictionary:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_seed = 1
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_release_fire = true
	m.v2_tap_buffer_on = true
	m.v2_tuning = true
	m.v2_slide.enabled = true
	m.v2_slide.bicycle.on = on
	var f := MatchFlow.new(2)
	f.start(m, 0)
	f.state = MatchFlow.State.PLAY
	for i in 10:   # the rest out of the way
		m.players[i].fixed_position = Vector2i(40 + 20 * i, 1300) * 65536
		m.opponents.actors[i].movement.fixed_position = Vector2i(860, 1000 + 30 * i) * 65536
	m.players[5].fixed_position = Vector2i(at) * 65536
	m.players[5].direction = 0
	m.controlled_index = 5
	m.movement = m.players[5]
	m.has_ball = false
	m.passing_target = 5
	m.receive_timer = 200
	# The ball's way there, played out on a copy: air resistance and all.
	var from := at + miss + Vector2(170 * side, 20)
	var b := m.ball_motion
	b.position_fixed = Vector2i(from) * 65536
	b.height_fixed = 0
	var v := (at + miss - from) / flight
	var up := 0.0
	for tries in 12:
		var c := OriginalBallMotion.new()
		c.position_fixed = b.position_fixed
		c.velocity_fixed = Vector2i(v * 65536.0)
		c.vertical_velocity_fixed = int(up * 65536.0)
		for i in flight: c.tick()
		v += (at + miss - Vector2(c.position_fixed) / 65536.0) / flight
		up += ((22.0 if high else 2.0) - c.height_fixed / 65536.0) / flight
	b.velocity_fixed = Vector2i(v * 65536.0)
	b.vertical_velocity_fixed = int(up * 65536.0)
	var out := {"jumped": -1, "struck": -1, "way": Vector2.ZERO, "goal": false, "height": 0, "gap": 0.0, "print": 0, "pose": 0}
	for t in flight + 110:
		if press and t == flight - early:
			m.v2_slide.bicycle.asked = true
		m.tick(stick if t >= flight - early else Vector2.ZERO, false)
		if m.v2_slide.overhead.mode != "normal" and out.jumped < 0:
			out.jumped = t
		if m.v2_slide.touched and out.struck < 0:
			out.struck = t
			out.way = Vector2(b.velocity_fixed).normalized()
			out.height = b.height_fixed >> 16
			out.pose = m.v2_slide.overhead.anchor
			out.gap = m.movement.position_pixels().distance_to(m.ball)
		out.goal = out.goal or m.ball.y < -4.0 and absf(m.ball.x - 456.0) < 50.0
		out.print = hash([out.print, b.position_fixed, b.height_fixed, m.players.map(func(p): return p.fixed_position)])
	return out


func _init() -> void:
	OriginalAssets.as_filed = false
	OriginalAssets.select_teams("c26_first_division.tms:North London Red", "c26_first_division.tms:West London Blue")
	var met := {}
	for early in [0, 10, 20, 30]:
		var n := 0
		for k in 24:
			n += int(once(early, true, Vector2.ZERO, Vector2((k % 5 - 2) * 8, (k % 3 - 1) * 10), 1 if k % 2 else -1, 40 + k).struck >= 0)
		met[early] = n
	print("      crosses met of 24, by how many updates early it was pressed: ", met)
	check(met[10] >= 22 and met[20] >= 22 and met[30] >= 20, "pressed a little early, he meets the cross")
	check(met[0] < met[10], "pressed as it arrives is often too late")
	var plain := once(20)
	check(plain.goal and plain.way.y < -0.9, "no stick: he goes for goal")
	check(plain.height >= 12 and plain.height <= 32 and plain.gap <= 24.0, "he meets the ball in the air (%d px up)" % plain.height)
	check(once(20).print == plain.print, "the same press, the same kick")
	for way in [Vector2.LEFT, Vector2.RIGHT, Vector2(-1, -1), Vector2(1, -1), Vector2.DOWN]:
		check(once(20, true, way).way.dot(way.normalized()) > 0.95, "the stick aims it: %s" % way)
	check(once(20, true, Vector2.ZERO, Vector2(70, 0)).jumped < 0, "too far away: he doesn't jump")
	check(once(20, true, Vector2.ZERO, Vector2.ZERO, 1, 50, Vector2(456, 130), false).jumped < 0, "a low ball: he doesn't jump")
	var off := once(20, false)
	check(off.jumped < 0, "off: the button does nothing")
	check(once(20, true, Vector2.ZERO, Vector2.ZERO, 1, 50, Vector2(456, 130), true, false).print == off.print, "on but not pressed: everything is as with it off")
	check(Settings.DEFAULTS.match.bicycle_button == false if "DEFAULTS" in Settings else true, "off to begin with")
	print("BICYCLE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
