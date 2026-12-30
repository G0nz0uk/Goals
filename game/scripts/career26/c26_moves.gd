class_name C26Moves
extends RefCounted
## v2 (owner, 13 Dec), the rest of the transfer list: "you can loan players too, between
## transfer windows, usually August to January or August to May", "add a player wish list so you
## can track players you want", "sometimes a player wants to go and leave the club, but the club
## don't want to sell". All rules and figures v2's own.
##
## Loans (C26Career.loans: [{player, from, to, until "jan" or "end", season}]):
##  - In a window, from a club in the career's divisions: only a substitute or reserve (not in
##    their first eleven), not a star; their squad above MIN_SQUAD, yours under MAX_SQUAD. A loan
##    fee of LOAN_FEE (to January) or 2 x LOAN_FEE (to the season's end) of his value. He has to
##    want to come (move_refusal, as a player keen to go).
##  - Out: one of your substitutes or reserves to the club with the fewest players in your
##    division or the one below that has room; no fee (they pay his wages).
##  - He wears the player dict's "loan" {from, until}; he can't be sold or bought while on loan;
##    he goes back on the January window's first day ("jan") or at the season's end ("end").
## Wish list (C26Career.wishlist: [name]): watched players, found by name wherever they are.
## Wanting to leave (C26Career.unhappy: {name: reason}, your club; decided on each window's
## first day, at most UNHAPPY_MAX): a substitute rated UNHAPPY_GAIN over your first eleven's
## average, or within UNHAPPY_NEAR of it but hardly playing, wants first-team football; a player rated 80+ at a club outside the top division
## wants a higher level. While unhappy his match ratings are UNHAPPY_RATING lower (C26Stats).
## A first-team player picked in the eleven gets over it. At other clubs (wants_to_leave): about
## one in LEAVE_ONE of the players rated over their eleven's average + 3 or on their bench rated
## over it, fixed for the season: he always agrees terms with you, while his club may still refuse
## to sell him.
## Going to another club (move_refusal; the owner, 18 Dec: "players in higher leagues may not want to
## join teams in lower leagues or rated much lower, however if a player isn't getting much time on
## the pitch and always a sub they might want to go"): every move in the career, yours and the
## computer clubs'. "Above" is his rating less the average of the eleven he'd join.
##  - Not playing (benched): he started under BENCH_SHARE of his club's matches (this season once it
##    has played BENCH_MIN, else last season; with neither, others in his position are better). Two in three of them
##    want games (wants_games), fixed for the season.
##  - Keen (wants games, or wants to leave): goes down a division if at most KEEN_ABOVE above, by
##    how far down; in the same division or higher, to any
##    club whose eleven he isn't more than KEEN_ABOVE[0] above.
##  - Settled: goes down one division only if no better than that eleven, and one in SETTLED_ONE of
##    those; never two. In the same division, not to a club much weaker than his own (strength under
##    STRONG of it).
##  - The best (owner, 19 Dec: "Brian Marranden would not leave united for another premier league team ...
##    Mouland would never go either, maybe only to Madrid White"): rated STAR, only to a club in his league
##    as strong as his own; LOYAL, to none in his league; SUPERSTAR, to SUPERCLUB only.
##  - Abroad (C26Abroad): half the settled players won't change country, fixed for the season.
##  All v2's figures.

const LOAN_FEE := 0.05
const UNHAPPY_MAX := 2
const UNHAPPY_GAIN := 2
const UNHAPPY_NEAR := 4    # 18 Dec: one nearly good enough who hardly plays
const UNHAPPY_RATING := 5   # tenths
const LEAVE_ONE := 6


# ---- loans ----

static func on_loan(p: Dictionary) -> bool:
	return p.has("loan") and not (p.loan as Dictionary).is_empty()


static func loan_fee(p: Dictionary, until: String) -> int:
	return int(C26Market.value(p) * LOAN_FEE * (2.0 if until == "end" else 1.0) / 1000) * 1000


