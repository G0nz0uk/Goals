extends Control
## The modern style's team picker (owner, 5 Dec: "allow all 2026/27 teams in friendly and custom
## leagues and forget the old teams", "make the menus look even better"). Used by Single Match
## and the League in the modern menu style; the original-style picker (amiga/teams_picker.gd)
## stays for Menu style ORIGINAL. Same signals and use as that picker.
##  - countries down the left (TeamCatalogue: England first), the country's divisions as tabs;
##  - the teams as cards: kit (the disk's kit icons in the team's colours), name, rating
##    (TeamCatalogue.rating, v2's own figure);
##  - typing searches every team in every list (Backspace edits, Escape clears);
##  - one team (want 0): choosing a team picks it;
##  - the League (want > 0): a team is marked CPU, then YOU (a human team: the original's C and
##    J), then cleared; DONE once enough are marked.
## Keys and pad: arrows move over the cards, left from the first column to the countries;
## Page Up / Page Down or L1 / R1 change the division; Start or DONE finishes a league choice.

signal picked(spec: String)
signal picked_many(teams: Array)
signal cancelled

var title := "Choose a team"
var subtitle := ""
var want := 0                    # league: teams to choose (0: one team)
## v2 (owner, 5 Dec: "choose the country and which league and teams"): ADD THIS LEAGUE marks every
## team of the division shown, strongest first. With grow_to > 0 (the League) the number of teams
## grows to fit, up to grow_to; otherwise (the Cup) it fills up to `want`. CLEAR unmarks all.
var grow_to := 0
var _want_start := 0
var files: Array = Teams.match_files()

var _countries: Array = []
var _ci := 0                     # country shown
var _di := 0                     # division shown
var _teams: Array = []           # [{spec, team, comp}] on show
var _selected_spec := ""
var _marks := {}                 # spec -> "C" / "J", in the order chosen
var _names := {}                 # spec -> team name
var drawn := {}                  # spec -> the teams it was drawn from, for those picked at random (CompPages)
var _query := ""
var _everything: Array = []      # every team, for searching (built on the first search)

var _zone := "teams"             # where keys and pad act: "countries", "teams", "buttons"
var _focus := 0                  # focused card, country or button
var _scroll := 0                 # grid scroll (rows)
var _cscroll := 0                # country list scroll
var _hover := ""                 # "card:i", "country:i", "tab:i", "button:id"

var _u := 1.0
var _cards: Array = []           # [Rect2] for _teams (only those on screen are set)
var _cols := 3
var _grid := Rect2()
var _list := Rect2()
var _country_rects: Array = []   # [[i, Rect2]]
var _tab_rects: Array = []       # [[i, Rect2]]
var _buttons: Array = []         # [[id, Rect2, text, primary]]
var _ratings := {}
var _counts := {}


func setup(spec: String, heading := "") -> void:
	if heading != "":
		subtitle = heading
	_countries = TeamCatalogue.countries(files)
	var file := spec.get_slice(":", 0)
	for c in _countries.size():
		for d in _countries[c].divisions.size():
			if file in _countries[c].divisions[d].files:
				_ci = c
				_di = d
	_selected_spec = spec if spec.get_slice(":", 1) != "" else ""
	_load()
	for i in _teams.size():
		if _teams[i].spec == _selected_spec:
			_focus = i


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	resized.connect(_on_resized)
	if _countries.is_empty():
		setup("")
	grab_focus.call_deferred()
	_on_resized.call_deferred()


func _on_resized() -> void:
	_layout()
	_scroll_to(_focus)
	queue_redraw()


