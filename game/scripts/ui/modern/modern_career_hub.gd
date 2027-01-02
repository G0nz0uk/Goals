class_name ModernCareerHub
extends Control
## v2 (owner, 13 Dec: "I've just created a new career and the menus are still the same, all
## basic"): the 2026/27 career's hub drawn as the World Finals's is (ModernIntl): the club's shirt
## and name with the season, place and budget; a banner in the club's colours with the last
## result (large, both sides' scorers) and the next match; then three panels: the division's
## table (with the last five results), the club's news (offers, injuries, bans, unhappy players,
## deals, the month's awards) and the next fixtures; the pages' buttons and the day's choices
## (play, quick result, continue ...) at the bottom. Takes the same fields main.gd's list hub
## did (top_buttons: the day's choices; buttons: the pages) and emits the same ids (chosen).

signal chosen(id: String)

var career: C26Career
var title := ""
var rows: Array = []          # the list hub's rows: not drawn here (kept so main.gd can fill it)
var top_buttons: Array = []
var buttons: Array = []
var footer: Array = []

const GOLD := Color8(0xe8, 0xbf, 0x4a)
const FORM_COLOURS := {"W": Color8(0x1e, 0x8c, 0x2a), "D": Color8(0x6a, 0x6a, 0x6a), "L": Color8(0xd8, 0x2a, 0x4a)}

## The panels that open a page (owner, 23 Dec: "click on the table window and it also goes into the full table screen and the same for
## fixtures"): the highlight's name for each -> the page's id.
const PANELS := {"panel:table": "table", "panel:fixtures": "fixtures", "panel:news": "news"}

var _u := 1.0
var _hot: Array = []
var _focus := ""
var _hover := ""
var _born := 0.0
var _warming := true
var _kits := {}
var _team: TeamFile.Team


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	resized.connect(queue_redraw)
	_born = ModernStyle.clock()
	grab_focus.call_deferred()
	var sq := C26Market.squad(career, career.club)
	_team = C26Squads.to_team(sq) if not sq.is_empty() else null
	if not _start in (top_buttons + buttons).map(func(b): return String(b[0])) + PANELS.keys():
		_start = ""
	_focus = _start if _start != "" else String(top_buttons[0][0]) if not top_buttons.is_empty() else (String(buttons[0][0]) if not buttons.is_empty() else "")


## The button the highlight is on, for coming back to the page (main.gd).
var _start := ""
func place() -> Dictionary:
	return {"id": _focus}


func go_to(where: Dictionary) -> void:
	_start = String(where.get("id", ""))


func _process(_d: float) -> void:
	if ModernStyle.animated():
		queue_redraw()
	if _warming and ModernStyle.clock() - _born > 0.5 and Engine.get_process_frames() % 2 == 0:   # once the page has settled
		_warming = C26Abroad.warm(career)


func _kit(id: String) -> Texture2D:
	if not _kits.has(id):
		var sq := C26Market.squad(career, id)
		_kits[id] = ModernStyle.kit_icon(C26Squads.to_team(sq)) if not sq.is_empty() else null
	return _kits[id]


## What the panels show, worked out once: the page is drawn again every frame (its picture moves), and the tables, fixtures and
## news took 78 ms each time in a career with seven divisions (the owner, 20 Dec: "sluggish").
var _known := {}
func _once(key: String, work: Callable) -> Variant:
	if not _known.has(key):
		_known[key] = work.call()
	return _known[key]


func _hotspot(id: String, r: Rect2) -> void:
	_hot.append([id, r])


func _lit(id: String) -> bool:
	return _hover == id or (_focus == id and has_focus())


func _button(id: String, r: Rect2, s: String, primary := false, px := 0.0) -> void:
	_hotspot(id, r)
	ModernStyle.button(self, r, s, _u, _lit(id), primary, px)


# ---- drawing ----

