class_name C26Winter
extends RefCounted
## v2 (owner, 23 Dec: "do players get picked for international tournaments ... so that could be missing from your team while they
## go and play?" and "African Finals is winter in Europe"): from 2028 the career's African Finals is played in January, and the players its
## nations pick miss their clubs' matches. Options "African Finals in the winter" (Settings teams/winter_africa); off, or with the
## summer tournaments off: as before (C26Summers). 2027's stays in the summer, as announced. That 2028's and later ones are in January is
## v2's choice (no dates were known on 23 Dec 2026), as are the figures here.
##
## Each nation picks SQUAD players, the best of the career's own and of the team list's who aren't in the career, NOTICE match
## days before the first Saturday from FROM January. They are away until their nation is out (AWAY). The matches are quick
## results, played as they leave but kept back until the final's day has gone.
##
## C26Career.winter: {year, from, to (match days), away: {NAME: {nat, last, nation}}, entry (C26Career.tournaments), players (C26Ballon)}.

const FROM := 5
const SQUAD := 26
const KEEPERS := 3
const NOTICE := 2
## Match days missed by the round a nation goes out in.
const AWAY := {"group": 2, "r16": 3, "qf": 3, "sf": 4, "third": 4, "final": 4}


static func on() -> bool:
	return bool(Settings.get_value("teams", "internationals")) and bool(Settings.get_value("teams", "winter_africa"))


## The match day an African Finals begins on this season, 0 for none.
static func first_day(c: C26Career) -> int:
	var year := int(c.season.s.year) + 1
	if year < 2028 or not "africa" in C26Summers.kinds(year):
		return 0
	for day in range(1, int(c.season.s.playoff_day)):
		var d := C26Calendar.of(c.season.s, day)
		if int(d.year) == year and int(d.month) == 1 and int(d.day) >= FROM:
			return day
	return 0


## Every match day, before its matches.
static func day(c: C26Career) -> void:
	var now := int(c.season.s.day)
	if c.winter.is_empty():
		if on():
			var from := first_day(c)
			if from > 0 and now >= from - NOTICE and now <= from and not played(c, int(c.season.s.year) + 1):
				_begin(c, from)
	elif now > int(c.winter.to):
		show(c)


static func played(c: C26Career, year: int) -> bool:
	return c.tournaments.any(func(t): return int(t.year) == year and String(t.kind) == "africa")


## The results, once it's over.
static func show(c: C26Career) -> void:
	if c.winter.has("entry"):
		c.tournaments.append(c.winter.entry)
		c.winter.erase("entry")


static func _begin(c: C26Career, from: int) -> void:
	var year := int(c.season.s.year) + 1
	var done := C26Summers.play_one(c, "africa", year)
	if done.is_empty():
		return   # the nations aren't imported
	var t: Tournament = done.tournament
	var last := {}
	for f in t.fixtures:
		for i in [int(f.home), int(f.away)]:
			last[i] = maxi(int(last.get(i, 0)), int(AWAY.get(String(f.stage), 4)))
	var pools := _pools(c)
	var away := {}
	for i in t.teams.size():
		var nat := number(String(t.teams[i].name))
		if nat < 0:
			continue
		for name in _pick(pools.get(nat, []), Teams.find(String(t.teams[i].spec))):
			away[name] = {"nat": nat, "last": from + int(last.get(i, 2)) - 1, "nation": String(t.teams[i].name)}
	c.winter = {"year": year, "from": from, "to": from + int(AWAY.final) - 1, "away": away, "entry": done.entry, "players": done.players}


## A nation's number by its name in the team lists, -1 if not known.
static func number(nation: String) -> int:
	Nations._refresh()
	for code in Nations._codes:
		if Nations.nice(String(Nations._codes[code])) == nation:
			return int(code)
	return -1


static func _nat(p: Dictionary) -> int:
	var n := int(p.get("nat", -1))
	return n if n >= 0 else Nations.number_of(String(p.name))


## The career's fit players by nationality: number -> [{name, position, rating}]. Not the under 21s called up for a match.
static func _pools(c: C26Career) -> Dictionary:
	var out := {}
	for id in c.clubs:
		for p in C26Market.squad(c, id).get("players", []):
			if C26Youth.is_youth(p) or c.injured_for(id, String(p.name)) > NOTICE:
				continue
			var n := _nat(p)
			if n >= 0:
				out.get_or_add(n, []).append({"name": String(p.name), "position": int(p.position), "rating": PlayerRating.of_dict(p), "career": true})
	return out


## The names of the career's players in a nation's squad.
static func _pick(pool: Array, listed: TeamFile.Team) -> Array:
	var all := pool.duplicate()
	var names := {}
	for p in pool:
		names[String(p.name).to_upper()] = true
	if listed != null:
		for p in listed.players:
			if not names.has(p.name.to_upper()):
				all.append({"name": p.name, "position": p.position, "rating": PlayerRating.of(p), "career": false})
	all.sort_custom(func(a, b): return a.rating > b.rating or (a.rating == b.rating and a.name < b.name))
	var squad := all.filter(func(p): return p.position == 0).slice(0, KEEPERS)
	squad.append_array(all.filter(func(p): return p.position != 0).slice(0, SQUAD - squad.size()))
	return squad.filter(func(p): return p.career).map(func(p): return p.name)


## A club's players away today: name -> nation. Worked out from its squad, so a player sold is away from his new club.
static func away(c: C26Career, id: String) -> Dictionary:
	var out := {}
	var now := int(c.season.s.day) if c.season != null else 0
	if c.winter.is_empty() or now < int(c.winter.from) or now > int(c.winter.to):
		return out
	return _of(c, id, now)


static func _of(c: C26Career, id: String, day_: int) -> Dictionary:
	var out := {}
	for p in C26Market.squad(c, id).get("players", []):
		var e: Dictionary = c.winter.away.get(String(p.name), {})
		if not e.is_empty() and int(e.last) >= day_ and _nat(p) == int(e.nat):
			out[String(p.name)] = String(e.nation)
	return out


## The clubs without somebody today.
static func clubs(c: C26Career) -> Array:
	if c.winter.is_empty():
		return []
	return c.clubs.keys().filter(func(id): return not away(c, id).is_empty())


## The career page's lines: who is going, who is away, who is back.
static func news(c: C26Career) -> Array:
	if c.winter.is_empty() or c.club == "":
		return []
	var now := int(c.season.s.day)
	var from := int(c.winter.from)
	if now < from:
		var going := _of(c, c.club, from)
		return [] if going.is_empty() else ["AFRICAN FINALS: %s AWAY FROM %s" % [_names(going), C26Calendar.text(c.season.s, from)]]
	if now > int(c.winter.to) + 1:
		return []
	var out := []
	var gone := _of(c, c.club, now)
	if not gone.is_empty():
		out.append("AWAY AT THE AFRICAN FINALS: %s" % _names(gone))
	var back := _of(c, c.club, now - 1)
	for name in gone:
		back.erase(name)
	if now > from and not back.is_empty():
		out.append("BACK FROM THE AFRICAN FINALS: %s" % _names(back))
	return out


static func _names(d: Dictionary) -> String:
	return ", ".join(d.keys().map(func(n): return "%s (%s)" % [String(n).to_upper(), String(d[n]).to_upper()]))
