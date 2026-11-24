extends SceneTree
## Headless checks. Needs the player's own files, so paths come from the command line:
##   godot --headless --path game --script res://tests/run_tests.gd -- <source_dir> [v1_assets_dir]
## source_dir: folder holding Goal! files (ADF/LHA/ZIP/HDF/WHDLoad folder).
## v1_assets_dir: optional C:\goal!-port\game\assets\original, for pixel-exact
##   comparison against the v1 Python decoders.

var failures := 0
var checks := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("usage: -- <source_dir> [v1_assets_dir]")
		quit(2)
		return
	var source := args[0]
	var v1 := args[1] if args.size() > 1 else ""
	var t0 := Time.get_ticks_msec()

	# Each container type must yield both verified disks on its own.
	var disks := {}
	for entry in _list(source):
		var lower: String = entry.to_lower()
		var imp := GoalImporter.new()
		var t := Time.get_ticks_msec()
		imp.scan_path(entry, 0)
		var label: String = entry.get_file()
		print("  %s -> disks %s (%d ms)" % [label, imp.found.keys(), Time.get_ticks_msec() - t])
		for m in imp.messages:
			print("      ", m)
		if lower.ends_with(".lha") or lower.ends_with(".zip") or lower.ends_with(".hdf") or DirAccess.dir_exists_absolute(entry):
			_check(imp.complete(), "%s yields both disks" % label)
		if lower.ends_with(".adf") and "cr sr" in lower:
			_check(not imp.complete() and imp.messages.size() > 0 and "cracked" in imp.messages[0], "cracked ADF is recognised and rejected")
		for n in imp.found:
			disks[n] = imp.found[n].data

	_check(disks.has(1) and disks.has(2), "both disks found somewhere")
	if not (disks.has(1) and disks.has(2)):
		_finish(t0)
		return
	var d1 := GoalDisk.open(disks[1])
	var d2 := GoalDisk.open(disks[2])
	_check(d1.label == "disk1.dsk" and d1.order.size() == 101, "disk 1 catalogue has 101 files")
	_check(d2.label == "disk2.dsk" and d2.order.size() == 29, "disk 2 catalogue has 29 files")
	_check(d1.entries["master.dex"].length == 161654, "master.dex length 161654")

	# Every ILBM on both disks must decode.
	var ilbms := 0
	for d in [d1, d2]:
		for name in d.order:
			var bytes: PackedByteArray = d.read(name)
			if bytes.slice(0, 4).get_string_from_ascii() == "FORM" and bytes.slice(8, 12).get_string_from_ascii() == "ILBM":
				var img := Ilbm.decode(bytes)
				_check(img.ok(), "ILBM %s decodes (%s)" % [name, img.error])
				ilbms += 1
	print("  decoded %d ILBM files" % ilbms)

	var pitches := 0
	for name in d2.order:
		if name.ends_with(".pit"):
			var pit := PitchMap.decode(d2.read(name))
			_check(pit.ok(), "pitch %s decodes (%s)" % [name, pit.error])
			pitches += 1
			if v1 != "" and pit.ok():
				_compare(pit.to_image(), v1.path_join("pitches/%s.png" % name.get_basename()), "pitch " + name)
	print("  decoded %d pitches" % pitches)

	if v1 != "":
		for s in ["s1a", "s1b", "s2a", "s2b", "s3a", "s3b", "s4a", "s4b", "s5a", "s5b", "s6a", "s6b"]:
			_compare(AmigaSprites.decode_sheet(d2.read(s + ".iff")), v1.path_join(s + ".png"), "sheet " + s)
		for k in ["keeper", "keeperwb"]:
			_compare(AmigaSprites.decode_sheet(d1.read(k + ".iff")), v1.path_join("keeper/%s.png" % k), "sheet " + k)
		for s in ["ball", "shadow"]:
			_compare(AmigaSprites.decode_spr(d1.read(s + ".spr")), v1.path_join(s + ".png"), "sprite " + s)

	_test_data_files(d1, v1)

	# Install/verify round trip through the autoload's storage format.
	var imp := GoalImporter.new()
	imp.found = {1: {"data": disks[1], "sha1": ByteUtil.sha1_hex(disks[1]), "source": "test", "release": "test"},
		2: {"data": disks[2], "sha1": ByteUtil.sha1_hex(disks[2]), "source": "test", "release": "test"}}
	var gd: Node = load("res://scripts/import/game_data.gd").new()
	gd.install(imp)
	_check(gd.ready_to_play() and gd.read("fonts.dat").size() == 5548, "install + reload from user://")
	gd.free()

	# v1 simulation data, read at runtime from the installed master.dex.
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OriginalBinary.MANIFEST))
	for key in manifest.tables:
		var e: Dictionary = manifest.tables[key]
		var got := OriginalBinary.table(key)
		var want := 0
		if e.has("rows"):
			want = e.rows.size()
		elif e.shape == "vec2":
			want = int(e.count) / 2
		elif e.shape.begins_with("rows"):
			want = int(e.count) / int(e.shape.substr(4))
		else:
			want = int(e.count)
		_check(got.size() == want, "table %s loads %d entries" % [key, want])
	var sample := OriginalAssets.sample_team("european.tms", "Aberdeen")
	_check(sample.maximum_speeds.size() == 11 and sample.maximum_speeds[0] == 245 and sample.keeping_skills[0] == 90,
		"sample team built from european.tms (keeper speed 245, keeping 90 as captured)")
	# Pitch physics headers (copied by the original at $9c82): bounce, friction.
	var physics := {}
	for p in ["vnorm1", "vwet1", "vwet2", "vmuddy1", "vwembl1"]:
		var pit := PitchMap.decode(OriginalBinary.file(p + ".pit"))
		physics[p] = [pit.bounce_multiplier, pit.friction_shift]
	_check(physics == {"vnorm1": [45, 2], "vwet1": [45, 2], "vwet2": [33, 3], "vmuddy1": [25, 1], "vwembl1": [50, 2]},
		"pitch physics headers %s" % physics)
	OriginalAssets.select_teams("national.tms:Brazil", "national.tms:England")
	_check(OriginalAssets.side_team(0).name == "Aberdeen" and OriginalAssets.side_team(1).name == "England",
		"unknown team falls back to the default")
	OriginalAssets.select_teams("european.tms:Aberdeen", "english.tms:Arsenal")
	var home_s: Dictionary = OriginalAssets.json("res://assets/original/tactics/sample-team.json")
	var away_s: Dictionary = OriginalAssets.json("res://assets/original/tactics/sample-team-away.json")
	var arsenal := TeamFile.decode(OriginalBinary.file("english.tms"))[0]
	_check(home_s.team == "Aberdeen" and away_s.team == "Arsenal"
		and away_s.maximum_speeds[0] == TeamFile.max_speed(arsenal.lineup()[0].skills[0], 250),
		"each side gets its own team's stats (Arsenal keeper speed %d)" % away_s.maximum_speeds[0])
	OriginalAssets.select_teams("english.tms:Leeds United", "english.tms:Wimbledon")
	var home_t: Dictionary = OriginalAssets.json("res://assets/original/tactics/home-tactic.json")
	var away_t: Dictionary = OriginalAssets.json("res://assets/original/tactics/away-tactic.json")
	var t424 := TacticFile.decode(OriginalBinary.file("4-2-4.tac"))
	var t532 := TacticFile.decode(OriginalBinary.file("5-3-2.tac"))
	_check(home_t.roles[3][5] == [int(t424[3][5].x), int(t424[3][5].y)] and away_t.roles[3][5] == [int(t532[3][5].x), int(t532[3][5].y)],
		"each side plays its team's default tactic (Leeds 4-2-4, Wimbledon 5-3-2)")
	OriginalAssets.select_teams("", "")
	for style in 4:
		var f := GoalFont.build(OriginalBinary.file("fonts.dat"), style)
		var h := 10 if style >= 2 else 8
		var sz := Vector2i(h, 0)
		_check(f != null and f.get_glyph_size(0, sz, 65).x >= 4 and f.get_glyph_uv_rect(0, sz, 97) == f.get_glyph_uv_rect(0, sz, 65)
			and f.get_glyph_advance(0, h, 32).x > 0, "original font %d: glyphs, lowercase mapped to capitals" % style)
	var MatchView: Script = load("res://scripts/match/match_view.gd")
	_check(MatchView.turn_pose(0) == 2 and MatchView.turn_pose(6) == 0 and MatchView.turn_pose(8 + 0 * 8 + 3) == 8 + 2 * 8 + 3
		and MatchView.turn_pose(8 + 7 * 8 + 5) == 8 + 1 * 8 + 5 and MatchView.turn_pose(100) == 100,
		"horizontal view turns standing/running poses by two directions, leaves others")
	var fx := SoundBank.effects()
	_check(fx.size() == 54 and fx[25].sample == 5 and fx[25].period == [226, 226, 4] and fx[6].sample == 3 and fx[9].sample == 4,
		"sound effect records from master.dex (kick, whistle, bounce)")
	_test_team_edits()
	var real_settings := Settings.PATH
	Settings.PATH = "user://settings_test.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reload()
	_check(Settings.get_value("match", "length") == 1 and Settings.get_value("keys", "fire") == [], "settings defaults")
	Settings.set_value("keys", "fire", [KEY_J])
	Settings.set_value("match", "zoom", 1.5)
	Settings.reload()
	_check(Settings.get_value("keys", "fire") == [KEY_J] and is_equal_approx(float(Settings.get_value("match", "zoom")), 1.5), "settings saved and reloaded")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.PATH = real_settings
	Settings.reload()
	_check(MatchFlow.durations() == [3000, 9000, 15000, 30000, 60000] and MatchFlow.speeds() == [150, 200, 250, 300, 320],
		"match lengths and speed options from master.dex")
	var anim := OriginalAssets.keeper_animation()
	_check(anim.tables.high_standing.poses.size() == 24 and anim.carry_offsets.running.size() == 56, "keeper animation tables from master.dex")
	_finish(t0)