## Whether the club lets the player go on loan to you: "" yes, else why not.
static func loan_refusal(c: C26Career, club: String, index: int) -> String:
	var sq := C26Market.squad(c, club)
	var players: Array = sq.get("players", [])
	if index < 0 or index >= players.size():
		return "NO SUCH PLAYER"
	var p: Dictionary = players[index]
	if on_loan(p):
		return "HE'S ALREADY ON LOAN AT %s" % c.name_of(club)
	if C26Market.settled(c, p):
		return C26Market.settled_text(c, club, p)
	if int(p.shirt) >= 1 and int(p.shirt) <= 11:
		return "%s DON'T LOAN OUT FIRST-TEAM PLAYERS" % c.name_of(club)
	if index in C26Market.stars(sq):
		return "%s WON'T LOAN OUT A KEY PLAYER" % c.name_of(club)
	if rival_sale(c, club, c.club, p) != "":
		return rival_sale(c, club, c.club, p)
	if PlayerRating.of_dict(p) >= STAR and C26Abroad.league_of(c, club) == C26Abroad.league_of(c, c.club):
		return "%s WON'T LEND A PLAYER THAT GOOD TO A RIVAL" % c.name_of(club)
	if players.size() <= C26Market.MIN_SQUAD:
		return "THEIR SQUAD IS TOO SMALL TO LOAN HIM OUT"
	return ""


## Loans a player in, to January (until "jan") or the season's end ("end"). {ok, error, fee, name}.
static func loan_in(c: C26Career, club: String, index: int, until: String) -> Dictionary:
	var day := int(c.season.s.day)
	if not C26Market.window_open(day):
		return {"ok": false, "error": "THE TRANSFER WINDOW IS CLOSED"}
	if until == "jan" and C26Market.window_of(day) != 0:
		return {"ok": false, "error": "A LOAN TO JANUARY ONLY IN THE SUMMER WINDOW"}
	var no := loan_refusal(c, club, index)
	if no != "":
		return {"ok": false, "error": no}
	var mine := C26Market._own(c, c.club)
	if mine.players.size() >= C26Market.MAX_SQUAD:
		return {"ok": false, "error": "YOUR SQUAD IS FULL (%d)" % C26Market.MAX_SQUAD}
	var theirs := C26Market._own(c, club)
	var p: Dictionary = theirs.players[index]
	var unwilling := move_refusal(c, club, c.club, p, true)
	if unwilling != "":
		return {"ok": false, "error": unwilling + ", EVEN ON LOAN"}
	var fee := loan_fee(p, until)
	var board := C26Board.fee_refusal(c, fee)
	if board != "":
		return {"ok": false, "error": board}
	if fee > c.budget:
		return {"ok": false, "error": "NOT ENOUGH MONEY FOR THE LOAN FEE (%s)" % C26Market.money(fee)}
	theirs.players.remove_at(index)
	p = p.duplicate(true)
	p.loan = {"from": club, "until": until}
	p.shirt = C26Market._free_shirt(mine)
	p.role = 1 if int(p.position) == 0 else 0
	p.name = C26Market.own_name(mine, String(p.name))
	mine.players.append(p)
	C26Market.add_budget(c, c.club, -fee, "loans_out")
	C26Market.add_budget(c, club, fee, "loans_in")
	_moved(c, club, c.club, p, fee, until)
	return {"ok": true, "error": "", "fee": fee, "name": String(p.name)}


