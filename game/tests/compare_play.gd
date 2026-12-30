extends SceneTree
## The same First Division fixtures with the same seeds under each keeper level, with and without the computer's through balls
## (the owner, 28 Dec: "play a few careers and cups with the harder keeper setting and compare with normal ... also test the
## through ball and see if it causes issues or more/less goals"). Computer v computer in the match engine.
##   godot --headless --path game --script res://tests/compare_play.gd -- <part> <parts> <seed> <length 0-4> [every nth fixture] [keeper levels, 0,1,2] [off,all]
## Prints one ROW of JSON a match; add the parts up outside.
const AFTER := 250      # updates (5 seconds) in which a goal counts as coming from a through ball
var _flow
var _was := [0, 0]
var _since := [-1, -1]
var _score := [0, 0]
var _wait := []
var tally := {}


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	Settings.PATH = "user://compare_%s_%s.cfg" % [a[0], a[2]]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	MatchRunner.tired_effects = true
	var file := "c26_first_division.tms"
	var teams := Teams.load_file(file)
	var nth := int(a[4]) if a.size() > 4 else 1
	var at := int(MatchFlow.speeds()[2])
	OriginalAssets.side_speed = [at, at]
	var n := 0
	for i in teams.size():
		for j in teams.size():
			if i == j:
				continue
			n += 1
			if n % nth != 0 or n / nth % int(a[1]) != int(a[0]):
				continue
			for keeper in (Array(a[5].split(",")).map(func(k): return int(k)) if a.size() > 5 else [0, 1, 2]):
				for through in (a[6].split(",") if a.size() > 6 else ["off", "all"]):
					Settings.cfg().set_value("match", "keeper_level", keeper)
					Settings.cfg().set_value("match", "through_ball", through)
					_was = [0, 0]
					_since = [-1, -1]
					_score = [0, 0]
					_wait = []
					tally = {"balls": 0, "reached": 0, "from": 0, "lost": 0, "goal_from": 0}
					OriginalAssets.select_teams(file + ":" + teams[i].name, file + ":" + teams[j].name)   # afresh: a match may change a side's tactic
					var r := MatchRunner.play(hash([int(a[2]), i, j]) & 0xfffff, int(a[3]), 0, [0, 0], MatchFlow.TIRING_STRONGER, Callable(), [], _watch, true)
					print("ROW " + JSON.stringify({"k": keeper, "t": through, "f": n, "s": r.score, "done": r.finished, "u": r.updates, "shots": r.report.shots, "saves": r.report.saves,
						"th": tally, "corners": r.report.corners, "pens": r.report.penalties}))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	quit()


## Side 0 is the home side (m.home_cpu), 1 the away side (m.opponents).
func _watch(m, f) -> void:
	var sides := [m.home_cpu, m.opponents]
	for k in 2:
		if _since[k] >= 0:
			_since[k] += 1
			if _since[k] > AFTER:
				_since[k] = -1
		if sides[k].through.by_computer > _was[k]:
			_was[k] = sides[k].through.by_computer
			tally.balls += 1
			_since[k] = 0
			_wait = [k, sides[k].through.runner + 1, 150]
		if int(f.score[k]) > _score[k]:
			_score[k] = int(f.score[k])
			if _since[k] >= 0:
				tally.goal_from += 1
			_since[k] = -1
	if not _wait.is_empty():
		_wait[2] -= 1
		var team = sides[_wait[0]]
		if team.owner == _wait[1] and _wait[1] > 0 and team.actors[_wait[1] - 1].receive_countdown <= 0:
			tally.reached += 1
			_wait = []
		elif sides[1 - _wait[0]].owner > 0 and team.owner <= 0:
			tally.lost += 1
			_wait = []
		elif _wait[2] <= 0:
			_wait = []
