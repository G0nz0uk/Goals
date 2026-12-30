class_name CompPages
extends RefCounted
## The pages between choosing a competition and playing it (28 Dec), in both menu styles (main._c26_list):
##  - "comp_teams": the teams of a custom league or cup once chosen, with their flags, where you see who was drawn at random and
##    choose the one you play as (the owner: "I can't see who got chosen plus from this chosen list what team I choose to play as,
##    good to have a random team to play as too");
##  - "real_country", "real_comp", "real_division", "real_club": a country's own league or cup (CountryComps);
##  - "league_end": a country's league at the season's end: who goes up and down, and the next season.

const PAGES := ["comp_teams", "real_country", "real_comp", "real_division", "real_club", "league_end"]

var main
var kind := "league"             # or "cup"
# The chosen teams.
var teams: Array = []            # [{spec, name, human}]
var drawn := {}                  # spec -> the specs it was drawn from, for those picked at random
var again := Callable()          # back to the picker with these teams marked
var start := Callable()          # start.call(teams)
var _note := ""
var _place := {}
# A country's league or cup.
var country := "England"
var cup_id := ""
var division := 0
var _rng := RandomNumberGenerator.new()


func _init(owner) -> void:
	main = owner
	_rng.randomize()


func open(page: String) -> Control:
	CountryComps.refresh()   # edited since, perhaps
	match page:
		"comp_teams": return _teams()
		"real_country": return _country()
		"real_comp": return _comp()
		"real_division": return _division()
		"real_club": return _clubs()
	return _league_end()


# ---- the chosen teams ----

func choose_from(what: String, chosen: Array, random_from: Dictionary, back: Callable, begin: Callable) -> void:
	kind = what
	teams = chosen
	drawn = random_from
	again = back
	start = begin
	_note = ""
	_place = {}
	main._show("comp_teams")


## A team's cells for a list: its flag, shirt, name, league and strength.
func _cells(spec: String) -> Array:
	var t: TeamFile.Team = CountryComps.about(spec).team
	var home := TeamCatalogue.home_of(spec)
	var from := {"text": "%s%s" % [home[0], " · " + String(home[1]) if String(home[1]) not in ["", "League"] else ""] if home[0] != "" else "1992 teams", "dim": true}
	var f := TeamCatalogue.flag(home[0])
	if f:
		from.icon = f
		from.flag = true
	return [{"icon": ModernStyle.kit_icon(t) if t else null, "text": t.name if t else spec.get_slice(":", 1), "bold": true}, from, {"rating": CountryComps.strength(spec)}]


const _TEAM_COLS := [{"title": "TEAM", "w": 3.0}, {"title": "FROM", "w": 3.4}, {"title": "RATING", "px": 80, "align": 1}]


func _line(spec: String, name: String) -> String:
	var home := TeamCatalogue.home_of(spec)
	return "%s  (%s)  %d" % [name.to_upper(), String(home[0]).to_upper() if home[0] != "" else "1992", CountryComps.strength(spec)]


func _teams() -> Control:
	var list = main._c26_list()
	if teams.is_empty():
		list.title = "NO TEAMS CHOSEN"
		list.buttons = [["back", "BACK"]]
		list.chosen.connect(func(_id): main._show(kind))
		return list
	var modern: bool = main._c26_cols(list, _TEAM_COLS + [{"title": "PLAYED BY", "px": 120, "align": 1}])
	var yours := teams.filter(func(t): return bool(t.human))
	list.title = "THE %d TEAMS" % teams.size()
	for t in teams:
		list.rows.append({"text": ("YOU: " if bool(t.human) else "") + _line(t.spec, t.name), "mine": bool(t.human),
			"cells": _cells(t.spec) + [{"text": "You" if bool(t.human) else "Computer", "dim": not bool(t.human), "bold": bool(t.human)}]})
	var said: String = _note if _note != "" else ("Choose the team you play as" if yours.is_empty() else
		"You play as " + ", ".join(yours.map(func(t): return String(t.name))))
	if modern:
		list.subtitle = said
		list.footer = ["Choose a team to play as it, again to give it back to the computer"]
	else:
		list.footer = [said.to_upper()]
	list.selectable = true
	list.top_buttons = [["mine", "RANDOM TEAM FOR ME"]] + ([["again", "DRAW AGAIN"]] if not drawn.is_empty() else [])
	list.buttons = [["start", "START THE %s" % kind.to_upper()], ["back", "BACK"]]
	list.row_chosen.connect(func(i: int):
		if i >= 0 and i < teams.size():
			teams[i].human = not bool(teams[i].human)
			_again(list))
	list.chosen.connect(_teams_choice.bind(list))
	_go(list)
	return list


