class_name C26Board
extends RefCounted
## v2 (owner, 18 Dec: "in career mode the board have to agree on whether to allow money spent on the
## ground or new players. If the money is low they may ask you to sell players first"): the player's
## club's board. Every rule and figure here is v2's own. Options "The board" (Settings teams/board);
## off: you spend the budget as you like, as before.
##
##  - How happy the board are (mood()): the league place against the place expected from the club's
##    strength when the season began. GOOD: first, or GOOD_BY places or more above it; POOR:
##    POOR_BY or more below; else STEADY. Before MIN_PLAYED league matches it is last season's.
##  - They remember (23 Dec: North London Red's went down four years running, the squad left to rot, and the board were content every time):
##    a season's expected place is at most EASE below the last one's, and after going down it is among the top third.
##  - Players (allowance()): at each window the board set aside a share of the money (SHARE by
##    mood) for fees, loan fees included, once the wages to the season's end are kept back (C26Money, 19 Dec); every sale in the window adds its whole fee to it. Money
##    under LOW of the squad's value is low: nothing is set aside, so you must sell first.
##  - The ground (ground_refusal()): not while the board are unhappy or the money is low; a job may
##    cost up to the same share of the money, and must leave the club above the low line.
##
## C26Career.board: {window, base, low: this window's decision; season, expected: the place
## expected; last: last season's mood; past: [the place expected last season, its outcome]}.

const SHARE := {"good": 0.8, "steady": 0.6, "poor": 0.35}
const LOW := 0.04          # of the squad's value (a club starts with a fifth of it)
const GOOD_BY := 3
const POOR_BY := 4
const MIN_PLAYED := 5
const EASE := 3
const WORDS := {"good": "DELIGHTED", "steady": "SATISFIED", "poor": "UNHAPPY"}


static func on() -> bool:
	return bool(Settings.get_value("teams", "board"))


## The place the club's strength deserves in its division, fixed when first asked in a season.
static func expected(c: C26Career) -> int:
	var label := String(c.season.s.label)
	if String(c.board.get("season", "")) != label:
		var place := 1
		var di := c.division_index()
		if di >= 0:
			for id in c.season.s.divisions[di].teams:
				if id != c.club and float(c.strength.get(id, 0.0)) > float(c.strength.get(c.club, 0.0)):
					place += 1
			var past: Array = c.board.get("past", [])
			if past.size() == 2 and String(past[1]) == "relegated":
				place = mini(place, ceili(c.season.s.divisions[di].teams.size() / 3.0))
			elif past.size() == 2 and String(past[1]) == "":
				place = mini(place, int(past[0]) + EASE)
		c.board["season"] = label
		c.board["expected"] = place
	return int(c.board.expected)


## What that place means, in words (30 Dec, the owner of 20th in Fourth Division: "does the board really expect relegation?" They
## didn't: the bottom two go down).
static func wish(c: C26Career) -> String:
	var place := expected(c)
	var di := c.division_index()
	if di < 0:
		return "THEY EXPECT %s PLACE" % C26View.ordinal(place)
	var d: Dictionary = c.season.s.divisions[di]
	var of := "%s PLACE OF %d" % [C26View.ordinal(place), d.teams.size()]
	var last_safe: int = d.teams.size() if d.down.is_empty() else int(d.down.min()) - 1
	if place > last_safe:
		return "THEY FEAR %s: %s OR BETTER KEEPS YOU UP" % [of, C26View.ordinal(last_safe)]
	if place in d.up:
		return "THEY EXPECT %s: PROMOTION" % of
	if place in d.playoff:
		return "THEY EXPECT %s: THE PLAY-OFFS" % of
	if place == 1:
		return "THEY EXPECT %s: THE TITLE" % of
	if last_safe < d.teams.size() and place > last_safe - 5:
		return "THEY EXPECT %s: TO STAY UP (THE BOTTOM %d GO DOWN)" % [of, d.teams.size() - last_safe]
	return "THEY EXPECT %s" % of


## {place, played} in the league now (place 0: no division).
static func standing(c: C26Career) -> Dictionary:
	var di := c.division_index()
	if di >= 0:
		var tb := c.season.table(di)
		for i in tb.size():
			if tb[i].team == c.club:
				return {"place": i + 1, "played": int(tb[i].p)}
	return {"place": 0, "played": 0}


