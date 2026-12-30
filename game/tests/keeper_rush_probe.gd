extends SceneTree
## Keepers coming out (option match/keeper_rush; the owner, 13 Dec): whole computer v computer
## matches with it on and off, counting the updates a keeper spends coming out, the goals and
## the shots saved.
##   godot --headless --path game --script res://tests/keeper_rush_probe.gd -- [matches]
var _rush := 0
var _spells := 0
var _was := false
var _dives := 0
var _grabs := 0
var _clears := 0

func _init() -> void:
	var n := int(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 4
	OriginalAssets.as_filed = true
	OriginalAssets.select_teams("english.tms:Arsenal", "english.tms:Leeds United")
	var was = Settings.get_value("match", "keeper_rush")
	for on in [false, true]:
		Settings.cfg().set_value("match", "keeper_rush", on)   # not saved: this run only
		_rush = 0
		_spells = 0
		_dives = 0
		_grabs = 0
		_clears = 0
		var goals := 0
		var saves := 0
		for i in n:
			var r := MatchRunner.play(200 + i, 3000, 0, [0, 0], 1, Callable(), [], _watch, true)
			goals += int(r.score[0]) + int(r.score[1])
			saves += int(r.report.saves[0]) + int(r.report.saves[1]) if r.has("report") else 0
		print("RUSH %s: %d matches, goals %d, saves %d, keepers came out %d times (%d updates), dived at feet %d, caught it out %d, kicked clear outside the box %d" % ["on " if on else "off", n, goals, saves, _spells, _rush, _dives, _grabs, _clears])
	Settings.cfg().set_value("match", "keeper_rush", was)
	quit()

var _told := false
func _watch(m: GoalSimulation, _f: MatchFlow) -> void:
	if not _told:
		_told = true
		print("KEEPER SKILLS: top %d, bottom %d" % [m.opposing_keeper.skill, m.v2_keeper.skill])
	for k in [m.opposing_keeper, m.v2_keeper]:
		if k.events.has("rush_clear"):
			_clears += 1
		if k.events.has("rush_dive"):
			_dives += 1
		if k.events.has("rush") and k.events.has("caught"):
			_grabs += 1
	var now := m.opposing_keeper.events.has("rush") or m.v2_keeper.events.has("rush")
	if now:
		_rush += 1
		if not _was:
			_spells += 1
	_was = now
