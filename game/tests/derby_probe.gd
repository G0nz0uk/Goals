extends SceneTree
## Derbies, penalties in the scorers, and the fans at the boards (owner, 18-19 Dec):
##   godot --headless --path game --script res://tests/derby_probe.gd [-- fouls]
## "fouls" plays computer matches as each sort of derby and counts the fouls (about a minute).
var ok := 0
var bad := 0


func check(yes: bool, what: String) -> void:
	ok += int(yes)
	bad += int(not yes)
	print(("ok   " if yes else "FAIL ") + what)


func _init() -> void:
	if "fouls" in OS.get_cmdline_user_args():
		_fouls()
	else:
		_lists()
		_fans()
		_penalties()
		_half_time()
	print("%d ok, %d failed" % [ok, bad])
	quit(1 if bad else 0)


func _lists() -> void:
	for d in [["Arsenal", "Tottenham Hotspur"], ["Tottenham Hotspur", "Arsenal"], ["Man Utd", "Liverpool"], ["Celtic", "Rangers"], ["Milan", "Inter"], ["1.fc Nuremberg", "Greuther Furth"],
			["ST. Mirren", "Greenock Morton"], ["Hamilton Acad.", "Motherwell"], ["England", "Scotland"], ["Vit. Guimaraes", "Braga"], ["Slo. Bratislava", "Spartak Trnava"], ["England", "Rep. of Ireland"], ["Paris-SG", "Marseille"]]:
		check(Derbies.heat(d[0], d[1]) >= 0.6 and Derbies.heat(d[0], d[1]) <= 1.0, "%s v %s is a derby (%.2f)" % [d[0], d[1], Derbies.heat(d[0], d[1])])
	for d in [["Arsenal", "Crawley Town"], ["Arsenal", "Arsenal"], ["Barcelona", "Rangers"], ["England", "Japan"], ["", ""]]:
		check(Derbies.heat(d[0], d[1]) == 0.0, "%s v %s is not" % d)
	check(Derbies.heat("Real Madrid", "Barcelona") > Derbies.heat("Valencia", "Villarreal"), "the top of the owner's lists is fiercer than the bottom")
	var count := [0, 0, 0]
	for k in 2000:
		count[Derbies.mood(1.0, k)] += 1
	check(count[0] > 350 and count[0] < 650 and count[2] > 400 and count[2] < 800 and count[1] > 700, "of 2000 fierce ones, %d fine, %d with more fouls, %d with lots" % count)
	check(Derbies.mood(0.0, 5) == 0 and Derbies.mood(0.9, 77) == Derbies.mood(0.9, 77), "no derby, no mood; the same match always the same")
	# Names in the lists that no club or country in the 2026/27 files has (a slip, or not in the game).
	var have := {}
	for f in C26Teams.files():
		for t in Teams.load_file(f[0]):
			have[Derbies._key(t.name)] = true
	if have.is_empty():
		print("no 2026/27 files: names not checked")
		return
	var both := 0
	var missing := {}
	for key in Derbies._heat:
		var two := String(key).split("|")
		both += int(have.has(two[0]) and have.has(two[1]))
		for n in two:
			if not have.has(n):
				missing[n] = true
	check(both > 190, "%d of the %d derbies are between teams in the game" % [both, Derbies._heat.size()])
	print("not in the game: ", ", ".join(missing.keys()))


func _fans() -> void:
	var touch = load("res://scripts/match/v2_touchline.gd").new()
	var fans = load("res://scripts/match/v2_pitch_fans.gd").new()
	touch.setup(true, 5)
	var down := 0
	var hopped := 0
	var left := 0
	var moved := 0      # stewards' steps while a goal is celebrated (the owner, 19 Dec: they stand and face the crowd)
	var turned := 0
	var close := 0
	for s in 30:
		for k in 300:
			touch.tick()
		fans.start(Vector2(24 if s % 2 else 888, 300 + s * 25), 1.5, 1.0, 3, [], touch.people, s)
		var posts: Array = touch.people.map(func(p): return p.at)
		for k in 400:
			touch.tick()
			fans.tick(true)
			for i in touch.people.size():
				moved += int(touch.people[i].at != posts[i])
				turned += int(touch.cell(touch.people[i]) != (6 if float(touch.people[i].lane) < 0.0 else 2))
			for f in fans.fans:
				down += int(f.phase == "party" and not f.has("seen"))
				if f.phase == "party":
					f.seen = true
					close += int(touch.people.any(func(p): return (p.at as Vector2).distance_to(f.at) < 8.0))
				hopped += int(f.phase == "hop" and not f.has("hopped"))
				if f.phase == "hop":
					f.hopped = true
		for k in 900:
			touch.tick()
			fans.tick(false)
		left += fans.fans.size() + touch.people.filter(func(p): return p.has("busy")).size()
	check(down > 100 and hopped > 3, "fans come down to the boards (%d in 30 goals); %d hopped over" % [down, hopped])
	check(moved == 0 and turned == 0, "the stewards and police stand where they are, facing the crowd (%d steps, %d turned)" % [moved, turned])
	check(close == 0, "no fan stands on top of one (%d)" % close)
	check(left == 0, "everyone is back in his place afterwards")


