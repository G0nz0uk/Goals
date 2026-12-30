extends Control
## The modern style's SINGLE MATCH (owner, 5 Dec: "make the menus look even better"): the two
## teams side by side as large cards (kit, name, competition, rating), who controls each side
## and each side's SPEED (the original's NOVICE ... ACE, master.dex's speed table), then PLAY.
## Same use as the original-style screen (amiga/single_match.gd): teams, speeds, the signals.
## Choosing a team card opens the team picker (main.gd).

signal play
signal quit
signal pick_team(side: int)

const SPEEDS := ["NOVICE", "AMATEUR", "SEMI-PRO", "PRO", "ACE"]

var teams := ["", ""]
## Who plays each side: the home side J (Player 1) or C (the computer: a computer v computer match
## to watch, GoalSimulation.set_home_computer); the away side is always the computer.
var controllers := ["J", "C"]
var speeds := [2, 2]
var heading := "Single Match"   # v2: "Practice: Penalties" when the Practice menu brought it (13 Dec)

var _u := 1.0
var _areas: Array = []            # [[id, Rect2]]
var _hover := ""
var _focus := "play"
var _countries: Array = []
var _team_cache := {}


## Keys and pad move over this grid.
const GRID := [["team0", "team1"], ["jc0", "jc1"], ["speed0", "speed1"], ["back", "play"]]


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	resized.connect(queue_redraw)
	_countries = TeamCatalogue.countries(Teams.match_files())
	grab_focus.call_deferred()


func _team(side: int) -> TeamFile.Team:
	var spec: String = teams[side]
	if not _team_cache.has(spec):
		_team_cache[spec] = Teams.find(spec)
	return _team_cache[spec]


func _draw() -> void:
	_u = ModernStyle.unit(size)
	ModernStyle.page(self, size)
	_areas = []
	var u := _u
	var m := 40 * u
	ModernStyle.text(self, Rect2(m, 30 * u, size.x - 2 * m, 46 * u), heading, 36 * u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, Rect2(m, 74 * u, size.x - 2 * m, 24 * u), "A friendly with any of the 2026/27 teams" if not Teams.disk_teams() else "A friendly", 18 * u, ModernStyle.DIM, 0)
	draw_rect(Rect2(m, 102 * u, 64 * u, 3 * u), ModernStyle.ACCENT)
	var cw := minf((size.x - 2 * m - 120 * u) / 2.0, 520 * u)
	var top := 140 * u
	var ch := 330 * u
	var cx := size.x / 2.0
	for side in 2:
		var r := Rect2(cx - 60 * u - cw if side == 0 else cx + 60 * u, top, cw, ch)
		_side_card(r, side)
	# "v" between them.
	var vr := Rect2(cx - 34 * u, top + ch / 2.0 - 34 * u, 68 * u, 68 * u)
	ModernStyle.box(self, vr, ModernStyle.ACCENT, 34 * u)
	ModernStyle.text(self, vr, "V", 30 * u, ModernStyle.DARK_TEXT, 1)
	# Speeds.
	for side in 2:
		var r := Rect2(cx - 60 * u - cw if side == 0 else cx + 60 * u, top + ch + 20 * u, cw, 58 * u)
		var id := "speed%d" % side
		var arrows := ModernStyle.stepper(self, r, "Speed", SPEEDS[speeds[side]].capitalize().replace("Semi Pro", "Semi-Pro"), u,
			_focus == id and has_focus(), _hover.trim_prefix(id + ":"))
		_areas.append([id + ":left", arrows[0]])
		_areas.append([id + ":right", arrows[1]])
		_areas.append([id, r])
	# Match settings in a line, then the buttons.
	var li := clampi(int(Settings.get_value("match", "length")), 0, MatchFlow.LENGTH_NAMES.size() - 1)
	var pitch := str(Settings.get_value("match", "pitch"))
	if pitch == "norm" and Settings.get_value("match", "pitch_evening"):
		pitch = "evening"
	var note := "Match length %s  ·  pitch %s  ·  change these in Options" % [MatchFlow.LENGTH_NAMES[li].replace("*", " x "),
		{"norm": "normal", "wet": "wet", "muddy": "muddy", "wembl": "Wembley", "random": "random", "snow": "snow", "dry": "dry", "plastic": "artificial"}.get(pitch, pitch)]
	ModernStyle.text(self, Rect2(m, size.y - 130 * u, size.x - 2 * m, 24 * u), note, 16 * u, ModernStyle.DIM, 1)
	var bw := 240 * u
	var bh := 54 * u
	var by := size.y - 90 * u
	for b in [["back", "BACK", Rect2(cx - bw - 12 * u, by, bw, bh), false], ["play", "PLAY", Rect2(cx + 12 * u, by, bw, bh), true]]:
		ModernStyle.button(self, b[2], b[1], u, _hover == b[0] or (_focus == b[0] and has_focus()), b[3])
		_areas.append([b[0], b[2]])


