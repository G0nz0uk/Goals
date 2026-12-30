class_name AssistantPage
extends Control
## v2 (owner, 22 Dec): the assistant's advice (Assistant), before a match and at half time: what he has seen, then what he'd do,
## each thing to agree to or leave. Mouse, keys and pad.

signal done

var title := "Assistant"
var advice := {}                      # Assistant.before() or half_time()
var set_tactic := Callable()          # (tactic)
var make_sub := Callable()            # (sub: {slot, off, on, why}) -> bool
var backdrop := Color(0, 0, 0, 0.8)
var _areas: Array = []                # [Rect2, id]
var _at := ""
var _agreed := {}
var _age := 0.0
var _u := 1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_mode = FOCUS_ALL
	_at = _ids()[0]
	grab_focus.call_deferred()


func _process(delta: float) -> void:
	_age += delta


## What there is to agree to, then BACK.
func _ids() -> Array:
	var out := []
	if int(advice.tactic) != int(advice.now):
		out.append("tactic")
	for i in advice.subs.size():
		out.append("sub%d" % i)
	if out.size() > 1:
		out.push_front("all")
	return out + ["done"]


func _words(id: String) -> String:
	if id == "done":
		return "BACK"
	if id == "all":
		return "AGREE TO ALL OF IT"
	var said := "DONE:  " if _agreed.has(id) else "AGREE:  "
	if id == "tactic":
		return said + "PLAY %s" % TacticList.name_of(int(advice.tactic))
	var s: Dictionary = advice.subs[int(id.substr(3))]
	return said + "%s (%d) FOR %s (%d), %s" % [String(s.on.name).to_upper(), PlayerRating.of(s.on), String(s.off.name).to_upper(), PlayerRating.of(s.off), s.why]


func _lay_out() -> void:
	_u = ModernStyle.unit(size)
	var u := _u
	_areas = []
	var wide := minf(size.x - 80 * u, 860 * u)
	var y: float = 130 * u + advice.lines.size() * 38 * u + 30 * u
	for id in _ids():
		if id == "done":
			_areas.append([Rect2(size.x / 2.0 - 130 * u, size.y - 74 * u, 260 * u, 50 * u), id])
		else:
			_areas.append([Rect2(size.x / 2.0 - wide / 2.0, y, wide, 50 * u), id])
			y += 60 * u


func _draw() -> void:
	_lay_out()
	var u := _u
	draw_rect(Rect2(Vector2.ZERO, size), Color(backdrop.r, backdrop.g, backdrop.b, maxf(backdrop.a, 0.82)))
	ModernStyle.text(self, Rect2(40 * u, 26 * u, size.x - 80 * u, 46 * u), title, 34 * u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, Rect2(40 * u, 70 * u, size.x - 80 * u, 24 * u), "What your assistant thinks. Agree to what you like, and leave the rest", 18 * u, ModernStyle.DIM, 0)
	draw_rect(Rect2(40 * u, 100 * u, 64 * u, 3 * u), ModernStyle.ACCENT)
	for i in advice.lines.size():
		ModernStyle.text(self, Rect2(40 * u, 130 * u + i * 38 * u, size.x - 80 * u, 30 * u), advice.lines[i], 21 * u, ModernStyle.TEXT, 1)
	for a in _areas:
		ModernStyle.button(self, a[0], _words(a[1]), u, _at == a[1], a[1] == "done")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_lay_out()
		for a in _areas:
			if (a[0] as Rect2).has_point(event.position):
				if _at != a[1]:
					_at = a[1]
					queue_redraw()
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
					press(a[1])
					accept_event()
				return


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _age < 0.25 or event is InputEventMouse:
		return
	var ids := _ids()
	var used := true
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		done.emit()
	elif event.is_action_pressed("ui_accept") and not event.is_echo() or event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_K:
		press(_at)
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("ui_left", true):
		_at = ids[posmod(ids.find(_at) - 1, ids.size())]
	elif event.is_action_pressed("ui_down", true) or event.is_action_pressed("ui_right", true):
		_at = ids[posmod(ids.find(_at) + 1, ids.size())]
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()
		queue_redraw()


func press(id: String) -> void:
	queue_redraw()
	if id == "done":
		done.emit()
	elif id == "all":
		for k in _ids():
			if k != "all" and k != "done":
				_agree(k)
		_at = "done"
	else:
		_agree(id)


func _agree(id: String) -> void:
	if _agreed.has(id):
		return
	if id == "tactic":
		if set_tactic.is_valid():
			set_tactic.call(int(advice.tactic))
		_agreed[id] = true
	elif make_sub.is_valid() and make_sub.call(advice.subs[int(id.substr(3))]):
		_agreed[id] = true