## Loans one of your substitutes or reserves out. {ok, error, club, name}.
static func loan_out(c: C26Career, index: int, until: String) -> Dictionary:
	var day := int(c.season.s.day)
	if not C26Market.window_open(day):
		return {"ok": false, "error": "THE TRANSFER WINDOW IS CLOSED"}
	if until == "jan" and C26Market.window_of(day) != 0:
		return {"ok": false, "error": "A LOAN TO JANUARY ONLY IN THE SUMMER WINDOW"}
	var mine := C26Market._own(c, c.club)
	if index < 0 or index >= mine.players.size():
		return {"ok": false, "error": "CHOOSE A PLAYER FIRST"}
	var p: Dictionary = mine.players[index]
	if on_loan(p):
		return {"ok": false, "error": "HE'S ON LOAN FROM %s" % c.name_of(String(p.loan.from))}
	if C26Market.only_keeper(c, String(p.name)):
		return {"ok": false, "error": C26Market.ONLY_KEEPER}
	if int(p.shirt) >= 1 and int(p.shirt) <= 11:
		return {"ok": false, "error": "TAKE HIM OUT OF THE FIRST ELEVEN FIRST"}
	if mine.players.size() <= C26Market.MIN_SQUAD:
		return {"ok": false, "error": "YOUR SQUAD CAN'T GO BELOW %d" % C26Market.MIN_SQUAD}
	var di := c.division_index()
	var to := ""
	var fewest := C26Market.MAX_SQUAD
	var near := [di, di + 1]
	if (C26Pyramid.has(c) or C26Lower.has(c)) and di >= 0:   # by tier: the Non-League North and South are side by side
		var tier := int(c.season.s.divisions[di].tier)
		near = [di] + range(c.season.s.divisions.size()).filter(func(k): return k != di and int(c.season.s.divisions[k].tier) in [tier, tier + 1])
	for dj in near:
		if dj < 0 or dj >= c.season.s.divisions.size():
			continue
		for id in c.season.s.divisions[dj].teams:
			var n: int = C26Market.squad(c, id).get("players", []).size()
			if id != c.club and n > 0 and n < fewest and rival_sale(c, c.club, id, p) == "" and old_rival(c, id, p) == "":
				fewest = n
				to = id
		if to != "":
			break
	if to == "":
		return {"ok": false, "error": "NO CLUB HAS ROOM FOR HIM"}
	mine.players.remove_at(index)
	var theirs := C26Market._own(c, to)
	p = p.duplicate(true)
	p.loan = {"from": c.club, "until": until}
	p.shirt = C26Market._free_shirt(theirs)
	p.role = 1 if int(p.position) == 0 else 0
	p.name = C26Market.own_name(theirs, String(p.name))
	theirs.players.append(p)
	_moved(c, c.club, to, p, 0, until)
	return {"ok": true, "error": "", "club": to, "name": String(p.name)}


static func _moved(c: C26Career, from: String, to: String, p: Dictionary, fee: int, until: String) -> void:
	C26Market._restrength(c, from)
	C26Market._restrength(c, to)
	c.loans.append({"player": String(p.name), "from": from, "to": to, "until": until, "season": String(c.season.s.label)})
	c.transfers.append({"season": c.season.s.label, "day": int(c.season.s.day), "player": p.name, "from": from, "to": to, "fee": fee,
		"loan": "TO JANUARY" if until == "jan" else "TO THE END OF THE SEASON"})


## Sends back the loans that end now: "jan" on the January window's first day, everything at
## the season's end ("end"). Returns the players sent back.
static func end_loans(c: C26Career, all: bool) -> Array:
	var back := []
	var keep := []
	for l in c.loans:
		if not all and String(l.until) != "jan":
			keep.append(l)
			continue
		var holder := C26Market._own(c, String(l.to))
		for i in holder.players.size():
			var p: Dictionary = holder.players[i]
			if String(p.name) == String(l.player) and on_loan(p):
				holder.players.remove_at(i)
				C26Market._fill_gap(holder, p)
				var home := C26Market._own(c, String(l.from))
				p = p.duplicate(true)
				p.erase("loan")
				p.shirt = C26Market._free_shirt(home)
				p.role = 1 if int(p.position) == 0 else 0
				p.name = C26Market.own_name(home, String(p.name))
				home.players.append(p)
				C26Market._restrength(c, String(l.to))
				C26Market._restrength(c, String(l.from))
				back.append(String(l.player))
				break
	c.loans = keep
	return back


## Each day before the market (C26Career._market_day): January loans end on the January
## window's first day; each window's first day decides who's unhappy at your club.
static func day(c: C26Career) -> void:
	var d := int(c.season.s.day)
	if d == int(C26Market.WINDOWS[1][0]):
		end_loans(c, false)
	for w in C26Market.WINDOWS:
		if d == int(w[0]):
			decide_unhappy(c)


# ---- wanting to leave ----