func _test_data_files(d1: GoalDisk, v1: String) -> void:
	var total_teams := 0
	var role_anomalies := PackedStringArray()
	for name in d1.order:
		if not name.ends_with(".tms"):
			continue
		var teams := TeamFile.decode(d1.read(name))
		_check(teams.size() > 0, "%s decodes" % name)
		total_teams += teams.size()
		var again := TeamFile.decode(TeamFile.encode(teams))
		_check(TeamFile.describe(again) == TeamFile.describe(teams), "%s encode/decode round trip" % name)
		for t in teams:
			_check(t.name == t.index_name, "%s: index name matches record (%s)" % [name, t.name])
			_check(t.default_tactic < TeamFile.TACTICS.size(), "%s: %s default tactic in range" % [name, t.name])
			_check(t.kit[2] < 6 and t.kit[5] < 6 and t.kit[0] < 16 and t.kit[1] < 16 and t.kit[3] < 16 and t.kit[4] < 16,
				"%s: %s kit codes in range" % [name, t.name])
			if name != "arcade.tms":
				var xi := t.lineup()
				var roles := {}
				for p in xi:
					roles[p.role] = true
				_check(xi.size() == 11, "%s: %s has shirts 1-11" % [name, t.name])
				if roles.size() != 11 or roles.has(0):
					role_anomalies.append(t.name)
	print("  decoded %d teams; XI role anomalies in original data: %s" % [total_teams, role_anomalies])
	# Known quirk of the original data: I.F.C. Nurnberg's shirt-1 keeper has role 0 and
	# the reserve keeper holds role 1.
	_check(role_anomalies == PackedStringArray(["I.F.C. Nurnberg"]), "only the known Nurnberg role quirk")

	# Skill bytes vs the v1 RAM capture of the running original (Aberdeen,
	# runtime order = shirt number, runtime value = byte >> 1).
	if v1 != "":
		var sample: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(v1.path_join("tactics/sample-team.json")))
		var aberdeen: TeamFile.Team = null
		for t in TeamFile.decode(d1.read("european.tms")):
			if t.name == "Aberdeen":
				aberdeen = t
		var xi := aberdeen.lineup()
		# v1's JSON keys predate the recovered names: aerial = aggression (+$184), contact = tackling (+$188).
		var fields := {"stamina_skills": 1, "resilience_skills": 2, "aerial_skills": 3, "shooting_skills": 5, "contact_skills": 6, "keeping_skills": 7}
		for f in fields:
			var got := []
			for p in xi:
				got.append(p.skills[fields[f]] >> 1)
			_check(got == sample[f].map(func(v): return int(v)), "Aberdeen %s match original RAM capture" % f)

		for tac in ["4-2-4", "4-3-3", "4-4-2", "5-3-2"]:
			var roles := TacticFile.decode(d1.read(tac + ".tac"))
			var ref: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(v1.path_join("tactics/%s.json" % tac)))
			var same := roles.size() == 10
			for r in roles.size():
				for i in TacticFile.POINTS:
					var p: Array = ref.roles[r][i]
					if roles[r][i] != Vector2(p[0], p[1]):
						same = false
			_check(same, "tactic %s matches v1 export" % tac)

	var pal := Kits.palette(d1.read("master.dex"))
	_check(pal.size() == 16 and pal[9].colour == Kits.ocs(0xb20) and pal[4].colour == Kits.ocs(0xeee) and pal[15].group == 8,
		"kit palette read from master.dex")
	_check(Kits.icon(d1.read("kit4ico.iff"), Color.RED, Color.WHITE) != null, "kit icon recolours")
	_check(TeamFile.max_speed(0, 250) == 125 and TeamFile.max_speed(200, 400) == 360 and TeamFile.max_speed(0, 100) == 120, "max speed clamps")

	var sections := ""
	for lang in ["eng", "fre", "ger", "ita", "spa", "nor"]:
		var gt := GameText.decode(d1.read("text." + lang))
		_check(gt.sections.has("MainMenu") and gt.sections["MainMenu"].size() == 8, "text.%s has an 8-item main menu" % lang)
		var names := ",".join(gt.order)
		if sections == "":
			sections = names
		_check(names == sections, "text.%s has the same sections as English" % lang)


