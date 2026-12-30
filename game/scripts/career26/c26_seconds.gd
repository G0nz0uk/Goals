class_name C26Seconds
extends RefCounted
## v2: clubs' second teams in the leagues abroad (20 Dec: AZ Alkmaar's under-21s went up into the Netherlands 1, and the world file
## has some players both in the first team and in the second). A second team never plays in its first team's division or above it,
## nor above the highest level it may in its country, nor in the national cup (C26Season._make_cup), and a player in both belongs to the first team. The levels are as in the
## real leagues as far as I know (unverified).

const SIDES := {"AZ Allwayr U21": ["North Holland Red", 2], "Aran U21": ["Amsterdam Red", 2], "PST U21": ["Brabant Stripes", 2], "Dom City Red U21": ["Dom City Red", 2],
	"Neckar Blue II": ["Neckar Blue", 3], "Swabia White II": ["Swabia White", 3], "Casta Fortuna": ["Vigo Sky", 2], "Real Sofiedon B": ["San Sebastian Blue", 2],
	"Atletico Allanese": ["Allanese", 2], "Turin White NG": ["Turin White", 2], "Bergamo Blue U23": ["Bergamo Blue", 2], "Milano Blue U23": ["Milano Blue", 2], "Balan Fukury": ["Milano Red", 2],
	"Lisbon Red B": ["Lisbon Red", 2], "Northern Dragons B": ["Northern Dragons", 2], "Lisbon Green B": ["Lisbon Green", 2]}
const LEAST := 18   # the second team keeps this many players


## The squads with each player once: squads (club id -> squad), others: where the first teams may be as well.
static func tidy(pack: Dictionary, squads: Dictionary, others := {}) -> Dictionary:
	var ids := {}
	for t in pack.teams:
		ids[String(t.name)] = t.id
	var out := squads
	for name in SIDES:
		var id = ids.get(name, "")
		var first = ids.get(SIDES[name][0], "")
		var above: Dictionary = squads.get(first, others.get(first, {}))
		if not squads.has(id) or above.is_empty():
			continue
		var theirs := {}
		for p in above.players:
			theirs[String(p.name)] = true
		if not squads[id].players.any(func(p): return theirs.has(String(p.name))):
			continue
		if out == squads:
			out = squads.duplicate()
		var sq: Dictionary = squads[id].duplicate(true)
		for p in sq.players.filter(func(q): return theirs.has(String(q.name))):
			if sq.players.size() > LEAST and (int(p.position) != 0 or sq.players.filter(func(q): return int(q.position) == 0).size() > 1):
				sq.players.erase(p)
				C26Market._fill_gap(sq, p)
		out[id] = sq
	return out


## Two men of one name at a club (the world file has 13 pairs, "A.PETTINIAN" twice at one club): injuries, bans, goals and
## contracts go by the name, so a ban for one kept both out. The second becomes "A.SMITH II".
static func tell_apart(sq: Dictionary) -> void:
	var seen := {}
	for p in sq.get("players", []):
		var name := String(p.name)
		var n := 2
		while seen.has(name):
			name = "%s %s" % [String(p.name), "I".repeat(n)]
			n += 1
		if name != String(p.name):
			p.name = name
		seen[name] = true


## A division's promoted and relegated clubs put right before the season ends (C26Career.next_season, from the top division
## down): order: its table; up, down: changed here; finals: the divisions above, done already.
static func settle(c: C26Career, di: int, order: Array, up: Array, down: Array, finals: Array) -> void:
	var divs: Array = c.season.s.divisions
	var tier := int(divs[di].tier)
	var next := {}   # first team's name -> its level next season
	for k in finals.size():
		for id in divs[k].teams:
			next[String(c.clubs[id].name)] = int(divs[k].tier) - int(id in finals[k].up) + int(id in finals[k].down)
	var highest := func(id: String) -> int:
		var side: Array = SIDES.get(String(c.clubs[id].name), [])
		return 1 if side.is_empty() else maxi(int(side[1]), int(next.get(side[0], 0)) + 1)
	for i in up.size():
		if tier - 1 >= highest.call(up[i]):
			continue
		for id in order:
			if not id in up and not id in down and tier - 1 >= highest.call(id):
				up[i] = id
				break
	# The first team comes down to this division: the second goes down in place of the best of those who would.
	for id in order:
		if not down.is_empty() and not id in down and tier < highest.call(id):
			up.erase(id)
			for k in down.size():
				if tier >= highest.call(down[k]):
					down[k] = id
					break
