class_name C26Qualifying
extends RefCounted
## v2 (owner, 23 Dec: qualifying "goes first because an international manager needs enough matches"): Europe's qualifying for the
## career's European Finals and World Cups, played on the international breaks by C26Nations. After UEFA's rules for Euro 2028:
##  - 54 teams in 12 groups, 6 of five and 6 of four, in pots by the Nations Series's standing. The groups of five begin in March, the
##    others in September. The Nations Series's quarter-final winners go into groups of four; a group of five takes at most one team
##    that plays a tie in March, and it rests then (FIVE's team 0).
##  - European Finals: the 12 winners and the 8 best runners-up (without their matches against a fifth team) are through; up to 2 hosts who
##    aren't take 2 of the last 4 places; the others go in the play-offs, for the other runners-up and the best of the Nations Series.
##  - World Finals (as for 2026): the 12 winners; 16 play off for 4 more. A European host who misses out takes one of those (v2's own).
## The world's other continents have no qualifying matches: who goes is drawn around their strength (world_field), v2's own.
##
## The tournament is a Tournament of kind "qual"; its extra: {target: "euro"|"world", year, rank: [team, best first], through: [team]}.

const FIVE := "14 23 21 34 10 43 30 42 04 31 03 24 12 40 02 41 13 20 01 32"   # two a matchday, ten matchdays
const FOUR := "12 30 20 31 23 01 02 13 32 10 21 03"                             # two a matchday, from the fifth
const HOSTS := {2028: ["England", "Scotland", "Wales", "Rep. of Ireland"], 2030: ["Spain", "Portugal"], 2032: ["Italy", "Turkey"]}
const WORLD_HOSTS := {2030: ["Morocco", "Argentina", "Uruguay", "Paraguay"], 2034: ["Saudi Arabia"]}
const HOST_PLACES := 2


static func kind_of(year: int) -> String:
	return "euro" if year % 4 == 0 else "world"


## The draw for a year's tournament. nations: the Nations Series with its groups over (its ties decide who rests in March), null for
## none (a career from before): then names is the order to go by.
static func create(c: C26Career, year: int, nations: Tournament, names: Array) -> Tournament:
	var t := Tournament.new()
	t.kind = "qual"
	t.name = "%s %d QUALIFYING" % ["EUROPEAN FINALS" if kind_of(year) == "euro" else "WORLD FINALS", year]
	t.draw_seed = maxi(hash(["qualifying", str(c.rng.seed), year]) & 0x7fffffff, 1)
	var rank: Array
	var ties := []        # the quarter-finals: [team, team]
	var busy := {}
	if nations != null:
		t.teams = nations.teams.duplicate(true)
		rank = nations.ranking()
		for f in nations.fixtures:
			if String(f.stage) in ["qf", "po"] and int(f.leg) == 2:
				busy[int(f.home)] = true
				busy[int(f.away)] = true
				if String(f.stage) == "qf":
					ties.append([int(f.home), int(f.away)])
	else:
		var field := Tournament.default_field("nations")
		if field.size() < 54:
			return null
		for n in field:
			t.teams.append({"spec": n.spec, "name": n.name, "human": false, "conf": n.conf})
		rank = range(54)
		if not names.is_empty():
			rank.sort_custom(func(a, b): return names.find(t.team_name(a)) < names.find(t.team_name(b)))
	for x in t.teams:
		x.human = false
	var r := RandomNumberGenerator.new()
	r.seed = t.draw_seed
	var fours := [[], [], [], [], [], []]
	var fives := [[], [], [], [], [], []]
	# Pot 1: each quarter-final's winner to a four, its loser to a five: until March the tie's first team stands for the winner (settle()).
	var first: Array = rank.slice(0, 12)
	for k in ties.size():
		fours[k].append(ties[k][0])
		fives[k].append(ties[k][1])
		first.erase(ties[k][0])
		first.erase(ties[k][1])
	_deal(first, fours, fives, busy, 1, r)
	for pot in range(1, 4):
		_deal(rank.slice(pot * 12, pot * 12 + 12), fours, fives, busy, pot + 1, r)
	_deal(rank.slice(48), [], fives, busy, 5, r)
	t.groups = fives + fours
	for md in 10:
		for g in 12:
			var five := g < 6
			if not five and md < 4:
				continue
			var order := (FIVE if five else FOUR).split(" ")
			for k in 2:
				var p := order[(md if five else md - 4) * 2 + k]
				var f := Tournament._fixture(t.groups[g][int(p.substr(0, 1))], t.groups[g][int(p.substr(1, 1))], "group", g, -1)
				f.md = md + 1
				t.fixtures.append(f)
	t.extra = {"target": kind_of(year), "year": year, "rank": rank, "through": []}
	return t