func _draw() -> void:
	_u = ModernStyle.unit(size)
	_hot = []
	ModernStyle.page(self, size)
	var c := career
	var s := c.season.s
	var m := 40 * _u
	# The header: shirt, name, the season line, the budget on the right.
	var k := _kit(c.club)
	if k:
		draw_texture_rect(k, Rect2(m, 24 * _u, 64 * _u, 64 * _u), false)
	var tx := m + 80 * _u
	ModernStyle.text(self, Rect2(tx, 22 * _u, size.x * 0.6, 44 * _u), c.name_of(c.club), 34 * _u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, Rect2(tx, 64 * _u, size.x * 0.6, 22 * _u), _once("line", _season_line), 17 * _u, ModernStyle.DIM, 0)
	ModernStyle.text(self, Rect2(size.x * 0.55, 26 * _u, size.x * 0.45 - m, 30 * _u), "BUDGET " + C26Market.money(c.budget), 22 * _u, ModernStyle.ACCENT, 2)
	ModernStyle.text(self, Rect2(size.x * 0.55, 60 * _u, size.x * 0.45 - m, 22 * _u), C26Market.window_text(c), 15 * _u, ModernStyle.DIM, 2)
	var banner := Rect2(m, 102 * _u, size.x - 2 * m, 124 * _u)
	_banner(banner)
	# The three panels.
	var top := banner.end.y + 12 * _u
	var bottom := size.y - 146 * _u
	var gap := 12 * _u
	var w := size.x - 2 * m - 2 * gap
	var table_r := Rect2(m, top, w * 0.4, bottom - top)
	var news_r := Rect2(table_r.end.x + gap, top, w * 0.34, bottom - top)
	var next_r := Rect2(news_r.end.x + gap, top, w * 0.26, bottom - top)
	_table(table_r)
	_news(news_r)
	_fixtures(next_r)
	# The pages' buttons, then the day's choices.
	var ny := bottom + 12 * _u
	var nav := buttons.filter(func(b): return b[0] != "exit")
	var close := gap if nav.size() < 10 else 8 * _u
	var row: Dictionary = _once("row %s" % size, ModernStyle.row.bind(nav.map(func(b): return b[1]), size.x - 2 * m, close, _u, INF, 14.0))
	var y := size.y - 72 * _u
	var aw := minf(260 * _u, (size.x - 2 * m - 180 * _u) / maxf(top_buttons.size(), 1) - gap)   # an offer's four choices went over EXIT
	var px: float = _once("day %s" % size, ModernStyle.same.bind([["EXIT", 180 * _u]] + top_buttons.map(func(b): return [b[1], aw]), _u))
	px = minf(px, row.px)   # both rows the same
	var nx := m
	for i in nav.size():
		_button(String(nav[i][0]), Rect2(nx, ny, row.widths[i], 44 * _u), String(nav[i][1]), false, px)
		nx += row.widths[i] + close
	_button("exit", Rect2(m, y, 180 * _u, 48 * _u), "EXIT", false, px)
	for i in top_buttons.size():
		var b: Array = top_buttons[top_buttons.size() - 1 - i]
		_button(String(b[0]), Rect2(size.x - m - (i + 1) * aw - i * gap, y, aw, 48 * _u), String(b[1]), i == 0, px)
	if not footer.is_empty():
		ModernStyle.text(self, Rect2(m + 196 * _u, y, size.x - 2 * m - 196 * _u - top_buttons.size() * (aw + gap), 48 * _u), String(footer[0]), 15 * _u, ModernStyle.ACCENT, 1)


func _season_line() -> String:
	var c := career
	var s := c.season.s
	var line := "%s  ·  %s" % [s.label, C26Calendar.today(c)]
	var di := c.division_index()
	if di >= 0:
		var tb := c.season.table(di)
		for i in tb.size():
			if tb[i].team == c.club:
				line += "  ·  %s, %s OF %d, %d PTS" % [String(s.divisions[di].name).to_upper(), C26View.ordinal(i + 1), tb.size(), int(tb[i].pts)]
	return line


func _gradient(r: Rect2, top: Color, bottom: Color, radius: float) -> void:
	ModernStyle.box(self, r, bottom, radius)
	var steps := 12
	for i in steps:
		var a := float(i) / steps
		draw_rect(Rect2(r.position.x + radius * 0.3, r.position.y + radius * 0.3 + a * r.size.y * 0.6, r.size.x - radius * 0.6, r.size.y * 0.6 / steps + 1),
			Color(top, top.a * (1.0 - a) * 0.8))