func _penalties() -> void:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	var f := MatchFlow.new(0)
	f.walk_out = false
	f.player_names = [["K", "A.ONE", "B.TWO"], ["K", "C.THREE", "D.FOUR"]]
	f.start(m, 0)
	for pen in [true, false]:
		f.state = MatchFlow.State.PLAY
		f._penalty_kick = {"side": 0, "slot": 1, "frame": m.frame} if pen else {}
		f.last_toucher = [0, 1]
		m.v2_boundary = {"status": 3, "exit_position": Vector2i(456, -1), "hit_timer": 0}
		m.v2_events.append("goal")
		f.after_tick(m)
		for k in MatchFlow.SCORER_AFTER:
			f.before_tick(m)
	check(f.goals.size() == 2 and f.goals[0].penalty and not f.goals[1].penalty, "a goal from the spot is marked, the next one isn't")
	check(" PEN, " in f.scorers_text(0), "the report says %s" % f.scorers_text(0))
	var row: Dictionary = f.player_ratings().filter(func(r): return r.name == "A.ONE")[0]
	check(int(row.goals) == 2 and int(row.penalties) == 1, "the ratings have his 2 goals, 1 a penalty")
	var d := MatchDetails.from_flow(f, false)
	check(bool(d.goals[0][5]) and not bool(d.goals[1][5]), "so do the results")


func _half_time() -> void:
	OriginalAssets.as_filed = false
	if C26Teams.files().is_empty():
		return
	OriginalAssets.select_teams("c26_premier_league.tms:Arsenal", "c26_premier_league.tms:Tottenham Hotspur")
	var kept := []
	MatchRunner.play(7, 0, 0, [0, 0], 1, Callable(), [], func(m, f): if kept.is_empty(): kept.append_array([m, f]), true)
	var f: MatchFlow = kept[1]
	var a: Array = f.heat.thirds(0)
	check(absf(a[0] + a[1] + a[2] - 1.0) < 0.01 and a[1] > 0.2, "the heatmap has the whole match (%s)" % [a.map(func(v): return snappedf(v, 0.01))])
	var img: Image = f.heat.picture(0)
	var hot := 0
	for y in img.get_height():
		for x in img.get_width():
			hot += int(img.get_pixel(x, y).r > 0.9)
	check(hot > 3 and hot < 300, "with hot and cold places (%d hot squares)" % hot)
	f.substitutions = true
	f.subs_used = [0, 0]
	var p := BreakPage.new()
	p.flow = f
	p.model = kept[0]
	var told := []
	p.set_tactic = func(s, i): told.append([s, i])
	p.side = 0
	p.size = Vector2(1280, 720)
	p._lay_out()
	var off = f.on_pitch[0][5]
	var on = f.bench(0)[1]
	p.press("in0")
	check(f.subs_left(0) == f.SUBS_ALLOWED, "nobody comes on before someone is chosen to go off")
	p.press("on0")
	check(p._off < 0, "the goalkeeper can't be chosen")
	p.press("on5")
	p.press("in1")
	check(f.on_pitch[0][5] == on and not f.on_pitch[0].has(off) and not f.bench(0).has(off) and f.subs_left(0) == f.SUBS_ALLOWED - 1, "a substitution at half time: %s" % p._said)
	while f.subs_left(0) > 0:
		p.press("on%d" % (f.subs_left(0) + 6))
		p.press("in0")
	p.press("on3")
	check(p._off < 0 and p._said == "No substitutions left", "and no more than are allowed")
	p._at = "tactic"
	p.tactics = [2, 2]
	p.move(Vector2(1, 0))
	check(told == [[0, 3]], "the tactic changes with left and right")
	p.move(Vector2(0, 1))
	check(p._at == "done", "down from the tactic is Back")
	p.free()


func _fouls() -> void:
	OriginalAssets.as_filed = false
	OriginalAssets.select_teams("c26_premier_league.tms:Arsenal", "c26_premier_league.tms:Tottenham Hotspur")
	var t0 := Time.get_ticks_msec()
	var sum := [0, 0, 0]
	var cards := [0, 0, 0]
	var n := 0
	while Time.get_ticks_msec() - t0 < 55000:
		for mood in 3:
			MatchRunner.derby_mood = mood
			var r := MatchRunner.play(900 + n, 0, 0, [0, 0], 1, Callable(), [], Callable(), true)
			var fl: Array = r.report.get("fouls", [0, 0])
			sum[mood] += int(fl[0]) + int(fl[1])
			cards[mood] += int(r.report.yellow_cards[0]) + int(r.report.yellow_cards[1]) + int(r.report.red_cards[0]) + int(r.report.red_cards[1])
		n += 1
	print("%d matches each: fouls a match, fine %.1f, more %.1f, lots %.1f; cards %.1f, %.1f, %.1f" % [n, float(sum[0]) / n, float(sum[1]) / n, float(sum[2]) / n, float(cards[0]) / n, float(cards[1]) / n, float(cards[2]) / n])
	check(sum[2] > sum[0] and sum[1] >= sum[0], "more fouls in a derby, lots in some")
