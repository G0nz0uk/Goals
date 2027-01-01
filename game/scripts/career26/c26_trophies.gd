class_name C26Trophies
extends RefCounted
## v2 (the owner, 27 Dec: "a version for career mode if you win a cup or league"): what the player's club has won this season, and the trophy
## scene (TrophyScreen) for it. A competition is a cup's id, "po:" and the division for its play-offs (both as C26View.competitions), or
## "league:" and the division. Each is shown once, on the way back to the career (season.s.lifted), if option match/trophy_scene is on.

const Cast = preload("res://scripts/ui/trophy/cast.gd")
const Stats = preload("res://scripts/ui/trophy/stats.gd")
const SQUAD := 26


static func _division(c: C26Career, id: String) -> int:
	for di in c.season.s.divisions.size():
		if String(c.season.s.divisions[di].name) == id.substr(id.find(":") + 1):
			return di
	return -1


static func won(c: C26Career, id: String) -> bool:
	if c == null or c.club == "":
		return false
	if id.begins_with("league:"):
		var di := _division(c, id)
		return di >= 0 and c.club in c.season.s.divisions[di].teams and c.season.league_done(di) and String(c.season.table(di)[0].team) == c.club
	if id.begins_with("po:"):
		return String(_last_tie(c, id).get("winner", "")) == c.club and _stage_is_last(c, id)
	return c.season.s.cups.has(id) and C26Career._cup_winner(c.season.s.cups[id]) == c.club


static func _stage_is_last(c: C26Career, id: String) -> bool:
	var di := _division(c, id)
	return di >= 0 and c.season.s.playoffs.get(id.substr(3), {}).get("stages", []).size() == c.season.s.divisions[di].stages.size()


## The final: its tie, {} before it is drawn.
static func _last_tie(c: C26Career, id: String) -> Dictionary:
	var rounds: Array = c.season.s.playoffs.get(id.substr(3), {}).get("stages", []) if id.begins_with("po:") else c.season.s.cups[id].rounds
	return rounds[-1].ties[0] if not rounds.is_empty() and rounds[-1].ties.size() == 1 else {}


## The next to show: one won with the club's latest match and not shown yet, or "".
static func unseen(c: C26Career) -> String:
	if c.club == "" or not Settings.get_value("match", "trophy_scene"):
		return ""
	var last := C26View.club_last(c)
	if last.is_empty():
		return ""
	var all: Array = c.season.s.cups.keys()
	for d in c.season.s.divisions:
		if c.club in d.teams:
			all.append_array(["league:" + String(d.name), "po:" + String(d.name)])
	for id in all:
		if String(id) in c.season.s.get("lifted", []) or not won(c, String(id)):
			continue
		var day := 0
		for m in matches(c, String(id)):
			if m.home == c.club or m.away == c.club:
				day = maxi(day, int(m.day))
		if day >= int(last.day):     # not a cup won months ago, in a career from before this
			return String(id)
	return ""


static func seen(c: C26Career, id: String) -> void:
	c.season.s.get_or_add("lifted", []).append(id)
	c.save(C26Career.slot)


## The competition's played matches, in order: [{day, round, home, away, hg, ag, et, pens, m (as kept, with goals, cards and motm)}].
static func matches(c: C26Career, id: String) -> Array:
	var out := []
	if id.begins_with("league:"):
		for r in c.season.s.divisions[_division(c, id)].rounds:
			for m in r.matches:
				if bool(m.played):
					out.append({"day": int(r.day), "round": "", "home": m.home, "away": m.away, "hg": int(m.hg), "ag": int(m.ag), "et": false, "pens": [], "m": m})
		return out
	for r in (c.season.s.playoffs.get(id.substr(3), {}).get("stages", []) if id.begins_with("po:") else c.season.s.cups[id].rounds):
		for t in r.get("ties", []):
			for i in t.legs.size():
				var l: Dictionary = t.legs[i]
				var last: bool = i == t.legs.size() - 1
				if bool(l.played):
					out.append({"day": int(l.day), "round": String(r.name).to_upper() + (" LEG %d" % (i + 1) if t.legs.size() > 1 else ""), "home": l.home, "away": l.away,
						"hg": int(l.hg), "ag": int(l.ag), "et": bool(t.et) and last, "pens": t.pens if last else [], "m": l})
	return out


