extends SceneTree
## Computer v computer (docs/CAREER_2026_PLAN.md A): a whole match with no input, the home side
## played by the original's computer team code (GoalSimulation.set_home_computer) and every set
## piece by the computer (MatchFlow.scripted). Checks it reaches full time, both sides have the
## ball and shoot, and the same teams give the same match. Prints "CVC: n checks, m failures".
##   godot --headless --path game --script res://tests/cvc_probe.gd -- [home spec] [away spec]

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var home := args[0] if args.size() > 0 else "english.tms:Arsenal"
	var away := args[1] if args.size() > 1 else "english.tms:Liverpool"
	if Teams.find(home) == null or Teams.find(away) == null:
		print("CVC: teams not found (no disks imported?), skipped")
		quit()
		return
	OriginalAssets.select_teams(home, away)
	var first := MatchRunner.play(1, 0)
	print("match: %s %d %s %d, %d updates, possession %s, home touches %d, away touches %d, kicks %s, restarts %d" % [
		home, first.score[0], away, first.score[1], first.updates, first.possession, first.touches[0], first.touches[1], first.kicks, first.restarts])
	check(first.finished, "a computer v computer match reaches full time with no input (%d updates)" % first.updates)
	check(first.possession[0] > 0 and first.possession[1] > 0, "both sides have the ball (%s)" % [first.possession])
	check(first.touches[0] > 20 and first.touches[1] > 20, "both sides play the ball (home %d, away %d touches)" % [first.touches[0], first.touches[1]])
	check(first.kicks[0] > 0 and first.kicks[1] > 0, "both sides kick and pass (%s)" % [first.kicks])
	check(first.home_up > 0, "the home side takes the ball up the pitch (into the top third %d times)" % first.home_up)
	var again := MatchRunner.play(1, 0)
	check(again.score == first.score and again.updates == first.updates and again.touches == first.touches, "the same teams give the same match (%s, %s)" % [again.score, first.score])
	# Several matches: goals come, on both sides.
	var totals := [0, 0]
	for i in 2:
		OriginalAssets.select_teams(home if i % 2 == 0 else away, away if i % 2 == 0 else home)
		var r := MatchRunner.play(2 + i, 0)
		totals[0] += int(r.score[0])
		totals[1] += int(r.score[1])
		print("match %d: %s" % [i + 1, r.score])
	check(first.scorers.size() == first.score[0] + first.score[1] and first.scorers.all(func(x): return x[1] >= 0),
		"every goal has a scorer (%s)" % [first.scorers])
	check(totals[0] + totals[1] > 0, "goals are scored (home sides %d, away sides %d in 2 matches)" % totals)
	# Scorers' names and minutes, player ratings and the man of the match (owner, 6 Dec).
	check(first.goals.all(func(g): return String(g[1]) != "" and int(g[2]) >= 1 and int(g[2]) <= 90),
		"every goal has the scorer's name and a minute (%s)" % [first.goals])
	check(first.ratings.size() >= 22 and first.ratings.all(func(r): return float(r.rating) >= 3.0 and float(r.rating) <= 10.0),
		"every player gets a rating from 3 to 10 (%d rated)" % first.ratings.size())
	check(not first.motm.is_empty() and String(first.motm.name) == String(first.ratings[0].name),
		"the man of the match is the best rated: %s (%.1f)" % [first.motm.get("name", "?"), float(first.motm.get("rating", 0))])
	print("CVC: %d checks, %d failures" % [checks, failures])
	quit()
