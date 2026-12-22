extends SceneTree
## 22 Dec: the computer rests its tired players, the ratings carry everyone's energy, a career's tiredness lasts into the next match and
## goes sooner in the top division, and the names on the fans' scarves. godot --headless --path game --script res://tests/tired_probe.gd

const AmigaMatchScreen := preload("res://scripts/ui/amiga/match_screen.gd")
const V2Crowd := preload("res://scripts/match/v2_crowd.gd")

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("ok    " if ok else "FAIL  ") + what)


func _init() -> void:
	for x in [["Bayern", "BAYERN"], ["Tottenham Hotspur", "TOTTENHAM"], ["Manchester United", "MAN UTD"], ["Manchester City", "MAN CITY"], ["Crystal Palace", "PALACE"],
			["Wolverhampton Wanderers", "WOLVES"], ["Borussia Dortmund", "DORTMUND"], ["Middlesbrough", "MFC"], ["Newcastle United", "NEWCASTLE"]]:
		check(V2Crowd.scarf_name(x[0]) == x[1], "a scarf for %s says %s" % [x[0], V2Crowd.scarf_name(x[0])])
	var seen := {}
	for i in 300:
		var on: Array = AmigaMatchScreen.pitch_of("random")
		seen[on[0]] = true
		seen[on[1]] = true
	check(seen.size() == AmigaMatchScreen.SURFACES.size() + 2 and AmigaMatchScreen.pitch_of("evening") == ["norm", true] and AmigaMatchScreen.pitch_of("wet") == ["wet", false], "the pitches RANDOM and EVENING give")
	var strong := "c26_w_germany_1.tms:Bayern"
	var weak := "c26_isthmian_league.tms:Aveley"
	if OriginalAssets._find_team(strong) == null or OriginalAssets._find_team(weak) == null:
		print("TIRED: no 2026/27 teams, the rest skipped")
		quit(mini(failures, 1))
		return
	MatchRunner.tired_effects = true
	OriginalAssets.select_teams(strong, weak)
	var subs := []
	var spent := 0
	for seed in [3, 4, 5, 6]:
		var r := MatchRunner.play(seed, 1, 0, [0, 0], MatchFlow.TIRING_STRONGER, Callable(), [], Callable(), true)
		subs.append(r.subs.filter(func(s): return int(s[0]) == 1).size())
		spent += r.energy[1].filter(func(e): return e < 0.62).size()
		check(r.ratings.all(func(e): return e.has("energy")), "everyone's energy is in the ratings, %d players" % r.ratings.size())
	check(subs.all(func(n): return n >= 2), "a tired side makes its changes in every match: %s; worn out at the end %d of 44" % [subs, spent])
	MatchRunner.start_energy = [{}, {}]
	for p in OriginalAssets.side_team(1).lineup():
		MatchRunner.start_energy[1][String(p.name).to_upper()] = 0.7
	var first := []
	MatchRunner.play(3, 0, 0, [0, 0], MatchFlow.TIRING_STRONGER, Callable(), [], func(_m, f):
		if first.is_empty() and f.state == MatchFlow.State.PLAY:
			first.append([f.condition(0, 5).energy, f.condition(1, 5).energy]))
	MatchRunner.start_energy = [{}, {}]
	check(first.size() == 1 and first[0][0] > 0.98 and first[0][1] < 0.75, "players start as tired as they were left: %s" % [first])
	var ids := C26Pack.installed().keys()
	if not ids.is_empty():
		_career(C26Pack.load_pack(ids[0]))
	print("TIRED: %d checks, %d failures" % [checks, failures])
	quit(mini(failures, 1))


func _career(pack: Dictionary) -> void:
	var top := C26Career.start(pack, "tottenham_hotspur", 7)
	var low := C26Career.start(pack, String(top.season.s.divisions[3].teams[0]), 7)
	check(C26Fitness.rest_days(top, top.club) == C26Fitness.REST_TOP and C26Fitness.rest_days(low, low.club) > 5.0, "a top club's players need %.1f days, a League Two club's %.1f" % [C26Fitness.rest_days(top, top.club), C26Fitness.rest_days(low, low.club)])
	var after := []
	for c in [top, low]:
		c.season.s.day = 3
		var p: Dictionary = C26Market.squad(c, c.club).players.filter(func(q): return int(q.shirt) == 9)[0]
		var name := String(p.name).to_upper()
		C26Fitness.after(c, {"kind": "league", "ref": [0, 0, 0], "home": c.club, "away": "x", "energy": [[0, name, 0.6]]}, [[], []])
		check(absf(C26Fitness.energy(c, c.club, p) - 0.6) < 0.01, "%s: worn out on the day" % name)
		c.season.s.day = 4   # the Tuesday after
		var tuesday := C26Fitness.energy(c, c.club, p)
		var back := C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
		check(absf(C26Fitness.energy(back, c.club, p) - tuesday) < 0.001, "kept in the save")
		c.season.s.day = 5   # the Saturday
		after.append([tuesday, C26Fitness.energy(c, c.club, p)])
		c.season.s.label = "next"
		check(C26Fitness.energy(c, c.club, p) == 1.0, "a new season starts fresh")
	check(after[0][0] > 0.99 and after[1][0] < 0.85 and after[1][0] > 0.65 and after[1][1] > 0.99, "three days on, top division %.2f, League Two %.2f; the Saturday %.2f" % [after[0][0], after[1][0], after[1][1]])
