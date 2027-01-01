class_name C26Jobs
extends RefCounted
## v2 (owner, 19 Dec: "other clubs might try and get you to manage them if you are doing well and create a good reputation
## ... if you have a really bad run of games for a long time or get relegated you might get sacked and wait for a new job
## to come up"). Options "Job offers and the sack" (Settings teams/jobs). Every figure here is v2's own.
##
##  - Reputation, 0 to 100: it begins as START of your first club's size (owner, 22 Dec; until then all of it, so North London White's manager
##    was World Class before a match) (size_of: where its strength puts it among all the career's
##    clubs). Each season's end moves it by the places above or below what the board expected, and by titles, promotion,
##    relegation and cups (season_end()).
##    It can only be earned up to what the league is worth (owner, 23 Dec: "winning with celtic in each year should not give you a
##    100 score", only the top divisions of the MAJOR five): ceiling(). Only a European trophy lifts it higher. Above it, after a move
##    down or in a career from before, it fades by FADE a season.
##  - Offers: after a good season, and as January's window opens when the board are delighted, bigger clubs within REACH of
##    your reputation may want you. You can turn them down; they stand until the window shuts.
##  - The sack: relegation (RELEGATED), or a bad run: RUN league matches with at most RUN_POINTS from them while the board
##    are unhappy. First a warning; then, if the next few (grace(): more for a manager of repute) are no better, it's likely (SACK) after each match.
##    It is only marked here (c.jobs.sack): main.gd shows it and calls leave(), so a match never ends without its club.
##  - The papers (owner, 22 Dec: "when your job is unsafe maybe mention other managers that are in the news that could take your
##    job"): from a poor run (SHAKY_POINTS from the last SHAKY league matches, the board unhappy) until it's over, they link other
##    clubs' managers with it (rumours()). Only talk: it doesn't change whether you're sacked.
##  - Out of work you have no club: wait() plays the other clubs' matches a day at a time until somebody asks.
##  - Only clubs in the career's own country: another country is a career of its own.
##
## C26Career.jobs: {rep, spells: [{club, from: [season, day], to: [season, day], why}], recent: your last league points,
## warned: matches since the warning (-1 none), linked: the clubs whose managers the papers name, offers: [{club, season, window, why}], sack: why, idle: days out of work}.

const REACH := 8
const MAJOR := ["England", "Spain", "Germany", "Italy", "France"]
const CEILINGS := [100, 75, 60, 50, 40, 30]   # by division; another country's top one is worth a major's second (the owner's reckoning)
const FADE := 4
const EUROPE := ["UCL", "UEL", "UECL"]
const RUN := 10
const RUN_POINTS := 6
const START := 0.6
const GRACE := [3, 8]              # matches after the warning, at reputation 0 and 100 (owner, 22 Dec; 5 for all before)
const SHAKY := 5
const SHAKY_POINTS := 4
const LINKED := 3                  # managers named, at clubs from SMALLER below yours in size to BIGGER above
const SMALLER := 30
const BIGGER := 3
const SACK := 0.5
const RELEGATED := 0.5
const RELEGATED_EXPECTED := 0.15   # the board expected to go down
const IDLE_OFFER := 0.2            # a day out of work
const IDLE_MOST := 12              # and by this many days somebody asks


static func on() -> bool:
	return bool(Settings.get_value("teams", "jobs"))


