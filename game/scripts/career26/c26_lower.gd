class_name C26Lower
extends RefCounted
## v2 (the owner, 20 Dec: "none league in spain, france, germany, italy, holland if they have them should be available for
## career mode"): the divisions under those C26World plays, down to the fourth level, in careers begun from 1.3.8 on (rules
## "lower"; a saved career stays as it was). Options "Non-league football" (Settings teams/non_league), as England's (C26Pyramid).
##
##  - The clubs are the lists the national cups already drew on (data/non_league.json: names, with made-up players), and Italy's
##    Serie C and D from the world file, with their own players. Divisions side by side share a level; each has as many clubs as
##    the list has, so some are short of the real number.
##  - UP: how many go up from each division of a level; as many come down, shared equally between the divisions above. v2's
##    figures, near the real ones; no play-offs. Nobody goes down from the fourth level: there is nothing below it here.
##  - A club that comes down goes back to the group it was in before if there is room, else to the one with the most places.
##  - Every club is in the national cup, the strongest with byes. Clubs here pay fees and wages as those above do (C26Money).

const FROM := 3
const UP := {"France": {3: 2, 4: 1}, "Spain": {3: 2, 4: 2}, "Germany": {4: 1}, "Netherlands": {3: 1, 4: 1}, "Italy": {3: 1, 4: 1}}
const ITALY := {3: ["Serie C", 3, 5], 4: ["Serie D", 6, 14]}   # level -> name, the world file's first and last list
const VILLAGE := 57            # an eleven under this plays on a village ground, as in the cups (C26NonLeague.others)


static func has(c: C26Career) -> bool:
	return bool(c.rules.get("lower", false))


## The country's divisions below: [{name, tier, clubs: [[name, rating, [file, place] or []]]}].
static var _groups := {}
static func groups(country: String) -> Array:
	if not UP.has(country):
		return []
	var key := "%s|%d" % [country, C26World._lists().size()]
	if _groups.has(key):
		return _groups[key]
	var out := []
	if country == "Italy":
		for tier in ITALY:
			var n := 0
			for k in range(int(ITALY[tier][1]), int(ITALY[tier][2]) + 1):
				for l in C26World._lists():
					if String(l.title).get_slice(" (", 0) == "Italy %d" % k:
						var clubs := []
						for j in l.squads.size():
							clubs.append([String(l.squads[j].name), 0, [String(l.file), j]])
						out.append({"name": "%s Group %s" % [ITALY[tier][0], "ABCDEFGHI"[n]], "tier": tier, "clubs": clubs})
						n += 1
	else:
		var d = JSON.parse_string(FileAccess.get_file_as_string(C26NonLeague.LIST))
		for l in (d.get("countries", {}).get(country, []) if d is Dictionary else []):
			out.append({"name": String(l.league), "tier": int(l.tier), "clubs":
				l.names.map(func(n): return [String(n), C26NonLeague._spread(String(n), int(l.rating)), []])})
	_groups[key] = out
	return out


static func _at(country: String, tier: int) -> Array:
	return groups(country).filter(func(g): return int(g.tier) == tier)


## A country's pack (C26World.pack_for) with these divisions put in; as it is for any other, or with the option off.
static func pack(p: Dictionary) -> Dictionary:
	var country := String(p.get("country", ""))
	if p.get("lower", false) or not C26Pyramid.on() or groups(country).is_empty():
		return p
	var out := p.duplicate(true)
	out.lower = true
	out.rules.lower = true
	var seen := {}
	for t in out.teams:
		seen[t.id] = true
	for g in groups(country):
		for club in g.clubs:
			var id: String = String(p.id) + "_" + C26World._slug(String(club[0]))
			while seen.has(id):
				id += "_2"
			seen[id] = true
			out.teams.append({"id": id, "name": club[0], "division": g.name, "tier": g.tier, "rating": club[1], "at": club[2]})
		out.divisions.append({"name": g.name, "tier": g.tier, "clubs": g.clubs.size(), "matches": 2 * (g.clubs.size() - 1),
			"points": [3, 1, 0], "up": [], "playoff": [], "playoff_winners": 0, "down": [], "notes": "v2 (C26Lower)"})
	for tier in UP[country]:
		var below := _at(country, tier).size()
		var above: Array = out.divisions.filter(func(d): return int(d.tier) == tier - 1)
		for d in out.divisions:
			if int(d.tier) == tier:
				d.up = range(1, int(UP[country][tier]) + 1)
			elif int(d.tier) == tier - 1:
				var n: int = below * int(UP[country][tier]) / above.size()
				d.down = range(int(d.clubs) - n + 1, int(d.clubs) + 1)
	# The cup: everybody in its first round, or with a bye past it.
	var cup := C26World._cup_rounds(out.teams.size())
	out.cup_rounds = out.cup_rounds.filter(func(r): return r.cup_id != "CUP") + cup
	out.rules.cups.CUP.entry = {String(cup[0].round_name): range(1, int(out.divisions[-1].tier) + 1)}
	out.rules.calendar.cup_rounds.CUP = C26World._cup_days(cup, C26World.CUP_CALENDAR)
	return out


