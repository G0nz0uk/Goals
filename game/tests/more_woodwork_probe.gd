extends SceneTree
## Checks the option match/more_woodwork (V2Woodwork; the owner, 26 Dec): off, nothing differs from before; on, a keeper's tips go where
## they are meant to, shots just over or under the bar are brought onto it, and some drop by the line and come back into play.
##   godot --headless --path game --script res://tests/more_woodwork_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)


func ball_at(x: float, y: float, h: float, vx: float, vy: float, vz := 0.0) -> OriginalBallMotion:
	var b := OriginalBallMotion.new()
	b.position_fixed = Vector2i(int(x * 65536), int(y * 65536))
	b.height_fixed = int(h * 65536)
	b.velocity_fixed = Vector2i(int(vx * 65536), int(vy * 65536))
	b.vertical_velocity_fixed = int(vz * 65536)
	return b


func _init() -> void:
	check(Settings.DEFAULTS["match"].more_woodwork == true, "on by default")
	_tips()
	_dips()
	_drops()
	_dead_balls()
	V2Woodwork.on = false
	print("MORE WOODWORK: %d checks, %d failures" % [checks, failures])
	quit(mini(failures, 1))


## Every tip that has somewhere to go does what its name says, at both goals, from the places keepers tip from.
func _tips() -> void:
	V2Woodwork.on = true
	var good := {"bar": 0, "post": 0, "post_out": 0}
	var all := {"bar": 0, "post": 0, "post_out": 0}
	for side in 2:
		var k := OriginalKeeperActor.new(side)
		for far in [6, 15, 30, 55, 78]:
			for x in [418, 436, 470, 494]:
				for h in [4, 12, 20, 26]:
					for kind in all:
						if (kind == "bar") != (h >= OriginalKeeperActor.TIP_HIGH):
							continue
						var b := ball_at(x, far if side == 0 else 1391 - far, h, 0.5, -7.5 if side == 0 else 7.5)
						var r: Dictionary = k._tip(b, kind)
						all[kind] += 1
						if V2Woodwork.outcome(b, r.velocity, int(r.vertical_velocity)) == ("out" if kind == "post_out" else "back"):
							good[kind] += 1
	for kind in all:
		print("tips, ", kind, ": ", good[kind], " of ", all[kind])
		check(good[kind] >= all[kind] * 0.9, "tips meant for %s get there: %d of %d" % [kind, good[kind], all[kind]])
	V2Woodwork.on = false
	var same := OriginalKeeperActor.new(0)
	var b := ball_at(436, 30, 22, 0.5, -7.5)
	var r: Dictionary = same._tip(b, "bar")
	check(int(r.vertical_velocity) == OriginalKeeperActor._lift(b, r.velocity, 0.0, 32), "off: the tip onto the bar is as it was")


func _dips() -> void:
	for on in [false, true]:
		V2Woodwork.on = on
		var over := [0, 0]
		var under := [0, 0]
		var dead := 0
		var far_over := 0
		for n in 400:
			for line_h in [24, 42, 70]:
				var b := ball_at(430 + n % 50, 55, 15, 0.0, -7.0)
				b.vertical_velocity_fixed = OriginalKeeperActor._lift(b, b.velocity_fixed, 0.0, line_h)
				var was := b.vertical_velocity_fixed
				if not V2Woodwork.close(b, {"status": 0}):
					check(not on, "a hard shot 55 px out is looked at")
					continue
				var free := ball_at(430 + n % 50, 55, 15, 0.0, -7.0)
				free.vertical_velocity_fixed = was
				if line_h == 24 and V2Woodwork.dip(free, n, false):
					dead += 1
				var changed := V2Woodwork.dip(b, n)
				var at := OriginalKeeperActor._height_at_line(b, b.velocity_fixed, b.vertical_velocity_fixed, 0.0)
				if changed:
					if line_h == 70: far_over += 1
					elif line_h == 42: over[0] += 1
					else: under[0] += 1
					if at < 28 or at > 36:
						(over if line_h == 42 else under)[1] += 1
				else:
					check(b.vertical_velocity_fixed == was, "a shot left alone isn't changed")
		if on:
			check(over[0] > 300 and over[0] < 400, "most shots just over dip: %d of 400" % over[0])
			check(under[0] > 20 and under[0] < 90, "a few just under rise: %d of 400" % under[0])
			check(over[1] == 0 and under[1] == 0, "and reach the line at the bar's height: %s %s" % [over, under])
			check(far_over == 0, "one well over is left alone")
			check(dead == 0, "a free kick or penalty under the bar is left alone")
		else:
			check(over[0] + under[0] + far_over + dead == 0, "off: no shot is touched")
	V2Woodwork.on = true
	check(not V2Woodwork.close(ball_at(450, 55, 15, 0.0, -3.0), {"status": 0}), "a slow ball is left alone")
	check(not V2Woodwork.close(ball_at(450, 55, 15, 0.0, 7.0), {"status": 0}), "a ball going away from the goal is left alone")


## Whole flights through the simulation's own goal frame: one that drops must land by the line, come back into play and be no goal.
func _drops() -> void:
	for on in [false, true]:
		V2Woodwork.on = on
		var dropped := 0
		var goals := 0
		var far := 0
		for top in [true, false]:
			for n in 100:
				var m := GoalSimulation.new(true)
				m.v2_goal_frame = true
				m.v2_bar_rebound = true
				m.frame = 1000 + n
				m.last_kick_frame = 990
				var b := m.ball_motion
				var from := ball_at(430 + n % 50, 40 if top else 1351, 20, 0.3, -7.0 if top else 7.0)
				b.position_fixed = from.position_fixed
				b.height_fixed = from.height_fixed
				b.velocity_fixed = from.velocity_fixed
				b.vertical_velocity_fixed = OriginalKeeperActor._lift(from, from.velocity_fixed, 0.0 if top else 1391.0, 32)
				m._v2_dip_kick = 990   # already on its way to the bar
				var fell := false
				var landed := false
				for t in 60:
					m.v2_ball_only_tick()
					m.frame += 1
					fell = fell or "bar_drop" in m.v2_boundary.events
					if fell and "goal" in m.v2_boundary.events:
						goals += 1
					if fell and not landed and (b.height_fixed >> 16) <= 1:
						landed = true
						var y := b.position_fixed.y >> 16
						if (y if top else 1391 - y) < -8 or (y if top else 1391 - y) > 16:
							far += 1
				if fell:
					dropped += 1
					check(landed and int(m.v2_boundary.status) == 0 and (b.position_fixed.y >> 16) > 0 and (b.position_fixed.y >> 16) < 1391, "a dropped ball is back in play")
		if on:
			check(dropped > 60 and dropped < 140, "about half drop: %d of 200" % dropped)
			check(goals == 0 and far == 0, "no goal, and by the line: %d goals, %d far" % [goals, far])
		else:
			check(dropped == 0, "off: none drops")


## The keeper's touch ends the shooter's curl with the option, and only with it.
func _dead_balls() -> void:
	for on in [false, true]:
		V2Woodwork.on = on
		var m := GoalSimulation.new(true)
		m.aftertouch.remaining = 12
		m.keeper_events = ["tipped", "tipped_post"]
		m._v2_note_tip()
		check(m.aftertouch.remaining == (0 if on else 12), "curl after a tip, option %s" % on)
