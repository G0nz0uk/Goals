class_name TacticEditor
extends Control
## v2 (owner, 23 Dec: "custom tactics so we can look at the tactic screen and move players where we want to be during defence or
## attack"): the player's own tactics (TacticList.MINE). Two pitches, both attacking up the page: where each man is while his side has
## the ball and while the other side has it, the ball in the middle. He keeps as far from his old place wherever the ball goes.
## Mouse: drag a man. Pad and keys: choose one, fire to pick him up, move him, fire to put him down (B or Esc: back where he was).
## ONE SHAPE (owner, 23 Dec: "do we need one for offence and defence or just the one as the game changes so fast"): one pitch, and he is
## moved by as much from the tactic's own place when the other side has the ball. A new tactic starts so; ATTACK AND DEFENCE gives both.
## Used in both menu styles, from PICK/VIEW TEAMS, the career's TEAM & TACTICS and TEAM CHANGES at half time.

signal closed(ti: int)   # the tactic kept, or -1

const SPEED := 420.0     # pitch pixels a second, carried with a pad
const PHASES := ["with", "without"]

var from := 2                        # the tactic to start with
var team: TeamFile.Team = null       # whose men they are, for the numbers and names
var eleven: Array = []               # who has each match slot now (empty: the team's line-up)
var base := 2
var slot := TacticList.MINE          # where it's kept
var spots := {"with": [], "without": []}
var one := true                      # one pitch for both
var _two := []                       # the second pitch's places, kept while there is one
var _at := "with0"
var _held := ""                      # the one being moved
var _drag := false                   # by the mouse
var _was := Vector2.ZERO             # where he was
var _areas: Array = []
var _pitches := {}
var _said := ""
var _age := 0.0
var _u := 1.0
var _mouse_was := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_mode = FOCUS_ALL
	texture_filter = TEXTURE_FILTER_LINEAR
	_mouse_was = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tree_exiting.connect(func(): Input.mouse_mode = _mouse_was)
	from = TacticList.valid(from)
	base = TacticList.base_of(from)
	if eleven.is_empty() and team != null:
		eleven = team.lineup()
	if TacticList.is_mine(from):
		slot = from
	else:   # the first not used yet
		for i in TacticList.MINE_COUNT:
			if not TacticList.mine().has(TacticList.MINE + i):
				slot = TacticList.MINE + i
				break
	_read(from)
	one = bool(TacticList._record(from).get("one", false)) if TacticList.is_mine(from) else true
	grab_focus.call_deferred()


func _read(ti: int) -> void:
	var roles := TacticList.roles(ti)
	for k in PHASES:
		spots[k] = []
		for r in roles:
			spots[k].append((r as PackedVector2Array)[TacticList.WITH if k == "with" else TacticList.WITHOUT])


func record() -> Dictionary:
	var out := {"base": base, "one": one}
	for k in PHASES:
		out[k] = spots[k].map(func(p: Vector2): return [roundi(p.x), roundi(p.y)])
	return out


func _process(delta: float) -> void:
	_age += delta
	if _held == "" or _drag:
		return
	var way := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down", 0.3)
	if way != Vector2.ZERO:
		_put(_held, _spot(_held) + way * SPEED * delta)


static func _phase(id: String) -> String:
	return "without" if id.begins_with("without") else ("with" if id.begins_with("with") else "")


func _spot(id: String) -> Vector2:
	var k := _phase(id)
	return spots[k][int(id.trim_prefix(k))]


func _put(id: String, p: Vector2) -> void:
	var k := _phase(id)
	spots[k][int(id.trim_prefix(k))] = p.clamp(Vector2(30, 12), Vector2(882, TacticList.DEEP - 12))
	if one:
		_follow(int(id.trim_prefix(k)))
	queue_redraw()


## Where he stands when they have the ball, from where he was put: as far from the tactic's own place.
func _follow(i: int) -> void:
	var own: PackedVector2Array = TacticList.roles(base)[i]
	spots.without[i] = (own[TacticList.WITHOUT] + spots.with[i] - own[TacticList.WITH]).clamp(Vector2(30, 12), Vector2(882, TacticList.DEEP - 12))


