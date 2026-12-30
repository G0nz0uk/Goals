extends SceneTree
## Headless checks. Needs the player's own files, so paths come from the command line:
##   godot --headless --path game --script res://tests/run_tests.gd -- <source_dir> [v1_assets_dir]
## source_dir: folder holding Goal! files (ADF/LHA/ZIP/HDF/WHDLoad folder).
## v1_assets_dir: optional C:\goal!-port\game\assets\original, for pixel-exact
##   comparison against the v1 Python decoders.

var failures := 0
var checks := 0
var pitch_pictures := {}


func _init() -> void:
	# Never the player's own options (18 Dec: this test wrote best_eleven into them).
	Settings.PATH = "user://run_tests_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	OriginalAssets.level_style = "original"   # the captures were made at the original's speeds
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
			if pit.ok() and name in ["vnorm1.pit", "hnorm1.pit", "vmuddy1.pit"]:
				pitch_pictures[name] = pit.to_image()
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

	# Menu pointer: 16 rolling-ball frames in master.dex, each a 16x16 ball (mostly opaque).
	var master_payload := d1.read("master.dex").slice(OriginalBinary.PAYLOAD_OFFSET)
	var ptr_offset := AmigaSprites.POINTER_ADDRESS - OriginalBinary.BASE
	var ptr := AmigaSprites.decode_pointer(master_payload, ptr_offset)
	_check(ptr != null and ptr.get_size() == Vector2i(256, 16), "menu pointer decodes to 16 frames")
	if ptr:
		var frames_ok := true
		for f in AmigaSprites.POINTER_FRAMES:
			if ByteUtil.be32(master_payload, ptr_offset + f * 0x48) != 0:
				frames_ok = false
			var opaque := 0
			for y in 16:
				for x in 16:
					if ptr.get_pixel(f * 16 + x, y).a > 0.5:
						opaque += 1
			if opaque < 150:
				frames_ok = false
		_check(frames_ok, "menu pointer frames are whole balls with empty control words")

	# Goal celebrations (SPS A5-$40cc/-$406c/-$400c): first and last frames of each facing.
	var celeb_ok: bool = MatchFlow.celebration_frame(0, 0, 0) == [236, Vector2i(8, 21)] \
		and MatchFlow.celebration_frame(0, 4, 0x7ff) == [241, Vector2i(8, 21)] \
		and MatchFlow.celebration_frame(1, 2, 0x100) == [247, Vector2i(8, 19)] \
		and MatchFlow.celebration_frame(2, 0, 0x300) == [270, Vector2i(8, 24)]
	_check(celeb_ok, "goal celebration poses and anchors")

	# v2 looks: stable per name, hair found in most frames, gloves change only skin pixels.
	_check(Looks.look_for("0:Aberdeen:E.JESS") == Looks.look_for("0:Aberdeen:E.JESS"), "player look is stable per name")
	var sheet := AmigaSprites.decode_sheet(d2.read("s1a.iff"))
	if sheet:
		var hair := Looks.hair_mask(sheet)
		var hair_px := 0
		for b in hair:
			hair_px += b
		_check(hair_px > 1500, "hair found in the player sheet (%d pixels)" % hair_px)
		# Eyes: the camera-facing frame (cell 4) has two one-pixel eyes at (5,4) and (7,4); the
		# right one touches the hair, so it must come out of the hair mask.
		var eyes := Looks.eye_mask(sheet)
		var w := sheet.get_width()
		var hair2 := Looks.hair_mask(sheet, eyes)
		_check(eyes[4 * w + 69] == 1 and eyes[4 * w + 71] == 1 and hair2[4 * w + 71] == 0 and hair[4 * w + 71] == 1,
			"eyes found in the face and kept out of the hair")
		var lk := Looks.look_for("0:Aberdeen:E.JESS")
		var shut := 0
		for f in 1000:
			shut += int(Looks.blinking(lk, f))
		_check(shut >= 30 and shut <= 70, "blinks: eyes shut %d of 1000 updates" % shut)
	var kp := AmigaSprites.decode_sheet(d1.read("keeper.iff"))
	if kp:
		var gl := Looks.gloves(kp, Looks.KEEP_SKIN["keeper"])
		# Lying-flat dive hand (cell 90), forward-dive hands (cell 92) white; cell 92's face and
		# the front-facing face of cell 127 (eyes in it) stay skin.
		var white_at := func(p: Vector2i) -> bool: return gl.get_pixelv(p).is_equal_approx(Looks.GLOVE)
		_check(white_at.call(Vector2i(160 + 9, 96 + 4)) and white_at.call(Vector2i(192 + 7, 96 + 5))
			and not white_at.call(Vector2i(203, 103)) and not white_at.call(Vector2i(112 + 2, 144 + 5))
			and not white_at.call(Vector2i(130, 159)) and not white_at.call(Vector2i(184, 158)),
			"keeper gloves: dive hands white, faces and crouching knees kept")
		var changed := 0
		var bad := 0
		for y in kp.get_height():
			for x in kp.get_width():
				if kp.get_pixel(x, y) != gl.get_pixel(x, y):
					changed += 1
					if not kp.get_pixel(x, y).is_equal_approx(Looks.SKIN):
						bad += 1
		_check(changed > 50 and bad == 0, "keeper gloves recolour only hand pixels (%d)" % changed)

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
	var best_was = Settings.get_value("match", "best_eleven")
	Settings.set_value("match", "best_eleven", false)   # the original's own line-ups and tactics
	OriginalAssets.select_teams("english.tms:Leeds United", "english.tms:Wimbledon")
	var home_t: Dictionary = OriginalAssets.json("res://assets/original/tactics/home-tactic.json")
	var away_t: Dictionary = OriginalAssets.json("res://assets/original/tactics/away-tactic.json")
	var t424 := TacticFile.decode(OriginalBinary.file("4-2-4.tac"))
	var t532 := TacticFile.decode(OriginalBinary.file("5-3-2.tac"))
	_check(home_t.roles[3][5] == [int(t424[3][5].x), int(t424[3][5].y)] and away_t.roles[3][5] == [int(t532[3][5].x), int(t532[3][5].y)],
		"each side plays its team's default tactic (Leeds 4-2-4, Wimbledon 5-3-2)")
	# v2 option match/best_eleven (BestLineup): the best keeper in goal, nobody on the bench
	# better than a starter of his own line, and a tactic of the four.
	Settings.set_value("match", "best_eleven", true)
	OriginalAssets.select_teams("english.tms:Leeds United", "english.tms:Wimbledon")
	var bl := OriginalAssets.side_team(0)
	var bl_ok := bl != Teams.find("english.tms:Leeds United") and bl.default_tactic in range(4)
	var bl_xi := bl.lineup()
	for p in bl.players:
		if p.shirt > 11:
			for q in bl_xi:
				if BestLineup.line_of(q) == BestLineup.line_of(p) and PlayerRating.of(p) > PlayerRating.of(q) + BestLineup.OUT_ONE:
					bl_ok = false
	_check(bl_ok and bl_xi.size() == 11 and bl_xi[0].position == 0, "best eleven: the best players start, in one of the four tactics (Leeds %s)" % TeamFile.TACTICS[bl.default_tactic])
	Settings.set_value("match", "best_eleven", best_was)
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
	var header: Script = load("res://scripts/original_header_tables.gd")
	var turned_header: Array = PoseTurn.turned(int(header.POSES[0 * 8 + 3]))
	_check(turned_header[0] == int(header.POSES[2 * 8 + 3]) and turned_header[1] == Vector2(header.ANCHORS[(2 * 8 + 3) * 2], header.ANCHORS[(2 * 8 + 3) * 2 + 1])
		and PoseTurn.turned(560 + 7)[0] == 561 and PoseTurn.turned(568 + 1 * 7 + 4)[0] == 568 + 3 * 7 + 4
		# carrying the ball (7 Dec: drawn facing backwards in the half with the ends changed)
		and PoseTurn.turned(720 + 4)[0] == 726 and PoseTurn.turned(PoseTurn.turned(728 + 0 * 7 + 2)[0])[0] == 728 + 4 * 7 + 2,
		"horizontal view turns action and keeper poses with their anchors (%d poses, %d shared)" % [PoseTurn.size(), PoseTurn.conflicts])
	var mf := MatchFlow.new(0)  # 2*1: 3000 updates a half
	mf.clock.elapsed_counter = 1500
	var c1 := mf.clock_text("match")
	var c2 := mf.clock_text("original")
	mf.half = 2
	mf.clock.elapsed_counter = 0
	_check(c1 == "22:30" and c2 == "0:30" and mf.clock_text("match") == "90:00", "match clock %s / original %s" % [c1, c2])
	# Half time in play waits on the match screen until CONTINUE.
	var hf := MatchFlow.new(0)
	hf.hold_for_screen = true
	hf.state = MatchFlow.State.HALF_TIME
	hf._timer = MatchFlow.HALF_PAUSE
	for i in MatchFlow.SCREEN_AFTER + 50:
		hf.before_tick(null)
	var waited := hf._timer == MatchFlow.HALF_PAUSE - MatchFlow.SCREEN_AFTER and hf.screen_due()
	hf.resume_after_screen()
	_check(waited and not hf.screen_due() and hf._timer == 1, "half time holds for the match screen, CONTINUE releases it")
	hf.restarts = [{"kind": "corner", "team": 1}, {"kind": "throw_in", "team": 0}, {"kind": "throw_in", "team": 1},
		{"kind": "goal_kick", "team": 1}]
	hf.possession = [54, 46]
	var rs := hf.report_stats()
	_check(rs.corners == [0, 1] and rs.throw_ins == [1, 1] and rs.goal_kicks == [0, 1] and rs.percentage == [54, 46]
		and rs.fouls == [0, 0] and rs.saves == [0, 0] and rs.shots == [0, 0] and rs.yellow_cards == [0, 0] and rs.injuries == [0, 0],
		"match report counts restarts, fouls and possession; saves, shots, cards and injuries 0 before any (7 Dec)")
	# The match wind goes on the ball at kick-off ($9e3c); calm by default.
	var wm: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	var wf := MatchFlow.new(0)
	wf.wind = Vector2i(30000, -20000)
	wf.start(wm, 1)
	var calm_flow := MatchFlow.new(0)
	var cm: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	calm_flow.start(cm, 1)
	_check(wm.ball_motion.wind_fixed == Vector2i(30000, -20000) and cm.ball_motion.wind_fixed == Vector2i.ZERO,
		"match wind is put on the ball at kick-off, calm by default")
	# Kick-off aim (v2 option kickoff_aim_held): push left while the taker reaches the ball, let
	# go, then press fire. The original goes back to the long ball forward; the option keeps left.
	var ko_vel := []
	for held in [false, true]:
		var km: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		var kf := MatchFlow.new(0)
		kf.kickoff_aim_held = held
		kf.start(km, 1)
		for t in 80:
			if kf.state != MatchFlow.State.KICK_OFF:
				break
			kf.input_direction = 6 if t < 20 else -1
			kf.input_fire = t >= 40
			if kf.before_tick(km):
				km.tick(Vector2.ZERO, false)
				kf.after_tick(km)
		ko_vel.append(Vector2(km.ball_motion.velocity_fixed) / 65536.0)
	_check(abs(ko_vel[0].x) < 0.1 and ko_vel[0].y < -2.0 and ko_vel[1].x < -1.0,
		"kick-off: stick let go, the original kicks forward %s; with the aim held, left %s" % [ko_vel[0], ko_vel[1]])
	# v2 option kickoff_pass: the short kick-off left goes to the team-mate there as a pass; off,
	# the original's loose tap.
	var ko_to := []
	for on in [false, true]:
		var pm: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		var pf := MatchFlow.new(0)
		pf.kickoff_aim_held = true
		pf.kickoff_pass = on
		pf.start(pm, 1)
		for t in 80:
			if pf.state != MatchFlow.State.KICK_OFF:
				break
			pf.input_direction = 6
			pf.input_fire = t >= 40
			if pf.before_tick(pm):
				pm.tick(Vector2.ZERO, false)
				pf.after_tick(pm)
		ko_to.append(pm.passing_target)
	_check(ko_to[0] < 0 and ko_to[1] >= 0, "kick-off pass: off, a loose tap (target %d); on, passed to team-mate %d" % ko_to)
	# The kick-off's tap, let go once play has started, isn't a tap for the receiver to shoot
	# with (owner, 11 Dec: "the player you pass to immediately kicks the ball").
	var kr_m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	kr_m.v2_release_fire = true
	kr_m.v2_tap_buffer_on = true
	var kr_f := MatchFlow.new(0)
	kr_f.kickoff_aim_held = true
	kr_f.kickoff_pass = true
	kr_f.start(kr_m, 1)
	var kr_press := -1
	var kr_struck := -1
	var kr_kicks := 0
	for t in 200:
		if kr_press < 0 and kr_f.state == MatchFlow.State.KICK_OFF and kr_f.controls_active() and t > 30:
			kr_press = t
		var kr_fire := kr_press >= 0 and t - kr_press < 4
		kr_f.input_direction = 6 if kr_struck < 0 else -1
		kr_f.input_fire = kr_fire
		var kr_before := kr_m.last_kick_frame
		if kr_f.before_tick(kr_m):
			kr_m.tick(Vector2.ZERO, kr_fire)
		kr_f.after_tick(kr_m)
		if kr_struck < 0 and kr_f.state == MatchFlow.State.PLAY:
			kr_struck = t
		elif kr_struck >= 0 and kr_m.last_kick_frame != kr_before:
			kr_kicks += 1
		if kr_struck >= 0 and t - kr_struck > 40:
			break
	_check(kr_struck >= 0 and kr_kicks == 0 and kr_m.has_ball, "kick-off pass: the receiver keeps the ball (%d kicks after the pass)" % kr_kicks)
	# The kick-off press doesn't slide when let go (owner, 7 Dec: "when i kick off and press fire
	# the player slid tackles for miles").
	var ko_sm: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	ko_sm.v2_home_keeper = true
	ko_sm.v2_slide.enabled = true
	var ko_sf := MatchFlow.new(OriginalAssets.match_length())
	ko_sf.start(ko_sm, 1)
	var ko_pressed := -1
	var ko_slid := false
	for t in 300:
		if ko_pressed < 0 and ko_sf.state == MatchFlow.State.KICK_OFF and ko_sf.controls_active() and t > 60:
			ko_pressed = t
		var ko_fire := ko_pressed >= 0 and t - ko_pressed < 4
		ko_sf.input_direction = -1
		ko_sf.input_fire = ko_fire
		if ko_sf.before_tick(ko_sm):
			ko_sm.tick(Vector2.ZERO, ko_fire)
		ko_sf.after_tick(ko_sm)
		ko_slid = ko_slid or ko_sm.v2_slide.active()
	_check(ko_pressed >= 0 and ko_sf.state == MatchFlow.State.PLAY and not ko_slid, "the kick-off's press takes the kick-off and no slide follows")
	# Player 2's set pieces (two players, 7 Dec): his side's kick-off waits for his fire.
	var p2_res := []
	for p2_press in [false, true]:
		var p2m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		p2m.v2_home_keeper = true
		var p2f := MatchFlow.new(OriginalAssets.match_length())
		p2f.player2 = true
		p2f.start(p2m, 0)
		var p2_at := -1
		for t in 400:
			p2f.input2_fire = p2_press and p2f.state == MatchFlow.State.KICK_OFF and t > 120 and t < 124
			if p2f.before_tick(p2m):
				p2m.tick(Vector2.ZERO, false)
			p2f.after_tick(p2m)
			if p2_at < 0 and p2f.state == MatchFlow.State.PLAY:
				p2_at = t
		p2_res.append([p2f.kicking_team, p2f.human_side(1), p2_at])
	_check(p2_res[0][0] == 1 and p2_res[0][1] and p2_res[0][2] < 0 and p2_res[1][2] > 120,
		"player 2 takes his side's kick-off: no fire, still waiting %s; fire, kicked off %s" % [p2_res[0], p2_res[1]])
	# Own goals (owner, 7 Dec): a goal off a defender soon after the attacker's touch is the attacker's.
	var og := MatchFlow.new(0)
	og.touch_trail = [[1, 7, 100, 180, "kick"], [0, 4, 181, 185, "contact"]]
	var og_quick := og.deflected_from(1, 200)
	var og_late := og.deflected_from(1, 180 + MatchFlow.DEFLECTION_WINDOW + 1)
	og.touch_trail = [[1, 7, 100, 180, "kick"], [1, 0, 181, 181, ""], [0, 0, 182, 190, ""]]
	_check(og_quick == [1, 7] and og_late.is_empty() and og.deflected_from(1, 195).is_empty(),
		"a goal off a defender within %d updates is the attacker's %s; later, an own goal; the attacker's own keeper last, none" % [MatchFlow.DEFLECTION_WINDOW, og_quick])
	# Cards (owner, 7 Dec: "lots of yellow cards"): the fewer setting's draws, over many fouls.
	var cards := {"original": [0, 0], "fewer": [0, 0]}
	for mode in cards:
		var cr := OriginalShooting.new()
		for n in 2000:
			var dd := {"fouls": 0, "pressure": 0, "points": 0, "direction": 0, "denominator": 100, "multipliers": [1, 6, 7]}
			if mode == "fewer":
				dd["card_denominators"] = MatchFlow.FEWER_CARDS.map(func(x): return 100 * x)
			var res := int(OriginalReferee.discipline(dd, cr).result)
			if res >= 2:
				cards[mode][res - 2] += 1
	_check(cards.original[0] > cards.fewer[0] * 2 and cards.original[1] > cards.fewer[1] * 5 and cards.fewer[0] > 0,
		"a foul from behind (referee 1, 6, 7): original yellow %d red %d in 2000; fewer yellow %d red %d" % [cards.original[0], cards.original[1], cards.fewer[0], cards.fewer[1]])
	# Match tuning (owner, 7 Dec): the keeper's save reach, 12 pixels in the original.
	_check(not OriginalGoalkeeper.save_window("low", 0, 0, 200, 0, false, false) and OriginalGoalkeeper.save_window("low", 0, 0, 200, 0, false, false, GoalSimulation.KEEPER_REACH),
		"a ball 14 pixels away: out of the original keeper's reach, in reach with the v2 tuning")
	# 1.2.3 (owner: Derbyshire White had players over 80): no lower-league player reaches 80; the top
	# leagues keep 90+; under the ceiling nothing changes and the order stays.
	var champ := ClubStrength.cap_for(73.0, 69.6)
	var top_league := ClubStrength.cap_for(85.0, 77.7)
	_check(ClubStrength.ease_down(87.0, champ) < 80.0 and ClubStrength.ease_down(85.0, champ) < ClubStrength.ease_down(87.0, champ)
		and ClubStrength.ease_down(70.0, champ) == 70.0 and ClubStrength.ease_down(95.0, top_league) > 90.0,
		"ratings eased under a division's ceiling: Second Division 87 -> %.1f, 85 -> %.1f; a top club's 95 -> %.1f" % [
			ClubStrength.ease_down(87.0, champ), ClubStrength.ease_down(85.0, champ), ClubStrength.ease_down(95.0, top_league)])
	# The crowd's "oooh" as a shot goes out: near (3 yards), a smaller one up to 6 yards wide (26 Dec; was 11), then none.
	var ooh := []
	for wide_x in [530.0, 565.0, 580.0, 340.0, 330.0]:
		var om: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		var of := MatchFlow.new(0)
		of.start(om, 1)
		of.state = MatchFlow.State.PLAY
		of.crowd_events.clear()
		of._last_shot = {"key": "", "frame": om.frame, "side": 0}
		om.ball_motion.position_fixed = Vector2i(int(wide_x), -2) * 65536
		om.v2_boundary = {"status": 2, "exit_position": Vector2i(int(wide_x), -2), "hit_timer": 0, "events": ["end_line"], "sounds": []}
		om.v2_events = ["end_line"]
		of.after_tick(om)
		var kinds := of.crowd_events.map(func(e): return e[0]).filter(func(k): return k in ["near_miss", "wide"])
		ooh.append(kinds[0] if not kinds.is_empty() else "")
	_check(ooh == ["near_miss", "wide", "", "wide", ""], "the crowd's oooh by how wide a shot goes: %s" % [ooh])
	# v2 option added_time: stoppages show as added time; the half ends as before.
	var af := MatchFlow.new(0)
	var atm: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	af.added_time = true
	af.start(atm, 1)
	af.state = MatchFlow.State.PLAY
	af.clock.clock_enabled = 1
	var af_len := af.period_length()
	af.clock.elapsed_counter = af_len / 2
	af._stopped = af_len / 10
	var mid := af.clock_text()
	af.clock.elapsed_counter = af_len / 20
	var late := af.clock_text()
	_check(mid == "27:00" and late.begins_with("45+") and af.added_minutes() > 0,
		"added time: half-way with a tenth stopped shows %s; near the end %s (+%d)" % [mid, late, af.added_minutes()])
	# On by default from 26 Dec (the owner). Off, the clock shown stands still at every stoppage, as in the original.
	_check(Settings.DEFAULTS.match.added_time == true, "added time is on by default")
	var stands := true
	for st in [MatchFlow.State.OUT, MatchFlow.State.CORNER, MatchFlow.State.GOAL_KICK, MatchFlow.State.THROW_IN, MatchFlow.State.FOUL, MatchFlow.State.FREE_KICK, MatchFlow.State.PENALTY]:
		var sf := MatchFlow.new(0)
		sf.clock.elapsed_counter = sf.period_length() / 2
		sf.state = st
		var shown := sf.clock_text()
		for i in sf.period_length() / 10:
			sf._count_stoppage()
		stands = stands and sf.clock_text() == shown and sf.added_minutes() == 0
		sf.added_time = true
		stands = stands and sf.clock_text() != shown
	_check(stands, "the clock stands still at throw-ins, corners, goal kicks, fouls, free kicks and penalties")
	# v2 keeper kits: no clash with either side's kit or the other keeper.
	var kk_ok := true
	for clubs in [["North London Red", "Leeds"], ["Granite City Red", "Glasgow Green"], ["Merseyside Red", "Merseyside Blue"], ["A", "A"]]:
		for kits in [[[Color8(0xbb, 0x22, 0x00), Color.WHITE], [Color.BLACK, Color8(0xee, 0xdd, 0x00)]],
				[[Color8(0x22, 0xcc, 0x22), Color.WHITE], [Color8(0x00, 0x22, 0x88), Color8(0xee, 0xdd, 0x00)]]]:
			var kc: Array = V2KeeperKits.pick(clubs, kits)
			kk_ok = kk_ok and not V2KeeperKits._clashes(kc[0], kits[0] + kits[1] + [kc[1]]) and not V2KeeperKits._clashes(kc[1], kits[0] + kits[1])
	# One pose: a shirt pixel with black to its right, a shadow pixel beyond (7 Dec: the shadow
	# was recoloured with the kit).
	var kk_img := Image.create(16, 24, false, Image.FORMAT_RGBA8)
	for x in range(2, 6):
		kk_img.set_pixel(x, 5, V2KeeperKits.ORIGINAL_GREEN)
	kk_img.set_pixel(6, 5, Color.BLACK)
	kk_img.set_pixel(7, 5, V2KeeperKits.ORIGINAL_GREEN)
	# 13 Dec (owner: bleed on one dive): a strip of shadow on its own (a gap after it) with a boot
	# far to its right on the row stays dark; a sleeve under coloured kit, cut off by a gap, is kit.
	for x in range(2, 5):
		kk_img.set_pixel(x, 9, V2KeeperKits.ORIGINAL_GREEN)
	kk_img.set_pixel(12, 9, Color.BLACK)
	kk_img.set_pixel(3, 6, V2KeeperKits.ORIGINAL_GREEN)   # under the shirt at (3, 5), gap before the body
	kk_img.set_pixel(6, 6, Color.BLACK)
	var kk_out := V2KeeperKits.recolour(kk_img, Color.RED)
	_check(kk_ok and kk_out.get_pixel(2, 5).is_equal_approx(Color.RED) and kk_out.get_pixel(6, 5) == Color.BLACK
		and kk_out.get_pixel(7, 5).is_equal_approx(V2KeeperKits.ORIGINAL_GREEN)
		and kk_out.get_pixel(3, 9).is_equal_approx(V2KeeperKits.ORIGINAL_GREEN) and kk_out.get_pixel(3, 6).is_equal_approx(Color.RED),
		"keeper kits: no clash with either kit or the other keeper; the kit recoloured, the shadow left dark (a dive's strip too)")
	# Options SINGLE MATCH extra time: at full time, level, two periods of a third of the half's
	# length, ends and kick-off changing each; then full time (penalties are the next step).
	var et_m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	var et := MatchFlow.new(0)
	et.extra = 1
	et.walk_out = false
	et.start(et_m, 0)
	var et_seen := []
	for t in 40000:
		if et.state == MatchFlow.State.PLAY and et.half == 2 and int(et.clock.elapsed_counter) > 5:
			et.score = [1, 1]
			et.clock.elapsed_counter = 5
		if et.state == MatchFlow.State.PLAY and et.half >= 3 and int(et.clock.elapsed_counter) > 5:
			et.clock.elapsed_counter = 5
		if et.state == MatchFlow.State.HALF_TIME and et.half == 1:
			et._timer = mini(et._timer, 1)
		var et_key := "%d:%d" % [et.half, et.kicking_team]
		if et.state == MatchFlow.State.KICK_OFF and not et_key in et_seen:
			et_seen.append(et_key)
			et_seen.append("len%d=%d" % [et.half, et.period_length()])
		if et.state == MatchFlow.State.FULL_TIME:
			break
		et.input_direction = 0 if et.state == MatchFlow.State.KICK_OFF else -1
		et.input_fire = et.state == MatchFlow.State.KICK_OFF and t % 30 > 15
		if et.before_tick(et_m):
			et_m.tick(Vector2.ZERO, false)
			et.after_tick(et_m)
	_check(et.state == MatchFlow.State.FULL_TIME and et.half == 4 and "3:1" in et_seen and "4:0" in et_seen
		and ("len3=%d" % (et.duration / 3)) in et_seen and et.tunnel_right() == et.swap_ends,
		"extra time: halves 3 and 4 at a third of the length, kick-off passing over %s (state %d half %d score %s)" % [et_seen, et.state, et.half, et.score])
	# Penalty shoot-out ($1e13a): takers in slot order from 1, the keeper never; the end rule
	# $1e22e (5 a side, then sudden death). A whole shoot-out is played in run_tests.ps1.
	var pso_m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	var pso := MatchFlow.new(0)
	pso.walk_out = false
	pso.start(pso_m, 0)
	pso.half = 4
	pso._begin_shootout(pso_m)
	var so_takers := [[], []]
	var so_msgs := []
	for t in 1800:
		if pso.message.begins_with("PENALTY ") and not pso.message in so_msgs:
			so_msgs.append(pso.message)
			so_takers[int(pso._set_piece.team)].append(int(pso._set_piece.index) + 1)
		var so_kick := pso.state == MatchFlow.State.PENALTY
		pso.input_direction = 0 if so_kick else -1
		pso.input_fire = so_kick and t % 40 > 10 and t % 40 < 14
		if pso.before_tick(pso_m):
			pso_m.tick(Vector2.ZERO, false)
			pso.after_tick(pso_m)
	# 21 Dec (the long test): what it found. A second leg's shoot-out counts the first leg's goals; a match left with Esc is in
	# hand no more; two men of one name in a team are told apart; a place in the eleven goes to a keeper only as a last resort.
	var leg := MatchFlow.new()
	leg.score = [0, 1]
	leg.carried = [1, 0]
	_check(leg.shootout_gap() == 0, "a second leg's shoot-out begins level")
	leg.score = [2, 1]
	_check(leg.shootout_gap() == 2, "a shoot-out's lead with the first leg")
	var sub_on := MatchFlow.new()
	sub_on.player_names = [["K", "SCORER"], []]
	sub_on.goals.append({"side": 0, "scorer": 1, "scorer_side": 0, "name": "SCORER", "half": 1, "elapsed": 0})
	sub_on.player_names[0][1] = "SUBSTITUTE"
	_check(sub_on.scorers_text(0).begins_with("SCORER ("), "a goal stays its scorer's once he's off: %s" % sub_on.scorers_text(0))
	var kit_pal := range(16).map(func(i): return {"group": i})
	var stripes := {"main": 4, "second": 7, "style": 1}
	_check(int(OriginalAssets.away_kit(stripes, {"main": 4, "second": 4, "style": 0}, {"main": 4, "second": 1, "style": 0}, kit_pal).main) == 7
		and OriginalAssets.away_kit(stripes, {"main": 2, "second": 2, "style": 0}, {"main": 4, "second": 1, "style": 0}, kit_pal).main == 2
		and OriginalAssets.away_kit(stripes, {"main": 2, "second": 2, "style": 0}, {"main": 9, "second": 1, "style": 0}, kit_pal) == stripes, "the away side's kit isn't the home side's colour")
	var pages_left := []
	for k in 4:
		match k:
			0: OriginalAssets.c26_match = {"home": "a", "away": "b"}
			1: OriginalAssets.intl_match = 3
			2: OriginalAssets.cup_match = [0, 0, 0]
			3: OriginalAssets.league_fixture = 5
		pages_left.append(OriginalAssets.leave_match())
		_check(not OriginalAssets.competition(), "a match left is in hand no more (%s)" % pages_left[-1])
	_check(pages_left == ["c26", "intl_table", "cup_table", "league_table"] and OriginalAssets.leave_match() == "title", "a match left goes back to its page: %s" % [pages_left])
	var short_squad := {"players": [{"shirt": 12, "role": 1, "position": 0}, {"shirt": 13, "role": 0, "position": 1}]}
	for p in short_squad.players:
		for s in ["pace", "stamina", "resilience", "aerial", "passing", "shooting", "tackling", "keeping"]:
			p[s] = 5
	C26Market._fill_gap(short_squad, {"shirt": 9, "role": 9, "position": 3})
	_check(int(short_squad.players[1].shirt) == 9 and int(short_squad.players[0].shirt) == 12, "a forward's place isn't a keeper's")
	_check(C26Market.own_name({"players": [{"name": "A.MAN"}, {"name": "A.MAN II"}]}, "A.MAN") == "A.MAN III" and C26Market.own_name({"players": []}, "A.MAN") == "A.MAN", "two of one name at a club are told apart")
	_check(Teams.find("c26_w_european_nations_2of2.tms:Moldova") == null or Teams.find("c26_w_european_nations_2of2.tms:Moldova").players.map(func(q): return q.name).count("V.BARIGNO") == 1, "two of one name in a list's team are told apart")
	# LAN (21 Dec, the second long test): the scorer's run to his fans is part of the match, so it mustn't depend on this computer's
	# picture. At a goal by either side the host and the other computer work out the same place, each view's as it was before.
	var seen_view = load("res://scripts/match/match_view.gd")
	var at_goal := Vector2i(400, 300)
	_check(seen_view.fan_spot_seen(at_goal, true, false, true, Vector2.ZERO) == Vector2i(888, 300) and seen_view.fan_spot_seen(at_goal, true, false, false, Vector2.ZERO) == Vector2i(24, 207)
		and seen_view.fan_spot_seen(at_goal, true, true, true, Vector2.ZERO) == Vector2i(24, 300) and seen_view.fan_spot_seen(at_goal, true, true, false, Vector2.ZERO) == Vector2i(888, 1185),
		"a scorer's run to his fans, across the screen and with the ends turned: as before")
	var lan_teams := OriginalAssets.match_team.duplicate()
	var lan_setup := Lan.make_setup(0)
	_check(lan_setup.has("views") and lan_setup.views.size() == 2 and Lan._hello().has("view"), "LAN: the set-up says how each computer shows the pitch")
	OriginalAssets.match_team = lan_teams
	# A season out of the leagues (Non-league off, gone down from the last one): the Manager and History pages still open.
	_check(C26View.history_rows(_out_of_leagues()).any(func(row): return String(row.text).ends_with("OUT OF THE LEAGUES")), "history: a season out of the leagues")
	var so_rule := [MatchFlow.shootout_decided(3, 3, false), MatchFlow.shootout_decided(2, 3, false),
		MatchFlow.shootout_decided(3, 3, true), MatchFlow.shootout_decided(4, 3, true),
		MatchFlow.shootout_decided(1, 6, false), MatchFlow.shootout_decided(1, 6, true)]
	_check(so_takers[0].slice(0, 3) == [1, 2, 3] and so_takers[1].slice(0, 2) == [1, 2]
		and so_msgs.slice(0, 3) == ["PENALTY 1 PLAYER 1", "PENALTY 1 COMPUTER", "PENALTY 2 PLAYER 1"]
		and so_rule == [true, false, false, true, true, false],
		"shoot-out: takers %s, messages %s, end rule %s" % [so_takers, so_msgs.slice(0, 3), so_rule])
	# v2 goal nets: a ball round the back pressing on the net from behind pushes it in, never out
	# (owner, 1 Dec); a shot in through the mouth still billows it out.
	var net_g = load("res://scripts/match/v2_goal.gd")
	var net_out = net_g.new(false)
	for k in 40:
		net_out.update(Vector2(456, -48.0 + k * 0.5), 5.0, 1.0 / 60.0)
	var net_in = net_g.new(false)
	for k in 45:
		net_in.update(Vector2(456, 12.0 - k), 10.0, 1.0 / 60.0)
	var net_max_out := -99.0
	var net_min_out := 99.0
	for z in net_out.goals[0].back.z:
		net_max_out = maxf(net_max_out, z)
		net_min_out = minf(net_min_out, z)
	var net_max_in := -99.0
	for z in net_in.goals[0].back.z:
		net_max_in = maxf(net_max_in, z)
	_check(net_max_out <= 0.001 and net_min_out < -0.1 and net_max_in > 1.0,
		"goal net: ball behind presses in (%.2f to %.2f), shot in billows out (%.2f)" % [net_min_out, net_max_out, net_max_in])
	_test_career26()
	_test_career26_squads()
	_test_attributes()
	# Options COMPUTER LEVEL and KEEPER LEVEL as the original turns them into play: difficulty
	# level x 25 ($df5a), keeper bias -(level - 1) x 15 ($c32e); Medium is what the captures had.
	var lv: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	var lv_medium := [lv.computer_difficulty, lv.keeper_bias, lv.opponents.difficulty]
	lv.set_levels(0, 0)
	var lv_hard := [lv.computer_difficulty, lv.keeper_bias, lv.opponents.difficulty]
	lv.set_levels(2, 2)
	lv.reset()
	var lv_easy := [lv.computer_difficulty, lv.keeper_bias, lv.opponents.difficulty]
	_check(lv_medium == [25, 0, 25] and lv_hard == [0, 15, 0] and lv_easy == [50, -15, 50],
		"levels: medium %s, hard %s, easy (kept over a reset) %s" % [lv_medium, lv_hard, lv_easy])
	# v2 keeper tips (option keeper_tips): off, no save is a tip; on, a hard wide shot at a diving
	# keeper is sent on past the post's frame (x 404-508) by the time it reaches the goal line.
	var tk := OriginalKeeperActor.new(0)
	tk.mode = "save"
	tk.save_kind = "high_diving"
	var tb := OriginalBallMotion.new()
	tb.position_fixed = Vector2i(490 << 16, 30 << 16)
	tb.velocity_fixed = Vector2i(int(1.5 * 65536), int(-8.0 * 65536))
	OriginalKeeperActor.tip_chance = 0
	var tip_off := tk._tip_shot(tb)
	OriginalKeeperActor.tip_chance = 100
	var tip_on := tk._tip_shot(tb)
	var tr: Dictionary = tk._tip(tb)
	var tip_v := Vector2(tr.velocity) / 65536.0
	var cross_x := 490.0 + tip_v.x * (30.0 / -tip_v.y)
	tk.save_kind = "low"
	var tip_low := tk._tip_shot(tb)
	OriginalKeeperActor.tip_chance = 0
	_check(not tip_off and tip_on and not tip_low and not tr.caught and tip_v.y < 0 and cross_x > 508.0,
		"keeper tips: only with the option, only diving; the tip crosses the line at x %.0f, past the post" % cross_x)
	# v2 kit shading: a row of kit pixels gets a light first pixel and a dark last one; hair (not
	# kit on the mask) and black stripes at the light edge are left as they are.
	var ks_sheet := Image.create(6, 2, false, Image.FORMAT_RGBA8)
	var ks_mask := Image.create(6, 2, false, Image.FORMAT_RGBA8)
	for x in 6:
		ks_sheet.set_pixel(x, 0, Color(0.6, 0.1, 0.1))
		ks_mask.set_pixel(x, 0, V2KitShade.MARK_MAIN if x < 5 else Color.BLACK)
		ks_sheet.set_pixel(x, 1, Color.BLACK if x == 0 else Color(0.6, 0.1, 0.1))
		ks_mask.set_pixel(x, 1, V2KitShade.MARK_SECOND if x < 4 else Color.BLACK)
	var ks := V2KitShade.shade(ks_sheet, ks_mask)
	_check(ks.get_pixel(0, 0).r > 0.65 and ks.get_pixel(4, 0).r < 0.5 and ks.get_pixel(2, 0) == ks_sheet.get_pixel(2, 0)
		and ks.get_pixel(5, 0) == ks_sheet.get_pixel(5, 0) and ks.get_pixel(0, 1) == Color.BLACK and ks.get_pixel(3, 1).r < 0.5,
		"kit shading: light first pixel, dark last, only on the kit, black stripes kept")
	# v2 crowd stairs follow the stand's walkways: three light strips, 1 row down per 2 px across,
	# 6 rows thick, unevenly spaced (as the original's left stand), on a dark side-on stand.
	var V2Crowd = load("res://scripts/match/v2_crowd.gd")
	var wk_img := Image.create(48, 400, false, Image.FORMAT_RGBA8)
	wk_img.fill(Color8(20, 30, 20))
	for top in [60, 220, 340]:
		for x in 48:
			for t in 6:
				wk_img.set_pixel(x, top + t + x / 2, Color.WHITE)
	var wk: Dictionary = V2Crowd._walkways(V2Crowd._lines(wk_img), 48, 400, true, false, 0, 47)
	var wk_ok: bool = wk.slope == 0.5 and wk.centres.size() == 3
	for i in mini(wk.centres.size(), 3):
		# Far edge along - x/2 = top + 5; the stairs start half a pixel past it.
		wk_ok = wk_ok and is_equal_approx(wk.centres[i], [60, 220, 340][i] + 5 + 0.5 + V2Crowd.AISLE_WIDTH * 0.5)
	var on_flight: Vector2 = V2Crowd.stair_offset(wk, 220 + 5.5 + V2Crowd.AISLE_WIDTH * 0.5 + 10 + 0.5 * 20, 20)
	_check(wk_ok and absf(on_flight.x - 10.0) < 0.01 and on_flight.y == 1,
		"crowd stairs: slope, uneven walkways and the flight beside each found %s" % [wk])
	var rolls := []
	for i in 200:
		rolls.append(load("res://scripts/ui/amiga/match_screen.gd").roll_wind())
	var in_range := rolls.all(func(w): return w.x >= -100000 and w.x <= 98000 and w.y >= -100000 and w.y <= 98000 and w.x % 1000 == 0)
	_check(in_range, "wind roll stays in the original's range ($14f9a)")
	# Slide tackles (v2_slide.gd): a quick tap while running slides; into an opponent on the
	# ball he falls, and the referee's threshold decides the foul.
	for threshold in [100, 0]:
		var sm: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		sm.v2_slide.enabled = true
		sm.v2_slide.referee_threshold = threshold
		sm.has_ball = false
		var me: OriginalLocomotion = sm.movement
		me.fixed_position = Vector2i(456 << 16, 860 << 16)
		me.direction = 0
		var foe: OriginalOutfieldActor = sm.opponents.actors[0]
		var slid := false
		for t in 30:
			if sm.v2_slide.active() and foe.action_state() == 0:
				foe.movement.fixed_position = me.fixed_position + Vector2i(0, -10 * 65536)
				foe.movement.speed_fixed = 0
				sm.opponents.owner = 1
				foe.owner = 1
				sm.ball_motion.position_fixed = me.fixed_position + Vector2i(0, -18 * 65536)
			sm.tick(Vector2.UP, t >= 10 and t < 13)
			slid = slid or (sm.v2_slide.active() and me.pose == 96)
		var fouled := "foul" in sm.v2_events
		_check(slid and foe.action_state() == 1 and sm.opponents.owner == -1 and fouled == (threshold == 100),
			"slide tackle: tap slides, opponent falls, referee threshold %d %s the foul" % [threshold, "gives" if threshold == 100 else "waves on"])
	# Computer slides (v2_ai_slide.gd): the original choice's aerial_kick request starts a slide;
	# from behind into the human player on the ball, he falls and the referee decides.
	for threshold in [100, 0]:
		var am: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		am.v2_ai_slide.enabled = true
		am.v2_slide.referee_threshold = threshold
		var mine: OriginalLocomotion = am.movement
		mine.fixed_position = Vector2i(456 << 16, 700 << 16)
		mine.direction = 0
		mine.speed_fixed = 0
		am.ball_motion.position_fixed = Vector2i(456 << 16, 694 << 16)  # beyond him: the slide meets the man first
		am.has_ball = true
		var slider: OriginalOutfieldActor = am.opponents.actors[4]
		slider.movement.fixed_position = Vector2i(456 << 16, 760 << 16)
		slider.movement.direction = 0
		slider.movement.speed_fixed = 200 << 16
		var started := OriginalAerialAction.new()
		started.begin(slider.movement)
		am.v2_ai_slide.slides[4] = started
		var slid_pose := false
		var fell := false
		for t in 25:
			am.tick(Vector2.ZERO, false)
			slid_pose = slid_pose or (am.v2_ai_slide.active(4) and slider.movement.pose == 96)
			fell = fell or am.player_actors[am.controlled_index].interruption.mode != "normal"
			if "foul" in am.v2_events: break
		var ai_foul := "foul" in am.v2_events
		_check(slid_pose and fell and not am.has_ball and ai_foul == (threshold == 100) and (not ai_foul or am.v2_slide.foul.fouler_side == 1),
			"computer slide: slides into the player on the ball, he falls, threshold %d %s the foul" % [threshold, "gives" if threshold == 100 else "waves on"])
	var ff := MatchFlow.new(0)
	var fm: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	ff.start(fm, 1)
	ff.state = MatchFlow.State.PLAY
	fm.v2_slide.foul = {"fouler_side": 1, "fouler": 3, "victim": 9, "position": Vector2i(456, 120)}
	fm.v2_events.append("foul")
	ff.after_tick(fm)
	for i in 2000:
		if ff.state != MatchFlow.State.FOUL: break
		ff.before_tick(fm)
	_check(ff._restart.kind == "penalty" and int(ff._restart.team) == 0 and ff._restart.spot == MatchFlow.PENALTY_SPOTS[0],
		"computer foul in its own box gives the home side a penalty")
	# The original foul sequence ($1854e): protest, discipline with the referee's multipliers,
	# injury check, then the restart. A red-card referee sends the fouler off; he walks off and
	# stays off. Multipliers of zero give no card.
	for ref in [[100, 255, 0, 0], [100, 0, 0, 0]]:
		var dm2: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		var df := MatchFlow.new(0)
		df.scripted = true
		df.referee = ref
		df.player_names = [["K", "A", "B", "C", "D", "E", "F", "G", "H", "I", "J"], ["K2", "A2", "B2", "C2", "D2", "E2", "F2", "G2", "H2", "I2", "J2"]]
		df.start(dm2, 1)
		df.state = MatchFlow.State.PLAY
		dm2.v2_slide.foul = {"fouler_side": 0, "fouler": 3, "victim": 5, "position": Vector2i(456, 500), "direction": 0}
		dm2.v2_events.append("foul")
		df.after_tick(dm2)
		var seen := [df.message]
		var fticks := 0
		while df.state == MatchFlow.State.FOUL and fticks < 2000:
			df.before_tick(dm2)
			df.after_tick(dm2)
			fticks += 1
			if df.message != seen[-1]: seen.append(df.message)
		var red: bool = int(ref[1]) > 0
		var off_pitch: bool = dm2.players[2].position_pixels().x < -1000
		var rs2 := df.report_stats()
		_check(seen[0] == "FOUL: C ON E2" and df.state == MatchFlow.State.FREE_KICK and df._restart.kind == "free_kick"
			and int(df._restart.team) == 1 and (("C-RED CARD!" in seen) == red) and off_pitch == red
			and rs2.red_cards == ([1, 0] if red else [0, 0]) and rs2.fouls == [1, 0],
			"foul sequence (%s): %s, restart after %d updates" % ["red-card referee" if red else "lenient referee", seen, fticks])
	# A sent-off player stays off through the later set pieces and kick-offs (owner, 28 Nov:
	# a corner put him back in the box; _place now leaves him off the pitch).
	var so_sim: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	var so := MatchFlow.new(0)
	so.scripted = true
	so.referee = [100, 255, 0, 0]
	so.start(so_sim, 1)
	so.state = MatchFlow.State.PLAY
	so_sim.v2_slide.foul = {"fouler_side": 0, "fouler": 3, "victim": 5, "position": Vector2i(456, 500), "direction": 0}
	so_sim.v2_events.append("foul")
	so.after_tick(so_sim)
	var walked_on_pitch := false
	for i in 2000:
		if so.state != MatchFlow.State.FOUL: break
		so.before_tick(so_sim)  # as the match view runs it: no after_tick during the foul
		walked_on_pitch = walked_on_pitch or (so_sim.players[2].position_pixels().x < 100 and so_sim.players[2].position_pixels().x > -300)
	var still_off: bool = so_sim.players[2].position_pixels().x < -1000
	so._restart = {"kind": "corner", "team": 0, "spot": Vector2(906, 1386)}
	so._start_corner(so_sim)
	still_off = still_off and so_sim.players[2].position_pixels().x < -1000
	so._kick_off(so_sim)
	so.before_tick(so_sim)
	still_off = still_off and so_sim.players[2].position_pixels().x < -1000
	_check(walked_on_pitch and still_off, "sent-off player walks to the touchline, then stays off at corners and kick-offs")
	# v2 ball at the stand: once out, a low ball bounces back off the side boards, a high one
	# drops dead at the stand's front (MatchFlow._ball_at_stand).
	var stand_results := []
	for high in [false, true]:
		var bs: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		var bf := MatchFlow.new(0)
		bf.scripted = true
		bf.start(bs, 1)
		bf.ball_stops_at_stand = true
		bf.state = MatchFlow.State.OUT
		bs.ball_motion.position_fixed = Vector2i(-10, 300) * 65536
		bs.ball_motion.velocity_fixed = Vector2i(-300000, 0)
		bs.ball_motion.height_fixed = (20 if high else 0) << 16
		bs.ball_motion.vertical_velocity_fixed = 0
		var min_x := 0
		for i in 60:
			bs.ball_motion.tick()
			bf._ball_at_stand(bs)
			min_x = mini(min_x, bs.ball_motion.position_fixed.x >> 16)
		stand_results.append([min_x, bs.ball_motion.position_fixed.x >> 16, bs.ball_motion.velocity_fixed.x])
	_check(stand_results[0][0] >= -MatchFlow.SIDE_BOARDS and stand_results[0][1] > -MatchFlow.SIDE_BOARDS
		and stand_results[1][0] >= -MatchFlow.SIDE_STAND and stand_results[1][0] < -MatchFlow.SIDE_BOARDS and stand_results[1][2] == 0,
		"ball out: low off the boards, high stops in the stand %s" % [stand_results])
	# v2 substitutions: a bench player takes over a slot with his name and pace; the bench is
	# the first five from shirt 12; the pick prefers the same position; at most SUBS_ALLOWED.
	var sub_sim: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	var sub_flow := MatchFlow.new(0)
	sub_flow.scripted = true
	sub_flow.start(sub_sim, 1)
	sub_flow.substitutions = true
	var squad: Array = []
	for n in range(1, 18):
		var pl := TeamFile.Player.new()
		pl.name = "P%d" % n
		pl.shirt = n
		pl.position = 0 if n == 1 or n == 12 else (1 if n <= 5 or n == 13 else (2 if n <= 8 or n == 14 else 3))
		pl.skills = PackedByteArray([200 if n >= 12 else 100, 80, 80, 80, 80, 80, 80, 80])
		squad.append(pl)
	sub_flow.squads[0] = squad
	sub_flow.on_pitch[0] = squad.slice(0, 11)
	sub_flow.player_names[0] = squad.slice(0, 11).map(func(pl): return pl.name)
	var bench_names: Array = sub_flow.bench(0).map(func(pl): return pl.name)
	var picked = sub_flow.pick_substitute(0, 3)   # P4, a defender: P13 comes on
	var speed_before: int = sub_sim.players[2].maximum_speed
	var done := sub_flow.substitute(sub_sim, 0, 3, picked)
	var ok_sub: bool = done and sub_flow.player_names[0][3] == "P13" and sub_flow.on_pitch[0][3] == picked 		and sub_sim.players[2].maximum_speed > speed_before and sub_flow.subs_left(0) == MatchFlow.SUBS_ALLOWED - 1 		and not sub_flow.bench(0).has(picked)
	for i in MatchFlow.SUBS_ALLOWED:
		var b: Array = sub_flow.bench(0)
		if not b.is_empty(): sub_flow.substitute(sub_sim, 0, 6 + i, b[0])
	ok_sub = ok_sub and sub_flow.subs_left(0) == 0 and not sub_flow.substitute(sub_sim, 0, 9, sub_flow.bench(0)[0])
	_check(ok_sub and bench_names == ["P12", "P13", "P14", "P15", "P16"] and int(sub_flow.report_stats().substitutions[0]) == MatchFlow.SUBS_ALLOWED,
		"substitutions: bench %s, %s on for P4, limit %d" % [bench_names, picked.name, MatchFlow.SUBS_ALLOWED])
	# The original's substitution gate ($66, $1880a): a serious injury waits ("injury_pending");
	# v2 brings the substitute on after SUB_WAIT, then the sequence picks the restart.
	var inj_sim: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	var inj := MatchFlow.new(0)
	inj.scripted = true
	inj.start(inj_sim, 1)
	inj.substitutions = true
	inj.squads[0] = squad
	inj.on_pitch[0] = squad.slice(0, 11)
	inj.player_names[0] = squad.slice(0, 11).map(func(pl): return pl.name)
	inj.state = MatchFlow.State.PLAY
	inj_sim.v2_slide.foul = {"fouler_side": 1, "fouler": 3, "victim": 9, "position": Vector2i(456, 700), "direction": 0}
	inj_sim.v2_events.append("foul")
	inj.after_tick(inj_sim)
	var gate: int = inj._foul_state.event.victim_team_field_66
	inj._foul_state.event.mode = "injury_pending"
	var inj_wait := 0
	while inj.state == MatchFlow.State.FOUL and inj_wait < 500:
		inj.before_tick(inj_sim)
		inj_wait += 1
	_check(gate == MatchFlow.SUBS_ALLOWED and inj.player_names[0][9] == "P15" and inj.subs_left(0) == MatchFlow.SUBS_ALLOWED - 1
		and inj.state == MatchFlow.State.FREE_KICK and inj_wait >= MatchFlow.SUB_WAIT,
		"injured player substituted (gate %d): %s on after %d updates, then the free kick" % [gate, inj.player_names[0][9], inj_wait])
	# v2 option injury_subs (12 Dec): a hurt player too, and he hobbles off to the nearest touchline
	# first; the substitute comes on there.
	var hob_sim: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	var hob := MatchFlow.new(0)
	hob.scripted = true
	hob.start(hob_sim, 1)
	hob.substitutions = true
	hob.injury_subs = true
	hob.squads[0] = squad
	hob.on_pitch[0] = squad.slice(0, 11)
	hob.player_names[0] = squad.slice(0, 11).map(func(pl): return pl.name)
	hob.state = MatchFlow.State.PLAY
	hob_sim.v2_slide.foul = {"fouler_side": 1, "fouler": 3, "victim": 9, "position": Vector2i(456, 700), "direction": 0}
	hob_sim.v2_events.append("foul")
	hob.after_tick(hob_sim)
	hob._foul_state.event.mode = "injury_pending"
	var hob_mover: OriginalLocomotion = hob._foul_state.victim_mover
	var hob_x := -1
	var hob_wait := 0
	while hob.state == MatchFlow.State.FOUL and hob_wait < 800:
		hob.before_tick(hob_sim)
		if hob.player_names[0][9] == "P15" and hob_x < 0:
			hob_x = hob_mover.fixed_position.x >> 16
		hob_wait += 1
	_check(hob.player_names[0][9] == "P15" and (hob_x <= -9 or hob_x >= 921) and hob.state == MatchFlow.State.FREE_KICK and hob_wait > MatchFlow.SUB_WAIT + 20,
		"injured player hobbles off (at x %d) before %s comes on, after %d updates, then the free kick" % [hob_x, hob.player_names[0][9], hob_wait])
	# v2 (owner, 17 Dec): the human picks his injured player's substitute: the match waits
	# (injury_sub_choice) until choose_injury_sub, and the one ichosen comes on.
	var ipick_sim: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	var ipick := MatchFlow.new(0)
	ipick.start(ipick_sim, 1)
	ipick.substitutions = true
	ipick.human_picks_injury_sub = true
	ipick.squads[0] = squad
	ipick.on_pitch[0] = squad.slice(0, 11)
	ipick.player_names[0] = squad.slice(0, 11).map(func(pl): return pl.name)
	ipick.state = MatchFlow.State.PLAY
	ipick_sim.v2_slide.foul = {"fouler_side": 1, "fouler": 3, "victim": 9, "position": Vector2i(456, 700), "direction": 0}
	ipick_sim.v2_events.append("foul")
	ipick.after_tick(ipick_sim)
	ipick._foul_state.event.mode = "injury_pending"
	var pick_wait := 0
	while ipick.injury_sub_choice.is_empty() and pick_wait < 500:
		ipick.before_tick(ipick_sim)
		pick_wait += 1
	var iasked: bool = not ipick.injury_sub_choice.is_empty() and int(ipick.injury_sub_choice.slot) == 9
	for i in 50:
		ipick.before_tick(ipick_sim)   # still waiting: no one comes on by himself
	var pick_waited: bool = ipick.player_names[0][9] == "P10" and ipick.state == MatchFlow.State.FOUL
	var ichosen = ipick.bench(0)[ipick.bench(0).size() - 1]
	ipick.choose_injury_sub(ichosen)
	var pick_end := 0
	while ipick.state == MatchFlow.State.FOUL and pick_end < 500:
		ipick.before_tick(ipick_sim)
		pick_end += 1
	_check(iasked and pick_waited and ipick.player_names[0][9] == String(ichosen.name) and ipick.injury_sub_choice.is_empty()
		and ipick.state != MatchFlow.State.FOUL and ipick.subs_log[-1].has("minute"),
		"injured player: the human is asked (slot %s), the match waits, %s (his choice) comes on" % [ipick.injury_sub_choice.get("slot", 9), ipick.player_names[0][9]])
	# v2 (17 Dec): a second leg's aggregate (the first leg's goals carried in, this match's,
	# not the shoot-out's), and the ratings: a keeper with a clean sheet and one save in a win is
	# no star (owner: 7.8 "has done nothing"); every entry has a position.
	var agg2 := MatchFlow.new(0)
	agg2.carried = [1, 2]
	agg2.goals = [{"side": 0, "name": "A"}, {"side": 0, "name": "A"}, {"side": 1, "name": "B", "shootout": true}]
	var agg2_none := agg2.aggregate_text()
	agg2.second_leg = true
	agg2.score = [2, 0]
	agg2.player_names = [["KEEPER", "A"], ["OTHER"]]
	agg2.squads = [squad, []]
	agg2.saves = [1, 0]
	agg2.goals = [{"side": 0, "name": "A", "scorer_side": 0}, {"side": 0, "name": "A", "scorer_side": 0}]
	var iq_keeper := 0.0
	for e in agg2.player_ratings():
		if String(e.name) == "KEEPER":
			iq_keeper = float(e.rating)
	_check(agg2_none == "" and agg2.aggregate_text() == "AGGREGATE 3-2" and iq_keeper < 7.0 and iq_keeper > 6.0,
		"second leg: %s (first leg 1-2, 2-0 now); a quiet keeper's clean sheet rated %.1f" % [agg2.aggregate_text(), iq_keeper])
	# The human's free-kick wall ($1d61e): left/right sets the players (a new push each), up
	# moves it nearer the ball (v2: the way the stick goes), 300 updates, then the kick.
	var wl_sim: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	var wl := MatchFlow.new(0)
	wl.start(wl_sim, 1)
	wl.state = MatchFlow.State.PLAY
	wl._restart = {"kind": "free_kick", "team": 1, "spot": Vector2(456, 1100)}
	wl._start_free_kick(wl_sim)
	var wall0: Array = wl.wall_setting()
	var depth0: int = wl._set_piece.wall.depth
	for d in [2, -1, 2, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]:
		wl.input_direction = d
		wl.before_tick(wl_sim)
	var wall1: Array = wl.wall_setting()
	var depth1: int = wl._set_piece.wall.depth
	wl.input_direction = -1
	var wl_ticks := 0
	while wl.state == MatchFlow.State.FREE_KICK and wl_ticks < 800:
		if wl.before_tick(wl_sim):
			wl_sim.tick(Vector2.ZERO, false)
			wl.after_tick(wl_sim)
		wl_ticks += 1
	_check(wall0[0] == 5 and wall1[0] == 7 and depth1 == depth0 - 10 and wl.state != MatchFlow.State.FREE_KICK and wl_ticks > 300,
		"human wall: %d players then %d, depth %d then %d, kick after %d updates" % [wall0[0], wall1[0], depth0, depth1, wl_ticks])
	# v2 option free_kick_distance (owner, 11 Dec: "no 10 yards or delay to take kick"): the
	# human's free kick at halfway waits with the other side 10 yards back, then he has the ball
	# and they stay back until it is played; at the computer's, the human's players move back.
	for fk_team in [0, 1]:
		var fd_sim: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		fd_sim.opponents_enabled = true
		var fd := MatchFlow.new(0)
		fd.free_kick_distance = true
		fd.start(fd_sim, 1)
		fd.state = MatchFlow.State.PLAY
		var fd_spot := Vector2(456, 700)
		var crowders: Array = fd._side_movers(fd_sim, 1 - fk_team)
		for c in 3:
			crowders[c + 1].fixed_position = Vector2i((fd_spot + Vector2(20 + c * 15, 10)) * 65536.0)
		fd._restart = {"kind": "free_kick", "team": fk_team, "spot": fd_spot}
		fd._start_free_kick(fd_sim)
		var fd_near := func() -> float:
			var d := 9999.0
			for i in crowders.size():
				d = minf(d, (crowders[i] as OriginalLocomotion).position_pixels().distance_to(fd_sim.ball))
			return d
		var fd_first: float = fd_near.call()
		var fd_ticks := 0
		while fd.state == MatchFlow.State.FREE_KICK and fd_ticks < 400:
			if fd.before_tick(fd_sim):
				fd_sim.tick(Vector2.ZERO, false)
			fd.after_tick(fd_sim)
			fd_ticks += 1
		var fd_after := 9999.0
		if fk_team == 0:
			for t in 30:
				if fd.before_tick(fd_sim):
					fd_sim.tick(Vector2.ZERO, false)
				fd.after_tick(fd_sim)
				fd_after = minf(fd_after, fd_near.call())
		_check(fd_first >= MatchFlow.TEN_YARDS - 1 and fd.state == MatchFlow.State.PLAY and fd_ticks >= (MatchFlow.FK_PAUSE if fk_team == 0 else 25)
			and (fk_team == 1 or (fd_sim.has_ball and fd_after >= MatchFlow.TEN_YARDS - 1)),
			"free kick 10 yards (side %d): nearest opponent %.0f px, taken after %d updates, then %.0f px" % [fk_team, fd_first, fd_ticks, fd_after])
	# A computer penalty at the human's goal: after the kick his keeper waits for the stick
	# ($19202): up-right is a high dive to the right.
	var pk_sim: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	pk_sim.v2_home_keeper = true
	var pk := MatchFlow.new(0)
	pk.start(pk_sim, 1)
	pk.state = MatchFlow.State.PLAY
	pk._restart = {"kind": "penalty", "team": 1, "spot": MatchFlow.PENALTY_SPOTS[1]}
	pk._start_penalty(pk_sim)
	var pk_ticks := 0
	while pk.state == MatchFlow.State.PENALTY and pk_ticks < 600:
		pk.before_tick(pk_sim)
		pk_ticks += 1
	var waiting: bool = pk_sim.v2_keeper.mode == MatchFlow.PENALTY_WAIT
	var picked_kind := ""
	for t in 4:
		pk.input_direction = 1
		if pk.before_tick(pk_sim):
			pk_sim.tick(Vector2.ZERO, false)
			pk.after_tick(pk_sim)
		if pk_sim.v2_keeper.mode == "save":
			picked_kind = pk_sim.v2_keeper.save_kind
			break
	_check(waiting and picked_kind == "high_diving" and pk_sim.v2_keeper.lateral > 0,
		"penalty keeper: waits after the kick, stick up-right gives %s" % picked_kind)
	# League: every pair meets "plays" times (home and away swapped), the table adds up.
	var lg := League.new()
	lg.teams = [{"spec": "national.tms:England", "name": "England", "human": true}, {"spec": "national.tms:Denmark", "name": "Denmark", "human": false},
		{"spec": "national.tms:Cyprus", "name": "Cyprus", "human": false}, {"spec": "national.tms:R.C.S.", "name": "R.C.S.", "human": false}, {"spec": "national.tms:Wales", "name": "Wales", "human": false}]
	lg.plays = 2
	lg.make_fixtures()
	var meetings := {}
	var per_team := [0, 0, 0, 0, 0]
	for f in lg.fixtures:
		var key := "%d-%d" % [mini(f.home, f.away), maxi(f.home, f.away)]
		meetings[key] = int(meetings.get(key, 0)) + 1
		per_team[f.home] += 1
		per_team[f.away] += 1
	var lrng := RandomNumberGenerator.new()
	lrng.seed = 7
	while lg.next_index() >= 0:
		var qr := lg.quick_result(lg.next_index(), lrng)
		lg.record(lg.next_index(), qr.x, qr.y)
	var ltable := lg.table()
	var games := 0
	var goals_for := 0
	var goals_against := 0
	for row in ltable:
		games += row.p
		goals_for += row.gf
		goals_against += row.ga
	var reloaded := League.from_dict(JSON.parse_string(JSON.stringify(lg.to_dict())))
	_check(lg.fixtures.size() == 20 and meetings.size() == 10 and meetings.values().all(func(n): return n == 2)
		and per_team.all(func(n): return n == League.matches_per_team(5, 2)) and games == 40 and goals_for == goals_against
		and lg.completed() and ltable[0].pts >= ltable[-1].pts and reloaded.table() == ltable,
		"league: round robin x2 (%d fixtures, %d each), table adds up, saves and loads" % [lg.fixtures.size(), per_team[0]])
	# Career (v2): England's 28 clubs split 14/14 by strength; the club's own fixtures are left
	# for it to play, the other division keeps pace; at the season's end 2 go up and 2 down.
	var cr_crng := RandomNumberGenerator.new()
	cr_crng.seed = 11
	var cr_career := Career.start("english.tms:Oldham Athletic")
	var c_sizes: Array = cr_career.divisions.map(func(l): return l.teams.size())
	var cr_strong := League._strength(cr_career.divisions[0].teams[-1].spec) >= League._strength(cr_career.divisions[1].teams[0].spec)
	var cr_first := cr_career.advance(cr_crng)
	var cr_left_for_club: bool = cr_first >= 0 and cr_career.league().human_in(cr_first) and not cr_career.league().fixtures[cr_first].played
	var c_home: int = cr_career.league().fixtures[cr_first].home
	cr_career.record(cr_first, 2, 1)
	var cr_safety := 0
	while not cr_career.over() and cr_safety < 100:
		cr_career.skip(cr_crng)
		cr_safety += 1
	var cr_st: Dictionary = cr_career.standings()
	var cr_before: Array = cr_st.tables
	var cr_old_division: int = cr_career.division()
	var cr_old_position: int = cr_career.position()
	cr_career.next_season()
	var cr_cd1: Array = cr_career.divisions[0].teams.map(func(t): return t.spec)
	var cr_cd2: Array = cr_career.divisions[1].teams.map(func(t): return t.spec)
	var cr_moved: bool = cr_st.up.all(func(s): return s in cr_cd1) and cr_st.down.all(func(s): return s in cr_cd2) and cr_st.up.size() == 2 and cr_st.down.size() == 2
	cr_career.save("user://test_career.json")
	var cr_creload := Career.load_from("user://test_career.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_career.json"))
	_check(c_sizes == [14, 14] and cr_strong and cr_left_for_club and c_home >= 0 and cr_safety < 100 and cr_before[0].size() == 14
		and cr_moved and cr_cd1.size() == 14 and cr_cd2.size() == 14 and cr_career.season == 1994
		and cr_career.history.size() == 1 and cr_career.history[0].position == cr_old_position and cr_career.history[0].division == cr_old_division
		and not cr_career.over() and cr_creload != null and cr_creload.to_dict() == cr_career.to_dict()
		and Career.ordinal(1) == "1ST" and Career.ordinal(12) == "12TH" and Career.ordinal(22) == "22ND"
		and Career.start("national.tms:England") == null,
		"career: divisions %s, own fixtures left to play, season resolved (%d skips), 2 up 2 down, saves and loads" % [c_sizes, cr_safety])
	# Career rules with three divisions (as a rules file could give): sizes kept, the right clubs move.
	var c3 := Career.new()
	c3.country = "english.tms"
	c3.club = "english.tms:Arsenal"
	c3.division_names = ["A", "B", "C"]
	c3.plays = [2, 2, 2]
	c3.move_count = 3
	var eng := Teams.original("english.tms").map(func(t): return "english.tms:" + t.name)
	c3._make_season([eng.slice(0, 10), eng.slice(10, 19), eng.slice(19)])
	var c3rng := RandomNumberGenerator.new()
	c3rng.seed = 5
	while not c3.over():
		c3.skip(c3rng)
	var c3st: Dictionary = c3.standings()
	c3.next_season()
	var c3b: Array = c3.divisions[1].teams.map(func(t): return t.spec)
	_check(c3.divisions.map(func(l): return l.teams.size()) == [10, 9, 9] and c3st.ups.size() == 2
		and c3st.downs[0].all(func(s): return s in c3b) and c3st.ups[1].all(func(s): return s in c3b)
		and c3st.ups[0].all(func(s): return not s in c3b) and c3st.downs[1].all(func(s): return not s in c3b),
		"career: three divisions, 3 up and 3 down at each step, sizes kept")
	# Walk-out: both teams line up along the halfway line, then run to their kick-off places.
	var wo := MatchFlow.new(0)
	var wom: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	wo.walk_out = true
	wo.start(wom, 1)
	var walk_messages := [wo.message]
	var lined := false
	var wticks := 0
	while wo.state == MatchFlow.State.WALK_OUT and wticks < 1200:
		wo.before_tick(wom)
		wticks += 1
		if wo.message != walk_messages[-1]: walk_messages.append(wo.message)
		if wo._walk.get("phase", "") == "lined_up" and not lined:
			lined = wom.players[0].position_pixels().round() == Vector2(31, 712) and wom.opponents.actors[9].movement.position_pixels().round() == Vector2(193, 681)
	_check(lined and wo.state == MatchFlow.State.KICK_OFF and walk_messages.slice(0, 2) == ["PLAYER 1 V COMPUTER", "FIRST HALF"] and wticks < MatchFlow.WALK_LIMIT,
		"walk-out: teams line up on the halfway line, then kick-off after %d updates" % wticks)
	# SCORER: the scoring side's last player on the ball, after "GOAL! -"; the report lists
	# scorers with their goals, two to a line.
	var sf := MatchFlow.new(0)
	var sm2: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	sf.scripted = true
	sf.start(sm2, 1)
	sf.player_names = [["K", "A.ONE", "B.TWO", "C.THREE", "D.FOUR", "E", "F", "G", "H", "I", "J"], []]
	var scorer_seen := []
	for goal_slot in [4, 2, 4]:
		sf.state = MatchFlow.State.PLAY
		sm2.has_ball = false
		sf.last_toucher = [0, goal_slot]
		sm2.v2_boundary = {"status": 3, "exit_position": Vector2i(456, -1), "hit_timer": 0}
		sm2.v2_events.append("goal")
		sf.after_tick(sm2)
		var first := sf.message
		for i in MatchFlow.SCORER_AFTER:
			sf.before_tick(sm2)
		scorer_seen.append([first, sf.message])
	var gmin := sf.goals.map(func(g): return sf.goal_minute(g))
	var want_scorers: String = "D.FOUR (%d, %d)\nB.TWO (%d)" % [gmin[0], gmin[2], gmin[1]]
	_check(scorer_seen[0] == ["GOAL! - PLAYER 1", "SCORER - D.FOUR"] and sf.scorers_text(0) == want_scorers and sf.scorers_text(1) == "",
		"SCORER message after the goal; report scorers %s" % sf.scorers_text(0))
	# Own goal (session 6): an away player's touch goes into the away goal. The bar names him
	# with no OG; the report lists him under the home side as "NAME(1 OG)", in scoring order.
	sf.player_names[1] = ["X", "G.FERGUSON", "Y"]
	sf.state = MatchFlow.State.PLAY
	sf.last_toucher = [1, 1]
	sf.touch_trail = []   # no home touch just before (else it's a deflection: MatchFlow.deflected_from)
	sm2.v2_boundary = {"status": 3, "exit_position": Vector2i(456, -1), "hit_timer": 0}
	sm2.v2_events.append("goal")
	sf.after_tick(sm2)
	for i in MatchFlow.SCORER_AFTER:
		sf.before_tick(sm2)
	gmin = sf.goals.map(func(g): return sf.goal_minute(g))
	want_scorers = "D.FOUR (%d, %d)  B.TWO (%d)\nG.FERGUSON (%d OG)" % [gmin[0], gmin[2], gmin[1], gmin[3]]
	_check(sf.message == "SCORER - G.FERGUSON" and sf.scorers_text(0) == want_scorers and sf.scorers_text(1) == "",
		"own goal: bar %s, report %s" % [sf.message, sf.scorers_text(0).replace("\n", " / ")])
	# 22 Dec: OG at each minute; a tired player's injury counted (it's in the log, not in discipline); the taker of a set piece.
	sf.goals.append(sf.goals[-1].duplicate())
	_check(sf.scorers_text(0).ends_with("G.FERGUSON (%d OG, %d OG)" % [gmin[3], gmin[3]]), "two own goals by one man: %s" % sf.scorers_text(0).replace("\n", " / "))
	sf.goals.pop_back()
	var hurt_before: Array = sf.report_stats().injuries
	sf.injury_log.append({"side": 1, "name": "TIRED", "serious": false})
	_check(sf.report_stats().injuries == [hurt_before[0], hurt_before[1] + 1], "a tired player's injury is in the report")
	sf.injury_log.pop_back()
	var sf_state: int = sf.state
	var sf_piece: Dictionary = sf._set_piece
	sf.state = MatchFlow.State.FREE_KICK
	sf._set_piece = {"kind": "free_kick", "team": 1, "index": 6}
	_check(sf.set_piece_taker() == [1, 7], "the other side's free kick: their taker is named")
	sf._set_piece = {"kind": "free_kick_wait", "team": 1}
	_check(sf.set_piece_taker() == [1, -1], "nobody named before he's chosen")
	sf.state = MatchFlow.State.PLAY
	_check(sf.set_piece_taker().is_empty(), "nor in play")
	sf.state = sf_state
	sf._set_piece = sf_piece
	# After a goal (original goal event $18ec0): the ball goes to the centre, everyone runs back
	# to his kick-off cell (no jump), then KICK_OFF_READY updates still before the kick-off.
	var rf := MatchFlow.new(0)
	var kom: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	rf.scripted = true  # the computer's kick-off routine kicks for both sides
	rf.start(kom, 1)
	var kick_wait := 0
	while rf.state != MatchFlow.State.PLAY and kick_wait < 2000:
		if rf.before_tick(kom):
			kom.tick(Vector2.ZERO, false)
			rf.after_tick(kom)
		kick_wait += 1
	kom.players[3].fixed_position = Vector2i(100, 1200) * 65536
	kom.v2_boundary = {"status": 3, "exit_position": Vector2i(456, -1), "hit_timer": 0}
	kom.v2_events.append("goal")
	rf.after_tick(kom)
	var biggest_jump := 0.0
	var ready_ticks := 0
	var rticks := 0
	while rf.state != MatchFlow.State.KICK_OFF and rticks < 2000:
		var before: Vector2 = kom.players[3].position_pixels()
		if rf.before_tick(kom):
			kom.tick(Vector2.ZERO, false)
		rf.after_tick(kom)
		if rf.state == MatchFlow.State.WALK_OUT:
			biggest_jump = maxf(biggest_jump, before.distance_to(kom.players[3].position_pixels()))
			if rf._walk.get("phase", "") == "ready":
				ready_ticks += 1
		rticks += 1
	_check(rf.state == MatchFlow.State.KICK_OFF and biggest_jump < 4.0 and ready_ticks == MatchFlow.KICK_OFF_READY and kom.ball == Vector2(456, 696),
		"after a goal: run back to places (largest step %.1f px), %d updates ready, then kick-off (%d updates)" % [biggest_jump, ready_ticks, rticks])
	# v2 nearest-to-ball selection: control moves to a clearly nearer man, not to one only a
	# little nearer; the original rule keeps the current man within 60 px.
	var picks := []
	for nearest_on in [false, true]:
		for gap in [30, 6]:
			var ns: GoalSimulation = load("res://scripts/simulation.gd").new(true)
			ns.v2_nearest_control = nearest_on
			ns.has_ball = false
			ns.trapped = false
			ns.passing_target = -1
			ns.controlled_index = 1
			ns.movement = ns.players[1]
			for i in ns.players.size():
				ns.players[i].fixed_position = Vector2i(100 + i * 70, 300) * 65536
			ns.ball = Vector2(500, 696)
			ns.ball_velocity = Vector2.ZERO
			ns.players[1].fixed_position = Vector2i(500, 696 + 50) * 65536
			ns.players[5].fixed_position = Vector2i(500, 696 - 50 + gap) * 65536
			ns.auto_activate_nearest(-1)
			picks.append(ns.controlled_index)
	_check(picks == [1, 1, 5, 1], "player selection: original keeps his man %s; v2 nearest switches only when clearly nearer %s" % [picks.slice(0, 2), picks.slice(2)])
	# Kick-off ($132ca): the human kicker walks onto the ball, aims with the stick and kicks with
	# fire; right is the table's soft tap to the man beside him, no stick a hard kick upfield.
	var ko_kicks := []
	for stick in [2, -1]:
		var kf2 := MatchFlow.new(0)
		var km2: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		kf2.start(km2, 1)  # PLAYER 1 loses the toss and kicks off
		var ko_waited := 0
		while kf2.state == MatchFlow.State.KICK_OFF and ko_waited < 400:
			kf2.input_direction = stick
			kf2.input_fire = ko_waited > 120
			if kf2.before_tick(km2):
				km2.tick(Vector2.ZERO, false)
				kf2.after_tick(km2)
			ko_waited += 1
		ko_kicks.append(Vector2(km2.ball_motion.velocity_fixed) / 65536.0)
	_check(ko_kicks[0].x > 1.0 and ko_kicks[0].x < 2.0 and absf(ko_kicks[0].y) < 0.5 and ko_kicks[1].y < -4.0,
		"kick-off: stick right taps it %s to the man beside him, no stick kicks it upfield %s" % ko_kicks)
	# After a goal nobody plays the ball until the kick-off: attackers and the keeper right by
	# the ball in the net leave it, and the ball drops on the centre spot and bounces.
	var gf2 := MatchFlow.new(0)
	gf2.scripted = true
	var gm2: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	gf2.start(gm2, 1)
	var gw := 0
	while gf2.state != MatchFlow.State.PLAY and gw < 2000:
		if gf2.before_tick(gm2):
			gm2.tick(Vector2.ZERO, false)
			gf2.after_tick(gm2)
		gw += 1
	gm2.ball = Vector2(456, -6)
	gm2.ball_velocity = Vector2.ZERO
	gm2.players[8].fixed_position = Vector2i(458, 6) * 65536
	gm2.opponents.actors[3].movement.fixed_position = Vector2i(462, 5) * 65536
	gm2.v2_boundary = {"status": 3, "exit_position": Vector2i(456, -1), "hit_timer": 0}
	gm2.v2_events.append("goal")
	gf2.after_tick(gm2)
	var kick_before := gm2.last_kick_frame
	var ball_still := true
	var peak := 0
	gw = 0
	while gf2.state != MatchFlow.State.KICK_OFF and gw < 2000:
		if gf2.before_tick(gm2):
			gm2.tick(Vector2.ZERO, false)
			gf2.after_tick(gm2)
		if gf2.state == MatchFlow.State.GOAL and (gm2.ball.distance_to(Vector2(456, -6)) > 12.0 or gm2.last_kick_frame != kick_before):
			ball_still = false
		if gf2.state == MatchFlow.State.WALK_OUT:
			peak = maxi(peak, gm2.ball_motion.height_fixed >> 16)
		gw += 1
	_check(ball_still and peak >= 20 and gm2.ball.round() == Vector2(456, 696),
		"after a goal the ball stays in the net untouched, then drops on the centre spot (bounce %d px)" % peak)
	# Fire on release ($1aeba): a tap kicks when let go, a long hold with the stick passes,
	# a long hold without it keeps the ball.
	var release_results := []
	for case in [[4, Vector2.UP], [23, Vector2.RIGHT], [23, Vector2.ZERO]]:
		var frs: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		frs.opponents_enabled = false
		frs.v2_dribble = true
		frs.v2_release_fire = true
		for i in 40:
			frs.tick(Vector2.UP, false)
		var what := "kept"
		var kicked_while_held := false
		for t in 40:
			var held: bool = t >= 2 and t < 2 + int(case[0])
			var k0 := frs.last_kick_frame
			frs.tick(Vector2.UP if t < 2 else case[1], held)
			if frs.last_kick_frame != k0:
				kicked_while_held = kicked_while_held or held
				what = frs.pass_kind if frs.pass_kind in ["shot", "chip"] else "pass"
				break
			if frs.passing_target >= 0:
				what = "pass"
				break
		release_results.append(what if not kicked_while_held else "kicked on press")
	_check(release_results[0] == "shot" and release_results[1] == "pass" and release_results[2] == "kept",
		"fire on release: tap %s, hold + stick %s, hold alone %s" % release_results)
	# Chip gesture (simulation.gd chip_direction, what the chip button plays): while dribbling,
	# stick one way then straight to the opposite without fire chips the low ball at once.
	var chip_results := []
	for gap in 4:
		var cs: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		cs.opponents_enabled = false
		cs.v2_dribble = true
		cs.v2_release_fire = true
		for i in 40:
			cs.tick(Vector2.UP, false)
		for t in gap:
			cs.tick(Vector2.UP, false)
		cs.tick(Vector2.UP, false)
		cs.tick(Vector2.DOWN, false)
		chip_results.append(cs.pass_kind)
	_check(chip_results == ["chip", "chip", "chip", "chip"], "chip gesture while dribbling chips: %s" % [chip_results])
	# v2 pitch condition: a poor pitch's goalmouth mud slows a rolling ball; the same club gives
	# the same pitch; a good pitch has no patches.
	var PitchWear = load("res://scripts/match/v2_pitch.gd")
	var poor = PitchWear.new()
	poor.setup(2, "Test Town")
	var again = PitchWear.new()
	again.setup(2, "Test Town")
	var good = PitchWear.new()
	good.setup(0, "Test Town")
	var rolled := []
	for pw in [good, poor]:
		var bm := OriginalBallMotion.new()
		bm.position_fixed = Vector2i(456 << 16, 70 << 16)
		bm.velocity_fixed = Vector2i(0, -(3 << 16))
		for i in 25:
			bm.tick()
			pw.after_tick(bm)
		rolled.append(70 - (bm.position_fixed.y >> 16))
	_check(poor.mud_at(Vector2(456, 40)) > 100 and good.mud.count(0) == good.mud.size() and poor.mud == again.mud and poor.bumps == again.bumps
		and rolled[1] < rolled[0], "pitch condition: goalmouth mud %d; ball rolled %d px on a good pitch, %d on a poor one" % [poor.mud_at(Vector2(456, 40)), rolled[0], rolled[1]])
	# v2 grounds: the track found on each side (about 94 columns, under the stand's 49), the
	# stands moved over it; the picture's size unchanged; the tunnel's rows not copied.
	var Ground = load("res://scripts/match/v2_ground.gd")
	for pn in ["vnorm1.pit", "vmuddy1.pit", "hnorm1.pit"]:
		if not pitch_pictures.has(pn):
			_check(false, "ground: pitch picture %s decoded" % pn)
			continue
		var pic: Image = pitch_pictures[pn]
		pic.convert(Image.FORMAT_RGBA8)
		var horiz: bool = str(pn).begins_with("h")
		var strip := pic.get_region(Rect2i(0, 0, pic.get_width(), Ground.BAND)) if horiz else pic.get_region(Rect2i(0, 0, Ground.BAND, pic.get_height()))
		if horiz:
			strip.rotate_90(COUNTERCLOCKWISE)
		var info: Dictionary = Ground._measure(strip)
		var gr = Ground.new()
		gr.by_club(0)
		var built: Image = gr.apply(pic, horiz)
		# Share of the track's colour over its columns, in 8 lines across, before and after.
		var before := 0
		var left := 0
		var seen := 0
		if not info.is_empty():
			for k in 8:
				var along: int = (pic.get_width() if horiz else pic.get_height()) * (k + 1) / 10
				for x in range(info.a, info.b + 1):
					var at := Vector2i(along, x) if horiz else Vector2i(x, along)
					seen += 1
					if (pic.get_pixelv(at).to_rgba32() >> 8) == info.track: before += 1
					if (built.get_pixelv(at).to_rgba32() >> 8) == info.track: left += 1
		left = 100 * left / maxi(seen, 1)
		before = 100 * before / maxi(seen, 1)
		var tunnel := 0
		if not info.is_empty():
			for v in info.odd:
				tunnel += v
		_check(not info.is_empty() and info.b - info.a > 80 and info.stand >= 40 and before > 60 and left < 25 and built.get_size() == pic.get_size()
			and tunnel > 40 and tunnel < 140,
			"ground %s: track %s, stand %s, slope %.2f, tunnel rows %d, track colour %d%% -> %d%%" % [pn, "%d-%d" % [info.get("a", -1), info.get("b", -1)], info.get("stand"), info.get("slope", 0.0), tunnel, before, left])
	# Headers and overhead kicks ($1a6f2): a tap with the ball 12+ high starts a header; the stick
	# reversed against a direction held 3+ updates, ball 12+ high within 84 px, an overhead kick.
	var air_results := []
	for case in ["header", "overhead"]:
		var hs: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		hs.opponents_enabled = false
		hs.v2_release_fire = true
		hs.v2_slide.enabled = true
		var steps := [[Vector2.ZERO, false], [Vector2.ZERO, true], [Vector2.ZERO, false]] if case == "header" else [[Vector2.UP, false], [Vector2.UP, false], [Vector2.UP, false], [Vector2.UP, false], [Vector2.DOWN, false]]
		for i in steps.size():
			hs.ball_motion.position_fixed = hs.movement.fixed_position + Vector2i(0, -(6 << 16))
			hs.ball_motion.velocity_fixed = Vector2i.ZERO
			hs.ball_motion.height_fixed = 28 << 16
			hs.ball_motion.vertical_velocity_fixed = 0
			hs.tick(steps[i][0], steps[i][1])
		var began: bool = hs.v2_slide.active() or hs.v2_slide.touched
		var struck: bool = hs.v2_slide.touched
		for i in 40:
			hs.tick(Vector2.ZERO, false)
			struck = struck or hs.v2_slide.touched
		air_results.append("%s %s" % ["began" if began else "no start", "struck" if struck else "no contact"])
	_check(air_results == ["began struck", "began struck"], "header: %s; overhead kick: %s" % air_results)
	# Near goal the tap is the original's aimed shot ($1af84 -> $14cfa): at the open side of the
	# goal, lifted from the distance, no aftertouch; far out the ordinary kick with 25 updates.
	var ts: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	ts.opponents_enabled = false
	ts.v2_release_fire = true
	ts.movement.fixed_position = Vector2i(430 << 16, 80 << 16)
	ts.ball_motion.position_fixed = Vector2i(430 << 16, 76 << 16)
	ts.v2_tap_shot()
	var near_v := ts.ball_motion.velocity_fixed
	var near_lift := ts.ball_motion.vertical_velocity_fixed
	var near_touch := ts.aftertouch.remaining
	ts.movement.fixed_position = Vector2i(456 << 16, 400 << 16)
	ts.ball_motion.position_fixed = Vector2i(456 << 16, 396 << 16)
	ts.v2_tap_shot()
	_check(near_v.y < 0 and near_v.x > 0 and near_lift > 0 and near_touch == 0 and ts.aftertouch.remaining == 25,
		"tap near goal: aimed shot (%d, %d) lift %d, aftertouch %d; far out aftertouch %d" % [near_v.x >> 16, near_v.y >> 16, near_lift, near_touch, ts.aftertouch.remaining])
	# Full time (session 6 frames 12200-12235): CONTINUE and MATCH REPORT only; half time has QUIT.
	var ms: Control = load("res://scripts/ui/amiga/match_screen.gd").new()
	ms.state = 2  # BREAK
	var half_ids: Array = ms._areas().map(func(a): return a[1])
	ms.full_time = true
	var full_ids: Array = ms._areas().map(func(a): return a[1])
	ms.free()
	_check(half_ids == ["resume", "report", "quit"] and full_ids == ["resume", "report"],
		"match screen buttons: half time %s, full time %s" % [half_ids, full_ids])
	# Penalties ($1ddf2/$1d7fa): ball on the original spot, everyone else out of the area, the
	# taker runs up and strikes it towards the goal.
	for pen_team in [0, 1]:
		var pm2: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		var pf := MatchFlow.new(0)
		pf.scripted = true
		pf.start(pm2, 1)
		pf._restart = {"kind": "penalty", "team": pen_team, "spot": MatchFlow.PENALTY_SPOTS[pen_team]}
		pf._start_penalty(pm2)
		var pen_top: bool = pen_team == 0
		var on_pen_spot := pm2.ball.round() == Vector2(456, 136 if pen_top else 1256)
		var in_area := 0
		for m in pm2.players + pm2.opponents.actors.map(func(a): return a.movement):
			var q: Vector2 = m.position_pixels()
			if q.x > 192 and q.x < 720 and (q.y < 216 if pen_top else q.y > 1176) and q.distance_to(pm2.ball) > 50: in_area += 1
		var pticks := 0
		while pf.state == MatchFlow.State.PENALTY and pticks < 400:
			pf.before_tick(pm2)
			pticks += 1
		var pv := Vector2(pm2.ball_motion.velocity_fixed) / 65536.0
		_check(on_pen_spot and in_area == 0 and pf.state == MatchFlow.State.PLAY and (pv.y < -5 if pen_top else pv.y > 5),
			"penalty for side %d: ball on the spot, area clear, struck at goal after %d updates" % [pen_team, pticks])
	# Direct free kick ($1d404/$1d2e8): a wall between the ball and the goal; the computer taker
	# passes to a free team-mate.
	var kf := MatchFlow.new(0)
	var km: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	kf.scripted = true
	kf.start(km, 1)
	kf._restart = {"kind": "free_kick", "team": 1, "spot": Vector2(456, 1100)}
	kf._start_free_kick(km)
	var walled := 0
	for m in km.players:
		var q: Vector2 = m.position_pixels()
		if q.y > 1100 and q.y < 1300 and absf(q.x - 456) < 60: walled += 1
	var kticks := 0
	while kf.state == MatchFlow.State.FREE_KICK and kticks < 600:
		kf.before_tick(km)
		kticks += 1
	_check(kf._set_piece.is_empty() and kf.state == MatchFlow.State.PLAY and walled >= 4 and km.opponents.owner > 0
		and km.ball_motion.velocity_fixed != Vector2i.ZERO,
		"direct free kick: %d players in the wall, computer passes after %d updates" % [walled, kticks])
	# Corners: both teams on their corner cells, ball on the original spot, then the kick
	# (computer plan for scripted runs) sends it towards the box.
	for corner_team in [0, 1]:
		var cm2: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		cm2.opponents_enabled = true
		var cf := MatchFlow.new(0)
		cf.scripted = true
		cf.start(cm2, 1)
		cf.state = MatchFlow.State.OUT
		cf._timer = 1
		var top: bool = corner_team == 0  # the home side attacks the top goal
		cf._restart = {"kind": "corner", "team": corner_team, "spot": Vector2(906.0, 6.0 if top else 1386.0)}
		cf.before_tick(cm2)
		var on_spot := cm2.ball.round() == Vector2(908, 4 if top else 1388) and cf.state == MatchFlow.State.CORNER
		var ticks := 0
		var crowd := 0  # players of both sides within 250 px of that goal at the kick (they walk there: corner_walk)
		while cf.state == MatchFlow.State.CORNER and ticks < 600:
			crowd = 0
			for m in cm2.players + cm2.opponents.actors.map(func(a): return a.movement):
				if m.position_pixels().distance_to(Vector2(456, 0 if top else 1392)) < 250: crowd += 1
			cf.before_tick(cm2)
			ticks += 1
		var v := Vector2(cm2.ball_motion.velocity_fixed) / 65536.0
		_check(on_spot and crowd >= 8 and cf.state == MatchFlow.State.PLAY and v.x < 0 and cm2.ball_motion.vertical_velocity_fixed > 0,
			"corner for side %d: ball on the spot, %d players in the area, kicked in after %d updates" % [corner_team, crowd, ticks])
	# Goal kicks ($183b6/$1a1b0): the keeper places the ball on the six-yard line and clears it
	# upfield; the other players wait on their goal-kick cells.
	for kick_team in [0, 1]:
		var gm: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		var gf := MatchFlow.new(0)
		gf.scripted = true
		gf.start(gm, 1)
		gf.state = MatchFlow.State.OUT
		gf._timer = 1
		var bottom: bool = kick_team == 0  # the home side defends the bottom goal
		gf._restart = MatchFlow.restart_for({"exit_position": Vector2i(300, 1393 if bottom else -1)}, kick_team, false)
		var right_kind: bool = gf._restart.kind == "goal_kick" and int(gf._restart.team) == kick_team
		gf.before_tick(gm)
		var placed := false
		var gticks := 0
		while gf.state == MatchFlow.State.GOAL_KICK and gticks < 600:
			gf.before_tick(gm)
			gticks += 1
			placed = placed or gm.ball.round() == Vector2(348, 1326 if bottom else 66)
		var gv := Vector2(gm.ball_motion.velocity_fixed) / 65536.0
		_check(right_kind and placed and gf.state == MatchFlow.State.PLAY and (gv.y < 0 if bottom else gv.y > 0),
			"goal kick for side %d: ball placed on the six-yard line, cleared upfield after %d updates" % [kick_team, gticks])
	# Throw-ins ($1c876/$1c3f6): the thrower on the line with the ball in his hands, team-mates
	# close by; the computer throws to a free team-mate and the ball comes back into play.
	for throw_team in [0, 1]:
		var tm: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		var tf := MatchFlow.new(0)
		tf.scripted = true
		tf.start(tm, 1)
		tf.state = MatchFlow.State.OUT
		tf._timer = 1
		tf._restart = MatchFlow.restart_for({"exit_position": Vector2i(912, 500)}, throw_team, true)
		var throw_kind: bool = tf._restart.kind == "throw_in" and int(tf._restart.team) == throw_team
		tf.before_tick(tm)
		var held := false
		var tticks := 0
		while tf.state == MatchFlow.State.THROW_IN and tticks < 400:
			tf.before_tick(tm)
			tticks += 1
			held = held or (tm.ball_motion.height_fixed >> 16) == 24
		var near := 0
		var mates: Array = tm.players if throw_team == 0 else tm.opponents.actors.map(func(a): return a.movement)
		for m in mates:
			if m.position_pixels().distance_to(Vector2(912, 500)) < 140: near += 1
		var tv := Vector2(tm.ball_motion.velocity_fixed) / 65536.0
		var receiver := tm.passing_target >= 0 if throw_team == 0 else tm.opponents.owner > 0
		_check(throw_kind and held and tf.state == MatchFlow.State.PLAY and tv.x < 0 and near >= 2 and receiver and tm.v2_boundary.status == 1,
			"throw-in for side %d: ball in the thrower's hands, %d team-mates near, thrown in after %d updates" % [throw_team, near, tticks])
	# Dribble ($1ac52/$1af68): a slow dribble turned through 90 degrees keeps the ball (pull-back),
	# where v1's lab rule kicks it on in the old facing and loses it.
	var kept_ball := []
	for flag in [false, true]:
		var dm: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		dm.v2_dribble = flag
		var dme: OriginalLocomotion = dm.movement
		dme.fixed_position = Vector2i(456 << 16, 900 << 16)
		dme.direction = 0
		dme.speed_fixed = 0
		dm.ball_motion.position_fixed = Vector2i(456 << 16, 893 << 16)
		dm.has_ball = true
		var far := 0.0
		for t in 50:
			dm.tick(Vector2.UP if t < 10 else Vector2.RIGHT, false)
			if t >= 10: far = maxf(far, Vector2(dm.ball_motion.position_fixed - dme.fixed_position).length() / 65536.0)
		kept_ball.append(far < 25.0 and dm.has_ball)
	_check(kept_ball == [false, true], "original dribble keeps the ball on a slow turn (lab rule loses it)")
	# Pass reception ($1abe8 -> $1ac52 in the same update): a receiver carrying on in the pass's
	# direction keeps the ball close; the lab rule lets it run off him.
	var received_gap := []
	for flag in [false, true]:
		var rm: GoalSimulation = load("res://scripts/simulation.gd").new(true)
		rm.v2_dribble = flag
		rm.movement.fixed_position = Vector2i(456 << 16, 900 << 16)
		rm.movement.direction = 0
		rm.ball_motion.position_fixed = Vector2i(456 << 16, 893 << 16)
		rm.has_ball = true
		var mate_index := 3 if rm.controlled_index != 3 else 4
		rm.players[mate_index].fixed_position = Vector2i(456 << 16, 780 << 16)
		rm.players[mate_index].direction = 4
		for i in rm.players.size():
			if i != mate_index and i != rm.controlled_index:
				rm.players[i].fixed_position = Vector2i((100 + i * 20) << 16, 1300 << 16)
		rm.attempt_pass()
		var got := -1
		for t in 60:
			rm.tick(Vector2.UP if got >= 0 else Vector2.ZERO, false)
			if got < 0 and rm.controlled_index == mate_index and rm.has_ball: got = t
			if got >= 0 and t == got + 12: break
		received_gap.append(Vector2(rm.ball_motion.position_fixed - rm.movement.fixed_position).length() / 65536.0 if got >= 0 else 999.0)
	_check(received_gap[0] > 20.0 and received_gap[1] < 12.0,
		"pass receiver keeps the ball (%.0f px with the original rule, %.0f px lab)" % [received_gap[1], received_gap[0]])
	# PICK/VIEW TEAMS changes a copy of the team for this match only.
	var best_before = Settings.get_value("match", "best_eleven")
	Settings.set_value("match", "best_eleven", false)   # the team files' own line-ups here
	var real_selected: Array = OriginalAssets.selected.duplicate()
	OriginalAssets.select_teams("european.tms:Aberdeen", "english.tms:Arsenal")
	var copy := OriginalAssets.match_team_copy(0)
	copy.default_tactic = 1
	copy.players[0].shirt = 99
	var untouched: TeamFile.Team = Teams.find("european.tms:Aberdeen")
	var copy_used := OriginalAssets.side_team(0) == copy and untouched != copy and untouched.players[0].shirt != 99
	OriginalAssets.select_teams(real_selected[0], real_selected[1])
	_check(copy_used and OriginalAssets.match_team == [null, null], "match team copy is used for the match and leaves the team file alone")
	var fx := SoundBank.effects()
	_check(fx.size() == 54 and fx[25].sample == 5 and fx[25].period == [226, 226, 4] and fx[6].sample == 3 and fx[9].sample == 4,
		"sound effect records from master.dex (kick, whistle, bounce)")
	# Played speed: original sample values a second = held values a second / HOLD = Paula's rate
	# (1.2.6-1.2.8 played everything 4x slow).
	var held_rate := 22050 * SoundBank.HOLD
	var played_rate := held_rate * SoundBank.pitch_for(428, held_rate) / SoundBank.HOLD
	_check(absf(played_rate - SoundBank.PAL_CLOCK / 428.0) < 1.0, "samples play at Paula's rate (period 428: 8287 Hz, not 4x slow)")
	_test_team_edits()
	var real_settings := Settings.PATH
	Settings.PATH = "user://settings_test.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	_check(Settings.get_value("match", "length") == 1 and Settings.get_value("keys", "fire") == [], "settings defaults")
	Settings.set_value("keys", "fire", [KEY_J])
	Settings.set_value("match", "zoom", 1.5)
	Settings.reread()
	_check(Settings.get_value("keys", "fire") == [KEY_J] and is_equal_approx(float(Settings.get_value("match", "zoom")), 1.5), "settings saved and reloaded")
	# v2 (owner, 12 Dec): a tactic and line-up chosen on PICK/VIEW TEAMS is remembered for the
	# team's next match; the team file is untouched; a line-up that no longer fits is ignored.
	Settings.set_value("match", "best_eleven", false)   # a new settings file: off again
	OriginalAssets.remember_lineups = true
	OriginalAssets.select_teams("european.tms:Aberdeen", "english.tms:Arsenal")
	var pick := OriginalAssets.match_team_copy(0)
	var file_tactic: int = Teams.find("european.tms:Aberdeen").default_tactic
	pick.default_tactic = (file_tactic + 1) % 4
	var s0 := pick.players[0].shirt
	pick.players[0].shirt = pick.players[1].shirt
	pick.players[1].shirt = s0
	OriginalAssets.match_team_changed(0)
	Settings.reread()
	OriginalAssets.select_teams("european.tms:Aberdeen", "english.tms:Arsenal")
	var next_match := OriginalAssets.side_team(0)
	var kept := next_match != null and next_match.default_tactic == (file_tactic + 1) % 4 and next_match.players[1].shirt == s0 \
		and Teams.find("european.tms:Aberdeen").default_tactic == file_tactic and OriginalAssets.match_team_copy(0) == next_match \
		and OriginalAssets.side_team(1).default_tactic == Teams.find("english.tms:Arsenal").default_tactic
	var bad: Dictionary = Settings.get_value("match", "lineups").duplicate(true)
	bad["european.tms:Aberdeen"].players[0][0] = "NOBODY"
	Settings.set_value("match", "lineups", bad)
	OriginalAssets.select_teams("european.tms:Aberdeen", "english.tms:Arsenal")
	_check(kept and OriginalAssets.side_team(0).default_tactic == file_tactic, "a team's tactic and line-up are remembered for its next match; one that no longer fits is ignored")
	Settings.set_value("match", "best_eleven", best_before)
	OriginalAssets.remember_lineups = false
	OriginalAssets.select_teams(real_selected[0], real_selected[1])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.PATH = real_settings
	Settings.reread()
	_check(MatchFlow.durations() == [3000, 9000, 15000, 30000, 60000] and MatchFlow.speeds() == [150, 200, 250, 300, 320],
		"match lengths and speed options from master.dex")
	var anim := OriginalAssets.keeper_animation()
	_check(anim.tables.high_standing.poses.size() == 24 and anim.carry_offsets.running.size() == 56, "keeper animation tables from master.dex")
	# A ball caught in a high dive, ends changed: the turned frame's own place, up at his hands
	# (owner, 10 Dec: it showed at his feet), and the high dive's own anchor.
	var hd: Array = anim.tables.high_diving.poses
	var caught_at = PoseTurn.save_ball("high_diving", int(hd[5]), true)
	var turned_hd: Array = PoseTurn.half_turned(int(hd[5]), "high_diving")
	# The view across (29 Dec): dives go up and down the screen, his hands the way he goes, the other way in the other half.
	for kind in ["low_diving", "high_diving"]:
		var flat: Array = PoseTurn._tables()[kind].poses
		for i in 16:
			var goes_up := i / 4 in [0, 2]      # directions 5 and 7, left in the upright view, are up in this one
			for half in 2:
				var f := V2KeeperAcross.frame(kind, int(flat[i]), half == 1)
				if i % 4 < 2:
					_check(not f.is_empty() and not f.has("cell"), "across: %s frame %d is an upright picture" % [kind, i])
				else:
					_check(f.has("cell") and (f.ball.y < -6.0) == (goes_up != (half == 1)) and absf(f.ball.x) < 5.0, "across: %s frame %d reaches up or down the screen, half %d (%s)" % [kind, i, half + 1, f.get("ball")])
	_check(caught_at is Vector2 and caught_at.y < -10.0 and turned_hd[1] == Vector2(anim.tables.high_diving.anchors[9][0], anim.tables.high_diving.anchors[9][1]),
		"keeper's caught ball with the ends changed: at his hands %s, high dive anchor %s" % [caught_at, turned_hd[1]])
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
	var refs := Referees.decode(d1.read("master.dex"))
	_check(refs.size() == 16 and refs[0].name == "David Nigg" and refs[9].name == "R.Milford" and refs[15].name == "R.Hart"
		and refs[9].values == [95, 1, 4, 11] and refs[5].values[0] == 85, "16 referees read from master.dex")
	_check(TeamFile.max_speed(0, 250) == 125 and TeamFile.max_speed(200, 400) == 360 and TeamFile.max_speed(0, 100) == 120, "max speed clamps")

	var sections := ""
	for lang in ["eng", "fre", "ger", "ita", "spa", "nor"]:
		var gt := GameText.decode(d1.read("text." + lang))
		_check(gt.sections.has("MainMenu") and gt.sections["MainMenu"].size() == 8, "text.%s has an 8-item main menu" % lang)
		var names := ",".join(gt.order)
		if sections == "":
			sections = names
		_check(names == sections, "text.%s has the same sections as English" % lang)