func _teams_choice(id: String, list) -> void:
	match id:
		"mine":
			random_mine()
			_again(list)
		"again":
			draw_again()
			_again(list)
		"start":
			start.call(teams)
		_:
			again.call()


## The page drawn anew where it was.
func _again(list) -> void:
	if list.has_method("place"):
		_place = list.place()
	else:
		_place = {"scroll": list.scroll}
	main._show("comp_teams")


func _go(list) -> void:
	if _place.is_empty():
		return
	if list.has_method("go_to"):
		list.go_to(_place)
	else:
		list.scroll = int(_place.get("scroll", 0))
	_place = {}


## One of them for you, at random.
func random_mine() -> void:
	var was := teams.filter(func(t): return bool(t.human))
	var from := teams.filter(func(t): return was.size() != 1 or t != was[0])
	if from.is_empty():
		return
	for t in teams:
		t.human = false
	from[_rng.randi_range(0, from.size() - 1)].human = true
	_note = ""


## Others in place of the teams picked at random, from where each was drawn; the ones you chose, and yours, stay.
func draw_again() -> void:
	var left := teams.filter(func(t): return drawn.has(t.spec) and not bool(t.human)).size()
	_note = "" if left > 0 else "Every team was chosen by you, or is yours"
	var used := {}
	for t in teams:
		used[t.spec] = true
	for i in teams.size():
		var spec: String = teams[i].spec
		if not drawn.has(spec) or bool(teams[i].human):
			continue
		var from: Array = (drawn[spec] as Array).filter(func(s): return not used.has(s))
		if from.is_empty():
			continue   # the whole division is in
		var to: String = from[_rng.randi_range(0, from.size() - 1)]
		used.erase(spec)
		used[to] = true
		drawn[to] = drawn[spec]
		drawn.erase(spec)
		teams[i] = {"spec": to, "name": String(CountryComps.about(to).name), "human": false}


# ---- a country's league or cup ----

func begin(what: String) -> void:
	kind = what
	main._start_levels = MatchLevels.options()
	main._show("real_country")


func _country() -> Control:
	var list = main._c26_list()
	list.title = "CHOOSE A COUNTRY"
	var all := CountryComps.countries()
	var modern: bool = main._c26_cols(list, [{"title": "COUNTRY", "w": 2.4}, {"title": "DIVISIONS" if kind == "league" else "CUPS", "w": 3.0}, {"title": "CLUBS", "px": 90, "align": 1}])
	for c in all:
		var clubs := CountryComps._clubs(c.divisions).size()
		var what := ("%d division%s" % [c.divisions.size(), "s, up and down" if c.divisions.size() > 1 else ""]) if kind == "league" else ", ".join(CountryComps.cups(c.country).map(func(x): return String(x.name)))
		var name_cell := {"text": String(c.country), "bold": true}
		var f := TeamCatalogue.flag(c.country)
		if f:
			name_cell.icon = f
			name_cell.flag = true
		list.rows.append({"text": "%s  ·  %s" % [String(c.country).to_upper(), what.to_upper()], "mine": c.country == country, "cells": [name_cell, {"text": what, "dim": true}, {"text": str(clubs), "dim": true}]})
	if modern:
		list.subtitle = "Season after season, with promotion and relegation" if kind == "league" else "Its own cup, to play for as one of its clubs"
	list.selectable = true
	list.buttons = [["random", "RANDOM CLUB"], ["back", "BACK"]]
	list.row_chosen.connect(func(i: int):
		if i >= 0 and i < all.size():
			country = all[i].country
			cup_id = "cup"
			division = 0
			if kind == "cup" and CountryComps.cups(country).size() > 1:
				main._show("real_comp")
			else:
				main._show("real_division" if _divs().size() > 1 else "real_club"))
	list.chosen.connect(func(id: String):
		if id == "random" and not all.is_empty():
			country = all[_rng.randi_range(0, all.size() - 1)].country
			var of := CountryComps.cups(country)
			cup_id = String(of[_rng.randi_range(0, of.size() - 1)].id)
			var specs := CountryComps._clubs(_divs())
			_start(specs[_rng.randi_range(0, specs.size() - 1)])
		else:
			main._show(kind))
	return list


