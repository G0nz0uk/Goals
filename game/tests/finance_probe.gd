extends SceneTree
## The clubs' accounts (C26Books, the owner, 24 Dec: "huge career testing is required too"): careers of several seasons with a manager who
## buys, sells, lends, borrows, builds and changes jobs. For every club, all through: the money it began with and everything written down
## add up to the money it has; the seasons follow on from each other; what one club pays another gets; and every page and graph can be made.
##   godot --headless --path game --script res://tests/finance_probe.gd -- <seed> <seasons> [country] [strongest|weakest|middle] [plain] [nowages]
## "plain" does nothing but play, for comparing with older code. Prints "FINANCES: n checks, m failures".

var checks := 0
var failures := 0
var tally := {}


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 25:
			print("FAIL ", what)


func _count(what: String, ok := true) -> void:
	tally[what] = int(tally.get(what, 0)) + int(ok)


func _manage(c: C26Career, r: RandomNumberGenerator) -> void:
	var day := int(c.season.s.day)
	if day % 6 == 0:
		C26Contracts.offer_all(c)
	if not c.offers.is_empty():
		_count("offers accepted", not C26Market.answer_offer(c, r.randf() < 0.5).is_empty())
	if r.randf() < 0.1:
		for p in C26Stadium.extras(c) + C26Stadium.plans(c):
			if r.randf() < 0.5:
				_count("ground jobs", C26Stadium.fit(c, p.id) or C26Stadium.build(c, p.id))
	var mine: Array = C26Market.squad(c, c.club).players
	if r.randf() < 0.02 and mine.size() > 18:
		_count("paid off", bool(C26Contracts.release(c, r.randi() % mine.size()).ok))
	if C26Market.window_open(day):
		for k in 3:
			mine = C26Market.squad(c, c.club).players
			match r.randi() % 5:
				0, 1:
					var list := C26Market.for_sale(c, r.randi() % 4, -1, "", {"max_price": "budget", "joins": true, "sort": "rating"})
					if not list.is_empty():
						var e: Dictionary = list[r.randi() % mini(list.size(), 10)]
						_count("bought", bool(C26Market.bid(c, e.club, e.index, int(e.asking)).ok))
				2:
					if mine.size() > 17:
						_count("sold", bool(C26Market.sell(c, r.randi() % mine.size()).ok))
				3:
					if mine.size() > 17:
						_count("lent", bool(C26Moves.loan_out(c, r.randi() % mine.size(), "end").ok))
				4:
					if not c.free.is_empty():
						_count("signed free", bool(C26Contracts.sign_free(c, r.randi() % c.free.size()).get("ok", false)))


func _books(c: C26Career, when: String) -> void:
	var fees := 0
	var all: Dictionary = c.books.get("now", {})
	for id in all:
		var s := C26Books.sums(c, id)
		check(int(s.left) == 0, "%s: %s is out by %d (%s)" % [when, c.name_of(id), s.left, s.k])
		check(not s.k.has("other"), "%s: %s has money nobody explained: %s" % [when, c.name_of(id), s.k])
		for k in ["sales", "buys", "loans_in", "loans_out"]:
			fees += int(s.k.get(k, 0))
	check(fees == 0 or c.club == "", "%s: fees paid and received differ by %d" % [when, fees])