func _load() -> void:
	_teams = []
	if _query != "":
		if _everything.is_empty():
			for c in _countries:
				for d in c.divisions:
					for f in d.files:
						var originals := Teams.original(f)
						var edited := Teams.load_file(f)
						for i in edited.size():
							_everything.append({"spec": "%s:%s" % [f, originals[i].name], "team": edited[i],
								"comp": "%s · %s" % [c.country, d.title]})
		var q := _query.to_lower()
		for e in _everything:
			if q in String(e.team.name).to_lower():
				_teams.append(e)
		_teams.sort_custom(func(a, b): return String(a.team.name).to_lower().begins_with(q) and not String(b.team.name).to_lower().begins_with(q))
	elif not _countries.is_empty():
		var d: Dictionary = _countries[_ci].divisions[_di]
		for f in d.files:
			var originals := Teams.original(f)
			var edited := Teams.load_file(f)
			for i in edited.size():
				_teams.append({"spec": "%s:%s" % [f, originals[i].name], "team": edited[i], "comp": ""})
		_teams.sort_custom(func(a, b): return String(a.team.name).naturalnocasecmp_to(String(b.team.name)) < 0)
	for e in _teams:
		_names[e.spec] = e.team.name
	_focus = clampi(_focus, 0, maxi(_teams.size() - 1, 0))
	_scroll = 0


func _rating(e: Dictionary) -> int:
	if not _ratings.has(e.spec):
		_ratings[e.spec] = TeamCatalogue.rating(e.team, e.spec)
	return _ratings[e.spec]


func _count(c: Dictionary) -> int:
	if not _counts.has(c.country):
		var n := 0
		for d in c.divisions:
			for f in d.files:
				n += Teams.original(f).size()
		_counts[c.country] = n
	return _counts[c.country]


# ---- layout and drawing ----

func _layout() -> void:
	_u = ModernStyle.unit(size)
	var m := 40 * _u
	var top := 120 * _u
	var bottom := size.y - 126 * _u   # several teams: a line for the count above the buttons
	_list = Rect2(m, top, 270 * _u, bottom - top)
	var gx := _list.end.x + 20 * _u
	_grid = Rect2(gx, top + 54 * _u, size.x - m - gx, bottom - top - 54 * _u)
	_cols = clampi(int(_grid.size.x / (300 * _u)), 2, 5)
	# Buttons.
	_buttons = [["back", "BACK", false]]
	if want > 0:
		_buttons.append(["done", "DONE", true])
	var bw := 200 * _u
	var bh := 48 * _u
	var y := size.y - 72 * _u
	var out := []
	var gap := 12 * _u
	bw = 150 * _u
	out.append([_buttons[0][0], Rect2(m, y, bw, bh), _buttons[0][1], _buttons[0][2]])
	# At random (28 Dec, the owner: "when choosing a team add a random team option, this makes it fun", and "just for that country and
	# all its leagues too"): from the division shown, its country, or every team.
	var random := [["random", "RANDOM, DIVISION" if _query == "" else "RANDOM, FOUND"], ["random_country", "RANDOM, COUNTRY"], ["random_any", "RANDOM, ANY"]]
	if want > 0:
		# v2 (owner, 8 Dec: the Cup's "ADD THIS LEAGUE" was odd, and teams from any league or
		# country, random from all of them): in the League it adds the division shown; in the
		# Cup it fills the places left with the division's strongest teams. RANDOM picks from
		# the division shown (then its country), RANDOM, ANY from every country's teams.
		var whole := "ADD THESE TEAMS" if _query != "" else ("ADD THIS DIVISION" if grow_to > 0 else "FILL FROM HERE")
		# Between BACK and DONE, as wide as there is room for.
		var between := [["whole", whole]] + random + [["clear", "CLEAR"]]
		var mw := minf(200 * _u, (size.x - 2 * m - 2 * bw - (between.size() + 1) * gap) / between.size())
		for i in between.size():
			out.append([between[i][0], Rect2(size.x / 2.0 + (i - between.size() / 2.0) * (mw + gap) + gap / 2.0, y, mw, bh), between[i][1], false])
		out.append(["done", Rect2(size.x - m - bw, y, bw, bh), "DONE", _marks.size() == want])
	else:
		for i in 3:
			out.append([random[i][0], Rect2(size.x - m - (3 - i) * 220 * _u - (2 - i) * gap, y, 220 * _u, bh), random[i][1], false])
	_buttons = out


