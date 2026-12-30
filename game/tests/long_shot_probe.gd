extends SceneTree
## Long shots (owner, 17 Dec: "why is it impossible to score a long shot, even with Mouland, test"):
## the human side's best shooter is put on the ball at 20-35 yards from the top goal, at five
## places across, and shoots (the ordinary kick, as a tap from there is) at the goal with each
## kind of aftertouch: none, the stick forward (the dip), forward-left and forward-right (the
## bend), and back (the lift). Only the keeper defends (the other side's outfield players are
## sent far off, so nothing is blocked). Prints, for each, goal / save / wide / over, and a
## summary per distance. The match settings are the v2 defaults (tuning v2, skill effects).
##   godot --headless --path game --script res://tests/long_shot_probe.gd -- [home spec] [away spec] [reach] [d1,d2,...]

const DISTANCES := [150, 190, 230, 270]   # px from the goal line (8 px a yard, about)
const ACROSS := [414, 432, 456, 480, 498]   # straight up: inside the posts (x 408-504)
const TOUCHES := {"none": -99, "fwd": 0, "fwd-left": 7, "fwd-right": 1, "back": 4, "left": 6, "right": 2}


func _init() -> void:
	var a := Array(OS.get_cmdline_user_args())
	for v in a.duplicate():   # "bend" (the Curl shots option, match/shot_bend) or "bend=4.5"
		if String(v).begins_with("bend"):
			a.erase(v)
			curl = float(String(v).get_slice("=", 1)) if "=" in String(v) else GoalSimulation.SHOT_BEND
	OriginalAssets.as_filed = false
	OriginalAssets.select_teams(a[0] if a.size() > 0 else "c26_first_division.tms:Manchester Blue",
		a[1] if a.size() > 1 else "c26_first_division.tms:Birmingham Claret")
	var reach_override := int(a[2]) if a.size() > 2 else 0
	if a.size() > 5:   # one shot traced: [home] [away] [reach] x dist touch
		trace = true
		print(_shot(int(a[3]), int(a[4]), int(TOUCHES[a[5]]), reach_override))
		quit()
		return
	var dists: Array = DISTANCES
	if a.size() >= 4:   # [home] [away] [reach] d1,d2,...: these distances instead
		dists = Array(String(a[3]).split(",")).map(func(v): return int(v))
	if a.size() == 5:   # [home] [away] [reach] d1,d2 h1,h2: from the middle, the bend held h updates
		_bend_table(dists, Array(String(a[4]).split(",")).map(func(v): return int(v)), reach_override)
		quit()
		return
	var totals := {}
	var goals_all := 0
	var shots_all := 0
	for dist in dists:
		var line := []
		for x in ACROSS:
			for touch in TOUCHES:
				var r := _shot(x, dist, int(TOUCHES[touch]), reach_override)
				line.append("%s:%s" % [touch, r])
				var key := "%d" % dist
				if not totals.has(key):
					totals[key] = {"goal": 0, "save": 0, "wide": 0, "over": 0, "short": 0}
				totals[key][r] = int(totals[key].get(r, 0)) + 1
				shots_all += 1
				if r == "goal":
					goals_all += 1
			print("d%d x%d  %s" % [dist, x, "  ".join(line)])
			line.clear()
	for k in totals:
		print("distance %s px: %s" % [k, totals[k]])
	print("LONG SHOTS: %d goals of %d" % [goals_all, shots_all])
	quit()


var trace := false
var hold := 25   # updates the aftertouch is held
var curl := 0.0


## the owner, 17 Dec: "shooting from the edge of the box in the centre and curve it left or right the
## keeper will always save it": from x 456, the stick held for each length of time.
func _bend_table(dists: Array, holds: Array, reach_override: int) -> void:
	var goals := 0
	var shots := 0
	for dist in dists:
		for h in holds:
			hold = h
			var line := []
			for touch in ["left", "fwd-left", "right", "fwd-right"]:
				var r := _shot(456, dist, int(TOUCHES[touch]), reach_override)
				line.append("%s:%s" % [touch, r])
				shots += 1
				goals += int(r == "goal")
			print("d%d hold %2d  %s" % [dist, h, "  ".join(line)])
	print("BEND FROM THE MIDDLE: %d goals of %d" % [goals, shots])


func _shot(x: int, dist: int, rel: int, reach_override: int) -> String:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_tuning = true
	m.v2_skill_effects = true
	m.v2_bar_rebound = true
	m.v2_release_fire = true
	if curl > 0.0:
		m.v2_shot_bend = curl
	var f := MatchFlow.new(0)
	f.start(m, 1)
	f.before_tick(m)
	f.state = MatchFlow.State.PLAY
	for t in 5:
		m.tick(Vector2.ZERO, false)
	# The best shooter on the ball.
	var best := 0
	for i in range(1, m.shooting_skills.size()):
		if int(m.shooting_skills[i]) > int(m.shooting_skills[best + 1]):
			best = i - 1
	m.controlled_index = best
	m.movement = m.players[best]
	# Their outfield players far away; the keeper on his line, in the middle.
	for act in m.opponents.actors:
		act.movement.fixed_position = Vector2i(456 << 16, 1300 << 16)
		act.movement.speed_fixed = 0
	m.opposing_keeper.movement.fixed_position = Vector2i(456 << 16, 24 << 16)
	var at := Vector2i(x << 16, (16 + dist) << 16)
	m.movement.fixed_position = at
	m.ball_motion.position_fixed = at
	m.ball_motion.height_fixed = 0
	m.ball_motion.velocity_fixed = Vector2i.ZERO
	m.ball_motion.vertical_velocity_fixed = 0
	# Kicked straight up the pitch from the middle, else towards the goal (the nearest of the 8).
	var to_goal := Vector2(456 - x, -dist)
	var dir := posmod(roundi(atan2(to_goal.x, -to_goal.y) / (TAU / 8.0)), 8)
	m.movement.direction = dir
	m.has_ball = false
	m.kick_ball(dir, false)
	if reach_override > 0:
		m.v2_reach_override = reach_override
	var top := 0
	for t in 200:
		var stick := Vector2.ZERO
		if rel != -99 and t < hold:
			var d := (m.aftertouch.shot_direction + rel) & 7
			stick = Vector2(roundf(sin(d * PI / 4.0)), roundf(-cos(d * PI / 4.0)))
		m.tick(stick, false)
		top = maxi(top, m.ball_motion.height_fixed >> 16)
		if trace and t % 3 == 0:
			print("   t%d ball %s h%d v%s keeper %s %s" % [t, m.ball_motion.position_fixed / 65536, m.ball_motion.height_fixed >> 16,
				m.ball_motion.velocity_fixed / 65536, m.opposing_keeper.movement.fixed_position / 65536, m.opposing_keeper.mode])
		var ev: Array = m.v2_events.duplicate()
		m.v2_events.clear()
		var kept := "contact" in m.keeper_events or "caught" in m.keeper_events or m.opposition_keeper_holds()
		if "goal" in ev:
			return "save" if kept else "goal"
		if kept:
			return "save"
		if "end_line" in ev or (m.ball_motion.position_fixed.y >> 16) < -40:
			return "over" if top > 30 else "wide"
	return "short"
