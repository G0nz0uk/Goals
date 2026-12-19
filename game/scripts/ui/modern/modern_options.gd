extends Control
## The modern style's OPTIONS (owner, 5 Dec: "make the menus look even better"): the original
## OPTIONS screen's rows (amiga/options_menu.gd's ROWS, its words from text.eng, the same
## settings through its value() and set_choice()) as two columns of rows, each with its choices
## as pills; the referee by < >. v2 rows after them: Menu style (the original screens or these)
## Disk teams (the 1992 teams in the team lists) and Club strengths (ClubStrength's reference
## tables, or the squads' skills alone). MORE OPTIONS opens v2's full Options page
## (display, sound, keys, match presentation).
## Mouse; or up/down between rows and left/right to change the row's choice.

signal back
signal more
signal controls   # the CONTROLS page (ModernControls, the owner, 18 Dec)
signal restyle   # the menu style was changed: main.gd shows the screen again in the new style

const AmigaOptions := preload("res://scripts/ui/amiga/options_menu.gd")
## v2 rows: [key, label, choice words, values].
const V2_ROWS := [["menu_style", "Menu style", ["MODERN", "ORIGINAL"], ["modern", "original"]],
	["menu_animation", "Menu animation", ["OFF", "ON"], [false, true]],
	["menu_background", "Menu background", [], []],
	["currency", "Money", ["£", "€", "$"], ["gbp", "eur", "usd"]],
	["disk_teams", "Disk teams", ["OFF", "ON"], [false, true]],
	["club_strengths", "Club strengths", ["SKILLS", "REFERENCE"], [false, true]],
	["career_results", "Career results", ["V2", "ORIGINAL"], ["v2", "original"]],
	["quick_results", "League/Cup results", ["ORIGINAL", "V2"], ["original", "v2"]],
	["russia", "Russia in tournaments", ["OFF", "ON"], [false, true]],
	["computer_transfers", "Computer transfers", ["OFF", "ON"], [false, true]],
	["career_edits", "Edited squads in career", ["OFF", "ON"], [false, true]]]

var _words := PackedStringArray()
var _referees: Array = []
var _u := 1.0
var _rows: Array = []        # [{key, label, words, values, v2}]
var _pills: Array = []       # [[row, choice, Rect2]]
var _arrows: Array = []      # [[row, step, Rect2]]
var _buttons: Array = []     # [[id, Rect2]]
var _row_rects: Array = []
var _focus := 0              # row; rows.size() = the buttons
var _button := 2
var _hover := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	resized.connect(queue_redraw)
	_words = GameText.decode(OriginalBinary.file("text.eng")).sections.get("Options", PackedStringArray())
	_referees = Referees.decode(OriginalBinary.file("master.dex"))
	for r in AmigaOptions.ROWS:
		_rows.append({"key": r[1], "label": _w(r[0], String(r[1]).to_upper()), "words": (r[2] as Array).map(func(i): return _w(i)),
			"values": r[3], "v2": false})
	for r in V2_ROWS:
		_rows.append({"key": r[0], "label": String(r[1]).to_upper(), "words": r[2], "values": r[3], "v2": true})
		if r[0] == "menu_background":      # too many for pills: < > (StadiumPage)
			_rows[-1].words = ["A NEW ONE EACH TIME", "PITCH", "ALL, CHANGING", "BY THE CLOCK"] + StadiumPage.all().map(func(n): return String(n).to_upper())
			_rows[-1].values = ["random", "pitch", "mix", "stadium"] + StadiumPage.all()
	grab_focus.call_deferred()


func _w(i: int, fallback := "") -> String:
	return _words[i].strip_edges().to_upper() if i >= 0 and i < _words.size() else fallback


func _value(row: Dictionary) -> Variant:
	match row.key:
		"menu_style": return str(Settings.get_value("display", "menu_style"))
		"menu_animation": return bool(Settings.get_value("display", "menu_animation"))
		"menu_background": return str(Settings.get_value("display", "menu_background"))
		"currency": return str(Settings.get_value("display", "currency"))
		"disk_teams": return bool(Settings.get_value("teams", "disk_teams"))
		"club_strengths": return bool(Settings.get_value("teams", "club_strengths"))
		"career_results": return str(Settings.get_value("teams", "career_results"))
		"quick_results": return str(Settings.get_value("teams", "quick_results"))
		"russia": return bool(Settings.get_value("teams", "russia"))
		"computer_transfers": return bool(Settings.get_value("teams", "computer_transfers"))
		"career_edits": return bool(Settings.get_value("teams", "career_edits"))
	return AmigaOptions.value(row.key)


