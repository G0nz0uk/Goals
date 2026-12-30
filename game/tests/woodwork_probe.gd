extends SceneTree
## How often the ball hits the post or bar, and what comes of it (the owner, 26 Dec: "what are the chances of ... hitting the
## crossbar ... or the keeper diving and tipping the ball onto the bar"). Whole computer matches with the options as they come.
## Each hit is followed until a goal, a restart or FOLLOW updates of play. "down by the line": off the bar, first landing within
## LINE px of the goal line and played on. Measures only, no checks.
##   godot --headless --path game --script res://tests/woodwork_probe.gd [-- <first seed> <matches a pairing> <length> <more_woodwork 0/1>]
const FOLLOW := 150
const LINE := 16
const STRAIGHT := 10   # updates: in or out this soon is off the frame itself
const PAIRS := [["North London Red", "West London Blue"], ["Merseyside Red", "Merseyside Blue"], ["Humber Tigers", "Manchester Blue"]]
var out := {"matches": 0, "goals": 0, "shots": 0, "saves tipped": 0}
var _hit := {}


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var first := int(a[0]) if a.size() > 0 else 1
	var n := int(a[1]) if a.size() > 1 else 2
	var length := int(a[2]) if a.size() > 2 else 1
	Settings.PATH = "user://woodwork_test_%d.cfg" % first
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	if a.size() > 3:
		Settings.set_value("match", "more_woodwork", a[3] == "1")
	var names := Teams.load_file("c26_first_division.tms").map(func(t): return t.name)
	OriginalAssets.as_filed = false
	var at := int(MatchFlow.speeds()[2])
	for pr in PAIRS:
		if not pr[0] in names or not pr[1] in names:
			print("no ", pr, " in ", names)
			continue
		OriginalAssets.select_teams("c26_first_division.tms:" + pr[0], "c26_first_division.tms:" + pr[1])
		OriginalAssets.side_speed = [at, at]
		for i in n:
			_hit = {}
			var r := MatchRunner.play(first + i, length, 0, [0, 0], 1, Callable(), [], _watch, true)
			out.matches += 1
			out.goals += int(r.score[0]) + int(r.score[1])
	print("WOODWORK ", JSON.stringify(out))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	quit()


func _add(key: String) -> void:
	out[key] = int(out.get(key, 0)) + 1


var _tip := ["", 0]   # the last tip's kind and update
var _goals := 0
var _seen := {}
func _watch(m: GoalSimulation, f: MatchFlow) -> void:
	for t in [m.home_cpu, m.opponents]:
		for e in t.events:
			if f.state == MatchFlow.State.PLAY and e.kind == "kick" and String(t.actors[int(e.player) - 1].pending.get("route", "")) in ["action_1be3e", "action_1be48"]:
				out.shots += 1
	for events in [m.keeper_events, m.v2_home_keeper_events]:
		for kind in ["round", "over", "bar", "post", "post_out"]:
			if "tipped_" + kind in events and (_tip[0] != kind or m.frame - int(_tip[1]) > 20):
				out["saves tipped"] += 1
				_add("tipped " + kind)
				_tip = [kind, m.frame]
	var total := int(f.score[0]) + int(f.score[1])
	var b := m.ball_motion
	# A hit is looked for whatever the state: a ball in or out off the frame ends play in the same update (missed until 26 Dec, evening).
	var sounds: Array = m.v2_boundary.get("sounds", [])
	var fresh := not is_same(m.v2_boundary, _seen)   # the frame's step makes a new one: an old one (the ball in a keeper's hands, play stopped) isn't a new hit
	_seen = m.v2_boundary
	if fresh and not sounds.is_empty() and _hit.is_empty():
		_hit = {"part": "bar" if int(sounds[0]) in [39, 41] else "post", "by": "tipped, " if absi(m.frame - int(_tip[1])) < 60 and _tip[0] != "" else "shot, ",
			"n": 0, "landed": false, "line": false}
		_add(_hit.by + _hit.part)
	if not _hit.is_empty():
		_hit.n += 1
		if _hit.part == "bar" and not _hit.landed and (b.height_fixed >> 16) <= 1:
			_hit.landed = true
			var y := b.position_fixed.y >> 16
			_hit.line = mini(absi(y), absi(1391 - y)) <= LINE
		var end := ""
		if total > _goals or f.state == MatchFlow.State.GOAL:
			end = "in off it" if _hit.n <= STRAIGHT else "scored after"
		elif f.state != MatchFlow.State.PLAY:
			end = "out off it" if _hit.n <= STRAIGHT else "play stopped after"
		elif _hit.n >= FOLLOW:
			end = "played on"
		if end != "":
			_add("%s%s: %s" % [_hit.by, _hit.part, end])
			if _hit.line and not end in ["in off it", "out off it"]:
				_add("%sbar: down by the line, not in" % _hit.by)
			_hit = {}
	_goals = total