static func judge(place: int, hoped: int) -> String:
	if place == 1 or hoped - place >= GOOD_BY:
		return "good"
	return "poor" if place - hoped >= POOR_BY else "steady"


static func mood(c: C26Career) -> String:
	var hoped := expected(c)
	var now := standing(c)
	if int(now.place) > 0 and int(now.played) >= MIN_PLAYED:
		return judge(int(now.place), hoped)
	return String(c.board.get("last", "steady"))


## The season's end, before the clubs move: what the board think carries into the summer.
static func season_end(c: C26Career, outcome: String) -> void:
	var now := standing(c)
	var m := judge(int(now.place), expected(c)) if int(now.place) > 0 else "steady"
	c.board["past"] = [expected(c), outcome]
	c.board["last"] = "good" if outcome == "promoted" else ("poor" if outcome == "relegated" else m)


static func low_line(c: C26Career) -> int:
	return int(C26Market.squad_value(C26Market.squad(c, c.club)) * LOW / 1000) * 1000


## Fees in less fees out this window, loans included.
static func _net(c: C26Career) -> int:
	var w := C26Market.window_of(int(c.season.s.day))
	var net := 0
	for t in c.transfers:
		if String(t.season) != String(c.season.s.label) or C26Market.window_of(int(t.day)) != w:
			continue
		if t.from == c.club:
			net += int(t.fee)
		elif t.to == c.club:
			net -= int(t.fee)
	return net


## This window's decision, made when first asked (from the money before the window's deals).
static func _decide(c: C26Career) -> void:
	var key := "%s:%d" % [c.season.s.label, C26Market.window_of(int(c.season.s.day))]
	if String(c.board.get("window", "")) == key:
		return
	var had := c.budget - _net(c)
	var low := had < low_line(c)
	c.board["window"] = key
	c.board["low"] = low
	c.board["base"] = 0 if low else int(maxi(had - C26Money.to_come(c, c.club), 0) * float(SHARE[mood(c)]) / 1000) * 1000
	if on():
		C26Books.decided(c, c.club, {"what": "window", "w": C26Market.window_of(int(c.season.s.day)), "mood": mood(c), "low": low, "may": int(c.board.base)})


## What the board let you spend on players now (the whole budget with the board off or no window).
static func allowance(c: C26Career) -> int:
	if not on() or C26Market.window_of(int(c.season.s.day)) < 0:
		return c.budget
	_decide(c)
	return clampi(int(c.board.base) + _net(c), 0, maxi(c.budget, 0))


## Whether the board agree to a fee for a player: "" yes, else what they say.
static func fee_refusal(c: C26Career, fee: int) -> String:
	if not on():
		return ""
	var may := allowance(c)
	if fee <= may:
		return ""
	var more := C26Market.money(_up(fee - may))
	if bool(c.board.get("low", false)):
		return "THE BOARD: MONEY IS LOW. SELL PLAYERS FOR %s MORE FIRST" % more
	return "THE BOARD ALLOW %s FOR PLAYERS NOW: SELL PLAYERS FOR %s MORE FIRST" % [C26Market.money(may), more]


## Rounded up to what money() can show, so selling for the sum named is always enough.
static func _up(v: int) -> int:
	var step := 100000 if v >= 1000000 else 1000
	return ceili(float(v) / step) * step


## Whether the board agree to building work at this cost: "" yes, else what they say.
## seats false: LED boards or a heated pitch, which needn't wait for the ground's turn (24 Dec).
static func ground_refusal(c: C26Career, cost: int, seats := true) -> String:
	if not on():
		return ""
	var years := C26Stadium.wait(c) if seats else 0
	if years > 0:
		return ("THE GROUND IS ALREADY A GOOD ONE: NO WORK FOR %s" if C26Stadium.pace(c) == C26Stadium.PACE[-1] else "NO MORE WORK ON THE GROUND FOR %s") % ("ANOTHER SEASON" if years == 1 else "%d SEASONS" % years)
	var line := low_line(c)
	if c.budget < line:
		return "MONEY IS LOW: SELL PLAYERS FIRST"
	var m := mood(c)
	if m == "poor":
		return "RESULTS MUST IMPROVE FIRST"
	if cost > ground_limit(c, seats):
		return "TOO DEAR: THEY'D AGREE TO %s" % C26Market.money(ground_limit(c, seats))
	return ""