func _divs() -> Array:
	return CountryComps.divisions(country) if kind == "league" else CountryComps.cup_divisions(country, cup_id)


func _comp() -> Control:
	var list = main._c26_list()
	var all := CountryComps.cups(country)
	list.title = country.to_upper()
	main._c26_cols(list, [{"title": "CUP", "w": 2.0}, {"title": "", "w": 4.0}, {"title": "CLUBS", "px": 90, "align": 1}])
	for c in all:
		list.rows.append({"text": "%s  ·  %d CLUBS" % [String(c.name).to_upper(), c.clubs], "cells": [{"text": c.name, "bold": true}, {"text": c.detail, "dim": true}, {"text": str(c.clubs), "dim": true}]})
	list.selectable = true
	list.buttons = [["back", "BACK"]]
	list.row_chosen.connect(func(i: int):
		if i >= 0 and i < all.size():
			cup_id = all[i].id
			division = 0
			main._show("real_division"))
	list.chosen.connect(func(_id): main._show("real_country"))
	return list


func _division() -> Control:
	var list = main._c26_list()
	var divs := _divs()
	list.title = "%s: YOUR CLUB'S DIVISION" % country.to_upper()
	main._c26_cols(list, [{"title": "LEVEL", "px": 80, "align": 1}, {"title": "DIVISION", "w": 3.0}, {"title": "CLUBS", "px": 90, "align": 1}, {"title": "UP / DOWN", "px": 120, "align": 1}])
	var moves := CountryComps.exchange(country)
	for i in divs.size():
		var n := TeamCatalogue.specs(divs[i].files).size()
		var change := "%s / %s" % [str(moves[i - 1]) if i > 0 else "-", str(moves[i]) if i < moves.size() else "-"]
		list.rows.append({"text": "%s  ·  %d CLUBS" % [String(divs[i].title).to_upper(), n],
			"cells": [{"text": str(i + 1), "dim": true}, {"text": String(divs[i].title), "bold": true}, {"text": str(n), "dim": true}, {"text": change if kind == "league" else "", "dim": true}]})
	if kind == "league":
		list.footer = ["CLUBS GO UP AND DOWN BY THEIR PLACE IN THE TABLE: NO PLAY-OFFS"]
	list.selectable = true
	list.buttons = [["back", "BACK"]]
	list.row_chosen.connect(func(i: int):
		if i >= 0 and i < divs.size():
			division = i
			main._show("real_club"))
	list.chosen.connect(func(_id): main._show("real_comp" if kind == "cup" and CountryComps.cups(country).size() > 1 else "real_country"))
	return list