func _card_h() -> float:
	return 66 * _u


func _visible_rows() -> int:
	return maxi(int((_grid.size.y - 16 * _u) / (_card_h() + 10 * _u)), 1)


func _country_h() -> float:
	return 40 * _u


func _visible_countries() -> int:
	return maxi(int((_list.size.y - 16 * _u) / _country_h()), 1)


func _draw() -> void:
	_layout()
	ModernStyle.page(self, size)
	var m := 40 * _u
	# Title, subtitle and the search field.
	ModernStyle.text(self, Rect2(m, 30 * _u, size.x * 0.5, 46 * _u), title, 36 * _u, ModernStyle.TEXT, 0)
	if subtitle != "":
		ModernStyle.text(self, Rect2(m, 74 * _u, size.x * 0.5, 24 * _u), subtitle, 18 * _u, ModernStyle.DIM, 0)
	draw_rect(Rect2(m, 102 * _u, 64 * _u, 3 * _u), ModernStyle.ACCENT)
	var search := Rect2(size.x - m - 380 * _u, 44 * _u, 380 * _u, 46 * _u)
	ModernStyle.field(self, search, _query, "Type a team's name to search", _u, _query != "")
	# Countries.
	ModernStyle.box(self, _list, ModernStyle.CARD, 14 * _u, ModernStyle.CARD_EDGE, 1.0)
	_country_rects = []
	var n := _visible_countries()
	_cscroll = clampi(_cscroll, 0, maxi(_countries.size() - n, 0))
	for k in mini(n, _countries.size() - _cscroll):
		var i := k + _cscroll
		var r := Rect2(_list.position.x + 8 * _u, _list.position.y + 8 * _u + k * _country_h(), _list.size.x - 22 * _u, _country_h() - 4 * _u)
		_country_rects.append([i, r])
		var on := i == _ci and _query == ""
		var focused := _zone == "countries" and i == _ci and has_focus()
		if on:
			ModernStyle.box(self, r, ModernStyle.HEADING, 8 * _u, ModernStyle.ACCENT if focused else Color(0, 0, 0, 0), 1.5 * _u if focused else 0.0)
			draw_rect(Rect2(r.position.x, r.position.y + 8 * _u, 4 * _u, r.size.y - 16 * _u), ModernStyle.ACCENT)
		elif _hover == "country:%d" % i:
			ModernStyle.box(self, r, ModernStyle.ROW_HOVER, 8 * _u)
		var c: Dictionary = _countries[i]
		ModernStyle.text(self, r.grow_individual(-16 * _u, 0, -60 * _u, 0), c.country, 18 * _u, ModernStyle.TEXT if on else Color(1, 1, 1, 0.82), 0)
		ModernStyle.text(self, Rect2(r.end.x - 56 * _u, r.position.y, 46 * _u, r.size.y), str(_count(c)), 14 * _u, ModernStyle.DIM, 2)
	_scrollbar(_list, _countries.size(), n, _cscroll)
	# Division tabs, or the search's heading.
	_tab_rects = []
	var ty := _list.position.y
	if _query != "":
		ModernStyle.text(self, Rect2(_grid.position.x + 4 * _u, ty, _grid.size.x, 42 * _u),
			"%d teams match \"%s\"   ·   Escape clears the search" % [_teams.size(), _query], 18 * _u, ModernStyle.DIM, 0)
	elif not _countries.is_empty():
		var x := _grid.position.x
		var divs: Array = _countries[_ci].divisions
		var widths := divs.map(func(d): return ModernStyle.font().get_string_size(String(d.title), HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * _u)).x + 40 * _u)
		var shown := tab_page(widths, 10 * _u, _grid.size.x, 46 * _u, _di)
		if shown.x > 0:   # more to the left (19 Dec, England's eleven divisions)
			_tab_arrow(Rect2(x, ty, 36 * _u, 42 * _u), "<", shown.x - 1)
			x += 46 * _u
		for i in range(shown.x, shown.y):
			var s: String = divs[i].title
			var r := Rect2(x, ty, widths[i], 42 * _u)
			_tab_rects.append([i, r])
			var on := i == _di
			ModernStyle.box(self, r, ModernStyle.ACCENT if on else (ModernStyle.BUTTON_HOVER if _hover == "tab:%d" % i else ModernStyle.BUTTON), r.size.y / 2.0)
			ModernStyle.text(self, r, s, 17 * _u, ModernStyle.DARK_TEXT if on else ModernStyle.TEXT, 1)
			x = r.end.x + 10 * _u
		if shown.y < divs.size():
			_tab_arrow(Rect2(x, ty, 36 * _u, 42 * _u), ">", shown.y)
			x += 46 * _u
		if divs.size() > 1 and _grid.end.x - x > 80 * _u:
			ModernStyle.text(self, Rect2(x + 6 * _u, ty, maxf(_grid.end.x - x - 6 * _u, 0), 42 * _u), "PgUp / PgDn", 14 * _u, ModernStyle.DIM, 2)
	# Team cards.
	ModernStyle.box(self, _grid, ModernStyle.CARD, 14 * _u, ModernStyle.CARD_EDGE, 1.0)
	_cards = []
	_cards.resize(_teams.size())
	var inner := _grid.grow_individual(-12 * _u, -8 * _u, -26 * _u, -8 * _u)
	var gap := 10 * _u
	var cw := (inner.size.x - gap * (_cols - 1)) / _cols
	var rows := ceili(_teams.size() / float(_cols))
	var vis := _visible_rows()
	_scroll = clampi(_scroll, 0, maxi(rows - vis, 0))
	for i in _teams.size():
		var row := i / _cols - _scroll
		if row < 0 or row >= vis:
			continue
		var r := Rect2(inner.position.x + (i % _cols) * (cw + gap), inner.position.y + row * (_card_h() + gap), cw, _card_h())
		_cards[i] = r
		_card(r, i)
	if _teams.is_empty():
		ModernStyle.text(self, _grid, "No teams" if _query == "" else "No team's name has \"%s\" in it" % _query, 20 * _u, ModernStyle.DIM, 1)
	_scrollbar(_grid, rows, vis, _scroll)
	# Bottom bar.
	var info := ""
	if want > 0:
		var yours := []
		for s in _marks:
			if _marks[s] == "J":
				yours.append(_names.get(s, s.get_slice(":", 1)))
		info = "%d of %d chosen.  %s" % [_marks.size(), want, ("Yours: " + ", ".join(yours)) if not yours.is_empty() else
			"Choose a team once for the computer (CPU), twice for yours (YOU). Teams stay chosen when you change country or division."]
		ModernStyle.text(self, Rect2(m, size.y - 120 * _u, size.x - 2 * m, 28 * _u), info, 16 * _u, ModernStyle.DIM, 1)
	else:
		info = "Choose a team: click it, or the arrows and fire.  Escape goes back."
		ModernStyle.text(self, Rect2(m, size.y - 120 * _u, size.x - 2 * m, 28 * _u), info, 16 * _u, ModernStyle.DIM, 1)
	for i in _buttons.size():
		var b: Array = _buttons[i]
		var lit: bool = _hover == "button:" + b[0] or (_zone == "buttons" and _focus == i and has_focus())
		ModernStyle.button(self, b[1], b[2], _u, lit, b[3])


