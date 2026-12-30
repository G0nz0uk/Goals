extends SceneTree
## Are International quick results believable? (owner, 18 Dec: "some smaller teams were beating
## higher ranked teams by quite a lot of goals".) Plays tournaments on quick results and prints,
## for each kind of result: goals a match, how often the stronger side wins, and how often a
## clearly weaker side wins by three or more. Stronger: the overall rating (PlayerRating).
##   godot --headless --path game --script res://tests/intl_scores_probe.gd -- [tournaments]
func _init() -> void:
	C26Bundled.import_if_needed()
	var a := OS.get_cmdline_user_args()
	var runs := int(a[0]) if a.size() > 0 else 6
	var ovr := {}
	for n in Tournament.nations():
		var t: TeamFile.Team = Teams.find(n.spec)
		ovr[n.spec] = PlayerRating.team_overall(t) if t else 0
	for k in ["world", "euro"]:
		var games := 0
		var goals := 0
		var clear := 0
		var strong := 0
		var draws := 0
		var shocks := []
		var champs := []
		for s in runs:
			var t := Tournament.create(k, "", s + 1)
			if s == 0:
				var by := t.teams.map(func(x): return [ovr[x.spec], x.name, OriginalQuickResult.rating(League._figures(x.spec))])
				by.sort_custom(func(x, y): return x[0] > y[0])
				print(k, " field: ", by.map(func(x): return "%s %d (%d k%d)" % [x[1], x[0], x[2].rating, x[2].keeper]))
			var rng := RandomNumberGenerator.new()
			rng.seed = s + 50
			while t.next_index() >= 0:
				var i := t.next_index()
				var r := t.quick(i, rng)
				t.record(i, int(r.hg), int(r.ag), bool(r.et), r.pens, {}, r.ft)
				var f: Dictionary = t.fixtures[i]
				var gap := int(ovr[t.teams[f.home].spec]) - int(ovr[t.teams[f.away].spec])
				var diff := int(r.hg) - int(r.ag)
				games += 1
				goals += int(r.hg) + int(r.ag)
				if absi(gap) >= 5:
					clear += 1
					if diff == 0:
						draws += 1
					elif (diff > 0) == (gap > 0):
						strong += 1
					elif absi(diff) >= 3:
						shocks.append("%s %d-%d %s" % [t.team_name(f.home), r.hg, r.ag, t.team_name(f.away)])
			champs.append(t.team_name(t.champion()))
		print("INTL SCORES %s: %.2f goals a match; %d matches 5+ overall apart: stronger won %d%%, drew %d%%; weaker won by 3+ %d times in %d tournaments %s; champions %s" % [
			k, float(goals) / games, clear, roundi(100.0 * strong / maxi(clear, 1)), roundi(100.0 * draws / maxi(clear, 1)), shocks.size(), runs, shocks.slice(0, 6), champs])
	quit()