func _banner(r: Rect2) -> void:
	var main := ModernStyle.kit_colour(_team) if _team else ModernStyle.ACCENT
	if _team:   # the brighter of the kit's two colours (a black and red shirt: red)
		var second := ModernStyle.kit_colour(_team, true)
		if second.get_luminance() > main.get_luminance() and second.get_luminance() < 0.9:
			main = second
	_gradient(r, Color(main.darkened(0.35), 0.92), Color(main.darkened(0.8), 0.92), 16 * _u)
	var c := career
	var last: Dictionary = _once("last", C26View.club_last.bind(c))
	var next: Dictionary = _once("next", _next_fixture)
	if _once("over", c.season.finished):
		_season_over(r)
		return
	if not last.is_empty() and not next.is_empty():
		var half := r.size.x / 2.0
		_last(Rect2(r.position.x, r.position.y, half, r.size.y), last)
		draw_rect(Rect2(r.position.x + half - 1 * _u, r.position.y + 14 * _u, 2 * _u, r.size.y - 28 * _u), Color(1, 1, 1, 0.25))
		_next(Rect2(r.position.x + half, r.position.y, half, r.size.y), next)
	elif not next.is_empty():
		_next(r, next)
	elif not last.is_empty():
		_last(r, last)


func _next_fixture() -> Dictionary:
	for f in C26View.fixtures(career, career.club):
		if not f.played and (f.home == career.club or f.away == career.club):
			return f
	return {}


func _season_over(r: Rect2) -> void:
	var c := career
	ModernStyle.text(self, Rect2(r.position.x, r.position.y + 10 * _u, r.size.x, 22 * _u), "THE SEASON IS OVER", 14 * _u, GOLD, 1)
	var lines: Array = _once("winners", _winners)
	var cols := 2
	var per := ceili(lines.size() / float(cols))
	var lh := (r.size.y - 44 * _u) / maxf(per, 1)
	for i in lines.size():
		var col := i / per
		var row := i % per
		ModernStyle.text(self, Rect2(r.position.x + 24 * _u + col * r.size.x / cols, r.position.y + 38 * _u + row * lh, r.size.x / cols - 32 * _u, lh),
			lines[i], minf(16 * _u, lh * 0.8), ModernStyle.ACCENT if String(lines[i]).ends_with(c.name_of(c.club)) else Color.WHITE, 0)


func _winners() -> Array:
	var c := career
	var s := c.season.s
	var lines := []
	for k in s.divisions.size():
		var order := c.season.table(k)
		lines.append("%s: %s" % [String(s.divisions[k].name).to_upper(), c.name_of(order[0].team)])
	for id in s.cups:
		var w := C26Career._cup_winner(s.cups[id])
		if w != "":
			lines.append("%s: %s" % [C26View.competition_name(c, id), c.name_of(w)])
	return lines


func _last(r: Rect2, f: Dictionary) -> void:
	var mid := r.get_center()
	ModernStyle.text(self, Rect2(r.position.x, r.position.y + 8 * _u, r.size.x, 22 * _u), "LAST RESULT  ·  " + String(f.comp), 14 * _u, GOLD, 1)
	var fw := 42 * _u
	var gap := 58 * _u
	var fy := r.position.y + 32 * _u
	var name_w := r.size.x / 2.0 - gap - fw - 30 * _u
	for side in 2:
		var id: String = f.home if side == 0 else f.away
		var fr := Rect2(mid.x - gap - fw, fy, fw, fw) if side == 0 else Rect2(mid.x + gap, fy, fw, fw)
		var k := _kit(id)
		if k:
			draw_texture_rect(k, fr, false)
		var nr := Rect2(fr.position.x - 12 * _u - name_w, fy, name_w, fw) if side == 0 else Rect2(fr.end.x + 12 * _u, fy, name_w, fw)
		ModernStyle.text(self, nr, career.name_of(id), 22 * _u, ModernStyle.ACCENT if id == career.club else Color.WHITE, 2 if side == 0 else 0)
		var gr := Rect2(r.position.x + 14 * _u, fy + fw + 4 * _u, mid.x - gap - r.position.x - 22 * _u, 24 * _u) if side == 0 \
			else Rect2(mid.x + gap + 8 * _u, fy + fw + 4 * _u, r.end.x - mid.x - gap - 22 * _u, 24 * _u)
		ModernStyle.text(self, gr, MatchDetails.side_goals(f, side), 15 * _u, Color(1, 1, 1, 0.9), 2 if side == 0 else 0)
	ModernStyle.text(self, Rect2(mid.x - gap, fy - 4 * _u, gap * 2, fw + 8 * _u), "%d - %d" % [int(f.hg), int(f.ag)], 34 * _u, Color.WHITE, 1)
	var note := ""
	if bool(f.et):
		note = "AET"
	if (f.pens as Array).size() == 2:
		note += (" " if note != "" else "") + "%d-%d PENS" % [int(f.pens[0]), int(f.pens[1])]
	if note != "":
		ModernStyle.text(self, Rect2(mid.x - gap * 1.4, fy + fw + 4 * _u, gap * 2.8, 22 * _u), note, 13 * _u, GOLD, 1)


