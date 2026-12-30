extends SceneTree
## The owner's list of 22 Dec: own goals from slides that missed, own goals in the players' stats, ratings in a thrashing, the home
## team first, the under 21s, the assistant and tactics changed during a match.
##   godot --headless --path game --script res://tests/youth_assistant_probe.gd

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)


func _init() -> void:
	TacticList.PATH = "user://no_tactics_here.json"   # not the player's own (28 Dec: one of those made a fifth)
	var packs := C26Pack.installed()
	if packs.is_empty():
		print("YOUTH AND ASSISTANT: skipped (needs the disks and a career pack)")
		quit()
		return
	var c := C26Career.start(C26Pack.load_pack(packs.keys()[0]), "", 7)
	c.club = String(c.season.s.divisions[0].teams[3])
	_match(c)
	_new_tactics()
	_stats(c)
	_youth(c)
	print("YOUTH AND ASSISTANT: %d checks, %d failures" % [checks, failures])
	quit()


func _match(c: C26Career) -> void:
	var squads := C26Market.all_squads(c)
	var ids: Array = c.season.s.divisions[0].teams
	OriginalAssets.select_teams("c26:" + ids[0], "c26:" + ids[1])
	OriginalAssets.match_team = [C26Squads.team_for(ids[0], c.name_of(ids[0]), squads), C26Squads.team_for(ids[1], c.name_of(ids[1]), squads)]
	# A slide that misses isn't a touch, whatever a slide touched before.
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	var f := MatchFlow.new(0)
	for side in 2:
		f.squads[side] = OriginalAssets.side_team(side).players.duplicate()
		f.on_pitch[side] = OriginalAssets.side_team(side).lineup().duplicate()
		f.player_names[side] = f.on_pitch[side].map(func(p): return String(p.name).to_upper())
	f.start(m, 0)
	m.has_ball = false
	m.trapped = false
	m.opponents.owner = 9
	m.v2_slide.movement = m.players[3]
	m.v2_slide.aerial.active = true
	m.v2_slide.aerial.last_contact = true
	m.v2_slide.aerial.events = []
	f._track_toucher(m)
	check(f.last_toucher == [1, 9], "a slide that misses isn't the last touch: %s" % [f.last_toucher])
	m.v2_slide.aerial.events = ["contact"]
	f._track_toucher(m)
	check(f.last_toucher == [0, 4], "one that touches the ball is: %s" % [f.last_toucher])
	m.v2_slide.aerial.active = false
	m.v2_ai_slide.enabled = true
	m.v2_ai_slide.hit = 5
	m.v2_ai_slide.hit_frame = m.frame
	m.opponents.owner = -1
	f._track_toucher(m)
	check(f.last_toucher == [1, 5], "the computer's slide on the ball counts: %s" % [f.last_toucher])
	# The home team first.
	OriginalAssets.single_swapped = true
	f.first = OriginalAssets.first_side()
	f.score = [0, 5]
	f._start_walk_out(m)
	check(f.first == 1 and f.message == "%s V %s" % [f.names[1], f.names[0]], "away from home, the home side is named first: %s" % f.message)
	OriginalAssets.single_swapped = false
	check(OriginalAssets.first_side() == 0, "at home, side 0 is first")
	# Tactics: every one keeps ten men in ten places, each in his own line where the numbers allow.
	for ti in TacticList.count():
		var roles := TacticList.role_lists(ti)
		check(roles.size() == 10, "%s has ten roles" % TacticList.name_of(ti))
		var lines := BestLineup.lines_of(ti)
		check(Assistant.seated(roles, ti, lines.map(func(l): return l + 1)) == roles, "%s: men already in their lines keep their places" % TacticList.name_of(ti))
		var turned := lines.duplicate()
		turned.reverse()
		var got := Assistant.seated(roles, ti, turned.map(func(l): return l + 1))
		var used := {}
		for slot in 10:
			for r in 10:
				if got[slot].slice(0, 24) == roles[r].slice(0, 24) and got[slot].slice(144) == roles[r].slice(144):
					used[r] = true
					check(int(lines[r]) == int(turned[slot]), "%s: slot %d keeps his line" % [TacticList.name_of(ti), slot + 1])
		check(used.size() == 10, "%s: all ten places taken" % TacticList.name_of(ti))
		var cv := Assistant.cover(ti)
		check(float(cv.centre) > 0.0 and float(cv.wings) > 0.0, "%s covers the middle and the wings: %s" % [TacticList.name_of(ti), cv])
	# His advice.
	var a := Assistant.before(OriginalAssets.side_team(0), OriginalAssets.side_team(1))
	check(int(a.tactic) >= 0 and int(a.tactic) < TacticList.count() and a.lines.size() >= 3, "advice before the match")
	print("  ", "\n  ".join(a.lines))
	for d in [[0, 0], [0, 1], [0, 5], [3, 0]]:
		f.score = d
		f.heat.attacks[1] = [100.0, 600.0, 100.0]
		var h := Assistant.half_time(f, 0, 2)
		check(String(h.lines[0]).contains("75% THROUGH THE MIDDLE"), "where they came from: %s" % h.lines[0])
		print("  at %s: %s" % [d, " / ".join(h.lines.slice(1))])
	f.substitutions = true
	f._init_discipline(m)
	f.discipline.speeds[0][9] = 140
	var s := Assistant.subs(f, 0)
	check(s.size() >= 1 and int(s[0].slot) == 9 and s[0].on in f.bench(0) and int(s[0].on.position) == int(s[0].off.position), "the hurt man comes off for one of his position")
	# The computer's play with a tactic changed at half time goes on (MatchView._set_tactic).
	# Ratings: a thrashing.
	var usual := MatchRating.of(1, {"result": -1, "against": 5, "margin": 0})
	check(is_equal_approx(usual - MatchRating.of(1, {"result": -1, "against": 5, "margin": -5}), 1.0), "a point off for 5-0")
	check(MatchRating.of(1, {"result": 1, "margin": 5}) == MatchRating.of(1, {"result": 1, "margin": 1}), "nothing off for the winners")
	# Fewer injuries from fouls.
	var hurt := [0, 0]
	for k in 2:
		var sh := OriginalShooting.new()
		for i in 3000:
			var ev := OriginalFoulEvent.new()
			ev.random = sh
			ev.injury_scale = [1, MatchFlow.FEWER_INJURIES][k]
			ev.discipline = {"direction": 0, "denominator": 100}
			ev.aerial_skill = 75
			ev.victim_resilience = 75
			ev.mode = "injury_check"
			ev.victim_side = 1
			ev.step()
			hurt[k] += ev.minor_injuries + ev.serious_injuries
	print("  injuries in 3,000 fouls from behind: %d original, %d fewer" % hurt)
	check(hurt[1] * 5 < hurt[0] and hurt[1] * 8 > hurt[0], "about a sixth of the injuries")