func _test_team_edits() -> void:
	var real := Teams.EDITS
	Teams.EDITS = "user://packs_test/edits.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Teams.EDITS))
	Teams.reload()
	var orig := Teams.original("english.tms")[0]
	var edited := Teams.load_file("english.tms")[0]
	edited.name = "Gunners"
	edited.kit[0] = 1
	edited.players[2].skills[0] = 200
	Teams.save_team("english.tms", orig, edited)
	Teams.reload()
	var stored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Teams.EDITS))
	var entry: Dictionary = stored.teams["english.tms:Arsenal"]
	_check(entry.keys().size() == 3 and entry.players.keys() == ["2"] and entry.players["2"].keys() == ["skills"],
		"edits store only changed fields %s" % entry)
	var again := Teams.find("english.tms:Arsenal")
	_check(again.name == "Gunners" and again.kit[0] == 1 and again.players[2].skills[0] == 200 and again.players[3].skills == orig.players[3].skills,
		"edits applied on load, found by original name")
	_check(Teams.find("english.tms:Gunners") != null, "edited team found by new name")
	again.players[0].shirt = 2
	_check(Teams.validate(again).size() > 0 and Teams.validate(orig).is_empty(), "squad validation flags a duplicate shirt")
	var exported := TeamFile.decode(TeamFile.encode(Teams.load_file("english.tms")))
	_check(exported[0].name == "Gunners" and exported.size() == 28, "export to original .tms format keeps edits")
	Teams.save_team("english.tms", orig, Teams.original("english.tms")[0])
	Teams.reload()
	_check(not JSON.parse_string(FileAccess.get_file_as_string(Teams.EDITS)).teams.has("english.tms:Arsenal"), "revert removes the team's edits")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Teams.EDITS))
	Teams.EDITS = real
	Teams.reload()


