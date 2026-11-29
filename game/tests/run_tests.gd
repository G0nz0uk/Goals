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
	var header: Script = load("res://scripts/original_header_tables.gd")
	var turned_header: Array = PoseTurn.turned(int(header.POSES[0 * 8 + 3]))
	_check(turned_header[0] == int(header.POSES[2 * 8 + 3]) and turned_header[1] == Vector2(header.ANCHORS[(2 * 8 + 3) * 2], header.ANCHORS[(2 * 8 + 3) * 2 + 1])
		and PoseTurn.turned(560 + 7)[0] == 561 and PoseTurn.turned(568 + 1 * 7 + 4)[0] == 568 + 3 * 7 + 4,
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
		and rs.fouls == [0, 0] and not rs.has("saves"), "match report counts restarts, fouls and possession, leaves uncounted rows out")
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
	sm2.v2_boundary = {"status": 3, "exit_position": Vector2i(456, -1), "hit_timer": 0}
	sm2.v2_events.append("goal")
	sf.after_tick(sm2)
	for i in MatchFlow.SCORER_AFTER:
		sf.before_tick(sm2)
	gmin = sf.goals.map(func(g): return sf.goal_minute(g))
	want_scorers = "D.FOUR (%d, %d)  B.TWO (%d)\nG.FERGUSON (%d OG)" % [gmin[0], gmin[2], gmin[1], gmin[3]]
	_check(sf.message == "SCORER - G.FERGUSON" and sf.scorers_text(0) == want_scorers and sf.scorers_text(1) == "",
		"own goal: bar %s, report %s" % [sf.message, sf.scorers_text(0).replace("\n", " / ")])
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
		var crowd := 0  # players of both sides within 250 px of that goal
		for m in cm2.players + cm2.opponents.actors.map(func(a): return a.movement):
			if m.position_pixels().distance_to(Vector2(456, 0 if top else 1392)) < 250: crowd += 1
		var ticks := 0
		while cf.state == MatchFlow.State.CORNER and ticks < 200:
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
	edited.players[2].look = {"hair": 4, "tail": true}
	Teams.save_team("english.tms", orig, edited)
	Teams.reload()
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