## Deals a pot out until every group has `size` teams: those busy in March to the fours while there is room.
static func _deal(pot: Array, fours: Array, fives: Array, busy: Dictionary, size: int, r: RandomNumberGenerator) -> void:
	var left := pot.duplicate()
	for i in range(left.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var x = left[i]
		left[i] = left[j]
		left[j] = x
	left = left.filter(func(x): return busy.has(x)) + left.filter(func(x): return not busy.has(x))
	for g in fours + fives:
		if g.size() < size and not left.is_empty():
			g.append(left.pop_front())


## After March's ties: a quarter-final's second team won, so it changes places with the first.
static func settle(t: Tournament, nations: Tournament) -> void:
	for f in nations.fixtures:
		if String(f.stage) == "qf" and int(f.leg) == 2 and Tournament.winner_of(f) == int(f.away):
			var a := int(f.home)
			var b := int(f.away)
			var other := func(x): return b if int(x) == a else (a if int(x) == b else int(x))
			for g in t.groups.size():
				t.groups[g] = t.groups[g].map(other)
			for x in t.fixtures:
				x.home = other.call(x.home)
				x.away = other.call(x.away)


## The runners-up, best first, their matches against a fifth team left out (UEFA).
static func seconds(t: Tournament) -> Array:
	var rows := []
	for g in t.groups.size():
		var tb := t.group_table(g)
		var x: Dictionary = tb[1].duplicate()
		if tb.size() == 5:
			for f in t.fixtures:
				if String(f.stage) == "group" and int(f.group) == g and bool(f.played) and int(x.team) in [int(f.home), int(f.away)] and int(tb[4].team) in [int(f.home), int(f.away)]:
					var mine := int(f.hg if int(f.home) == int(x.team) else f.ag)
					var theirs := int(f.ag if int(f.home) == int(x.team) else f.hg)
					x.gf -= mine
					x.ga -= theirs
					x.pts -= 3 if mine > theirs else int(mine == theirs)
		rows.append(x)
	rows.sort_custom(Tournament._better)
	return rows.map(func(x): return int(x.team))


## The groups are over: who is through, and the play-offs' first matches.
static func close(t: Tournament) -> void:
	var euro := String(t.extra.target) == "euro"
	var through := range(t.groups.size()).map(func(g): return int(t.group_table(g)[0].team))
	var second := seconds(t)
	if euro:
		through.append_array(second.slice(0, 8))
	var rank: Array = t.extra.rank.map(func(x): return int(x))
	var hosts: Array = HOSTS.get(int(t.extra.year), [])
	var given := rank.filter(func(x): return t.team_name(x) in hosts and not x in through).slice(0, HOST_PLACES)
	through.append_array(given)
	t.extra.through = through
	var places := 4 - given.size()
	var size := 8 if euro and places == 4 else places * 4
	var pool := second.filter(func(x): return not x in through)
	for x in rank:   # the Nations Series's best who aren't through: v2 goes down its whole order, UEFA by its group winners
		if pool.size() < size and not x in pool and not x in through:
			pool.append(x)
	pool = pool.slice(0, size)
	if euro and places == 4:
		for leg in [1, 2]:
			for k in 4:
				var f := Tournament._fixture(pool[7 - k] if leg == 1 else pool[k], pool[k] if leg == 1 else pool[7 - k], "po", -1, k)
				f.leg = leg
				t.fixtures.append(f)
		return
	for k in places:   # a path: two semi-finals at the better team's ground, then a final
		t.fixtures.append(Tournament._fixture(pool[k], pool[size - 1 - k], "posf", -1, k * 2))
		t.fixtures.append(Tournament._fixture(pool[places * 2 - 1 - k], pool[places * 2 + k], "posf", -1, k * 2 + 1))


## The play-off finals once the semi-finals are over, then their winners go through. True when there is nothing more to play.
static func go_on(t: Tournament) -> bool:
	if t.next_index() >= 0:
		return false
	var last := String(t.fixtures[-1].stage)
	if last == "group":
		close(t)
		return false
	if last == "posf":
		var semis := t.fixtures.filter(func(f): return String(f.stage) == "posf")
		var r := RandomNumberGenerator.new()
		r.seed = hash([t.draw_seed, "finals"])
		for k in semis.size() / 2:
			var two := [Tournament.winner_of(semis[k * 2]), Tournament.winner_of(semis[k * 2 + 1])]
			if r.randf() < 0.5:   # whose ground is drawn
				two.reverse()
			t.fixtures.append(Tournament._fixture(two[0], two[1], "pofi", -1, k))
		return false
	for f in t.fixtures:
		if (String(f.stage) == "pofi" or (String(f.stage) == "po" and int(f.leg) == 2)) and not Tournament.winner_of(f) in t.extra.through:
			t.extra.through.append(Tournament.winner_of(f))
	return true


static func over(t: Tournament) -> bool:
	return t.extra.through.size() == (24 if String(t.extra.target) == "euro" else 16)


## The tournament's teams: the European Finals' 24, or the World Finals's 16 from Europe and 32 from the rest of the world.
static func field(c: C26Career, t: Tournament) -> Array:
	var names: Array = t.extra.through.map(func(x): return t.team_name(int(x)))
	return names if String(t.extra.target) == "euro" else names + world_field(c, int(t.extra.year))


## The rest of the world's 32: as many from each confederation as in 2026, the strong ones likelier than the others.
static func world_field(c: C26Career, year: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["world field", str(c.rng.seed), year])
	var many := {}
	for n in Tournament.default_field("world"):
		if n.conf != "UEFA":
			many[n.conf] = int(many.get(n.conf, 0)) + 1
	var out := []
	for conf in many:
		var pool := Tournament.eligible("world").filter(func(n): return n.conf == conf)
		pool.sort_custom(func(a, b): return League._strength(a.spec) > League._strength(b.spec))
		var luck := []
		for i in pool.size():
			var sure: bool = String(pool[i].name) in WORLD_HOSTS.get(year, [])
			luck.append([-1.0 if sure else i + r.randf() * float(many[conf]) * 0.9, String(pool[i].name)])
		luck.sort()
		out.append_array(luck.slice(0, many[conf]).map(func(x): return x[1]))
	return out.slice(0, 32)