func _next(r: Rect2, f: Dictionary) -> void:
	var mid := r.get_center()
	var today := int(f.day) == int(career.season.s.day)
	ModernStyle.text(self, Rect2(r.position.x, r.position.y + 8 * _u, r.size.x, 22 * _u),
		("TODAY, " if today else "NEXT MATCH  ·  ") + C26View.date(career, f) + "  ·  " + String(f.comp), 14 * _u, ModernStyle.ACCENT if today else Color(1, 1, 1, 0.75), 1)
	var fw := 54 * _u
	var gap := 40 * _u
	var fy := mid.y - fw / 2 + 2 * _u
	var name_w := minf(400 * _u, r.size.x / 2.0 - gap - fw - 30 * _u)
	for side in 2:
		var id: String = f.home if side == 0 else f.away
		var fr := Rect2(mid.x - gap - fw, fy, fw, fw) if side == 0 else Rect2(mid.x + gap, fy, fw, fw)
		var k := _kit(id)
		if k:
			draw_texture_rect(k, fr, false)
		var nr := Rect2(fr.position.x - 14 * _u - name_w, fy, name_w, fw) if side == 0 else Rect2(fr.end.x + 14 * _u, fy, name_w, fw)
		ModernStyle.text(self, nr, career.name_of(id), 24 * _u, ModernStyle.ACCENT if id == career.club else Color.WHITE, 2 if side == 0 else 0)
	ModernStyle.text(self, Rect2(mid.x - gap, fy, gap * 2, fw), "v", 24 * _u, Color(1, 1, 1, 0.85), 1)
	var tip: Dictionary = _once("tip", C26Tips.career_match.bind(career, String(f.home), String(f.away), bool(f.get("tie", {}).get("neutral", false))))
	ModernStyle.text(self, Rect2(r.position.x + 14 * _u, r.end.y - 25 * _u, r.size.x - 28 * _u, 20 * _u), "BOOKMAKERS PREDICT  %d - %d  ·  HOME %s  ·  DRAW %s  ·  AWAY %s" % [tip.hg, tip.ag,
		C26Tips.odds(tip.home), C26Tips.odds(tip.draw), C26Tips.odds(tip.away)], 14 * _u, GOLD, 1)


func _panel(r: Rect2, heading: String, i: int, id := "") -> Rect2:
	var a := ModernStyle.enter(i, _born)
	r.position.y += (1.0 - a) * 16 * _u
	var lit := id != "" and _lit(id)
	ModernStyle.box(self, r, ModernStyle.CARD, 12 * _u, ModernStyle.ACCENT if lit else ModernStyle.CARD_EDGE, 2.0 * _u if lit else 1.0)
	if id != "":
		_hotspot(id, r)
		ModernStyle.text(self, Rect2(r.end.x - 74 * _u, r.position.y + 8 * _u, 60 * _u, 22 * _u), "SEE ALL", 11 * _u, ModernStyle.ACCENT if lit else ModernStyle.DIM, 2)
	ModernStyle.text(self, Rect2(r.position.x + 14 * _u, r.position.y + 8 * _u, r.size.x - (28 if id == "" else 92) * _u, 22 * _u), heading, 14 * _u, ModernStyle.DIM, 0)
	return Rect2(r.position.x + 10 * _u, r.position.y + 34 * _u, r.size.x - 20 * _u, r.size.y - 42 * _u)


