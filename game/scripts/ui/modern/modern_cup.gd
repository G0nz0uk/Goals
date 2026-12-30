class_name ModernCup
extends Control
## v2 (owner, 13 Dec: "career mode needs the World Finals and Euro menus as they are great"): a
## career cup (the European Champions, European Shield, European Plate, the English Cup ...) drawn as
## the World Finals's hub is (ModernIntl): a banner with the last match played (large, with both
## sides' scorers) and the next, then the draw, round by round, each half of it on its side and
## the final in the middle, every tie with both clubs' shirts and its score (the aggregate over
## two legs, penalties in brackets). Rounds bigger than MAX_ROUND (the English Cup's early rounds)
## are left to the list view (LIST). The later rounds are drawn from the winners, so the halves
## show the ties in draw order (no lines between rounds: the draw isn't a fixed bracket).
## Modern style only (main.gd's _c26_cups); chosen: "exit", "other", "list", "trophy" (won by the player's club).

signal chosen(id: String)

const MAX_ROUND := 32
const BANNERS := {"UCL": [Color8(0x14, 0x2a, 0x6e), Color8(0x0a, 0x12, 0x38)], "UEL": [Color8(0x8a, 0x4a, 0x0c), Color8(0x3a, 0x1c, 0x06)],
	"UECL": [Color8(0x1c, 0x6a, 0x48), Color8(0x0a, 0x2c, 0x1e)]}
const OTHER_BANNER := [Color8(0x6a, 0x16, 0x1e), Color8(0x2a, 0x08, 0x0c)]
const GOLD := Color8(0xe8, 0xbf, 0x4a)

var career: C26Career
var cup_id := ""

var _u := 1.0
var _hot: Array = []
var _focus := "other"
var _hover := ""
var _born := 0.0
var _kits := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	resized.connect(queue_redraw)
	_born = ModernStyle.clock()
	grab_focus.call_deferred()
	set_process(ModernStyle.animated())


func _process(_d: float) -> void:
	queue_redraw()


func _cup() -> Dictionary:
	return career.season.s.cups.get(cup_id, {})


func _kit(id: String) -> Texture2D:
	if not _kits.has(id):
		var sq := C26Market.squad(career, id)
		_kits[id] = ModernStyle.kit_icon(C26Squads.to_team(sq)) if not sq.is_empty() else null
	return _kits[id]


## A tie's totals over its played legs: [a's goals, b's goals, legs played].
static func aggregate(t: Dictionary) -> Array:
	var fa := 0
	var fb := 0
	var n := 0
	for l in t.get("legs", []):
		if not bool(l.get("played", false)):
			continue
		n += 1
		fa += int(l.hg) if l.home == t.a else int(l.ag)
		fb += int(l.ag) if l.home == t.a else int(l.hg)
	return [fa, fb, n]


## The rounds shown in the draw: from the first with at most MAX_ROUND clubs.
func _shown_rounds() -> Array:
	var out := []
	var rounds: Array = _cup().get("rounds", [])
	for i in rounds.size():
		if int(rounds[i].get("size", 0)) <= MAX_ROUND or i == rounds.size() - 1:
			out.append(i)
	return out


## The leg to show as the last result (the club's latest, else the competition's) and the next.
func _legs() -> Array:
	var last := {}
	var last_info := []
	var next := {}
	var next_info := []
	var mine_last := false
	var mine_next := false
	var rounds: Array = _cup().get("rounds", [])
	for ri in rounds.size():
		for t in rounds[ri].ties:
			for li in t.legs.size():
				var l: Dictionary = t.legs[li]
				var mine: bool = career.club != "" and (l.home == career.club or l.away == career.club)
				if bool(l.get("played", false)):
					if (mine and not mine_last) or ((mine or not mine_last) and (last.is_empty() or int(l.day) >= int(last.day))):
						last = l
						last_info = [ri, li, t]
						mine_last = mine_last or mine
				elif (mine and not mine_next) or ((mine or not mine_next) and (next.is_empty() or int(l.day) < int(next.day))):
					next = l
					next_info = [ri, li, t]
					mine_next = mine_next or mine
	return [last, last_info, mine_last, next, next_info, mine_next]


# ---- drawing ----