func _shown() -> Array:
	return ["with"] if one else PHASES


func _on_screen(k: String, p: Vector2) -> Vector2:
	var r: Rect2 = _pitches[k]
	return r.position + p / Vector2(TacticFile.PITCH) * r.size


func _on_pitch(k: String, p: Vector2) -> Vector2:
	var r: Rect2 = _pitches[k]
	return (p - r.position) / r.size * Vector2(TacticFile.PITCH)


func _lay_out() -> void:
	_u = ModernStyle.unit(size)
	var u := _u
	_areas = []
	var top := 150 * u
	var high := size.y - top - 116 * u
	var wide := minf(high * 0.95, (size.x - 120 * u) / 2.0)   # wider than it is, so the men have room
	_pitches = {"with": Rect2(size.x / 2.0 - 20 * u - wide, top, wide, high), "without": Rect2(size.x / 2.0 + 20 * u, top, wide, high)}
	if one:
		_pitches.with = Rect2(size.x / 2.0 - wide * 0.65, top, wide * 1.3, high)
	if spots.with.size() == TacticFile.ROLES:
		for k in _shown():
			for i in TacticFile.ROLES:
				_areas.append([Rect2(_on_screen(k, spots[k][i]) - Vector2(15, 15) * u, Vector2(30, 30) * u), k + str(i)])
	var y := size.y - 74 * u
	var x := size.x / 2.0 - 528 * u
	for b in [["slot", 320], ["shape", 250], ["reset", 158], ["delete", 112], ["cancel", 100], ["save", 136]]:
		_areas.append([Rect2(x, y, (int(b[1]) - 10) * u, 50 * u), b[0]])
		x += (int(b[1]) + 0) * u


func _rect(id: String) -> Rect2:
	for a in _areas:
		if a[1] == id:
			return a[0]
	return Rect2()


func _name(i: int) -> String:
	if i + 1 >= eleven.size():
		return ""
	var n := String(eleven[i + 1].name).to_upper()   # the surname: the names run into each other
	return n.get_slice(".", n.count(".")) if "." in n else n.get_slice(" ", n.count(" "))


func _number(i: int) -> String:
	return str(BestLineup.number(eleven[i + 1], team)) if team != null and i + 1 < eleven.size() else str(BestLineup.number_of(i + 2, base))


func _draw() -> void:
	_lay_out()
	var u := _u
	ModernStyle.page(self, size)
	ModernStyle.text(self, Rect2(40 * u, 26 * u, size.x - 80 * u, 46 * u), "Move players", 34 * u, ModernStyle.TEXT, 0)
	var hint := "Drag a player, or choose one, fire to pick him up and fire to put him down. Made from %s" % TacticList.name_of(base)
	if _held != "":
		hint = "Moving %s: fire puts him down, B or Esc puts him back" % _name(int(_held.trim_prefix(_phase(_held)))).capitalize()
	ModernStyle.text(self, Rect2(40 * u, 70 * u, size.x - 80 * u, 24 * u), _said if _said != "" else hint, 18 * u, ModernStyle.ACCENT if _said != "" or _held != "" else ModernStyle.DIM, 0)
	draw_rect(Rect2(40 * u, 100 * u, 64 * u, 3 * u), ModernStyle.ACCENT)
	for k in _shown():
		_draw_pitch(k)
	var held_by := TacticList.mine().has(slot)
	var r := _rect("slot")
	var lit := _at == "slot"
	ModernStyle.box(self, r, ModernStyle.BUTTON_HOVER if lit else ModernStyle.BUTTON, 8 * u, ModernStyle.ACCENT if lit else Color(0, 0, 0, 0), 1.5 * u if lit else 0.0)
	for d in [-1, 1]:
		ModernStyle._triangle(self, Vector2(r.position.x + 20 * u if d < 0 else r.end.x - 20 * u, r.get_center().y), 7 * u, d, ModernStyle.TEXT)
	ModernStyle.text(self, r.grow_individual(-36 * u, 0, -36 * u, 0), "Keep as MY TACTIC %d%s" % [slot - TacticList.MINE + 1, (" (replaces it)" if held_by and slot != from else "") if held_by else " (new)"], 18 * u, ModernStyle.TEXT, 1)
	ModernStyle.button(self, _rect("shape"), "ATTACK AND DEFENCE" if one else "ONE SHAPE", u, _at == "shape")
	ModernStyle.button(self, _rect("reset"), "START AGAIN", u, _at == "reset")
	if held_by:
		ModernStyle.button(self, _rect("delete"), "DELETE", u, _at == "delete")
	ModernStyle.button(self, _rect("cancel"), "BACK", u, _at == "cancel")
	ModernStyle.button(self, _rect("save"), "KEEP IT", u, _at == "save", true)


