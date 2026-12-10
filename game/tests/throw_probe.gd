extends SceneTree
## Throw-in probe (andre, 8 Dec: "he threw it and it just spun on the spot and no player could
## get the ball"). Plays computer v computer matches and, for every throw-in, reports how long
## the throw took, where the ball went and how long until somebody had it. Flags throws that
## time out (SET_PIECE_LIMIT) and loose balls nobody gets for 10 s.
## "human": the home side's throws are aimed at random as a human would; "extreme": at the aim's
## limits (along the line, lowest power), which can leave the ball just outside the pitch.
##   godot --headless --path game --script res://tests/throw_probe.gd -- [matches] [human|extreme]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var matches := int(args[0]) if args.size() > 0 else 3
	var human := args.size() > 1 and args[1] in ["human", "extreme"]
	var extreme := args.size() > 1 and args[1] == "extreme"
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	if Teams.find("english.tms:Arsenal") == null:
		print("THROW: no disks imported, skipped")
		quit()
		return
	var flagged := 0
	var throws := 0
	for seed in matches:
		OriginalAssets.select_teams("english.tms:Arsenal" if seed % 2 == 0 else "english.tms:Liverpool", "english.tms:Liverpool" if seed % 2 == 0 else "english.tms:Arsenal")
		var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		m.v2_seed = seed
		m.v2_goal_frame = true
		m.v2_home_keeper = true
		m.v2_ai_slide.enabled = true
		m.v2_dribble = true
		var f := MatchFlow.new(OriginalAssets.match_length())
		f.scripted = true
		f.throw_retake = bool(Settings.get_value("match", "throw_retake"))
		for side in 2:
			var t := OriginalAssets.side_team(side)
			f.player_names[side] = t.lineup().map(func(p): return p.name.to_upper())
			f.squads[side] = t.players.duplicate()
			f.on_pitch[side] = t.lineup().duplicate()
		f.start(m, seed & 1)
		m.set_home_computer(true)
		var n := 0
		var in_throw := -1
		var released := -1
		var info := {}
		while f.state != MatchFlow.State.FULL_TIME and n < 400000:
			f.input_direction = -1
			f.input_fire = false
			# A human throw (home side): a random stick for a random time, some with fire held
			# (loft), then a short press.
			if human and f.state == MatchFlow.State.THROW_IN and int(f._set_piece.team) == 0 and f._set_piece.actor.mode == "modal":
				if extreme and f._set_piece.aim != null and not info.has("aim"):
					# The aim's extremes: along the line either way, lowest power, aimed down or up.
					var st: Dictionary = f._set_piece.aim.state
					var pick: int = throws % 8
					st.yaw = int(st.yaw_min) if pick % 2 == 0 else int(st.yaw_max)
					st.power = int(st.power_min) if pick % 4 < 2 else int(st.power_min) + 30
					st.elevation = int(st.elevation_min) if pick < 4 else int(st.elevation_max)
					info.aim = [-1, 0, false]
					info.forced = [st.yaw, st.elevation, st.power]
				if not info.has("aim") and not extreme:
					info.aim = [rng.randi_range(-1, 7), rng.randi_range(0, 120), rng.randi() % 3 == 0]
				var k: int = info.get("k", 0)
				info.k = k + 1
				if not info.has("aim"):
					pass  # extreme: the aim opens on the next update
				elif k < int(info.aim[1]):
					f.input_direction = int(info.aim[0])
					f.input_fire = bool(info.aim[2])
				elif k == int(info.aim[1]) + 2:
					f.input_fire = true
			if f.before_tick(m):
				m.tick(Vector2.ZERO, false)
			f.after_tick(m)
			n += 1
			if f.state == MatchFlow.State.THROW_IN and in_throw < 0:
				in_throw = n
				info = {"team": f._set_piece.get("team", -1), "exit": f._set_piece.get("exit")}
				if human and int(info.team) == 0:
					f._set_piece.actor.controlled = true  # the human aims (scripted runs give it to the computer)
			elif in_throw >= 0 and f.state != MatchFlow.State.THROW_IN:
				throws += 1
				info.took = n - in_throw
				info.mode = "released" if f.state == MatchFlow.State.PLAY else "state %d" % f.state
				in_throw = -1
				if info.took > MatchFlow.SET_PIECE_LIMIT:
					flagged += 1
					print("TIMEOUT match %d update %d %s" % [seed, n, info])
				released = n if f.state == MatchFlow.State.PLAY else -1
			if released >= 0:
				var owned: bool = m.home_cpu.owner > 0 or m.opponents.owner > 0 or f.state != MatchFlow.State.PLAY
				if owned:
					if info.has("forced"):
						print("throw %s: had after %d, ball (%d,%d) boundary %d" % [info.forced, n - released, m.ball_motion.position_fixed.x >> 16, m.ball_motion.position_fixed.y >> 16, m.v2_boundary.status])
					released = -1
				elif n - released == 500:
					flagged += 1
					var b := m.ball_motion
					print("LOOSE match %d update %d %s ball (%d,%d) h %d v (%d,%d) boundary %s" % [seed, n, info,
						b.position_fixed.x >> 16, b.position_fixed.y >> 16, b.height_fixed >> 16, b.velocity_fixed.x, b.velocity_fixed.y, m.v2_boundary.status])
					released = -1
		print("match %d: %d updates, score %s" % [seed, n, f.score])
	print("THROW: %d throw-ins, %d flagged" % [throws, flagged])
	quit()
