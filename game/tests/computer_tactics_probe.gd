extends SceneTree
## The option match/computer_tactics (the owner, 27 Dec): computer teams change tactic by the score (MatchFlow.tactic_for).
##   godot --headless --path game --script res://tests/computer_tactics_probe.gd -- [matches] [length] [first seed]
## Checks the rule, then plays each match with the option off and on: the same up to the first change, a change only for a reason.
## Prints "M home_off away_off home_on away_on changes" for each match, to see what the changes are worth.
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)


func _init() -> void:
	for first in 4:
		check(MatchFlow.tactic_for(first, -2, 0.4) == first, "no change in the first half")
		check(MatchFlow.tactic_for(first, 0, 0.9) == first, "level: its own tactic")
		check(MatchFlow.tactic_for(first, -1, 0.8) == 0, "behind late on: 4-2-4")
		check(MatchFlow.tactic_for(first, 1, 0.8) == 3, "ahead late on: 5-3-2")
		check(MatchFlow.tactic_for(first, 3, 0.8) == first, "well ahead: its own tactic")
		check(MatchFlow.tactic_for(first, -4, 0.5) == 3, "well beaten: 5-3-2")
	check(MatchFlow.tactic_for(3, -1, 0.5) == 1 and MatchFlow.tactic_for(2, -1, 0.5) == 1 and MatchFlow.tactic_for(0, -1, 0.5) == 0, "behind at half time: one more forward")
	var a := OS.get_cmdline_user_args()
	var n := int(a[0]) if a.size() > 0 else 6
	var length := int(a[1]) if a.size() > 1 else 0
	var from := int(a[2]) if a.size() > 2 else 0
	var teams := []
	if TacticList.role_lists(0).size() < 10:
		print("COMPUTER TACTICS no disks: matches skipped")
		n = 0
	if n > 0:
		for t in ["Italy", "Germany", "England", "Denmark", "Holland", "France", "Spain", "Sweden"]:
			if Teams.find("national.tms:" + t) != null:
				teams.append("national.tms:" + t)
		check(teams.size() >= 2, "teams to play")
	var was = Settings.get_value("match", "computer_tactics")
	var changed := 0
	for k in range(from, from + n):
		var score := []
		var log := [[], []]
		for on in 2:
			Settings.cfg().set_value("match", "computer_tactics", on == 1)   # not saved
			OriginalAssets.select_teams(teams[k % teams.size()], teams[(k + 1 + (k / teams.size()) % (teams.size() - 1)) % teams.size()])
			var last := [-1, -1]
			var m := MatchRunner.play(4000 + k, length, 0, [0, 0], 1, Callable(), [], func(model, flow):
				for side in 2:
					if int(flow._tactic_now[side]) != int(last[side]):
						if last[side] >= 0 or flow._tactic_now[side] != flow._tactic_first[side]:
							log[on].append([side, flow._tactic_now[side], flow.score.duplicate(), snappedf(flow.progress(), 0.01)])
						last[side] = flow._tactic_now[side], true)
			check(m.finished, "match %d finishes" % k)
			score.append(m.score)
		check(log[0].is_empty(), "off: no changes")
		for e in log[1]:
			check(float(e[3]) >= 0.5, "changes from half time only: %s" % str(e))
		changed += 1 if not log[1].is_empty() else 0
		if log[1].is_empty():
			check(score[0] == score[1], "no change, the same match")
		print("M %d %d %d %d %s" % [score[0][0], score[0][1], score[1][0], score[1][1], str(log[1])])
	Settings.cfg().set_value("match", "computer_tactics", was)
	print("COMPUTER TACTICS %d checks, %d failures, %d of %d matches with a change" % [checks, failures, changed, n])
	quit(1 if failures else 0)
