extends SceneTree
## The International section's tournaments (Tournament): a World Cup and a European Championship
## played through on quick results. Prints "INTL PROBE: n checks, m failures".
var checks := 0
var failures := 0
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)
func _init() -> void:
	C26Bundled.import_if_needed()
	for k in ["world", "euro"]:
		var t := Tournament.create(k, "", 7)
		check(t.teams.size() == Tournament.KINDS[k].teams, "%s: %d teams" % [k, t.teams.size()])
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var n := 0
		var missing := 0
		while t.next_index() >= 0 and n < 200:
			var i := t.next_index()
			var r := t.quick(i, rng)
			var out := [t.unavailable(int(t.fixtures[i].home)), t.unavailable(int(t.fixtures[i].away))]
			t.record(i, int(r.hg), int(r.ag), bool(r.et), r.pens, {}, r.ft)
			n += 1
			# 20 Dec: injured and banned men scored, were booked and won man of the match in quick results.
			var d: Dictionary = t.fixtures[i].details
			missing += out[0].size() + out[1].size()
			for e in d.goals + d.cards + ([d.motm] if d.motm.size() == 2 else []):
				check(not out[int(e[0])].has(String(e[1]).to_upper()), "%s: %s is out, so he isn't in the report" % [t.occasion(i), e[1]])
		check(t.completed() and t.champion() >= 0, "%s: played to a champion, %s (%d matches)" % [k, t.team_name(t.champion()), n])
		check(missing > 10, "%s: some were out (%d)" % [k, missing])
		var played := {"goals": [], "cards": [], "motm": [], "injuries": [[1, "A", true]]}
		check(League._ints(JSON.parse_string(JSON.stringify(played))) == played, "a match's injuries load back")
		print(k, " champion ", t.team_name(t.champion()), " in ", n, " matches")
	# Your nation: one outside the field takes the place of its confederation's weakest.
	var sm: Array = Tournament.nations().filter(func(n): return n.name == "San Marino")
	if not sm.is_empty():
		var e := Tournament.create("euro", sm[0].spec, 4)
		check(e.teams.any(func(x): return x.spec == sm[0].spec and bool(x.human)) and e.teams.size() == 24, "San Marino put into the Euros as the human team")
		check(e.groups.size() == 6 and e.groups.all(func(g): return g.size() == 4), "six groups of four")
		var first := e.fixtures.filter(func(f): return f.stage == "group").size()
		check(first == 36, "36 group matches (%d)" % first)
		# Saving keeps everything.
		Tournament.CURRENT = "user://intl_probe.json"
		var rng := RandomNumberGenerator.new()
		rng.seed = 1
		for k in 40:
			var i := e.next_index()
			var r := e.quick(i, rng)
			e.record(i, int(r.hg), int(r.ag), bool(r.et), r.pens, {}, r.ft)
		e.save()
		var back := Tournament.load_from()
		check(back != null and JSON.stringify(back.to_dict()) == JSON.stringify(e.to_dict()), "a tournament loads back the same")
		check(e.fixtures.filter(func(f): return f.stage == "r16").size() == 8, "the round of 16 is drawn after the groups")
		var same := 0
		for f in e.fixtures.filter(func(f): return f.stage == "r16"):
			if e._group_of(int(f.home)) == e._group_of(int(f.away)):
				same += 1
		check(same == 0, "no group's teams meet again in the round of 16")
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://intl_probe.json"))
	else:
		check(false, "San Marino among the nations")
	print("INTL PROBE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
