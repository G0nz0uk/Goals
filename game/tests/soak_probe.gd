extends SceneTree
## A long test (the owner, 21 Dec: "test for 1 hour across teams and leagues and international tournaments and custom leagues and
## cup"): plays random teams, leagues, cups, tournaments and careers until the time is up, checking that what must always be true is.
## Every run is repeatable from its mode and seed. Saves go in a folder of its own.
##   godot --headless --path game --script res://tests/soak_probe.gd -- <match|league|cup|intl|career|manager> <seed> <seconds> [country]
## manager: a career of up to 15 seasons with random settings, in which he buys, sells, lends, signs, builds and changes clubs.
## Prints "SOAK <mode> <seed>: n checks, m failures" and what was played.

const Shuffle := preload("res://tests/shuffle_settings.gd")
var checks := 0
var failures := 0
var said := {}
var mode := ""
var until := 0
var count := {}
var r := RandomNumberGenerator.new()
var pool := []          # every team in the match lists
var flow                # the last real match's


func check(ok: bool, what: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		var kind := what.get_slice(":", 0)
		said[kind] = int(said.get(kind, 0)) + 1
		if int(said[kind]) <= 6:
			print("FAIL ", what)
	return ok


func add(k: String, n = 1) -> void:
	count[k] = count.get(k, 0) + n


func more() -> bool:
	return Time.get_ticks_msec() < until


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	mode = a[0]
	r.seed = hash([mode, int(a[1])])
	until = Time.get_ticks_msec() + int(a[2]) * 1000
	var tag := "soak_%s_%s" % [mode, a[1]]
	Settings.PATH = "user://%s.cfg" % tag
	Settings.reread()
	for sa in a:   # --set=name=value: that option of the match throughout (not "match" or "manager", which change them)
		if sa.begins_with("--set="):
			Settings.cfg().set_value("match", sa.get_slice("=", 1), sa.get_slice("=", 2) if str_to_var(sa.get_slice("=", 2)) == null else str_to_var(sa.get_slice("=", 2)))
	C26Career.DIR = "user://" + tag
	C26Bundled.import_if_needed()
	for f in Teams.match_files():
		for t in Teams.original(f[0]):
			pool.append({"spec": "%s:%s" % [f[0], t.name], "name": String(t.name), "human": false})
	match mode:
		"match":
			while more():
				_random_match()
		"league":
			while more():
				_league()
		"cup":
			while more():
				_cup()
		"intl":
			while more():
				_intl()
		"career":
			while more():
				_career(a[3] if a.size() > 3 else "")
		"manager":
			while more():
				Settings.reread()
				print("settings: ", Shuffle.shuffle(r))
				_career(a[3] if a.size() > 3 else "")
	for f in DirAccess.get_files_at(C26Career.DIR) if DirAccess.dir_exists_absolute(C26Career.DIR) else PackedStringArray():
		DirAccess.remove_absolute(C26Career.DIR + "/" + f)
	DirAccess.remove_absolute(C26Career.DIR)
	DirAccess.remove_absolute(Settings.PATH)
	print("SOAK %s %s: %d checks, %d failures  %s" % [mode, a[1], checks, failures, count])
	quit()


# ---- a match in the real engine ----

## Every update of every match (22 Dec, the owner: a goal kick left the ball spinning on the spot, a corner went at once into the
## keeper's arms): in play the ball doesn't lie still for 12 seconds, isn't frozen, and never leaps.
var _last_ball := Vector2.ZERO
var _lain_at := Vector2.ZERO
var _lain := 0
var _frozen := 0
var _last_state := -1


func _watch(m, f, what: String) -> void:
	flow = f
	var held: bool = m.v2_keeper.holds_ball() or m.opposing_keeper.holds_ball() or m.v2_keeper.action_state() != 0 or m.opposing_keeper.action_state() != 0
	if f.state == MatchFlow.State.CORNER and _last_state != f.state:
		add("corners")
	if f.state == MatchFlow.State.GOAL_KICK and _last_state != f.state:
		add("goal kicks")
	if f.state == MatchFlow.State.PLAY:
		var where: String = "%s, %d updates left of half %d" % [what, int(f.clock.get("elapsed_counter", 0)), f.half]
		if _last_state == f.state and m.ball.distance_to(_last_ball) > 45.0:
			check(false, "the ball leapt %d px: %s (keepers %s, %s)" % [m.ball.distance_to(_last_ball), where, m.v2_keeper.mode, m.opposing_keeper.mode])
		if m.ball.distance_to(_lain_at) > 8.0:
			_lain_at = m.ball
			_lain = 0
		_lain += 1
		if _lain == 600:
			check(false, "the ball lay still for 12 seconds: %s at %s (keepers %s, %s, barred %s)" % [where, m.ball, m.v2_keeper.mode, m.opposing_keeper.mode, m.v2_barred])
		_frozen = _frozen + 1 if m.ball_motion.gravity == 0 and not held and not m.v2_keeper.mode in ["throw_wait", "throw_resume"] and not m.opposing_keeper.mode in ["throw_wait", "throw_resume"] else 0
		if _frozen == 50:
			check(false, "the ball is frozen and nobody holds it: %s" % where)
	else:
		_lain = 0
		_frozen = 0
	_last_ball = m.ball
	_last_state = f.state


## Plays the two sides chosen in OriginalAssets; every figure of the match must agree with the others.
func _play(what: String, length: int, extra := 0, carried := [0, 0]) -> Dictionary:
	flow = null
	var m := MatchRunner.play(r.randi() % 1000000, length, extra, carried, 1, Callable(), [], _watch.bind(what), true)
	add("matches")
	if not check(m.finished, "never ended: %s" % what):
		return m
	var pens := [0, 0]
	for g in flow.goals:
		if bool(g.get("shootout", false)):
			pens[int(g.side)] += 1
	m.pens = pens if pens[0] + pens[1] > 0 else []
	m.score = [int(m.score[0]) - pens[0], int(m.score[1]) - pens[1]]
	m.et = flow.half >= 3
	add("shoot-outs", int(not m.pens.is_empty()))
	add("goals", m.score[0] + m.score[1])
	add("shots", int(m.report.shots[0]) + int(m.report.shots[1]))
	var by := [0, 0]
	for g in m.goals:
		by[int(g[0])] += 1
		check(String(g[1]) != "" and int(g[2]) >= 1 and int(g[2]) <= 120, "goal without a name or minute: %s %s" % [what, g])
	check(by == m.score, "goals listed aren't the score: %s %s %s" % [what, by, m.score])
	if extra == 0:
		check(not m.et and m.pens.is_empty(), "extra time in an ordinary match: %s" % what)
	if extra >= 2 and m.score[0] + int(carried[0]) == m.score[1] + int(carried[1]):
		check(not m.pens.is_empty() and m.pens[0] != m.pens[1], "level, but no shoot-out winner: %s %s %s" % [what, m.score, m.pens])
	var sides := [0, 0]
	var goals := [0, 0]
	var assists := [0, 0]
	var best := 0
	for x in m.ratings:
		sides[int(x.side)] += 1
		goals[int(x.side)] += int(x.goals)
		assists[int(x.side)] += int(x.get("assists", 0))
		best += int(bool(x.motm))
		check(float(x.rating) >= 3.0 and float(x.rating) <= 10.0 and int(x.passes_ok) <= int(x.passes) and int(x.won) >= 0, "a player's figures: %s %s" % [what, x])
	check(best == 1, "men of the match: %d in %s" % [best, what])
	for side in 2:
		check(sides[side] >= 11 and sides[side] <= 16, "players rated: %d in %s" % [sides[side], what])
		check(goals[side] <= m.score[side] and assists[side] <= m.score[side], "more scorers or assists than goals: %s %s %s %s" % [what, m.score, goals, assists])
	check(m.touches[0] > 5 and m.touches[1] > 5, "one side hardly played: %s %s" % [what, m.touches])
	return m


func _random_match() -> void:
	var a: Dictionary = pool[r.randi() % pool.size()]
	var b: Dictionary = pool[r.randi() % pool.size()]
	if a.spec == b.spec:
		return
	if r.randf() < 0.5:   # other options half the time
		Shuffle.shuffle(r)
	else:
		DirAccess.remove_absolute(Settings.PATH)
		Settings.reread()
	OriginalAssets.match_team = [null, null]
	OriginalAssets.unavailable = [{}, {}]
	OriginalAssets.select_teams(a.spec, b.spec)
	OriginalAssets.side_team(0).default_tactic = r.randi() % 4
	_play("%s v %s" % [a.spec, b.spec], [3, 4][r.randi() % 2] if "--long" in OS.get_cmdline_user_args() else [0, 0, 0, 1, 2][r.randi() % 5], r.randi() % 4, [r.randi() % 3, r.randi() % 3])


func _some(n: int) -> Array:
	var out := []
	var used := {}
	while out.size() < n:
		var t: Dictionary = pool[r.randi() % pool.size()]
		if not used.has(t.spec):
			used[t.spec] = true
			out.append(t.duplicate())
	return out


func _names(spec: String) -> Array:
	var t := Teams.find(spec)
	return t.players.map(func(p): return String(p.name).to_upper()) if t else []


## A match's details against its score: every goal has a scorer, who plays for that side.
func _details(what: String, d: Dictionary, hg: int, ag: int, specs: Array) -> void:
	var by := [0, 0]
	for g in d.goals:
		by[int(g[0])] += 1
		var side: int = 1 - int(g[0]) if bool(g[4]) else int(g[0])
		check(String(g[1]).to_upper() in _names(specs[side]), "a scorer who isn't in the team: %s, %s" % [what, g])
	check(by == [hg, ag], "the scorers don't make the score: %s, %s for %d-%d" % [what, by, hg, ag])
	check(d.motm.size() == 2 and String(d.motm[1]).to_upper() in _names(specs[int(d.motm[0])]), "man of the match: %s, %s" % [what, d.motm])


# ---- your own leagues ----

func _league() -> void:
	var l := League.new()
	l.teams = _some(r.randi_range(2, League.MAX_TEAMS))
	l.plays = r.randi_range(1, 4)
	l.win_points = [2, 3][r.randi() % 2]
	l.make_fixtures()
	var n := l.teams.size()
	var what := "%d teams, %d times, %d for a win" % [n, l.plays, l.win_points]
	check(l.fixtures.size() == n * (n - 1) / 2 * l.plays, "league fixtures: %d for %s" % [l.fixtures.size(), what])
	var real := r.randi() % 3 if r.randf() < 0.3 else 0
	while not l.completed():
		var i := l.next_index()
		var f: Dictionary = l.fixtures[i]
		var specs := [String(l.teams[f.home].spec), String(l.teams[f.away].spec)]
		if real > 0 and r.randf() < 0.2:
			real -= 1
			OriginalAssets.match_team = [null, null]
			OriginalAssets.select_teams(specs[0], specs[1])
			var m := _play("league %s v %s" % specs, 0)
			l.record(i, m.score[0], m.score[1], MatchDetails.from_flow(flow, false))
		else:
			var g := l.quick_result(i, r)
			l.record(i, g.x, g.y)
			if r.randf() < 0.1:
				_details("league %s v %s" % specs, l.fixtures[i].details, g.x, g.y, specs)
		if r.randf() < 0.01:
			var back := League.from_dict(JSON.parse_string(JSON.stringify(l.to_dict())))
			check(JSON.stringify(back.table()) == JSON.stringify(l.table()) and back.next_index() == l.next_index() and JSON.stringify(back.to_dict()) == JSON.stringify(l.to_dict()), "a league saved and loaded differs: %s" % what)
			l = back
	var t := l.table()
	var s := {"w": 0, "l": 0, "d": 0, "gf": 0, "ga": 0, "pts": 0}
	for x in t:
		for k in s:
			s[k] += int(x[k])
		check(x.p == (n - 1) * l.plays and x.pts == x.w * l.win_points + x.d and x.w + x.d + x.l == x.p, "a league row: %s in %s" % [x, what])
	check(s.w == s.l and s.gf == s.ga and s.d % 2 == 0, "the league's sums: %s in %s" % [s, what])
	check(range(1, t.size()).all(func(k): return t[k - 1].pts >= t[k].pts), "the league's order: %s" % what)
	var scored := 0
	for k in l.stats.get("scorers", {}):
		scored += int(l.stats.scorers[k])
	check(scored <= s.gf and (scored > s.gf * 0.8 or s.gf < 30), "the league's scorers: %d for %d goals" % [scored, s.gf])
	add("leagues")
	add("fixtures", l.fixtures.size())


# ---- your own cups ----

func _cup() -> void:
	var c := Cup.new()
	c.rounds_count = r.randi_range(1, Cup.MAX_ROUNDS)
	for k in c.stages:
		c.stages[k] = {"legs": r.randi() % 3, "extra_time": r.randf() < 0.5, "penalties": r.randi() % 3}
	c.teams = _some(Cup.teams_for(c.rounds_count))
	c.start(r.randi() % 1000000 + 1)
	var what := "%d rounds, %s" % [c.rounds_count, c.stages]
	var real := 2 if r.randf() < 0.3 else 0
	var n := 0
	while not c.completed() and n < 3000:
		n += 1
		var at := c.next_match()
		if not check(not at.is_empty(), "a cup with no next match: %s" % what):
			return
		var f := c.match_at(at)
		var specs := [String(c.teams[f.home].spec), String(c.teams[f.away].spec)]
		if real > 0 and r.randf() < 0.3:
			real -= 1
			OriginalAssets.match_team = [null, null]
			OriginalAssets.select_teams(specs[0], specs[1])
			var rule := c.match_rule(at)
			var extra := int(rule.extra) if not bool(rule.away_goals) else 0
			var m := _play("cup %s v %s" % specs, 0, extra, rule.carried)
			c.record(at, m.score[0], m.score[1], m.et, m.pens, MatchDetails.from_flow(flow, false))
		else:
			var q := c.quick(at, r)
			c.record(at, q.hg, q.ag, q.et, q.pens, {}, q.ft)
			if r.randf() < 0.2:
				_details("cup %s v %s" % specs, f.details, q.hg, q.ag, specs)
		if r.randf() < 0.05:
			var back := Cup.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
			check(JSON.stringify(back.to_dict()) == JSON.stringify(c.to_dict()) and back.next_match() == c.next_match(), "a cup saved and loaded differs: %s" % what)
			c = back
	check(c.completed() and c.winner() >= 0 and c.rounds.size() == c.rounds_count, "a cup without a winner: %s" % what)
	for ri in c.rounds.size():
		var rd: Dictionary = c.rounds[ri]
		check(rd.ties.size() == int(pow(2, c.rounds_count - ri - 1)), "ties in a cup's round: %s" % what)
		for t in rd.ties:
			check(int(t.winner) in [int(t.a), int(t.b)], "a tie won by someone else: %s" % what)
			if ri + 1 < c.rounds.size():
				check(c.rounds[ri + 1].ties.any(func(x): return int(t.winner) in [int(x.a), int(x.b)]), "a winner not in the next round: %s" % what)
		c.round_rows(ri)
	add("cups")
	add("ties played", n)


# ---- the World Finals, the European Finals, the African Finals ----

func _intl() -> void:
	var a := OS.get_cmdline_user_args()
	var k: String = a[3] if a.size() > 3 and Tournament.KINDS.has(a[3]) else Tournament.KINDS.keys()[r.randi() % 4]
	Settings.set_value("teams", "intl_results", "original" if r.randf() < 0.2 else "v2")
	var all := Tournament.eligible(k)
	var mine: Dictionary = all[r.randi() % all.size()]
	var t := Tournament.create(k, String(mine.spec), r.randi() % 1000000 + 1)
	var what := "%s as %s" % [t.name, mine.name]
	var specs := {}
	for x in t.teams:
		specs[x.spec] = true
	check(specs.size() == int(Tournament.KINDS[k].teams) and t.teams.filter(func(x): return x.human).size() == 1, "a tournament's teams: %s" % what)
	check(t.groups.all(func(g): return g.size() == 4 or (k == "nations" and g.size() == 3)), "a tournament's groups: %s" % what)
	var n := 0
	var many := "--many" in a   # all of your nation's matches in the engine, and one in twenty of the others
	var real := 100 if many else (3 if r.randf() < 0.4 else 0)
	while not t.completed() and n < 200:
		n += 1
		var i := t.next_index()
		var f: Dictionary = t.fixtures[i]
		var out := [t.unavailable(int(f.home)), t.unavailable(int(f.away))]
		var sp := [String(t.teams[f.home].spec), String(t.teams[f.away].spec)]
		if real > 0 and (bool(t.human_in(i)) or r.randf() < (0.05 if many else 0.03)):
			real -= 1
			OriginalAssets.match_team = [null, null]
			# As the menu does it: your nation is side 0, away too, and brings its goals from the first leg.
			var sw := bool(t.teams[f.away].human)
			OriginalAssets.intl_match = i
			OriginalAssets.intl_swapped = sw
			OriginalAssets.intl_away = sw and not t.neutral(i)
			var first := t.carried(i).duplicate()
			if sw:
				sp.reverse()
				out.reverse()
				first.reverse()
			OriginalAssets.select_teams(sp[0], sp[1])
			for side in 2:
				if not out[side].is_empty():
					BestLineup.leave_out(OriginalAssets.match_team_copy(side), out[side])
			var m := _play("%s %s v %s" % [t.name, sp[0], sp[1]], 0, 2 if t.is_knockout(i) else 0, first)
			add("away", int(sw))
			add("second legs", int(f.has("first")))
			for x in m.ratings:
				check(not out[int(x.side)].has(String(x.name).to_upper()), "an absent man played: %s, %s" % [what, x.name])
			OriginalAssets.intl_match = -1
			OriginalAssets.intl_swapped = false
			OriginalAssets.intl_away = false
			if sw:
				sp.reverse()
				out.reverse()
				m.score.reverse()
				m.pens.reverse()
			t.record(i, m.score[0], m.score[1], m.et, m.pens, MatchDetails.from_flow(flow, sw))
			_details(what, f.details, m.score[0], m.score[1], sp)
		else:
			var q := t.quick(i, r)
			t.record(i, q.hg, q.ag, q.et, q.pens, {}, q.ft)
			_details(what, f.details, q.hg, q.ag, sp)
		for e in f.details.goals + f.details.cards:
			check(not out[int(e[0])].has(String(e[1]).to_upper()) or (e.size() > 4 and bool(e[4])), "an absent man in the report: %s, %s" % [what, e])
		if r.randf() < 0.04:
			var back := Tournament.from_dict(JSON.parse_string(JSON.stringify(t.to_dict())))
			check(JSON.stringify(back.to_dict()) == JSON.stringify(t.to_dict()) and back.next_index() == t.next_index(), "a tournament saved and loaded differs: %s" % what)
			t = back
	var want: int = {"world": 104, "euro": 51, "africa": 52, "nations": 184}[k]
	check(t.completed() and t.fixtures.size() == want and t.champion() >= 0, "a tournament's matches: %d, not %d, in %s" % [t.fixtures.size(), want, what])
	for g in t.groups.size():
		var tb := t.group_table(g)
		check(tb.size() == t.groups[g].size() and tb.all(func(x): return int(x.p) == (3 if k != "nations" else (tb.size() - 1) * 2)), "a group's table: %s" % what)
	for f in t.fixtures:
		if f.stage != "group" and int(f.get("leg", 0)) != 1:
			check(Tournament.winner_of(f) >= 0, "a knockout match nobody won: %s" % what)
	add(k)
	add("fixtures", t.fixtures.size())


# ---- careers ----

func _career(country: String) -> void:
	var pack := {}
	if country == "England" or country == "":
		pack = C26Pack.load_pack(C26Pack.installed().keys()[0])
	if country != "England" and (country == "" and r.randf() < 0.7 or country != ""):
		var names := C26World.countries().map(func(x): return x.name).filter(func(x): return x != "England")
		pack = C26World.pack_for(country if country != "" else names[r.randi() % names.size()])
	var played: Array = pack.teams
	var club := String(played[r.randi() % played.size()].id)
	var seed := r.randi() % 1000000
	var c := C26Career.start(pack, club, seed)
	if c.division_index() < 0:   # a club whose division isn't played: one that is
		club = String(c.season.s.divisions[r.randi() % c.season.s.divisions.size()].teams[0])
		c = C26Career.start(pack, club, seed)
	var tag := "%s %s %d" % [c.country(), club, seed]
	print("career: ", tag)
	add("careers")
	C26Career.slot = "soak"
	for year in (15 if mode == "manager" else 4):
		if not more() and year > 0:
			break
		var t0 := Time.get_ticks_msec()
		var real := 12 if "--many" in OS.get_cmdline_user_args() else 3
		var guard := 0
		var each := r.randi_range(6, 20)
		while not c.season.finished() and guard < 1500:
			guard += 1
			_offers(c)
			if mode == "manager":
				_manage(c, tag)
				if c.club == "":   # out of work until somebody asks
					C26Jobs.wait(c)
					add("days out of work")
					continue
				if r.randf() < 0.02:
					c = _again(c, tag)
			var m := c.pending()
			if m.is_empty():
				c.advance()
			elif real > 0 and guard % each == 0:
				real -= 1
				c = _career_match(c, m, tag)
				if c == null:
					return
			else:
				c.quick_player(m)
		check(c.season.finished(), "a season that never ends: %s %s" % [tag, c.season.s.label])
		_season(c, "%s %s" % [tag, c.season.s.label])
		_pages(c)
		var label := String(c.season.s.label)
		if mode == "manager" and c.club == "":
			C26Jobs.wait(c)
			continue
		var before := {}
		for d in c.season.s.divisions:
			for id in d.teams:
				before[id] = true
		var entry := c.next_season()
		check(entry.errors.is_empty(), "the next season's divisions: %s %s" % [tag, entry.errors])
		check(entry.awards.values().all(func(x): return x.has("player") and x.has("manager")), "a division without its awards: %s %s" % [tag, label])
		_squads(c, tag + " " + label)
		add("seasons")
		c.save("soak")
		var back := C26Career.load_slot("soak")
		check(back != null and back.season.s.label == c.season.s.label and back.budget == c.budget and back.ballon.size() == c.ballon.size() and back.history.size() == c.history.size(), "a career saved and loaded differs: %s" % tag)
		c = back
		check(Time.get_ticks_msec() - t0 < 240000, "a slow season: %s, %d s" % [tag, (Time.get_ticks_msec() - t0) / 1000])
		if c.club == "" or String(c.jobs.get("sack", "")) != "":
			add("sacked")
			if mode != "manager":
				break
			if c.club != "":
				C26Jobs.sacked(c)


## Where two saves differ: ["path: this, that", ...].
func _differs(a, b, at: String) -> Array:
	var out := []
	if a is Dictionary and b is Dictionary:
		for k in a.keys() + b.keys().filter(func(x): return not a.has(x)):
			if out.size() < 8:
				out.append_array(_differs(a.get(k), b.get(k), at + "/" + str(k)))
	elif a is Array and b is Array and a.size() == b.size():
		for i in a.size():
			if out.size() < 8:
				out.append_array(_differs(a[i], b[i], "%s/%d" % [at, i]))
	elif typeof(a) != typeof(b) or a != b:
		out.append("%s: %s, %s" % [at, str(a).left(160), str(b).left(160)])
	return out


func _again(c: C26Career, tag: String) -> C26Career:
	c.save("soak")
	var a := JSON.stringify(JSON.parse_string(FileAccess.get_file_as_string(C26Career.DIR + "/soak.json")))
	var back := C26Career.load_slot("soak")
	if not check(back != null, "a career that won't load: %s" % tag):
		return c
	back.save("soak")
	var b := JSON.stringify(JSON.parse_string(FileAccess.get_file_as_string(C26Career.DIR + "/soak.json")))
	check(a == b, "a career saved, loaded and saved again differs: %s %s" % [tag, "" if a == b else str(_differs(JSON.parse_string(a), JSON.parse_string(b), "").slice(0, 6))])
	add("saved and loaded")
	return back


## A busy manager's day: a few random things from the menus' own calls, then what must hold of his squad and money.
func _manage(c: C26Career, tag: String) -> void:
	if c.jobs.get("offers", []).size() > 0 and (c.club == "" or r.randf() < 0.15):
		var to := String(c.jobs.offers[0].club)
		if C26Jobs.take(c, to):
			add("jobs taken")
	if c.club == "":
		return
	var what := "%s %s day %s at %s" % [tag, c.season.s.label, c.season.s.day, c.club]
	var did := []
	if r.randf() < 0.01:   # an injury crisis (22 Dec): the under 21s
		var out := {}
		for p in C26Market.squad(c, c.club).players:
			if r.randf() < 0.75:
				out[String(p.name)] = r.randi_range(1, 4)
		c.injuries[c.club] = out
		C26Youth.call_up(c)
		add("under 21s up", C26Youth.called(c).size())
	var mine: Dictionary = C26Market.squad(c, c.club)
	if r.randf() < 0.02:
		mine.tactic = r.randi() % TacticList.count()
	for p in C26Youth.called(c):
		if r.randf() < 0.02:
			var at: int = mine.players.find(p)
			var res: Dictionary = C26Youth.keep(c, at) if r.randf() < 0.5 else C26Youth.send_back(c, at)
			add("under 21s kept or sent back" if res.ok else "under 21s: refused")
			break
	if r.randf() < 0.05:
		var one := String(mine.players[r.randi() % mine.players.size()].name)
		if bool(C26Deals.keep(c, one).ok):
			add("not for sale or for sale again")
	check(not c.offers.any(func(o): return c.kept.has(String(o.get("player", "")))), "a bid for a man not for sale: %s" % what)
	for k in r.randi_range(0, 3):
		var ps: Array = C26Market.squad(c, c.club).players
		var i := r.randi() % ps.size()
		var name := String(ps[i].name)
		var got := {}
		var act := r.randi() % 12
		if C26Youth.is_youth(ps[i]) and act in [7, 8]:   # no contract page for them
			continue
		match act:
			0, 1:
				var list := C26Market.for_sale(c, r.randi() % 4, -1, "", {"max_price": "budget", "joins": r.randf() < 0.7, "sort": C26Market.SORTS[r.randi() % 6]})
				if not list.is_empty():
					var e: Dictionary = list[r.randi() % mini(list.size(), 30)]
					var fee := int(float(e.asking) * r.randf_range(0.8, 1.2))
					got = C26Deals.send(c, e.club, e.index, fee, r.randi_range(1, 5)) if C26Deals.on() else C26Market.bid(c, e.club, e.index, fee)
			2:
				got = C26Deals.toggle_list(c, i, false) if C26Deals.on() else C26Market.sell(c, i)
			3:
				got = C26Deals.toggle_list(c, i, true, -1, ["", "jan", "end"][r.randi() % 3]) if C26Deals.on() else C26Moves.loan_out(c, i, ["jan", "end"][r.randi() % 2])
			4:
				var list := C26Market.for_sale(c, -1, -1, "", {"max_price": -1})
				if not list.is_empty():
					var e: Dictionary = list[r.randi() % list.size()]
					got = C26Moves.loan_in(c, e.club, e.index, ["jan", "end"][r.randi() % 2])
			5:
				if not c.offers.is_empty():
					if c.offers[0].has("loan"):
						C26Deals.ask_more_loan(c)
					else:
						C26Deals.ask_more(c, int(int(c.offers[0].fee) * 1.15))
			6:
				if not c.free.is_empty():
					got = C26Contracts.sign_free(c, r.randi() % c.free.size())
			7:
				if C26Contracts.has(c):
					got = C26Contracts.offer(c, i, c.year + r.randi_range(1, 5))
			8:
				if C26Contracts.has(c) and r.randf() < 0.3:
					got = C26Contracts.release(c, i)
			9:
				var plans := C26Stadium.plans(c)
				if r.randf() < 0.4 and not C26Stadium.extras(c).is_empty():
					got = {"ok": C26Stadium.fit(c, C26Stadium.extras(c)[-1 if r.randf() < 0.2 else 0].id)}
				elif not plans.is_empty():
					got = {"ok": C26Stadium.build(c, plans[r.randi() % plans.size()].id)}
			10:
				var j := r.randi() % ps.size()
				if (int(ps[i].position) == 0) == (int(ps[j].position) == 0):
					C26Market.swap(c, i, j)
					got = {"ok": true}
			11:
				if not c.replies.is_empty():
					got = C26Deals.pay_their_price(c, String(c.replies[r.randi() % c.replies.size()].player))
				else:
					C26Contracts.offer_all(c)
		if bool(got.get("ok", false)):
			add("deals of kind %d" % act)
			did.append([act, name])
	var sq: Array = C26Market.squad(c, c.club).players
	var shirts := {}
	var names := {}
	for p in sq:
		shirts[int(p.shirt)] = int(shirts.get(int(p.shirt), 0)) + 1
		names[String(p.name)] = int(names.get(String(p.name), 0)) + 1
	check(range(1, 12).all(func(s): return int(shirts.get(s, 0)) == 1), "the eleven's shirts after %s: %s, %s" % [did, what, shirts])
	check(names.values().all(func(n): return n == 1), "one man twice in the squad after %s: %s" % [did, what])
	check(sq.size() >= 11 and sq.size() <= 60, "a squad of %d after %s: %s" % [sq.size(), did, what])
	check(sq.any(func(p): return int(p.position) == 0), "no keeper at the club after %s: %s" % [did, what])
	check(c.budget > -50000000, "deep in debt after %s: %s, %s" % [did, what, C26Market.money(c.budget)])
	if r.randf() < 0.05:   # his pages
		C26Jobs.rows(c)
		C26Board.rows(c)
		C26Deals.news(c)
		C26Contracts.news(c)
		C26Deals.watch_news(c)


## What a player does now and then: answers the offers for his players.
func _offers(c: C26Career) -> void:
	if c.offers.size() > 0 and r.randf() < 0.5:
		C26Market.answer_offer(c, r.randf() < 0.3)
		add("offers answered")


## The club's match in the real engine, recorded as the game does it (match_view.gd).
func _career_match(c: C26Career, m: Dictionary, tag: String) -> C26Career:
	c.match_setup(m)
	var swapped: bool = m.away == c.club
	var other: String = m.home if swapped else m.away
	var squads := C26Market.all_squads(c)
	OriginalAssets.select_teams("c26:" + c.club, "c26:" + other)
	OriginalAssets.match_team = [C26Squads.team_for(c.club, c.name_of(c.club), squads), C26Squads.team_for(other, c.name_of(other), squads)]
	for side in 2:
		var why := {}
		for n in c.unavailable(c.club if side == 0 else other):
			why[String(n).to_upper()] = "OUT"
		OriginalAssets.unavailable[side] = why
	var setup := C26Career.match_extra(m, swapped)
	var g := _play("career %s: %s v %s" % [tag, c.club, other], 0, int(setup.extra), setup.carried)
	add("career matches")
	var x := m.duplicate(true)
	x.goals = flow.goals.filter(func(e): return not bool(e.get("shootout", false)) and String(e.get("name", "")) != "").map(
		func(e): return [int(e.side), String(e.name), flow.goal_minute(e), 0, int(e.scorer_side) != int(e.side), bool(e.get("penalty", false))])
	x.scorers = []
	for e in flow.goals:
		if not bool(e.get("shootout", false)) and int(e.scorer) >= 0 and int(e.scorer_side) == int(e.side):
			x.scorers.append([int(e.side), flow.scorer_name(e)])
	var best: Dictionary = flow.man_of_the_match()
	x.motm = [int(best.side), String(best.name)] if not best.is_empty() else []
	x.ratings = flow.player_ratings().map(func(e): return [int(e.side), String(e.name), roundi(float(e.rating) * 10.0), int(e.goals), int(e.assists), int(e.passes_ok), int(e.won), int(e.position)])
	x.injuries = flow.injury_log.map(func(e): return [int(e.side), String(e.name), bool(e.serious)])
	x.cards = flow.card_log.map(func(e): return [int(e.side), String(e.name), int(e.minute), bool(e.red)])
	var before := _apps(c, c.club)
	for e in x.ratings:
		check(not C26Stats._named(c, c.club if int(e[0]) == 0 else other, String(e[1])).is_empty(), "a rated player the career doesn't know: %s, %s" % [tag, e])
	c.save("soak")
	var home_goals: int = g.score[1] if swapped else g.score[0]
	C26Career.record_played(x, swapped, g.score, g.et, g.pens)
	c = C26Career.load_slot("soak")
	check(_apps(c, c.club) >= before + 11, "a played match's players weren't counted: %s, %d then %d" % [tag, before, _apps(c, c.club)])
	var last := C26View.club_last(c)
	if not last.is_empty() and c.club in [last.home, last.away] and [last.home, last.away] == [m.home, m.away]:
		check(int(last.hg) == home_goals, "a played match's score: %s, %s for %s" % [tag, [last.hg, last.ag], g.score])
	return c


func _apps(c: C26Career, id: String) -> int:
	return C26Stats.club_players(c, id).reduce(func(t, x): return t + x.apps, 0)


func _season(c: C26Career, what: String) -> void:
	var s: Dictionary = c.season.s
	var all: Array = s.divisions + s.get("abroad", [])
	for i in all.size():
		var d: Dictionary = all[i]
		var tb: Array = c.season.table(i) if i < s.divisions.size() else c.season.abroad_table(i - s.divisions.size())
		var sum := {"w": 0, "l": 0, "gf": 0, "ga": 0}
		for x in tb:
			for k in sum:
				sum[k] += int(x[k])
		check(tb.size() == d.teams.size() and sum.w == sum.l and sum.gf == sum.ga, "a division's sums: %s %s %s" % [what, d.name, sum])
		check(tb.map(func(x): return int(x.p)).max() - tb.map(func(x): return int(x.p)).min() == 0, "a division's clubs played different numbers: %s %s" % [what, d.name])
		for id in [tb[0].team, tb[-1].team]:
			var line := C26ClubStats.positions(c, id)
			check(not line.is_empty() and line[-1] == (1 if id == tb[0].team else tb.size()), "a club's place on the graph: %s %s %s" % [what, id, line.slice(-3)])
	# Every goal and every appearance, against the players' figures.
	var goals := {}
	var games := {}
	var mine := {}
	for d in s.divisions:
		for id in d.teams:
			mine[id] = true
	var wrong := 0
	for f in C26View.fixtures(c):
		if not bool(f.get("played", true)) or not f.has("goals"):
			continue
		for side in 2:
			var id: String = f.home if side == 0 else f.away
			games[id] = int(games.get(id, 0)) + 1
		if (f.goals as Array).size() != int(f.hg) + int(f.ag):
			wrong += 1
		for g in f.goals:
			if not bool(g[4]):
				var key := "%s|%s" % [f.home if int(g[0]) == 0 else f.away, String(g[1]).to_upper()]
				goals[key] = int(goals.get(key, 0)) + 1
	check(wrong == 0, "results whose scorers don't make the score: %d in %s" % [wrong, what])
	var off := []
	var sums := {"apps": 0, "goals": 0, "assists": 0}
	for key in s.pstats:
		var id := String(key).get_slice("|", 0)
		var e: Dictionary = s.pstats[key]
		var avg := float(e.r) / maxf(float(e.a), 1.0) / 10.0
		sums.apps += int(e.a)
		sums.goals += int(e.g)
		sums.assists += int(e.s)
		check(avg >= 3.0 and avg <= 10.0, "an average rating: %s %s %.1f" % [what, key, avg])
		if mine.has(id):
			if int(e.g) != int(goals.get("%s|%s" % [id, String(key).get_slice("|", 1).to_upper()], 0)):
				off.append("%s %d not %d" % [key, int(e.g), int(goals.get("%s|%s" % [id, String(key).get_slice("|", 1).to_upper()], 0))])
			check(int(e.a) <= int(games.get(id, 0)) and int(e.mo) <= int(e.a) and int(e.c) <= int(e.a), "more matches than his club: %s %s %s of %d" % [what, key, e.a, games.get(id, 0)])
	check(off.is_empty(), "players' goals that don't match the results: %d in %s, such as %s" % [off.size(), what, off.slice(0, 3)])
	check(sums.assists < sums.goals and sums.assists > sums.goals * 0.5, "assists: %s %s" % [what, sums])
	add("goals counted", sums.goals)


func _squads(c: C26Career, what: String) -> void:
	var seen := {}
	var twice := []
	var bad := []
	for d in c.season.s.divisions:
		check(d.teams.size() > 1, "an empty division: %s %s" % [what, d.name])
		for id in d.teams:
			check(not seen.has("club " + id), "a club in two divisions: %s %s" % [what, id])
			seen["club " + id] = true
			var ps: Array = C26Market.squad(c, id).get("players", [])
			var xi := ps.filter(func(p): return int(p.shirt) >= 1 and int(p.shirt) <= 11)
			var shirts := {}
			for p in ps:
				shirts[int(p.shirt)] = true
			if xi.size() != 11 or xi.filter(func(p): return int(p.position) == 0).size() != 1:
				bad.append("%s: %d start, %d keepers" % [id, xi.size(), xi.filter(func(p): return int(p.position) == 0).size()])
			var names := {}
			for p in ps:
				if names.has(p.name):
					twice.append("%s %s" % [id, p.name])
				names[p.name] = true
			if id == c.club:
				check(ps.size() >= 11 and ps.size() <= 45, "your squad's size: %s, %d" % [what, ps.size()])
	check(bad.is_empty(), "elevens: %d in %s, such as %s" % [bad.size(), what, bad.slice(0, 3)])
	add("namesakes at a club", twice.size())
	check(c.budget > -5000000, "your club's money: %s %s" % [what, C26Market.money(c.budget)])


## Every page of figures reads.
func _pages(c: C26Career) -> void:
	for id in [c.club, c.season.s.divisions[0].teams[0]] + (c.season.s.abroad[0].teams.slice(0, 1) if not c.season.s.get("abroad", []).is_empty() else []):
		check(C26ClubStats.rows(c, id).size() > 4, "a club's page: %s" % id)
	for x in C26Stats.club_players(c, c.club):
		check(C26Stats.seasons(c, c.club, x.name).size() >= 1, "a player's seasons: %s" % x.name)
		C26Stats.player_rows(c, c.club, x.name)
	for di in c.season.s.divisions.size():
		C26Stats.month_rows(c, di)
	C26Stats.season_award_rows(c)
	C26Stats.records_rows(c)
	C26Stats.manager_rows(c)
	C26View.history_rows(c)
	for x in C26View.competitions(c):
		C26View.competition_rows(c, String(x[0]) if x is Array else String(x.id) if x is Dictionary else String(x))
