class_name C26Lower
extends RefCounted
## v2 (the owner, 20 Dec: "none league in spain, france, germany, italy, holland if they have them should be available for
## career mode"): the divisions under those C26World plays, down to the fourth level, in careers begun from 1.3.8 on (rules
## "lower"; a saved career stays as it was). Options "Non-league football" (Settings teams/non_league), as England's (C26Pyramid).
##
##  - The clubs are the lists the national cups already drew on (data/non_league.json: names, with made-up players), and Italy's
##    Italy 3 from the world file, with its own players (ITALY). Divisions side by side share a level; each has as many clubs as
##    the list has, so some are short of the real number.
##  - UP: how many go up from each division of a level; as many come down, shared equally between the divisions above. v2's
##    figures, near the real ones; no play-offs. Nobody goes down from the fourth level: there is nothing below it here.
##  - A club that comes down goes to the nearest group with room (data/club_places.json, _share), or where that isn't known, as in
##    the Netherlands, back to the group it was in before, else to the one with the most places. The fourth level's groups vary in
##    size for it (_sizes).
##  - Every club is in the national cup, the strongest with byes. Clubs here pay fees and wages as those above do (C26Money).

const FROM := 3
const UP := {"France": {3: 2, 4: 1}, "Spain": {3: 2, 4: 2}, "Germany": {4: 1}, "Netherlands": {3: 1, 4: 1}, "Italy": {3: 3}}
## Italy (owner, 23 Dec: "the Itanlian league has too many leagues, just have 1 ... Italy 3"): one Italy 3 of SERIE_C clubs, the strongest
## in the world file's three groups. The rest of them, and Italy 4's, are only in the cup (C26NonLeague), as clubs below the divisions.
const ITALY := [3, 5]          # the world file's first and last Italy 3 list
const SERIE_C := 20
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
		var all := []
		for k in range(ITALY[0], ITALY[1] + 1):
			for l in C26World._lists():
				if String(l.title).get_slice(" (", 0) == "Italy %d" % k:
					for j in l.squads.size():
						if not C26Seconds.SIDES.has(String(l.squads[j].name)):
							all.append([C26Moves.eleven_average(l.squads[j]), String(l.squads[j].name), [String(l.file), j]])
		all.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
		if all.size() >= SERIE_C:
			out.append({"name": "Italy 3", "tier": 3, "clubs": all.slice(0, SERIE_C).map(func(x): return [x[1], 0, x[2]])})
	else:
		var d = JSON.parse_string(FileAccess.get_file_as_string(C26NonLeague.LIST))
		for l in (d.get("countries", {}).get(country, []) if d is Dictionary else []):
			out.append({"name": String(l.league), "tier": int(l.tier), "clubs":
				l.names.map(func(n): return [String(n), C26NonLeague._spread(String(n), int(l.rating)), []])})
	_groups[key] = out
	return out


## The groups an Italian career begun before 1.3.30 still plays in (Italy 3's three and D's nine), for _share.
static var _old := []
static func _began_in(country: String) -> Array:
	if country != "Italy":
		return groups(country)
	if _old.is_empty():
		for k in range(3, 15):
			for l in C26World._lists():
				if String(l.title).get_slice(" (", 0) == "Italy %d" % k:
					_old.append({"name": "Serie %s Group %s" % ["C" if k < 6 else "D", "ABCDEFGHI"[k - (3 if k < 6 else 6)]],
						"clubs": l.squads.map(func(q): return [String(q.name)])})
	return _old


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
	var key := "%s|%s|%d|%d|%s" % [p.id, TeamBase.stamp(), C26World._cached_stamp, Teams.changes, Settings.get_value("teams", "career_edits")]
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


const FEWEST := 12   # the lowest level's divisions, where they vary in size (_sizes)
const MOST := 20
static var _map := {}
## Whether the middle of each of these divisions is known.
static func _places(country: String, here: Array, was: Array) -> bool:
	if _map.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/club_places.json"))
		_map = d.get("countries", {}) if d is Dictionary else {"": {}}
	var known: Dictionary = _map.get(country, {}).get("groups", {})
	return here.size() > 1 and here.all(func(k): return known.has(String(was[k].name)))


