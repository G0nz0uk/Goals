extends SceneTree
## The keeper at a penalty faces the taker (28 Dec, the owner: "during a penalty the keeper was facing the wrong way"), however he
## stood before it: at both goals, from the kick being given until it is struck, and in a shoot-out.
##   godot --headless --path game --script res://tests/penalty_keeper_probe.gd
func _init() -> void:
	OriginalAssets.as_filed = false
	OriginalAssets.select_teams("c26_first_division.tms:North London Red", "c26_first_division.tms:West London Blue")
	var failures := 0
	for shootout in [false, true]:
		for team in 2:
			for was in 8:
				var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
				m.v2_home_keeper = true
				var f := MatchFlow.new(2)
				f.start(m, 0)
				for k in [m.opposing_keeper, m.v2_keeper]:   # running somewhere, or down after a save
					k.movement.direction = was
					k.desired_direction = was
					k.pose = 568 + was * 7
					k.mode = "recovery"
				if shootout:
					f._begin_shootout(m)
					f._shootout.team = team
					f._shootout_kick(m)
				else:
					f._restart = {"kind": "penalty", "team": team, "spot": MatchFlow.PENALTY_SPOTS[team]}
					m.ball = MatchFlow.PENALTY_SPOTS[team]
					f._start_penalty(m)
				var top: bool = shootout or team == 0
				var k: OriginalKeeperActor = m.opposing_keeper if top else m.v2_keeper
				var want := 4 if top else 0
				for t in 20:
					if k.pose != 560 + want or k.movement.direction != want or k.desired_direction != want or k.mode != "normal_entry":
						failures += 1
						print("FAIL  shootout %s team %d, was facing %d: pose %d direction %d" % [shootout, team, was, k.pose, k.movement.direction])
						break
					if f.before_tick(m):
						m.tick(Vector2.ZERO, false)
						f.after_tick(m)
	print("PENALTY KEEPER: %d failures" % failures)
	quit(1 if failures else 0)
