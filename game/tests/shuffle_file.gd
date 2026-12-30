extends SceneTree
## Shuffles the options in a copy of the player's folder (shuffle_settings.gd), for tests that start the game itself: -- <seed>
func _init() -> void:
	if ProjectSettings.globalize_path("user://").contains("goals-soak"):
		var r := RandomNumberGenerator.new()
		r.seed = hash(OS.get_cmdline_user_args()[0])
		print("settings: ", preload("res://tests/shuffle_settings.gd").shuffle(r))
	quit()