func _hotspot(id: String, r: Rect2) -> void:
	_hot.append([id, r])


func _lit(id: String) -> bool:
	return _hover == id or (_focus == id and has_focus())


func _button(id: String, r: Rect2, s: String, primary := false) -> void:
	_hotspot(id, r)
	ModernStyle.button(self, r, s, _u, _lit(id), primary)


func _draw() -> void:
	_u = ModernStyle.unit(size)
	_hot = []
	ModernStyle.page(self, size)
	var cup := _cup()
	if cup.is_empty():
		return
	var m := 40 * _u
	ModernStyle.text(self, Rect2(m, 26 * _u, size.x - 2 * m, 44 * _u), String(cup.name), 34 * _u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, Rect2(m, 68 * _u, size.x - 2 * m, 22 * _u), _status(), 17 * _u, ModernStyle.DIM, 0)
	var banner := Rect2(m, 108 * _u, size.x - 2 * m, 132 * _u)
	_banner(banner)
	var area := Rect2(m, banner.end.y + 14 * _u, size.x - 2 * m, size.y - 96 * _u - banner.end.y - 20 * _u)
	_draw_rounds(area)
	var y := size.y - 72 * _u
	_button("exit", Rect2(m, y, 200 * _u, 48 * _u), "EXIT")
	_button("list", Rect2(m + 216 * _u, y, 200 * _u, 48 * _u), "LIST")
	if C26Trophies.won(career, cup_id):
		_button("trophy", Rect2(m + 432 * _u, y, 200 * _u, 48 * _u), "TROPHY")
	_button("other", Rect2(size.x - m - 300 * _u, y, 300 * _u, 48 * _u), "OTHER COMPETITION", true)


func _status() -> String:
	var cup := _cup()
	var w := C26Career._cup_winner(cup)
	if w != "":
		return "Won by " + career.name_of(w)
	for rd in cup.rounds:
		if rd.ties.is_empty():
			return "%s: to be played %s" % [rd.name, C26Calendar.text(career.season.s, int(rd.day), cup_id).capitalize()]
		if not rd.ties.all(func(t): return String(t.get("winner", "")) != ""):
			var you: bool = rd.ties.any(func(t): return t.a == career.club or t.b == career.club)
			return String(rd.name) + (", you're in it" if you else "")
	return ""


func _banner(r: Rect2) -> void:
	var cols: Array = BANNERS.get(cup_id, OTHER_BANNER)
	_gradient(r, Color(cols[0], 0.9), Color(cols[1], 0.9), 16 * _u)
	var cup := _cup()
	var w := C26Career._cup_winner(cup)
	var legs := _legs()
	var mid := r.get_center()
	if w != "":
		_trophy(Vector2(r.position.x + 70 * _u, mid.y), r.size.y * 0.8)
		var k := _kit(w)
		if k:
			draw_texture_rect(k, Rect2(mid.x - 290 * _u, mid.y - 36 * _u, 72 * _u, 72 * _u), false)
		ModernStyle.text(self, Rect2(mid.x - 200 * _u, mid.y - 34 * _u, 640 * _u, 44 * _u), career.name_of(w), 36 * _u,
			ModernStyle.ACCENT if w == career.club else Color.WHITE, 0)
		ModernStyle.text(self, Rect2(mid.x - 200 * _u, mid.y + 10 * _u, 640 * _u, 26 * _u), "%s WINNERS" % String(cup.name).to_upper(), 18 * _u, GOLD, 0)
		return
	var last: Dictionary = legs[0]
	var next: Dictionary = legs[3]
	if not last.is_empty() and not next.is_empty():
		var half := r.size.x / 2.0
		_last_match(Rect2(r.position.x, r.position.y, half, r.size.y), last, legs[1], bool(legs[2]))
		draw_rect(Rect2(r.position.x + half - 1 * _u, r.position.y + 14 * _u, 2 * _u, r.size.y - 28 * _u), Color(1, 1, 1, 0.25))
		_next_match(Rect2(r.position.x + half, r.position.y, half, r.size.y), next, legs[4], bool(legs[5]))
	elif not last.is_empty():
		_last_match(r, last, legs[1], bool(legs[2]))
	elif not next.is_empty():
		_next_match(r, next, legs[4], bool(legs[5]))
	else:
		ModernStyle.text(self, r, _status(), 22 * _u, Color(1, 1, 1, 0.85), 1)