func _card(r: Rect2, i: int) -> void:
	var e: Dictionary = _teams[i]
	var t: TeamFile.Team = e.team
	var mark: String = _marks.get(e.spec, "")
	var focused := _zone == "teams" and i == _focus and has_focus()
	var hover := _hover == "card:%d" % i
	var chosen: bool = e.spec == _selected_spec and want == 0
	var fill := ModernStyle.BUTTON_HOVER if hover or focused else Color(1, 1, 1, 0.05)
	if mark != "" or chosen:
		fill = Color(ModernStyle.ACCENT, 0.22)
	ModernStyle.box(self, r, fill, 10 * _u, ModernStyle.ACCENT if focused or chosen else Color(1, 1, 1, 0.06), (2.0 if focused else 1.0) * _u)
	var icon := ModernStyle.kit_icon(t)
	var ih := r.size.y - 22 * _u
	var iw := ih * 27.0 / 23.0
	if icon:
		draw_texture_rect(icon, Rect2(r.position.x + 12 * _u, r.position.y + 11 * _u, iw, ih), false)
	var tx := r.position.x + 22 * _u + iw
	var tag_w := 52 * _u
	var name_r := Rect2(tx, r.position.y + (6 * _u if e.comp != "" else 0.0), r.end.x - tx - tag_w - 18 * _u, r.size.y - (28 * _u if e.comp != "" else 0.0))
	ModernStyle.text(self, name_r, t.name, 19 * _u, ModernStyle.TEXT, 0)
	if e.comp != "":
		ModernStyle.text(self, Rect2(tx, r.position.y + 36 * _u, name_r.size.x, 22 * _u), e.comp, 14 * _u, ModernStyle.DIM, 0)
	var tr := Rect2(r.end.x - tag_w - 10 * _u, r.get_center().y - 13 * _u, tag_w, 26 * _u)
	if mark != "":
		ModernStyle.tag(self, tr, "YOU" if mark == "J" else "CPU", _u, ModernStyle.ACCENT if mark == "J" else Color8(0x3f, 0xbf, 0x6f), ModernStyle.DARK_TEXT)
	else:
		var rt := _rating(e)
		ModernStyle.tag(self, tr, str(rt), _u, Color(1, 1, 1, 0.1).lerp(Color(ModernStyle.ZONES.up, 0.45), clampf((rt - 40) / 40.0, 0, 1)))