func _apply(row: Dictionary, v: Variant) -> void:
	match row.key:
		"menu_style":
			Settings.set_value("display", "menu_style", v)
			restyle.emit()
		"menu_animation":
			Settings.set_value("display", "menu_animation", v)
		"menu_background":
			Settings.set_value("display", "menu_background", v)
		"currency":
			Settings.set_value("display", "currency", v)
		"disk_teams":
			Settings.set_value("teams", "disk_teams", v)
		"club_strengths":
			Settings.set_value("teams", "club_strengths", v)
			ClubStrength.reread()
		"career_results":
			Settings.set_value("teams", "career_results", v)
		"quick_results":
			Settings.set_value("teams", "quick_results", v)
		"russia":
			Settings.set_value("teams", "russia", v)
		"computer_transfers":
			Settings.set_value("teams", "computer_transfers", v)
		"career_edits":
			Settings.set_value("teams", "career_edits", v)
		_:
			AmigaOptions.set_choice(row.key, v)
	queue_redraw()


## A row with < >: the next or last of its choices, round and round.
func _step(i: int, d: int) -> void:
	var row: Dictionary = _rows[i]
	if row.key == "referee":
		_referee_step(d)
		return
	_apply(row, row.values[posmod(maxi(row.values.find(_value(row)), 0) + d, row.values.size())])


func _referee_step(d: int) -> void:
	var ref := int(Settings.get_value("match", "referee")) + d
	if ref >= _referees.size():
		ref = -1
	elif ref < -1:
		ref = _referees.size() - 1
	Settings.set_value("match", "referee", ref)
	queue_redraw()


func _draw() -> void:
	_u = ModernStyle.unit(size)
	var u := _u
	ModernStyle.page(self, size)
	var m := 40 * u
	ModernStyle.text(self, Rect2(m, 30 * u, size.x - 2 * m, 46 * u), _w(0, "GOAL! OPTIONS").capitalize(), 36 * u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, Rect2(m, 74 * u, size.x - 2 * m, 24 * u), "MENU STYLE ORIGINAL: to come back, choose MODERN at the bottom of the original OPTIONS.  CONTROLS: the pad and keys.  MORE OPTIONS: display, sound.", 17 * u, ModernStyle.DIM, 0)
	draw_rect(Rect2(m, 102 * u, 64 * u, 3 * u), ModernStyle.ACCENT)
	var cols := 2
	var per := ceili(_rows.size() / float(cols))
	var gap := 24 * u
	var cw := (size.x - 2 * m - gap) / cols
	var top := 126 * u
	var rh := minf(58 * u, (size.y - top - 110 * u) / per)
	_pills = []
	_arrows = []
	_row_rects = []
	for i in _rows.size():
		var row: Dictionary = _rows[i]
		var c := i / per
		var r := Rect2(m + c * (cw + gap), top + (i % per) * rh, cw, rh - 8 * u)
		_row_rects.append(r)
		var focused := _focus == i and has_focus()
		ModernStyle.box(self, r, ModernStyle.BUTTON_HOVER if focused else Color(1, 1, 1, 0.045), 10 * u, ModernStyle.ACCENT if focused else Color(0, 0, 0, 0), 1.5 * u if focused else 0.0)
		var lw := cw * (0.4 if row.v2 else 0.33)      # the V2 tag after the words, not on them (18 Dec)
		ModernStyle.text(self, Rect2(r.position.x + 16 * u, r.position.y, lw - (66 if row.v2 else 16) * u, r.size.y), String(row.label).capitalize().replace("Fx", "FX"),
			17 * u, ModernStyle.TEXT, 0)
		if row.v2:
			ModernStyle.tag(self, Rect2(r.position.x + lw - 44 * u, r.get_center().y - 10 * u, 34 * u, 20 * u), "V2", u, Color(1, 1, 1, 0.1), ModernStyle.DIM)
		var area := Rect2(r.position.x + lw, r.position.y + 7 * u, r.size.x - lw - 8 * u, r.size.y - 14 * u)
		if row.key in ["referee", "menu_background"]:
			var ref := int(Settings.get_value("match", "referee"))
			var name: String = String(row.words[maxi(row.values.find(_value(row)), 0)]) if row.key != "referee" else _w(6, "RANDOM") if ref < 0 or ref >= _referees.size() else String(_referees[ref].name).to_upper()
			var aw := area.size.y
			var left := Rect2(area.position.x, area.position.y, aw, aw)
			var right := Rect2(area.end.x - aw, area.position.y, aw, aw)
			for a in [[left, -1], [right, 1]]:
				ModernStyle.box(self, a[0], ModernStyle.BUTTON_HOVER if _hover == "arrow:%d:%d" % [i, a[1]] else ModernStyle.BUTTON, aw / 2.0)
				ModernStyle._triangle(self, (a[0] as Rect2).get_center(), 5 * u, a[1], ModernStyle.TEXT)
				_arrows.append([i, a[1], a[0]])
			ModernStyle.text(self, Rect2(left.end.x, area.position.y, right.position.x - left.end.x, aw), name, 16 * u, ModernStyle.ACCENT, 1)
			continue
		var n: int = row.values.size()
		var pg := 6 * u
		var pw := (area.size.x - pg * (n - 1)) / n
		var current: Variant = _value(row)
		for k in n:
			var pr := Rect2(area.position.x + k * (pw + pg), area.position.y, pw, area.size.y)
			var on: bool = current == row.values[k]
			var hov := _hover == "pill:%d:%d" % [i, k]
			ModernStyle.box(self, pr, ModernStyle.ACCENT if on else (ModernStyle.BUTTON_HOVER if hov else Color(1, 1, 1, 0.06)), pr.size.y / 2.0)
			ModernStyle.text(self, pr.grow_individual(-6 * u, 0, -6 * u, 0), String(row.words[k]), 14 * u, ModernStyle.DARK_TEXT if on else ModernStyle.TEXT, 1)
			_pills.append([i, k, pr])
	# Buttons.
	var bw := 240 * u
	var bh := 52 * u
	var by := size.y - 84 * u
	var x0 := size.x / 2.0 - bw * 1.5 - 24 * u
	_buttons = [["controls", Rect2(x0, by, bw, bh), "CONTROLS", false], ["more", Rect2(x0 + bw + 24 * u, by, bw, bh), "MORE OPTIONS", false],
		["back", Rect2(x0 + (bw + 24 * u) * 2, by, bw, bh), "BACK", true]]
	for k in _buttons.size():
		var b: Array = _buttons[k]
		ModernStyle.button(self, b[1], b[2], u, _hover == "button:" + b[0] or (_focus == _rows.size() and _button == k and has_focus()), b[3])


