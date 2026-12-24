extends SceneTree
## A career's years as a diary (the owner, 23 Dec: "see how the career plays for years with the nations league, world cup, euros and
## see how the jobs and career go"): every match a quick result; he takes the jobs that come, renews contracts and signs
## players who make his eleven better (with "idle" he does neither). Checks the tournaments fall in the
## right years, the Nations League's leagues move, and nobody called up misses a match.
##   godot --headless --path game --script res://tests/career_years.gd -- <seed> <years> [country] [strongest|weakest|middle] [idle]
## Prints "YEARS: n checks, m failures". tests/run_tests.ps1 runs a short one.

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)


## A sensible manager's day: contracts, his best eleven, and on a window's first two days up to three men better than his worst.
var _bought := {}


func _look_after(c: C26Career) -> int:
	var d := int(c.season.s.day)
	var w := C26Market.window_of(d)
	var key := "%s:%d:%d" % [c.season.s.label, w, d]
	if _bought.has(key):
		return 0
	_bought[key] = true
	if d % 6 == 0:
		C26Contracts.offer_all(c)
	var n := 0
	if C26Market.window_open(d) and d - int(C26Market.WINDOWS[w][0]) < 2:
		for k in 3:
			var xi: Array = C26Market.squad(c, c.club).players.filter(func(p): return int(p.shirt) >= 1 and int(p.shirt) <= 11)
			xi.sort_custom(func(x, y): return PlayerRating.of_dict(x) < PlayerRating.of_dict(y))
			var worst: Dictionary = xi[mini(k, xi.size() - 1)]
			var list := C26Market.for_sale(c, int(worst.position), -1, "", {"max_price": "budget", "joins": true, "sort": "rating"})
			if list.is_empty():
				continue
			var e: Dictionary = list[0]
			var p: Dictionary = C26Market.squad(c, e.club).players[e.index]
			if PlayerRating.of_dict(p) > PlayerRating.of_dict(worst) and bool(C26Market.bid(c, e.club, e.index, int(e.asking)).ok):
				n += 1
	c.squads[c.club] = C26Market.best_eleven(C26Market._own(c, c.club), {})
	return n


## The draw's rules: everyone once, the quarter-final winners in fours, at most one team with a March tie in a five, and it rested.
func _draw(q: Tournament, t: Tournament, label: String) -> void:
	var seen := {}
	for g in q.groups:
		for x in g:
			seen[x] = true
	check(seen.size() == 54 and q.groups.map(func(g): return g.size()) == [5, 5, 5, 5, 5, 5, 4, 4, 4, 4, 4, 4], "%s: 12 groups of 54" % label)
	var busy := {}
	for f in t.fixtures:
		if String(f.stage) in ["qf", "po"]:
			busy[int(f.home)] = true
			busy[int(f.away)] = true
			if String(f.stage) == "qf" and int(f.leg) == 2:
				check(q._group_of(Tournament.winner_of(f)) >= 6 and q._group_of(Tournament.loser_of(f)) < 6, "%s: a quarter-final winner in a group of four, the loser in a five" % label)
	for g in 6:
		check(q.groups[g].filter(func(x): return busy.has(x)).size() <= 1, "%s: one busy team at most in a five" % label)
	for md in range(1, 11):
		var day := {}
		for f in q.fixtures.filter(func(f): return String(f.stage) == "group" and int(f.md) == md):
			check(not day.has(f.home) and not day.has(f.away) and (md > 2 or not busy.has(f.home) and not busy.has(f.away)), "%s: nobody twice on matchday %d, nor with a tie to play" % [label, md])
			day[f.home] = true
			day[f.away] = true
	check(q.fixtures.filter(func(f): return bool(f.played)).size() == 24, "%s: March's qualifiers were played" % label)


