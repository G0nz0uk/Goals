extends SceneTree
## Tries the 2026/27 career without screens: imports the owner's pack and OpenSWOS squads (their
## own files, into user://packs), plays seasons with quick results and prints the tables, play-offs,
## cups and moves. Run by tools/career26_try.ps1.
## Arguments: <pack zip or folder> [<OpenSWOS zip or folder>] [seasons] [club id]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty():
		print("usage: career26_try.ps1 <pack zip> [<OpenSWOS zip>] [seasons] [club id]")
		quit()
		return
	var pack := C26Pack.import(a[0])
	if not pack.ok:
		print("PACK PROBLEMS: ", pack.errors)
		quit()
		return
	print("Pack %s: %d clubs" % [pack.id, pack.teams.size()])
	if a.size() > 1 and a[1] != "":
		var r := C26Squads.import(a[1], pack, Kits.palette(OriginalBinary.file("master.dex")))
		print("Squads: ", (("%d clubs matched, unmatched %s" % [r.matched, r.unmatched]) if r.ok else str(r.errors)))
	var seasons := int(a[2]) if a.size() > 2 else 1
	var club := a[3] if a.size() > 3 else ""
	var c := C26Career.start(pack, club, 0)
	for n in seasons:
		c.simulate_season()
		print("\n===== %s =====" % c.season.s.label)
		for di in c.season.s.divisions.size():
			var d: Dictionary = c.season.s.divisions[di]
			print("\n%s" % d.name.to_upper())
			var tb := c.season.table(di)
			for i in tb.size():
				var r: Dictionary = tb[i]
				var mark := ""
				if i + 1 in d.up: mark = "  promoted"
				elif i + 1 in d.playoff: mark = "  play-offs"
				elif i + 1 in d.down: mark = "  relegated"
				if r.team == club: mark += "  <- YOU"
				print("%2d %-26s %2d %2d %2d %2d %3d:%-3d %3d%s" % [i + 1, c.name_of(r.team), r.p, r.w, r.d, r.l, r.gf, r.ga, r.pts, mark])
			var po: Dictionary = c.season.s.playoffs.get(d.name, {})
			for st in po.get("stages", []):
				print("  %s: %s" % [st.name, ", ".join(st.ties.map(func(t): return "%s v %s -> %s" % [c.name_of(t.a), c.name_of(t.b), c.name_of(t.winner)]))])
		for id in c.season.s.cups:
			var cup: Dictionary = c.season.s.cups[id]
			var last: Dictionary = cup.rounds[-1]
			var t: Dictionary = last.ties[0] if last.ties.size() > 0 else {}
			if not t.is_empty():
				var leg: Dictionary = t.legs[-1]
				var extra := (" aet" if t.et else "") + ((" (%d-%d pens)" % [t.pens[0], t.pens[1]]) if t.pens.size() == 2 else "")
				print("%s final: %s %d-%d %s%s -> %s" % [cup.name, c.name_of(leg.home), leg.hg, leg.ag, c.name_of(leg.away), extra, c.name_of(t.winner)])
		var e := c.next_season()
		for d in e.divisions:
			if d.promoted.size() > 0:
				print("Up from %s: %s" % [d.name, ", ".join(d.promoted.map(func(i): return c.name_of(i)))])
		if not e.errors.is_empty():
			print("ROLLOVER PROBLEMS: ", e.errors)
	c.save("try")
	print("\nSaved as user://career26/try.json")
	quit()
