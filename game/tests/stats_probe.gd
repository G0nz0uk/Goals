extends SceneTree
## The career's stats (C26Stats, the owner 13 Dec): plays seasons of quick results as a club and
## prints the stats pages: in form, monthly awards, season awards, records, manager, a player.
##   godot --headless --path game --script res://tests/stats_probe.gd -- [seasons] [club id]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var seasons := int(a[0]) if a.size() > 0 else 1
	var packs := C26Pack.installed()
	if packs.is_empty():
		print("STATS PROBE: no career pack installed, skipped")
		quit()
		return
	var pack := C26Pack.load_pack(packs.keys()[0])
	var first: String = pack.teams[0].id
	var c := C26Career.start(pack, a[1] if a.size() > 1 else first, 7)
	var t0 := Time.get_ticks_msec()
	for n in seasons:
		c.simulate_season()
		print("\n===== %s (%d ms) =====" % [c.season.s.label, Time.get_ticks_msec() - t0])
		var top := C26Stats.form(c, String(c.season.s.divisions[0].name), 5, 3, true)
		for e in top:
			print("FORM %s %s last5 %s season %s %d apps %d goals" % [e.name, c.name_of(e.club), C26Stats.avg_text(int(e.recent)), C26Stats.avg_text(int(e.avg)), e.apps, e.goals])
		for r in C26Stats.month_rows(c, 0).slice(0, 6):
			print("MONTH " + String(r.text))
		for r in C26Stats.manager_rows(c):
			print("MANAGER " + String(r.text))
		if not top.is_empty():
			for r in C26Stats.player_rows(c, top[0].club, top[0].name):
				print("PLAYER " + String(r.text))
		c.next_season()
		for r in C26Stats.records_rows(c):
			print("RECORD " + String(r.text))
		for r in C26Stats.season_award_rows(c):
			print("AWARD " + String(r.text))
	c.simulate_season()   # a season played, for screenshots (--c26-slot=statsprobe)
	c.save("statsprobe")
	print("save size %d KB" % (JSON.stringify(c.to_dict()).length() / 1024))
	quit()
