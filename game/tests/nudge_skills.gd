extends SceneTree
## Every player's eight skills a point or two (of 200) up or down, the overall rating exactly as it was (the owner, 30 Dec: "alter all of
## them by 1 or 2 ... but keeps the stats very close", "overall scores should be almost exactly the same"). Run once after
## tools/alter_names.py, which starts again from the originals: writes TeamBase.PATH. The same player always gets the same.
## Prints "NUDGE: ..." and ends with 1 if an overall changed.


func _nudged(skills: Array, position: int, seed_text: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_text)
	var want := PlayerRating.overall(skills, position)
	var best := []
	var best_off := INF
	for attempt in 60:
		var out := []
		for v in skills:
			var by: int = [-2, -1, 1, 2][rng.randi() % 4]
			var n := int(v) + by
			out.append(n if n >= 1 and n <= TeamFile.SKILL_MAX else int(v) - by)
		if PlayerRating.overall(out, position) != want:
			continue
		var off := absf(PlayerRating.exact(out, position) - PlayerRating.exact(skills, position))
		if off < best_off:
			best = out
			best_off = off
	return best


func _init() -> void:
	await process_frame
	C26Bundled.import_if_needed()
	C26Teams.reread()
	var files := C26Teams.files().map(func(f): return String(f[0]))
	var before := {}
	for f in files:
		before[f] = Teams.original(f)
	TeamBase.mode = "raw"
	C26Teams.reread()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TeamBase.PATH))
	if data.get("nudged", false):
		print("NUDGE: done already")
		quit(1)
		return
	var players := 0
	var set_by_hand := 0
	for f in files:
		var raw := Teams.original(f)
		for i in raw.size():
			var key: String = f + ":" + raw[i].name
			var e: Dictionary = data.teams.get(key, {})
			var changed: Dictionary = e.get("players", {})
			for k in raw[i].players.size():
				var p := raw[i].players[k]
				var pe: Dictionary = changed.get(str(k), {})
				var was: Array = pe.get("skills", Array(p.skills))
				if was.size() < 8:
					continue
				var out := _nudged(was, int(pe.get("position", p.position)), key + str(k))
				if out.is_empty():   # a keeper whose rating turns on one point: the rating kept as set
					out = was.map(func(v): return int(v) + (1 if int(v) < 100 else -1))
					if int(pe.get("overall", p.overall)) <= 0:
						pe.overall = PlayerRating.overall(was, int(pe.get("position", p.position)))
						set_by_hand += 1
				if not pe.has("skills") and not pe.has("overall") and p.overall > 0:
					pe.overall = p.overall   # new skills would have it worked out again (Teams.apply)
				pe.skills = out
				changed[str(k)] = pe
				players += 1
			e.players = changed
			data.teams[key] = e
	data.nudged = true
	var file := FileAccess.open(TeamBase.PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	TeamBase.mode = ""
	TeamBase._read = ""
	C26Teams.reread()
	var other := 0
	var teams := 0
	var same := 0
	var most := 0
	var total := 0
	for f in files:
		var now := Teams.original(f)
		for i in now.size():
			if PlayerRating.team_overall(now[i]) != PlayerRating.team_overall(before[f][i]):
				teams += 1
			for k in now[i].players.size():
				var a: TeamFile.Player = before[f][i].players[k]
				var b := now[i].players[k]
				if PlayerRating.of(a) != PlayerRating.of(b):
					other += 1
				for s in b.skills.size():
					total += 1
					most = maxi(most, absi(a.skills[s] - b.skills[s]))
					if a.skills[s] == b.skills[s]:
						same += 1
	print("NUDGE: %d players, %d overalls kept by hand; players' overalls changed: %d, teams': %d; skills the same: %d of %d, most changed by %d" % [players, set_by_hand, other, teams, same, total, most])
	quit(0 if other == 0 and teams == 0 else 1)
