class_name GoalPlayerInput
extends RefCounted
## Convert physical sticks to the Amiga's eight digital directions/one fire.
const DEAD_ZONE := 0.35
var device := -1
var fire_button := JOY_BUTTON_A
var learning_fire := false
var wait_for_release := false
var settings := ConfigFile.new()
var last_keyboard_direction := Vector2.ZERO
var last_keyboard_fire := false
var last_raw_direction := Vector2.ZERO
var last_raw_fire := false
## v2 (two players on one computer): which pad (0 the first connected, 1 the second) this player
## always uses, -1 any (the one last touched); and which keys: "both" (arrows and WASD, K or
## Space), "p1" (WASD, K or Space) or "p2" (arrows, Numpad 0 or /).
var fixed_pad := -1
var key_set := "both"

static func digital_direction(axes: Vector2, dpad: Vector2 = Vector2.ZERO) -> Vector2:
	var raw := dpad if dpad != Vector2.ZERO else axes
	return Vector2(-1 if raw.x < -DEAD_ZONE else (1 if raw.x > DEAD_ZONE else 0),
		-1 if raw.y < -DEAD_ZONE else (1 if raw.y > DEAD_ZONE else 0))

func load_settings() -> void:
	if FileAccess.file_exists("user://joystick.cfg"):
		settings.load("user://joystick.cfg")

func select_device(id: int) -> void:
	device = id
	fire_button = int(settings.get_value(Input.get_joy_guid(id),"fire_button",JOY_BUTTON_A))

func handle_event(event: InputEvent) -> void:
	if fixed_pad >= 0 and not learning_fire:
		return   # two players: each keeps his own pad
	if event is InputEventJoypadButton and event.pressed:
		if learning_fire:
			select_device(event.device)
			fire_button = event.button_index
			settings.set_value(Input.get_joy_guid(device),"fire_button",fire_button)
			settings.save("user://joystick.cfg")
			learning_fire = false
			wait_for_release = true
		elif not wait_for_release:
			select_device(event.device)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.65 and event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		if not learning_fire and not wait_for_release:
			select_device(event.device)

func sample() -> Dictionary:
	var connected := Input.get_connected_joypads()
	if fixed_pad >= 0:
		if connected.size() > fixed_pad:
			if device != connected[fixed_pad]:
				select_device(connected[fixed_pad])
		else:
			device = -1
	elif device not in connected:
		device = -1
		if not connected.is_empty():
			select_device(connected[0])
	var arrows := key_set != "p1"
	var wasd := key_set != "p2"
	var key := func(k: Key) -> bool: return Input.is_physical_key_pressed(k)
	var keys := Vector2(
		int((arrows and key.call(KEY_RIGHT)) or (wasd and key.call(KEY_D))) - int((arrows and key.call(KEY_LEFT)) or (wasd and key.call(KEY_A))),
		int((arrows and key.call(KEY_DOWN)) or (wasd and key.call(KEY_S))) - int((arrows and key.call(KEY_UP)) or (wasd and key.call(KEY_W))))
	var key_fire: bool = (wasd and (key.call(KEY_K) or key.call(KEY_SPACE))) or (key_set == "p2" and (key.call(KEY_KP_0) or key.call(KEY_SLASH)))
	var direction := Vector2.ZERO
	var fire := false
	if device >= 0:
		var axes := Vector2(Input.get_joy_axis(device,JOY_AXIS_LEFT_X),Input.get_joy_axis(device,JOY_AXIS_LEFT_Y))
		var dpad := Vector2(int(Input.is_joy_button_pressed(device,JOY_BUTTON_DPAD_RIGHT))-int(Input.is_joy_button_pressed(device,JOY_BUTTON_DPAD_LEFT)),
			int(Input.is_joy_button_pressed(device,JOY_BUTTON_DPAD_DOWN))-int(Input.is_joy_button_pressed(device,JOY_BUTTON_DPAD_UP)))
		direction = digital_direction(axes,dpad)
		fire = Input.is_joy_button_pressed(device,fire_button)
	if keys != Vector2.ZERO:
		direction = keys
	fire = fire or key_fire
	last_keyboard_direction = keys
	last_keyboard_fire = key_fire
	last_raw_direction = direction
	last_raw_fire = fire
	if wait_for_release:
		if not fire:
			wait_for_release = false
		return {"direction":Vector2.ZERO,"fire":false}
	if learning_fire:
		return {"direction":Vector2.ZERO,"fire":false}
	return {"direction":direction,"fire":fire}

func status() -> String:
	if learning_fire:
		return "Press the joystick button to use as fire (Esc cancels)"
	if device < 0:
		return "Keyboard: WASD / arrows | K / Space: fire | F2: bind pad"
	return "%s | fire: button %d | F2: bind fire" % [Input.get_joy_name(device).left(28),fire_button+1]