static func decide_unhappy(c: C26Career) -> void:
	c.unhappy = {}
	if c.club == "":
		return
	var players: Array = C26Market.squad(c, c.club).get("players", [])
	var xi := players.filter(func(p): return int(p.shirt) >= 1 and int(p.shirt) <= 11)
	if xi.is_empty():
		return
	var total := 0
	for p in xi:
		total += PlayerRating.of_dict(p)
	var avg := float(total) / xi.size()
	var top := c.division_index() <= 0
	var cands := []
	for p in players:
		if on_loan(p):
			continue
		var r := PlayerRating.of_dict(p)
		if int(p.shirt) > 11 and (r >= avg + UNHAPPY_GAIN or (r >= avg - UNHAPPY_NEAR and not games(c, c.club, p).is_empty() and wants_games(c, c.club, p))):
			cands.append([r, String(p.name), "WANTS FIRST-TEAM FOOTBALL"])
		elif not top and r >= 80:
			cands.append([r, String(p.name), "WANTS TO PLAY AT A HIGHER LEVEL"])
	cands.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	for e in cands.slice(0, UNHAPPY_MAX):
		c.unhappy[e[1]] = e[2]


## The average rating of a squad's first eleven (0: none).
static func eleven_average(sq: Dictionary) -> float:
	var total := 0
	var n := 0
	for p in sq.get("players", []):
		if int(p.shirt) >= 1 and int(p.shirt) <= 11:
			total += PlayerRating.of_dict(p)
			n += 1
	return float(total) / n if n > 0 else 0.0


# ---- games, and who goes where ----

const BENCH_SHARE := 0.35
const BENCH_MIN := 5
const KEEN_ABOVE := [10, 10, 4, 0]   # by divisions down
const SETTLED_ONE := 4
const STRONG := 0.85
const STAR := 82           # a first-team player rated this only joins a club in his league as strong as his own
const LOYAL := 85          # this, no other club in his league at all (unless he isn't playing)
const SUPERSTAR := 90      # this, nobody but SUPERCLUB
const SUPERCLUB := "MADRID WHITE"


## Matches he started and his club played (the most any team-mate started): [his, the club's,
## "THIS" or "LAST" season], or [] when neither season says.
static func games(c: C26Career, club: String, p: Dictionary) -> Array:
	var players: Array = C26Market.squad(c, club).get("players", [])
	var now: Dictionary = c.season.s.get("pstats", {})
	var most := 0
	for q in players:
		most = maxi(most, int(now.get("%s|%s" % [club, String(q.name)], {}).get("a", 0)))
	if most >= BENCH_MIN:
		return [int(now.get("%s|%s" % [club, String(p.name)], {}).get("a", 0)), most, "THIS"]
	if c.history.is_empty():
		return []
	var label := String(c.history[-1].season)
	var his := -1
	most = 0
	for q in players:
		for h in c.player_history.get(String(q.name), []):
			if String(h[0]) == label and String(h[1]) == club:
				most = maxi(most, int(h[2]))
				if String(q.name) == String(p.name):
					his = int(h[2])
	return [maxi(his, 0), most, "LAST"] if most >= BENCH_MIN else []


## Whether he hardly plays at his club. Not someone who's injured or only just joined.
static func benched(c: C26Career, club: String, p: Dictionary) -> bool:
	var name := String(p.name)
	if (club == c.club and int(p.shirt) >= 1 and int(p.shirt) <= 11) or c.injured_for(club, name) > 0 or C26Winter.away(c, club).has(name):
		return false
	var label := String(c.season.s.label)
	var window := C26Market.window_of(int(c.season.s.day))
	for t in c.transfers:
		if t.to == club and String(t.player) == name and String(t.season) == label and (int(t.day) > 3 or window == 0):
			return false
	var g := games(c, club, p)
	if not g.is_empty():
		return int(g[0]) < int(g[1]) * BENCH_SHARE
	if club == c.club:
		return true   # out of your eleven, above
	# No matches to go by yet: not among the best in his position, as C26Market.best_eleven picks.
	var better := 0
	var places := 0
	var rating := PlayerRating.of_dict(p)
	for q in C26Market.squad(c, club).get("players", []):
		if int(q.position) == int(p.position):
			places += int(int(q.shirt) >= 1 and int(q.shirt) <= 11)
			better += int(PlayerRating.of_dict(q) > rating)
	return better >= places


static func wants_games(c: C26Career, club: String, p: Dictionary) -> bool:
	return not on_loan(p) and (hash("games:%s:%s:%s" % [club, String(p.name), c.season.s.label]) & 0x7fffffff) % 3 != 0 and benched(c, club, p)


