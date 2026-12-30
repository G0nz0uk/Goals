extends SceneTree
## the owner's player file (PlayerFile, owner 6 Dec), on a small made-up CSV in a test folder (the
## player's own imported file is untouched): only the Goal! attributes are kept, women's rows
## left out; names found with accents, initials and other clubs' names; two players of one
## name told apart by club; a club named differently found by its squad; a missing player
## moved with his team-mates; the rating from the skills, and a named player's rating reached
## (ClubStrength.rate). Prints "PLAYER FILE: n checks, m failures".

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


const HEADER := "player_id,common_name,first_name,last_name,overall_rating,position,club,gender,movement_sprint_speed,power_stamina,power_strength,mentality_aggression,attacking_short_passing,skill_long_passing,attacking_finishing,defending_standing_tackle,defending_sliding_tackle,goalkeeping_diving,goalkeeping_handling,goalkeeping_positioning,goalkeeping_reflexes,skill_dribbling"


func _row(id: int, common: String, first: String, last: String, overall: int, pos: String, club: String, gender: String, v: Array) -> String:
	return ",".join([str(id), common, first, last, str(overall), pos, "\"%s\"" % club, gender] + v.map(func(x): return str(x)))


func _init() -> void:
	var real_settings := Settings.PATH
	Settings.PATH = "user://playerfile_probe_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))   # left by a run that was stopped
	Settings.reread()
	PlayerFile.path = "user://playerfile_probe/players.json"
	var csv := "user://playerfile_probe/players.csv"
	DirAccess.make_dir_recursive_absolute("user://playerfile_probe")
	var outfield := [70, 70, 70, 70, 70, 70, 70, 70, 70, 70, 10, 10, 10, 10, 99]
	var lines := [HEADER,
		_row(1, "", "Khalis", "Mballó", 91, "ST", "Madrid White", "Men's Football", [97, 83, 77, 61, 87, 74, 95, 34, 24, 10, 10, 10, 10, 92]),
		_row(2, "", "Micky", "van de Jev", 81, "CB", "Spurs", "Men's Football", [95, 80, 82, 75, 75, 65, 40, 85, 84, 10, 10, 10, 10, 70]),
		_row(3, "", "Zoï", "van de Jev", 71, "CB", "FC Loire Yellow", "Men's Football", [72] + outfield.slice(1)),
		_row(4, "", "Alexia", "Putellas", 91, "CM", "London City", "Women's Football", outfield),
		_row(5, "Rondi", "Rodrigo", "Hernández", 90, "CDM", "FC Catalonia Blue", "Men's Football", [62, 81, 80, 85, 93, 91, 74, 86, 85, 10, 10, 10, 10, 75]),
		_row(6, "", "Job", "Ablan", 88, "GK", "Atlético de Madrid", "Men's Football", [50, 40, 70, 30, 40, 40, 10, 15, 12, 87, 90, 88, 89, 20])]
	for i in 6:   # a club named differently: six of its players
		lines.append(_row(10 + i, "", "Player", "Number" + "ABCDEF"[i], 70 + i, "CM", "Stade Rennais FC", "Men's Football", outfield))
	var f := FileAccess.open(csv, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	var r := PlayerFile.import(csv)
	check(r.ok and int(r.players) == 11, "the men's players are imported, the women's row left out (%s)" % str(r))
	var saved := FileAccess.get_file_as_string(PlayerFile.path)
	check(not saved.contains("99") and not saved.contains("skill_dribbling"), "attributes Goal! has no skill for (dribbling) are not kept")
	check(PlayerFile.find("KHALIS MBALLO", "Madrid White").size() > 0, "an accented name is found (Mballó)")
	var vdv := PlayerFile.find("M.VAN DE JEV", "North London White")
	check(not vdv.is_empty() and int(vdv[PlayerFile.OVERALL]) == 81, "initial and surname at a club the file calls Spurs: Micky, not the Loire Yellow van de Jev")
	check(PlayerFile.find("RONDI", "Ka Averayri").is_empty() and not PlayerFile.find("RONDI", "Catalonia Blue").is_empty(),
		"a club player isn't found by name alone at another club (Rondi at another)")
	check(not PlayerFile.find("RONDI", "Spain", true).is_empty(), "a national team's player is found by name alone")
	# Skills: one attribute a skill, on Goal!'s scale.
	var mb := PlayerFile.skills(PlayerFile.find("KHALIS MBALLO", "Madrid White"), false, PackedByteArray([1, 1, 1, 1, 1, 1, 1, 42]))
	check(mb[0] > mb[3] and mb[5] > mb[6] and mb[7] == 42, "Mballó: pace from sprint speed, shooting from finishing; an outfield player's keeping kept (%s)" % [Array(mb)])
	var ob := PlayerFile.skills(PlayerFile.find("JOB ABLAN", "Madrid Red"), true, PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1]))
	check(ob[7] > 190, "a keeper's keeping from the four keeping attributes (%d)" % ob[7])
	# apply(): found players get the file's skills; the one not in the file moves with them.
	var team := TeamFile.Team.new()
	team.name = "Brittany Red"
	for i in 7:
		var p := TeamFile.Player.new()
		p.name = ("PLAYER NUMBER" + "ABCDEF"[i]) if i < 6 else "UNKNOWN STRIKER"
		p.position = 3 if i == 6 else 2
		p.shirt = i + 1
		p.skills = PackedByteArray([191, 191, 191, 191, 191, 191, 191, 20]) if i == 6 else PackedByteArray([150, 150, 150, 150, 150, 150, 150, 20])
		team.players.append(p)
	var n := PlayerFile.apply([team])
	check(n == 6, "a club the file names differently (Stade Rennais FC) is found by its squad (%d found)" % n)
	check(team.players[0].skills[0] == clampi(roundi(PlayerFile.MAPS[0][0] * 70 + PlayerFile.MAPS[0][1]), 1, 200), "found players get the file's skills")
	check(team.players[6].skills[5] < 191, "a player not in the file is brought onto the file's scale with his team-mates (shooting %d)" % team.players[6].skills[5])
	# The file's own overall is shown (7 Dec: Dora 84 in the file, 78 from the skills), and the
	# value follows; the player it hasn't got, and an edited one, are rated from the skills.
	var c3: TeamFile.Player = team.players[3]
	var d3 := {"name": c3.name, "position": c3.position, "shirt": 1, "role": 1, "skills": Array(c3.skills), "overall": c3.overall}
	check(c3.overall == 73 and PlayerRating.of(c3) == 73 and PlayerRating.of_dict(d3) == 73
		and PlayerRating.value_of(c3) == C26Market.value_of_rating(73, 2) and team.players[6].overall == 0,
		"a player the file has: its overall, %d (from the skills %d), and his value from it" % [PlayerRating.of(c3), PlayerRating.overall(c3.skills, 2)])
	var copy := C26Squads.to_team({"name": "X", "kit": [0, 0, 0, 0, 0, 0], "players": [d3]})
	Teams.apply(copy, {"players": {"0": {"skills": [100, 100, 100, 100, 100, 100, 100, 20]}}})
	check(copy.players[0].overall == 0 and PlayerRating.of(copy.players[0]) == PlayerRating.overall(copy.players[0].skills, 2),
		"carried into a career squad; his skills edited, he is rated from them again")
	# The rating weighs the skills by position, and a named player's rating is reached.
	var striker := PackedByteArray([150, 150, 150, 150, 150, 190, 150, 20])
	var defender := PackedByteArray([150, 150, 150, 150, 150, 190, 150, 20])
	check(PlayerRating.exact(striker, 3) > PlayerRating.exact(defender, 1), "shooting counts most for a forward")
	var star := TeamFile.Player.new()
	star.position = 2
	star.skills = PackedByteArray([150, 150, 150, 150, 150, 150, 150, 20])
	ClubStrength.rate(star, 93.0)
	check(absf(PlayerRating.exact(star.skills, 2) - 93.0) < 0.6 and PlayerRating.overall(star.skills, 2) == 93, "a named player's skills are scaled to his rating (%.1f)" % PlayerRating.exact(star.skills, 2))
	# Age (7 Dec): the file's birthdate gives the year he was born; a young player is worth more
	# than an old one of the same rating.
	check(PlayerFile.birth_year("27-05-2002") == 2002 and PlayerFile.birth_year("1990-01-31") == 1990 and PlayerFile.birth_year("") == 0, "a birthdate's year, either way round")
	var young := {"name": "A", "position": 2, "skills": [150, 150, 150, 150, 150, 150, 150, 20], "overall": 80, "born": 2006}
	var old := young.duplicate()
	old.born = 1993
	var plain := young.duplicate()
	plain.erase("born")
	check(C26Market.value(young) > C26Market.value(plain) and C26Market.value(old) < C26Market.value(plain),
		"value by age: 20 %d, unknown %d, 33 %d" % [C26Market.value(young), C26Market.value(plain), C26Market.value(old)])
	Settings.set_value("teams", "player_file", false)
	check(PlayerFile.apply([team]) == 0, "the option off: the file isn't used")
	for x in ["players.json", "players.csv"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://playerfile_probe/" + x))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://playerfile_probe"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	PlayerFile.path = PlayerFile.PATH
	Settings.PATH = real_settings
	Settings.reread()
	print("PLAYER FILE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