func _round_text(info: Array) -> String:
	var rd: Dictionary = _cup().rounds[int(info[0])]
	var s := String(rd.name).to_upper()
	if int(rd.legs) == 2:
		s += ", %s LEG" % ("FIRST" if int(info[1]) == 0 else "SECOND")
	return s


func _last_match(r: Rect2, l: Dictionary, info: Array, mine: bool) -> void:
	var mid := r.get_center()
	ModernStyle.text(self, Rect2(r.position.x, r.position.y + 8 * _u, r.size.x, 22 * _u),
		("YOUR LAST MATCH" if mine else "LAST RESULT") + "  ·  " + _round_text(info), 14 * _u, GOLD, 1)
	var fw := 44 * _u
	var gap := 58 * _u
	var fy := r.position.y + 34 * _u
	var name_w := r.size.x / 2.0 - gap - fw - 30 * _u
	for side in 2:
		var id: String = l.home if side == 0 else l.away
		var fr := Rect2(mid.x - gap - fw, fy, fw, fw) if side == 0 else Rect2(mid.x + gap, fy, fw, fw)
		var k := _kit(id)
		if k:
			draw_texture_rect(k, fr, false)
		var nr := Rect2(fr.position.x - 12 * _u - name_w, fy, name_w, fw) if side == 0 else Rect2(fr.end.x + 12 * _u, fy, name_w, fw)
		ModernStyle.text(self, nr, career.name_of(id), 22 * _u, ModernStyle.ACCENT if id == career.club else Color.WHITE, 2 if side == 0 else 0)
		var gr := Rect2(r.position.x + 14 * _u, fy + fw + 4 * _u, mid.x - gap - r.position.x - 22 * _u, 24 * _u) if side == 0 \
			else Rect2(mid.x + gap + 8 * _u, fy + fw + 4 * _u, r.end.x - mid.x - gap - 22 * _u, 24 * _u)
		ModernStyle.text(self, gr, MatchDetails.side_goals(l, side), 16 * _u, Color(1, 1, 1, 0.9), 2 if side == 0 else 0)
	ModernStyle.text(self, Rect2(mid.x - gap, fy - 4 * _u, gap * 2, fw + 8 * _u), "%d - %d" % [int(l.hg), int(l.ag)], 36 * _u, Color.WHITE, 1)
	var t: Dictionary = info[2]
	var note := ""
	if int(info[1]) == t.legs.size() - 1:
		if t.legs.size() == 2:
			var agg := aggregate(t)
			note = "AGG %d-%d" % [int(agg[0]), int(agg[1])] if l.home == t.a else "AGG %d-%d" % [int(agg[1]), int(agg[0])]
		if bool(t.get("et", false)):
			note += (" " if note != "" else "") + "AET"
		if (t.get("pens", []) as Array).size() == 2:
			note += (" " if note != "" else "") + "%d-%d PENS" % [int(t.pens[0]), int(t.pens[1])]
	if note != "":
		ModernStyle.text(self, Rect2(mid.x - gap * 1.6, fy + fw + 4 * _u, gap * 3.2, 24 * _u), note, 14 * _u, GOLD, 1)


func _next_match(r: Rect2, l: Dictionary, info: Array, mine: bool) -> void:
	var mid := r.get_center()
	ModernStyle.text(self, Rect2(r.position.x, r.position.y + 8 * _u, r.size.x, 22 * _u),
		("YOUR NEXT MATCH" if mine else "NEXT MATCH") + "  ·  " + _round_text(info) + "  ·  " + C26Calendar.text(career.season.s, int(l.day), cup_id), 14 * _u, Color(1, 1, 1, 0.75), 1)
	var fw := 56 * _u
	var gap := 40 * _u
	var fy := mid.y - fw / 2 + 8 * _u
	var name_w := minf(400 * _u, r.size.x / 2.0 - gap - fw - 30 * _u)
	for side in 2:
		var id: String = l.home if side == 0 else l.away
		var fr := Rect2(mid.x - gap - fw, fy, fw, fw) if side == 0 else Rect2(mid.x + gap, fy, fw, fw)
		var k := _kit(id)
		if k:
			draw_texture_rect(k, fr, false)
		var nr := Rect2(fr.position.x - 14 * _u - name_w, fy, name_w, fw) if side == 0 else Rect2(fr.end.x + 14 * _u, fy, name_w, fw)
		ModernStyle.text(self, nr, career.name_of(id), 24 * _u, ModernStyle.ACCENT if id == career.club else Color.WHITE, 2 if side == 0 else 0)
	ModernStyle.text(self, Rect2(mid.x - gap, fy, gap * 2, fw), "v", 24 * _u, Color(1, 1, 1, 0.85), 1)


