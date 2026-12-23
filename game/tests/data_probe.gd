extends SceneTree
## Checks (5 Dec): faces from OpenSWOS on the 2026/27 squads, PlayerRating, and a TeamCsv round
## trip (edits in a test folder, so the player's own edits are untouched).
func _init() -> void:
	var fails := 0
	for l in C26Bundled.import_if_needed():
		print("import: ", l)
	C26Teams.reread()
	var pl := C26Teams.teams(C26Teams.file_for("Premier League"))
	var want := {"BUKAYO SAKA": [3, 4], "MARTIN ODEGAARD": [0, 0], "DECLAN RICE": [0, 1], "WILLIAM SALIBA": [3, 4]}
	for t in pl:
		for p in t.players:
			if want.has(p.name):
				var ok: bool = int(p.look.get("skin", -1)) >= want[p.name][0] and int(p.look.get("skin", -1)) <= want[p.name][1]
				print("%-16s %s look %s overall %d value %s %s" % [p.name, t.name, p.look, PlayerRating.of(p), C26Market.money(PlayerRating.value_of(p)), "ok" if ok else "WRONG"])
				fails += 0 if ok else 1
	var best := []
	for f in C26Teams.files():
		for t in C26Teams.teams(f[0]):
			for p in t.players:
				best.append([PlayerRating.of(p), p.name, t.name])
	best.sort_custom(func(a, b): return a[0] > b[0])
	print("best overall: ", best.slice(0, 15))
	# CSV round trip.
	Teams.EDITS = "user://csv_test/edits.json"
	Teams.reread()
	var path := "user://csv_test/teams.csv"
	var files := [[C26Teams.file_for("Premier League"), "Premier League"]]
	var r := TeamCsv.export_all(files, path)
	print("export: ", r)
	var text := FileAccess.get_file_as_string(path)
	var lines := text.split("\n")
	print(lines[0]); print(lines[1])
	# Change the first player's name, pace and hair; the team's manager.
	var row := lines[1].split(",")
	row[13] = "TEST PLAYER"; row[17] = "150"; row[26] = "ginger"; row[4] = "A MANAGER"
	lines[1] = ",".join(row)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	var r2 := TeamCsv.import_file(path)
	print("import: ", r2)
	Teams.reread()
	var team := Teams.load_file(files[0][0])[0]
	var p0 := team.players[0]
	var ok2: bool = p0.name == "TEST PLAYER" and p0.skills[0] == 150 and int(p0.look.get("hair", -1)) == 4 and team.manager == "A MANAGER" and r2.teams == 1
	print("round trip: ", p0.name, " ", p0.skills[0], " ", p0.look, " ", team.manager, " -> ", "ok" if ok2 else "WRONG")
	fails += 0 if ok2 else 1
	# A second import of the unchanged export changes nothing.
	TeamCsv.export_all(files, path)
	var r3 := TeamCsv.import_file(path)
	print("re-import of a fresh export: %d teams changed %s" % [r3.teams, "ok" if r3.teams == 0 and r3.errors.is_empty() else "WRONG"])
	fails += 0 if r3.teams == 0 and r3.errors.is_empty() else 1
	# A value set in the CSV (owner, 7 Dec): "12m" for the second player is kept and used, and it
	# says so; the defender factor: a defender worth less than a midfielder of the same overall.
	var vl := FileAccess.get_file_as_string(path).split("
")
	var head := vl[0].split(",")
	var vrow := vl[2].split(",")
	vrow[head.find("value")] = "12m"
	vl[2] = ",".join(vrow)
	var vf := FileAccess.open(path, FileAccess.WRITE)
	vf.store_string("
".join(vl))
	vf.close()
	var r4 := TeamCsv.import_file(path)
	Teams.reread()
	var p1 := Teams.load_file(files[0][0])[0].players[1]
	var ok4: bool = r4.errors.is_empty() and p1.value_set == 12000000 and PlayerRating.value_of(p1) == 12000000 and PlayerRating.value_why_of(p1).contains("set by hand")
	ok4 = ok4 and C26Market.parse_money("£15.5M") == 15500000 and C26Market.parse_money("500k") == 500000 and C26Market.parse_money("x") == -1
	ok4 = ok4 and C26Market.value_of_rating(82, 1) < C26Market.value_of_rating(82, 2)
	print("value set in the CSV: %s (%s) %s" % [C26Market.money(PlayerRating.value_of(p1)), PlayerRating.value_why_of(p1), "ok" if ok4 else "WRONG"])
	fails += 0 if ok4 else 1
	fails += _changes(files)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Teams.EDITS))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://csv_test"))
	# Players' countries (owner, 7 Dec: flags): a national team's commonest number is its country;
	# a name with two countries isn't used; a squad's "nat" reaches the team file.
	var nt := {"EUROPE": JSON.stringify({"teams": [{"team": {"team_name": "SPAIN"}, "players": [{"player_name": "A", "nationality": 40}, {"player_name": "B", "nationality": 40}, {"player_name": "C", "nationality": 12}]}]}),
		"FRANCE": JSON.stringify({"teams": [{"team": {"team_name": "LYON"}, "players": [{"player_name": "C", "nationality": 12}, {"player_name": "D", "nationality": 40}, {"player_name": "D", "nationality": 70}]}]})}
	var wo := Nations.work_out(nt, ["EUROPE"])
	var nsq := C26Squads.to_team({"name": "X", "kit": [0, 0, 0, 0, 0, 0], "players": [{"name": "A", "position": 0, "shirt": 1, "role": 1, "skills": [0, 0, 0, 0, 0, 0, 0, 0], "nat": 40}]})
	var ok5: bool = wo.codes == {"40": "SPAIN"} and int(wo.names.get("D", 0)) == -1 and int(wo.names.get("C", 0)) == 12 and nsq.players[0].nation == 40 and Nations.FLAGS.has("SPAIN")
	print("nations: %s, %s, the squad's number %d %s" % [wo.codes, wo.names, nsq.players[0].nation, "ok" if ok5 else "WRONG"])
	fails += 0 if ok5 else 1
	print("DATA PROBE: %d failures" % fails)
	quit()