static func _rng(c: C26Career, what: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([what, str(c.rng.seed), String(c.season.s.label), int(c.season.s.day)])   # its own numbers
	return r


static func _clubs(c: C26Career) -> Array:
	var out := []
	for d in c.season.s.divisions:
		out.append_array(d.teams)
	out.sort_custom(func(a, b): return float(c.strength.get(a, 0.0)) > float(c.strength.get(b, 0.0)) or (float(c.strength.get(a, 0.0)) == float(c.strength.get(b, 0.0)) and String(a) < String(b)))
	return out


## 100 the strongest club in the career's divisions, 0 the weakest.
static func size_of(c: C26Career, id: String) -> int:
	var all := _clubs(c)
	var at := all.find(id)
	return roundi(100.0 * (1.0 - float(at) / maxf(all.size() - 1, 1))) if at >= 0 else 0


## The most a reputation can grow to in a division (0 the top) of the career's country.
static func ceiling(c: C26Career, tier: int) -> int:
	return CEILINGS[clampi(tier + (0 if c.country() in MAJOR else 1), 0, CEILINGS.size() - 1)]


## Your reputation as the career's own clubs see it, for who asks: 100 the most their country can give.
static func at_home(c: C26Career) -> int:
	return mini(roundi(float(c.jobs.rep) * 100.0 / ceiling(c, 0)), 100)


static func _begin(c: C26Career) -> void:
	if not c.jobs.has("rep"):
		c.jobs = {"rep": roundi(size_of(c, c.club) * START * ceiling(c, 0) / 100.0), "spells": [], "recent": [], "warned": -1, "offers": [], "sack": "", "idle": 0}
		if c.club != "":
			c.jobs.spells.append({"club": c.club, "from": ["", -1]})


static func reputation(c: C26Career) -> int:
	_begin(c)
	return int(c.jobs.rep)


static func word(rep: int) -> String:
	return "WORLD CLASS" if rep >= 90 else "EXCELLENT" if rep > 75 else "GOOD" if rep >= 55 else "FAIR" if rep >= 35 else "MODEST"


static func _add(c: C26Career, points: float) -> void:
	c.jobs.rep = clampi(roundi(float(c.jobs.rep) + points), 0, 100)


## How many matches the board wait after their warning.
static func grace(c: C26Career) -> int:
	return roundi(lerpf(GRACE[0], GRACE[1], reputation(c) / 100.0))


## Your club's league result (C26Career._on_result).
static func result(c: C26Career, m: Dictionary, hg: int, ag: int) -> void:
	if not on() or c.club == "" or String(m.kind) != "league" or not c.club in [m.home, m.away]:
		return
	_begin(c)
	var mine := hg if m.home == c.club else ag
	var theirs := ag if m.home == c.club else hg
	c.jobs.recent.append(3 if mine > theirs else (1 if mine == theirs else 0))
	if c.jobs.recent.size() > RUN:
		c.jobs.recent.pop_front()
	var points := 0
	for p in c.jobs.recent:
		points += int(p)
	var bad: bool = c.jobs.recent.size() == RUN and points <= RUN_POINTS and C26Board.mood(c) == "poor"
	if not bad:
		c.jobs.warned = -1
	elif int(c.jobs.warned) < 0:
		c.jobs.warned = 0
	else:
		c.jobs.warned = int(c.jobs.warned) + 1
		if int(c.jobs.warned) >= grace(c) and String(c.jobs.sack) == "" and _rng(c, "sack").randf() < SACK:
			c.jobs.sack = "%d POINTS FROM THE LAST %d LEAGUE MATCHES" % [points, RUN]


## The season's end, before the clubs move (C26Career.next_season): reputation, and the sack for going down.
static func season_end(c: C26Career, entry: Dictionary) -> void:
	if not on() or c.club == "":
		return
	_begin(c)
	var now := C26Board.standing(c)
	var hoped := C26Board.expected(c)
	var outcome := String(entry.get("club", {}).get("outcome", ""))
	var was := int(c.jobs.rep)
	var tier := C26Contracts._tier(c, c.club) - 1 if c.division_index() >= 0 else CEILINGS.size() - 1
	var most := ceiling(c, tier - int(outcome == "promoted"))
	_add(c, clampf((hoped - int(now.place)) * 1.5, -10.0, 10.0))
	_add(c, {"promoted": 6.0, "relegated": -10.0}.get(outcome, 0.0))
	for d in entry.divisions:
		_add(c, 4.0 if String(d.champions) == c.club else 0.0)
	for id in entry.cups:
		if not id in EUROPE:
			_add(c, (1.0 if id == "CS" else 4.0) if String(entry.cups[id]) == c.club else 0.0)
	if int(c.jobs.rep) > most:
		c.jobs.rep = maxi(most, mini(int(c.jobs.rep), was) - FADE)
	for id in entry.cups:
		if id in EUROPE:
			_add(c, (8.0 if id == "UCL" else 4.0) if String(entry.cups[id]) == c.club else 0.0)
	var di := c.division_index()
	if outcome == "relegated" and di >= 0:
		var down: Array = c.season.s.divisions[di].down
		var chance := RELEGATED_EXPECTED if hoped in down.map(func(p): return int(p)) else RELEGATED
		if _rng(c, "down").randf() < chance:
			c.jobs.sack = "RELEGATED FROM THE %s" % String(entry.club.division).to_upper()


## Who wants you today: the summer's first day after a good season, January's first with the board delighted
## (C26Career). Offers from a window that has shut go.
static func look(c: C26Career) -> void:
	if not on() or c.club == "":
		return
	_begin(c)
	var window := C26Market.window_of(int(c.season.s.day))
	c.jobs.offers = c.jobs.offers.filter(func(o): return String(o.season) == String(c.season.s.label) and int(o.window) == window)
	if int(c.season.s.day) != int(C26Market.WINDOWS[0][0]) and int(c.season.s.day) != int(C26Market.WINDOWS[1][0]) or String(c.jobs.sack) != "":
		return
	if C26Board.mood(c) != "good" or not c.jobs.offers.is_empty():
		return
	if not c.jobs.spells.is_empty() and String(c.jobs.spells[-1].from[0]) == String(c.season.s.label):
		return   # you joined this season: nobody asks before the next
	var mine := size_of(c, c.club)
	var r := _rng(c, "offers")
	var wanted := _clubs(c).filter(func(id): return id != c.club and size_of(c, id) > mine + 2 and size_of(c, id) <= at_home(c) + REACH)
	for k in 2:
		if wanted.is_empty() or r.randf() >= (0.6 if window == 0 else 0.3):
			break
		var id: String = wanted.pop_at(r.randi() % wanted.size())
		c.jobs.offers.append({"club": id, "season": c.season.s.label, "window": window, "why": "THEY LIKE YOUR WORK AT %s" % c.name_of(c.club)})


static func decline(c: C26Career, id: String) -> void:
	c.jobs.offers = c.jobs.offers.filter(func(o): return String(o.club) != id)


## You leave your club (sacked, or for another): it goes on as a computer club with its own money.
static func leave(c: C26Career, why: String) -> void:
	_begin(c)
	var old := c.club
	if old == "":
		return
	C26Youth.season_end(c)
	c.jobs.grounds = c.jobs.get("grounds", {})
	c.jobs.grounds[old] = c.stadium
	if c.budget < 0:
		C26Books.note(c, old, "owner_in", -c.budget)
	c.club = ""
	c.budgets[old] = maxi(c.budget, 0)
	c.budget = 0
	if c.squads.has(old):
		c.squads[old] = C26Market.best_eleven(c.squads[old], {})
		C26Market._restrength(c, old)
	C26Boards.you_left(c, old)
	c.stadium = {}
	c.board = {}
	c.offers = []
	c.kept = []
	c.refused = {}
	c.talks = {}
	c.unhappy = {}
	c.summer = {}
	c.rusty = {}
	c.training = {}
	c.wages = {"weeks": int(c.wages.get("weeks", 0))}
	if not c.jobs.spells.is_empty():
		c.jobs.spells[-1].to = [String(c.season.s.label), int(c.season.s.day)]
		c.jobs.spells[-1].why = why
	c.jobs.recent = []
	c.jobs.warned = -1
	c.jobs.erase("linked")
	c.jobs.offers = []
	c.jobs.sack = ""
	c.jobs.idle = 0


## Sacked: out of work, and the worse thought of for it.
static func sacked(c: C26Career) -> void:
	var why := String(c.jobs.sack)
	_add(c, -6.0)
	leave(c, "SACKED: " + why)


## Takes the job at a club that has asked. False if it hasn't.
static func take(c: C26Career, id: String) -> bool:
	if not c.jobs.get("offers", []).any(func(o): return String(o.club) == id):
		return false
	leave(c, "LEFT FOR %s" % c.name_of(id))
	var money := C26Market.budget_of(c, id)
	c.club = id
	c.budget = money
	c.budgets.erase(id)
	c.stadium = c.jobs.get("grounds", {}).get(id, {"since": c.history.size()})
	C26Market._own(c, id)
	C26Boards.you_came(c, id)
	c.seated = true
	c.jobs.offers = []
	c.jobs.idle = 0
	c.jobs.spells.append({"club": id, "from": [String(c.season.s.label), int(c.season.s.day)]})
	C26Board.allowance(c)
	return true


## A day out of work: the others play, and somebody may ask (a club doing worse than its strength, as a rule).
static func wait(c: C26Career) -> void:
	if c.club != "":
		return
	_begin(c)
	if c.season.finished():
		c.next_season()
	else:
		c.advance()
	c.jobs.idle = int(c.jobs.idle) + 1
	if not c.jobs.offers.is_empty():
		return   # a club whose manager has gone (C26Boards)
	var r := _rng(c, "idle")
	if r.randf() >= IDLE_OFFER and int(c.jobs.idle) < IDLE_MOST:
		return
	var could := _clubs(c).filter(func(id): return size_of(c, id) <= at_home(c) + REACH)
	if could.is_empty():
		could = _clubs(c).slice(-6)
	# The biggest dozen within reach, the one furthest below its place first.
	could = could.slice(0, 12)
	var below := _places_below(c)
	could.sort_custom(func(a, b): return int(below.get(a, 0)) > int(below.get(b, 0)))
	var id: String = could[r.randi() % mini(could.size(), 4)]
	c.jobs.offers = [{"club": id, "season": c.season.s.label, "window": -2, "why": "THEY NEED A MANAGER"}]


## Whether a club was yours on a day of a season, for your record (C26Stats, C26View).
static func was_mine(c: C26Career, id: String, season: String, day := 0) -> bool:
	if not c.jobs.has("spells"):
		return id == c.club
	for s in c.jobs.spells:
		if String(s.club) != id:
			continue
		var after: bool = season > String(s.from[0]) or (season == String(s.from[0]) and day >= int(s.from[1]))
		var before: bool = not s.has("to") or season < String(s.to[0]) or (season == String(s.to[0]) and day <= int(s.to[1]))
		if after and before:
			return true
	return false


## Whether your job is in doubt: warned, or a poor run with the board unhappy.
static func shaky(c: C26Career) -> bool:
	if not on() or c.club == "":
		return false
	_begin(c)
	if int(c.jobs.warned) >= 0:
		return true
	var last: Array = c.jobs.recent.slice(-SHAKY)
	return last.size() == SHAKY and last.reduce(func(a, b): return int(a) + int(b), 0) <= SHAKY_POINTS and C26Board.mood(c) == "poor"


## How many places each club is below where its strength puts it (less than 0: above).
static func _places_below(c: C26Career) -> Dictionary:
	var below := {}
	for d in c.season.s.divisions:
		var order: Array = c.season.table(c.season.s.divisions.find(d)).map(func(x): return x.team)
		var strong: Array = d.teams.duplicate()
		strong.sort_custom(func(a, b): return float(c.strength.get(a, 0.0)) > float(c.strength.get(b, 0.0)))
		for id in d.teams:
			below[id] = order.find(id) - strong.find(id)
	return below


## The papers' lines while your job is in doubt, [] when it isn't: one man at first, all LINKED once the board have warned you. The
## same men until the run is over: those doing best for their clubs' size.
static func rumours(c: C26Career) -> Array:
	if not shaky(c):
		c.jobs.erase("linked")
		return []
	if not c.jobs.has("linked"):
		var mine := size_of(c, c.club)
		var below := _places_below(c)
		var could := _clubs(c).filter(func(id): return id != c.club and size_of(c, id) >= mine - SMALLER and size_of(c, id) <= mine + BIGGER \
			and String(C26Market.squad(c, id).get("manager", "")).strip_edges() != "")
		could.sort_custom(func(a, b): return int(below[a]) < int(below[b]) or (int(below[a]) == int(below[b]) and String(a) < String(b)))
		c.jobs.linked = could.slice(0, LINKED)
	var out := []
	for id in c.jobs.linked.slice(0, LINKED if int(c.jobs.warned) >= 0 else 1):
		out.append([String(C26Market.squad(c, id).get("manager", "")).to_upper(), c.name_of(id)])
	if out.is_empty():
		return []
	var lines := ["THE PAPERS: %s (%s) %s YOUR JOB" % [out[0][0], out[0][1], "IS THE FAVOURITE FOR" if int(c.jobs.warned) >= 0 else "IS LINKED WITH"]]
	if out.size() > 1:
		lines.append("ALSO IN THE RUNNING: " + ", ".join(out.slice(1).map(func(x): return "%s (%s)" % x)))
	return lines


## For the hub: what is said about your job, "" for nothing.
static func news(c: C26Career) -> String:
	if not on() or c.club == "":
		return ""
	_begin(c)
	if int(c.jobs.warned) >= 0:
		return "THE BOARD WARN YOU: RESULTS MUST IMPROVE SOON OR YOU'LL BE SACKED"
	if not c.jobs.offers.is_empty():
		return "%s WANT YOU AS THEIR MANAGER: SEE JOBS" % c.name_of(String(c.jobs.offers[0].club))
	return ""


## The JOBS page's rows.
static func rows(c: C26Career) -> Array:
	_begin(c)
	var out := []
	if String(c.jobs.sack) != "":
		out.append({"text": "YOU'VE BEEN SACKED", "heading": true})
		out.append({"text": "%s: %s" % [c.name_of(c.club), String(c.jobs.sack)], "mine": true})
	elif c.club == "":
		out.append({"text": "OUT OF WORK", "heading": true})
		out.append({"text": "%s  %s" % [c.season.s.label, C26Calendar.today(c)]})
		if c.jobs.offers.is_empty():
			out.append({"text": "NO CLUB HAS ASKED YET: WAIT AND SEE"})
	out.append({"text": "YOUR REPUTATION", "heading": true})
	out.append({"text": "%s: %d OF 100" % [word(int(c.jobs.rep)), int(c.jobs.rep)]})
	if c.club != "" and int(c.jobs.warned) >= 0:
		out.append({"text": "THE BOARD WARN YOU: RESULTS MUST IMPROVE SOON", "mine": true})
	var talk := rumours(c)
	if not talk.is_empty():
		out.append({"text": "WHO COULD TAKE YOUR JOB", "heading": true})
		for t in talk:
			out.append({"text": t})
	if String(c.jobs.sack) == "":
		out.append({"text": "OFFERS", "heading": true})
		if c.jobs.offers.is_empty():
			out.append({"text": "NONE NOW"})
		for o in c.jobs.offers:
			var id := String(o.club)
			out.append({"text": "%s: %s" % [c.name_of(id), o.why], "mine": true})
			for di in c.season.s.divisions.size():
				if id in c.season.s.divisions[di].teams:
					var tb: Array = c.season.table(di).map(func(x): return x.team)
					out.append({"small": true, "text": "%s, %s now  ·  budget %s  ·  players' average %d" % [c.season.s.divisions[di].name, C26View.ordinal(tb.find(id) + 1).to_lower(),
						C26Market.money(C26Market.budget_of(c, id)), roundi(C26Moves.eleven_average(C26Market.squad(c, id)))]})
	out.append({"text": "YOUR CLUBS", "heading": true})
	for s in c.jobs.spells:
		out.append({"text": "%s  %s%s" % [c.name_of(String(s.club)), "FROM THE START" if String(s.from[0]) == "" else "FROM " + String(s.from[0]), (" TO %s" % s.to[0]) if s.has("to") else " TO NOW"]})
		if s.has("why"):
			out.append({"small": true, "text": String(s.why).capitalize()})
	out.append_array(C26Boards.rows(c))
	return out