## v2's own tactics (22 Dec, TacticList).
func _new_tactics() -> void:
	for ti in TacticList.count():
		var lines := BestLineup.lines_of(ti)
		check(TacticList.counts(ti) == [lines.count(0), lines.count(1), lines.count(2)], "%s: as many in each line as its name says: %s" % [TacticList.name_of(ti), lines])
		check(TacticList.roles(ti).all(func(r): return r.size() == 152 and Array(r).all(func(p): return p.x >= 0 and p.x <= 912 and p.y >= 0 and p.y <= 1392)), "%s: everyone on the pitch" % TacticList.name_of(ti))
	var y := func(ti: int, r: int, from: int, to: int) -> float:
		return Array(TacticList.roles(ti)[r]).slice(from, to).reduce(func(t, p): return t + p.y, 0.0) / (to - from)
	var x := func(ti: int, r: int) -> float:
		return Array(TacticList.roles(ti)[r]).slice(0, 24).reduce(func(t, p): return t + p.x, 0.0) / 24.0
	var last := -INF
	for r in [0, 1, 3, 4]:
		last = maxf(last, y.call(4, r, 12, 24))
	check(y.call(4, 2, 12, 24) > last + 40.0 and absf(x.call(4, 2) - 456.0) < 40.0, "the sweeper is behind the back four, in the middle")
	check(x.call(5, 6) > x.call(2, 6) + 60.0 and x.call(5, 8) < x.call(2, 8) - 60.0 and y.call(5, 6, 0, 12) < y.call(2, 6, 0, 12) - 90.0, "the wingers are wider and further up")
	check(y.call(6, 6, 0, 12) < y.call(2, 6, 0, 12) - 90.0 and x.call(6, 6) > x.call(2, 6) and y.call(6, 6, 12, 24) == y.call(2, 6, 12, 24), "the wingers go up with the forwards and come back")
	var t: TeamFile.Team = OriginalAssets._copy_team(OriginalAssets.side_team(0))
	t.default_tactic = 5
	BestLineup.reseat(t)
	check(t.lineup().size() == 11, "a team set to one has its eleven")
	var list: Array[TeamFile.Team] = [t]
	check(TeamFile.decode(TeamFile.encode(list))[0].default_tactic == 5, "the tactic goes to the other computer in a LAN game")
	var was = Settings.get_value("match", "new_tactics")
	Settings.cfg().set_value("match", "new_tactics", true)
	var seen := {}
	var at := 2
	for i in TacticList.count():
		at = TacticList.next(at, 1)
		seen[at] = true
	check(seen.size() == TacticList.count(), "all of them can be reached")
	Settings.cfg().set_value("match", "new_tactics", false)
	check(TacticList.choices().size() == 4 and TacticList.next(5, 1) < 4 and TacticList.next(3, 1) < 4, "the option off: the original's four")
	Settings.cfg().set_value("match", "new_tactics", was)
	BestLineup.apply(t)
	check(t.default_tactic < 4, "the computer's teams keep to the original's")


