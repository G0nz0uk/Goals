extends SceneTree
## The Cup (cup.gd): draws, legs, away goals, extra time, penalties, replays, saving. Prints
## "CUP PROBE: n checks, m failures".

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)


func _teams(n: int) -> Array:
	var out := []
	for f in Teams.match_files():
		for t in Teams.original(f[0]):
			if out.size() < n:
				out.append({"spec": "%s:%s" % [f[0], t.name], "name": t.name, "human": false})
	return out


func _run(c: Cup, rng: RandomNumberGenerator) -> int:
	var n := 0
	while n < 2000:
		var at := c.next_match()
		if at.is_empty():
			break
		var r := c.quick(at, rng)
		c.record(at, int(r.hg), int(r.ag), bool(r.et), r.pens)
		n += 1
	return n


func _init() -> void:
	Cup.CURRENT = "user://cup_test.json"
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	# Every number of rounds and every rule finishes with one winner.
	for rounds in range(1, Cup.MAX_ROUNDS + 1):
		for legs in 3:
			for pens in 3:
				for et in [false, true]:
					var c := Cup.new()
					c.rounds_count = rounds
					for k in c.stages:
						c.stages[k] = {"legs": legs, "extra_time": et, "penalties": pens}
					c.teams = _teams(Cup.teams_for(rounds))
					c.start(1000 + rounds * 31 + legs * 7 + pens)
					var played := _run(c, rng)
					var ok := c.completed() and c.rounds.size() == rounds and c.winner() >= 0
					check(ok, "%d rounds, legs %d, pens %d, et %s: a winner after %d matches" % [rounds, legs, pens, et, played])
	# Names of the rounds.
	check(Cup.round_name(0, 5) == "1ST ROUND" and Cup.round_name(1, 5) == "2ND ROUND" and Cup.round_name(2, 5) == "QUARTER-FINALS", "round names (5 rounds)")
	check(Cup.round_name(0, 1) == "FINAL" and Cup.round_name(0, 2) == "SEMI-FINALS", "round names (1 and 2 rounds)")

	# Hand-made ties.
	var c := Cup.new()
	c.rounds_count = 1
	c.teams = _teams(2)
	c.stages.final = {"legs": 2, "extra_time": true, "penalties": 1}
	c.start(7)
	var at := c.next_match()
	var m := c.match_at(at)
	c.record(at, 2, 1)   # first leg
	check(c.rounds[0].ties[0].how == "1ST LEG" and c.next_match().size() == 3, "a first leg, then the second")
	var at2 := c.next_match()
	var rule := c.match_rule(at2)
	check(rule.away_goals and int(rule.extra) == 2 and rule.carried == [1, 2], "second leg: carried goals, extra time then penalties, away goals (%s)" % [rule])
	c.record(at2, 1, 0)  # 1-2 then 1-0: 2-2 on aggregate, the second leg's home side scored 1 away
	check(int(c.rounds[0].ties[0].winner) == int(m.away) and c.rounds[0].ties[0].how == "WIN ON AWAY GOALS", "away goals decide (%s)" % c.rounds[0].ties[0].how)

	var d := Cup.new()
	d.rounds_count = 1
	d.teams = _teams(2)
	d.stages.final = {"legs": 0, "extra_time": false, "penalties": 0}
	d.start(9)
	var a := d.next_match()
	check(int(d.match_rule(a).extra) == 0, "no extra time, no penalties: a normal match")
	d.record(a, 1, 1)
	check(d.rounds[0].ties[0].how == "REPLAY NEEDED" and String(d.match_at(d.next_match()).kind) == "replay1", "a draw needs a replay")
	for k in 4:
		d.record(d.next_match(), 0, 0)
	var fifth := d.next_match()
	check(String(d.match_at(fifth).kind) == "replay5" and int(d.match_rule(fifth).extra) == 3, "the fifth replay goes to penalties")
	d.record(fifth, 2, 2, false, [4, 3])
	check(d.completed() and d.rounds[0].ties[0].how == "WIN ON PENALTIES", "won on penalties after five replays")

	var e := Cup.new()
	e.rounds_count = 1
	e.teams = _teams(2)
	e.stages.final = {"legs": 0, "extra_time": true, "penalties": 2}
	e.start(11)
	check(int(e.match_rule(e.next_match()).extra) == 1, "penalties only in a replay: the first match has extra time only")
	e.record(e.next_match(), 1, 1, true)
	check(int(e.match_rule(e.next_match()).extra) == 2, "the replay has extra time then penalties")

	# The match's away goals (MatchFlow._level): 2-2 on aggregate, side 0 scored 1 away, side 1 none.
	var mf := MatchFlow.new()
	mf.carried = [1, 2]
	mf.score = [1, 0]
	mf.away_side = 1
	mf.carried_away = [1, 0]
	check(not mf._level(), "level on aggregate but not on away goals: no extra time")
	mf.score = [1, 1]
	mf.carried = [1, 2]
	mf.score = [2, 1]   # 3-3, away goals 1-1
	check(mf._level(), "level on aggregate and away goals: extra time")
	mf.away_side = -1
	mf.score = [1, 0]
	check(mf._level(), "without away goals 2-2 is level")

	# Saved and loaded.
	var f := Cup.new()
	f.rounds_count = 3
	f.teams = _teams(8)
	f.start(3)
	_run(f, rng)
	f.save()
	var g := Cup.load_from()
	check(g != null and JSON.stringify(g.to_dict()) == JSON.stringify(f.to_dict()), "a cup loads back the same")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Cup.CURRENT))
	# Scorers with minutes, cards and the man of the match (MatchDetails; owner, 6 Dec), in the
	# Cup and the League, kept through saving.
	var dc := Cup.new()
	dc.rounds_count = 2
	dc.teams = _teams(4)
	dc.start(11)
	_run(dc, rng)
	var all_goals := 0
	var all_scorers := 0
	var timed := true
	for dr in dc.rounds:
		for dt in dr.ties:
			for mm in dt.matches:
				all_goals += int(mm.hg) + int(mm.ag)
				var dd: Dictionary = mm.get("details", {})
				all_scorers += (dd.get("goals", []) as Array).size()
				for gg in dd.get("goals", []):
					timed = timed and int(gg[2]) >= 1 and int(gg[2]) <= 120
	check(all_goals > 0 and all_scorers == all_goals and timed, "every cup goal has a scorer and a minute (%d of %d)" % [all_scorers, all_goals])
	check(not MatchDetails.leaders(dc.stats, "scorers").is_empty() and not dc.last_details.is_empty(), "the cup's top scorers and the last match's details")
	dc.save("user://cup_details_test.json")
	var dc2 := Cup.load_from("user://cup_details_test.json")
	check(dc2 != null and dc2.stats == dc.stats and MatchDetails.line(dc2.last_details) == MatchDetails.line(dc.last_details),
		"the cup's details and tables are saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://cup_details_test.json"))
	var lg := League.new()
	lg.teams = _teams(6)
	lg.make_fixtures()
	var cards := 0
	while lg.next_index() >= 0:
		var i := lg.next_index()
		var q := lg.quick_result(i, rng)
		lg.record(i, q.x, q.y)
		cards += (lg.fixtures[i].details.cards as Array).size()
	var lgoals := 0
	for le in MatchDetails.leaders(lg.stats, "scorers", 999):
		lgoals += int(le.n)
	var total := 0
	for lf in lg.fixtures:
		total += int(lf.home_goals) + int(lf.away_goals)
	check(total > 0 and lgoals == total, "the league's top scorers add up to its goals (%d of %d)" % [lgoals, total])
	check(cards > 0 and not MatchDetails.leaders(lg.stats, "yellow").is_empty(), "the league's cards (%d)" % cards)
	check(MatchDetails.line(lg.last_details).contains("MOTM"), "the last result's line: %s" % MatchDetails.line(lg.last_details))
	# A league or cup saved before details were kept (before 6 Dec) gets them made up on loading.
	var old_lg := lg.to_dict()
	old_lg.erase("stats")
	for of in old_lg.fixtures:
		of.erase("details")
	var back_lg := League.from_dict(JSON.parse_string(JSON.stringify(old_lg)))
	var back_goals := 0
	for be in MatchDetails.leaders(back_lg.stats, "scorers", 999):
		back_goals += int(be.n)
	check(back_goals == total and back_lg.fixtures.all(func(bf): return bf.has("details")), "an old league's details are made up on loading (%d goals)" % back_goals)
	var old_cup := dc.to_dict()
	old_cup.erase("stats")
	for orr in old_cup.rounds:
		for ot in orr.ties:
			for om in ot.matches:
				om.erase("details")
	var back_cup := Cup.from_dict(JSON.parse_string(JSON.stringify(old_cup)))
	check(not MatchDetails.leaders(back_cup.stats, "scorers").is_empty(), "an old cup's top scorers are made up on loading")
	var rows := MatchDetails.card_rows("NORTH LONDON RED", "WEST LONDON BLUE", 2, 1, true, "FT", lg.last_details)
	check(rows.size() >= 2 and rows[0].first and rows[-1].last and String(rows[0].card) == "score", "a result card's rows")
	# v2 results (Settings teams/quick_results): the means.
	var even := League.v2_means({"rating": 4000, "keeper": 92}, {"rating": 4000, "keeper": 92}, true)
	var home := League.v2_means({"rating": 4000, "keeper": 92}, {"rating": 4000, "keeper": 92}, false)
	var strong := League.v2_means({"rating": 5126, "keeper": 95}, {"rating": 3491, "keeper": 93}, true)
	check(is_equal_approx(even.x, 1.3) and is_equal_approx(even.y, 1.3) and home.x > home.y and strong.x > 1.8 and strong.y < 0.9,
		"v2 results' means: even %s, home %s, strong v weak %s" % [even, home, strong])
	# The referee's shirt against the kits (owner, 6 Dec: all black clashed).
	var mv = load("res://scripts/match/match_view.gd")
	var ref_plain: Color = mv.pick_referee_shirt([Color.RED, Color.WHITE, Color.BLUE, Color.WHITE])
	var ref_black: Color = mv.pick_referee_shirt([Color(0.05, 0.05, 0.05), Color(0.1, 0.1, 0.1), Color.RED, Color.WHITE])
	var ref_yellow: Color = mv.pick_referee_shirt([Color.BLACK, Color.BLACK, Color(1, 0.9, 0.2), Color.BLACK])
	check(ref_plain.get_luminance() < 0.1 and ref_black.get_luminance() > 0.3 and ref_yellow != ref_black and ref_yellow.get_luminance() > 0.1,
		"the referee's shirt: black %s, against black %s, against black and yellow %s" % [ref_plain.to_html(false), ref_black.to_html(false), ref_yellow.to_html(false)])
	lg.restart()
	check(lg.stats.is_empty() and lg.last_details.is_empty(), "a restarted league's tables are cleared")
	print("CUP PROBE: %d checks, %d failures" % [checks, failures])
	quit()