## The rounds: each but the final split in two halves, the first half on the left (the
## earliest round outermost), the second on the right, the final in the middle.
func _draw_rounds(area: Rect2) -> void:
	ModernStyle.box(self, area, ModernStyle.CARD, 14 * _u, ModernStyle.CARD_EDGE, 1.0)
	var shown := _shown_rounds()
	if shown.is_empty():
		return
	var rounds: Array = _cup().rounds
	var final_i: int = shown[-1]
	var sides: Array = shown.slice(0, shown.size() - 1)
	var inner := area.grow(-12 * _u)
	var gap := 12 * _u
	var ncols := sides.size() * 2
	const FINAL_W := 1.6
	var cw := (inner.size.x - gap * ncols) / (ncols + FINAL_W)
	var fw := cw * FINAL_W
	var fx := inner.position.x + sides.size() * (cw + gap)
	var header := 20 * _u
	var body := Rect2(inner.position.x, inner.position.y + header, inner.size.x, inner.size.y - header)
	for side in 2:
		for k in sides.size():
			var ri: int = sides[k]
			var rd: Dictionary = rounds[ri]
			var x := inner.position.x + k * (cw + gap) if side == 0 else inner.end.x - (k + 1) * cw - k * gap
			ModernStyle.text(self, Rect2(x, inner.position.y, cw, header), String(rd.name), 12 * _u, ModernStyle.DIM, 1)
			var count := maxi(int(rd.get("size", 2)) / 2, 1)
			var half := maxi(count / 2, 1)
			for j in half:
				var ti := j + side * half
				var cy := body.position.y + (j + 0.5) * body.size.y / half
				var bh := minf(body.size.y / half - 4 * _u, 48 * _u)
				var t: Dictionary = rd.ties[ti] if ti < rd.ties.size() else {}
				var a := ModernStyle.enter(k * 4 + j, _born)
				_tie(Rect2(x, cy - bh / 2 + (1.0 - a) * 12 * _u, cw, bh), t)
	var c := body.get_center()
	_trophy(Vector2(fx + fw / 2, c.y - 92 * _u), 80 * _u)
	var fr: Dictionary = rounds[final_i]
	ModernStyle.text(self, Rect2(fx, c.y - 52 * _u, fw, 20 * _u), "FINAL" + ("  ·  " + C26Calendar.text(career.season.s, int(fr.day), cup_id) if fr.ties.is_empty() else ""), 14 * _u, GOLD, 1)
	_tie(Rect2(fx, c.y - 30 * _u, fw, 60 * _u), fr.ties[0] if not fr.ties.is_empty() else {}, true)


