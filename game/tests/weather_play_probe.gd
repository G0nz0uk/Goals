extends Node
## The ball goes with the weather (owner, 23 Dec: "I've yet to see the weather change during a game so wet to dry or dry to wet"): in a real
## match a shower makes the pitch play wet, and it dries again; a wet one dries once the rain stops. Needs the disks' files:
##   godot --headless --path game res://tests/weather_play_probe.tscn -- --pitch-effects
var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
	print("  %s %s" % ["ok" if ok else "FAIL", what])


func _ready() -> void:
	Settings.PATH = "user://weather_test_settings.cfg"
	Settings.reread()
	for on in [true, false]:
		Settings.set_value("match", "weather_pitch", on)
		for surface in ["norm", "wet", "muddy"]:
			OriginalAssets.pitch_surface = surface
			var m = load("res://scenes/match.tscn").instantiate()
			add_child(m)
			for i in 3:
				await get_tree().physics_frame
			var seed := 0
			while seed < 200 and not (m._weather.changes() and (surface != "norm" or float(m._weather._change.to) < 0.7)):
				seed += 1
				m._weather.setup(surface, true, true, seed, true)
			var from := float(m._weather._change.from)
			var to := float(m._weather._change.to)
			var got := []
			for at in [0.0, (from + to) / 2.0 if to > 0.0 else 1.0, 1.0]:
				m._weather_at = at
				m._apply_pitch()
				got.append([m.model.ball_motion.bounce_multiplier, m.model.ball_motion.friction_shift])
			print("  %s, option %s, change %s: %s" % [surface, on, m._weather._change, got])
			if surface == "norm":
				check(got[0] != [38, 3] and got[2] == got[0] and (got[1] == [38, 3]) == on, "a dry pitch, a shower%s, dry again" % (" soaks it" if on else " and no difference"))
			elif surface == "wet":
				check(got[0] == [38, 3] and (got[2] != [38, 3]) == on, "a wet pitch %s" % ("dries" if on else "stays wet"))
			else:
				check(got[0] == got[1] and got[1] == got[2], "mud stays mud")
			m.queue_free()
			await get_tree().process_frame
	print("WEATHER PLAY: %d failures" % failures)
	get_tree().quit(1 if failures else 0)