## The 2026/27 career engine (scripts/career26) on made-up clubs (no owner data in the project).
func _test_career26() -> void:
	# CSV with quotes; ranges.
	var csv := C26Pack.parse_csv("a,b,c
1,\"x, y\",\"say \"\"hi\"\"\"
2,,z
")
	_check(csv.size() == 2 and csv[0].b == "x, y" and csv[0].c == "say \"hi\"" and csv[1].b == "" and C26Pack.positions("3-6") == [3, 4, 5, 6] and C26Pack.positions("") == [],
		"career26: CSV quotes and ranges")
	# A made-up pack shaped like the English pyramid.
	var sizes := [20, 24, 24, 24, 24]
	var names := ["First Division", "Second Division", "Third Division", "Fourth Division", "Non-League Premier"]
	var rules_rows := ["division,tier,clubs,matches_per_club,win_points,draw_points,loss_points,automatic_promotion,playoff_positions,playoff_winners,relegation_positions,notes",
		"First Division,1,20,38,3,1,0,,,0,18-20,", "Second Division,2,24,46,3,1,0,1-2,3-8,1,22-24,", "Third Division,3,24,46,3,1,0,1-2,3-6,1,21-24,",
		"Fourth Division,4,24,46,3,1,0,1-3,4-7,1,23-24,", "Non-League Premier,5,24,46,3,1,0,1,2-7,1,21-24,"]
	var team_rows := ["team_id,team_name,country,division,tier,season"]
	for d in 5:
		for i in sizes[d]:
			team_rows.append("t%d_%02d,Club %d-%d,England,%s,%d,2026/27" % [d + 1, i, d + 1, i, names[d], d + 1])
	var round_rows := ["cup_id,round_order,round_name,entry,legs,draw_resolution"]
	var fa := ["Qualifying 4", "Round 1", "Round 2", "Round 3", "Round 4", "Round 5", "Quarter-final", "Semi-final", "Final"]
	for i in fa.size():
		round_rows.append("FA,%d,%s,,1,extra_time_penalties" % [i + 6, fa[i]])
	var efl := ["Preliminary", "Round 1", "Round 2", "Round 3", "Round 4", "Quarter-final", "Semi-final", "Final"]
	for i in efl.size():
		round_rows.append("EFL,%d,%s,,%d,penalties" % [i + 1, efl[i], 2 if efl[i] == "Semi-final" else 1])
	var files := {"Teams.csv": "
".join(team_rows), "League_Rules.csv": "
".join(rules_rows), "Cup_Rounds.csv": "
".join(round_rows)}
	var pack := C26Pack.from_texts(files)
	var bad_files := files.duplicate()
	bad_files["Teams.csv"] = "
".join(team_rows.slice(0, team_rows.size() - 1))
	var bad := C26Pack.from_texts(bad_files)
	_check(pack.ok and pack.teams.size() == 116 and pack.divisions[1].playoff == [3, 4, 5, 6, 7, 8] and not bad.ok and "Non-League Premier: 23 clubs, the rules say 24" in bad.errors,
		"career26: pack read and checked %s" % [bad.get("errors", [])])
	# Tie-breaks: a and b level on points and goal difference, a scored more; c and d level on
	# everything but c beat d (head-to-head).
	var res := [{"home": "a", "away": "x", "hg": 3, "ag": 1}, {"home": "b", "away": "x", "hg": 2, "ag": 0},
		{"home": "c", "away": "d", "hg": 1, "ag": 0}, {"home": "d", "away": "x", "hg": 1, "ag": 0}]
	var tb := C26Table.rows(["d", "c", "b", "a", "x"], res, [3, 1, 0], ["points", "goal_difference", "goals_scored", "head_to_head_points"])
	var tb_order := tb.map(func(r): return r.team)
	_check(tb_order == ["a", "b", "c", "d", "x"], "career26: table tie-breaks (goals scored, head-to-head) %s" % [tb_order])
	# Fixtures: each pair twice, home and away; nobody twice in a round.
	var rr_rng := RandomNumberGenerator.new()
	rr_rng.seed = 7
	var rr := C26Season._round_robin(["p", "q", "r", "s", "t", "u"], rr_rng)
	var pairs := {}
	var clash := false
	for rnd in rr:
		var seen := {}
		for m in rnd:
			clash = clash or seen.has(m.home) or seen.has(m.away)
			seen[m.home] = true
			seen[m.away] = true
			pairs[m.home + ">" + m.away] = int(pairs.get(m.home + ">" + m.away, 0)) + 1
	_check(rr.size() == 10 and pairs.size() == 30 and pairs.values().all(func(v): return v == 1) and not clash,
		"career26: double round robin, each pair home and away once")
	for size in [13, 14, 15, 20]:   # turns at home and away, with an odd number too
		var turns := {}
		var most := 0
		for rnd in C26Season._round_robin(range(size).map(func(i): return "t%d" % i), rr_rng):
			for m in rnd:
				for e in [[m.home, 1], [m.away, -1]]:
					var x: int = turns.get(e[0], 0)
					turns[e[0]] = x + e[1] if x * e[1] > 0 else e[1]
					most = maxi(most, absi(turns[e[0]]))
		_check(most <= 3, "career26: %d clubs, at most three home or away matches in a row (%d)" % [size, most])
	# A whole season and two rollovers; play-off brackets; cups; save and load.
	Settings.set_value("teams", "non_league", false)   # the Non-League Premier as a pool; with it played: pyramid_probe.gd
	var car := C26Career.start(pack, "", 99)
	car.simulate_season()
	var champ_po: Dictionary = car.season.s.playoffs.get("Second Division", {})
	var elim: Array = champ_po.get("stages", [{}])[0].get("ties", [])
	var po_order: Array = champ_po.get("order", [])
	var elim_ok := elim.size() == 2 and elim.all(func(t): return po_order.find(t.legs[0].home) < po_order.find(t.legs[0].away))
	var elim_pairs := elim.map(func(t): return [po_order.find(t.a) + 1, po_order.find(t.b) + 1])
	var semis: Array = champ_po.get("stages", [{}, {}])[1].get("ties", [])
	var semi_third := semis.filter(func(t): return po_order.find(t.b) == 2 or po_order.find(t.a) == 2)
	var fa_rounds: Array = car.season.s.cups.FA.rounds.map(func(r): return r.ties.size())
	var efl_rounds: Array = car.season.s.cups.EFL.rounds.map(func(r): return r.ties.size())
	var entry := car.next_season()
	var saved := car.to_dict()
	var again := C26Career.from_dict(JSON.parse_string(JSON.stringify(saved)))
	again.simulate_season()
	var entry2 := again.next_season()
	_check(elim_ok and elim_pairs == [[5, 8], [6, 7]] and semi_third.size() == 1 and fa_rounds == [40, 20, 32, 16, 8, 4, 2, 1]
		and efl_rounds[0] == 35 and efl_rounds[-1] == 1 and entry.errors.is_empty() and entry2.errors.is_empty()
		and again.season.s.divisions.map(func(d): return d.teams.size()) == sizes.slice(0, 4) and again.history.size() == 2
		and again.season.s.feeder.size() == 24 and not car.season.s.playoffs.has("Non-League Premier"),
		"career26: season, play-offs %s, FA %s, EFL %s, rollovers %s %s" % [elim_pairs, fa_rounds, efl_rounds, entry.errors, entry2.errors])
	_test_career26_play(pack)


## The 2026/27 career's screens and the player's match (C26View, C26Career.match_setup,
## record_played, MatchFlow.carried) on the made-up pack.
func _test_career26_play(pack: Dictionary) -> void:
	var before := C26Career.slot
	C26Career.slot = "run_tests"
	var c := C26Career.start(pack, "t2_00", 5)
	var gone := c.run_to_next()
	var m := c.pending()
	var ok_first: bool = not m.is_empty() and (m.home == "t2_00" or m.away == "t2_00")
	c.match_setup(m)
	var swapped: bool = m.away == "t2_00"
	c.save(C26Career.slot)
	var day := int(c.season.s.day)
	# The club (side 0) wins 3-1.
	C26Career.record_played(m, swapped, [3, 1], false, [])
	var after := C26Career.load_slot(C26Career.slot)
	var last := C26View.club_last(after)
	var club_goals: int = (last.hg if last.home == "t2_00" else last.ag) if not last.is_empty() else -1
	var other_goals: int = (last.ag if last.home == "t2_00" else last.hg) if not last.is_empty() else -1
	var day_rows := C26View.day_rows(after, day)
	_check(ok_first and int(m.extra) == 0 and m.carried == [0, 0] and club_goals == 3 and other_goals == 1 and int(after.season.s.day) == day + 1
		and day_rows.size() > 2 and day_rows[0].heading and day_rows.any(func(r): return r.get("mine", false)),
		"career26 play: the club's match recorded the right way round (days gone %d, day %d, rows %d)" % [gone, day, day_rows.size()])
	# A second leg: the first leg's goals carried, extra time then penalties.
	c.season.s.cups["X"] = {"name": "TEST CUP", "rounds": [{"name": "Semi-final", "ties": [{"a": "p", "b": "q", "settle": "aggregate_extra_time_penalties",
		"legs": [{"home": "p", "away": "q", "played": true, "hg": 2, "ag": 0}, {"home": "q", "away": "p", "played": false, "hg": 0, "ag": 0}]}]}]}
	var leg2 := c.match_setup({"kind": "cup", "ref": ["X", 0, 0, 1], "home": "q", "away": "p", "settle": "aggregate_extra_time_penalties"})
	var shield := c.match_setup({"kind": "cup", "ref": ["X", 0, 0, 0], "home": "p", "away": "q", "settle": "penalties"})
	var sides := C26Career.match_extra(leg2, true)
	var flow := MatchFlow.new(1)
	flow.score = [1, 1]
	flow.carried = [1, 0]
	var unlevel := flow._level()
	flow.carried = [1, 1]
	_check(leg2.extra == 2 and leg2.carried == [0, 2] and sides.carried == [2, 0] and shield.extra == 3 and not unlevel and flow._level(),
		"career26 play: second leg carries %s, English Super Cup straight to penalties" % [leg2.carried])
	# Views: competitions, cup rows, next matches in day order, history after a season.
	after.simulate_season()
	var comps := C26View.competitions(after)
	var fa_rows := C26View.competition_rows(after, "FA")
	var po_rows := C26View.competition_rows(after, "po:Second Division")
	after.next_season()
	var hist := C26View.history_rows(after)
	var nxt := C26View.club_next(after, 5)
	var in_order := true
	for i in range(1, nxt.size()):
		in_order = in_order and nxt[i].day >= nxt[i - 1].day
	_check("FA" in comps and "EFL" in comps and "po:Second Division" in comps and fa_rows.size() > 20 and po_rows.any(func(r): return String(r.text).begins_with("WINNERS"))
		and hist[0].text == "2026/27" and hist.size() > 10 and nxt.size() == 5 and in_order and C26View.ordinal(22) == "22ND" and C26View.ordinal(12) == "12TH",
		"career26 play: views (competitions %s, history %d rows)" % [comps, hist.size()])
	_test_career26_market(pack)
	_test_career26_stats()
	DirAccess.remove_absolute(C26Career.DIR.path_join("run_tests.json"))
	C26Career.slot = before


## OpenSWOS squads into Goal! teams (scripts/career26/c26_squads.gd), on a made-up club.
func _test_career26_squads() -> void:
	var swos_players := []
	var positions := [0, 1, 2, 3, 3, 4, 5, 6, 6, 7, 7, 0, 3, 6, 7, 1]
	for i in positions.size():
		swos_players.append({"player_name": "PLAYER %d" % i, "position": positions[i], "shirt_number": i + 2, "price": 10 + i,
			"passing": i % 16, "velocity": 3, "heading": 8, "tackling": 15 - i % 16, "control": 5, "speed": 11, "finishing": i % 7})
	var entry := {"team": {"team_name": "MANCHESTER RED", "league": 0, "coach_name": "A COACH", "player_numbers": range(16),
		"primary_shirt_type": 1, "primary_basic_color": 1, "primary_stripes_color": 4, "primary_shorts_color": 1,
		"secondary_shirt_type": 3, "secondary_basic_color": 5, "secondary_stripes_color": 1, "secondary_shorts_color": 1},
		"players": swos_players, "extra_players": []}
	var pal := Kits.palette(OriginalBinary.file("master.dex"))
	var sq := C26Squads.convert_team(entry, pal)
	var team := C26Squads.to_team(sq)
	var line := team.lineup()
	var roles := line.map(func(p): return p.role)
	var in_range: bool = sq.players.all(func(p): return p.skills.slice(0, 7).all(func(v): return v >= 100 and v <= 196))
	var rb: Array = sq.players.filter(func(p): return p.role == 3)
	var lb: Array = sq.players.filter(func(p): return p.role == 2)
	var pack := {"teams": [{"id": "manchester_united", "name": "Manchester Red", "division": "First Division"},
		{"id": "manchester_city", "name": "Manchester Blue", "division": "First Division"}]}
	var matched := C26Squads.match_clubs([entry], pack)
	_check(line.size() == 11 and roles == [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11] and in_range and rb[0].name == "PLAYER 1" and lb[0].name == "PLAYER 2"
		and sq.kit.size() == 6 and sq.kit[2] == 3 and sq.kit[5] == 2 and matched.map.get("manchester_united", -1) == 0
		and C26Squads.strength(sq) > 50.0,
		"career26 squads: 4-4-2 roles %s, skills in range, kits %s, name table" % [roles, sq.kit])
	# The 2026/27 lists' names (C26Teams, C26Squads.short_name).
	_check(C26Squads.short_name("Thorgan Bousteis") == "T.BOUSTEIS" and C26Squads.short_name("ANDRINS") == "ANDRINS"
		and C26Squads.short_name("JILI BELLINSKIC") == "JILI BELLINSKIC" and C26Teams.nice_name("AC MILAN") == "AC Milan"
		and C26Teams.nice_name("MADRID WHITE") == "Madrid White" and C26Teams.nice_name("PSV") == "PSV"
		and C26Teams.nice_name("AVARAN-ASTONIA") == "Avaran-Astonia" and C26Teams.is_file("c26_w_spain_1.tms") and not C26Teams.is_file("spain.tms"),
		"career26 squads: Goal!-style player names, readable club names")
	# A club with no squad plays as a stand-in under its own name; the original team is untouched.
	var stand := C26Squads.team_for("barnet", "NORTH LONDON AMBER", {})
	var again := C26Squads.team_for("barnet", "NORTH LONDON AMBER", {})
	var own := C26Squads.team_for("manchester_united", "MANCHESTER RED", {"manchester_united": sq})
	_check(stand.name == "NORTH LONDON AMBER" and stand.lineup().size() == 11 and again.players[0].name == stand.players[0].name
		and not Teams.load_file("english.tms").any(func(t): return t.name == "NORTH LONDON AMBER") and own.players[0].name == team.players[0].name,
		"career26 squads: stand-in team for a club without a squad")


func _test_team_edits() -> void:
	var real := Teams.EDITS
	Teams.EDITS = "user://packs_test/edits.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Teams.EDITS))
	Teams.reread()
	var orig := Teams.original("english.tms")[0]
	var edited := Teams.load_file("english.tms")[0]
	edited.name = "Gunners"
	edited.kit[0] = 1
	edited.players[2].skills[0] = 200
	edited.players[2].look = {"hair": 4, "tail": true}
	Teams.save_team("english.tms", orig, edited)
	Teams.reread()
	var stored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Teams.EDITS))
	var entry: Dictionary = stored.teams["english.tms:Arsenal"]
	_check(entry.keys().size() == 3 and entry.players.keys() == ["2"] and entry.players["2"].has("skills") and entry.players["2"].has("look") and entry.players["2"].size() == 2,
		"edits store only changed fields %s" % entry)
	var again := Teams.find("english.tms:Arsenal")
	_check(again.name == "Gunners" and again.kit[0] == 1 and again.players[2].skills[0] == 200 and again.players[3].skills == orig.players[3].skills,
		"edits applied on load, found by original name")
	_check(Teams.find("english.tms:Gunners") != null, "edited team found by new name")
	var picked := Looks.look_for("x")
	var set_look := Looks.with_set(picked, again.players[2].look)
	_check(again.players[2].look == {"hair": 4, "tail": true} and set_look == Vector4i(picked.x, 4, picked.z, picked.w)
		and Looks.clean({"skin": 99, "eyes": "blue", "tail": 1}) == {"skin": Looks.SKINS.size() - 1},
		"player looks: stored in the edits, override the name's pick, bad values limited or dropped")
	var tailed := ""
	for i in 500:
		if Looks.ponytail("P%d" % i):
			tailed = "P%d" % i
			break
	_check(tailed != "" and Looks.has_tail({}, tailed) and not Looks.has_tail({"hair": 1}, tailed)
		and Looks.has_tail({"hair": 1, "tail": true}, tailed) and not Looks.has_tail({"tail": false}, tailed),
		"ponytail: by the name only for a player with no looks given (owner, 13 Dec)")
	# Computer clubs play their best players in their positions (owner, 13 Dec).
	var xi_players := []
	var xi_pos := [0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3]
	for k in 11:
		xi_players.append({"name": "S%d" % (k + 1), "position": xi_pos[k], "shirt": k + 1, "role": k + 1, "overall": 60, "skills": []})
	xi_players.append({"name": "STAR", "position": 3, "shirt": 12, "role": 0, "overall": 85, "skills": []})
	xi_players.append({"name": "WEAK", "position": 1, "shirt": 13, "role": 0, "overall": 50, "skills": []})
	xi_players.append({"name": "GK2", "position": 0, "shirt": 14, "role": 1, "overall": 70, "skills": []})
	var xi_sq := {"players": xi_players}
	var shirt_of := func(sq: Dictionary, n: String) -> int:
		for p in sq.players:
			if p.name == n:
				return int(p.shirt)
		return -1
	var xi_a := C26Market.best_eleven(xi_sq, {})
	var xi_b := C26Market.best_eleven(xi_sq, {"STAR": 2})
	_check(shirt_of.call(xi_a, "STAR") == 11 and shirt_of.call(xi_a, "S11") > 11 and shirt_of.call(xi_a, "S10") == 10
		and shirt_of.call(xi_a, "GK2") == 1 and shirt_of.call(xi_a, "S1") > 11 and shirt_of.call(xi_a, "WEAK") == 13
		and shirt_of.call(xi_b, "STAR") == 12 and shirt_of.call(xi_b, "S11") == 11 and int(xi_sq.players[11].shirt) == 12,
		"computer line-ups: the best fit players in their positions, the squad itself unchanged")
	again.players[0].shirt = 2
	_check(Teams.validate(again).size() > 0 and Teams.validate(orig).is_empty(), "squad validation flags a duplicate shirt")
	var exported := TeamFile.decode(TeamFile.encode(Teams.load_file("english.tms")))
	_check(exported[0].name == "Gunners" and exported.size() == 28, "export to original .tms format keeps edits")
	Teams.save_team("english.tms", orig, Teams.original("english.tms")[0])
	Teams.reread()
	_check(not JSON.parse_string(FileAccess.get_file_as_string(Teams.EDITS)).teams.has("english.tms:Arsenal"), "revert removes the team's edits")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Teams.EDITS))
	Teams.EDITS = real
	Teams.reread()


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
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://run_tests_settings.cfg"))
	quit(1 if failures else 0)