func _scrollbar(area: Rect2, total: int, shown: int, at: int) -> void:
	if total <= shown:
		return
	var track := Rect2(area.end.x - 14 * _u, area.position.y + 12 * _u, 5 * _u, area.size.y - 24 * _u)
	ModernStyle.box(self, track, Color(1, 1, 1, 0.06), 3 * _u)
	var h := maxf(track.size.y * shown / total, 24 * _u)
	var y := track.position.y + (track.size.y - h) * at / maxf(total - shown, 1)
	ModernStyle.box(self, Rect2(track.position.x, y, track.size.x, h), Color(1, 1, 1, 0.35), 3 * _u)


# ---- input ----

## Which tabs to show, [from, to): as many as fit in `room` with an arrow (its width) at a side that has more, a page
## at a time, the page with tab `at` on it.
static func tab_page(widths: Array, gap: float, room: float, arrow: float, at: int) -> Vector2i:
	var from := 0
	while true:
		var x := arrow if from > 0 else 0.0
		var to := from
		while to < widths.size() and (to == from or x + float(widths[to]) + (arrow + gap if to + 1 < widths.size() else 0.0) <= room):
			x += float(widths[to]) + gap
			to += 1
		if at < to or to >= widths.size():
			return Vector2i(from, to)
		from = to
	return Vector2i.ZERO


func _tab_arrow(r: Rect2, sign: String, to: int) -> void:
	_tab_rects.append([to, r])
	ModernStyle.box(self, r, ModernStyle.BUTTON_HOVER if _hover == "tab:%d" % to else ModernStyle.BUTTON, r.size.y / 2.0)
	ModernStyle.text(self, r, sign, 17 * _u, ModernStyle.TEXT, 1)


func _hit(p: Vector2) -> String:
	for b in _buttons:
		if (b[1] as Rect2).has_point(p):
			return "button:" + b[0]
	for c in _country_rects:
		if (c[1] as Rect2).has_point(p):
			return "country:%d" % c[0]
	for t in _tab_rects:
		if (t[1] as Rect2).has_point(p):
			return "tab:%d" % t[0]
	for i in _cards.size():
		if _cards[i] is Rect2 and (_cards[i] as Rect2).has_point(p):
			return "card:%d" % i
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _hit(event.position)
		if h != _hover:
			_hover = h
			queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var d := -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
			if _list.has_point(event.position):
				_cscroll += d
			else:
				_scroll += d
			queue_redraw()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_click(_hit(event.position))
		accept_event()
		return
	if _type(event):
		accept_event()
		return
	if _keys(event):
		accept_event()
		queue_redraw()


