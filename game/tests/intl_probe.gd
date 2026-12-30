extends SceneTree
## The International section's tournaments (Tournament): a World Finals and a European Finals
## played through on quick results. Prints "INTL PROBE: n checks, m failures".
var checks := 0
var failures := 0
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)
## The Nations Series (owner, 23 Dec): 8 played through, their groups, ties, extra time and moves.
func _nations() -> void:
	var names := Tournament.nations().map(func(n): return n.name)
	var all := []
	for g in Tournament.NATIONS_GROUPS:
		all += g[1]
	check(all.size() == 54 and all.all(func(n): return n in names), "the 54 nations are in the lists")
	var et := 0
	var champions := {}
	for s in 8:
		var t := Tournament.create("nations", "", s + 1)
		if s == 0:
			for g in t.groups.size():
				var seen := {}
				for f in t.fixtures:
					if int(f.group) == g:
						check(f.home in t.groups[g] and f.away in t.groups[g], "a match in its own group")
						seen["%d-%d" % [f.home, f.away]] = true
				check(seen.size() == t.groups[g].size() * (t.groups[g].size() - 1), "group %s: everyone home and away" % t.group_name(g))
			for md in range(1, 7):
				var day := {}
				for f in t.fixtures.filter(func(f): return int(f.md) == md):
					check(not day.has(f.home) and not day.has(f.away), "nobody plays twice on matchday %d" % md)
					day[f.home] = true
					day[f.away] = true
		var rng := RandomNumberGenerator.new()
		rng.seed = s + 100
		while t.next_index() >= 0:
			var i := t.next_index()
			var r := t.quick(i, rng)
			var agg := t.carried(i)
			var level: bool = int(r.ft[0]) + int(agg[0]) == int(r.ft[1]) + int(agg[1])
			check(bool(r.et) == (t.is_knockout(i) and level), "extra time only when the tie is level")
			et += int(bool(r.et) and t.fixtures[i].has("first"))
			t.record(i, int(r.hg), int(r.ag), bool(r.et), r.pens, {}, r.ft)
			if i == 160:
				var back := Tournament.from_dict(JSON.parse_string(JSON.stringify(t.to_dict())))
				check(JSON.stringify(back.to_dict()) == JSON.stringify(t.to_dict()), "saved and loaded between the legs")
				t = back
		check(t.completed() and t.fixtures.size() == 184, "184 matches (%d)" % t.fixtures.size())
		champions[t.team_name(t.champion())] = true
		check(Tournament.league_of(t._group_of(t.champion())) == 0, "a League A champion")
		for stage in [["qf", 4], ["po", 8]]:
			var ties := t.fixtures.filter(func(f): return f.stage == stage[0] and int(f.leg) == 2)
			check(ties.size() == stage[1], "%d ties" % stage[1])
			for f in ties:
				check(t._group_of(f.home) != t._group_of(f.away), "no tie inside a group")
				var one: Dictionary = t.fixtures.filter(func(x): return x.stage == f.stage and x.slot == f.slot and int(x.leg) == 1)[0]
				check(one.home == f.away and one.away == f.home and f.first == [one.ag, one.hg], "the grounds change, the goals carry")
		# Next time: three leagues of 18 and no League D, which is what UEFA has announced from 2028/29.
		var next := [0, 0, 0, 0]
		for ti in t.teams.size():
			check(t.move_of(ti) != 9 and t.move_text(ti) != "", "everyone knows where they play next")
			next[Tournament.league_of(t._group_of(ti)) - t.move_of(ti)] += 1
		check(next == [18, 18, 18, 0], "the leagues after the moves %s" % [next])
		if s == 0:
			print("  nations: leagues next time ", next, ", champions ", t.team_name(t.champion()))
	check(et > 3 and champions.size() > 2, "second legs into extra time (%d), %d different champions" % [et, champions.size()])
	# Level on points: the teams' own matches first.
	var t := Tournament.create("nations", "", 1)
	for f in t.fixtures:
		f.played = true
	var a: Array = t.groups[0]
	for f in t.fixtures.filter(func(f): return int(f.group) == 0):
		if f.home == a[1] and f.away == a[0]:
			f.hg = 1            # Italy beat France at home, France win big elsewhere
		elif f.home == a[0] and f.away == a[2]:
			f.hg = 5
		elif f.home == a[1] and f.away == a[3]:
			f.ag = 1
	var tb := t.group_table(0)
	var fr := tb.map(func(r): return r.name).find("France")
	var it := tb.map(func(r): return r.name).find("Italy")
	if tb[fr].pts == tb[it].pts:
		check(it < fr, "Italy above France: they won the match between them")
	else:
		check(false, "France and Italy should be level (%d, %d)" % [tb[fr].pts, tb[it].pts])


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
	_nations()
	# Your nation: one outside the field takes the place of its confederation's weakest.
	var sm: Array = Tournament.nations().filter(func(n): return n.name == "San Marino")
	if not sm.is_empty():
		var e := Tournament.create("euro", sm[0].spec, 4)
		check(e.teams.any(func(x): return x.spec == sm[0].spec and bool(x.human)) and e.teams.size() == 24, "San Marino put into the European Finals as the human team")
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
