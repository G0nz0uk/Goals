extends AmigaScreen
## "THE TEAMS" picker, rebuilt from the recording (reference/session2 frames 336-352): a $567
## panel, a blue $35B bar naming the competition, 3 columns x 11 magenta $A26 team buttons with
## tick boxes, and CANCEL / "TEAMS TO SELECT:n" / DONE at the bottom.
## v2 addition: the original's Single Match lists european.tms only; "<  >" in the blue bar
## (or L1/R1, PageUp/PageDown) switches between the team lists: the 2026/27 ones (Teams.match_files).
## League mode (want > 0, session3 frames 675-705): several teams, each marked in its box with
## C (computer) or J (joystick: a human team; text.eng SelectTeams); chosen names turn green.
## A click marks C, the next J, the next clears it (v2 order; unverified).
## v2 (owner, 5 Dec): clicking the list's name in the blue bar (or X / Y on the pad, A on the
## keyboard) adds every team in the list, strongest first; with grow_to > 0 (the League) the
## number of teams grows to fit it (up to grow_to).
## RANDOM (v2): clicking "TEAMS TO SELECT" (or R on the keyboard, the pad's Back) fills the places
## left with teams at random from the list shown, then from the other lists; Shift+R from all the
## lists at once, C (28 Dec) from every list of the country shown. The three are buttons under the panel too, and with one team
## to choose they pick it.
var grow_to := 0
const BAR_NAME := Rect2(30, 49, 262, 11)

signal picked(spec: String)
signal picked_many(teams: Array)
signal cancelled

const PANEL_C := Color8(0x55, 0x66, 0x77)    # $567
const BAR := Color8(0x33, 0x55, 0xbb)        # $35B
const BAR_HI := Color8(0x33, 0x77, 0xdd)     # $37D
const TEAM := Color8(0xaa, 0x22, 0x66)       # $A26
const BLUE := Color8(0x44, 0x55, 0x88)       # $458 button face
const COLS := [12.0, 113.0, 213.0]
const ROWS := [64.0, 75.0, 86.0, 98.0, 110.0, 121.0, 132.0, 144.0, 155.0, 167.0, 178.0]
const CANCEL := Rect2(21, 199, 55, 12)
const INFO := Rect2(83, 198, 159, 17)
const DONE := Rect2(246, 199, 56, 12)
const PREV := Rect2(14, 50, 14, 9)
const RANDOM := [["here", Rect2(21, 227, 88, 10), "RANDOM: LIST"], ["country", Rect2(117, 227, 88, 10), "RANDOM: COUNTRY"], ["any", Rect2(213, 227, 88, 10), "RANDOM: ANY"]]
const NEXT := Rect2(293, 50, 14, 9)

## The 2026/27 lists (Teams.match_files; owner, 5 Dec); the Goal! career sets the disk's files.
var FILES: Array = Teams.match_files(true)
var subtitle := "SINGLE MATCH"
var file_index := 0
var _teams: Array = []
var _originals: Array = []
var _selected := -1
var _hover := -1
var _home_file := 0             # the file the screen opens on, named by the subtitle
var want := 0                   # league: teams to choose (0: one team, Single Match)
var only_files: Array = []      # career (v2): the files that can be shown (empty: all)
var _marks := {}                # spec -> "C" / "J", in the order chosen
var drawn := {}                 # spec -> the teams it was drawn from (CompPages)


func setup(spec: String, title := "SINGLE MATCH") -> void:
	subtitle = title
	var file := spec.get_slice(":", 0)
	for i in FILES.size():
		if FILES[i][0] == file:
			file_index = i
	_home_file = file_index
	_load()
	for i in _originals.size():
		if _originals[i].name == spec.get_slice(":", 1):
			_selected = i


func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	if _teams.is_empty():
		_load()
	grab_focus.call_deferred()


func _load() -> void:
	_teams = Teams.load_file(FILES[file_index][0])
	_originals = Teams.original(FILES[file_index][0])
	_selected = clampi(_selected, -1, _teams.size() - 1)


func _slot(i: int) -> Rect2:
	return Rect2(COLS[i / 11], ROWS[i % 11], 90, 9)


