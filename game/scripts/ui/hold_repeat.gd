extends Node
## Up or down held on the D-pad, the stick or the keys keeps moving (owner, 20 Dec: "hold up or down on the dpad and it
## should continue up or down"): a pad's button says so only once, so this presses it again for the screen on show after
## DELAY seconds, then every STEP, quicker after FAST_AFTER. The presses go to the screens alone (push_input), not to
## Input, so nothing reads as held afterwards. In a match `when` limits it to its pages. Times are v2's choices.

const DELAY := 0.4
const STEP := 0.09
const FAST := 0.045
const FAST_AFTER := 1.6
const ACTIONS := ["ui_up", "ui_down"]

var when := Callable()      # returns whether a page is open (empty: always)
var _held := ""
var _time := 0.0
var _next := DELAY
var _keys := false          # held on the keyboard


func _input(event: InputEvent) -> void:
	for a in ACTIONS:
		if event.is_action(a) and not event is InputEventAction:
			_keys = event is InputEventKey


func _process(delta: float) -> void:
	step(delta, Input.is_action_pressed("ui_up"), Input.is_action_pressed("ui_down"))


func step(delta: float, up: bool, down: bool) -> void:
	var now := "" if up == down or (when.is_valid() and not when.call()) else (ACTIONS[0] if up else ACTIONS[1])
	if now != _held or now == "":
		_held = now
		_time = 0.0
		_next = DELAY
		return
	_time += delta
	if _time < _next:
		return
	_next = _time + (FAST if _time > FAST_AFTER else STEP)
	var on := get_viewport().gui_get_focus_owner()
	if _keys and (on is BaseButton or on is Range or on is ItemList or on is Tree or on is LineEdit or on is TextEdit):
		return                   # Godot's own controls repeat the keys themselves
	var press := InputEventAction.new()
	press.action = _held
	press.pressed = true
	get_viewport().push_input(press)