## One tie: two lines (shirt, name, score), the winner bright, yours in the accent colour.
func _tie(r: Rect2, t: Dictionary, big := false) -> void:
	var mine: bool = not t.is_empty() and career.club != "" and (t.a == career.club or t.b == career.club)
	var next := false
	if not t.is_empty():
		for l in t.legs:
			if not bool(l.get("played", false)) and int(l.day) >= int(career.season.s.day):
				next = mine
	ModernStyle.box(self, r, Color(1, 1, 1, 0.07) if not t.is_empty() else Color(1, 1, 1, 0.03), 6 * _u,
		ModernStyle.ACCENT if next else (Color(ModernStyle.ACCENT, 0.5) if mine else Color(1, 1, 1, 0.06)), (2.0 if next else 1.0) * _u)
	var lh := r.size.y / 2.0
	var agg := aggregate(t) if not t.is_empty() else [0, 0, 0]
	var winner := String(t.get("winner", ""))
	var pens: Array = t.get("pens", [])
	for side in 2:
		var lr := Rect2(r.position.x, r.position.y + side * lh, r.size.x, lh)
		if t.is_empty():
			draw_rect(Rect2(lr.position.x + 6 * _u, lr.get_center().y - 1, lr.size.x - 12 * _u, 2 * _u), Color(1, 1, 1, 0.06))
			continue
		var id: String = t.a if side == 0 else t.b
		var kh := minf(lh - 2 * _u, (24 if big else 16) * _u)
		var kr := Rect2(lr.position.x + 4 * _u, lr.get_center().y - kh / 2, kh, kh)
		var k := _kit(id)
		if k:
			draw_texture_rect(k, kr, false)
		var lost := winner != "" and winner != id
		var colour := ModernStyle.ACCENT if id == career.club else (Color(1, 1, 1, 0.45) if lost else ModernStyle.TEXT)
		var score_w := (22 if big else 18) * _u
		var pens_w := (24 if pens.size() == 2 else 0) * _u
		var px := minf((16 if big else 12) * _u, lh * 0.62)
		ModernStyle.text(self, Rect2(kr.end.x + 4 * _u, lr.position.y, lr.size.x - kr.size.x - score_w - pens_w - 14 * _u, lh), career.name_of(id), px, colour, 0)
		if int(agg[2]) > 0:
			ModernStyle.text(self, Rect2(lr.end.x - score_w - pens_w - 4 * _u, lr.position.y, score_w, lh), str(int(agg[side])), px, colour, 2)
			if pens.size() == 2:
				# The shoot-out's figures are the second leg's home side first.
				var last: Dictionary = t.legs[-1]
				var p := int(pens[0]) if (last.home == id) else int(pens[1])
				ModernStyle.text(self, Rect2(lr.end.x - pens_w - 2 * _u, lr.position.y, pens_w, lh), "(%d)" % p, px * 0.75, Color(colour, colour.a * 0.8), 1)


func _gradient(r: Rect2, top: Color, bottom: Color, radius: float) -> void:
	ModernStyle.box(self, r, bottom, radius)
	var steps := 12
	for i in steps:
		var a := float(i) / steps
		var band := Rect2(r.position.x, r.position.y + a * r.size.y * 0.6, r.size.x, r.size.y * 0.6 / steps + 1)
		draw_rect(band, Color(top, top.a * (1.0 - a) * 0.8))


## A simple cup: a bowl, two handles and a base, in gold.
func _trophy(c: Vector2, h: float) -> void:
	var w := h * 0.5
	var col := GOLD
	draw_colored_polygon(PackedVector2Array([c + Vector2(-w / 2, -h / 2), c + Vector2(w / 2, -h / 2), c + Vector2(w * 0.3, -h * 0.05),
		c + Vector2(-w * 0.3, -h * 0.05)]), col)
	draw_arc(c + Vector2(-w / 2, -h * 0.32), h * 0.12, PI / 2, PI * 1.5, 12, col, maxf(2.0 * _u, 1.0))
	draw_arc(c + Vector2(w / 2, -h * 0.32), h * 0.12, -PI / 2, PI / 2, 12, col, maxf(2.0 * _u, 1.0))
	draw_rect(Rect2(c.x - w * 0.06, c.y - h * 0.05, w * 0.12, h * 0.3), col)
	draw_rect(Rect2(c.x - w * 0.3, c.y + h * 0.25, w * 0.6, h * 0.12), col)


# ---- input ----

func _hit(p: Vector2) -> String:
	for i in range(_hot.size() - 1, -1, -1):
		if (_hot[i][1] as Rect2).has_point(p):
			return _hot[i][0]
	return ""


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
			chosen.emit(h)
		accept_event()
		return
	var order := ["exit", "list", "other"]
	if event.is_action_pressed("ui_cancel"):
		chosen.emit("exit")
	elif event.is_action_pressed("ui_accept"):
		chosen.emit(_focus)
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		_focus = order[posmod(order.find(_focus) + (1 if event.is_action_pressed("ui_right") else -1), order.size())]
		queue_redraw()
	else:
		return
	accept_event()