func _click(h: String) -> void:
	if h == "":
		return
	var id := h.get_slice(":", 0)
	var i := int(h.get_slice(":", 1)) if id != "button" else 0
	match id:
		"button":
			_button(h.get_slice(":", 1))
		"country":
			_show_country(i)
			_zone = "countries"
		"tab":
			_di = i
			_load()
			_zone = "teams"
		"card":
			_zone = "teams"
			_focus = i
			_choose(i)
	queue_redraw()


func _button(id: String) -> void:
	if id == "back":
		cancelled.emit()
	elif id == "done":
		_done()
	elif id == "whole":
		add_division()
	elif id == "random":
		random_press("here")
	elif id == "random_country":
		random_press("country")
	elif id == "random_any":
		random_press("any")
	elif id == "clear":
		_marks.clear()
		drawn.clear()
		if _want_start > 0:
			want = _want_start
			if title.begins_with("Choose "):
				title = "Choose %d teams" % want
		queue_redraw()


## RANDOM (owner, 5 Dec: "the computer to randomly pick the teams ... in your chosen country /
## league"): fills the places left with teams picked at random from the division shown (or the
## search's teams), then, if it hasn't enough, from the rest of its country. any (owner, 8 Dec):
## from every team of every country. from: "here", "country" (28 Dec: all its divisions at once) or "any".
func add_random(from := "here") -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for pool in _pools(from):
		var left: Array = pool.filter(func(sp): return not _marks.has(sp))
		while _marks.size() < want and not left.is_empty():
			var spec: String = left.pop_at(rng.randi_range(0, left.size() - 1))
			_marks[spec] = "C"
			_names[spec] = spec.get_slice(":", 1)
			drawn[spec] = pool
	queue_redraw()


func _pools(from: String) -> Array:
	if from == "any":
		return [TeamCatalogue.pool(_countries)]
	var here := _teams.map(func(e): return e.spec)
	var country := TeamCatalogue.pool(_countries, String(_countries[_ci].country)) if not _countries.is_empty() else []
	return [country] if from == "country" else [here] if _query != "" else [here, country]


## A random button: one team is picked straight away; for several, once the places are full, on to the page that shows them.
func random_press(from: String) -> void:
	if want > 0:
		add_random(from)
		_done()
		return
	for pool in _pools(from):
		if not pool.is_empty():
			picked.emit(String(pool[randi() % pool.size()]))
			return


## Back from the page of the chosen teams: as they were.
func restore(teams: Array, random_from: Dictionary) -> void:
	if want != teams.size() and _want_start == 0:
		_want_start = want
	want = teams.size()
	if title.begins_with("Choose "):
		title = "Choose %d teams" % want
	for t in teams:
		_marks[t.spec] = "J" if bool(t.human) else "C"
		_names[t.spec] = t.name
	drawn = random_from


## Marks the division shown (or the search's teams), strongest first (ADD THIS LEAGUE).
func add_division() -> void:
	var list := _teams.duplicate()
	list.sort_custom(func(a, b): return _rating(a) > _rating(b))
	var fresh := list.filter(func(e): return not _marks.has(e.spec))
	if _want_start == 0:
		_want_start = want
	if grow_to > 0:
		want = clampi(_marks.size() + fresh.size(), 2, grow_to)
		if title.begins_with("Choose "):
			title = "Choose %d teams" % want
	for e in fresh:
		if _marks.size() >= want:
			break
		_marks[e.spec] = "C"
	queue_redraw()


