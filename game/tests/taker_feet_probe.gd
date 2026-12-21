extends SceneTree
## no_double_touch (21 Dec, the owner: "sometimes throw ins drop at the feet and you can't get the ball", "just happened
## on a goal kick too"): a barred taker, outfield or keeper, either side, with the ball dead at his feet is freed
## (MatchFlow._at_takers_feet), or sooner when someone else plays it.
##   godot --headless --path game --script res://tests/taker_feet_probe.gd
func _init() -> void:
	if Teams.find("english.tms:Arsenal") == null:
		print("FEET: no disks imported, skipped")
		quit()
		return
	OriginalAssets.select_teams("english.tms:Arsenal", "english.tms:Liverpool")
	var fails := 0
	for side in 2:
		for keeper in [false, true]:
			var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
			m.v2_seed = 3; m.v2_home_keeper = true
			var f := MatchFlow.new(2)
			f.no_double_touch = true
			for s in 2:
				var t := OriginalAssets.side_team(s)
				f.player_names[s] = t.lineup().map(func(p): return p.name.to_upper())
				f.squads[s] = t.players.duplicate(); f.on_pitch[s] = t.lineup().duplicate()
			f.start(m, 0)
			var n := 0
			while f.state != MatchFlow.State.PLAY or n < 300 or m.v2_keeper.holds_ball() or m.opposing_keeper.holds_ball():
				if f.before_tick(m): m.tick(Vector2.ZERO, false)
				f.after_tick(m); n += 1
			# the taker, barred, with the ball dead at his feet and everyone else far off
			var slot := 0 if keeper else 4
			var mv
			if keeper: mv = (m.v2_keeper if side == 0 else m.opposing_keeper).movement
			elif side == 0: mv = m.players[slot - 1]
			else: mv = m.opponents.actors[slot - 1].movement
			var at := Vector2(mv.fixed_position.x >> 16, mv.fixed_position.y >> 16)
			f._bar_taker(m, side, slot)
			var freed := -1
			for i in 80:
				at = Vector2(mv.fixed_position.x >> 16, mv.fixed_position.y >> 16)
				m.ball_motion.position_fixed = Vector2i((at + Vector2(10, 0)) * 65536.0)
				m.ball_motion.velocity_fixed = Vector2i.ZERO
				m.ball_motion.height_fixed = 0
				m.last_touch_side = 1 if side == 0 else 0
				if f.before_tick(m): m.tick(Vector2.ZERO, false)
				f.after_tick(m)
				if f._taken.is_empty() and freed < 0:
					freed = i
			var ok := freed >= 0 and freed <= 50
			if not ok: fails += 1
			print("side %d keeper %s: freed after %d %s" % [side, keeper, freed, "ok" if ok else "FAIL"])
	print("FEET: 4 checks, %d failures" % fails)
	quit()