func _qualified(q: Tournament, names: Array, label: String) -> void:
	var euro := String(q.extra.target) == "euro"
	var once := {}
	for n in names:
		once[n] = true
	check(once.size() == names.size() and names.size() == (24 if euro else 48), "%s: %d go to the %s" % [label, names.size(), q.extra.target])
	for g in 12:
		var tb := q.group_table(g)
		check(tb.all(func(x): return int(x.p) == (tb.size() - 1) * 2) and String(tb[0].name) in names, "%s: a group played out, its winner through" % label)
	for h in C26Qualifying.HOSTS.get(int(q.extra.year), []) if not euro else []:
		check(h in names, "%s: %s are hosts" % [label, h])
	var out: Array = q.extra.rank.slice(0, 12).map(func(x): return q.team_name(int(x))).filter(func(n): return not n in names)
	print("   QUALIFYING for the %s %d: missing from the best twelve %s; play-offs %s" % [q.extra.target, q.extra.year, out,
		"  ".join(q.fixtures.filter(func(f): return String(f.stage) == "pofi" or (String(f.stage) == "po" and int(f.leg) == 2)).map(func(f): return C26Summers._line(q, f)))])


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var seed := int(a[0]) if a.size() > 0 else 1
	var years := int(a[1]) if a.size() > 1 else 3
	var country: String = a[2] if a.size() > 2 else "England"
	var from: String = a[3] if a.size() > 3 else "middle"
	Settings.PATH = "user://years_%d.cfg" % seed
	DirAccess.remove_absolute(Settings.PATH)
	Settings.reread()
	C26Career.DIR = "user://years_%d" % seed
	C26Bundled.import_if_needed()
	if C26Pack.installed().is_empty() or Tournament.nations().size() < 54:
		print("YEARS: no 2026/27 pack imported, skipped")
		quit()
		return
	var pack := C26Pack.load_pack(C26Pack.installed().keys()[0]) if country == "England" else C26World.pack_for(country)
	var c := C26Career.start(pack, String(pack.teams[0].id), seed)
	var all := C26Jobs._clubs(c)
	var club: String = all[{"strongest": 0, "weakest": all.size() - 1, "middle": all.size() / 2}[from]]
	c = C26Career.start(pack, club, seed)
	print("CAREER %d: %s, %s" % [seed, country, c.name_of(club)])
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var idle := "idle" in a
	var signed := 0
	var was := {}   # nation -> its league the last time
	var calls := 0
	var field := []
	var hurt := 0
	var tally := {"sacked": 0, "jobs": 0, "idle": 0}
	for y in years:
		var label := String(c.season.s.label)
		var year := int(c.season.s.year)
		var guard := 0
		var called_now := 0
		var said := []
		var clubs := [c.name_of(c.club)]
		while not c.season.finished() and guard < 1500:
			guard += 1
			if c.club == "":
				C26Jobs.wait(c)
				tally.idle += 1
				if not c.jobs.offers.is_empty():
					clubs.append("OUT OF WORK, THEN " + c.name_of(String(c.jobs.offers[0].club)))
					C26Jobs.take(c, String(c.jobs.offers[0].club))
				continue
			if String(c.jobs.get("sack", "")) != "":
				print("   SACKED by %s: %s (%s)" % [c.name_of(c.club), c.jobs.sack, C26Calendar.today(c)])
				tally.sacked += 1
				C26Jobs.sacked(c)
				continue
			if not c.jobs.get("offers", []).is_empty():
				var to := String(c.jobs.offers[0].club)
				print("   OFFER from %s, taken (reputation %d, %s)" % [c.name_of(to), C26Jobs.reputation(c), C26Calendar.today(c)])
				tally.jobs += 1
				C26Jobs.take(c, to)
				clubs.append(c.name_of(to))
			var m := c.pending()   # the day begins with it, as on the career page
			if not idle:
				signed += _look_after(c)
			var lines := C26Nations.news(c)
			if not lines.is_empty() and lines != said:
				said = lines
				for l in lines:
					called_now += int(String(l).contains("CALLED UP"))
					hurt += int(String(l).begins_with("HURT"))
					if y < 1 or String(l).begins_with("HURT"):
						print("      %s: %s" % [C26Calendar.today(c), l])
				for name in C26Nations.of(c, c.club):
					check(c.unavailable(c.club).has(name) == (c.injured_for(c.club, name) > 0 or c.suspended_for(c.club, name) > 0 or C26Winter.away(c, c.club).has(name)), "called up but kept from a club match: %s" % name)
			if m.is_empty():
				c.advance()
			else:
				c.quick_player(m)
		check(c.season.finished(), "a season that never ends: %s" % label)
		var n: Dictionary = c.nations
		if year % 2 == 0:
			check(int(n.get("year", 0)) == year and int(n.done) == 4, "%s: the four breaks were played (%s)" % [label, n.get("done", "none")])
			var t := Tournament.from_dict(n.t)
			check(t.edition == int(year >= 2028), "its rules")
			for g in t.groups.size():
				for ti in t.groups[g]:
					if not was.is_empty():
						check(int(was[t.team_name(ti)]) == t.league(g), "%s: %s are in the league they went to" % [label, t.team_name(ti)])
			_draw(Tournament.from_dict(n.q), t, label)
			check(t.fixtures.filter(func(f): return not f.played).size() == 2, "only the finals are left (%d)" % t.fixtures.filter(func(f): return not f.played).size())
			calls += called_now
		else:
			var q := Tournament.from_dict(n.q)
			check(int(n.done) == 4 and C26Qualifying.over(q) and q.next_index() < 0, "%s: qualifying is over (%d through)" % [label, q.extra.through.size()])
			_qualified(q, n.field, label)
			field = n.field
			calls += called_now
		var place := ""
		var di := c.division_index()
		if di >= 0:
			var tb: Array = c.season.table(di)
			place = "%s in %s" % [C26View.ordinal(tb.map(func(x): return x.team).find(c.club) + 1), c.season.s.divisions[di].name]
		var wanted := str(c.board.get("expected", "-"))
		var t0 := Time.get_ticks_msec()
		# The ground: what the board let the club afford, and what it all earned (24 Dec).
		var built := []
		for p in C26Stadium.extras(c) + C26Stadium.plans(c):
			if c.budget > int(p.cost) * 2 and (C26Stadium.fit(c, p.id) or C26Stadium.build(c, p.id)):
				built.append("%s %s" % [p.id, C26Market.money(int(p.cost))])
		if not built.is_empty() or int(c.stadium.get("earned", 0)) > 0:
			print("      the ground: %d seats, earned %s this season; ordered %s" % [C26Stadium.capacity(c), C26Market.money(int(c.stadium.get("earned", 0))), built])
		check(C26Stadium.capacity(c) <= C26Stadium.MOST, "%d seats" % C26Stadium.capacity(c))
		print("      budget %s, a job from %s" % [C26Market.money(c.budget), C26Stadium.plans(c).map(func(p): return C26Market.money(int(p.cost)))])
		c.next_season()
		var got := c.tournaments.filter(func(x): return int(x.year) == year + 1)
		var kinds := got.map(func(x): return String(x.kind))
		kinds.sort()
		var want: Array = C26Summers.kinds(year + 1) + (["nations"] if year % 2 == 0 else ["qual"])
		want.sort()
		if year % 2 == 1 and not field.is_empty():
			var main: Array = got.filter(func(x): return x.kind in ["euro", "world"])
			check(main.size() == 1 and String(main[0].winner) in field, "%s: the champions had qualified" % label)
		check(kinds == want, "%s: the tournaments %s, not %s" % [label, kinds, want])
		check(got.all(func(x): return (String(x.winner) != "" or x.kind == "qual") and x.rows.size() > 60), "each has its winner and results")
		if year % 2 == 0:
			var next: Array = c.nations.next
			check(next.size() == 54 and not c.nations.has("t") and c.nations.has("q"), "the next one's order is kept, the matches aren't; qualifying goes on")
			was = {}
			for i in 54:
				was[next[i]] = i / 18
		c.save("years")
		var back := C26Career.load_slot("years")
		check(JSON.stringify(back.nations) == JSON.stringify(JSON.parse_string(JSON.stringify(c.nations))), "saved and loaded")
		c = back
		print("%s: %s, %s (board wanted %s)  ·  reputation %d %s  ·  %s" % [label, " > ".join(clubs), place, wanted, C26Jobs.reputation(c), C26Jobs.word(C26Jobs.reputation(c)),
			"  ·  ".join(got.map(func(x): return "%s: %s" % [String(x.name), x.winner]))])
	check(calls > 0 or years < 2 or from != "strongest", "your players were called up")
	print("TALLY %s, hurt on duty %d, signed %d" % [tally, hurt, signed])
	print("SAVE %d KB" % (FileAccess.get_file_as_string(C26Career.DIR + "/years.json").length() / 1024))
	for f in DirAccess.get_files_at(C26Career.DIR):
		DirAccess.remove_absolute(C26Career.DIR + "/" + f)
	DirAccess.remove_absolute(C26Career.DIR)
	DirAccess.remove_absolute(Settings.PATH)
	print("YEARS: %d checks, %d failures" % [checks, failures])
	quit()
