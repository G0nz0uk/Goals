extends SceneTree
## Plays a whole First Division season, or a World Finals or European Finals, match by match in the match engine, computer v computer (owner,
## 22 Dec). Both sides at SEMI-PRO, tiring and substitutes on; league matches start fresh; a tournament keeps its injuries and bans.
##   godot --headless --path game --script res://tests/season_play.gd -- league <part> <parts> <seed> <length 0-4>
##   ... -- world|euro <seed> <length>
var flow


func play(seed: int, length: int, extra: int) -> Dictionary:
	var at := int(MatchFlow.speeds()[2])
	OriginalAssets.side_speed = [at, at]
	return MatchRunner.play(seed, length, extra, [0, 0], MatchFlow.TIRING_STRONGER, Callable(), [], func(_m, f): flow = f, true)


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	MatchRunner.tired_effects = true
	if a[0] == "league":
		league(int(a[1]), int(a[2]), int(a[3]), int(a[4]))
	else:
		cup(a[0], int(a[1]), int(a[2]))
	quit()


func league(part: int, parts: int, seed: int, length: int) -> void:
	var file := "c26_first_division.tms"
	var teams := Teams.load_file(file)
	var n := 0
	for i in teams.size():
		for j in teams.size():
			if i == j:
				continue
			n += 1
			if n % parts != part:
				continue
			OriginalAssets.select_teams(file + ":" + teams[i].name, file + ":" + teams[j].name)
			var r := play(hash([seed, i, j]) & 0xfffff, length, 0)
			print("RESULT " + JSON.stringify({"h": teams[i].name, "a": teams[j].name, "s": r.score, "done": r.finished, "goals": r.goals}))


func cup(kind: String, seed: int, length: int) -> void:
	var t := Tournament.create(kind, "", seed)
	while t.next_index() >= 0:
		var i := t.next_index()
		var f: Dictionary = t.fixtures[i]
		OriginalAssets.select_teams(t.teams[f.home].spec, t.teams[f.away].spec)
		for side in 2:
			var why := t.unavailable(int(f.home) if side == 0 else int(f.away))
			OriginalAssets.unavailable[side] = why
			if not why.is_empty():
				BestLineup.leave_out(OriginalAssets.match_team_copy(side), why)
		var r := play(hash([seed, i]) & 0xfffff, length, 2 if t.is_knockout(i) else 0)
		var p: Array = r.shootout if r.shootout is Array else []
		var g := [int(r.score[0]), int(r.score[1])]
		if p.size() == 2 and p[0] + p[1] > 0:
			g = [g[0] - p[0], g[1] - p[1]]
		else:
			p = []
		var stage := t.stage_name(i)
		t.record(i, g[0], g[1], flow.half >= 3, p, MatchDetails.from_flow(flow, false))
		print("MATCH %s: %s%s" % [stage, t.last_result, "" if r.finished else " NOT FINISHED"])
	for g in t.groups.size():
		print("GROUP %s: %s" % [Tournament.GROUP_LETTERS[g], ", ".join(t.group_table(g).map(func(e): return str(e)))])
	print("CHAMPIONS ", kind, " ", t.team_name(t.champion()))
