extends SceneTree
## 22 Dec: a person's free kick after one of his players goes off injured is as any other: a pause with the taker at the ball,
## the other side 10 yards back until the ball is played. godot --headless --path game --script res://tests/injury_kick_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func foul(at: Vector2, hurt: bool, picks: bool, victim: int, start := 20, subs := true, both_down := false) -> Dictionary:
	OriginalAssets.select_teams("c26_first_division.tms:West London Blue", "c26_first_division.tms:North London Red")
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_seed = 4
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_ai_slide.enabled = true
	m.v2_dribble = true
	m.v2_nearest_control = true
	m.v2_close_down = true
	var f := MatchFlow.new(2)
	f.free_kick_distance = true
	f.free_kick_target = true
	f.free_kick_aftertouch = true
	f.no_double_touch = true
	f.substitutions = subs
	f.injury_subs = true
	f.human_picks_injury_sub = picks
	for side in 2:
		var t := OriginalAssets.side_team(side)
		f.player_names[side] = t.lineup().map(func(p): return p.name.to_upper())
		f.squads[side] = t.players.duplicate()
		f.on_pitch[side] = t.lineup().duplicate()
	f.start(m, 0)
	var out := {"states": [], "wait": 0, "nearest": 9999.0, "after": 9999.0, "has": false, "held": true, "kind": "", "message": []}
	var n := 0
	var fouled := false
	var over := -1
	while n < 6000:
		f.input_direction = -1
		f.input_fire = f.state == MatchFlow.State.KICK_OFF and n % 40 < 4
		if not fouled and f.state == MatchFlow.State.PLAY and m.frame > start:
			fouled = true
			f.test_injury = hurt
			m.ball = at
			var vm: OriginalLocomotion = m.players[victim - 1]   # he lies by the ball, as after a real tackle
			vm.fixed_position = Vector2i((at + Vector2(6, 8)) * 65536.0)
			m.player_actors[victim - 1].interruption.begin("fall")
			if both_down:   # another of his side down beside him
				m.players[victim % 10].fixed_position = Vector2i((at + Vector2(-12, 4)) * 65536.0)
				m.player_actors[victim % 10].interruption.begin("fall")
			m.v2_slide.foul = {"fouler_side": 1, "fouler": 3, "victim": victim, "position": Vector2i(at), "direction": 0}
			m.v2_events.append("foul")
			f.after_tick(m)
		if not f.injury_sub_choice.is_empty() and n % 60 == 0:
			f.choose_injury_sub(f.bench(0)[0])
		if f.before_tick(m):
			m.tick(Vector2.ZERO, false)
		f.after_tick(m)
		if fouled:
			var s: String = MatchFlow.State.keys()[f.state]
			if out.states.is_empty() or out.states[-1] != s: out.states.append(s)
			if f.message != "" and (out.message.is_empty() or out.message[-1] != f.message): out.message.append(f.message)
			var near := 9999.0
			for i in m.opponents.actors.size():
				near = minf(near, m.opponents.actors[i].movement.position_pixels().distance_to(m.ball))
			if f.state == MatchFlow.State.FREE_KICK:
				out.wait += 1
				out.kind = f._set_piece.get("kind", "")
				out.nearest = minf(out.nearest, near)
				if out.wait > 150: break   # one at goal: he aims
			elif out.wait > 0 or (out.states.size() > 1 and s == "PLAY"):
				if over < 0:
					over = n
					out.has = m.has_ball
				out.after = minf(out.after, near)
				if f._fk_hold.is_empty(): out.held = false   # he keeps the ball at his feet until he plays it
				if n - over > 100: break
		n += 1
	return out


func _init() -> void:
	var seen := {}
	for at in [Vector2(300, 800), Vector2(40, 690), Vector2(880, 700), Vector2(700, 600), Vector2(456, 1100), Vector2(500, 300), Vector2(120, 250)]:
		for mode in [[false, false, true, false], [true, false, true, false], [true, true, true, false], [true, false, false, false], [false, false, true, true], [true, true, true, true]]:
			for victim in [2, 6, 10]:
				for start in [20, 140]:
					var r := foul(at, mode[0], mode[1], victim, start, mode[2], mode[3])
					var ok: bool = r.nearest >= 95.0 and (r.wait >= 55 if r.kind == "free_kick_wait" else r.wait > 100) and (r.kind != "free_kick_wait" or (r.after >= 95.0 and r.has and r.held))
					check(ok, "at %s hurt %s picks %s subs %s two down %s victim %d from %d: %s" % [at, mode[0], mode[1], mode[2], mode[3], victim, start, r if not ok else ""])
	print("INJURY KICK: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
