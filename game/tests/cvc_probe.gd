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
	OriginalAssets.as_filed = true   # the team files' own elevens (BestLineup aside)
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
	# Several matches: goals come. (23 Dec: ten, as about a third of these end 0-0, so two in a row did by chance; 40 gave 38 goals.)
	var totals := [0, 0]
	for i in 10:
		OriginalAssets.select_teams(home if i % 2 == 0 else away, away if i % 2 == 0 else home)
		var r := MatchRunner.play(2 + i, 0)
		totals[0] += int(r.score[0])
		totals[1] += int(r.score[1])
		print("match %d: %s" % [i + 1, r.score])
	check(first.scorers.size() == first.score[0] + first.score[1] and first.scorers.all(func(x): return x[1] >= 0),
		"every goal has a scorer (%s)" % [first.scorers])
	check(totals[0] + totals[1] >= 3, "goals are scored (home sides %d, away sides %d in 10 matches)" % totals)
	# Scorers' names and minutes, player ratings and the man of the match (owner, 6 Dec).
	check(first.goals.all(func(g): return String(g[1]) != "" and int(g[2]) >= 1 and int(g[2]) <= 90),
		"every goal has the scorer's name and a minute (%s)" % [first.goals])
	check(first.ratings.size() >= 22 and first.ratings.all(func(r): return float(r.rating) >= 3.0 and float(r.rating) <= 10.0),
		"every player gets a rating from 3 to 10 (%d rated)" % first.ratings.size())
	check(not first.motm.is_empty() and first.ratings.filter(func(r): return r.motm).size() == 1 \
		and String(first.motm.name) == String(first.ratings.filter(func(r): return r.motm)[0].name) \
		and (first.score[0] == first.score[1] or int(first.motm.side) == (0 if first.score[0] > first.score[1] else 1) or float(first.motm.rating) >= float(first.ratings.filter(func(r): return int(r.side) == (0 if first.score[0] > first.score[1] else 1))[0].rating) + 1.0),
		"the man of the match is the winners' best rated unless a loser was a point better: %s (%.1f)" % [first.motm.get("name", "?"), float(first.motm.get("rating", 0))])
	# The match report's saves and shots on goal (owner, 7 Dec: they showed "-"), and cards from the start.
	var rep: Dictionary = first.report
	check(rep.has("saves") and rep.has("shots") and rep.saves[0] + rep.saves[1] > 0 and rep.shots[0] >= rep.saves[1] and rep.shots[1] >= rep.saves[0] and rep.has("yellow_cards") and rep.has("injuries"),
		"the report counts saves %s and shots on goal %s (score %s)" % [rep.get("saves"), rep.get("shots"), first.score])
	# Tiring (owner, 7 Dec): the original barely tires anyone; v2's stronger setting keeps the
	# tiredness over kick-offs and goes down to MatchFlow.TIRED_FLOOR of a player's top speed.
	var low: float = first.energy[0].slice(1).min()
	var tired := MatchRunner.play(1, 0, 0, [0, 0], MatchFlow.TIRING_STRONGER)
	var all_energy: Array = tired.energy[0].slice(1) + tired.energy[1].slice(1)
	check(low > 0.9 and all_energy.min() >= MatchFlow.TIRED_FLOOR - 0.01 and all_energy.min() < 0.85 and all_energy.max() > all_energy.min() + 0.1,
		"original tiring is slight (lowest %.2f); stronger: %.2f to %.2f of top speed by full time" % [low, all_energy.min(), all_energy.max()])
	# Two players on one computer (owner, 7 Dec): player 2's stick and fire run the away side's
	# man on the ball: here a player 2 who runs at goal and taps fire still passes and shoots.
	var stick := func(n: int) -> Dictionary: return {"dir": 4 if (n / 60) % 4 != 3 else 3, "fire": (n % 45) < 2}
	var p2 := MatchRunner.play(1, 0, 0, [0, 0], 1, stick)
	# Three matches (19 Dec): he runs blindly, so one match gives him anything from no touches to two hundred.
	for s in [2, 3, 4, 5]:   # (22 Dec: five, as three gave 93 touches once)
		var more := MatchRunner.play(s, 0, 0, [0, 0], 1, stick)
		p2.touches[1] += more.touches[1]
		p2.kicks[1] += more.kicks[1]
	check(p2.finished and p2.touches[1] > 100 and p2.kicks[1] > 0 and p2.touches != first.touches,
		"player 2 plays the away side: %s, away touches %d, kicks %d" % [p2.score, p2.touches[1], p2.kicks[1]])
	# Player 2's fire off the ball slides (7 Dec); the computer's home side slides too.
	check(int(p2.slides[1]) > int(first.slides[1]) + 3,
		"player 2's fire off the ball slide tackles: %d slides (the computer alone %d); home side %d" % [p2.slides[1], first.slides[1], first.slides[0]])
	print("CVC: %d checks, %d failures" % [checks, failures])
	quit()
