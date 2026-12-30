extends SceneTree
## Every through ball the computer's teams play, how it looked and how it ended (28 Dec, the owner: "let's see how intelligent the
## clever players are with high ratings").
##   godot --headless --path game --script res://tests/through_judge.gd -- <part> <parts> <seed> <length 0-4> <every nth fixture> [all|off]
## Prints one BALL of JSON for each, and one GAME a match.
const LISTS := ["c26_first_division.tms"]
var _was := [0, 0]
var _open := []      # [side, runner, updates left, record]
var _score := [0, 0]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	Settings.PATH = "user://judge_%s_%s_%s.cfg" % [a[0], a[2], a[5] if a.size() > 5 else "all"]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	Settings.cfg().set_value("match", "through_ball", a[5] if a.size() > 5 else "all")
	MatchRunner.tired_effects = true
	var at := int(MatchFlow.speeds()[2])
	OriginalAssets.side_speed = [at, at]
	var n := 0
	for file: String in LISTS:
		var teams := Teams.load_file(file)
		for i in teams.size():
			for j in teams.size():
				if i == j:
					continue
				n += 1
				if n % int(a[4]) != 0 or n / int(a[4]) % int(a[1]) != int(a[0]):
					continue
				_was = [0, 0]
				_open = []
				_score = [0, 0]
				OriginalAssets.select_teams(file + ":" + teams[i].name, file + ":" + teams[j].name)
				var r := MatchRunner.play(hash([int(a[2]), i, j]) & 0xfffff, int(a[3]), 0, [0, 0], MatchFlow.TIRING_STRONGER, Callable(), [], _watch, true)
				for q in _open:
					_end(q, "over")
				print("GAME " + JSON.stringify({"f": n, "s": r.score, "shots": r.report.shots, "done": r.finished}))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	quit()


func _end(q: Array, how: String, m = null, by := 0) -> void:
	if q[3].end == "" and m != null:   # how it went: updates gone, where the ball is against where it should be, the runner's distance from it, whose
		var gone: int = 250 - int(q[2])
		var ball: Vector2 = Vector2(m.ball_motion.position_fixed) / 65536.0
		var mine = [m.home_cpu, m.opponents][q[0]]
		q[3].how = [gone, roundi(ball.distance_to(q[4])), roundi((mine.actors[q[1] - 1].movement.position_pixels() as Vector2).distance_to(ball)), by, roundi(ball.distance_to(q[5])), roundi(m.ball_motion.height_fixed / 65536.0)]
	q[3].end = how if q[3].end == "" else q[3].end


func _watch(m, f) -> void:
	var sides := [m.home_cpu, m.opponents]
	for k in 2:
		var t = sides[k].through
		if t.by_computer > _was[k]:
			_was[k] = t.by_computer
			var slot: int = t._of.controlled_index + 1
			_open.append([k, t.runner + 1, 250, {"p": int(t._of.passing_skills[slot]), "bad": snappedf(t.bad, 0.1), "room": snappedf(t.room, 0.1), "race": snappedf(t.race, 0.1), "len": roundi(t.meet.distance_to(Vector2(m.ball_motion.position_fixed) / 65536.0)), "front": roundi(t.front), "time": t.flight, "chip": t.chipped,
				"stray": t.last_stray, "end": "", "goal": false}, t.meet, Vector2(m.ball_motion.position_fixed) / 65536.0])
	for q in _open:
		q[2] -= 1
		var mine = sides[q[0]]
		var theirs = sides[1 - q[0]]
		if q[3].end == "":
			if mine.owner == q[1] and mine.actors[q[1] - 1].receive_countdown <= 0:
				_end(q, "his", m)
			elif mine.owner > 0 and mine.actors[mine.owner - 1].receive_countdown <= 0 and q[2] < 245:
				_end(q, "mate")
			elif theirs.owner > 0:
				_end(q, "lost", m, theirs.owner)
			elif f.state != MatchFlow.State.PLAY:
				_end(q, "out")
		if int(f.score[q[0]]) > _score[q[0]]:
			q[3].goal = true
		if q[2] <= 0:
			_end(q, "loose")
			print("BALL " + JSON.stringify(q[3]))
	_open = _open.filter(func(q): return q[2] > 0)
	_score = [int(f.score[0]), int(f.score[1])]
