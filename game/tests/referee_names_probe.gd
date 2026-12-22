extends SceneTree
## 22 Dec: made-up local names for the referees abroad (RefereeNames), and the words when player 2 has the kick-off.
## godot --headless --path game --script res://tests/referee_names_probe.gd

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("ok    " if ok else "FAIL  ") + what)


func _init() -> void:
	var bad := []
	for c in RefereeNames.NAMES.keys() + ["EUROPE"]:
		var seen := {}
		for i in 16:
			var n := RefereeNames.of(i, c)
			seen[n] = true
			if n.length() < 4 or n.length() > 17 or n[1] != ".":
				bad.append([c, n])
		if seen.size() != 16:
			bad.append([c, seen.size()])
	check(bad.is_empty(), "sixteen different names, short enough, in every country %s" % [bad])
	check(RefereeNames.EUROPE.all(func(c): return RefereeNames.NAMES.has(c)), "Europe's referees come from countries with names")
	check(RefereeNames.of(3, "England") == "" and RefereeNames.of(-1, "Spain") == "", "England keeps the disk's names")
	var missing := C26World.countries().map(func(x): return String(x.name)).filter(func(n): return not RefereeNames.NAMES.has(n))
	check(missing.is_empty(), "every country of the 2026/27 world has names %s" % [missing])
	var wrong := []
	for f in Teams.match_files():
		var file := String(f[0])
		var got := RefereeNames.of_spec(file + ":X")
		var title := String(f[1])
		var want := ""
		if file.begins_with("c26_w_"):
			if title.contains("Nations"):
				want = "EUROPE"
			else:
				for n in RefereeNames.NAMES:
					if title.begins_with(n) and n.length() > want.length():
						want = n
		if got != want and file.begins_with("c26_"):
			wrong.append([file, title, got, want])
	check(wrong.is_empty(), "each team list goes to its own country %s" % [wrong])
	var t := Referees.decode(OriginalBinary.file("master.dex"))
	var g := RefereeNames.named(t, "Germany")
	check(g.size() == t.size() and range(t.size()).all(func(i): return g[i].values == t[i].values and g[i].name != t[i].name), "their figures stay: %s" % [g.map(func(e): return e.name)])
	check(RefereeNames.named(t, "") == t, "no country, no change")
	if not C26World.countries().is_empty():
		var pack: Dictionary = C26World.pack_for("Germany")
		var c := C26Career.start(pack, String(pack.teams[0].id), 7)
		check(C26Referees.country_of(c, {"kind": "cup", "ref": ["UCL", 0, 0, 0]}) == "EUROPE" and C26Referees.country_of(c, {"kind": "league", "ref": [0, 0, 0]}) == "Germany", "a European tie has Europe's referees")
		c.referees = {C26Referees.name_of(2): [5, 6, 1]}
		C26Referees.local_names(c)
		check(c.referees == {C26Referees.name_of(2, "Germany"): [5, 6, 1]}, "an older career's counts pass to the local name %s" % [c.referees])
	for two in [true, false]:
		var m := GoalSimulation.new()
		var f := MatchFlow.new()
		f.player2 = two
		f.start(m, 0)
		for i in 400:
			f.before_tick(m)
		check((f.state == MatchFlow.State.KICK_OFF and "PLAYER 2" in f.message) if two else (f.state != MatchFlow.State.KICK_OFF and not "PLAYER 2" in f.message),
			"%s: %s" % ["player 2 is told to kick off" if two else "the computer kicks off by itself", f.message])
	print("REFEREES: %d checks, %d failures" % [checks, failures])
	quit(mini(failures, 1))
