class_name ReplayStore
extends RefCounted
## Saved action replays (the original saved replays to a data disk). A replay is the
## per-tick draw lists of the match view plus what's needed to draw them again: teams,
## pitch. It holds positions from the player's own match and no original game data.

## Overridable for tests.
static var DIR := "user://replays"
const FORMAT := 2  # 2: draw entries hold world point + screen offset (both views)

## A replay chosen on the Replays screen, for the match view to play on load.
static var pending: Dictionary = {}
## Menu screen to show when the menu next loads (back from watching a replay).
static var return_screen := ""


## The folder in use: --replay-dir= (tests) or DIR.
static func folder() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--replay-dir="):
			return a.substr(13)
	return DIR


static func save(history: Array, home: String, away: String, pitch: String, score: Array) -> String:
	var DIR := folder()
	DirAccess.make_dir_recursive_absolute(DIR)
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var safe := func(spec: String) -> String: return spec.get_slice(":", 1).validate_filename().replace(" ", "_")
	var path := DIR.path_join("%s_%s_v_%s.replay" % [stamp, safe.call(home), safe.call(away)])
	var f := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_var({"format": FORMAT, "home": home, "away": away, "pitch": pitch, "score": score,
		"saved": Time.get_datetime_string_from_system(), "history": history})
	f.close()
	return path


static func list() -> PackedStringArray:
	var out := PackedStringArray()
	var DIR := folder()
	var d := DirAccess.open(DIR)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".replay"):
			out.append(DIR.path_join(f))
	out.sort()
	out.reverse()  # newest first (names start with the date)
	return out


static func load_file(path: String) -> Dictionary:
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return {}
	var d: Variant = f.get_var()
	f.close()
	if typeof(d) != TYPE_DICTIONARY or int(d.get("format", 0)) != FORMAT:
		return {}
	return d
