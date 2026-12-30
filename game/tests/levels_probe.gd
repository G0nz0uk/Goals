extends SceneTree
## A competition's own computer and keeper level (28 Dec; MatchLevels): kept in its save, used in its matches only.
##   godot --headless --path game --script res://tests/levels_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func _init() -> void:
	Settings.PATH = "user://test_levels_settings.cfg"
	Settings.reread()
	Settings.cfg().set_value("match", "computer_level", 1)
	Settings.cfg().set_value("match", "keeper_level", 2)
	check(MatchLevels.resolve([-1, -1]) == [1, 2] and MatchLevels.resolve([0, -1]) == [0, 2] and MatchLevels.resolve([2, 0]) == [2, 0], "its own levels, Options' where it has none")
	for made in [Cup.new(), League.new(), Tournament.new()]:
		var what: String = made.get_script().get_global_name()
		made.levels = [0, 2]
		var d: Dictionary = JSON.parse_string(JSON.stringify(made.to_dict()))
		check(made.get_script().from_dict(d).levels == [0, 2], "%s: saved and loaded" % what)
		d.erase("levels")
		check(made.get_script().from_dict(d).levels == [-1, -1], "%s: an older save follows Options" % what)
	var c := C26Career.new()
	c.season = C26Season.new()
	c.levels = [2, 0]
	var cd: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	check(C26Career.from_dict(cd).levels == [2, 0], "career: saved and loaded")
	cd.erase("levels")
	check(C26Career.from_dict(cd).levels == [-1, -1], "career: an older save follows Options")
	# In the match: the competition being played, and a single match as Options say.
	check(MatchLevels.for_match() == [1, 2], "a single match: Options")
	var file := Cup.CURRENT
	Cup.CURRENT = "user://test_levels_cup.json"
	var cup := Cup.new()
	cup.levels = [0, 0]
	cup.save()
	OriginalAssets.cup_match = [0, 0, 0]
	check(MatchLevels.for_match() == [0, 0], "a cup match: the cup's")
	OriginalAssets.cup_match = []
	check(MatchLevels.for_match() == [1, 2], "and Options again after it")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Cup.CURRENT))
	Cup.CURRENT = file
	var s := {"difficulty": 0, "keeper_level": 0}
	MatchLevels.follow(s, [1, 1])
	check(s.difficulty == 0 and s.keeper_level == 2, "a level changed on the way through Options is taken over, the other kept")
	check(MatchLevels.harder(2) == 1 and MatchLevels.harder(1) == 0 and MatchLevels.harder(0) == 2, "a press: easy, medium, hard, easy")
	print("LEVELS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
