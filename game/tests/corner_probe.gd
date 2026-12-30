extends SceneTree
## Corners with the original taker's walk back and run-up (MatchFlow.corner_runup, owner 6 Dec;
## OriginalCornerActor, $1ca78): the taker backs away behind the flag, stands for the original's
## 37 updates, runs at the ball and kicks within 9 pixels of it; the human's aim opens only then.
## With the option off the taker stands at the ball as before. Prints "CORNER: n checks, m failures".

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _setup(runup: bool, team: int, spot: Vector2) -> Array:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	var f := MatchFlow.new(0)
	f.corner_runup = runup
	f.scripted = team == 1
	for side in 2:
		var t := OriginalAssets.side_team(side)
		f.player_names[side] = t.lineup().map(func(p): return p.name.to_upper()) if t else []
	f.start(m, 0)
	f._restart = {"kind": "corner", "team": team, "spot": spot}
	f._start_corner(m)
	return [m, f]


## Runs the corner until the kick (or the aim opens): {path (taker pixels), updates, kicked, still}.
func _run(m: GoalSimulation, f: MatchFlow, limit := 600) -> Dictionary:
	var taker: OriginalLocomotion = f._corner.taker
	var path := [taker.position_pixels()]
	var still := 0
	var longest_still := 0
	var n := 0
	while f.state == MatchFlow.State.CORNER and n < limit:
		f.input_direction = -1
		f.input_fire = false
		if f._aim != null and f.aim_preview(m).size() > 0:
			break
		var before := taker.position_pixels()
		f.before_tick(m)
		path.append(taker.position_pixels())
		if taker.position_pixels() == before:
			still += 1
			longest_still = maxi(longest_still, still)
		else:
			still = 0
		n += 1
	return {"path": path, "updates": n, "kicked": f.state == MatchFlow.State.PLAY, "longest_still": longest_still, "taker": taker}


func _init() -> void:
	if Teams.find("english.tms:Arsenal") == null:
		print("CORNER: teams not found (no disks imported?), skipped")
		quit()
		return
	OriginalAssets.select_teams("english.tms:Arsenal", "english.tms:Liverpool")
	# The computer's corner at the bottom right (spot 908, 1388).
	var s := _setup(true, 1, Vector2(900, 1390))
	var r := _run(s[0], s[1])
	var spot := Vector2(908, 1388)
	var far := 0.0
	for p in r.path:
		far = maxf(far, (p - spot).length())
	var start_d: float = (r.path[0] - spot).length()
	check(far > start_d + 10.0, "the taker walks back from the ball (%.0f px out, from %.0f)" % [far, start_d])
	check(r.longest_still >= 37, "he waits the original's 37 updates (%d still)" % r.longest_still)
	var last: Vector2 = r.path[-1]
	check(r.kicked and (last - spot).length() <= 10.0, "he runs up and kicks at the ball (%.1f px away, %d updates)" % [(last - spot).length(), r.updates])
	check((s[0] as GoalSimulation).ball_motion.velocity_fixed != Vector2i.ZERO, "the ball is on its way")
	# Same again: deterministic.
	var s2 := _setup(true, 1, Vector2(900, 1390))
	var r2 := _run(s2[0], s2[1])
	check(r2.updates == r.updates and r2.path[-1] == r.path[-1], "the same corner runs the same way")
	# The human's corner at the top left: the aim opens only after the run-up.
	var h := _setup(true, 0, Vector2(10, 10))
	var rh := _run(h[0], h[1])
	var hspot := Vector2(4, 4)
	check(not rh.kicked and (h[1] as MatchFlow)._aim != null and (rh.path[-1] - hspot).length() <= 10.0 and rh.updates > 37,
		"the human's aim opens when the taker reaches the ball (%d updates)" % rh.updates)
	# Option off: the taker stands at the ball and the corner is taken after v2's waits.
	var o := _setup(false, 1, Vector2(900, 1390))
	var ro := _run(o[0], o[1])
	check(ro.kicked and ro.path.all(func(p): return p == ro.path[0]), "Corner run-up OFF: the taker stands at the ball (%d updates)" % ro.updates)
	# Players walk to their corner places (MatchFlow.corner_walk, 7 Dec): from the kick-off
	# positions, none is on his cell at first; after the setup wait they have walked there.
	var w := _setup(false, 0, Vector2(900, 1391))
	var wf: MatchFlow = w[1]
	var walk: Dictionary = wf._corner.get("walk", {})
	var away_count := func(): return walk.keys().filter(func(m): return Vector2(m.position_pixels()).distance_to(Vector2(walk[m])) > 8.0).size()
	var at_start: int = away_count.call()
	for t in 400:
		wf._corner_tick(w[0])
		if wf.state != MatchFlow.State.CORNER:
			break
	var at_end: int = away_count.call()
	check(walk.size() >= 18 and at_start > 10 and at_end <= 2, "players walk to their corner places: %d of %d away at first, %d after" % [at_start, walk.size(), at_end])
	print("CORNER: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