func _side_card(r: Rect2, side: int) -> void:
	var u := _u
	var id := "team%d" % side
	var lit := _hover == id or (_focus == id and has_focus())
	ModernStyle.box(self, r, ModernStyle.CARD, 16 * u, ModernStyle.ACCENT if lit else ModernStyle.CARD_EDGE, (2.0 if lit else 1.0) * u)
	_areas.append([id, r])
	var t := _team(side)
	# Team colours across the top.
	ModernStyle.box(self, Rect2(r.position.x, r.position.y, r.size.x, 10 * u), ModernStyle.kit_colour(t), 4 * u)
	ModernStyle.box(self, Rect2(r.position.x + r.size.x / 2, r.position.y, r.size.x / 2, 10 * u), ModernStyle.kit_colour(t, true), 4 * u)
	ModernStyle.text(self, Rect2(r.position.x + 24 * u, r.position.y + 24 * u, r.size.x - 48 * u, 24 * u),
		"HOME" if side == 0 else "AWAY", 16 * u, ModernStyle.DIM, 0)
	var who := ("Player %d" % (side + 1)) if controllers[side] == "J" else "Computer"
	var tag_r := Rect2(r.end.x - 24 * u - 120 * u, r.position.y + 22 * u, 120 * u, 28 * u)
	var tag_lit := _hover == "jc%d" % side or (_focus == "jc%d" % side and has_focus())
	ModernStyle.tag(self, tag_r, who.to_upper(), u,
		ModernStyle.ACCENT if controllers[side] == "J" else Color(1, 1, 1, 0.24 if tag_lit else 0.12), ModernStyle.DARK_TEXT if controllers[side] == "J" else ModernStyle.TEXT)
	if tag_lit:
		draw_rect(tag_r.grow(3 * u), ModernStyle.ACCENT, false, 2 * u)
	_areas.insert(0, ["jc%d" % side, tag_r])   # before the card, which it sits on
	if t == null:
		ModernStyle.text(self, r, "Choose a team", 24 * u, ModernStyle.DIM, 1)
		return
	# v2 (owner, 18 Dec): the ground it will be played at, beside the home side's kits.
	var kits := r.get_center().x
	if side == 0:
		kits = r.position.x + r.size.x * 0.29
		ModernStyle.fit(self, StadiumPicture.for_team(t), Rect2(r.position.x + r.size.x * 0.5, r.position.y + 58 * u, r.size.x * 0.47, 120 * u))
		ModernStyle.text(self, Rect2(r.position.x + r.size.x * 0.5, r.position.y + 180 * u, r.size.x * 0.47, 18 * u), StadiumNames.of(t.name), 14 * u, ModernStyle.DIM, 1)
	for k in 2:
		var icon := ModernStyle.kit_icon(t, k)
		if icon:
			var ih := (110 if k == 0 else 70) * u
			var iw := ih * 27.0 / 23.0
			var x := kits - iw / 2.0 - (30 * u if k == 0 else -70 * u)
			draw_texture_rect(icon, Rect2(x, r.position.y + (70 if k == 0 else 110) * u, iw, ih), false, Color(1, 1, 1, 1.0 if k == 0 else 0.55))
	ModernStyle.text(self, Rect2(r.position.x + 20 * u, r.position.y + 196 * u, r.size.x - 40 * u, 44 * u), t.name, 32 * u, ModernStyle.TEXT, 1)
	var comp := TeamCatalogue.competition(teams[side], _countries)
	ModernStyle.text(self, Rect2(r.position.x + 20 * u, r.position.y + 240 * u, r.size.x - 40 * u, 24 * u), comp, 16 * u, ModernStyle.DIM, 1)
	var rt := TeamCatalogue.rating(t, String(teams[side]))
	ModernStyle.tag(self, Rect2(r.get_center().x - 70 * u, r.position.y + 274 * u, 140 * u, 30 * u), "RATING %d" % rt, u,
		Color(1, 1, 1, 0.1).lerp(Color(ModernStyle.ZONES.up, 0.45), clampf((rt - 40) / 40.0, 0, 1)))
	ModernStyle.text(self, Rect2(r.position.x, r.end.y - 28 * u, r.size.x, 20 * u), "Click to change", 13 * u, Color(ModernStyle.DIM, 0.8 if lit else 0.0), 1)


func _hit(p: Vector2) -> String:
	for a in _areas:  # arrows come before their rows
		if (a[1] as Rect2).has_point(p):
			return a[0]
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _hit(event.position)
		if h != _hover:
			_hover = h
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var h := _hit(event.position)
		if h != "":
			_focus = h.get_slice(":", 0)
			_press(h, -1 if event.button_index == MOUSE_BUTTON_RIGHT else 1)
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		_press(_focus, 1)
		accept_event()
	elif event.is_action_pressed("ui_cancel"):
		quit.emit()
		accept_event()
	else:
		for action in ["ui_up", "ui_down", "ui_left", "ui_right"]:
			if event.is_action_pressed(action):
				_move(action)
				accept_event()
				return


func _move(action: String) -> void:
	var row := 0
	var col := 0
	for y in GRID.size():
		if _focus in GRID[y]:
			row = y
			col = GRID[y].find(_focus)
	match action:
		"ui_up": row = maxi(row - 1, 0)
		"ui_down": row = mini(row + 1, GRID.size() - 1)
		"ui_left": col = 0
		"ui_right": col = 1
	_focus = GRID[row][col]
	_hover = ""
	queue_redraw()


func _press(id: String, step: int) -> void:
	var base := id.get_slice(":", 0)
	match base:
		"play": play.emit()
		"back": quit.emit()
		"team0", "team1": pick_team.emit(int(base.right(1)))
		"jc0": controllers[0] = "C" if controllers[0] == "J" else "J"
		"jc1": controllers[1] = "C" if controllers[1] == "J" else "J"   # player 2 (7 Dec)
		"speed0", "speed1":
			var side := int(base.right(1))
			var d := -1 if id.ends_with(":left") else 1
			speeds[side] = posmod(speeds[side] + d * step, SPEEDS.size())
	queue_redraw()
