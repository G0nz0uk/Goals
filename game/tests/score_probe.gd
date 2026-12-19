extends SceneTree
## Are career scores realistic? (owner, 13 Dec.) Plays a whole 2026/27 season of quick results
## (C26Career.simulate_season, the installed pack) and prints, per division: goals a match, home
## wins / draws / away wins, the most common scores, the biggest wins and how points follow squad
## strength. Real English football for comparison (2015-2024 averages, rounded): about 2.7-2.8
## goals a match, home wins 43-46%, draws 24-27%, away wins 29-31%; 0-0 7-8% of matches, 1-1
## 11-12%, 1-0 and 2-1 about 9-10% each; 5+ goal wins rare (about 1 in 80 matches).
##   godot --headless --path game --script res://tests/score_probe.gd -- [seasons]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var seasons := int(a[0]) if a.size() > 0 else 1
	var packs := C26Pack.installed()
	if packs.is_empty():
		print("SCORE PROBE: no career pack installed, skipped")
		quit()
		return
	var pack := C26Pack.load_pack(packs.keys()[0])
	var c := C26Career.start(pack, "", 7)
	for n in seasons:
		c.simulate_season()
		print("\n===== %s =====" % c.season.s.label)
		for di in c.season.s.divisions.size():
			var d: Dictionary = c.season.s.divisions[di]
			var games := 0
			var goals := 0
			var res := [0, 0, 0]
			var scores := {}
			var big := []
			for r in d.rounds:
				for m in r.matches:
					if not m.played:
						continue
					games += 1
					goals += int(m.hg) + int(m.ag)
					res[0 if m.hg > m.ag else (1 if m.hg == m.ag else 2)] += 1
					var k := "%d-%d" % [maxi(m.hg, m.ag), mini(m.hg, m.ag)]
					scores[k] = int(scores.get(k, 0)) + 1
					if absi(int(m.hg) - int(m.ag)) >= 5:
						big.append("%s %d-%d %s" % [c.name_of(m.home), m.hg, m.ag, c.name_of(m.away)])
			if games == 0:
				continue
			var common := scores.keys()
			common.sort_custom(func(x, y): return scores[x] > scores[y])
			print("%s: %d matches, %.2f goals a match; home %d%% draw %d%% away %d%%; scores %s; 5+ goal wins %d %s" % [d.name, games,
				goals / float(games), roundi(100.0 * res[0] / games), roundi(100.0 * res[1] / games), roundi(100.0 * res[2] / games),
				", ".join(common.slice(0, 8).map(func(k): return "%s %d%%" % [k, roundi(100.0 * scores[k] / games)])), big.size(), str(big.slice(0, 3))])
			var tb := c.season.table(di)
			var line := []
			for i in tb.size():
				if i < 3 or i >= tb.size() - 2:
					line.append("%d %s %dpts %d:%d" % [i + 1, c.name_of(tb[i].team), tb[i].pts, tb[i].gf, tb[i].ga])
			print("  " + " | ".join(line))
		for id in ["UCL", "UEL", "UECL"]:
			if not c.season.s.cups.has(id):
				print("%s: not in this season" % id)
				continue
			var cup: Dictionary = c.season.s.cups[id]
			var first: Array = cup.rounds[0].entrants
			var own: Array = first.filter(func(t): return not bool(c.clubs.get(t, {}).get("foreign", false)))
			var fin: Dictionary = cup.rounds[-1].ties[0] if not cup.rounds[-1].ties.is_empty() else {}
			var leg: Dictionary = fin.legs[0] if not fin.is_empty() else {}
			print("%s: %d clubs, ours %s; final %s" % [cup.name, first.size() + cup.rounds[0].get("byes", []).size(), str(own.map(func(t): return c.name_of(t))),
				("%s %d-%d %s -> %s" % [c.name_of(leg.home), leg.hg, leg.ag, c.name_of(leg.away), c.name_of(fin.winner)]) if not leg.is_empty() else "not played"])
		for li in c.season.s.get("abroad", []).size():
			var lg: Dictionary = c.season.s.abroad[li]
			var at := c.season.abroad_table(li)
			print("%s: %s %dpts (%d played), %s %dpts, bottom %s %dpts" % [lg.name, lg.names[at[0].team], at[0].pts, at[0].p,
				lg.names[at[1].team], at[1].pts, lg.names[at[-1].team], at[-1].pts])
		c.next_season()
	quit()