func _show_country(i: int) -> void:
	_query = ""
	_ci = clampi(i, 0, _countries.size() - 1)
	_di = 0
	_focus = 0
	_load()
	if _ci < _cscroll:
		_cscroll = _ci
	elif _ci >= _cscroll + _visible_countries():
		_cscroll = _ci - _visible_countries() + 1


## Search typing: letters, digits, space (after the first letter), Backspace; Escape clears.
func _type(event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed):
		return false
	if event.keycode == KEY_BACKSPACE and _query != "":
		_query = _query.left(-1)
	elif event.keycode == KEY_ESCAPE and _query != "":
		_query = ""
	elif event.unicode > 32 and event.unicode < 0x2000 and not event.ctrl_pressed and not event.alt_pressed and _query.length() < 24:
		_query += char(event.unicode)
	elif event.unicode == 32 and _query != "":
		_query += " "
	else:
		return false
	_focus = 0
	_zone = "teams"
	_load()
	queue_redraw()
	return true


func _keys(event: InputEvent) -> bool:
	var page_key: bool = event is InputEventKey and event.pressed and event.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]
	var page_pad: bool = event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]
	if page_key or page_pad:
		var d := -1 if (page_key and event.keycode == KEY_PAGEUP) or (page_pad and event.button_index == JOY_BUTTON_LEFT_SHOULDER) else 1
		if _query == "" and not _countries.is_empty():
			_di = posmod(_di + d, _countries[_ci].divisions.size())
			_load()
		return true
	if want > 0 and event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		_done()
		return true
	if event.is_action_pressed("ui_cancel"):
		cancelled.emit()
		return true
	match _zone:
		"countries":
			if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
				_show_country(_ci + (1 if event.is_action_pressed("ui_down") else -1))
			elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept"):
				_zone = "teams"
				_focus = 0
			else:
				return false
		"buttons":
			if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
				_focus = posmod(_focus + (1 if event.is_action_pressed("ui_right") else -1), _buttons.size())
			elif event.is_action_pressed("ui_up"):
				_zone = "teams"
				_focus = maxi(_teams.size() - 1, 0)
				_scroll_to(_focus)
			elif event.is_action_pressed("ui_accept"):
				_button(_buttons[_focus][0])
			else:
				return false
		_:
			var col := _focus % _cols
			if event.is_action_pressed("ui_left"):
				if col == 0:
					_zone = "countries"
				else:
					_focus -= 1
			elif event.is_action_pressed("ui_right"):
				_focus = mini(_focus + 1, maxi(_teams.size() - 1, 0))
			elif event.is_action_pressed("ui_up"):
				_focus = maxi(_focus - _cols, 0)
			elif event.is_action_pressed("ui_down"):
				if _focus + _cols >= _teams.size():
					_zone = "buttons"
					_focus = _buttons.size() - 1
					return true
				_focus += _cols
			elif event.is_action_pressed("ui_accept"):
				if not _teams.is_empty():
					_choose(_focus)
			else:
				return false
			_scroll_to(_focus)
	return true


func _scroll_to(i: int) -> void:
	if _zone != "teams" or _cols <= 0:
		return
	var row := i / _cols
	var vis := _visible_rows()
	if row < _scroll:
		_scroll = row
	elif row >= _scroll + vis:
		_scroll = row - vis + 1


## One team: picked straight away. League: none -> CPU -> YOU -> none (no more once enough are
## marked).
func _choose(i: int) -> void:
	if i < 0 or i >= _teams.size():
		return
	var spec: String = _teams[i].spec
	if want <= 0:
		_selected_spec = spec
		picked.emit(spec)
		return
	match _marks.get(spec, ""):
		"":
			if _marks.size() < want:
				_marks[spec] = "C"
		"C": _marks[spec] = "J"
		_: _marks.erase(spec)
	queue_redraw()


func _done() -> void:
	if want <= 0 or _marks.size() != want:
		return
	var out := []
	for spec in _marks:
		var t := Teams.find(spec)
		out.append({"spec": spec, "name": t.name if t else spec.get_slice(":", 1), "human": _marks[spec] == "J"})
	picked_many.emit(out)
