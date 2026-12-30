extends SceneTree
## 22 Dec, the owner: "at half time can we view the league's other results being played": the scores at half time, and the same
## matches at full time. godot --headless --path game --script res://tests/latest_scores_probe.gd

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("ok    " if ok else "FAIL  ") + what)


func _init() -> void:
	var ids := C26Pack.installed().keys()
	if ids.is_empty():
		print("LATEST SCORES: skipped, no 2026/27 pack imported")
		quit()
		return
	C26Career.slot = "latest_test"
	var c := C26Career.start(C26Pack.load_pack(ids[0]), "tottenham_hotspur", 11)
	var seen := {}
	var wrong := 0
	var early := 0
	var total := 0
	var drawn := 0
	var slowest := 0
	for k in 14:
		c.run_to_next()
		var m := c.pending()
		if m.is_empty():
			break
		c.match_setup(m)
		c.save(C26Career.slot)
		var day := int(c.season.s.day)
		var at := C26Career.load_slot(C26Career.slot)
		var t0 := Time.get_ticks_msec()
		var half := at.latest_scores()
		at.save(C26Career.slot)
		slowest = maxi(slowest, Time.get_ticks_msec() - t0)
		var again := C26Career.load_slot(C26Career.slot).latest_scores()
		wrong += int(half.map(func(x): return [x.home, x.hg, x.ag]) != again.map(func(x): return [x.home, x.hg, x.ag]))
		C26View.latest_rows(at, half, m, [0, 0], true)
		C26Career.record_played(m, m.away == at.club, [1, 0], false, [])
		c = C26Career.load_slot(C26Career.slot)
		seen[m.kind] = true
		# A cup draw can give the club a second match on the day: the matches after it are still to come.
		var over := int(c.season.s.day) == day + 1
		check(over and not c.season.s.has("latest") or not over and not c.pending().is_empty(), "day %d (%s): %d other matches%s" % [day, m.kind, half.size(), "" if over else ", another of ours to come"])
		var after := {}
		for d in c.season.s.divisions:
			for r in d.rounds:
				if int(r.day) == day:
					for x in r.matches:
						after["%s|%s" % [x.home, x.away]] = x
		for id in c.season.s.cups:
			for r in c.season.s.cups[id].rounds:
				for t in r.ties:
					for x in t.legs:
						if int(x.day) == day:
							after["%s|%s" % [x.home, x.away]] = x
		for h in half:
			var x: Dictionary = after.get("%s|%s" % [h.home, h.away], {})
			total += 1
			drawn += int(h.hg + h.ag > 0)
			if not over and not x.is_empty() and not x.played:
				continue   # seen again at the next half time
			if x.is_empty() or not x.played or int(x.hg) < h.hg or int(x.ag) < h.ag:
				wrong += 1
				continue
			var first: Array = x.get("goals", []).filter(func(g): return int(g[2]) <= 45)
			early += int(first.map(func(g): return [int(g[0]), String(g[1]), int(g[2])]) != h.goals.map(func(g): return [int(g[0]), String(g[1]), int(g[2])]))
	check(total > 100 and wrong == 0, "%d matches: no score at full time below the one at half time (%d wrong)" % [total, wrong])
	check(early == 0, "and the first half's goals are the same men's at the same minutes (%d not)" % early)
	check(drawn > total / 3, "%d of them had a goal by half time" % drawn)
	check(slowest < 1500, "worked out and saved in %d ms at most" % slowest)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(C26Career.DIR.path_join("latest_test.json")))
	print("LATEST SCORES: %d checks, %d failures; %s" % [checks, failures, seen.keys()])
	quit(mini(failures, 1))