static func keen(c: C26Career, club: String, p: Dictionary) -> bool:
	if club == c.club:
		return c.unhappy.has(String(p.name)) or wants_games(c, club, p)
	return wants_to_leave(c, club, p) or wants_games(c, club, p)


## v2 (owner, 20 Dec: "It's very rare a rival team will sell players to one another ... if a player left North London Red and went to
## another club then later in their career they might be ok to go to an old rival then as the memories start to fade"):
## the derby lists (Derbies) are the rivals. A club sells or lends to its rival one player in RIVAL_SALE in a season; a player
## who left a club (p.left: club -> the year of the season he went) won't join its rivals that season or the next, then
## FADES seasons later he would, a little more likely each season in between. Option teams/rivals. v2's figures.
const RIVAL_SALE := 30
const FADES := 5


static func settled_text_for(c: C26Career, club: String, p: Dictionary) -> String:
	return "%s %s" % [String(p.name).to_upper(), C26Market.settled_text(c, club, p).trim_prefix("HE ")]


static func rivals_on() -> bool:
	return bool(Settings.get_value("teams", "rivals"))


static func rivals(c: C26Career, a: String, b: String) -> bool:
	return rivals_on() and a != "" and b != "" and a != b and Derbies.heat(c.club_name(a), c.club_name(b)) > 0.0


## Whether the club sells (or lends) him to the other: "" yes, else why not.
static func rival_sale(c: C26Career, from: String, to: String, p: Dictionary) -> String:
	if not rivals(c, from, to) or (hash("rival:%s:%s:%s" % [from, String(p.name), c.season.s.label]) & 0x7fffffff) % RIVAL_SALE == 0:
		return ""
	return "%s WON'T DEAL WITH THEIR RIVALS %s" % [c.name_of(from), c.name_of(to)]


## Whether he'd join the rivals of a club he left: "" yes, else why not.
static func old_rival(c: C26Career, to: String, p: Dictionary) -> String:
	var left: Dictionary = p.get("left", {})
	for id in left:
		var gone := c.year - int(left[id])
		if gone >= FADES or not rivals(c, String(id), to):
			continue
		if gone >= 2 and (hash("faded:%s:%s:%s" % [id, String(p.name), c.season.s.label]) & 0x7fffffff) % (FADES - 1) < gone - 1:
			continue
		return "%s WON'T JOIN %s'S RIVALS SO SOON AFTER LEAVING" % [String(p.name).to_upper(), c.name_of(String(id))]
	return ""


## He has left a club for good (sold or let go, not lent): p is the copy that goes on.
static func left_club(c: C26Career, p: Dictionary, from: String) -> void:
	var left: Dictionary = p.get("left", {})
	left[from] = c.year
	p.left = left


## Whether he'd go from one club to another: "" yes, else why not. pushed: his club want him to
## go, or it's a loan, so he's as ready as a keen player.
static func move_refusal(c: C26Career, from: String, to: String, p: Dictionary, pushed := false) -> String:
	var name := String(p.name).to_upper()
	if not pushed and C26Market.settled(c, p):
		return settled_text_for(c, from, p)
	var feud := old_rival(c, to, p)
	if feud != "":
		return feud
	var down := C26Market._tier_of(c, to) - C26Market._tier_of(c, from)
	var rating := PlayerRating.of_dict(p)
	if not pushed and rating >= SUPERSTAR and c.name_of(to) != SUPERCLUB:
		return "%s WOULDN'T LEAVE %s" % [name, c.name_of(from)]
	if not pushed and rating >= LOYAL and C26Abroad.league_of(c, from) == C26Abroad.league_of(c, to) and not wants_games(c, from, p):
		return "%s WON'T JOIN ANOTHER %s CLUB" % [name, C26Abroad.league_name(c, from)]
	if C26Abroad.has(c, from) != C26Abroad.has(c, to) and (hash("abroad:%s:%s" % [name, c.season.s.label]) & 0x7fffffff) % 2 == 0 and not pushed and not keen(c, from, p):
		return "%s DOESN'T WANT TO CHANGE COUNTRY" % name
	if down > 0:
		var above := rating - eleven_average(C26Market.squad(c, to))
		var divisions := "A DIVISION" if down == 1 else "%d DIVISIONS" % down
		# The quick answers first: whether he's keen takes longer to work out.
		if above > float(KEEN_ABOVE[mini(down, KEEN_ABOVE.size() - 1)]):
			return "%s WON'T DROP DOWN %s" % [name, divisions]
		if pushed or keen(c, from, p):
			return ""
		if down > 1 or above > 0.0 or (hash("down:%s:%s:%s" % [to, name, c.season.s.label]) & 0x7fffffff) % SETTLED_ONE != 0:
			return "%s IS PLAYING AND WON'T DROP DOWN %s" % [name, divisions] if not benched(c, from, p) else "%s WON'T DROP DOWN %s" % [name, divisions]
		return ""
	if rating - eleven_average(C26Market.squad(c, to)) > float(KEEN_ABOVE[0]):
		return "%s WANTS TO PLAY FOR A BIGGER CLUB" % name
	if pushed or down < 0:
		return ""
	if C26Abroad.strength(c, to) < C26Abroad.strength(c, from) * (1.0 if rating >= STAR else STRONG) and not keen(c, from, p):
		return "%s WANTS TO PLAY FOR A BIGGER CLUB" % name
	return ""