## Player attributes in play (traced 2 Dec): tiring from stamina ($17e1e), each keeper's own
## keeping and pace, and the original's computer v computer result ($10460).
func _test_attributes() -> void:
	# Rating: ((250 x 80) x 60 / 10000) x 70 x 50 / 2000 = 210 a player, ten players 2100.
	var s := {"maximum_speeds": [], "stamina_skills": [], "passing_skills": [], "shooting_skills": [], "contact_skills": [], "keeping_skills": []}
	for i in 11:
		s.maximum_speeds.append(250)
		s.stamina_skills.append(80)
		s.passing_skills.append(60)
		s.shooting_skills.append(70)
		s.contact_skills.append(50)
		s.keeping_skills.append(85)
	var r := OriginalQuickResult.rating(s)
	var g1 := RandomNumberGenerator.new()
	g1.seed = 3
	var g2 := RandomNumberGenerator.new()
	g2.seed = 3
	var a := OriginalQuickResult.play(s, s, 9000, OriginalQuickResult.generator(g1))
	var b := OriginalQuickResult.play(s, s, 9000, OriginalQuickResult.generator(g2))
	_check(r.rating == 2100 and r.keeper == 85 and a == b, "attributes: computer v computer rating %s and the same result from the same seed" % [r])
	# Tiring: a running player loses top speed, a standing one doesn't; low stamina loses more.
	var fm: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	var ff := MatchFlow.new(0)
	ff._fatigue_model = fm
	fm.sample.stamina_skills[1] = 40
	fm.sample.stamina_skills[2] = 90
	var runner_low := ff._mover(fm, 0, 1)
	var runner_high := ff._mover(fm, 0, 2)
	var still := ff._mover(fm, 0, 3)
	runner_low.maximum_speed = 250
	runner_high.maximum_speed = 250
	still.maximum_speed = 250
	runner_low.speed_fixed = 250 << 16
	runner_high.speed_fixed = 250 << 16
	still.speed_fixed = 0
	for i in 3000:  # a 2*1 half: 25 updates a cycle, 120 steps each
		ff._fatigue_step()
	_check(runner_low.maximum_speed < runner_high.maximum_speed and runner_high.maximum_speed < 250 and still.maximum_speed == 250
		and runner_low.maximum_speed >= 140,
		"attributes: tiring after a half (stamina 40: %d, 90: %d, standing: %d)" % [runner_low.maximum_speed, runner_high.maximum_speed, still.maximum_speed])
	# Keepers with their own team's keeping.
	fm.sample.keeping_skills[0] = 61
	fm.opponents.sample.keeping_skills[0] = 77
	fm.keeper_attributes(fm.v2_keeper, 0)
	fm.keeper_attributes(fm.opposing_keeper, 1)
	_check(fm.v2_keeper.skill == 61 and fm.opposing_keeper.skill == 77, "attributes: each keeper keeps goal with his own keeping")



