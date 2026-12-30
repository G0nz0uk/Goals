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


## A league's worth (owner, 23 Dec): ten perfect seasons in Scotland, in the First Division and in Fourth Division.
func _leagues(pack: Dictionary, squads: Dictionary) -> void:
	var sco := C26World.pack_for("Scotland")
	var got := {}
	for w in [["Scotland", 0], ["England", 0], ["England", 1], ["England", 3]]:
		var c: C26Career
		if w[0] == "England":
			var probe := C26Career.start(pack, "", 5, squads)
			c = C26Career.start(pack, String(probe.season.s.divisions[w[1]].teams[0]), 5, squads)
		else:
			c = C26Career.start(sco, String(sco.teams[0].id), 5)
			c = C26Career.start(sco, String(C26Jobs._clubs(c)[0]), 5)
			c.season.s.divisions[0].teams.erase(c.club)   # top of a table nobody has played in: that goes by the list
			c.season.s.divisions[0].teams.push_front(c.club)
		check(C26Contracts._tier(c, c.club) == w[1] + 1, "%s's division %d counts as that (%d)" % [w[0], w[1] + 1, C26Contracts._tier(c, c.club)])
		var entry := {"club": {"outcome": "", "division": "x"}, "divisions": [{"champions": c.club}], "cups": {"FA": c.club}}
		for y in 12:
			C26Jobs.season_end(c, entry)
		got["%s %d" % w] = C26Jobs.reputation(c)
		if w[0] == "Scotland":
			check(C26Jobs.at_home(c) == 100, "but any Scottish club would have him")
			entry.cups = {"UCL": c.club}
			C26Jobs.season_end(c, entry)
			check(C26Jobs.reputation(c) == 83, "the European Champions lifts it higher (%d)" % C26Jobs.reputation(c))
			c.jobs.rep = 100
			entry.cups = {}
			C26Jobs.season_end(c, entry)
			check(C26Jobs.reputation(c) == 96, "one from before fades (%d)" % C26Jobs.reputation(c))
	check(got == {"Scotland 0": 75, "England 0": 100, "England 1": 75, "England 3": 50}, "what a league is worth: %s" % got)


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
	check(rep == roundi(C26Jobs.size_of(c, club) * C26Jobs.START) and rep > 0 and rep < 45, "it begins below the club's size (%d, %s)" % [rep, C26Jobs.word(rep)])
	var big := C26Career.start(pack, String(C26Jobs._clubs(c)[0]), 5, squads)
	check(C26Jobs.reputation(big) == 60, "60 at the strongest club, no more")
	var waits := []
	for r in [0, 40, 93]:
		big.jobs.rep = r
		waits.append(C26Jobs.grace(big))
	check(waits == [3, 5, 8], "the board wait longer for a manager of repute: %s matches" % [waits])
	var old := C26Career.from_dict(JSON.parse_string(JSON.stringify(big.to_dict())))
	check(C26Jobs.reputation(old) == 93, "a career already going keeps its reputation")
	# A good season.
	var entry := {"club": {"outcome": "promoted", "division": "Third Division"}, "divisions": [{"champions": club}], "cups": {"FA": club}}
	C26Board.expected(c)
	C26Jobs.season_end(c, entry)
	check(C26Jobs.reputation(c) > rep and String(c.jobs.sack) == "", "a title and a cup: %d to %d" % [rep, C26Jobs.reputation(c)])
	_leagues(pack, squads)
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
	check(C26Stadium.wait(c) == int(C26Stadium.pace(c)[1]) and C26Board.allowance(c) >= 0 and C26Market.squad(c, to).players.size() >= 16, "a new board, ground and squad")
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
	check(C26Jobs.rumours(c).is_empty(), "the board content: no talk of your job")
	c.board["last"] = "poor"
	var talk := C26Jobs.rumours(c)
	check(talk.size() == 1 and String(talk[0]).contains("LINKED WITH"), "a poor run: %s" % [talk])
	C26Jobs.result(c, {"kind": "league", "home": to, "away": "x"}, 0, 1)
	check(int(c.jobs.warned) == 0 and C26Jobs.news(c).contains("WARN") and String(c.jobs.sack) == "", "ten: the board warn you")
	talk = C26Jobs.rumours(c)
	var linked: Array = c.jobs.linked
	check(talk.size() == 2 and linked.size() == 3 and not to in linked and linked.all(func(id): return absi(C26Jobs.size_of(c, id) - C26Jobs.size_of(c, to)) <= C26Jobs.SMALLER), "%s" % [talk])
	check(C26Jobs.rumours(C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))) == talk and C26Jobs.rows(c).any(func(x): return x.text == talk[0]), "the same men after loading, and on the JOBS page")
	var kept: Array = c.jobs.recent.duplicate()
	c.jobs.recent = [3, 3, 3, 3, 3]
	c.jobs.warned = -1
	check(C26Jobs.rumours(c).is_empty() and not c.jobs.has("linked"), "a good run ends the talk")
	c.jobs.recent = kept
	c.jobs.warned = 0
	var more := 0
	var patience := C26Jobs.grace(c)
	while String(c.jobs.sack) == "" and more < 40:
		more += 1
		c.season.s.day = 5 + more % 15
		C26Jobs.result(c, {"kind": "league", "home": to, "away": "x"}, 0, 1)
	check(more >= patience and more < 40, "then the sack, %d matches later (%s)" % [more, c.jobs.sack])
	c.season.s.day = 0
	var before := C26Jobs.reputation(c)
	C26Jobs.sacked(c)
	check(C26Jobs.rumours(c).is_empty(), "and no more of it once you have gone")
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