func _clubs() -> Control:
	var list = main._c26_list()
	var divs := _divs()
	division = clampi(division, 0, maxi(divs.size() - 1, 0))
	var specs := TeamCatalogue.specs(divs[division].files) if not divs.is_empty() else []
	var rated := {}
	for s in specs:
		rated[s] = CountryComps.strength(s)
	specs.sort_custom(func(a, b): return rated[a] > rated[b] if rated[a] != rated[b] else a < b)
	list.title = "CHOOSE YOUR CLUB"
	var modern: bool = main._c26_cols(list, _TEAM_COLS)
	for s in specs:
		list.rows.append({"text": _line(s, String(_name(s))), "cells": _cells(s)})
	if modern:
		list.subtitle = "%s  ·  strongest first" % (String(divs[division].title) if not divs.is_empty() and divs.size() > 1 else country)
	list.selectable = true
	list.buttons = [["random", "RANDOM CLUB"]] + main._level_buttons() + [["back", "BACK"]]
	main._light_level(list)
	_go(list)
	list.row_chosen.connect(func(i: int):
		if i >= 0 and i < specs.size():
			_start(specs[i]))
	list.chosen.connect(func(id: String):
		if main._level_pressed(id):
			_place = list.place() if list.has_method("place") else {"scroll": list.scroll}
			main._show("real_club")
		elif id == "random" and not specs.is_empty():
			_start(specs[_rng.randi_range(0, specs.size() - 1)])
		else:
			main._show("real_division" if divs.size() > 1 else "real_comp" if kind == "cup" and CountryComps.cups(country).size() > 1 else "real_country"))
	return list


func _name(spec: String) -> String:
	return String(CountryComps.about(spec).name)


func _start(spec: String) -> void:
	if kind == "league":
		CountryComps.league(country, _division_of(spec), spec, main._start_levels).save()
		main._show("league_table")
	else:
		CountryComps.cup(country, cup_id, spec, main._start_levels).save()
		main._cup_round = -1
		main._show("cup_table")


func _division_of(spec: String) -> int:
	var divs := CountryComps.divisions(country)
	for i in divs.size():
		if spec.get_slice(":", 0) in divs[i].files:
			return i
	return 0


# ---- the season's end ----

func _league_end() -> Control:
	var l := League.load_from()
	var list = main._c26_list()
	if l == null or l.country == "" or not l.completed():
		list.title = "THE SEASON ISN'T OVER"
		list.buttons = [["back", "BACK"]]
		list.chosen.connect(func(_id): main._show("league_table" if l else "league"))
		return list
	list.title = "%s: SEASON %d IS OVER" % [l.country.to_upper(), l.season]
	var ends := CountryComps.final_tables(l)
	var names := func(from: Array) -> String: return ", ".join(from.map(func(t): return String(t.name)))
	for i in ends.size():
		var e: Dictionary = ends[i]
		var order: Array = e.order
		var mine := func(from: Array) -> bool: return from.any(func(t): return bool(t.human))
		list.rows.append({"text": String(e.title).to_upper(), "heading": true})
		list.rows.append({"text": "Champions: " + String(order[0].name), "mine": mine.call(order.slice(0, 1))})
		if int(e.up) > 0:
			_long(list, "Up: ", CountryComps.going_up(e, i), names, mine)
		if int(e.down) > 0:
			_long(list, "Down: ", order.slice(order.size() - int(e.down)), names, mine)
	var place := l.place_of_human()
	if place > 0:
		var zone := l.zone(place - 1)
		var mine_up := CountryComps.going_up(ends[l.division], l.division).any(func(t): return bool(t.human))
		list.footer = ["You finished number %d in the %s%s" % [place, String(l.ladder[l.division].title), ": champions" if place == 1 else ""]
			+ ("" if zone == "" or (zone == "up" and l.division == 0) else ((", and go up" if mine_up else ", but a club's second team can't go up") if zone == "up" else ", and go down"))]
	list.buttons = [["next", "SEASON %d" % (l.season + 1)], ["back", "BACK TO THE TABLE"]]
	list.chosen.connect(func(id: String):
		if id == "next":
			CountryComps.next_season(l)
			l.save()
		main._show("league_table"))
	return list


func _long(list, word: String, from: Array, names: Callable, mine: Callable) -> void:
	list.rows.append({"text": word + String(names.call(from)), "mine": mine.call(from)})
