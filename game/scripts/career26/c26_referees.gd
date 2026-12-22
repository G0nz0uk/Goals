class_name C26Referees
extends RefCounted
## v2 (owner, 13 Dec: "referees should have stats we can see, so we can see who gives more red or
## yellow cards"): every career match gets one of the 16 referees on the player's disks
## (Referees, master.dex), the same one for the quick result and for a match played. In quick
## results his own card multipliers from the disk (byte 2 yellow, byte 1 red, against the 16
## referees' average) scale v2's card figures (MatchDetails), so a strict referee shows more
## cards; a played match has the cards given in it. Counts are kept for the season (s.refs) and
## the whole career (C26Career.referees): name -> [matches, yellow cards, red cards].

static var _table: Array = []
static var _loaded := false


static func table() -> Array:
	if not _loaded:
		_loaded = true
		var master := OriginalBinary.file("master.dex")
		_table = Referees.decode(master) if not master.is_empty() else []
	return _table


## The referee's index (0-15) for a career match, or -1 without the disk's table.
static func of(c: C26Career, m: Dictionary) -> int:
	var t := table()
	if t.is_empty():
		return -1
	return posmod(hash(["referee", str(c.rng.seed), String(c.season.s.label), m.ref]), t.size())


## Whose referees take a career match: the career's country, or EUROPE for a European tie (RefereeNames, 22 Dec).
static func country_of(c: C26Career, m: Dictionary) -> String:
	return "EUROPE" if String(m.kind) == "cup" and String(m.ref[0]) in ["UCL", "UEL", "UECL"] else c.country()


## A career abroad begun before 22 Dec has its counts under the disk's names: they pass to the same referee's local name.
static func local_names(c: C26Career) -> void:
	var country := c.country()
	for i in table().size():
		var old := name_of(i)
		var now := name_of(i, country)
		if now == old:
			continue
		for book in [c.referees, c.season.s.get("refs", {})]:
			if book.has(old) and not book.has(now):
				book[now] = book[old]
				book.erase(old)


## "R.Milford" -> "R. MILFORD"; with a country, his name there.
static func name_of(i: int, country := "") -> String:
	var t := table()
	if i < 0 or i >= t.size():
		return ""
	var there := RefereeNames.of(i, country)
	return (there if there != "" else String(t[i].name)).replace(".", ". ").replace("  ", " ").to_upper()


## [yellow factor, red factor] for referee i against the 16 referees' average.
static func strictness(i: int) -> Vector2:
	var t := table()
	if i < 0 or i >= t.size():
		return Vector2.ONE
	var y := 0.0
	var r := 0.0
	for e in t:
		y += float(e.values[2])
		r += float(e.values[1])
	y /= t.size()
	r /= t.size()
	return Vector2(clampf(float(t[i].values[2]) / maxf(y, 0.1), 0.4, 2.0),
		clampf(float(t[i].values[1]) / maxf(r, 0.1), 0.3, 2.0))


## How he is with cards, in a word: three parts yellow to one part red. v2's words and limits.
static func style(i: int) -> String:
	if i < 0 or i >= table().size():
		return ""
	var s := strictness(i)
	var both := s.x * 0.75 + s.y * 0.25
	return "STRICT" if both >= 1.3 else ("LENIENT" if both <= 0.8 else "AVERAGE")


static func record(c: C26Career, i: int, cards: Array, country := "") -> void:
	var name := name_of(i, country)
	if name == "":
		return
	var y := cards.filter(func(e): return not bool(e[3])).size()
	var r := cards.filter(func(e): return bool(e[3])).size()
	for book in [c.season.s.get_or_add("refs", {}), c.referees]:
		var e: Array = book.get_or_add(name, [0, 0, 0])
		e[0] = int(e[0]) + 1
		e[1] = int(e[1]) + y
		e[2] = int(e[2]) + r


## Rows for the stats screen: this season's referees, strictest first (cards a match, a red
## counting as three yellows), with their career totals.
static func rows(c: C26Career) -> Array:
	var season: Dictionary = c.season.s.get("refs", {})
	var names := c.referees.keys()
	for n in season.keys():
		if not names.has(n):
			names.append(n)
	# All of the country's referees, before their first match too, with how each one is (owner, 22 Dec: "can we see refs attributes?").
	var who := {}
	for i in table().size():
		who[name_of(i, "EUROPE")] = i
	for i in table().size():
		who[name_of(i, c.country())] = i
		if not names.has(name_of(i, c.country())):
			names.append(name_of(i, c.country()))
	var per := func(e: Array) -> float:
		return (float(e[1]) + 3.0 * float(e[2])) / maxf(float(e[0]), 1.0)
	names.sort_custom(func(a, b):
		var ea: Array = season.get(a, c.referees.get(a, [0, 0, 0]))
		var eb: Array = season.get(b, c.referees.get(b, [0, 0, 0]))
		return per.call(ea) > per.call(eb) if per.call(ea) != per.call(eb) else String(a) < String(b))
	var out := []
	for n in names:
		var e: Array = season.get(n, [0, 0, 0])
		var t: Array = c.referees.get(n, [0, 0, 0])
		var i: int = who.get(n, -1)
		out.append({"name": n, "season": e, "career": t, "gives": int(table()[i].values[0]) if i >= 0 else -1, "style": style(i),
			"yellow_avg": float(e[1]) / maxf(float(e[0]), 1.0), "red_avg": float(e[2]) / maxf(float(e[0]), 1.0)})
	return out
