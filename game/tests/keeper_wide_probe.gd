extends SceneTree
## 22 Dec, match/keeper_wide: a loose ball in his box that the keeper can't hold goes to the side of the goal, never into it; and what
## follows in whole computer matches: loose balls knocked out, then within 2 seconds a goal or a shot by the other side.
##   godot --headless --path game --script res://tests/keeper_wide_probe.gd [-- <wide 0|1> <first seed> <matches>]
const Keeper = preload("res://scripts/original_keeper_actor.gd")
var open := []
var got := {"out": 0, "goal": 0, "their_shot": 0}


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty():
		_check()
		return
	Settings.PATH = "user://keeper_wide_test.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	Settings.cfg().set_value("match", "keeper_wide", a[0] == "1")
	OriginalAssets.as_filed = false
	OriginalAssets.select_teams("c26_first_division.tms:North London Red", "c26_first_division.tms:West London Blue")
	var at := int(MatchFlow.speeds()[2])
	OriginalAssets.side_speed = [at, at]
	for i in int(a[2]):
		open = []
		var r := MatchRunner.play(int(a[1]) + i, 1, 0, [0, 0], 1, Callable(), [], _see, true)
		print("WIDE %s %d %d %s" % [a[0], i, int(r.score[0]) + int(r.score[1]), JSON.stringify(got)])
	quit()


func _check() -> void:
	var checks := 0
	var bad := 0
	for on in [false, true]:
		Keeper.wide = on
		for side in 2:
			for x in range(300, 620, 20):
				for near in [6, 30, 90]:
					var k = Keeper.new()
					k.side = side
					var ball := OriginalBallMotion.new()
					ball.position_fixed = Vector2i(x << 16, (near if side == 0 else 1391 - near) << 16)
					var was := Vector2i(1000, -70000 if side == 0 else 70000)
					ball.velocity_fixed = was
					k.events = ["contact", "deflected"]
					k._push_wide(ball)
					checks += 1
					if not on:
						bad += int(ball.velocity_fixed != was)
						continue
					var across := signi(ball.velocity_fixed.x) == (1 if x >= 456 else -1)
					var out := signi(ball.velocity_fixed.y) == (1 if side == 0 else -1)
					bad += int(not across or not out or ball.vertical_velocity_fixed <= 0)
	Keeper.wide = false
	print("KEEPER WIDE: %d checks, %d failures" % [checks, bad])
	quit(1 if bad else 0)


func _see(m: GoalSimulation, f: MatchFlow) -> void:
	if f.state == MatchFlow.State.GOAL and not open.is_empty():
		got.goal += 1
		open = []
	elif f.state != MatchFlow.State.PLAY:
		open = []
		return
	for k in [m.opposing_keeper, m.v2_keeper]:
		if k.mode == "normal" and k.events.has("deflected") and open.is_empty():
			got.out += 1
			open = [m.frame, 0 if k == m.v2_keeper else 1]
	if not open.is_empty():
		if m.frame - int(open[0]) > 100:
			open = []
			return
		var t = m.opponents if open[1] == 0 else m.home_cpu
		for e in t.events:
			if e.kind == "kick" and String(t.actors[int(e.player) - 1].pending.get("route", "")) in ["action_1be3e", "action_1be48"]:
				got.their_shot += 1
				open = []
				return