## The division's table: the rows around the club when it doesn't all fit.
func _table(r: Rect2) -> void:
	var c := career
	var di := c.division_index()
	if di < 0:
		_panel(r, "TABLE", 0)
		return
	var inner := _panel(r, String(c.season.s.divisions[di].name).to_upper(), 0, "panel:table")
	var tb: Array = _once("table", c.season.table.bind(di))
	var lh := 19 * _u
	var fit := int(inner.size.y / lh) - 1
	var me := 0
	for i in tb.size():
		if tb[i].team == c.club:
			me = i
	var first := clampi(me - fit / 2, 0, maxi(tb.size() - fit, 0))
	var px := 13 * _u
	var form_w := 5 * 14 * _u
	var cols := [inner.size.x - form_w - 4 * 34 * _u, 34 * _u, 34 * _u, 34 * _u, 34 * _u]
	var y := inner.position.y
	var heads := ["", "P", "GD", "PTS"]
	ModernStyle.text(self, Rect2(inner.position.x + cols[0], y, cols[1], lh), "P", 11 * _u, ModernStyle.DIM, 1)
	ModernStyle.text(self, Rect2(inner.position.x + cols[0] + cols[1], y, cols[2], lh), "GD", 11 * _u, ModernStyle.DIM, 1)
	ModernStyle.text(self, Rect2(inner.position.x + cols[0] + cols[1] + cols[2], y, cols[3], lh), "PTS", 11 * _u, ModernStyle.DIM, 1)
	ModernStyle.text(self, Rect2(inner.end.x - form_w, y, form_w, lh), "FORM", 11 * _u, ModernStyle.DIM, 1)
	y += lh
	for i in range(first, mini(first + fit, tb.size())):
		var t: Dictionary = tb[i]
		var mine: bool = t.team == c.club
		var row := Rect2(inner.position.x, y, inner.size.x, lh)
		if mine:
			ModernStyle.box(self, row, ModernStyle.MINE, 4 * _u)
		var colour := ModernStyle.ACCENT if mine else ModernStyle.TEXT
		ModernStyle.text(self, Rect2(row.position.x + 4 * _u, y, cols[0] - 4 * _u, lh), "%d  %s" % [i + 1, c.name_of(t.team)], px, colour, 0)
		ModernStyle.text(self, Rect2(row.position.x + cols[0], y, cols[1], lh), str(int(t.p)), px, colour, 1)
		ModernStyle.text(self, Rect2(row.position.x + cols[0] + cols[1], y, cols[2], lh), "%+d" % (int(t.gf) - int(t.ga)), px, colour, 1)
		ModernStyle.text(self, Rect2(row.position.x + cols[0] + cols[1] + cols[2], y, cols[3], lh), str(int(t.pts)), px, colour, 1)
		var form: Array = t.get("form", [])
		for j in form.size():
			var br := Rect2(inner.end.x - form_w + j * 14 * _u + 1 * _u, y + 3 * _u, 12 * _u, lh - 6 * _u)
			ModernStyle.box(self, br, FORM_COLOURS.get(String(form[j]), Color.GRAY), 2 * _u)
		y += lh


## The club's news, the most pressing first.
func _news(r: Rect2) -> void:
	var inner := _panel(r, "NEWS", 1, "panel:news")
	var lh := 22 * _u
	var y := inner.position.y
	for it in _once("news", _items):
		if y + lh > inner.end.y:
			break
		ModernStyle.text(self, Rect2(inner.position.x + 4 * _u, y, inner.size.x - 8 * _u, lh), String(it[0]), 13 * _u, it[1], 0)
		y += lh


