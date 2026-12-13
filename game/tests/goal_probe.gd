extends SceneTree
## Odd goals and realistic scores (andre, 13 Dec: "odd goals where the ball does not go in the goal
## and hit the net ... play a few long games and have one team as ace and the other novice";
## "play games between various teams and make sure the scores are realistic").
## Whole computer v computer matches (MatchRunner, like_match) between strong and weak teams of a
## team file, at computer levels both average, ace v novice and novice v ace. For every goal the
## ball is followed from 8 updates before to 40 after: where it crossed (x, height), whether it
## came from a post or bar, and whether it then stayed in the goal. Prints each match's score,
## every goal that looks odd, and a summary.
##   godot --headless --path game --script res://tests/goal_probe.gd -- [file] [matches per pairing] [minutes]

var _trail: Array = []        # the ball's last updates [x, y, height, status, events]
var _watching: Array = []     # goals being followed: {at, after: []}
var _goals: Array = []        # finished goals
var _score := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var file: String = args[0] if args.size() > 0 else "english.tms"
	var per := int(args[1]) if args.size() > 1 else 2
	var minutes := int(args[2]) if args.size() > 2 else -1
	var teams := Teams.load_file(file)
	if teams.size() < 4:
		print("GOAL PROBE: no teams in %s (no disks imported?)" % file)
		quit()
		return
	var ranked := []
	for t in teams:
		var total := 0
		for p in t.lineup():
			for k in 8:
				total += int(p.skills[k]) if k < 7 or int(p.position) == 0 else 0
		ranked.append([total, t.name])
	ranked.sort_custom(func(a, b): return a[0] > b[0])
	var top: String = ranked[0][1]
	var top2: String = ranked[1][1]
	var mid: String = ranked[ranked.size() / 2][1]
	var low: String = ranked[-1][1]
	var low2: String = ranked[-2][1]
	print("strongest %s (%d), %s (%d); middle %s (%d); weakest %s (%d), %s (%d)" % [top, ranked[0][0], top2, ranked[1][0], mid,
		ranked[ranked.size() / 2][0], low, ranked[-1][0], low2, ranked[-2][0]])
	var only := int(args[3]) if args.size() > 3 else -1   # only this pairing (tests)
	var pairings := [[top, low, []], [low, top, []], [top, top2, []], [mid, mid if mid != low else low2, []], [low, low2, []],
		[mid, mid, [2, 0]], [mid, mid, [0, 2]], [top, low, [0, 2]], [low, top, [2, 0]]]
	var summary := []
	var seed := 100
	if only >= 0:
		pairings = [pairings[only]]
	for pr in pairings:
		var goals := [0, 0]
		var scores := []
		for i in per:
			seed += 1
			OriginalAssets.select_teams(file + ":" + String(pr[0]), file + ":" + String(pr[1]))
			_trail = []
			_watching = []
			_score = 0
			var before := _goals.size()
			var r := MatchRunner.play(seed, minutes, 0, [0, 0], 1, Callable(), pr[2], _watch, true)
			# Goals still being followed at full time.
			for w in _watching:
				_goals.append(w)
			_watching = []
			goals[0] += int(r.score[0])
			goals[1] += int(r.score[1])
			scores.append("%d-%d" % [r.score[0], r.score[1]])
			for g in _goals.slice(before):
				g.match = "%s v %s %s seed %d" % [pr[0], pr[1], str(pr[2]), seed]
		summary.append("%-22s v %-22s levels %-7s: %s  (avg %.1f - %.1f)" % [pr[0], pr[1], str(pr[2]), ", ".join(scores),
			goals[0] / float(per), goals[1] / float(per)])
		print(summary[-1])
	var odd := 0
	for g in _goals:
		var why := _odd(g)
		if why != "":
			odd += 1
			print("ODD GOAL (%s): %s\n  before %s\n  after %s" % [g.match, why, str(g.before.slice(-4)), str(g.after.slice(0, 12))])
	print("\nGOAL PROBE: %d goals, %d odd" % [_goals.size(), odd])
	for s in summary:
		print(s)
	quit()


func _watch(m: GoalSimulation, f: MatchFlow) -> void:
	var b := m.ball_motion
	var row := [b.position_fixed.x >> 16, b.position_fixed.y >> 16, b.height_fixed >> 16, int(m.v2_boundary.get("status", 0)),
		str(m.v2_boundary.get("events", [])), b.velocity_fixed.y >> 12, "K" if m.opposing_keeper.holds_ball() or m.v2_keeper.holds_ball() else "",
		str(m.keeper_events) if not m.keeper_events.is_empty() else ""]
	for w in _watching:
		w.after.append(row)
	var done := _watching.filter(func(w): return w.after.size() >= 40)
	for w in done:
		_goals.append(w)
	_watching = _watching.filter(func(w): return w.after.size() < 40)
	var total := int(f.score[0]) + int(f.score[1])
	if total > _score and not f.in_shootout():
		_watching.append({"before": _trail.duplicate(), "after": [row], "score": f.score.duplicate()})
	_score = total
	_trail.append(row)
	if _trail.size() > 8:
		_trail.pop_front()


## Why a goal looks odd, or "": the ball crossed outside the posts (x 404-508) or over the bar
## (height 32 and more), or came back out onto the pitch soon after.
func _odd(g: Dictionary) -> String:
	var line: Array = []
	for row in g.before + g.after:
		if int(row[1]) < 0 or int(row[1]) > 1391:
			line = row
			break
	var out := []
	if line.is_empty():
		out.append("the ball never crossed the line in the 48 updates around it")
	else:
		if int(line[0]) < 404 or int(line[0]) > 508:
			out.append("crossed at x %d (posts 404-508)" % int(line[0]))
		if int(line[2]) >= 32:
			out.append("crossed at height %d (bar 32)" % int(line[2]))
	var in_goal := false
	for row in g.after:
		var inside := int(row[1]) < 0 or int(row[1]) > 1391
		if inside:
			in_goal = true
		elif in_goal and (int(row[1]) > 12 and int(row[1]) < 1379):
			out.append("came back out to y %d" % int(row[1]))
			break
	# 13 Dec (andre: "the ball disappeared once it crossed the goal line, no net moved, ball was
	# not there"): the ball jumping in one update after the goal, or a keeper holding it in the net.
	var all: Array = g.before + g.after
	for k in range(1, all.size()):
		var a: Array = all[k - 1]
		var c: Array = all[k]
		if Vector2(int(c[0]) - int(a[0]), int(c[1]) - int(a[1])).length() > 30.0:
			out.append("jumped from %d,%d to %d,%d" % [int(a[0]), int(a[1]), int(c[0]), int(c[1])])
			break
	for row in g.after.slice(0, 20):
		if String(row[6]) == "K" and (int(row[1]) < 0 or int(row[1]) > 1391):
			out.append("a keeper held it in the net")
			break
	return ", ".join(out)
