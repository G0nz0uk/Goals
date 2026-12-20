extends SceneTree
## The lower divisions abroad in a new career (C26Lower, 20 Dec) and the money in other countries (C26Money.place_prize):
## the divisions, the moves between them, the cup, grounds, saving, the option off, nobody ruined or made rich.
##   godot --headless --path game --script res://tests/lower_probe.gd -- [country ...]
const SIZES := {"France": [18, 18, 18, 16, 15, 15], "Spain": [20, 22, 18, 17, 14, 13, 13, 14, 14], "Germany": [18, 18, 20, 14, 16, 12, 14, 15],
	"Netherlands": [18, 20, 16, 18, 18], "Italy": [20, 20, 20, 20, 20, 17, 17, 17, 18, 17, 18, 17, 17, 18]}
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var tag := "lower_test_" + "_".join(args).to_lower()
	Settings.PATH = "user://%s.cfg" % tag   # never the player's own
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	C26Career.DIR = "user://" + tag
	if C26World.countries().is_empty():
		print("LOWER: skipped, no world file here")
		quit()
		return
	for country in (args if not args.is_empty() else PackedStringArray(SIZES.keys() + ["Scotland", "Wales"])):
		if SIZES.has(country):
			_divisions(country)
		else:
			_money(country)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s/p.json" % tag))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(C26Career.DIR))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	print("LOWER: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _level(c: C26Career, tier: int) -> float:
	var x := 0.0
	var n := 0
	for d in c.season.s.divisions:
		if int(d.tier) == tier:
			for id in d.teams:
				x += C26Moves.eleven_average(C26Market.squad(c, id))
				n += 1
	return x / maxi(n, 1)


func _divisions(country: String) -> void:
	var plain := C26World.pack_for(country)
	var pack := C26Pyramid.pack(plain)
	check(not plain.has("lower") and C26Pyramid.pack(pack) == pack, "%s: the pack itself isn't changed, and only once" % country)
	var ids := {}
	var names := {}
	for t in pack.teams:
		ids[t.id] = true
		names[String(t.name)] = int(names.get(String(t.name), 0)) + 1
	check(ids.size() == pack.teams.size(), "%s: an id each" % country)
	var same := names.keys().filter(func(n): return names[n] > 1)
	check(same.is_empty(), "%s: no club twice (%s)" % [country, same])
	var lowest: Array = pack.teams.filter(func(t): return int(t.tier) == 4)
	var club: String = lowest[3].id
	var c := C26Career.start(plain, club, 6)
	var sizes: Array = c.season.s.divisions.map(func(d): return d.teams.size())
	check(sizes == SIZES[country], "%s: the divisions %s" % [country, sizes])
	check(c.season.s.minnows.is_empty() and c.season.s.cups.CUP.rounds[0].entrants.size() + c.season.s.cups.CUP.rounds[0].byes.size() == ids.size(), "%s: everybody in the cup" % country)
	var first := range(1, 5).map(func(t): return _level(c, t))
	check(first[0] > first[1] and first[1] > first[2] and first[2] > first[3], "%s: each level weaker than the one above (%s)" % [country, first])
	C26Pyramid.grounds(c)
	for id in [club, pack.teams.filter(func(t): return int(t.tier) == 3)[0].id]:
		c.club = id
		c.stadium = {}
		var ground := Stadiums.seats_of(C26Squads.team_for(id, c.name_of(id), C26Market.all_squads(c)))
		check(C26Stadium.base(c) == ground and ground > 0, "%s: %s's ground the same on its page and in the match (%d, %d)" % [country, c.name_of(id), C26Stadium.base(c), ground])
	c.club = club
	c.stadium = {}
	for year in 2:
		c.simulate_season()
		var old := c.season
		check(C26Career._cup_winner(old.s.cups.CUP) != "", "%s: the cup won" % country)
		var tables: Array = range(sizes.size()).map(func(i): return old.table(i).map(func(r): return r.team))
		var e := c.next_season()
		check(e.errors.is_empty(), "%s: the moves add up: %s" % [country, e.errors])
		var now: Array = c.season.s.divisions
		check(now.map(func(d): return d.teams.size()) == sizes, "%s: as many clubs in each" % country)
		var tier := {}
		for d in now:
			for id in d.teams:
				check(not tier.has(id), "%s: %s twice" % [country, id])
				tier[id] = int(d.tier)
		check(tier.size() == ids.size(), "%s: nobody lost" % country)
		for di in sizes.size():
			var d: Dictionary = old.s.divisions[di]
			for k in tables[di].size():
				var want: int = int(d.tier) - int(k + 1 in d.up) + int(k + 1 in d.down)
				check(tier[tables[di][k]] == want, "%s: %s, place %d, to level %d" % [country, d.name, k + 1, want])
		c.save("p")
		var again := C26Career.load_slot("p")
		check(JSON.stringify(JSON.parse_string(JSON.stringify(again.to_dict()))) == JSON.stringify(JSON.parse_string(JSON.stringify(c.to_dict()))), "%s: the same after saving and loading" % country)
		c = again
	var last := range(1, 5).map(func(t): return _level(c, t))
	check(range(4).all(func(i): return absf(last[i] - first[i]) < 4.0), "%s: the levels hold (%s, %s)" % [country, first, last])
	print("  %s: levels %s, then %s; your money %d" % [country, first.map(func(x): return "%.1f" % x), last.map(func(x): return "%.1f" % x), c.budget])
	Settings.set_value("teams", "non_league", false)
	var o := C26Career.start(plain, plain.teams[0].id, 5)
	check(o.season.s.divisions.size() == plain.divisions.size() and not C26Lower.has(o) and not o.season.s.minnows.is_empty(), "%s: off, as before" % country)
	Settings.set_value("teams", "non_league", true)


## A season's money for every club in the country's divisions: what the places pay against the wages.
func _money(country: String) -> void:
	var c := C26Career.start(C26World.pack_for(country), "", 5)
	for d in c.season.s.divisions:
		var n: int = d.teams.size()
		var paid := C26Money.usual_of(c, d) * C26Money.WEEKS
		var middle := C26Money.place_prize(c, d, (n + 1) / 2)
		check(C26Money.place_prize(c, d, n) == 0 and middle > paid * 0.35 and middle < paid * 0.65, "%s: a middle place pays about half a year's wages (%d, %d)" % [d.name, middle, paid])
		for id in d.teams:
			var short := (C26Money.bill(c, id) - C26Money.sponsors(c, id)) * C26Money.WEEKS
			check(short < C26Money.place_prize(c, d, 1), "%s: the champions' prize covers %s's wages (short %d)" % [d.name, c.name_of(id), short])
	check(C26Money.cup_share(c) < 0.5 and C26Money.cup_share(c) > 0.0, "%s: smaller cup prizes (%.2f)" % [country, C26Money.cup_share(c)])