## Match ratings (C26Stats, the owner 13 Dec): a scorer in a win rates above a team-mate, a keeper
## with a clean sheet above one who let in three, a red card costs; 3.0-10.0.
func _test_career26_stats() -> void:
	var r := RandomNumberGenerator.new()
	var fwd := {"name": "A", "position": 3, "skills": [150, 150, 150, 150, 150, 150, 150, 150]}
	var mate := {"name": "B", "position": 3, "skills": [150, 150, 150, 150, 150, 150, 150, 150]}
	var gk := {"name": "K", "position": 0, "skills": [150, 150, 150, 150, 150, 150, 150, 150]}
	var goals := [[0, "A", 10, 0, false], [0, "A", 50, 0, false]]
	var lo := 100
	var hi := 0
	var ok := true
	var goal_more := 0
	var clean_more := 0
	for k in 50:
		r.seed = k
		var mean := MatchRating.means([[fwd, mate, gk]])
		var one := func(p, side, hg, goals_in, cards): return roundi(float(MatchRating.quick([p], side, hg, 0, goals_in, [], cards, mean, r)[0].rating) * 10.0)
		var a: int = one.call(fwd, 0, 2, goals, [])
		var b: int = one.call(mate, 0, 2, goals, [])
		var clean: int = one.call(gk, 0, 2, goals, [])
		var leaky: int = one.call(gk, 1, 3, [], [])
		var sent: int = one.call(mate, 1, 3, [], [[1, "B", 60, true]])
		ok = ok and sent < 65
		clean_more += clean - leaky   # over the 50: one who lets in three may still have saved nine
		goal_more += a - b
		lo = mini(lo, mini(a, mini(b, mini(clean, mini(leaky, sent)))))
		hi = maxi(hi, maxi(a, maxi(b, clean)))
	# The same afternoon but for one thing: tackles, passes and assists count for those whose job they are.
	var d := {"against": 1, "won": 6, "passes": 5}
	_check(MatchRating.of(1, d) > MatchRating.of(3, {"against": 1}) + 1.0 and MatchRating.of(2, {"assists": 1}) > MatchRating.of(2, {}) + 0.5
		and MatchRating.of(1, {"goals": 1, "against": 1}) > MatchRating.of(3, {"goals": 1, "against": 1})
		and MatchRating.of(2, {"won": 40, "passes": 60}, 0.15) < 9.5, "ratings: tackles, passes and assists count, a long match doesn't make everyone 10")
	# The owner's match of 24 Dec (Catalonia Blue 6-0 Turin White): it was 9.5 and 9.8, the midfielder the man of the match.
	var four := MatchRating.of(3, {"goals": 4, "shots": 7, "passes": 2, "missed": 2, "won": 1, "result": 1, "margin": 6, "extra": 0.217})
	var two := MatchRating.of(2, {"goals": 2, "assists": 1, "shots": 2, "passes": 4, "missed": 2, "result": 1, "margin": 6, "extra": 0.138})
	_check(four > two and snappedf(two, 0.1) == 9.8 and is_equal_approx(four, 10.0), "ratings: four goals beat two and an assist (%.2f, %.2f)" % [four, two])
	_check(is_equal_approx(MatchRating.of(3, {"goals": 2}), MatchRating.of(3, {}) + 0.75 * 1.8), "ratings: one and two goals as before")
	_check(MatchRating.motm([{"side": 1, "rating": 8.5}, {"side": 0, "rating": 8.0}], 0) == 1 and MatchRating.motm([{"side": 1, "rating": 9.2}, {"side": 0, "rating": 8.0}], 0) == 0
		and MatchRating.motm([], 0) == -1, "ratings: the man of the match is a winner, unless a loser was far better")
	var hat := func(rows, winners): return MatchRating.motm(rows.map(func(x): return {"side": x[0], "rating": x[1], "goals": x[2]}), winners)
	_check(hat.call([[0, 9.8, 2], [0, 9.0, 0], [0, 8.2, 3]], 0) == 2 and hat.call([[0, 9.0, 2], [1, 8.9, 3]], 0) == 0 and hat.call([[1, 9.5, 4], [0, 9.0, 1]], 0) == 1 and hat.call([[1, 9.9, 0], [0, 8.0, 3]], -1) == 1,
		"man of the match: a hat-trick, whoever is rated higher, in a win or a draw, not a defeat")
	_check(hat.call([[0, 9.9, 3], [0, 9.0, 4]], 0) == 1 and hat.call([[1, 9.9, 3], [0, 9.0, 3]], 0) == 1 and hat.call([[0, 9.9, 3], [0, 9.0, 3]], 0) == 0 and hat.call([[0, 9.0, 2], [0, 8.0, 1]], 0) == 0,
		"man of the match: two hat-tricks, the most goals, then the rating; the loser's doesn't count")
	var played := 0
	var right := 0
	for n in 60:
		var hr := RandomNumberGenerator.new()
		hr.seed = n
		var side_of := func(tag): return range(11).map(func(i): return {"name": tag + str(i), "position": [0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3][i], "skills": [80, 80, 80, 80, 80, 80, 80, 80]})
		var three := range(3).map(func(k): return [n % 2, "AB"[n % 2] + "9", 10 + k * 20, 0, false])
		var other := range(2).map(func(k): return [1 - n % 2, "AB"[1 - n % 2] + str(5 + k), 15 + k * 20, 0, false])
		var res: Array = MatchRating.quick_match([side_of.call("A"), side_of.call("B")], 3 if n % 2 == 0 else 2, 2 if n % 2 == 0 else 3, three + other, [], [], hr)
		played += 1
		right += int(res.filter(func(x): return x.motm).map(func(x): return x.name) == ["AB"[n % 2] + "9"])
	_check(right == played, "man of the match: a quick result's hat-trick in a 3-2 win, %d of %d" % [right, played])
	_check(ok and goal_more > 50 * 10 and clean_more > 50 * 5 and lo >= 30 and hi <= 100 and C26Stats.avg_text(76) == "7.6",
		"career26 stats: match ratings (%s to %s)" % [C26Stats.avg_text(lo), C26Stats.avg_text(hi)])


