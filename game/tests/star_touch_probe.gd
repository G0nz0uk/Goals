extends SceneTree
## How close the best players keep the ball (scripts/match/v2_star_touch.gd; owner, 22 Dec: "keep the ball very close to them so you
## can dribble much better"): a man runs with it straight and through turns, nobody near him; how far is it from him?
## Both people playing. godot --headless --path game --script res://tests/star_touch_probe.gd
## Prints "STAR TOUCH: n checks, m failures".
const STICK := [Vector2(0, -1), Vector2(1, -1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0), Vector2(-1, -1)]
const PATHS := {"straight": [0], "45": [0, 1, 0, 7], "90": [0, 2, 0, 6], "135": [0, 3, 0, 5]}
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


## [mean, furthest] px between him and the ball, and how far he ran.
func run(second: bool, grade: int, path: String, pace: int) -> Array:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_seed = 4
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_dribble = true
	m.v2_tuning = true
	m.v2_release_fire = true
	m.v2_tap_buffer_on = true
	var f := MatchFlow.new(2)
	f.start(m, 0)
	f.state = MatchFlow.State.PLAY
	var ahead := 4 if second else 0
	var him: OriginalLocomotion = m.opponents.actors[8].movement if second else m.players[8]
	him.fixed_position = Vector2i(Vector2(456, 400 if second else 1000) * 65536.0)
	him.direction = ahead
	him.maximum_speed = pace
	if second:
		m.opponents.actors[8].star = grade
		m.opponents.owner = 9
		m.opponents.nearest = 9
		m.has_ball = false
	else:
		m.v2_stars = [grade, grade, grade, grade, grade, grade, grade, grade, grade, grade]
		m.controlled_index = 8
		m.movement = him
		m.has_ball = true
	m.passing_target = -1
	m.ball_motion.height_fixed = 0
	m.ball = him.position_pixels() + STICK[ahead] * 8
	m.ball_velocity = Vector2.ZERO
	var sum := 0.0
	var top := 0.0
	for t in 200:
		var others := m.players if second else m.opponents.actors.map(func(a): return a.movement)
		for i in others.size():   # well out of the way
			others[i].fixed_position = Vector2i(Vector2(40 + 20 * i, 60 if him.position_pixels().y > 700 else 1340) * 65536.0)
		var steps: Array = PATHS[path]
		var k: int = (steps[(t / 30) % steps.size()] + ahead) & 7
		if second:
			m.player2 = {"dir": k, "fire": false}
			m.tick(Vector2.ZERO, false)
		else:
			m.controlled_index = 8
			m.tick(STICK[k], false)
		if t >= 20:
			var d: float = m.ball.distance_to(him.position_pixels())
			sum += d
			top = maxf(top, d)
	return [sum / 180.0, top, absf(him.position_pixels().y - (400 if second else 1000))]


func _init() -> void:
	for second in [false, true]:
		var who := "player %d" % (2 if second else 1)
		var last := INF
		for grade in 4:
			var mean := 0.0
			var top := 0.0
			var said := ""
			for path in PATHS:
				for pace in [150, 185, 215]:
					var r := run(second, grade, path, pace)
					mean += r[0] / 12.0
					top = maxf(top, r[1])
					said += " %s/%d %.0f-%.0f" % [path, pace, r[0], r[1]]
			print("%s grade %d: mean %.1f, furthest %.0f px:%s" % [who, grade, mean, top, said])
			if grade > 0:
				check(top <= 16.0, "%s grade %d: never loses it in any turn (%.0f px at most)" % [who, grade, top])
				check(mean < last, "%s grade %d: closer than the grade below (%.1f px)" % [who, grade, mean])
			last = mean
		var plain := run(second, 0, "straight", 185)
		var star := run(second, 3, "straight", 185)
		check(absf(plain[2] - star[2]) < 12.0, "%s: a star runs no faster or slower for it (%.0f and %.0f px)" % [who, plain[2], star[2]])
	print("STAR TOUCH: %d checks, %d failures" % [checks, failures])
	quit()
