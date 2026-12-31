class_name C26Youth
extends RefCounted
## v2 (owner, 22 Dec: "What happens if you get too many players injured you can't field a team for the next match? Do you bring
## through the under 21s youth team players? ... If they turn out to be good then can we keep them in the squad like the main
## players?"). Before, the injured and the banned played when nobody else was left. Now, before each of your matches, the under
## 21s make your fit players up to ENOUGH, a goalkeeper among them: made-up players of 17 to 19 as C26Ages' youth players are
## (their names put together from the career's own names for their country, their skills like a man of their position's at your
## club, YOUTH_BELOW below your eleven). They stay until you send them back, and come back first the next time; at the season's
## end they go, unless you've kept them (keep(): a contract as the summer's youth players have). No club bids for one you
## haven't kept. p.youth marks them; C26Career.youth has those sent back. v2's own rules and figures.
const ENOUGH := 14
const CONTRACT := 3


static func is_youth(p: Dictionary) -> bool:
	return bool(p.get("youth", false))


## Those with your first team now.
static func called(c: C26Career) -> Array:
	return C26Market.squad(c, c.club).get("players", []).filter(func(p): return is_youth(p)) if c.club != "" else []


## Before your match: enough fit players. The names of those who came up.
static func call_up(c: C26Career) -> Array:
	if c.club == "":
		return []
	var sq := C26Market.squad(c, c.club)
	var out: Dictionary = c.unavailable(c.club)
	if out.is_empty() and sq.get("players", []).size() >= ENOUGH or sq.get("players", []).is_empty():
		return []
	var fit: Array = sq.players.filter(func(p): return not out.has(String(p.name)))
	var n := ENOUGH - fit.size()
	var keepers := 0 if fit.any(func(p): return int(p.position) == 0) else 1
	if n <= 0 and keepers == 0:
		return []
	sq = C26Market._own(c, c.club)
	var names := []
	# Those who've been up before, the best first.
	c.youth.sort_custom(func(a, b): return PlayerRating.of_dict(a) > PlayerRating.of_dict(b))
	for p in c.youth.duplicate():
		if int(p.position) == 0 and keepers == 0 or int(p.position) != 0 and n - keepers <= 0:
			continue
		c.youth.erase(p)
		p.shirt = C26Market._free_shirt(sq)
		sq.players.append(p)
		keepers -= int(int(p.position) == 0)
		n -= 1
		names.append(_in(c, p))
	if n > 0 or keepers > 0:
		var taken := C26Ages._names(c)
		for p in c.youth:
			taken[String(p.name)] = true
		for p in C26Contracts._youth(c, sq, n, keepers, taken, C26Ages._name_pool(c), C26Ages._rng(c, "call up %d %d" % [int(c.season.s.day), sq.players.size()])):
			names.append(_in(c, p))
	return names


static func _in(c: C26Career, p: Dictionary) -> String:
	p.youth = true
	c._bills.erase(c.club)   # his wages count from this week, not from when the career is next opened (30 Dec)
	if C26Contracts.has(c):
		p.until = c.year + 1
	else:
		p.erase("until")
	if not String(p.name) in c.kept:
		c.kept.append(String(p.name))
	return String(p.name)


## He joins the squad for good. {ok, text}.
static func keep(c: C26Career, index: int) -> Dictionary:
	var sq := C26Market._own(c, c.club)
	if index < 0 or index >= sq.players.size() or not is_youth(sq.players[index]):
		return {"ok": false, "text": "HE ISN'T FROM THE UNDER 21s"}
	var p: Dictionary = sq.players[index]
	p.erase("youth")
	c.kept.erase(String(p.name))
	if C26Contracts.has(c):
		p.until = c.year + CONTRACT
	return {"ok": true, "text": "%s IS IN YOUR SQUAD FOR GOOD%s" % [p.name, ", UNTIL %d" % int(p.until) if p.has("until") else ""]}


## Back to the under 21s, until he's needed again. {ok, text}.
static func send_back(c: C26Career, index: int) -> Dictionary:
	var sq := C26Market._own(c, c.club)
	if index < 0 or index >= sq.players.size() or not is_youth(sq.players[index]):
		return {"ok": false, "text": "HE ISN'T FROM THE UNDER 21s"}
	var p: Dictionary = sq.players[index]
	_out(c, sq, p)
	c.youth.append(p)
	C26Market._restrength(c, c.club)
	return {"ok": true, "text": "%s IS BACK WITH THE UNDER 21s" % p.name}


static func _out(c: C26Career, sq: Dictionary, p: Dictionary) -> void:
	sq.players.erase(p)
	if int(p.shirt) >= 1 and int(p.shirt) <= 11:
		C26Market._fill_gap(sq, p)
	c.kept.erase(String(p.name))
	c.listed.erase(String(p.name))


## The season's end, or you leave the club: those you didn't keep go.
static func season_end(c: C26Career) -> void:
	c.youth = []
	if called(c).is_empty():
		return
	var sq := C26Market._own(c, c.club)
	for p in sq.players.filter(func(q): return is_youth(q)):
		_out(c, sq, p)
	C26Market._restrength(c, c.club)


## For the hub: [] for nothing.
static func news(c: C26Career) -> Array:
	var up := called(c)
	if up.is_empty():
		return []
	return ["FROM THE UNDER 21s, WITH TOO FEW FIT PLAYERS: %s" % ", ".join(up.map(func(p): return "%s (%s, %d)" % [p.name, TeamFile.POSITIONS[clampi(int(p.position), 0, 3)], PlayerRating.of_dict(p)])),
		"TO KEEP ONE FOR GOOD: SQUAD, CHOOSE HIM, PLAYER. THE OTHERS GO WHEN THE SEASON ENDS"]
