extends SceneTree
## Line-ups as the game picks them (BestLineup): for a nation or any team, its tactic and eleven with
## positions, to spot players out of their line (owner, 18 Dec: Konsa, a defender, up front).
##   godot --headless --path game --script res://tests/lineup_probe.gd -- [England Scotland ...]
func _init() -> void:
	C26Bundled.import_if_needed()
	var want := Array(OS.get_cmdline_user_args())
	var out_of_line := 0
	var far := 0
	var n := 0
	for nat in Tournament.nations():
		var t: TeamFile.Team = OriginalAssets._copy_team(Teams.find(nat.spec))
		if not BestLineup.apply(t):
			continue
		n += 1
		var lines := BestLineup.lines_of(t.default_tactic)
		var row := []
		for p in t.lineup():
			if p.shirt == 1:
				row.append("G:%s(%s%d)" % [p.name, "GDMF"[p.position], PlayerRating.of(p)])
				continue
			var gap := absi(BestLineup.line_of(p) - int(lines[p.shirt - 2]))
			out_of_line += int(gap > 0)
			far += int(gap > 1)
			row.append("%d%s:%s(%s%d)%s" % [p.shirt, "DMF"[int(lines[p.shirt - 2])], p.name, "GDMF"[p.position], PlayerRating.of(p), "*" if gap else ""])
		if nat.name in want:
			print(nat.name, " ", TeamFile.TACTICS[t.default_tactic], " ", row)
	print("LINE-UPS: %d nations, %d starters out of their line, %d two lines out" % [n, out_of_line, far])
	quit()
