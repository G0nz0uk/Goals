extends SceneTree
## Whole computer v computer matches on a normal, a wet and a worn pitch (option match/pitch_effects, 19 Dec):
## play must not break down. Needs the disks' files. One sort a run, so they can run side by side:
##   godot --headless --path game --script res://tests/pitch_play_probe.gd -- normal/wet/baked/mud [matches]
const Pitch := preload("res://scripts/match/v2_pitch.gd")
var _pitch = null


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var sort: String = args[0] if args.size() > 0 else "normal"
	var n := int(args[1]) if args.size() > 1 else 6
	OriginalAssets.as_filed = true
	OriginalAssets.select_teams("english.tms:Arsenal", "english.tms:Leeds United")
	_pitch = Pitch.new()
	var wet := sort in ["wet", "mud"]
	_pitch.setup_worn("muddy" if sort in ["baked", "mud"] else "", "Testham", wet, Pitch.WET if wet else [45, 2], sort in ["baked", "mud"])
	var goals := 0
	var kicks := 0
	var outs := 0
	var done := 0
	for i in n:
		var r := MatchRunner.play(300 + i, 3000, 0, [0, 0], 1, Callable(), [], func(m, _f): _pitch.after_tick(m.ball_motion), true)
		goals += int(r.score[0]) + int(r.score[1])
		kicks += int(r.kicks[0]) + int(r.kicks[1])
		outs += int(r.get("restarts", 0))
		done += int(r.finished)
	print("PITCH %s: %d of %d matches finished, %.1f goals, %.0f kicks, %.0f restarts a match" % [sort, done, n, goals / float(n), kicks / float(n), outs / float(n)])
	quit(0 if done == n else 1)