## Their squads, club id -> squad: Italy's own, the others' made up the same every time, after the players of the country's
## lowest division with real ones.
static var _squads := {}
static var _squads_key := ""
static func squads(p: Dictionary) -> Dictionary:
	if not p.get("lower", false):
		return {}
	var key := "%s|%s|%d" % [p.id, TeamBase.stamp(), C26World._cached_stamp]
	if key == _squads_key:
		return _squads
	var out := {}
	var real := C26World.squads(String(p.id))
	var likes := [[], [], [], []]
	var pool := {}
	var names := {}
	var count := {}
	var lowest := 1
	for t in p.teams:
		if real.has(t.id):
			lowest = maxi(lowest, int(t.tier))
	for t in p.teams:
		if not real.has(t.id):
			continue
		for q in real[t.id].players:
			names[String(q.name)] = true
			if int(t.tier) == lowest:
				likes[clampi(int(q.position), 0, 3)].append(q)
				count[int(q.get("nat", -1))] = int(count.get(int(q.get("nat", -1)), 0)) + 1
		if int(t.tier) == lowest:
			C26Ages._add_names(pool, real[t.id].players)
	var native := -1
	for n in count:
		if n > 0 and int(count[n]) > int(count.get(native, 0)):
			native = n
	var palette := Kits.palette(OriginalBinary.file("master.dex"))
	for t in p.teams:
		if not t.has("rating"):
			continue
		if not (t.at as Array).is_empty():
			out[t.id] = C26World.squad_of(String(t.at[0]), int(t.at[1]))
		elif not likes.any(func(l): return l.is_empty()):
			var r := RandomNumberGenerator.new()
			r.seed = hash("squad:" + String(t.id))
			out[t.id] = C26Ages.make_squad(String(t.name), int(t.rating), likes, native, names, pool, r, palette)
	_squads = out
	_squads_key = key
	return out


## What the career keeps about its clubs at the start (C26Career.start).
static func begin(c: C26Career, p: Dictionary) -> void:
	for t in p.teams:
		if t.has("rating"):
			var club: Dictionary = c.clubs[t.id]
			club.nl = true
			club.village = C26Moves.eleven_average(C26Market.squad(c, t.id)) < VILLAGE
			if not club.village and Stadiums.capacity(String(t.name)) <= 0:
				club.seats = C26Pyramid.GROUNDS[int(t.tier) - 1]
			club.groups = {str(int(t.tier)): t.division}


## The next season's divisions (C26Career.next_season): [{name, teams}].
static func moves(c: C26Career, finals: Array, errors: Array) -> Array:
	var was: Array = c.season.s.divisions
	var out := []
	for di in was.size():
		out.append({"name": was[di].name, "teams": was[di].teams.filter(func(t): return not t in finals[di].up and not t in finals[di].down)})
	for tier in range(1, int(was[-1].tier) + 1):
		var here := range(was.size()).filter(func(k): return int(was[k].tier) == tier)
		var coming := []
		for k in was.size():
			if int(was[k].tier) == tier - 1:
				coming.append_array(finals[k].down)
			elif int(was[k].tier) == tier + 1:
				for id in finals[k].up:
					coming.append(id)
					if tier <= FROM:
						C26Pyramid._grow(c, id, tier - 1)
		var room := func(k: int) -> int: return was[k].teams.size() - out[k].teams.size()
		var rest := []
		for id in coming:
			var old := String(c.clubs[id].get("groups", {}).get(str(tier), ""))
			var back := here.filter(func(k): return String(was[k].name) == old and room.call(k) > 0)
			if back.is_empty():
				rest.append(id)
			else:
				out[back[0]].teams.append(id)
		for id in rest:
			var best: int = here[0]
			for k in here:
				if room.call(k) > room.call(best):
					best = k
			out[best].teams.append(id)
		for k in here:
			if room.call(k) != 0:
				errors.append("%s would have %d clubs (%d before)" % [was[k].name, out[k].teams.size(), was[k].teams.size()])
			if here.size() > 1:
				for id in out[k].teams:
					c.clubs[id].get_or_add("groups", {})[str(tier)] = was[k].name
	return out