## What he thinks of joining you, for his page.
static func interest(c: C26Career, club: String, p: Dictionary) -> String:
	var no := move_refusal(c, club, c.club, p)
	if no != "":
		return "NOT INTERESTED: " + no
	if wants_games(c, club, p):
		var g := games(c, club, p)
		return "HE WANTS MORE GAMES%s: HE'D TALK TO YOU" % ("" if g.is_empty() else " (%d OF %d %s SEASON)" % [int(g[0]), int(g[1]), g[2]])
	return "HE'D TALK TO YOU"


## A rating's change for an unhappy player of yours (C26Stats.record), in tenths; a first-team
## player picked in the eleven gets over it.
static func mood(c: C26Career, club: String, p: Dictionary) -> int:
	if club != c.club or not c.unhappy.has(String(p.name)):
		return 0
	if String(c.unhappy[p.name]) == "WANTS FIRST-TEAM FOOTBALL" and int(p.shirt) >= 1 and int(p.shirt) <= 11:
		c.unhappy.erase(String(p.name))
		return 0
	return -UNHAPPY_RATING


## Whether a player at another club wants to leave it this season.
static func wants_to_leave(c: C26Career, club: String, p: Dictionary) -> bool:
	if club == c.club or on_loan(p):
		return false
	if PlayerRating.of_dict(p) >= SUPERSTAR and c.name_of(c.club) != SUPERCLUB:
		return false   # he wouldn't leave (move_refusal): Mouland's page said both (20 Dec)
	if C26Market.settled(c, p):
		return false   # he only joined this season, and can't be sold again
	var sq := C26Market.squad(c, club)
	var xi: Array = sq.get("players", []).filter(func(q): return int(q.shirt) >= 1 and int(q.shirt) <= 11)
	if xi.is_empty():
		return false
	var total := 0
	for q in xi:
		total += PlayerRating.of_dict(q)
	var avg := float(total) / xi.size()
	var r := PlayerRating.of_dict(p)
	var bench := int(p.shirt) > 11
	if not ((bench and r > avg) or r > avg + 3):
		return false
	return (hash("leave:%s:%s:%s" % [club, String(p.name), c.season.s.label]) & 0x7fffffff) % LEAVE_ONE == 0


# ---- the wish list ----

static func watched(c: C26Career, name: String) -> bool:
	return c.wishlist.has(name)


static func toggle_watch(c: C26Career, name: String) -> bool:
	if c.wishlist.has(name):
		c.wishlist.erase(name)
		return false
	c.wishlist.append(name)
	return true


## Where a player is now: {club, index} or {} (retired or gone abroad).
static func find(c: C26Career, name: String) -> Dictionary:
	for d in c.season.s.divisions:
		for id in d.teams:
			var players: Array = C26Market.squad(c, id).get("players", [])
			for i in players.size():
				if String(players[i].name) == name:
					return {"club": id, "index": i}
	for id in C26Abroad.clubs(c):
		var players: Array = C26Market.squad(c, id).get("players", [])
		for i in players.size():
			if String(players[i].name) == name:
				return {"club": id, "index": i}
	return {}
