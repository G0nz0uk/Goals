extends SceneTree
## What a tap of fire does as the ball reaches player 1 (22 Dec, the owner: "if i hit fire as i'm just about to meet the ball it
## will be a sliding tackle"): from how far he shoots first time, and from how far he slides. "near" the ball is his alone; "enemy"
## an opponent has it. godot --headless --path game --script res://tests/first_time_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func tap(kind: String, dist: float, held := 4) -> String:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_seed = 4
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_ai_slide.enabled = true
	m.v2_slide.enabled = true
	m.v2_dribble = true
	m.v2_tap_buffer_on = true
	m.v2_tuning = true
	m.v2_release_fire = true
	var f := MatchFlow.new(2)
	f.start(m, 0)
	f.state = MatchFlow.State.PLAY
	for i in m.opponents.actors.size():
		m.opponents.actors[i].movement.fixed_position = Vector2i(Vector2(60 + 20 * i, 1300) * 65536.0)
	for i in m.players.size():
		m.players[i].fixed_position = Vector2i(Vector2(800, 1000 + 20 * i) * 65536.0)
	var p: OriginalLocomotion = m.players[8]
	p.fixed_position = Vector2i(Vector2(456, 500) * 65536.0)
	p.direction = 0
	m.controlled_index = 8
	m.movement = p
	m.has_ball = false
	m.passing_target = -1
	m.ball_motion.height_fixed = 0
	m.ball = Vector2(456, 500 - {"chasing": 100, "to him": 130}.get(kind, 200))
	m.ball_velocity = {"to him": Vector2(0, 700), "meeting": Vector2(0, 150), "still": Vector2.ZERO, "chasing": Vector2(0, -90), "enemy": Vector2.ZERO}[kind]
	if kind == "enemy":
		m.opponents.actors[4].movement.fixed_position = Vector2i((m.ball + Vector2(0, -6)) * 65536.0)
		m.opponents.owner = 5
	var dir := Vector2.ZERO if kind == "to him" else Vector2.UP
	var press := -1
	var last := m.last_kick_frame
	for n in 250:
		if press < 0 and m.ball.distance_to(m.movement.position_pixels()) <= dist:
			press = n
		if kind == "enemy":   # he keeps it at his feet, whatever the pitch
			m.opponents.actors[4].movement.fixed_position = Vector2i(Vector2(456, 294) * 65536.0)
			m.ball = Vector2(456, 300)
			m.ball_velocity = Vector2.ZERO
			m.opponents.owner = 5
		m.tick(dir, press >= 0 and n < press + held)
		if m.v2_slide.active():
			return "slide" if press >= 0 else "?"
		if press >= 0 and m.last_kick_frame != last and m.last_touch_side == 1:
			return "SHOT"
		if press >= 0 and n > press + 60:
			return "nothing"
	return "never"


## Player 2 (the away side, towards y 1391), the same turned round.
func tap2(kind: String, dist: float, held := 4) -> String:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_seed = 4
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_ai_slide.enabled = true
	m.v2_slide.enabled = true
	m.v2_tap_buffer_on = true
	m.v2_tuning = true
	m.v2_release_fire = true
	var f := MatchFlow.new(2)
	f.start(m, 0)
	f.state = MatchFlow.State.PLAY
	for i in m.players.size():
		m.players[i].fixed_position = Vector2i(Vector2(60 + 20 * i, 60) * 65536.0)
	for i in m.opponents.actors.size():
		m.opponents.actors[i].movement.fixed_position = Vector2i(Vector2(800, 300 - 20 * i) * 65536.0)
	var a = m.opponents.actors[8]
	a.movement.fixed_position = Vector2i(Vector2(456, 800) * 65536.0)
	a.movement.direction = 4
	m.opponents.owner = -1
	m.opponents.nearest = 9
	m.has_ball = false
	m.passing_target = -1
	m.ball_motion.height_fixed = 0
	m.ball = Vector2(456, 800 + {"chasing": 100, "to him": 130}.get(kind, 200))
	m.ball_velocity = {"to him": Vector2(0, -700), "meeting": Vector2(0, -150), "still": Vector2.ZERO, "chasing": Vector2(0, 90), "enemy": Vector2.ZERO}[kind]
	if kind == "enemy":
		m.players[4].fixed_position = Vector2i((m.ball + Vector2(0, 6)) * 65536.0)
		m.controlled_index = 4
		m.movement = m.players[4]
		m.has_ball = true
	var press := -1
	for n in 250:
		if press < 0 and m.ball.distance_to(a.movement.position_pixels()) <= dist:
			press = n
		m.player2 = {"dir": -1 if kind == "to him" else 4, "fire": press >= 0 and n < press + held}
		m.tick(Vector2.ZERO, false)
		if m.v2_ai_slide.started > 0:
			return "slide" if press >= 0 else "?"
		if press >= 0 and m.opponent_events.any(func(e): return e.kind == "kick"):
			return "SHOT"
		if press >= 0 and n > press + 60:
			return "nothing"
	return "never"


func _init() -> void:
	OriginalAssets.select_teams("c26_first_division.tms:North London Red", "c26_first_division.tms:West London Blue")
	var at := [25, 30, 35, 40, 50, 60, 70, 80, 100, 130]
	for two in [false, true]:
		for kind in ["to him", "meeting", "still", "chasing", "enemy"]:
			var got := at.map(func(d): return tap2(kind, d) if two else tap(kind, d))
			print("TAP player %d %-8s %s" % [1 + int(two), kind, "  ".join(range(at.size()).map(func(i): return "%d:%s" % [at[i], got[i]]))])
			if kind == "enemy":
				check(not "SHOT" in got and "slide" in got, "player %d: a tap at an opponent with the ball slides" % (1 + int(two)))
			else:
				check(range(at.size()).all(func(i): return at[i] > 60 or got[i] == "SHOT"), "player %d, ball %s: a tap from 60 px or nearer shoots first time" % [1 + int(two), kind])
				if kind != "to him":
					check(got[-1] == "slide", "player %d, ball %s: from 130 px he slides" % [1 + int(two), kind])
	print("FIRST TIME: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
