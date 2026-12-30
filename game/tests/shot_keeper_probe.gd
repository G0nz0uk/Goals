extends SceneTree
## 22 Dec: computer players have the ball a moment before they shoot (match/computer_shot_delay) and keepers hold loose balls in
## their box more often (match/keeper_gathers). Whole computer matches, each option on or off; with nothing after --, both on and checked.
##   godot --headless --path game --script res://tests/shot_keeper_probe.gd [-- <delay 0|1> <gathers 0|1> <first seed> <matches>]
var got := {}
var out := {"matches": 0, "goals": 0, "shots": 0, "instant": 0, "loose": 0, "held": 0}


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var both := a.is_empty()
	var delay := both or a[0] == "1"
	var gather := both or a[1] == "1"
	var first := 1 if both else int(a[2])
	var n := 2 if both else int(a[3])
	Settings.PATH = "user://shot_keeper_test.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	Settings.cfg().set_value("match", "computer_shot_delay", delay)
	Settings.cfg().set_value("match", "keeper_gathers", gather)
	OriginalAssets.as_filed = false
	OriginalAssets.select_teams("c26_first_division.tms:North London Red", "c26_first_division.tms:West London Blue")
	var at := int(MatchFlow.speeds()[2])
	OriginalAssets.side_speed = [at, at]
	for i in n:
		got.clear()
		var r := MatchRunner.play(first + i, 1, 0, [0, 0], 1, Callable(), [], _watch, true)
		out.matches += 1
		out.goals += int(r.score[0]) + int(r.score[1])
	print("SHOTS delay %s gathers %s %s" % [delay, gather, JSON.stringify(out)])
	if both:
		var bad := int(out.instant * 20 > out.shots) + int(out.goals == 0) + int(out.shots < 20)
		print("SHOT KEEPER: 3 checks, %d failures" % bad)
		quit(1 if bad else 0)
		return
	quit()


func _watch(m: GoalSimulation, f: MatchFlow) -> void:
	if f.state != MatchFlow.State.PLAY:
		got.clear()
		return
	for k in [m.opposing_keeper, m.v2_keeper]:
		if k.mode in ["normal", "holding_start"] and k.events.has("contact") and not k.events.has("rush_catch"):
			out.loose += 1
			out.held += int(k.events.has("caught"))
	for side in 2:
		var t = m.home_cpu if side == 0 else m.opponents
		for e in t.events:
			var key := side * 11 + int(e.player)
			if e.kind in ["contact", "acquired"]:
				if not got.has(key):
					got.clear()
					got[key] = m.frame
			elif e.kind in ["pass", "kick", "header"]:
				if e.kind == "kick" and String(t.actors[int(e.player) - 1].pending.get("route", "")) in ["action_1be3e", "action_1be48"]:
					out.shots += 1
					out.instant += int(m.frame - int(got.get(key, m.frame)) < 8)
				got.clear()
