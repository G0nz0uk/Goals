class_name C26Approach
extends RefCounted
## v2 (owner, 23 Dec: "highlight that player and add to wish list or make an approach to see if the player club will allow me to talk for
## an offer or no which might take a few days for a response"): ASK HIS CLUB on a player's page. In or out of the window; the club
## answers FEWEST to MOST match days later. One that would sell names the least it would take. One that wouldn't, for a reason it can
## change its mind about (C26Market.stance's `soft`), agrees one time in LISTENS at DEAR times his price. A yes holds until the season
## ends; after a no, you can ask again in the other half of it. Every figure is v2's own.
##
## C26Career.asks: [{club, player, season, day, due}]; C26Career.answers: {"club|player": {club, player, season, day, wanted (0: no), text, fee, years}}.

const FEWEST := 2
const MOST := 4
const LISTENS := 3
const DEAR := 1.5


static func waiting(c: C26Career, club: String, name: String) -> bool:
	return c.asks.any(func(a): return String(a.player) == name and String(a.club) == club and String(a.season) == String(c.season.s.label))


## The club's answer about him, {} if there is none this season or he has moved since.
static func answer(c: C26Career, club: String, name: String) -> Dictionary:
	var a: Dictionary = c.answers.get("%s|%s" % [club, name], {})
	return a if not a.is_empty() and String(a.season) == String(c.season.s.label) else {}


## Why you can't ask: "" you can.
static func refusal(c: C26Career, club: String, index: int) -> String:
	if c.club == "" or club == c.club:
		return "HE'S YOURS"
	var players: Array = C26Market.squad(c, club).get("players", [])
	if index < 0 or index >= players.size():
		return "NO SUCH PLAYER"
	var name := String(players[index].name)
	if waiting(c, club, name):
		return "%s HAVEN'T ANSWERED YET" % c.name_of(club)
	var a := answer(c, club, name)
	if not a.is_empty() and (int(a.wanted) > 0 or _half(int(a.day)) == _half(int(c.season.s.day))):
		return "%s HAVE GIVEN THEIR ANSWER" % c.name_of(club)
	return ""


static func _half(day: int) -> int:
	return int(day >= int(C26Market.WINDOWS[1][0]))


static func send(c: C26Career, club: String, index: int) -> Dictionary:
	var no := refusal(c, club, index)
	if no != "":
		return {"ok": false, "text": no}
	var name := String(C26Market.squad(c, club).players[index].name)
	var d := int(c.season.s.day)
	c.asks.append({"club": club, "player": name, "season": c.season.s.label, "day": d,
		"due": d + FEWEST + (hash(["ask", str(c.rng.seed), club, name, c.season.s.label, d]) & 0x7fffffff) % (MOST - FEWEST + 1)})
	return {"ok": true, "text": "YOU'VE ASKED %s ABOUT %s: THEY'LL ANSWER IN A FEW DAYS" % [c.name_of(club), name]}


## Each match day (C26Career._market_day): the answers that are due.
static func day(c: C26Career) -> void:
	var left := []
	for a in c.asks:
		if String(a.season) != String(c.season.s.label):
			continue
		if int(a.due) > int(c.season.s.day):
			left.append(a)
			continue
		var r := _decide(c, String(a.club), String(a.player))
		c.answers["%s|%s" % [a.club, a.player]] = r
		c.replies.append(r.duplicate())
	c.asks = left
	for key in c.answers.keys():
		if String(c.answers[key].season) != String(c.season.s.label):
			c.answers.erase(key)


static func _decide(c: C26Career, club: String, name: String) -> Dictionary:
	var out := {"club": club, "player": name, "season": c.season.s.label, "day": int(c.season.s.day), "wanted": 0, "fee": 0, "years": -1, "text": "%s HAS LEFT %s" % [name, c.name_of(club)]}
	var players: Array = C26Market.squad(c, club).get("players", [])
	for i in players.size():
		if String(players[i].name) != name:
			continue
		var st := C26Market.stance(c, club, i)
		var yes: bool = st.for_sale
		if yes:
			out.wanted = C26Market.minimum(c, club, i, int(st.asking))
		elif st.get("soft", false) and (hash(["listens", str(c.rng.seed), club, name, c.season.s.label, _half(int(c.season.s.day))]) & 0x7fffffff) % LISTENS == 0:
			yes = true
			out.wanted = C26Deals._round(int(st.asking) * DEAR)
		if not yes:
			out.text = "%s SAY NO TO TALKS ABOUT %s: %s" % [c.name_of(club), name, String(st.reason)]
			break
		var his := C26Moves.move_refusal(c, club, c.club, players[i])
		var open := C26Market.window_open(int(c.season.s.day))
		out.text = "%s WILL TALK ABOUT %s: THEY'D TAKE %s%s%s" % [c.name_of(club), name, C26Market.money(int(out.wanted)),
			"" if open else " WHEN THE WINDOW OPENS", "" if his == "" else ". BUT " + his]
		break
	return out