func _stats(c: C26Career) -> void:
	while c.pending().is_empty():
		c.advance()
	var m := c.pending()
	var home: bool = m.home == c.club
	var side := 0 if home else 1
	var sq: Array = C26Market.squad(c, c.club).players
	var who := String(sq[4].name)
	m.ratings = [[side, who.to_upper(), 55, 0, 0, 5, 1, 1, 1]]
	m.goals = [[1 - side, who.to_upper(), 30, 0, true, false]]
	m.scorers = []
	m.cards = []
	m.injuries = []
	c.record_player(m, 0 if home else 1, 1 if home else 0)
	var fig := C26Stats.club_players(c, c.club).filter(func(x): return x.name == who)
	check(fig.size() == 1 and int(fig[0].own) == 1 and int(fig[0].goals) == 0, "his own goal is in his stats")
	check(C26Stats.season_text(c, C26Stats.seasons(c, c.club, who)[0]).contains("1 OWN GOAL"), "and in his seasons")
	# A career saved before they were counted.
	var d: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	for key in d.season.pstats:
		d.season.pstats[key].erase("o")
	var old := C26Career.from_dict(d)
	fig = C26Stats.club_players(old, old.club).filter(func(x): return x.name == who)
	check(fig.size() == 1 and int(fig[0].own) == 1, "counted from the results in an older career")
	var again := C26Career.from_dict(JSON.parse_string(JSON.stringify(old.to_dict())))
	fig = C26Stats.club_players(again, again.club).filter(func(x): return x.name == who)
	check(int(fig[0].own) == 1, "and only once")


func _youth(c: C26Career) -> void:
	c.injuries.erase(c.club)
	c.suspensions.erase(c.club)
	var before: int = C26Market.squad(c, c.club).players.size()
	check(C26Youth.call_up(c).is_empty(), "nobody comes up while enough are fit")
	var out := {}
	for p in C26Market.squad(c, c.club).players:
		if int(p.position) == 0 or out.size() < before - 6:
			out[String(p.name)] = 3
	c.injuries[c.club] = out
	var names := C26Youth.call_up(c)
	var sq: Array = C26Market.squad(c, c.club).players
	var fit := sq.filter(func(p): return not out.has(String(p.name)))
	print("  %d of %d hurt: up came %s" % [out.size(), before, ", ".join(C26Youth.called(c).map(func(p): return "%s %s %d (%d)" % [p.name, TeamFile.POSITIONS[int(p.position)], PlayerRating.of_dict(p), C26Ages.age(p)]))])
	check(fit.size() == C26Youth.ENOUGH and fit.any(func(p): return int(p.position) == 0), "fourteen fit, a goalkeeper among them: %d" % fit.size())
	check(C26Youth.call_up(c).is_empty(), "and no more than that")
	var xi: Array = C26Market.match_squad(c, c.club).players.filter(func(p): return int(p.shirt) >= 1 and int(p.shirt) <= 11)
	check(xi.size() == 11 and not xi.any(func(p): return out.has(String(p.name))), "nobody hurt has to play")
	check(xi.filter(func(p): return int(p.position) == 0).size() == 1, "one goalkeeper plays")
	check(not C26Deals.toggle_list(c, sq.find(C26Youth.called(c)[0]), false).ok, "he can't be sold before he's kept")
	check(C26Youth.keep(c, _at(c, names[0])).ok and not C26Youth.is_youth(C26Market.squad(c, c.club).players[_at(c, names[0])]), "one kept for good")
	check(C26Youth.send_back(c, _at(c, names[1])).ok and _at(c, names[1]) < 0 and c.youth.size() == 1, "one sent back")
	var back := C26Youth.call_up(c)
	check(back == [names[1]], "he's the first back: %s" % [back])
	var saved := C26Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(C26Youth.called(saved).size() == C26Youth.called(c).size(), "kept in the save")
	C26Youth.season_end(c)
	check(C26Youth.called(c).is_empty() and _at(c, names[0]) >= 0, "the others go at the season's end, he stays")
	check(C26Market.squad(c, c.club).players.size() == before + 1, "the squad is one bigger")


func _at(c: C26Career, name: String) -> int:
	var players: Array = C26Market.squad(c, c.club).players
	for i in players.size():
		if String(players[i].name) == name:
			return i
	return -1