func _pages(c: C26Career) -> void:
	var ids: Array = c.season.s.divisions[-1].teams.slice(0, 2) + c.season.s.divisions[0].teams.slice(0, 2) + ([c.club] if c.club != "" else [])
	for id in ids + C26Abroad.clubs(c).slice(0, 1):
		var rows := C26Books.rows(c, id)
		check(rows.size() > 2 and rows.all(func(x): return String(x.text) != "" and not String(x.text).contains("%")or String(x.text).contains("% OF")), "a page with every line filled in: %s" % c.name_of(id))
		for g in C26Books.GRAPHS.size():
			var d := C26Books.chart(c, id, g)
			check(d.has("title") and (d.get("line", []).size() >= 2 or d.has("bars") or d.get("years", []).size() > 0), "graph %d" % g)
	for di in c.season.s.divisions.size():
		check(C26Books.league(c, di, 4).size() == c.season.s.divisions[di].teams.size(), "every club in the division's list")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var seed := int(a[0]) if a.size() > 0 else 1
	var seasons := int(a[1]) if a.size() > 1 else 2
	var country: String = a[2] if a.size() > 2 else "England"
	var from: String = a[3] if a.size() > 3 else "middle"
	var plain := "plain" in a
	Settings.PATH = "user://finance_%s_%d.cfg" % [country, seed]
	DirAccess.remove_absolute(Settings.PATH)
	Settings.reread()
	Settings.set_value("teams", "wages", not "nowages" in a)
	Settings.set_value("teams", "owners", not "noowners" in a)
	C26Career.DIR = "user://finance_%s_%d" % [country, seed]
	C26Bundled.import_if_needed()
	if C26Pack.installed().is_empty():
		print("FINANCES: no 2026/27 pack imported, skipped")
		quit()
		return
	_axis()
	var pack := C26Pack.load_pack(C26Pack.installed().keys()[0]) if country == "England" else C26World.pack_for(country)
	var c := C26Career.start(pack, String(pack.teams[0].id), seed)
	var clubs := C26Jobs._clubs(c)
	c = C26Career.start(pack, clubs[{"strongest": 0, "weakest": clubs.size() - 1, "middle": clubs.size() / 2}[from]], seed)
	_owners(c)
	print("CAREER %d: %s, %s" % [seed, country, c.name_of(c.club)])
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var ended := {}
	for y in seasons:
		var guard := 0
		while not c.season.finished() and guard < 1500:
			guard += 1
			if c.club == "":
				C26Jobs.wait(c)
				if not c.jobs.offers.is_empty():
					C26Jobs.take(c, String(c.jobs.offers[0].club))
				continue
			if String(c.jobs.get("sack", "")) != "":
				_count("sacked")
				C26Jobs.sacked(c)
				_books(c, "sacked")
				continue
			if not plain and not c.jobs.get("offers", []).is_empty():
				_count("changed club")
				C26Jobs.take(c, String(c.jobs.offers[0].club))
				_books(c, "a new club")
			var m := c.pending()
			if not plain:
				_manage(c, r)
			if m.is_empty():
				c.advance()
			else:
				c.quick_player(m)
			if guard % 12 == 0:
				_books(c, "%s day %d" % [c.season.s.label, c.season.s.day])
			if guard == 30:
				_pages(c)
		_books(c, "%s, its last day" % c.season.s.label)
		if y == 0:   # saved and read again, the accounts are the same
			c.save("money")
			var back := C26Career.load_slot("money")
			for id in c.books.now:
				check(C26Books.sums(back, id).left == 0, "saved and loaded: %s" % c.name_of(id))
			c = back
		var label := String(c.season.s.label)
		var mine := c.club
		c.next_season()
		if mine != "":
			var e: Dictionary = c.books.past[mine][-1]
			var took := -int(e.k.get("owner_out", 0))
			var made := int(C26Books._sums(e, int(e.c)).made)
			_count("owners took out", took > 0)
			check(took == 0 or int(e.c) >= 0 and bool(Settings.get_value("teams", "owners")) and not "nowages" in a, "%s: the owners took %d and left %d" % [label, took, e.c])
			check(took >= 0 and took <= maxi(made, 0) * C26Money.PROFIT + maxi(int(e.c) + took, 0) * C26Money.SPARE + 1000, "%s: more than their share (%d of %d made)" % [label, took, made])
			print("  OWNERS %s | %s | made %s (players %s) | took %s | left %s | squad %s" % [label, c.name_of(mine), C26Books.signed(made), C26Books.signed(C26Books.players_net(e.k)), C26Market.money(took), C26Books.signed(int(e.c)), C26Market.money(C26Market.squad_value(C26Market.squad(c, mine)))])
		_books(c, "the summer after %s" % label)
		var by := {}
		for id in c.books.get("past", {}):
			var e: Dictionary = c.books.past[id][-1]
			if String(e.s) != label:
				continue
			var s := C26Books._sums(e, int(e.c))
			check(int(s.left) == 0, "%s: %s closed out by %d" % [label, c.name_of(id), s.left])
			check(not ended.has(id) or int(ended[id][0]) == int(e.o), "%s: %s began with what it ended the last with (%s, %s)" % [label, c.name_of(id), ended.get(id), e.o])
			check(C26Market.budget_of(c, id) == int(e.c) or c.books.now.has(id), "%s: %s goes into the summer with it" % [label, c.name_of(id)])
			var b: Array = by.get_or_add(String(e.d), [0, 0, 0, 0, 0, 0])
			b[0] += 1
			b[1] += int(int(s.made) < 0)
			b[2] += int(s.made)
			b[3] += int(e.k.get("owner_in", 0))
			b[4] -= int(e.k.get("owner_out", 0))
			b[5] += int(e.k.get("wages", 0))
		var was := ended
		ended = {}
		for id in c.books.get("past", {}):
			var e: Dictionary = c.books.past[id][-1]
			if String(e.s) == label:
				ended[id] = [int(e.c)]
			elif was.has(id):
				check(not c.season.s.divisions.any(func(d): return d.teams.has(id)) or label != String(c.books.past[id][-1].s), "%s has no accounts for %s" % [c.name_of(id), label])
		for d in by:
			var b: Array = by[d]
			print("  MONEY %s | %s | %d clubs | lost money %d | average made %s | wages %s | owners put in %s, took out %s" % [label, d, b[0], b[1],
				C26Market.money(b[2] / b[0]), C26Market.money(-b[5] / b[0]), C26Market.money(b[3] / b[0]), C26Market.money(b[4] / b[0])])
		_pages(c)
		c.save("money")
		print("  %s over: %s, money %s, save %d KB (accounts %d KB)" % [label, c.name_of(c.club) if c.club != "" else "OUT OF WORK", C26Market.money(c.budget), FileAccess.get_file_as_string(C26Career.DIR + "/money.json").length() / 1024, JSON.stringify(c.books).length() / 1024])
	print("DID %s" % tally)
	for f in DirAccess.get_files_at(C26Career.DIR):
		DirAccess.remove_absolute(C26Career.DIR + "/" + f)
	DirAccess.remove_absolute(C26Career.DIR)
	DirAccess.remove_absolute(Settings.PATH)
	print("FINANCES: %d checks, %d failures" % [checks, failures])
	quit()


