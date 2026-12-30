extends SceneTree
## Derbies, penalties in the scorers, and the stewards and paper after a goal (owner, 18-20 Dec):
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
		_after_a_goal()
		_penalties()
		_half_time()
	print("%d ok, %d failed" % [ok, bad])
	quit(1 if bad else 0)


func _lists() -> void:
	for d in [["North London Red", "North London White"], ["North London White", "North London Red"], ["Manchester Red", "Merseyside Red"], ["Glasgow Green", "Glasgow Blue"], ["Milano Red", "Milano Blue"], ["1.fc Nuremberg", "Brouthes Marth"],
			["Paisley Stripes", "Brianock Tonton"], ["Hamingen Alan.", "Lanarkshire Amber"], ["England", "Scotland"], ["Minho White", "Minho Red"], ["Slo. Bravillana", "Spartak Brnova"], ["England", "Rep. of Ireland"], ["Paris Blue", "Provence White"]]:
		check(Derbies.heat(d[0], d[1]) >= 0.6 and Derbies.heat(d[0], d[1]) <= 1.0, "%s v %s is a derby (%.2f)" % [d[0], d[1], Derbies.heat(d[0], d[1])])
	for d in [["North London Red", "Sussex Red"], ["North London Red", "North London Red"], ["Catalonia Blue", "Glasgow Blue"], ["England", "Japan"], ["", ""]]:
		check(Derbies.heat(d[0], d[1]) == 0.0, "%s v %s is not" % d)
	check(Derbies.heat("Madrid White", "Catalonia Blue") > Derbies.heat("Valencia", "Basteston Yellow"), "the top of the owner's lists is fiercer than the bottom")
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


func _after_a_goal() -> void:
	var touch = load("res://scripts/match/v2_touchline.gd").new()
	var paper = load("res://scripts/match/v2_goal_paper.gd").new()
	touch.setup(true, 5)
	var thrown := 0
	var left := 0
	var moved := 0      # stewards' steps while a goal is celebrated (the owner, 19 Dec: they stand and face the crowd)
	var turned := 0
	for s in 30:
		for k in 300:
			touch.tick()
		paper.start(Vector2(24 if s % 2 else 888, 300 + s * 25), 1.5, 1.0, [], touch.people, s)
		thrown += int(paper.paper.size() > 0)
		var posts: Array = touch.people.map(func(p): return p.at)
		for k in 400:
			touch.tick()
			paper.tick(true)
			for i in touch.people.size():
				moved += int(touch.people[i].at != posts[i])
				turned += int(touch.cell(touch.people[i]) != (6 if float(touch.people[i].lane) < 0.0 else 2))
		for k in 900:
			touch.tick()
			paper.tick(false)
		left += paper.paper.size() + touch.people.filter(func(p): return p.has("busy")).size()
	check(thrown == 30, "paper after every goal at a big ground")
	check(moved == 0 and turned == 0, "the stewards and police stand where they are, facing the crowd (%d steps, %d turned)" % [moved, turned])
	check(left == 0, "then back to their patrols, and no paper left in the air")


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
	OriginalAssets.select_teams("c26_first_division.tms:North London Red", "c26_first_division.tms:North London White")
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
	p.press("in0")
	check(p._said == "No substitutions left" and f.subs_left(0) == 0, "and no more than are allowed")
	p._off = -1
	p._lay_out()
	var bar := p._rect("tactic")
	check(p._tactic_at(bar.end - Vector2(20, 20)) == TacticList.choices()[-1] and p._tactic_at(bar.position + Vector2(10, 10)) == -1, "pointing at a tactic finds it")
	check(range(TacticList.count()).all(func(i): return TacticList.roles(i).size() == 10) and Rect2(Vector2.ZERO, p.size).encloses(p._shape_at) and not p._shape_at.intersects(p._rect("in0")) and not p._shape_at.intersects(bar), "the tactic's picture has room beside the bench")
	p._at = "tactic"
	p.tactics = [2, 2]
	p.move(Vector2(1, 0))
	check(told == [[0, TacticList.next(2, 1)]] and TacticList.next(2, 1) != 2, "the tactic changes with left and right")
	p.move(Vector2(0, 1))
	check(p._at == "done", "down from the tactic is Back")
	_swaps(p, f, kept[0])
	p.free()


## Two men change places (the owner, 29 Dec): the picture and the match agree, and numbers, names and energy stay with the men.
func _swaps(p: BreakPage, f: MatchFlow, m: GoalSimulation) -> void:
	var t := OriginalAssets.side_team(0)
	BestLineup.keep_numbers(t, true)
	p.tactics = [t.default_tactic, 2]
	p.set_tactic = func(s, i):
		f.set_tactic(m, s, i)
		t.default_tactic = i
	p._tactic(t.default_tactic)   # the computer may have changed it in the match
	var numbers := func() -> Array: return f.on_pitch[0].map(func(q): return BestLineup.number(q, t))
	var was: Array = numbers.call()
	var men: Array = f.on_pitch[0].duplicate()
	var lines := BestLineup.lines_of(int(p.tactics[0]))
	var seats: Array = p._seats(int(p.tactics[0]))
	var back := range(1, 11).filter(func(s): return int(lines[seats[s - 1]]) == 0)[0] as int
	var mid := range(1, 11).filter(func(s): return int(lines[seats[s - 1]]) == 1)[0] as int
	var spot := func(slot: int) -> Array: return m.formation.roles[slot - 1][5]
	var before := [spot.call(back), spot.call(mid)]
	p.press("on%d" % back)
	p.press("on%d" % mid)
	check([spot.call(mid), spot.call(back)] == before and f.on_pitch[0] == men and f.subs_left(0) == 0, "a defender and a midfielder change places, no substitution used: %s" % p._said)
	check(p._order().slice(1, 5).has(mid) and not p._order().slice(1, 5).has(back), "and the list shows it")
	for ti in TacticList.choices():
		p._tactic(int(ti))
		var now := BestLineup.lines_of(int(ti))
		var at: Array = p._seats(int(ti))
		var roles := TacticList.role_lists(int(ti))
		check(numbers.call() == was, "%s: everybody keeps his number" % TacticList.name_of(int(ti)))
		check(int(now[at[mid - 1]]) == 0, "and the midfielder put in defence stays there")
		check(range(10).all(func(k): return m.formation.roles[k][5] == roles[at[k]][5]), "the picture is what the match plays")
	BestLineup.keep_numbers(t, false)


func _fouls() -> void:
	OriginalAssets.as_filed = false
	OriginalAssets.select_teams("c26_first_division.tms:North London Red", "c26_first_division.tms:North London White")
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
