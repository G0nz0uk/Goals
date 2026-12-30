extends SceneTree
## The clubs, leagues and cups have the game's own names (the owner, 30 Dec: AlteredClubs, tools/alter_clubs.py): no real one in the lists or
## the tables, and every table still finds its clubs. tools/export.ps1 runs it too. Prints "CLUBS: n checks, m failures".

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL " + what)


func real(names: Array) -> Array:
	return names.filter(func(n): return AlteredClubs.of(String(n)) != String(n))


func json(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))


func _init() -> void:
	await process_frame
	C26Bundled.import_if_needed()
	C26Teams.reread()
	var clubs := []
	for f in C26Teams.files():
		check(AlteredClubs.comp(String(f[1]).get_slice(" 2026", 0)) == String(f[1]).get_slice(" 2026", 0), "%s is the game's own" % f[1])
		if not String(f[0]).contains("nations"):
			clubs.append_array(Teams.original(f[0]).map(func(t): return t.name))
	check(clubs.size() == 1375, "%d clubs" % clubs.size())
	check(real(clubs).is_empty(), "the lists: %s" % [real(clubs).slice(0, 8)])
	var seats := clubs.filter(func(n): return Stadiums.capacity(n) > 0 or Stadiums.guess(n) > 0)
	check(seats.size() >= 1244, "%d of them have a ground's size (%s)" % [seats.size(), clubs.filter(func(n): return not n in seats).slice(0, 9)])
	var grounds := clubs.filter(func(n): return StadiumNames.of(n) != "")
	check(grounds.size() > 600, "%d have a ground's name" % grounds.size())
	var based := 0
	for k in TeamBase._load():
		if Teams.find(k) != null:
			based += 1
	check(based == TeamBase._load().size() and based > 1500, "every team in the base is in the lists: %d of %d" % [based, TeamBase._load().size()])
	var captains: Dictionary = json("captains.json").captains
	var nations: Array = []
	for f in C26Teams.files():
		if String(f[0]).contains("nations"):
			nations.append_array(Teams.original(f[0]).map(func(t): return t.name))
	check(captains.keys().filter(func(n): return not n in clubs and not n in nations).size() < 8, "captains of no club: %s" % [captains.keys().filter(func(n): return not n in clubs and not n in nations).slice(0, 9)])
	var ref: Dictionary = ClubStrength.refs()
	for l in ref.leagues:
		if ref.leagues[l] is Dictionary:
			var lost: Array = (ref.leagues[l].get("points", {}) as Dictionary).keys().filter(func(n): return ClubStrength._target({n: 1.0}, n) < 0 or not clubs.any(func(c): return c.to_lower() == String(n).to_lower()))
			check(lost.is_empty(), "%s's predictions: %s" % [l, lost])
	var played := {}
	for list in Derbies.CLUBS + [Derbies.OTHERS]:
		for g in String(list).split("|"):
			for c in g.split(" v "):
				played[c] = true
	check(real(played.keys()).is_empty(), "the derbies: %s" % [real(played.keys()).slice(0, 8)])
	check(Derbies.heat("Merseyside Red", "Merseyside Blue") > 0.6, "a derby is one")
	for x in C26Seconds.SIDES.keys().filter(func(k): return k != "Atletico Allanese"):   # not in the lists
		check(x in clubs and String(C26Seconds.SIDES[x][0]) in clubs, "%s and its first team" % x)
	# A real name (here its fingerprint only) becomes the game's; the game's own is left alone.
	var table: Dictionary = json("altered_clubs.json")
	check(table.clubs.size() > 2000 and table.comps.size() > 25 and table.files.size() > 25, "the table is there")
	check(AlteredClubs.of("Merseyside Red") == "Merseyside Red" and AlteredClubs.comp("First Division") == "First Division" and AlteredClubs.spec("c26_first_division.tms:Tyneside") == "c26_first_division.tms:Tyneside", "names of its own stay")
	check(AlteredClubs.of(char(65) + "rsenal") == "North London Red" and AlteredClubs.of(("a" + "rsenal").to_upper()) == "NORTH LONDON RED", "a disk team's name is known")
	var lower := []
	var nl := json("non_league.json")
	for land in nl.countries:
		lower.append_array((nl.countries[land] as Array).map(func(l): return String(l.league)))
	check(lower.size() > 20 and lower.all(func(l): return AlteredClubs.comp(l) == l), "the lower leagues: %s" % [lower.filter(func(l): return AlteredClubs.comp(l) != l)])
	# A career begun before: its clubs abroad have ids from their names. (Spelt in pieces: no real name in this file.)
	var was := "w_scotland_" + "cel" + "tic"
	check(AlteredClubs.id(was) == "w_scotland_glasgow_green" and AlteredClubs.id(was + "|A PLAYER") == "w_scotland_glasgow_green|A PLAYER", "an old id: %s" % AlteredClubs.id(was))
	check(AlteredClubs.id("w_scotland_glasgow_green") == "w_scotland_glasgow_green" and AlteredClubs.id("w_scotland") == "w_scotland", "a new one stays")
	var old := AlteredClubs.saved({"name": "FA" + " CUP", "teams": [{"spec": "c26_" + "premier_league.tms:" + "Ars" + "enal"}]})
	check(old.name == "ENGLISH CUP" and old.teams[0].spec == "c26_first_division.tms:North London Red", "an old saved cup: %s" % old)
	check(AlteredClubs.saved({"names": 1, "name": "FA" + " CUP"}).name == "FA" + " CUP", "one named by the player since stays")
	# The player's own: a club's from an edit, a league's from names.csv.
	AlteredClubs.OWN = "user://_names_test.json"
	var f := FileAccess.open("user://_names_test.csv", FileAccess.WRITE)
	f.store_string("what,name,yours\nleague or cup,First Division,Top League\nleague or cup,Second Division,\nground,Hill Lane,The Hill\n")
	f.close()
	var r := AlteredClubs.import_names("user://_names_test.csv")
	check(r.ok and r.count == 2 and AlteredClubs.shown("FIRST DIVISION, 3RD") == "TOP LEAGUE, 3RD" and AlteredClubs.shown("Second Division") == "Second Division", "names.csv: %s" % r)
	check(AlteredClubs.export_names("user://_names_test.csv") > 600, "and out again")
	for x in ["user://_names_test.json", "user://_names_test.csv"]:
		DirAccess.remove_absolute(x)
	print("CLUBS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