func _draw_pitch(k: String) -> void:
	var u := _u
	var r: Rect2 = _pitches[k]
	ModernStyle.text(self, Rect2(r.position.x, r.position.y - 32 * u, r.size.x, 26 * u), "YOUR SHAPE: THE LINE SHOWS WHERE HE GOES WITHOUT THE BALL" if one else "ATTACK: WE HAVE THE BALL" if k == "with" else "DEFENCE: THEY HAVE THE BALL", 18 * u, ModernStyle.ACCENT, 1)
	for i in 12:
		draw_rect(Rect2(r.position.x, r.position.y + r.size.y * i / 12.0, r.size.x, r.size.y / 12.0 + 0.5), Color8(0x1f, 0x5a, 0x2c) if i % 2 else Color8(0x24, 0x66, 0x32))
	var c := Color(1, 1, 1, 0.6)
	var w := 1.5 * u
	draw_rect(r, c, false, w)
	draw_line(Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y), c, w)
	draw_arc(r.get_center(), r.size.x * 0.1, 0.0, TAU, 40, c, w)
	for end in 2:
		for box in [[0.6, 0.155], [0.27, 0.055]]:
			var b := Vector2(r.size.x * box[0], r.size.y * box[1])
			draw_rect(Rect2(Vector2(r.get_center().x - b.x / 2.0, r.position.y if end == 0 else r.end.y - b.y), b), c, false, w)
	# The ball, in the middle of the zone these places are for.
	var ball := _on_screen(k, Vector2(456, 522 if k == "with" else 870))
	draw_circle(ball, 6 * u, Color.WHITE)
	draw_arc(ball, 6 * u, 0, TAU, 16, Color(0, 0, 0, 0.7), 1.5 * u)
	draw_circle(_on_screen(k, Vector2(456, 1345)), 11 * u, Color(0.6, 0.6, 0.6))
	ModernStyle.text(self, Rect2(_on_screen(k, Vector2(456, 1345)) - Vector2(11, 11) * u, Vector2(22, 22) * u), "1", 13 * u, ModernStyle.DARK_TEXT, 1)
	if spots[k].size() != TacticFile.ROLES:
		return
	var other: String = PHASES[1 - PHASES.find(k)]
	var chosen := int(_at.trim_prefix(_phase(_at))) if _phase(_at) != "" else -1
	if chosen >= 0:   # where he is on the other pitch, and how far that is
		draw_line(_on_screen(k, spots[k][chosen]), _on_screen(k, spots[other][chosen]), Color(1, 1, 1, 0.5), 1.5 * u, true)
		draw_circle(_on_screen(k, spots[other][chosen]), 4 * u, Color(1, 1, 1, 0.6))
	for i in TacticFile.ROLES:
		var id: String = k + str(i)
		var at := _on_screen(k, spots[k][i])
		var here := _at == id
		draw_circle(at + Vector2(1.5, 1.5) * u, 14 * u, Color(0, 0, 0, 0.5))
		draw_circle(at, (16 if here else 13) * u, Color.WHITE if here or i == chosen else ModernStyle.ACCENT)
		if here:
			draw_arc(at, 19 * u, 0, TAU, 32, ModernStyle.ACCENT, (4 if _held == id else 2) * u)
		ModernStyle.text(self, Rect2(at - Vector2(14, 14) * u, Vector2(28, 28) * u), _number(i), 15 * u, ModernStyle.DARK_TEXT, 1)
		ModernStyle.text(self, Rect2(at.x - 60 * u, at.y + 14 * u, 120 * u, 16 * u), _name(i), 11 * u, Color.WHITE if here or i == chosen else Color(1, 1, 1, 0.75), 1)