func _hit(p: Vector2) -> String:
	for b in _buttons:
		if (b[1] as Rect2).has_point(p):
			return "button:" + b[0]
	for a in _arrows:
		if (a[2] as Rect2).has_point(p):
			return "arrow:%d:%d" % [a[0], a[1]]
	for q in _pills:
		if (q[2] as Rect2).has_point(p):
			return "pill:%d:%d" % [q[0], q[1]]
	return ""


func _press(h: String) -> void:
	var parts := h.split(":")
	match parts[0]:
		"button":
			if parts[1] == "more":
				more.emit()
			elif parts[1] == "controls":
				controls.emit()
			else:
				back.emit()
		"arrow":
			_focus = int(parts[1])
			_step(_focus, int(parts[2]))
		"pill":
			_focus = int(parts[1])
			var row: Dictionary = _rows[_focus]
			_apply(row, row.values[int(parts[2])])
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _hit(event.position)
		if h != _hover:
			_hover = h
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_press(_hit(event.position))
		accept_event()
	elif event.is_action_pressed("ui_cancel"):
		back.emit()
		accept_event()
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		_focus = posmod(_focus + (1 if event.is_action_pressed("ui_down") else -1), _rows.size() + 1)
		_hover = ""
		queue_redraw()
		accept_event()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var d := 1 if event.is_action_pressed("ui_right") else -1
		if _focus == _rows.size():
			_button = posmod(_button + d, _buttons.size())
		elif _rows[_focus].key in ["referee", "menu_background"]:
			_step(_focus, d)
		else:
			var row: Dictionary = _rows[_focus]
			var k: int = row.values.find(_value(row))
			_apply(row, row.values[clampi(k + d, 0, row.values.size() - 1)])
		_hover = ""
		queue_redraw()
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		if _focus == _rows.size():
			_press("button:" + _buttons[_button][0])
		accept_event()