func draw_screen() -> void:
	panel(Rect2(10, 32, 302, 190), PANEL_C)
	label(Rect2(13, 35, 297, 11), "THE TEAMS", GoalFont.Style.BIG_SILVER, Color(0.55, 1.0, 0.45))
	fill_rect(Rect2(11, 48, 300, 1), BAR_HI)
	fill_rect(Rect2(12, 49, 299, 11), BAR)
	label(Rect2(30, 49, 262, 11), FILES[file_index][1] if file_index != _home_file else subtitle, GoalFont.Style.BIG_SILVER)
	label(PREV, "<", GoalFont.Style.BIG_SILVER)
	label(NEXT, ">", GoalFont.Style.BIG_SILVER)
	for i in mini(_teams.size(), 33):
		var face := _slot(i)
		button(face.grow(-0.0), false, TEAM.lightened(0.15) if i == _hover else TEAM)
		label(face, _teams[i].name.to_upper(), GoalFont.Style.SMALL_SILVER)  # small font, as in the recording
		var tick := Rect2(face.end.x + 2, face.position.y, 7, 9)
		panel(tick, PANEL_C)
		var mark: String = _marks.get(_spec(i), "")
		if mark != "":
			label(face, _teams[i].name.to_upper(), GoalFont.Style.SMALL_SILVER, Color(0.5, 1.0, 0.4))
			label(tick.grow_individual(0, 0, 0, 2), mark, GoalFont.Style.SMALL_SILVER)
		elif i == _selected and want == 0:
			fill_rect(tick.grow(-2), Color(1, 0.85, 0.3))
	panel(Rect2(14, 196, 295, 22), PANEL_C)
	button(CANCEL, false, BLUE)
	label(CANCEL, "CANCEL", GoalFont.Style.BIG_SILVER)
	panel(INFO, PANEL_C)
	var left := (want - _marks.size()) if want > 0 else (0 if _selected >= 0 else 1)
	label(INFO, "TEAMS TO SELECT:%d" % left, GoalFont.Style.SMALL_SILVER)
	button(DONE, false, BLUE)
	label(DONE, "DONE", GoalFont.Style.BIG_SILVER)
	if only_files.is_empty():   # not in a career
		for r in RANDOM:
			button(r[1], false, BLUE)
			label(r[1], r[2], GoalFont.Style.SMALL_SILVER)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _hit(to_amiga(event.position))
		if h != _hover:
			_hover = h
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p := to_amiga(event.position)
		var h := _hit(p)
		if h >= 0:
			_selected = h
			_mark(h)
			queue_redraw()
		elif CANCEL.grow(2).has_point(p):
			cancelled.emit()
		elif DONE.grow(2).has_point(p):
			_done()
		elif want > 0 and BAR_NAME.has_point(p):
			add_list()
		elif want > 0 and INFO.has_point(p):
			random_press("here")
		elif only_files.is_empty() and p.y >= RANDOM[0][1].position.y - 2 and RANDOM.any(func(r): return (r[1] as Rect2).grow(2).has_point(p)):
			random_press(String(RANDOM.filter(func(r): return (r[1] as Rect2).grow(2).has_point(p))[0][0]))
		elif PREV.grow(3).has_point(p):
			_file(-1)
		elif NEXT.grow(3).has_point(p):
			_file(1)
	elif event.is_action_pressed("ui_accept"):
		if want > 0:
			if _hover >= 0:
				_mark(_hover)
				queue_redraw()
			elif _marks.size() == want:
				_done()
		else:
			if _hover >= 0:
				_selected = _hover
			_done()
		accept_event()
	elif want > 0 and event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		_done()
		accept_event()
	elif want > 0 and ((event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_X, JOY_BUTTON_Y])
			or (event is InputEventKey and event.pressed and event.keycode == KEY_A)):
		add_list()
		accept_event()
	elif only_files.is_empty() and ((event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK)
			or (event is InputEventKey and event.pressed and event.keycode in [KEY_R, KEY_C])):
		random_press("country" if event is InputEventKey and event.keycode == KEY_C else "any" if event is InputEventKey and event.shift_pressed else "here")
		accept_event()
	elif event.is_action_pressed("ui_cancel"):
		cancelled.emit()
		accept_event()
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
		_file(-1 if event.keycode == KEY_PAGEUP else 1)
	elif event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		_file(-1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
	else:
		for action in ["ui_up", "ui_down", "ui_left", "ui_right"]:
			if event.is_action_pressed(action):
				var i := maxi(_hover, 0)
				match action:
					"ui_up": i -= 1
					"ui_down": i += 1
					"ui_left": i -= 11
					"ui_right": i += 11
				_hover = clampi(i, 0, mini(_teams.size(), 33) - 1)
				queue_redraw()
				accept_event()
				return


func _hit(p: Vector2) -> int:
	for i in mini(_teams.size(), 33):
		if _slot(i).grow(1).has_point(p):
			return i
	return -1


func _file(step: int) -> void:
	file_index = posmod(file_index + step, FILES.size())
	while not only_files.is_empty() and not FILES[file_index][0] in only_files:
		file_index = posmod(file_index + step, FILES.size())
	_selected = -1
	_hover = -1
	_load()
	queue_redraw()


func _spec(i: int) -> String:
	return "%s:%s" % [FILES[file_index][0], _originals[i].name]


## League mode: none -> C -> J -> none (no more marks once enough teams are chosen).
func _mark(i: int) -> void:
	if want <= 0:
		return
	var spec := _spec(i)
	match _marks.get(spec, ""):
		"":
			if _marks.size() < want:
				_marks[spec] = "C"
		"C": _marks[spec] = "J"
		_: _marks.erase(spec)


## Every team in the list shown, strongest first (TeamCatalogue.rating).
func add_list() -> void:
	var order := range(mini(_teams.size(), 33))
	var ratings := order.map(func(i): return TeamCatalogue.rating(_teams[i], _spec(i)))
	order.sort_custom(func(a, b): return ratings[a] > ratings[b])
	var fresh := order.filter(func(i): return not _marks.has(_spec(i)))
	if grow_to > 0:
		want = clampi(_marks.size() + fresh.size(), 2, grow_to)
	for i in fresh:
		if _marks.size() >= want:
			break
		_marks[_spec(i)] = "C"
	queue_redraw()


## Every team of the lists of the country shown.
func _country_pool() -> Array:
	var all := TeamCatalogue.countries(FILES)
	for c in all:
		if c.divisions.any(func(d): return FILES[file_index][0] in d.files):
			return TeamCatalogue.pool([c])
	return TeamCatalogue.specs([FILES[file_index][0]])


func random_press(from: String) -> void:
	if want > 0:
		add_random(from)
		_done()
		return
	var pool := _country_pool() if from == "country" else TeamCatalogue.pool(TeamCatalogue.countries(FILES)) if from == "any" else TeamCatalogue.specs([FILES[file_index][0]])
	if not pool.is_empty():
		picked.emit(String(pool[randi() % pool.size()]))


## Back from the page of the chosen teams: as they were.
func restore(teams: Array, random_from: Dictionary) -> void:
	want = teams.size()
	for t in teams:
		_marks[t.spec] = "J" if bool(t.human) else "C"
	drawn = random_from


func add_random(from := "here") -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var order := [file_index]
	for k in FILES.size():
		if k != file_index and (only_files.is_empty() or FILES[k][0] in only_files):
			order.append(k)
	# Shift+R (owner, 8 Dec): from every list's teams at once, not the list shown first.
	var pools := [_country_pool()] if from == "country" else [TeamCatalogue.pool(TeamCatalogue.countries(FILES))] if from == "any" \
		else order.map(func(k): return TeamCatalogue.specs([FILES[k][0]]))
	for pool in pools:
		var left: Array = pool.filter(func(sp): return not _marks.has(sp))
		while _marks.size() < want and not left.is_empty():
			var spec: String = left.pop_at(rng.randi_range(0, left.size() - 1))
			_marks[spec] = "C"
			drawn[spec] = pool
		if _marks.size() >= want:
			break
	queue_redraw()


func _done() -> void:
	if want > 0:
		if _marks.size() == want:
			var out := []
			for spec in _marks:
				var t := Teams.find(spec)
				out.append({"spec": spec, "name": t.name if t else spec.get_slice(":", 1), "human": _marks[spec] == "J"})
			picked_many.emit(out)
		return
	if _selected >= 0:
		picked.emit("%s:%s" % [FILES[file_index][0], _originals[_selected].name])


## The pointer rolls to the team chosen by keys or pad (AmigaScreen).
func focus_rect() -> Rect2:
	return _slot(_hover) if _hover >= 0 else Rect2()
