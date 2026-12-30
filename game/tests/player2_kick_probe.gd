extends SceneTree
## Player 2's fire (two players on one computer, or the computer that joins a LAN friendly). The owner, 22 Dec: "the ball stuck to
## the players feet on the steam deck". A made-up player 2 dribbles and taps fire while he has the ball: how many taps kick it?
##   godot --headless --path game --script res://tests/player2_kick_probe.gd
## --off: without the kept tap (GoalSimulation.v2_tap_buffer_on), as it was: about 3 in 10.
## Prints "PLAYER 2 KICKS: n checks, m failures".

const WAIT := 16       # updates a tap may take to send the ball away

var checks := 0
var failures := 0
var taps := 0
var kicked := 0
var tap_at := -1
var hold := 0
var on_ball := 0
var model = null


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)


func _at_feet(team) -> bool:
	var a = team.actors[team.owner - 1]
	return a.receive_countdown <= 0 and a.movement.position_pixels().distance_to(model.ball) < 45.0


func _hand(n: int) -> Dictionary:
	var dir := (n / 40 * 5 + 4) % 8
	var fire := false
	if model != null:
		var team = model.opponents
		if tap_at >= 0:
			for e in team.events:
				if String(e.kind) in ["kick", "pass", "ground_shot"]:
					kicked += 1
					tap_at = -1
					break
			if tap_at >= 0 and n - tap_at > WAIT:
				tap_at = -1
			elif tap_at >= 0 and team.owner < 0:
				taps -= 1   # lost it before he could: says nothing
				tap_at = -1
		on_ball = on_ball + 1 if team.owner > 0 and team.owner == team.controlled else 0
		if hold > 0:
			hold -= 1
			fire = true
		elif tap_at < 0 and on_ball > 15 and _at_feet(team) and (n * 7919) % 13 == 0:
			tap_at = n
			taps += 1
			hold = 2
			fire = true
	return {"dir": dir, "fire": fire}


func _init() -> void:
	for s in 4:
		model = null
		tap_at = -1
		on_ball = 0
		MatchRunner.play(100 + s, 2, 0, [0, 0], 1, _hand, [], func(m, _f):
			model = m
			m.v2_tap_buffer_on = not "--off" in OS.get_cmdline_user_args(), true)
	print("taps %d, kicked %d" % [taps, kicked])
	check(taps >= 30, "enough taps: %d" % taps)
	check(kicked >= taps * 0.9, "a tap on the ball kicks it: %d of %d" % [kicked, taps])
	print("PLAYER 2 KICKS: %d checks, %d failures" % [checks, failures])
	quit()
