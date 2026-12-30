extends SceneTree
## Prints the reference strengths and ratings (ClubStrength) and how long the fit takes.
func _init() -> void:
	var pids := C26Pack.installed().keys()
	pids.sort()
	var pack := C26Pack.load_pack(pids[0])
	var squads := C26Squads.load_squads(pids[0])
	var t0 := Time.get_ticks_msec()
	var c := C26Career.start(pack, "", 1, squads)
	print("career start %d ms, power %.2f" % [Time.get_ticks_msec() - t0, c.strength_power])
	t0 = Time.get_ticks_msec()
	C26Career.start(pack, "", 2, squads)
	print("second start %d ms" % (Time.get_ticks_msec() - t0))
	for d in c.season.s.divisions:
		var ids: Array = d.teams.duplicate()
		ids.sort_custom(func(a, b): return c.strength[a] > c.strength[b])
		var e := ClubStrength.expected_points(ids.map(func(id): return float(c.strength[id])))
		print("%s (best expects %.0f, worst %.0f): " % [d.name, e.max(), e.min()], ", ".join(ids.map(func(id): return "%s %.0f" % [c.name_of(id).capitalize(), c.strength[id]])))
	for f in C26Teams.files():
		if f[1] in ["First Division 2026/27", "Spain 1", "Italy 1", "France 1", "Germany 1", "Second Division 2026/27"]:
			t0 = Time.get_ticks_msec()
			var out := []
			for t in C26Teams.teams(f[0]):
				out.append([TeamCatalogue.rating(t, "%s:%s" % [f[0], t.name]), TeamCatalogue.skills_rating(t), t.name])
			out.sort_custom(func(a, b): return a[0] > b[0])
			print("\n%s (%d ms): %s" % [f[1], Time.get_ticks_msec() - t0, ", ".join(out.map(func(x): return "%s %d (%d)" % [x[2], x[0], x[1]]))])
	quit()
