extends Node
## Autoload "GameData": the player's imported disks, cached in user://gamedata.
## Nothing from the original game is shipped with the port.

signal changed

const DIR := "user://gamedata"
const MANIFEST := DIR + "/manifest.json"

var disks := {}  # 1/2 -> GoalDisk
var manifest := {}
var _cache := {}


## The game's name as players see it (owner, 6 Dec: "let's call the game Goals!"). The project's
## own name stays "Goal! v2" (project.godot), because Godot names the save folder after it: changing
## it would leave everyone's saves, settings and imported disks behind.
const TITLE := "Goals!"


## The release's version (project.godot config/version, such as "1.2.4"), shown on the title
## screen (owner, 8 Dec).
static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


func _ready() -> void:
	get_window().title = TITLE
	load_cached()
	# Pad A/B in menus (Settings.add_pad_menu_buttons); again when a pad is plugged in.
	Settings.add_pad_menu_buttons()
	# A method, disconnected on exit: a lambda here made Godot crash on quit (0xC0000005).
	Input.joy_connection_changed.connect(_on_joy_changed)


func _exit_tree() -> void:
	if Input.joy_connection_changed.is_connected(_on_joy_changed):
		Input.joy_connection_changed.disconnect(_on_joy_changed)


func _on_joy_changed(_device: int, _connected: bool) -> void:
	Settings.add_pad_menu_buttons()


func ready_to_play() -> bool:
	return disks.has(1) and disks.has(2)


## Loads and re-verifies the cached disks. Returns true when both are valid.
func load_cached() -> bool:
	disks.clear()
	_cache.clear()
	if not FileAccess.file_exists(MANIFEST):
		return false
	manifest = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if typeof(manifest) != TYPE_DICTIONARY:
		manifest = {}
		return false
	for n in [1, 2]:
		var path := "%s/disk%d.adf" % [DIR, n]
		if not FileAccess.file_exists(path):
			continue
		var data := FileAccess.get_file_as_bytes(path)
		var info := KnownReleases.describe(ByteUtil.sha1_hex(data))
		if info.is_empty() or info.disk != n:
			push_warning("Cached disk %d failed verification; re-import needed." % n)
			continue
		disks[n] = GoalDisk.open(data)
	return ready_to_play()


## Stores the disks an importer found. Partial imports are kept so the player can
## add the other disk afterwards.
func install(importer: GoalImporter) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for n in importer.found:
		var e: Dictionary = importer.found[n]
		var f := FileAccess.open("%s/disk%d.adf" % [DIR, n], FileAccess.WRITE)
		f.store_buffer(e.data)
		f.close()
		manifest["disk%d" % n] = {"sha1": e.sha1, "source": e.source, "release": e.release,
			"imported": Time.get_datetime_string_from_system()}
	var m := FileAccess.open(MANIFEST, FileAccess.WRITE)
	m.store_string(JSON.stringify(manifest, "  "))
	m.close()
	load_cached()
	changed.emit()


func forget() -> void:
	for n in [1, 2]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/disk%d.adf" % [DIR, n]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MANIFEST))
	disks.clear()
	manifest = {}
	_cache.clear()
	changed.emit()


func has_file(file_name: String) -> bool:
	for n in disks:
		if disks[n].has(file_name):
			return true
	return false


## Raw bytes of a file from either disk.
func read(file_name: String) -> PackedByteArray:
	for n in disks:
		if disks[n].has(file_name):
			return disks[n].read(file_name)
	push_error("No original file named %s" % file_name)
	return PackedByteArray()


## Memoised decode helper: GameData.cached("pitch:vnorm1", func(): ...).
func cached(key: String, make: Callable) -> Variant:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]
