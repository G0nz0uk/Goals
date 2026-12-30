extends SceneTree
## The new crowd recordings (18 Dec): "current" is as it was; "mixed" adds the new clips to the ones
## before by the ground's size, an "ooh" for every near miss (alone or with applause), jeers at three behind.
##   godot --headless --path game --script res://tests/crowd_new_probe.gd
var checks := 0
var failures := 0

func check(ok: bool, what: String) -> void:
	checks += 1
	failures += int(not ok)
	print("  %s %s" % ["ok  " if ok else "FAIL", what])

func _initialize() -> void:
	Settings.PATH = "user://crowd_new_test.cfg"
	if FileAccess.file_exists(Settings.PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	check(str(Settings.get_value("match", "crowd_recordings")) == "mixed", "mixed is the default")
	Settings.set_value("match", "crowd_style", "stadium")
	for way in [["current", 1.0], ["mixed", 1.0], ["mixed", 0.5]]:
		Settings.set_value("match", "crowd_recordings", way[0])
		var c = load("res://scripts/audio/crowd_atmosphere.gd").new()
		c.crowd_size = way[1]
		root.add_child(c)
		await process_frame
		if c._rec == null:
			print("  no recordings here: skipped")
			break
		var names := {}
		for kind in c._rec._clips:
			names[kind] = c._rec._clips[kind].map(func(s): return String(s.resource_path).trim_prefix("res://audio/"))
		print("  %s, size %.1f: %s" % [way[0], way[1], names])
		check(not str(names.get("boo", "")).contains("boo_1") and (way[0] == "current" or names.boo.size() == 3), "a foul has its own three, not boo_1")
		for s in c._rec._clips.get("goal", []):
			if String(s.resource_path).ends_with("goal_1.ogg") and "audio/crowd/" in String(s.resource_path):
				check(c._rec._skip[s] == 2.0, "goal_1 starts at 2 s")
		var fresh := str(names).count("crowd_new/")
		if way[0] == "current":
			check(fresh == 0 and not names.has("jeer"), "current: none of the new clips")
		elif not c._rec.new_there():
			print("  no new recordings here: skipped")
			break
		else:
			check(fresh > 3 and not str(names).contains("crowd/bed_") and (str(names.bed) == '["crowd_new/bed_small_long_1.ogg", "crowd_new/bed_small_long_2.ogg"]' if way[1] < 0.6 else names.bed.size() == 2 and str(names.bed).count("bed_big_long") == 2), "mixed: each size of ground has its own two long backgrounds")
			check((str(names.goal) == '["crowd_new/goal_small_clap_1.ogg", "crowd_new/goal_small_clap_2.ogg"]' and not names.has("cheer") and names.applause.size() == 2 and not str(names.applause).contains("applause_2") and not str(names).contains("crowd/goal_2") if way[1] < 0.6 else str(names.goal) == '["crowd_new/goal_big_3.ogg"]'), "mixed: each size of ground has its own goal, and no sharp claps at a small one")
			check(names.get("buildup", []).size() == (2 if way[1] < 0.6 else 3) and not str(names).contains("buildup_big_2") and not str(names).contains("cheer_big") and names.chant.size() == (6 if way[1] < 0.6 else 8), "mixed: the songs are still there, and the build-ups at a big ground")
		SoundBank.played.clear()
		c.tick(Vector2(456, 700), MatchFlow.State.KICK_OFF, [0, 0], true)
		c.tick(Vector2(456, 20), MatchFlow.State.PLAY, [0, 0], true, [0, 0], [["near_miss", false]])
		var ooh: int = SoundBank.played.get("crowd rec:oooh", 0)
		for t in 60:
			c.tick(Vector2(456, 700), MatchFlow.State.PLAY, [0, 0], true)
		if way[0] == "mixed":
			check(ooh == 1, "mixed: a near miss has the ooh")
			var alone := 0
			for n in 200:
				c.tick(Vector2(456, 20), MatchFlow.State.PLAY, [0, 0], true, [0, 0], [["near_miss", false]])
				alone += int(c._alone)
			if way[1] < 0.6:
				c.tick(Vector2(456, 20), MatchFlow.State.PLAY, [0, 0], true, [1, 0], [["shot_held"]])
				c.tick(Vector2(456, 20), MatchFlow.State.CORNER, [0, 0], true, [1, 0], [["post"]])
				c.tick(Vector2(456, 20), MatchFlow.State.GOAL, [1, 0], true)
				for t in 600:
					c.tick(Vector2(456, 700), MatchFlow.State.GOAL, [1, 0], true)
				var heard := SoundBank.played.keys().filter(func(k): return "nearclap" in k or k.begins_with("crowd:") or k == "crowd rec:cheer")
				check(alone == 200 and heard.is_empty() and c._noise.volume == 0.0, "a small ground: no made-up or disks' clapping, cheering or songs at a near miss, save, post or goal (%s)" % [heard])
				var all_on_bus: bool = c._rec.get_children().all(func(p): return p.bus == "Crowd")
				for t in 450:
					c.tick(Vector2(456, 700), MatchFlow.State.PLAY, [1, 0], true)
				check(SoundBank.played.get("crowd rec:applause", 0) == 1, "a small ground: applause for the save alone")
				# The fans clap with it (owner, 19 Dec), and stop as it ends.
				c._heard.length = 0.0
				for i in 60: c._clap_along()
				check(c.clapping == [0.0, 0.0], "no applause heard: nobody clapping along")
				c._hear_applause(4.0, 0.7)
				var most := 0.0
				for i in int(4.5 * c.TICKS):
					c._clap_along()
					most = maxf(most, c.clapping[0])
					if i == int(0.5 * c.TICKS): check(c.clapping[0] > 0.7 and c.clapping[1] > 0.4, "half a second into the applause most are clapping %s" % [c.clapping])
				check(most <= 0.9 and c.clapping == [0.0, 0.0], "and none once it is over")
				check(SoundBank.played.get("crowd rec:chant", 0) >= 1, "a small ground: a song after its goal")
				check(SoundBank.played.get("crowd rec:stir", 0) >= 1, "a small ground: a swell of chatter now and then")
				check(all_on_bus, "every recording starts on the crowd's own bus")
				c._last_score = [0, 0]
			else:
				check(alone > 90 and alone < 150, "mixed: sometimes alone, sometimes with applause (%d of 200 alone)" % alone)
		for t in 200:
			c.tick(Vector2(456, 700), MatchFlow.State.PLAY, [0, 2], true)
		check(SoundBank.played.get("crowd rec:jeer", 0) == 0, "no jeers at two behind")
		for t in 200:
			c.tick(Vector2(456, 700), MatchFlow.State.PLAY, [0, 3], true)
		check(SoundBank.played.get("crowd rec:jeer", 0) == (1 if way[0] == "mixed" else 0), "jeers at three behind: only when mixed")
		# Half-time: the players clapped off, then much quieter until the second half.
		var bus := AudioServer.get_bus_index("Crowd")
		var before := AudioServer.get_bus_volume_db(bus)
		var claps: int = SoundBank.played.get("crowd rec:applause", 0)
		for t in 150:
			c.tick(Vector2(456, 700), MatchFlow.State.HALF_TIME, [1, 0], true)
		var clapped: int = SoundBank.played.get("crowd rec:applause", 0) - claps
		check(is_equal_approx(AudioServer.get_bus_volume_db(bus), before) and (clapped == 1 or way[0] == "current"), "half-time: clapped off at full volume (%d)" % clapped)
		for t in 170:
			c.tick(Vector2(456, 700), MatchFlow.State.HALF_TIME, [1, 0], true)
		check(absf(AudioServer.get_bus_volume_db(bus) - (before - c.HUSH_DB)) < 0.01, "half-time: much quieter by the page (%.1f to %.1f dB)" % [before, AudioServer.get_bus_volume_db(bus)])
		claps = SoundBank.played.get("crowd rec:applause", 0)
		for t in 1000:
			c.tick(Vector2(456, 700), MatchFlow.State.HALF_TIME, [1, 0], true)
		check(SoundBank.played.get("crowd rec:applause", 0) == claps, "half-time: no more clapping behind the page")
		for t in 110:
			c.tick(Vector2(456, 700), MatchFlow.State.WALK_OUT, [1, 0], true)
		check(is_equal_approx(AudioServer.get_bus_volume_db(bus), before), "and back for the second half")
		c.free()
	_village()
	_grounds()
	print("CROWD NEW: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


## A non-league ground (owner, 19 Dec): the park, chatter and applause; nothing from a big crowd whatever happens.
func _village() -> void:
	if not ResourceLoader.exists("res://audio/crowd_new/bed_park_1.ogg"):
		return
	Settings.set_value("match", "crowd_recordings", "mixed")
	var c = load("res://scripts/audio/crowd_atmosphere.gd").new()
	c.crowd_size = 0.3
	c.village = true
	root.add_child(c)
	SoundBank.played.clear()
	c.tick(Vector2(456, 700), MatchFlow.State.KICK_OFF, [0, 0], true)
	for e in [["near_miss", false], ["post"], ["wide"], ["save"], ["foul", 1], ["foul", 0]]:
		c._last_save_at = -9999
		c.tick(Vector2(456, 20), MatchFlow.State.PLAY, [0, 0], true, [0, 0], [e])
	c.tick(Vector2(456, 20), MatchFlow.State.GOAL, [1, 0], true)
	for t in 5000:
		c.tick(Vector2(456, 700), MatchFlow.State.PLAY, [1, 4] if t > 2500 else [1, 0], true)
	var clips := SoundBank.played.keys().filter(func(k): return k.begins_with("clip "))
	check(clips.all(func(k): return "park" in k or "small" in k or "applause" in k or k == "clip oooh_2"), "non-league: the park, chatter, applause and its own goal alone %s" % [clips])
	check(SoundBank.played.get("crowd rec:stir", 0) >= 3 and SoundBank.played.get("crowd rec:applause", 0) >= 1 and SoundBank.played.get("crowd rec:goal", 0) >= 1, "and each of them heard")
	check(not SoundBank.played.keys().any(func(k): return k.begins_with("crowd:")) and c._noise.volume == 0.0, "nothing from the disks or made up")
	c.free()


## Real fixtures: which sounds each ground gets, and a home goal there.
func _grounds() -> void:
	if not preload("res://scripts/audio/recorded_crowd.gd").new_there():
		return
	Settings.set_value("match", "crowd_recordings", "mixed")
	OriginalAssets.as_filed = false
	for way in [["c26_fourth_division.tms:Sussex Red", "c26_fourth_division.tms:North London Amber", true], ["c26_third_division.tms:Hertford Red", "c26_third_division.tms:Buckingham Blue", true], ["c26_first_division.tms:North London Red", "c26_first_division.tms:West London Blue", false]]:
		OriginalAssets.select_teams(way[0], way[1])
		var gate := int(Stadiums.crowd(OriginalAssets.side_team(0), OriginalAssets.side_team(1)).attendance)
		var c = load("res://scripts/audio/crowd_atmosphere.gd").new()
		c.crowd_size = c.people_size(gate)
		root.add_child(c)
		c.tick(Vector2(456, 700), MatchFlow.State.KICK_OFF, [0, 0], true)
		c.tick(Vector2(456, 20), MatchFlow.State.GOAL, [1, 0], true)
		var goal := ""
		for s in c._rec._shots:
			if s.kind == "goal":
				goal = String(s.player.stream.resource_path).get_file()
		check(c.small_ground() == way[2], "a small ground only where it is one")
		print("  %s: %d people, size %.2f, %.1f dB, home goal %s" % [way[0], gate, c.crowd_size, c.size_db(c.crowd_size), goal])
		check((goal.begins_with("goal_small_clap")) == way[2], "%s: the right ground's goal" % String(way[0]).get_slice(":", 1))
		c.free()