func _list(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir)
	for f in d.get_files():
		out.append(dir.path_join(f))
	for s in d.get_directories():
		out.append(dir.path_join(s))
	return out


func _compare(img: Image, png: String, label: String) -> void:
	if img == null:
		_check(false, label + " decoded")
		return
	var ref := Image.load_from_file(png)
	if ref == null:
		_check(false, label + ": missing reference " + png)
		return
	ref.convert(img.get_format())
	if ref.get_size() != img.get_size():
		_check(false, "%s size %s vs v1 %s" % [label, img.get_size(), ref.get_size()])
		return
	var a := img.get_data()
	var b := ref.get_data()
	var diff := 0
	var step := 4 if img.get_format() == Image.FORMAT_RGBA8 else 3
	for i in range(0, a.size(), step):
		for c in step:
			# Fully transparent pixels may carry any colour.
			if step == 4 and a[i + 3] == 0 and b[i + 3] == 0:
				break
			if a[i + c] != b[i + c]:
				diff += 1
				break
	_check(diff == 0, "%s matches v1 pixel-for-pixel (%d differing)" % [label, diff])


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)


func _finish(t0: int) -> void:
	print("%d checks, %d failures (%d ms)" % [checks, failures, Time.get_ticks_msec() - t0])
	quit(1 if failures else 0)
