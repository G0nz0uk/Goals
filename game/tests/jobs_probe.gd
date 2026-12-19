extends SceneTree
## A manager's reputation, job offers, the sack and the wait for a club (C26Jobs), and the summers' tournaments
## (C26Summers; 19 Dec). godot --headless --path game --script res://tests/jobs_probe.gd

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("ok    " if ok else "FAIL  ") + what)


func _init() -> void:
	var real := Settings.PATH
	Settings.PATH = "user://jobs_test_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))   # left by a run that was stopped
	Settings.reread()
	var ids := C26Pack.installed().keys()
	ids.sort()
	if ids.is_empty():
		print("JOBS: no 2026/27 pack imported, skipped")
		quit()
		return
	var pack := C26Pack.load_pack(ids[0])
	var squads := C26Squads.load_squads(ids[0])
	var probe := C26Career.start(pack, "", 5, squads)
	var club: String = probe.season.s.divisions[2].teams[3]
	var c := C26Career.start(pack, club, 5, squads)
	var rep := C26Jobs.reputation(c)
	check(rep == C26Jobs.size_of(c, club) and rep > 0 and rep < 60, "it begins as the club's size (%d, %s)" % [rep, C26Jobs.word(rep)])
	# A good season.
	var entry := {"club": {"outcome": "promoted", "division": "League One"}, "divisions": [{"champions": club}], "cups": {"FA": club}}
	C26Board.expected(c)
	C26Jobs.season_end(c, entry)
	check(C26Jobs.reputation(c) > rep and String(c.jobs.sack) == "", "a title and a cup: %d to %d" % [rep, C26Jobs.reputation(c)])
	c.board["last"] = "good"
	c.jobs.rep = 70
	var asked := {}
	for seed in 12:
		c.rng.seed = seed
		c.jobs.offers = []
		C26Jobs.look(c)
		for o in c.jobs.offers:
			asked[o.club] = true
	check(asked.size() > 2 and asked.keys().all(func(id): return C26Jobs.size_of(c, id) > C26Jobs.size_of(c, club) and C26Jobs.size_of(c, id) <= 78), "bigger clubs within reach ask (%d of them)" % asked.size())
	c.board["last"] = "poor"
	c.jobs.offers = []
	C26Jobs.look(c)
	check(c.jobs.offers.is_empty(), "nobody asks after a poor season")
	# Moving.
	var to: String = asked.keys()[0]
	check(not C26Jobs.take(c, to), "not without being asked")
	c.jobs.offers = [{"club": to, "season": c.season.s.label, "window": 0, "why": ""}]
	var money := C26Market.budget_of(c, to)
	var had := c.budget
	check(C26Jobs.take(c, to) and c.club == to and c.budget == money and C26Market.budget_of(c, club) == had, "%s: their money (%s), the old club keeps its own" % [c.name_of(to), C26Market.money(money)])
	check(C26Stadium.wait(c) == C26Stadium.SETTLE and C26Board.allowance(c) >= 0 and C26Market.squad(c, to).players.size() >= 16, "a new board, ground and squad")
	check(C26Jobs.was_mine(c, club, c.season.s.label, 0) and C26Jobs.was_mine(c, to, "2030/31", 5) and not C26Jobs.was_mine(c, club, "2030/31", 5), "your record knows which club was yours when")
	c.board["last"] = "good"
	c.jobs.rep = 100
	for seed in 12:
		c.rng.seed = seed
		C26Jobs.look(c)
	check(c.jobs.offers.is_empty(), "nobody asks in the season you joined")
	c.jobs.rep = 70
	check(C26Stats.manager_rows(c).any(func(x): return String(x.text).contains(c.name_of(club)) and String(x.text).contains(c.name_of(to))), "both clubs are on your record")
	# A bad run.
	for k in 9:
		C26Jobs.result(c, {"kind": "league", "home": to, "away": "x"}, 0, 1)
	check(int(c.jobs.warned) < 0, "nine defeats: no warning yet")
	c.board["last"] = "poor"
	C26Jobs.result(c, {"kind": "league", "home": to, "away": "x"}, 0, 1)
	check(int(c.jobs.warned) == 0 and C26Jobs.news(c).contains("WARN") and String(c.jobs.sack) == "", "ten: the board warn you")
	var more := 0
	while String(c.jobs.sack) == "" and more < 40:
		more += 1
		c.season.s.day = 5 + more % 15
		C26Jobs.result(c, {"kind": "league", "home": to, "away": "x"}, 0, 1)
	check(more >= C26Jobs.GRACE and more < 40, "then the sack, %d matches later (%s)" % [more, c.jobs.sack])
	c.season.s.day = 0
	var before := C26Jobs.reputation(c)
	C26Jobs.sacked(c)
	check(c.club == "" and C26Jobs.reputation(c) < before and C26Jobs.rows(c).size() > 5, "out of work")
	var days := 0
	while c.jobs.offers.is_empty() and days < 30:
		days += 1
		C26Jobs.wait(c)
	check(days <= C26Jobs.IDLE_MOST and not c.jobs.offers.is_empty(), "somebody asks after %d days" % days)
	c = C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	var last := String(c.jobs.offers[0].club)
	check(C26Jobs.take(c, last) and c.jobs.spells.size() == 3, "saved, loaded, and a new job at %s" % c.name_of(last))
	c.simulate_season()
	var e := c.next_season()
	check(String(e.club_id) == last and C26Stats.manager_rows(c).size() > 5 and C26View.history_rows(c).size() > 5 and c.history.size() == 1, "the season ends there, your record whole")
	# Relegated with a club that shouldn't be: about half lose their job.
	var out := 0
	for seed in 20:
		var d := C26Career.start(pack, club, 5, {}) if seed == 0 else c
		d.rng.seed = seed
		d.jobs.sack = ""
		d.board = {"season": d.season.s.label, "expected": 5}
		C26Jobs.season_end(d, {"club": {"outcome": "relegated", "division": "X"}, "divisions": [], "cups": {}})
		out += int(String(d.jobs.sack) != "")
	check(out >= 4 and out <= 16, "relegation costs the job %d times in 20" % out)
	Settings.set_value("teams", "jobs", false)
	c.jobs.sack = ""
	C26Jobs.season_end(c, {"club": {"outcome": "relegated", "division": "X"}, "divisions": [], "cups": {}})
	check(String(c.jobs.sack) == "" and C26Jobs.news(c) == "", "off: your job is safe")
	Settings.set_value("teams", "jobs", true)
	# The summers.
	check(C26Summers.kinds(2028) == ["euro", "africa"] and C26Summers.kinds(2030) == ["world"] and C26Summers.kinds(2029).is_empty(), "the years")
	if Tournament.nations().size() >= 48:
		for year in [2028, 2030]:
			c.year = year
			c.tournaments = []
			var t0 := Time.get_ticks_msec()
			C26Summers.play(c)
			check(c.tournaments.size() == C26Summers.kinds(year).size() and c.tournaments.all(func(t): return String(t.winner) != "" and t.rows.size() > 60), "%s (%d ms)" % [", ".join(c.tournaments.map(func(t): return "%s: %s, %s" % [t.name, t.winner, t.final])), Time.get_ticks_msec() - t0])
		check(C26Summers.unseen(C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))), "kept, to be shown once")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.PATH = real
	Settings.reread()
	print("JOBS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
