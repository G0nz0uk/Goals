class_name MenuMusic
extends Node
## Music for the menus: a recording of the owner's choosing (owner, 13 Dec: the generated loop that
## was here is gone, "I'll sort a wav"). Plays the first file found, looped:
##   user://music/menu.wav, .ogg or .mp3 (the player's own: the save folder's "music"), then
##   res://audio/music/menu.wav, .ogg or .mp3 (in the game, built in; game/audio/music/ is kept
##   out of git, as the crowd recordings are, until its licence is known)
## and nothing when there's none. Option Sound > "Menu music". The match scene doesn't have it
## (main.gd's screens). Fades in and out over FADE_SECONDS.

const NAMES := ["menu.wav", "menu.ogg", "menu.mp3"]
const PLACES := ["user://music", "res://audio/music"]
const LEVEL_DB := -10.0
const FADE_SECONDS := 2.0

var _player: AudioStreamPlayer
var _fade := 0.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless" or Array(OS.get_cmdline_user_args()).any(func(a): return String(a).begins_with("--shot")):
		set_process(false)   # not for tests and screenshots
		return
	var stream := find_stream()
	if stream == null:
		set_process(false)
		return
	_player = AudioStreamPlayer.new()
	_player.stream = stream
	_player.volume_db = -80.0
	_player.finished.connect(func(): _player.play())   # loop whatever the file's own loop setting
	add_child(_player)


static func find_stream() -> AudioStream:
	for place in PLACES:
		for n in NAMES:
			var path: String = place.path_join(n)
			if place.begins_with("res://"):
				if ResourceLoader.exists(path):
					return load(path)
				continue
			if not FileAccess.file_exists(path):
				continue
			match n.get_extension():
				"wav":
					return AudioStreamWAV.load_from_file(path)
				"ogg":
					return AudioStreamOggVorbis.load_from_file(path)
				"mp3":
					return AudioStreamMP3.load_from_file(path)
	return null


func _process(delta: float) -> void:
	var on := bool(Settings.get_value("sound", "menu_music"))
	_fade = move_toward(_fade, 1.0 if on else 0.0, delta / FADE_SECONDS)
	if _fade <= 0.0:
		if _player.playing:
			_player.stop()
		return
	if not _player.playing:
		_player.play()
	_player.volume_db = linear_to_db(_fade * db_to_linear(LEVEL_DB))
