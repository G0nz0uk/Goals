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
	_spreadsheets()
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


## A spreadsheet out and in again: unchanged it changes nothing, and one with a club and its players renamed is read however Excel saves it.
func _spreadsheets() -> void:
	var kept := Teams.EDITS
	Teams.EDITS = "user://_sheet_test.json"
	Teams.reread()
	var path := "user://_sheet_test.csv"
	TeamCsv.export_all(Teams.match_files(), path)
	var r := TeamCsv.import_file(path)
	check(r.ok and r.errors.is_empty() and int(r.teams) == 0 and int(r.rows) > 30000, "an export read back unchanged changes no team (%d changed)" % r.teams)
	var file := "c26_first_division.tms"
	var spec := file + ":North London Red"
	TeamCsv.export_all([[file, "First Division"]], path)
	var text := FileAccess.get_file_as_string(path)
	var man: String = Teams.find(spec).players[1].name
	text = text.replace(",North London Red,North London Red,", ",North London Red,Testville United,").replace("," + man + ",", ",JOSÉ ÑANDÚ,")
	var plain := PackedByteArray()
	for ch in text:
		plain.append(ch.unicode_at(0))
	var kinds := {"commas": text.to_utf8_buffer(), "a mark at the start": ("\ufeff" + text).to_utf8_buffer(), "semicolons": text.replace(",", ";").to_utf8_buffer(),
		"Windows' letters": plain, "Unicode text": PackedByteArray([0xFF, 0xFE]) + text.replace(",", "\t").to_utf16_buffer()}
	for kind in kinds:
		DirAccess.remove_absolute(Teams.EDITS)
		Teams.reread()
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_buffer(kinds[kind])
		f.close()
		r = TeamCsv.import_file(path)
		var t := Teams.find(spec)
		check(r.ok and int(r.teams) == 1 and t.name == "Testville United" and t.players[1].name == "JOSÉ ÑANDÚ", "a spreadsheet saved with %s: %s, %s, %s" % [kind, r, t.name, t.players[1].name])
	# The career of the renamed club: as strong as before, with the new names in it (30 Dec: any edit made a club up to a third stronger).
	var pack := C26Pack.load_pack("england-2026-27")
	var mine := C26Career.start(pack, "arsenal", 7)
	check(C26Squads.at_start(pack).arsenal.players[1].name == "JOSÉ ÑANDÚ", "the pages where a club is chosen have the new names too")
	# A small club that is only in the cup, and one with a longer name than the lists have room for.
	var small := "c26_non-league_north.tms"
	var files := C26Teams.files().map(func(f): return f[0]).filter(func(f): return f.begins_with("c26_") and not f.begins_with("c26_w_"))
	for l in C26NonLeague.leagues():
		if not String(l[0]) in C26Pyramid.SIDES:
			small = C26Teams.file_for(String(l[0]))
			break
	var little := Teams.original(small)[0]
	var changed := Teams.load_file(small)[0]
	changed.players[2].name = "A.TESTMAN"
	Teams.save_team(small, little, changed)
	check(small in files and C26NonLeague.edited(pack, little.small_club).get("players", []).any(func(p): return p.name == "A.TESTMAN"), "a cup club's players from the spreadsheet: %s" % little.small_club)
	check(C26NonLeague.edited(pack, "Nobody Town").is_empty(), "and only a changed club's")
	var long_one := {}
	for t in C26Pyramid.pack(pack).teams:
		if String(t.name).length() > 19 and t.division in C26Pyramid.SIDES + [C26Pyramid.PARENT]:
			long_one = t
	var at := C26Teams.file_for(String(long_one.division))
	for t in Teams.original(at):
		if t.small_club == String(long_one.name):
			var to: TeamFile.Team = Teams.load_file(at).filter(func(x): return x.small_club == t.small_club)[0]
			to.name = "Longtest Town"
			Teams.save_team(at, t, to)
	check(AlteredClubs.yours(String(long_one.name)) == "Longtest Town", "a long name changed: %s is %s" % [long_one.name, AlteredClubs.yours(String(long_one.name))])
	# On TEAM & TACTICS and in a match too, though the team is still found by the game's name (31 Dec).
	var side := C26Squads.team_for("arsenal", mine.name_of("arsenal"), {"arsenal": C26Market.squad(mine, "arsenal")})
	var again := ReplayStore.team_from(ReplayStore.team_data("c26:arsenal", side))
	check(side.name.to_upper() == "NORTH LONDON RED" and AlteredClubs.team_name(side) == "TESTVILLE UNITED" and AlteredClubs.team_name(again) == "TESTVILLE UNITED", "a career's team by its new name: %s, %s, %s" % [side.name, AlteredClubs.team_name(side), AlteredClubs.team_name(again)])
	DirAccess.remove_absolute(Teams.EDITS)
	Teams.reread()
	# Every club renamed (1 Jan 2027: with the owner's spreadsheet in, small clubs lost their village grounds): the grounds and rivals stay.
	var all_there := C26Career.start(pack, "arsenal", 7)
	var was := _places(all_there)
	for id in all_there.clubs:
		Teams.pack().teams["c26_test.tms:" + String(all_there.clubs[id].name)] = {"name": "Renamed %d" % (hash(id) % 100000)}
	Teams.changes += 1
	check(all_there.name_of("arsenal").begins_with("RENAMED"), "every club renamed: %s" % all_there.name_of("arsenal"))
	var now := _places(all_there)
	var wrong := was.keys().filter(func(id): return was[id] != now[id])
	check(was.size() > 130 and was.values().any(func(x): return x[1]) and was.values().any(func(x): return x[3]) and wrong.is_empty(), "all %d have the grounds and rivals they had (%s)" % [was.size(), wrong.slice(0, 5).map(func(id): return [id, was[id], now[id]])])
	Teams.reread()
	var plain_one := C26Career.start(pack, "arsenal", 7)
	check(mine.squads.arsenal.players.any(func(p): return p.name == "JOSÉ ÑANDÚ") and is_equal_approx(mine.strength.arsenal, plain_one.strength.arsenal), "a career with a renamed club: its strength %.1f, %.1f before" % [mine.strength.arsenal, plain_one.strength.arsenal])
	for x in [path, Teams.EDITS, TeamCsv.READ_AS]:
		DirAccess.remove_absolute(x)
	Teams.EDITS = kept
	Teams.reread()


## Each club's seats, whether its ground is a village one, its seats on the STADIUM page, and whether it won't deal with North London Red.
func _places(c: C26Career) -> Dictionary:
	C26Pyramid.grounds(c)
	var squads := C26Market.all_squads(c)
	var out := {}
	for id in c.clubs:
		if bool(c.clubs[id].get("foreign", false)) or not squads.has(id):
			continue
		var t := C26Squads.team_for(id, c.game_name(id), squads)
		out[id] = [Stadiums.seats_of(t), Stadiums.is_village(t), C26Stadium.base(c, id), C26Moves.rivals(c, "arsenal", id)]
	return out
