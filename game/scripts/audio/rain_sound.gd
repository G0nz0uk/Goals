extends Node
## v2 rain (owner's presentation list: "rain ... better sound"): the hiss of rain on the ground
## while it rains in a match (v2_weather.gd, a wet pitch with Options Weather on). Not in the
## original, and not from its samples: made here as a loop of soft noise (low-passed, with now
## and then a louder drop), the same every time (no random number generator). Presentation
## only. Volume and colour are v2's choices; quieter than the crowd.

const RATE := 22050
const SECONDS := 3.0
const VOLUME_DB := -20.0

var _player: AudioStreamPlayer


func start() -> void:
	_player = AudioStreamPlayer.new()
	_player.stream = loop()
	_player.volume_db = VOLUME_DB
	add_child(_player)
	_player.play()


## How much rain falls (0-1: a shower starting or rain stopping, v2_weather.gd).
func level(amount: float) -> void:
	if _player:
		_player.volume_db = VOLUME_DB + linear_to_db(maxf(amount, 0.001))


func pause(on: bool) -> void:
	if _player:
		_player.stream_paused = on


## The rain as a looping 16-bit stream.
static func loop() -> AudioStreamWAV:
	var n := int(RATE * SECONDS)
	var data := PackedByteArray()
	data.resize(n * 2)
	var low := 0.0
	var lower := 0.0
	var h := 0x9e3779b9
	for i in n:
		h = (h * 1103515245 + 12345) & 0x7fffffff
		var white := float(h & 0xffff) / 32768.0 - 1.0
		low += (white - low) * 0.35          # soften the hiss
		lower += (low - lower) * 0.12
		var v := (low - lower) * 0.9
		if (h >> 16) % 700 == 0:             # a drop now and then
			v += white * 0.6
		# Fade the loop's ends into each other so it doesn't click.
		var edge := minf(float(i), float(n - i)) / (RATE * 0.05)
		v *= clampf(edge, 0.0, 1.0) * 0.5 + 0.5
		var s := clampi(int(v * 26000.0), -32768, 32767)
		data.encode_s16(i * 2, s)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = n
	return wav
