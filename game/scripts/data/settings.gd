class_name Settings
extends RefCounted
## Player options, saved in user://settings.cfg. Everything has a default, so a missing or
## partial file is fine.

## Overridable so tests never touch the player's settings.
static var PATH := "user://settings.cfg"
## v1's GoalPlayerInput reads pad fire buttons from here (per pad GUID, key "fire_button").
const JOYSTICK := "user://joystick.cfg"

const DEFAULTS := {
	"display": {"fullscreen": false, "vsync": true, "max_fps": 0},
	"match": {"view": "vertical", "zoom": 1.0, "original_look": false, "interpolation": true, "pitch": "norm", "length": 1,
		"home": "european.tms:Aberdeen", "away": "english.tms:Arsenal"},
	"sound": {"volume": 0.8},
	# Extra keys on top of v1's built-in WASD / arrows and K / Space.
	"keys": {"up": [], "down": [], "left": [], "right": [], "fire": []},
}
const FPS_CHOICES := [0, 60, 120, 144, 240]

static var _cfg: ConfigFile


static func reload() -> void:
	_cfg = null


static func cfg() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		if FileAccess.file_exists(PATH):
			_cfg.load(PATH)
	return _cfg


static func get_value(section: String, key: String) -> Variant:
	return cfg().get_value(section, key, DEFAULTS[section][key])


static func set_value(section: String, key: String, value: Variant) -> void:
	cfg().set_value(section, key, value)
	cfg().save(PATH)


## Applies display and sound settings to the running game.
static func apply() -> void:
	var fullscreen: bool = get_value("display", "fullscreen")
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if get_value("display", "vsync") else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(get_value("display", "max_fps"))
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(float(get_value("sound", "volume")), 0.0001)))


## Direction and fire from the player's extra key bindings.
static func extra_keys() -> Dictionary:
	var pressed := func(name: String) -> bool:
		for k in get_value("keys", name):
			if Input.is_physical_key_pressed(int(k)):
				return true
		return false
	return {"direction": Vector2(int(pressed.call("right")) - int(pressed.call("left")),
		int(pressed.call("down")) - int(pressed.call("up"))), "fire": pressed.call("fire")}


## Stores a pad's fire button in v1's joystick.cfg format.
static func set_pad_fire(device: int, button: int) -> void:
	var c := ConfigFile.new()
	if FileAccess.file_exists(JOYSTICK):
		c.load(JOYSTICK)
	c.set_value(Input.get_joy_guid(device), "fire_button", button)
	c.save(JOYSTICK)


static func pad_fire(device: int) -> int:
	var c := ConfigFile.new()
	if FileAccess.file_exists(JOYSTICK):
		c.load(JOYSTICK)
	return int(c.get_value(Input.get_joy_guid(device), "fire_button", JOY_BUTTON_A))
