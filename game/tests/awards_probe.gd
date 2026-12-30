extends SceneTree
## Ratings, awards, the Ballon d'Or, clubs' positions and players' seasons in the career (the owner, 21 Dec): plays seasons of
## quick results and checks what's kept. Prints "AWARDS: n checks, m failures".
##   godot --headless --path game --script res://tests/awards_probe.gd -- [seasons] [club id] [seed] [keep]
## keep: leaves the career in the player's folder as "awardsprobe", for screenshots (--c26-slot=awardsprobe).
## old=<file>: also carries on from a copy of this save (one made before 1.3.14 has none of the new figures).

const DIR := "user://awards_probe"

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var seasons := int(a[0]) if a.size() > 0 else 2
	var packs := C26Pack.installed()
	if packs.is_empty():
		print("AWARDS: no career pack installed, skipped")
		quit()
		return
	if not "keep" in a:
		C26Career.DIR = DIR + "_%d" % OS.get_process_id()
	for x in a:
		if x.begins_with("old="):
			_old(x.substr(4))
			_done()
			return
	_crowds(C26Pack.load_pack(packs.keys()[0]))
	var club := a[1] if a.size() > 1 else "tottenham_hotspur"
	var c := C26Career.start(C26Pack.load_pack(packs.keys()[0]), club, int(a[2]) if a.size() > 2 else 7)
	for n in seasons:
		_season(c)
		if c.history.size() == 1:
			_october(c)
			_played(c)
	c.simulate_season()
	c.save("awardsprobe")   # for screenshots (--c26-slot=awardsprobe)
	var back := C26Career.load_slot("awardsprobe")
	check(back.ballon.size() == c.ballon.size() and back.ballon[0].list.size() == C26Ballon.TOP and String(back.ballon[0].list[0].name) == String(c.ballon[0].list[0].name), "the Ballon d'Or is saved")
	check(C26Stats.month_rows(back, 0).size() == C26Stats.month_rows(c, 0).size() and C26Stats.season_award_rows(back).size() == C26Stats.season_award_rows(c).size(), "so are the awards")
	_done()


func _done() -> void:
	if C26Career.DIR.begins_with(DIR):
		for f in DirAccess.get_files_at(C26Career.DIR):
			DirAccess.remove_absolute(C26Career.DIR + "/" + f)
		DirAccess.remove_absolute(C26Career.DIR)
	print("AWARDS: %d checks, %d failures" % [checks, failures])
	quit()


## Crowds (the owner: West London Bees v North London White was about 70% full): the top division all but full, further down not.
func _crowds(pack) -> void:
	var c := C26Career.start(pack, "tottenham_hotspur", 1)
	var all := C26Market.all_squads(c)
	var share := func(h, a): return float(Stadiums.crowd(C26Squads.team_for(h, c.name_of(h), all), C26Squads.team_for(a, c.name_of(a), all)).share)
	var b: float = share.call("brentford", "tottenham_hotspur")
	check(b > 0.95 and b <= 1.0, "West London Bees v North London White is all but sold out (%d%%)" % roundi(b * 100.0))
	var means := []
	for d in c.season.s.divisions:
		var sum := 0.0
		for i in d.teams.size():
			sum += share.call(d.teams[i], d.teams[(i + 1) % d.teams.size()])
		means.append(sum / d.teams.size())
	print("how full, by division: ", means.map(func(x): return "%d%%" % roundi(x * 100.0)))
	check(means[0] > 0.94 and means[1] < means[0] and means[2] < means[1] and means[3] < means[2] + 0.03 and means[-1] < 0.65, "fuller the higher the division")


## A match played on the pitch: its ratings page's figures are those kept, whichever side the club was.
func _played(c: C26Career) -> void:
	for swapped in [false, true]:
		var guard := 0
		while guard < 60 and (c.pending().is_empty() or (c.pending().away == c.club) != swapped):
			guard += 1
			if c.pending().is_empty():
				c.advance()
			else:
				c.quick_player(c.pending())
		var m := c.pending()
		var opp: String = m.home if swapped else m.away
		var mine: Array = C26Market.squad(c, c.club).players.filter(func(p): return int(p.shirt) >= 1 and int(p.shirt) <= 12)   # with a substitute
		var them: Array = C26Market.squad(c, opp).players.filter(func(p): return int(p.shirt) >= 1 and int(p.shirt) <= 11)
		var who: Dictionary = mine[-1]
		var before := _of(c, c.club, String(who.name))
		c.save("played")
		C26Career.slot = "played"
		m = m.duplicate(true)
		# As the match has it: the club is side 0.
		m.ratings = mine.map(func(p): return [0, String(p.name).to_upper(), 71 if p != who else 93, 0 if p != who else 2, 0 if p != who else 1, 4, 3, int(p.position)]) + them.map(func(p): return [1, String(p.name).to_upper(), 55, 0, 0, 2, 1, int(p.position)])
		m.motm = [0, String(who.name).to_upper()]
		m.scorers = [[0, String(who.name).to_upper()], [0, String(who.name).to_upper()]]
		C26Career.record_played(m, swapped, [2, 0], false, [])
		var after := _of(C26Career.load_slot("played"), c.club, String(who.name))
		check(after[0] == before[0] + 1 and after[1] == before[1] + 2 and after[2] == before[2] + 1 and after[3] == before[3] + 3 and after[4] == before[4] + 1 and after[5] == before[5] + 1,
			"a played match %s: his goals, assist, tackles, clean sheet and man of the match are kept (%s -> %s)" % ["away" if swapped else "at home", before, after])
		c.quick_player(c.pending())