## The transfer market (C26Market, v2) on made-up squads.
func _test_career26_market(pack: Dictionary) -> void:
	var c := C26Career.start(pack, "t1_00", 9)
	for id in ["t1_00", "t1_01", "t1_02"]:
		var players := []
		for i in 18:
			players.append({"name": "%s P%d" % [id, i], "position": 0 if i == 0 or i == 11 else (1 if i < 5 else (2 if i < 9 else 3)),
				"shirt": i + 1, "role": i + 1 if i < 11 else 0, "skills": [150, 150, 150, 150, 150, 150, 150, 150], "price": 10 + i})
		c.squads[id] = {"name": id, "kit": [0, 0, 0, 0, 0, 0], "players": players}
	c.budget = 1000000000   # enough for any of the made-up players at v2's values (7 Dec)
	c.board = {}   # the board decide again, with that money
	c.season.s.day = 0
	var sale := C26Market.for_sale(c, 3, 0)
	var pick: Dictionary = sale.filter(func(e): return e.club == "t1_01")[0]   # the dearest forward
	var asking: int = pick.asking
	# Pays the listed price (stars' 30% included), as bid() does in the game: the made-up players
	# all have one value now, so the pick may be one of the club's stars.
	var r := C26Market.buy(c, "t1_01", int(pick.index), asking)
	var mine: Array = C26Market.squad(c, "t1_00").players
	var theirs: Array = C26Market.squad(c, "t1_01").players
	var eleven := theirs.filter(func(q): return int(q.shirt) >= 1 and int(q.shirt) <= 11).size()
	_check(r.ok and c.budget == 1000000000 - asking and mine.size() == 19 and theirs.size() == 17 and eleven == 11
		and int(mine[-1].shirt) == 19 and c.transfers.size() == 1,
		"career26 market: bought %s for %s, their eleven still whole" % [r.get("name", "?"), C26Market.money(asking)])
	C26Market.swap(c, 18, 9)
	var swapped: bool = int(mine[18].shirt) == 10 and int(mine[9].shirt) == 19
	var s := C26Market.sell(c, 0)
	var after: int = C26Market.squad(c, "t1_00").players.size()
	# Bids turned down three times: the club breaks off talks for the window (owner, 13 Dec).
	var low := [C26Market.bid(c, "t1_02", 14, 1000), C26Market.bid(c, "t1_02", 14, 1000), C26Market.bid(c, "t1_02", 14, 1000)]
	var fourth := C26Market.bid(c, "t1_02", 14, 1000000000)
	_check(low.all(func(b): return not b.ok) and not fourth.ok and String(fourth.error).contains("BROKEN OFF")
		and String(low[1].error).contains("PATIENCE"),
		"career26 market: three low bids and the club stops talking (%s)" % fourth.error)
	# Loans, the wish list, unhappy players (C26Moves, the owner 13 Dec).
	var their_n: int = C26Market.squad(c, "t1_02").players.size()
	var my_n: int = C26Market.squad(c, "t1_00").players.size()
	var loan_name := String(C26Market.squad(c, "t1_02").players[15].name)
	var first_no := C26Moves.loan_in(c, "t1_02", 0, "end")   # shirt 1: first team
	var ln := C26Moves.loan_in(c, "t1_02", 15, "end")
	var got: Dictionary = C26Market.squad(c, "t1_00").players[-1]
	var loan_ok: bool = ln.ok and not first_no.ok and C26Moves.on_loan(got) and C26Market.squad(c, "t1_02").players.size() == their_n - 1
	var st_loan := C26Market.stance(c, "t1_00", C26Market.squad(c, "t1_00").players.size() - 1)
	var sell_no := C26Market.sell(c, C26Market.squad(c, "t1_00").players.size() - 1)
	C26Moves.toggle_watch(c, loan_name)
	var where := C26Moves.find(c, loan_name)
	var back := C26Moves.end_loans(c, true)
	_check(loan_ok and not st_loan.for_sale and not sell_no.ok and where.get("club", "") == "t1_00" and back == [loan_name]
		and C26Market.squad(c, "t1_02").players.size() == their_n and C26Market.squad(c, "t1_00").players.size() == my_n
		and not C26Moves.on_loan(C26Market.squad(c, "t1_02").players[-1]) and C26Moves.find(c, loan_name).club == "t1_02" and c.wishlist == [loan_name],
		"career26 moves: a loan in (%s) and back, not for sale while on loan, the wish list finds him" % ln.get("error", "ok"))
	var bench := -1
	for k in C26Market.squad(c, "t1_00").players.size():
		if int(C26Market.squad(c, "t1_00").players[k].shirt) > 11:
			bench = k
	var lo := C26Moves.loan_out(c, bench, "jan")
	_check(lo.ok and C26Moves.end_loans(c, false).size() == 1 and C26Market.squad(c, "t1_00").players.size() == my_n,
		"career26 moves: a loan out to January (to %s) comes back in January" % lo.get("club", lo.get("error", "?")))
	# A substitute much better than the first eleven wants to leave.
	var mine_sq: Dictionary = C26Market._own(c, "t1_00")
	var sub: Dictionary = mine_sq.players.filter(func(q): return int(q.shirt) > 11)[0]
	sub.skills = [250, 250, 250, 250, 250, 250, 250, 250]
	C26Moves.decide_unhappy(c)
	_check(c.unhappy.has(String(sub.name)) and C26Moves.mood(c, "t1_00", sub) < 0,
		"career26 moves: a substitute better than the eleven is unhappy (%s)" % str(c.unhappy))
	c.unhappy = {}
	c.season.s.day = 10
	var shut := C26Market.buy(c, "t1_01", 0)
	_check(swapped and s.ok and after == 18 and not shut.ok and C26Market.value_of_price(38) > 20000000 and C26Market.money(25400000) == "£25.4M"
		and C26Market.season_income(1, 1, 20) == 127600000,
		"career26 market: swap, sell to %s, window shut on day 10, values and prize money" % [s.get("buyer", "?")])
	# Wages from the rating (owner, 8 Dec): an 88 at 32 earns more than an 84 at 26; 34 and over
	# less; a player valued over £100M at least £250K.
	var w88 := C26Market.wage({"overall": 88, "born": 1994, "position": 2, "value_set": 45000000})
	var w84 := C26Market.wage({"overall": 84, "born": 2000, "position": 2, "value_set": 77000000})
	var w84old := C26Market.wage({"overall": 84, "born": 1990, "position": 2, "value_set": 20000000})
	var wstar := C26Market.wage({"overall": 72, "position": 2, "value_set": 120000000})
	_check(w88 == 312000 and w84 == 157000 and w84old == 78000 and wstar == 250000 and int(C26Market.wage_of_rating(91)) == 530000,
		"career26 wages from the rating: 88 %d, 84 %d, 84 at 36 %d, valued £120M %d" % [w88, w84, w84old, wstar])
	# Keepers earn less, and so do lower divisions (owner, 8 Dec).
	var wk := C26Market.wage({"overall": 84, "born": 2000, "position": 0, "value_set": 30000000})
	var w2 := C26Market.wage({"overall": 84, "born": 2000, "position": 2, "value_set": 77000000, "tier": 2})
	_check(wk < w84 and w2 < w84 and wk == 110000 and w2 == 86000,
		"career26 wages: keeper 84 %d, second-division 84 %d (top-division outfield %d)" % [wk, w2, w84])


func _out_of_leagues() -> C26Career:
	var c := C26Career.new()
	c.clubs = {"x": {"name": "X"}}
	c.club = "x"
	c.history = [{"season": "2026/27", "club_id": "x", "club": {"cup_prize": 0}, "divisions": [], "cups": {}}]
	return c