func _items() -> Array:
	var c := career
	var items := []   # [text, colour]
	if not c.offers.is_empty():
		var o: Dictionary = c.offers[0]
		items.append(["OFFER: " + C26Deals.offer_text(c, o), ModernStyle.ACCENT])
	for b in c.replies.filter(func(b): return int(b.day) >= int(c.season.s.day) - 1):
		items.append([String(b.text), ModernStyle.ACCENT])
	for t in C26Contracts.answered(c):
		items.append([t, ModernStyle.ACCENT])
	for p in C26Youth.called(c):   # one short line each: the panel is narrow
		items.append(["UNDER 21s: %s (%s, %d) IS UP" % [p.name, TeamFile.POSITIONS[clampi(int(p.position), 0, 3)], PlayerRating.of_dict(p)], ModernStyle.ACCENT])
	for t in C26Deals.watch_news(c):
		items.append([t, ModernStyle.TEXT])
	if C26Jobs.news(c) != "":
		items.append([C26Jobs.news(c), ModernStyle.ACCENT])
	for t in C26Jobs.rumours(c):
		items.append([t, ModernStyle.TEXT])
	var board := C26Board.news(c)
	if board != "":
		items.append([board, ModernStyle.ACCENT if C26Market.window_open(int(c.season.s.day)) else ModernStyle.TEXT])
	if C26Contracts.news(c) != "":
		items.append([C26Contracts.news(c), ModernStyle.ACCENT])
	for t in C26View.summer_lines(c):
		items.append([t, ModernStyle.ACCENT])
	if C26Ballon.news(c) != "":
		items.append([C26Ballon.news(c), GOLD])
	for t in C26Boards.news(c):
		items.append([t, ModernStyle.TEXT])
	for name in c.unhappy:
		items.append(["UNHAPPY: %s %s" % [name, String(c.unhappy[name])], ModernStyle.ACCENT])
	for t in C26Winter.news(c) + C26Nations.news(c):
		items.append([t, ModernStyle.ACCENT])
	var banned: Dictionary = c.suspensions.get(c.club, {})
	for name in banned:
		items.append(["SUSPENDED: %s, %d MATCH%s" % [name, int(banned[name]), "" if int(banned[name]) == 1 else "ES"], Color8(0xe0, 0x4f, 0x4f)])
	var hurt: Dictionary = c.injuries.get(c.club, {})
	for name in hurt:
		items.append(["INJURED: %s, %d MATCH%s" % [name, int(hurt[name]), "" if int(hurt[name]) == 1 else "ES"], Color8(0xe0, 0x4f, 0x4f)])
	for l in c.loans:
		if l.to == c.club or l.from == c.club:
			items.append(["ON LOAN: %s %s %s" % [String(l.player), "FROM" if l.to == c.club else "TO", c.name_of(String(l.from if l.to == c.club else l.to))], ModernStyle.TEXT])
	var s := c.season.s
	var deals := c.transfers.filter(func(t): return t.season == s.label and int(t.day) >= int(s.day) - 3)
	for t in deals.slice(maxi(deals.size() - 3, 0)):
		items.append([C26View.deal_line(c, t), ModernStyle.ACCENT if t.from == c.club or t.to == c.club else ModernStyle.TEXT])
	var di := c.division_index()
	if di >= 0:
		var months := C26Stats.months_awarded(c)
		if not months.is_empty():
			var mo: int = months[-1]
			var p := C26Stats.player_of_month(c, String(s.divisions[di].name), mo)
			if not p.is_empty():
				items.append(["PLAYER OF THE MONTH (%s): %s, %s" % [C26Stats.MONTHS[mo], p.name, c.name_of(p.club)], GOLD])
			var mg := C26Stats.manager_of_month(c, di, mo)
			if not mg.is_empty():
				items.append(["MANAGER OF THE MONTH (%s): %s" % [C26Stats.MONTHS[mo], C26Stats.manager_name(c, String(mg.club))], GOLD])
		var form := C26Stats.form(c, String(s.divisions[di].name), 1, C26Stats.FORM_APPS, true)
		if not form.is_empty():
			items.append(["IN FORM: %s, %s (LAST 5: %s)" % [form[0].name, c.name_of(form[0].club), C26Stats.avg_text(int(form[0].recent))], ModernStyle.TEXT])
		var top := c.top_scorers(String(s.divisions[di].name), 1)
		if not top.is_empty():
			items.append(["TOP SCORER: %s, %s, %d" % [top[0].name, c.name_of(top[0].club), int(top[0].goals)], ModernStyle.TEXT])
	# Always-there lines after the news (owner, 13 Dec, a new career's empty panel: "what news
	# will be here"): the window, the club's competitions, its stars and its budget.
	var day := int(s.get("day", 0))
	items.append([C26Market.window_text(c), ModernStyle.ACCENT if C26Market.window_open(day) else ModernStyle.TEXT])
	var comps := []
	for id in s.cups:
		if id == "CS":
			continue
		var cup: Dictionary = s.cups[id]
		for rd in cup.get("rounds", []):
			if c.club in rd.get("entrants", []) or _in_ties(rd, c.club):
				comps.append(String(cup.name))
				break
	if not comps.is_empty():
		items.append(["CUPS: " + ", ".join(comps).to_upper(), ModernStyle.TEXT])
	var sq := C26Market.squad(c, c.club)
	var players: Array = sq.get("players", [])
	for i in C26Market.stars(sq):
		var p: Dictionary = players[i]
		items.append(["STAR: %s, OVERALL %d" % [String(p.get("name", "")).to_upper(), PlayerRating.of_dict(p)], ModernStyle.TEXT])
	items.append(["BUDGET: %s" % C26Market.money(c.budget), ModernStyle.TEXT])
	return items


