extends SceneTree
## Player figures and ratings (owner, 11 Dec): one computer v computer match, each player's
## rating with his time on the ball, passes, shots and the ball won and lost.
##   godot --headless --path game --script res://tests/ratings_probe.gd -- [home spec] [away spec]
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var home := args[0] if args.size() > 0 else "english.tms:Arsenal"
	var away := args[1] if args.size() > 1 else "english.tms:Liverpool"
	if Teams.find(home) == null or Teams.find(away) == null:
		print("teams not found")
		quit()
		return
	OriginalAssets.select_teams(home, away)
	var r := MatchRunner.play(1, 0)
	print("score %s, %d updates" % [r.score, r.updates])
	for p in r.ratings:
		print("%d %-14s %4.1f  goals %d  on ball %5.1f s  touches %2d  passes %2d/%2d  shots %d  won %2d  lost %2d%s" % [
			p.side, p.name, p.rating, p.goals, p.on_ball / 50.0, p.touches, p.passes_ok, p.passes, p.shots, p.won, p.lost,
			"  saves %d" % p.saves if p.keeper else ""])
	quit()