func _hit(p: Vector2) -> String:
	_lay_out()
	var best := ""
	var near := INF
	for a in _areas:
		if a[1] == "delete" and not TacticList.mine().has(slot):
			continue
		var d := (a[0] as Rect2).get_center().distance_to(p)
		if (a[0] as Rect2).has_point(p) and d < near:   # two men close together: the nearer
			near = d
			best = a[1]
	return best


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _drag:
			_put(_held, _on_pitch(_phase(_held), event.position))
		elif _held == "":
			var h := _hit(event.position)
			if h != "" and h != _at:
				_at = h
				queue_redraw()
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if not event.pressed:
			if _drag:
				_drag = false
				_held = ""
				queue_redraw()
			return
		if _held != "":
			_held = ""
			queue_redraw()
			return
		var h := _hit(event.position)
		if h == "":
			return
		_at = h
		if _phase(h) != "":
			_held = h
			_was = _spot(h)
			_drag = true
			_said = ""
			queue_redraw()
		elif h == "slot":
			_step(-1 if event.position.x < _rect("slot").get_center().x else 1)
		else:
			press(h)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event is InputEventMouse:
		return
	var way := Vector2.ZERO
	for a in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
		if event.is_action(a[0]):
			get_viewport().set_input_as_handled()
			if event.is_action_pressed(a[0], true):
				way = a[1]
	if way != Vector2.ZERO and _held == "":
		move(way)
	if _age < 0.25:
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if _held != "":
			_put(_held, _was)
			_held = ""
			_drag = false
		else:
			press("cancel")
	elif event.is_action_pressed("ui_accept") and not event.is_echo() or event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_K:
		get_viewport().set_input_as_handled()
		press(_at)


## To the nearest that way; on the slot, left and right change it.
func move(way: Vector2) -> void:
	_lay_out()
	queue_redraw()
	if _at == "slot" and way == Vector2.LEFT:
		_step(-1)
		return
	var from_at := _rect(_at).get_center()
	var best := INF
	var to := _at
	for a in _areas:
		if a[1] == _at or a[1] == "delete" and not TacticList.mine().has(slot):
			continue
		var d: Vector2 = (a[0] as Rect2).get_center() - from_at
		var along := d.dot(way)
		if along < 2.0:
			continue
		var score := along + absf(d.dot(Vector2(way.y, way.x))) * 2.0
		if score < best:
			best = score
			to = a[1]
	_at = to


func _step(by: int) -> void:
	slot = TacticList.MINE + posmod(slot - TacticList.MINE + by, TacticList.MINE_COUNT)
	queue_redraw()


func press(id: String) -> void:
	queue_redraw()
	_said = ""
	if _phase(id) != "":
		if _held == "":
			_held = id
			_was = _spot(id)
		else:
			_held = ""
		return
	match id:
		"slot":
			_step(1)
		"shape":
			one = not one
			if one:
				_two = spots.without.duplicate()
				for i in TacticFile.ROLES:
					_follow(i)
				_said = "One shape: everyone keeps it, further back without the ball"
			else:
				if not _two.is_empty():
					spots.without = _two
				_said = "Two pitches: where each man is with the ball, and without it"
			_two = _two if one else []
		"reset":
			_read(base)
			_said = "Everyone back as in %s" % TacticList.name_of(base)
		"delete":
			TacticList.save_mine(slot, {})
			_said = "MY TACTIC %d deleted" % (slot - TacticList.MINE + 1)
			_at = "slot"
		"cancel":
			closed.emit(-1)
		"save":
			TacticList.save_mine(slot, record())
			closed.emit(slot)