## Your owners' rule by itself: nothing from a poor club or with the option off, a fifth of a profit, three quarters of the rest, wages left.
func _take(c: C26Career, made: int, sold := 0) -> int:
	return C26Money.owners_take(c, {"made": made, "k": {"sales": sold} if sold > 0 else {}})


func _owners(c: C26Career) -> void:
	var had := c.budget
	if C26Money.on() and bool(Settings.get_value("teams", "owners")):
		var least := maxi(C26Board.low_line(c), maxi((C26Money.bill(c, c.club) - C26Money.sponsors(c, c.club)) * C26Money.WEEKS, 0))
		if C26Pyramid.amateur(c, c.club):
			least = maxi(least, C26Money.PART_CASH)
		var most := maxi(int(C26Market.squad_value(C26Market.squad(c, c.club)) * C26Money.MOST_CASH), least)
		for money in [-5000000, 0, least]:
			c.budget = money
			check(_take(c, 10000000) == 0, "nothing from a club with %d" % money)
		c.budget = most
		check(_take(c, -500000) == 0 and absi(_take(c, 100000) - mini(20000, most - least)) <= 1000, "after a loss nothing, else a fifth of the profit (%d)" % _take(c, 100000))
		c.budget = most + 100000000
		check(_take(c, 100000000, 100000000) == 0 and absi(_take(c, 60000000, 100000000)) == 0 and absi(_take(c, 100000000, 60000000) - 32000000) <= 1000, "a sale's money is left for the summer (%d)" % _take(c, 100000000, 60000000))
		check(absi(_take(c, 0) - 75000000) <= 1000 and absi(_take(c, 40000000) - 77000000) <= 1000, "three quarters of what is spare (%d)" % _take(c, 0))
		Settings.set_value("teams", "owners", false)
		check(_take(c, 40000000) == 0, "the option off: nothing")
		Settings.set_value("teams", "owners", true)
	else:
		c.budget = 1000000000
		check(_take(c, 1000000000) == 0, "nothing with the option or wages off")
	c.budget = had


## A graph's scale: round steps, nothing on it, everything inside, never too many lines.
func _axis() -> void:
	for pair in [[0, 0], [0, 900], [-5, 5], [-3200000, 410000], [0, 129999999], [12000000, 13000000], [-80000, -20000], [0, 1000000000]]:
		var x := ModernMoneyChart.axis(pair[0], pair[1])
		var n := roundi((x[1] - x[0]) / x[2])
		check(x[0] <= minf(pair[0], 0) and x[1] >= maxf(pair[1], 0) and n >= 1 and n <= 7, "the scale for %s: %s" % [pair, x])