func _of(c: C26Career, club: String, name: String) -> Array:
	for x in C26Stats.club_players(c, club):
		if x.name == name:
			return [x.apps, x.goals, x.assists, x.won, x.clean, x.motm]
	return [0, 0, 0, 0, 0, 0]


## A career from before these figures: every page reads, it plays on, and its old seasons still show.
func _old(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(C26Career.DIR)
	DirAccess.copy_absolute(path, ProjectSettings.globalize_path(C26Career.DIR + "/old.json"))
	var c := C26Career.load_slot("old")
	check(c != null, "the old save loads")
	print("%s, %s, %d seasons before" % [c.name_of(c.club), c.season.s.label, c.history.size()])
	for turn in 2:
		var mine := C26Stats.club_players(c, c.club)
		for x in mine:
			C26Stats.seasons(c, c.club, String(x.name))
			C26Stats.player_rows(c, c.club, String(x.name))
		var n := C26Stats.season_award_rows(c).size() + C26Stats.month_rows(c, 0).size() + C26Stats.records_rows(c).size() + C26Stats.manager_rows(c).size() + C26ClubStats.rows(c, c.club).size()
		check(n > 8 and C26ClubStats.chart(C26ClubStats.league(c, c.club), C26ClubStats.positions(c, c.club), "").has("line"), "its pages read (%d rows, %d players)" % [n, mine.size()])
		c.simulate_season()
		c.next_season()
		c.save("old")
		c = C26Career.load_slot("old")
	check(c.ballon.size() == 2, "it has a Ballon d'Or for each season since")


func _season(c: C26Career) -> void:
	var t0 := Time.get_ticks_msec()
	c.simulate_season()
	var s: Dictionary = c.season.s
	var label := String(s.label)
	print("===== %s: %d ms" % [label, Time.get_ticks_msec() - t0])
	# Ratings by position, and who comes out best.
	var sum := [0.0, 0.0, 0.0, 0.0]
	var num := [0, 0, 0, 0]
	var goals := 0
	var assists := 0
	var figs := [[0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]]
	for key in s.pstats:
		var e: Dictionary = s.pstats[key]
		sum[int(e.q)] += float(e.r) / 10.0
		num[int(e.q)] += int(e.a)
		goals += int(e.g)
		assists += int(e.s)
		for k in 3:
			figs[int(e.q)][k] += int(e[["t", "k", "mo"][k]])
	var avg := range(4).map(func(i): return sum[i] / num[i])
	print("average by position G D M F: ", avg.map(func(x): return "%.2f" % x), "  goals %d assists %d" % [goals, assists])
	print("tackles, passes, men of the match a match: ", range(4).map(func(i): return figs[i].map(func(x): return snappedf(float(x) / num[i], 0.01))))
	check(avg.max() - avg.min() < 0.45 and avg.min() > 6.3 and avg.max() < 7.4, "each position averages about the same")
	check(assists > goals * 0.55 and assists < goals * 0.8, "about seven goals in ten have an assist")
	var top := C26Stats.form(c, String(s.divisions[0].name), 40, 15)
	var by := [0, 0, 0, 0]
	for x in top.slice(0, 30):
		by[int(x.pos)] += 1
	print("the top 30 by position: ", by)
	for x in top.slice(0, 10):
		print("  %s %s %s  %s  %d matches %d goals %d assists %d tackles motm %d" % [["G", "D", "M", "F"][x.pos], x.name, c.name_of(x.club), C26Stats.avg_text(x.avg), x.apps, x.goals, x.assists, x.won, x.motm])
	check(by[3] <= 20 and by[1] >= 2 and by[2] >= 4, "the best thirty aren't all forwards (%s)" % [by])
	var bottom: Array = C26Stats.form(c, String(s.divisions[0].name), 1000, 15).slice(-3)
	print("the worst: ", bottom.map(func(x): return "%s %s" % [x.name, C26Stats.avg_text(x.avg)]))
	var hist := {}
	for x in C26Stats.form(c, String(s.divisions[0].name), 1000, 15):
		hist[int(x.avg / 2) * 2] = int(hist.get(int(x.avg / 2) * 2, 0)) + 1
	print("spread: ", hist)
	# Every goal is somebody's; the club's page.
	t0 = Time.get_ticks_msec()
	for id in s.divisions[0].teams.slice(0, 6) + [c.club] + s.abroad[0].teams.slice(0, 3):
		var line := C26ClubStats.positions(c, id)
		var d := C26ClubStats.league(c, id)
		var tb: Array = C26Table.rows(d.teams, _results(d), d.points, d.order).map(func(x): return x.team)
		var f := C26ClubStats.figures(c, id)
		if line.is_empty() or int(line[-1]) != tb.find(id) + 1 or int(f.played) != line.size() or line.any(func(x): return x < 1 or x > tb.size()):
			check(false, "%s's places after each match end at the table's (%s)" % [id, line])
	print("eleven clubs' lines: %d ms" % (Time.get_ticks_msec() - t0))
	check(true, "clubs' places after each match end where the table does")
	print(C26ClubStats.positions(c, c.club))
	for x in C26ClubStats.rows(c, c.club):
		print("  | " + String(x.text))
	check(C26Stats.months_awarded(c).size() == C26Stats.months_played(c).size(), "every month's awards are out at the season's end")
	var mine := C26Stats.club_players(c, c.club)
	check(mine.size() >= 11 and mine[0].avg >= mine[-1].avg, "your players, the best first (%d)" % mine.size())
	var who: String = mine[0].name
	var had: Array = [mine[0].apps, mine[0].goals, mine[0].assists, mine[0].avg]
	t0 = Time.get_ticks_msec()
	c.next_season()
	print("next season: %d ms" % (Time.get_ticks_msec() - t0))
	var h: Dictionary = c.history[-1]
	var past := C26Stats.seasons(c, c.club, who).filter(func(x): return x.season == label)
	check(past.size() >= 1 and past.any(func(x): return [x.apps, x.goals, x.assists, x.avg] == had), "%s's season is kept: %s" % [who, C26Stats.season_text(c, past[0]) if not past.is_empty() else "-"])
	check(h.awards.size() == s.divisions.size() and h.awards.values().all(func(x): return x.has("player") and x.has("manager") and x.months.size() == 10 and x.months.all(func(mo): return not mo.player.is_empty() and not mo.manager.is_empty())), "each division has its player and manager of the season, and of each month")
	check(h.has("club_line") and h.club_line.line.size() >= 30, "your club's line is kept")
	for x in C26Stats.season_award_rows(c).slice(0, 4):
		print("  " + String(x.text))
	check(c.ballon.size() == c.history.size() and c.ballon[-1].list.size() == C26Ballon.TOP, "a Ballon d'Or each year")
	print("BALLON %d" % int(c.ballon[-1].year))
	for x in c.ballon[-1].list:
		print("  %.1f %s (%s) %s  %d matches %d goals %d assists  %s" % [x.points, x.name, c.name_of(String(x.club)), C26Stats.avg_text(x.avg), x.apps, x.goals, x.assists, ", ".join(x.why)])


func _results(d: Dictionary) -> Array:
	var out := []
	for rd in d.rounds:
		for m in rd.matches:
			if m.played:
				out.append({"home": m.home, "away": m.away, "hg": m.hg, "ag": m.ag})
	return out


## The award waits for October, then shows.
func _october(c: C26Career) -> void:
	check(C26Ballon.shown(c).is_empty() and C26Ballon.news(c) == "", "it isn't out in August")
	var guard := 0
	while int(C26Calendar.of(c.season.s, int(c.season.s.day)).month) != 10 and guard < 40:
		guard += 1
		var m := c.pending()
		if m.is_empty():
			c.advance()
		else:
			if guard == 1:
				check(C26Stats.months_awarded(c).is_empty(), "no month's award before the month is over")
			c.quick_player(m)
	check(C26Ballon.shown(c).size() == 1 and C26Ballon.news(c).begins_with("BALLON D'OR"), "it is in October: %s" % C26Ballon.news(c))
	check(C26Stats.months_awarded(c) == [0, 1], "August's and September's awards are out by October (%s)" % [C26Stats.months_awarded(c)])
	var w: Dictionary = c.ballon[-1].list[0]
	check(C26Stats.honours(c, String(w.name)).has("%d BALLON D'OR" % c.year), "it's on the winner's page")