## Puts the clubs coming into a level's divisions each in the nearest with room, all of them together as near as can be (20 Dec:
## Regensburg, in Bavaria, was put in the Germany 4 North). False where the places aren't known.
static func _share(c: C26Career, here: Array, coming: Array, was: Array, out: Array) -> bool:
	var country := c.country()
	if not _places(country, here, was):
		return false
	var known: Dictionary = _map[country]
	var seats := []
	for k in here:
		for n in was[k].teams.size() - out[k].teams.size():
			seats.append(k)
	if seats.size() != coming.size():
		return false
	var middle := func(k: int) -> Vector2: return Vector2(known.groups[String(was[k].name)][0], known.groups[String(was[k].name)][1])
	var at := coming.map(func(id):
		var name := String(c.clubs[id].name)
		for g in _began_in(country):   # its own group, for one that began there
			if known.groups.has(String(g.name)) and here.any(func(k): return String(was[k].name) == String(g.name)) and g.clubs.any(func(x): return String(x[0]) == name):
				return Vector2(known.groups[g.name][0], known.groups[g.name][1])
		var p: Array = known.clubs.get(name, [])
		if p.is_empty():   # it began in a level below these: that group's middle
			for g in _began_in(country):
				if known.groups.has(String(g.name)) and g.clubs.any(func(x): return String(x[0]) == name):
					p = known.groups[g.name]
		return Vector2(p[0], p[1]) if p.size() == 2 else middle.call(here[0]))
	var far := func(i: int, k: int) -> float:
		var d: Vector2 = at[i] - middle.call(k)
		return Vector2(d.x, d.y * 0.7).length()   # a degree east is about 0.7 of one north there
	var better := true
	while better:
		better = false
		for i in seats.size():
			for j in range(i + 1, seats.size()):
				if far.call(i, seats[j]) + far.call(j, seats[i]) < far.call(i, seats[i]) + far.call(j, seats[j]) - 0.0001:
					var x = seats[i]
					seats[i] = seats[j]
					seats[j] = x
					better = true
	if was[here[0]].down.is_empty() and int(was[here[0]].tier) == int(was[-1].tier):
		_sizes(here, coming.size(), seats, was, out, far)
	for i in coming.size():
		out[seats[i]].teams.append(coming[i])
	return true


## The lowest level's divisions vary in size, as the real ones do: each club to the nearest, then the fewest moves that keep every
## division between FEWEST and MOST (no bigger than the country's biggest). With one place free in each, Munster was put in Bavaria.
static func _sizes(here: Array, n: int, seats: Array, was: Array, out: Array, far: Callable) -> void:
	var most := mini(MOST, was.map(func(d): return d.teams.size()).max())
	for i in n:
		for k in here:
			if far.call(i, k) < far.call(i, seats[i]):
				seats[i] = k
	var size := func(k: int) -> int: return out[k].teams.size() + seats.count(k)
	for guard in 200:
		var from: Array = here.filter(func(k): return size.call(k) > most)
		var to: Array = here.filter(func(k): return size.call(k) < FEWEST)
		if from.is_empty() and to.is_empty():
			return
		var best := []
		for i in n:
			if not from.is_empty() and not seats[i] in from or from.is_empty() and size.call(seats[i]) <= FEWEST:
				continue
			for k in (to if not to.is_empty() else here):
				if k == seats[i] or size.call(k) >= most:
					continue
				var extra: float = far.call(i, k) - far.call(i, seats[i])
				if best.is_empty() or extra < best[0]:
					best = [extra, i, k]
		if best.is_empty():
			return   # nobody to move: a small division stays small
		seats[best[1]] = best[2]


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
		for id in (coming if not _places(c.country(), here, was) else []):
			var old := String(c.clubs[id].get("groups", {}).get(str(tier), ""))
			var back := here.filter(func(k): return String(was[k].name) == old and room.call(k) > 0)
			if back.is_empty():
				rest.append(id)
			else:
				out[back[0]].teams.append(id)
		if _share(c, here, coming, was, out):
			rest = []
		for id in rest:
			var best: int = here[0]
			for k in here:
				if room.call(k) > room.call(best):
					best = k
			out[best].teams.append(id)
		for k in here:
			if room.call(k) != 0 and not (tier == int(was[-1].tier) and _places(c.country(), here, was)):
				errors.append("%s would have %d clubs (%d before)" % [was[k].name, out[k].teams.size(), was[k].teams.size()])
			if here.size() > 1:
				for id in out[k].teams:
					c.clubs[id].get_or_add("groups", {})[str(tier)] = was[k].name
	return out
