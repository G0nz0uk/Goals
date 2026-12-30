class_name MenuMusic
extends Node
## Music for the menus. The player's own songs (owner, 19 Dec: "allow people to add their own music"): every .wav, .ogg
## and .mp3 in user://music, added on Options > Sound or put there by hand, in a random order, each
## once before any comes again. Without any, the game's own: res://audio/music/menu.wav, .ogg or .mp3 (the owner's, 30 Dec;
## game/audio/music/ is kept out of git, as the crowd recordings are, and goes in the builds); else nothing. It is made by
## tools/make_menu_music.ps1 so that it goes round without a gap, and carries on from where it was after a match.
## Options Sound > "Menu music" and "Music volume". The match scene doesn't have it (main.gd's screens). Fades in and out over FADE_SECONDS.

const BUILT_IN := ["res://audio/music/menu.wav", "res://audio/music/menu.ogg", "res://audio/music/menu.mp3"]
const TYPES := ["wav", "ogg", "mp3"]
const FADE_SECONDS := 2.0

static var folder := "user://music"   # tests use their own
static var _here: MenuMusic
static var _resume := 0.0   # where the game's own music is, for when the menus open again (kept as it plays: by _exit_tree it has stopped)

var _player: AudioStreamPlayer
var _fade := 0.0
var _queue: Array = []
var _last := ""


func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless" or Array(OS.get_cmdline_user_args()).any(func(a): return String(a).begins_with("--shot")):
		return   # not for tests and screenshots
	_here = self
	_player = AudioStreamPlayer.new()
	_player.volume_db = -80.0
	_player.finished.connect(_next)
	add_child(_player)
	_next()


func _exit_tree() -> void:
	if _here == self:
		_here = null


## The option's 0 to 1 as a level: squared, so that each step sounds about as big as the last. The usual 0.6 is -9 dB.
static func level(volume: float) -> float:
	return clampf(volume, 0.0, 1.0) ** 2


## The player's songs: file names, in order.
static func songs() -> Array:
	var out := []
	for f in DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray():
		if f.get_extension().to_lower() in TYPES:
			out.append(f)
	out.sort_custom(func(a, b): return String(a).naturalnocasecmp_to(b) < 0)
	return out


## A sound file as a stream that ends (whatever loop the file has of its own), null if it can't be read.
static func read(path: String) -> AudioStream:
	var s: AudioStream = null
	match path.get_extension().to_lower():
		"wav":
			s = AudioStreamWAV.load_from_file(path)
			if s:
				(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
		"ogg":
			s = AudioStreamOggVorbis.load_from_file(path)
			if s:
				(s as AudioStreamOggVorbis).loop = false
		"mp3":
			s = AudioStreamMP3.load_from_file(path)
			if s:
				(s as AudioStreamMP3).loop = false
	return s if s != null and s.get_length() > 0.5 else null


## Copies a song into the folder and plays it. Returns what went wrong, "" for nothing.
static func add(path: String) -> String:
	if not path.get_extension().to_lower() in TYPES:
		return "Only .wav, .ogg and .mp3 files can be used"
	if read(path) == null:
		return "%s couldn't be read as music" % path.get_file()
	DirAccess.make_dir_recursive_absolute(folder)
	var name := path.get_file()
	var to := folder.path_join(name)
	if ProjectSettings.globalize_path(to).simplify_path() == ProjectSettings.globalize_path(path).simplify_path():
		return ""   # it is there already
	var n := 2
	while FileAccess.file_exists(to):
		name = "%s (%d).%s" % [path.get_file().get_basename(), n, path.get_extension()]
		to = folder.path_join(name)
		n += 1
	if DirAccess.copy_absolute(path, to) != OK:
		return "%s couldn't be copied" % path.get_file()
	changed(name)
	return ""


## Takes a song out of the folder, to the computer's bin where it has one.
static func remove(name: String) -> void:
	var path := ProjectSettings.globalize_path(folder.path_join(name.get_file()))
	if _here and _here._last == name:
		_here._player.stop()
		_here._player.stream = null
	if OS.move_to_trash(path) != OK:
		DirAccess.remove_absolute(path)
	changed()


## The songs are others now: play this one, or go on if the one playing is still there.
static func changed(play := "") -> void:
	if _here == null:
		return
	_here._queue = [play] if play != "" else []
	if play != "" or _here._player.stream == null or (_here._last != "" and not _here._last in songs()) or (_here._last == "" and not songs().is_empty()):
		_here._next()


## The next song, or silence when there is none.
func _next() -> void:
	_player.stop()
	_player.stream = null
	var mine := songs()
	_queue = _queue.filter(func(n): return n in mine)
	if _queue.is_empty():
		_queue = mine
		_queue.shuffle()
		if _queue.size() > 1 and _queue[0] == _last:
			_queue.push_back(_queue.pop_front())
	while not _queue.is_empty() and _player.stream == null:
		_last = _queue.pop_front()
		_player.stream = read(folder.path_join(_last))
	if _player.stream == null:
		_last = ""
		for path in BUILT_IN:
			if ResourceLoader.exists(path):
				_player.stream = load(path)
				break
	set_process(_player.stream != null)
	if _player.stream != null and _fade > 0.0:
		_player.play()


func _process(delta: float) -> void:
	var on := bool(Settings.get_value("sound", "menu_music"))
	var was := _fade
	_fade = move_toward(_fade, 1.0 if on else 0.0, delta / FADE_SECONDS)
	if _fade <= 0.0:
		if _player.playing:
			_player.stop()
		return
	if was <= 0.0:
		_player.play(_resume if _last == "" else 0.0)   # only here: at a song's end _next() goes on (started again here, it would play the same one for ever)
	if _last == "" and _player.playing:
		_resume = _player.get_playback_position()
	_player.volume_db = linear_to_db(maxf(_fade * level(float(Settings.get_value("sound", "music_volume"))), 0.0001))
