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
	if device not in connected:
		device = -1
		if not connected.is_empty():
			select_device(connected[0])
	var keys := Vector2(
		int(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W)))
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
	fire = fire or Input.is_physical_key_pressed(KEY_K) or Input.is_physical_key_pressed(KEY_SPACE)
	last_keyboard_direction = keys
	last_keyboard_fire = Input.is_physical_key_pressed(KEY_K) or Input.is_physical_key_pressed(KEY_SPACE)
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
