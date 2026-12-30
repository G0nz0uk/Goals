extends SceneTree
## A slide whose man control has left (a pass on its way to another when he slid) still ends (29 Dec, the owner: "pressing the through
## ball lots and the player went 100 mph running around the screen"): he was run as a team-mate too, at up to twice his speed, without end.
##   godot --headless --path game --script res://tests/slide_ends_probe.gd
func _init() -> void:
	OriginalAssets.as_filed = false
	OriginalAssets.select_teams("c26_first_division.tms:North London Red", "c26_first_division.tms:West London Blue")
	var failures := 0
	for s in 5:
		var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		m.opponents_enabled = false
		m.v2_release_fire = true
		m.v2_slide.enabled = true
		var me: int = m.controlled_index
		var mate := (me + 1 + s) % 10
		for t in 30: m.tick(Vector2.UP, false)
		m.v2_slide.movement = m.movement
		m.v2_slide.aerial.begin(m.movement)
		m.controlled_index = mate
		m.movement = m.players[mate]
		m.ball_motion.position_fixed = m.movement.fixed_position + Vector2i(0, -300 * 65536)
		var lasted := 0
		for t in 200:
			m.tick(Vector2.ZERO, false)
			lasted += int(m.v2_slide.active())
		if lasted > 60:
			failures += 1
			print("FAIL the slide went on for %d updates" % lasted)
	print("SLIDE ENDS: %d failures" % failures)
	quit(1 if failures else 0)