## Only the changes (23 Dec): what one player changed goes into another's squads, whose own changes stay.
func _changes(files: Array) -> int:
	var fails := 0
	var out := "user://csv_test/my-changes.csv"
	var fresh := func() -> void:
		Teams.pack().teams.clear()
		Teams.write()
	fresh.call()
	var none := TeamCsv.export_changes(files, out)
	var ok: bool = none.ok and none.teams == 0 and not FileAccess.file_exists(out)
	var file: String = files[0][0]
	var orig := Teams.original(file)
	var mine := Teams.load_file(file)
	var a := mine[0]
	a.players[2].name = "NEW SIGNING"
	a.players[2].skills[0] = 151 if a.players[2].skills[0] != 151 else 152
	a.players[2].overall = 0
	a.players[3].look.hair = 4 if int(a.players[3].look.get("hair", -1)) != 4 else 3
	a.players[4].value_set = 12000000
	a.players[5].overall = 91 if PlayerRating.of(a.players[5]) != 91 else 92
	mine[1].manager = "A MANAGER"   # a team's change alone
	for i in 2:
		Teams.save_team(file, orig[i], mine[i])
	var sent := JSON.stringify(JSON.parse_string(JSON.stringify(Teams.pack().teams)))
	var r := TeamCsv.export_changes(files, out)
	var text := FileAccess.get_file_as_string(out)
	print(text)
	ok = ok and r.teams == 2 and r.players == 4 and text.strip_edges().split("\n").size() == 6
	print("only the changes: %d players, %d teams %s" % [r.players, r.teams, "ok" if ok else "WRONG"])
	fails += 0 if ok else 1
	fresh.call()
	var back := TeamCsv.import_file(out)
	var got := JSON.stringify(JSON.parse_string(JSON.stringify(Teams.pack().teams)))
	var ok2: bool = back.errors.is_empty() and back.teams == 2 and got == sent
	print("the same on another computer: %s %s" % [back.errors, "ok" if ok2 else "WRONG\n%s\n%s" % [sent, got]])
	fails += 0 if ok2 else 1
	# Somebody else's squads: his own changes to the same players stay, and a place taken since is left alone.
	fresh.call()
	var his := Teams.load_file(file)
	his[0].players[2].shirt = 77
	his[0].players[4].look.eyes = 3 if int(his[0].players[4].look.get("eyes", -1)) != 3 else 2
	his[0].players[5].name = "SOMEBODY ELSE"
	Teams.save_team(file, orig[0], his[0])
	var eyes := int(his[0].players[4].look.eyes)
	back = TeamCsv.import_file(out)
	var now := Teams.load_file(file)[0].players
	var ok3: bool = now[2].name == "NEW SIGNING" and now[2].shirt == 77 and int(now[4].look.eyes) == eyes and now[4].value_set == 12000000 \
		and now[5].name == "SOMEBODY ELSE" and now[5].overall == his[0].players[5].overall and back.errors.size() == 1
	print("his own changes stay: %s %s" % [back.errors, "ok" if ok3 else "WRONG"])
	fails += 0 if ok3 else 1
	var again := TeamCsv.import_file(out)
	print("a second time changes nothing %s" % ("ok" if again.teams == 0 else "WRONG"))
	fails += 0 if again.teams == 0 else 1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(out))
	return fails