static func ground_limit(c: C26Career, seats := true) -> int:
	var line := low_line(c)
	if c.budget < line or mood(c) == "poor" or (seats and C26Stadium.wait(c) > 0):
		return 0
	return maxi(mini(int(c.budget * float(SHARE[mood(c)])), c.budget - line), 0)


## "BUDGET £50.0M (£30.0M FOR PLAYERS)" for the transfer pages.
static func budget_text(c: C26Career) -> String:
	var t := "BUDGET %s" % C26Market.money(c.budget)
	if on() and C26Market.window_open(int(c.season.s.day)):
		t += " (%s FOR PLAYERS)" % C26Market.money(allowance(c))
	return t


## One line for the hub: what the board want you to know now.
static func news(c: C26Career) -> String:
	if not on() or c.club == "":
		return ""
	if c.budget < 0:
		return "THE BOARD: WE OWE %s. SELL PLAYERS" % C26Market.money(-c.budget)
	if c.budget < low_line(c):
		return "THE BOARD: MONEY IS LOW, SELL PLAYERS BEFORE YOU BUY"
	if C26Market.window_open(int(c.season.s.day)):
		return "THE BOARD ALLOW %s FOR PLAYERS" % C26Market.money(allowance(c))
	return "THE BOARD ARE %s" % WORDS[mood(c)]


## The board's page.
static func rows(c: C26Career) -> Array:
	var out := [{"text": "WHAT THEY THINK", "heading": true}]
	var now := standing(c)
	var m := mood(c)
	out.append({"text": "THE BOARD ARE %s" % WORDS[m], "mine": true})
	out.append({"text": wish(c)})
	if int(now.played) > 0:
		out.append({"text": "YOU ARE %s AFTER %d MATCH%s" % [C26View.ordinal(int(now.place)), int(now.played), "" if int(now.played) == 1 else "ES"]})
	out.append({"text": "MONEY", "heading": true})
	out.append({"text": "BUDGET %s" % C26Market.money(c.budget)})
	if C26Money.on():
		out.append({"text": "WAGES %s A WEEK, %s MORE THIS SEASON" % [C26Market.money(C26Money.bill(c, c.club)),
			C26Market.money(C26Money.bill(c, c.club) * (C26Money.WEEKS - int(c.wages.get("weeks", 0))))]})
		if int(c.wages.get("cups", 0)) > 0:
			out.append({"text": "CUP TIES HAVE PAID %s THIS SEASON" % C26Market.money(int(c.wages.cups))})
		if C26Money.sponsors(c, c.club) > 0:
			out.append({"text": "SPONSORS AND TELEVISION PAY %s A WEEK" % C26Market.money(C26Money.sponsors(c, c.club))})
	var take := C26Money.owners_take(c, C26Books.sums(c, c.club))
	if take > 0:
		out.append({"text": "THE OWNERS WOULD TAKE OUT %s IF THE SEASON ENDED NOW" % C26Market.money(take)})
	var low := c.budget < low_line(c)
	if low:
		out.append({"text": "MONEY IS LOW (UNDER %s): SELL PLAYERS BEFORE YOU BUY OR BUILD" % C26Market.money(low_line(c)), "mine": true})
	out.append({"text": "PLAYERS", "heading": true})
	if C26Market.window_open(int(c.season.s.day)):
		out.append({"text": "YOU MAY SPEND %s ON PLAYERS NOW" % C26Market.money(allowance(c)) if allowance(c) >= 1000 else "NOTHING FOR PLAYERS UNTIL YOU SELL", "mine": true})
		out.append({"text": "WHAT YOU GET FOR ANY PLAYER YOU SELL IS ADDED TO IT"})
	else:
		out.append({"text": "THEY SET THE MONEY FOR PLAYERS WHEN THE WINDOW OPENS"})
		out.append({"text": C26Market.window_text(c)})
	out.append({"text": "THE GROUND", "heading": true})
	if int(c.stadium.get("building", 0)) > 0:
		out.append({"text": "WORK IS UNDER WAY: ONE JOB AT A TIME"})
	elif ground_limit(c) > 0:
		out.append({"text": "THEY'D AGREE TO WORK COSTING UP TO %s" % C26Market.money(ground_limit(c))})
	else:
		out.append({"text": "NO BUILDING NOW: %s" % ground_refusal(c, 0)})
	return out