## The competition put as a Tournament, for the scene's figures (Stats.cards).
static func _as_tournament(c: C26Career, all: Array) -> Tournament:
	var t := Tournament.new()
	t.kind = "career"
	var at := {}
	for m in all:
		for id in [m.home, m.away]:
			if not at.has(id):
				at[id] = t.teams.size()
				t.teams.append({"spec": "", "name": c.name_of(id), "human": id == c.club, "id": id})
		MatchDetails.tally(t.stats, m.m, c.name_of(m.home), c.name_of(m.away))
		t.fixtures.append({"home": at[m.home], "away": at[m.away], "hg": m.hg, "ag": m.ag, "played": true, "et": m.et, "pens": m.pens, "details": {"cards": m.m.get("cards", [])}})
	return t


static func title(c: C26Career, id: String) -> String:
	if id.begins_with("league:"):
		return "%s CHAMPIONS" % id.substr(7).to_upper()
	return "%s WINNERS" % C26View.competition_name(c, id)


static func _face(c: C26Career, id: String, name: String) -> Texture2D:
	var sq := C26Market.squad(c, id)
	for p in sq.get("players", []):
		if String(p.name).to_upper() == name.to_upper():
			return PlayerFaces.of(PlayerFaces.who(p, sq))
	return null


static func _team(c: C26Career, id: String) -> TeamFile.Team:
	return C26Squads.team_for(id, c.game_name(id), {id: C26Market.squad(c, id)} if not C26Market.squad(c, id).is_empty() else {})


## Everything TrophyScreen.show wants.
static func scene(c: C26Career, id: String) -> Dictionary:
	var league := id.begins_with("league:")
	var all := matches(c, id)
	var t := _as_tournament(c, all)
	var mine := c.name_of(c.club)
	var cards := Stats.cards(t, "SEASON" if league else "COMPETITION", mine)
	if league:                       # the season's match ratings are kept: the real best, not Stats' points
		var di := _division(c, id)
		var name := id.substr(7)
		var need := maxi(roundi(c.season.s.divisions[di].rounds.size() * C26Stats.MIN_SHARE), 1)
		cards = cards.filter(func(x): return not String(x[0]).begins_with("PLAYER OF THE") and not String(x[0]).ends_with("'S BEST PLAYER"))
		var ours := C26Stats.club_players(c, c.club).filter(func(x): return int(x.apps) >= need)
		for e in [["%s'S BEST PLAYER" % mine, ours], ["PLAYER OF THE SEASON", C26Stats.form(c, name, 1, need)]]:
			if not e[1].is_empty():
				var x: Dictionary = e[1][0]
				cards.push_front([e[0], String(x.name).to_upper(), "%s   AVERAGE %s, %s" % [c.name_of(x.club), C26Stats.avg_text(int(x.avg)), Stats._some(int(x.goals), "GOAL")], c.name_of(x.club)])
		var r: Dictionary = c.season.table(di)[0]
		cards.insert(mini(2, cards.size()), ["%s'S LEAGUE SEASON" % mine, Stats._some(int(r.pts), "POINT"), "WON %d, DREW %d, LOST %d, GOALS %d-%d" % [r.w, r.d, r.l, r.gf, r.ga], ""])
	var ids := {}
	for x in t.teams:
		ids[String(x.name)] = String(x.id)
	var road := []
	if league:
		var tb := c.season.table(_division(c, id))
		for i in mini(tb.size(), 6):
			road.append("%d  %s  %s" % [i + 1, c.name_of(tb[i].team), Stats._some(int(tb[i].pts), "POINT")])
	else:
		for m in all:
			if m.home == c.club or m.away == c.club:
				road.append("%s:  %s %d-%d %s%s" % [m.round, c.name_of(m.home), m.hg, m.ag, c.name_of(m.away), (" (PENS %d-%d)" % [m.pens[0], m.pens[1]]) if m.pens.size() == 2 else (" AFTER EXTRA TIME" if m.et else "")])
	var squad = Cast.new()
	var beaten = Cast.new()
	squad.setup_team(_team(c, c.club), SQUAD)
	if not league:
		var f := _last_tie(c, id)
		beaten.setup_team(_team(c, f.b if f.a == c.club else f.a))
	return {"squad": squad, "beaten": beaten, "cards": cards.map(func(x): return x + [_face(c, ids.get(String(x[3]).to_upper(), ""), x[1]) if x[3] != "" else null]),
		"road": "      ".join(road), "kind": "league" if league else "euros", "title": title(c, id)}