static func _in_ties(rd: Dictionary, club: String) -> bool:
	for t in rd.get("ties", []):
		if t is Dictionary and (String(t.get("a", "")) == club or String(t.get("b", "")) == club):
			return true
	return false


func _fixtures(r: Rect2) -> void:
	var c := career
	var inner := _panel(r, "FIXTURES", 2, "panel:fixtures")
	var lh := 34 * _u
	var y := inner.position.y
	var shown := 0
	for f in _once("mine", func(): return C26View.fixtures(c, c.club).filter(func(x): return not x.played and (x.home == c.club or x.away == c.club))):
		if y + lh > inner.end.y:
			break
		var home: bool = f.home == c.club
		var opp: String = f.away if home else f.home
		var k := _kit(opp)
		if k:
			draw_texture_rect(k, Rect2(inner.position.x + 2 * _u, y + 4 * _u, 24 * _u, 24 * _u), false)
		ModernStyle.text(self, Rect2(inner.position.x + 32 * _u, y, inner.size.x - 32 * _u, lh * 0.55), "%s  %s" % [c.name_of(opp), "(H)" if home else "(A)"], 13 * _u, ModernStyle.TEXT, 0)
		ModernStyle.text(self, Rect2(inner.position.x + 32 * _u, y + lh * 0.5, inner.size.x - 32 * _u, lh * 0.45), "%s  ·  %s" % [C26View.date(c, f), String(f.comp)], 11 * _u, ModernStyle.DIM, 0)
		y += lh
		shown += 1
	if shown == 0:
		ModernStyle.text(self, Rect2(inner.position.x + 4 * _u, y, inner.size.x, 22 * _u), "NO MORE MATCHES THIS SEASON", 13 * _u, ModernStyle.DIM, 0)


# ---- input ----

func _hit(p: Vector2) -> String:
	for i in range(_hot.size() - 1, -1, -1):
		if (_hot[i][1] as Rect2).has_point(p):
			return _hot[i][0]
	return ""


func _rect_of(id: String) -> Rect2:
	for h in _hot:
		if h[0] == id:
			return h[1]
	return Rect2()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _hit(event.position)
		if h != _hover:
			_hover = h
			queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var h := _hit(event.position)
		if h != "":
			_focus = h
			chosen.emit(PANELS.get(h, h))
		accept_event()
		return
	_hover = ""   # one highlight: the pad's or the keys', not the one under a still pointer too
	if event.is_action_pressed("ui_cancel"):
		chosen.emit("exit")
	elif event.is_action_pressed("ui_accept"):
		if _focus != "":
			chosen.emit(PANELS.get(_focus, _focus))
	else:
		var moved := false
		for d in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
			if event.is_action_pressed(d[0]):
				_move(d[1])
				moved = true
		if not moved:
			return
		queue_redraw()
	accept_event()


## The focus moves to the nearest button that way. Left and right keep to the row and go round it (owner, 23 Dec: from EXIT to PLAY
## MATCH and QUICK RESULT; they went to the pages' buttons above, which are nearer).
func _move(d: Vector2) -> void:
	var from := _rect_of(_focus)
	if from.size == Vector2.ZERO:
		if not _hot.is_empty():
			_focus = _hot[0][0]
		return
	var c := from.get_center()
	if d.y == 0.0:
		var row := _hot.filter(func(h): return absf((h[1] as Rect2).get_center().y - c.y) < from.size.y / 2.0)
		row.sort_custom(func(a, b): return (a[1] as Rect2).position.x < (b[1] as Rect2).position.x)
		var at := row.find_custom(func(h): return h[0] == _focus)
		_focus = row[posmod(at + int(d.x), row.size())][0]
		return
	var best := ""
	var best_score := INF
	for h in _hot:
		if h[0] == _focus:
			continue
		var v: Vector2 = (h[1] as Rect2).get_center() - c
		var along := v.dot(d)
		if along <= 1.0:
			continue
		var score := along + absf(v.dot(Vector2(d.y, d.x))) * 2.0
		if score < best_score:
			best_score = score
			best = h[0]
	if best != "":
		_focus = best
