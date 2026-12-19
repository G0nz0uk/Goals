extends SceneTree
## Practice penalties taken by a human (owner, 14 Dec: "penalties are now broken on steam deck,
## keeper was just laying down in a diving pose and the ball would not go in the goal"): the home
## side takes penalties at the computer keeper (penalty_guess on) with every aim and press length;
## the away side takes them at the human's keeper with every dive. Counts how each one ends and
## prints any odd one: the ball still in play near the goal long after the kick, or a keeper
## still down long after.
##   godot --headless --path game --script res://tests/penalty_probe.gd

func _init() -> void:
	OriginalAssets.as_filed = true
	OriginalAssets.select_teams("english.tms:Arsenal", "english.tms:Leeds United")
	for team in [0, 1]:
		var tally := {}
		var i := 0
		for aim in [-1, 0, 1, 2, 3, 5, 6, 7]:
			for press in [2, 5, 9, 14, 20]:
				for after in [0, 1]:
					var r := kick(i, team, aim, press, after)
					tally[r] = int(tally.get(r, 0)) + 1
					i += 1
		print("PENALTIES by side %d: " % team, tally)
	quit()


func kick(i: int, team: int, aim: int, press: int, after: int) -> String:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_bar_rebound = true
	var f := MatchFlow.new(0)
	f.penalty_guess = true
	f.penalty_pause = true
	f.practice = "penalty" if team == 0 else "penalty_save"
	f.start(m, 1)
	f.before_tick(m)
	f.state = MatchFlow.State.PLAY
	m.frame += i * 7   # the guess hashes the frame
	m.ball = MatchFlow.PENALTY_SPOTS[team]
	f._restart = {"kind": "penalty", "team": team, "spot": MatchFlow.PENALTY_SPOTS[team], "practice": true}
	f._start_penalty(m)
	var ticks := 0
	var held := 0
	var since := 0   # updates since the kick
	var end := "stuck"
	var odd := ""
	var kp: OriginalKeeperActor = m.opposing_keeper if team == 0 else m.v2_keeper
	var down := 0
	var cross := ""
	while ticks < 1200:
		var fire := false
		var dir := -1
		if team == 1:
			if f.penalty_keeper_waiting():
				held += 1
				dir = aim if held > (press % 6) else -1
		elif f.state == MatchFlow.State.PENALTY and f._set_piece.get("timer", 1) == 0:
			fire = held < press
			held += 1
			dir = aim
		elif f.state == MatchFlow.State.PLAY and held > 0 and since < 30 and after == 1:
			dir = aim   # aftertouch
		f.input_direction = dir
		f.input_fire = fire
		if f.before_tick(m):
			m.tick(Vector2.ZERO, false)
		f.after_tick(m)
		ticks += 1
		if f.state == MatchFlow.State.PLAY and m.ball_motion.velocity_fixed != Vector2i.ZERO or since > 0:
			since += 1
		if cross == "" and team == 0 and m.ball.y <= 2:
			cross = "x%d h%d" % [m.ball.x, m.ball_motion.height_fixed >> 16]
		down = down + 1 if kp.mode in ["save", "recovery"] and not kp.holds_ball() else 0
		if down > 120 and odd == "":
			odd = "keeper down %d updates without the ball, ball (%d,%d) h%d" % [down, m.ball.x, m.ball.y, m.ball_motion.height_fixed >> 16]
		if f.state == MatchFlow.State.GOAL:
			end = "goal"
			break
		if f.state == MatchFlow.State.OUT:
			end = "out"
			break
		if since > 0 and kp.holds_ball():
			end = "caught"
			break
		if since > 250:
			var near: bool = absf(m.ball.x - 456) < 80 and (m.ball.y < 60 if team == 0 else m.ball.y > 1332)
			end = "loose near goal" if near else "loose"
			if near:
				odd = "ball (%d,%d) h%d v%s keeper %s/%s at %s" % [m.ball.x, m.ball.y, m.ball_motion.height_fixed >> 16, m.ball_motion.velocity_fixed / 65536, kp.mode, kp.save_kind, kp.movement.position_pixels()]
			break
	if team == 0 and "--all" in OS.get_cmdline_user_args():
		print("aim %d press %d after %d: %s at line %s guess %s" % [aim, press, after, end, cross, f.last_penalty_guess])
	if odd != "" or end == "stuck":
		print("side %d aim %d press %d after %d: %s %s guess %s" % [team, aim, press, after, end, odd, f.last_penalty_guess])
	return end
