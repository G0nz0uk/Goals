extends SceneTree
## Checks (5 Dec): faces from OpenSWOS on the 2026/27 squads, PlayerRating, and a TeamCsv round
## trip (edits in a test folder, so the player's own edits are untouched).
func _init() -> void:
	var fails := 0
	for l in C26Bundled.import_if_needed():
		print("import: ", l)
	C26Teams.reload()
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
	Teams.reload()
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
	Teams.reload()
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Teams.EDITS))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://csv_test"))
	print("DATA PROBE: %d failures" % fails)
	quit()
