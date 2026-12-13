class_name MenuMusic
extends Node
## Temporary relaxing music for the menus (andre, 13 Dec: "add some temporary relaxing music to
## the menu until I find something"). v2's own, made here, no recording: a slow round of four soft
## pad chords (Fmaj7, Em7, Dm7, Cmaj7, 8 s each, each fading into the next over 4 s) with a few
## quiet bell notes from the C major pentatonic over it.
## Cheap to make: one second of a soft tone (a sine with a little octave and twelfth, a whole
## number of cycles so it loops cleanly) and one bell strike are made once; the chords are
## players of that tone at each note's pitch (two slightly apart, one each side), their volumes
## eased here. Option Sound > "Menu music". The match scene doesn't have it (main.gd's screens).

const RATE := 22050
const BASE_HZ := 220.0          # the tone sample's pitch (220 whole cycles in its second)
const CHORD_SECONDS := 8.0
const CROSSFADE := 4.0
const CHORDS := [   # MIDI notes
	[41, 53, 57, 60, 64],   # Fmaj7: F2 F3 A3 C4 E4
	[40, 52, 55, 59, 62],   # Em7:   E2 E3 G3 B3 D4
	[38, 50, 53, 57, 60],   # Dm7:   D2 D3 F3 A3 C4
	[36, 48, 52, 55, 59],   # Cmaj7: C2 C3 E3 G3 B3
]
const BELLS := [72, 74, 76, 79, 81, 84]   # C5 D5 E5 G5 A5 C6
const LEVEL_DB := -14.0
const FADE_SECONDS := 4.0

static var _tone: AudioStreamWAV = null
static var _bell: AudioStreamWAV = null

var _voices: Array = []        # [{player, chord, gain}]
var _bells: Array = []
var _t := 0.0
var _chord := -1
var _next_bell := 2.0
var _fade := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if DisplayServer.get_name() == "headless" or Array(OS.get_cmdline_user_args()).any(func(a): return String(a).begins_with("--shot")):
		set_process(false)   # not for tests and screenshots
		return
	if _tone == null:
		_tone = _make_tone()
		_bell = _make_bell()
	_rng.seed = 2026
	for k in 4:
		var p := AudioStreamPlayer.new()
		p.stream = _bell
		p.volume_db = -80.0
		add_child(p)
		_bells.append(p)


func _process(delta: float) -> void:
	var on := bool(Settings.get_value("sound", "menu_music"))
	_fade = move_toward(_fade, 1.0 if on else 0.0, delta / FADE_SECONDS)
	if _fade <= 0.0:
		for v in _voices:
			v.player.queue_free()
		_voices.clear()
		_chord = -1
		_t = 0.0
		return
	_t += delta
	var k := int(_t / CHORD_SECONDS) % CHORDS.size()
	if k != _chord:
		_chord = k
		_start_chord(k)
	var master := _fade * db_to_linear(LEVEL_DB)
	for v in _voices.duplicate():
		var target := 1.0 if int(v.chord) == _chord else 0.0
		v.gain = move_toward(float(v.gain), target, delta / CROSSFADE)
		if float(v.gain) <= 0.0 and target == 0.0:
			v.player.queue_free()
			_voices.erase(v)
			continue
		var breathe := 0.85 + 0.15 * sin(TAU * 0.07 * _t + float(v.phase))
		var g := smoothstep(0.0, 1.0, float(v.gain)) * float(v.amp) * breathe * master
		v.player.volume_db = linear_to_db(maxf(g, 0.00001))
	_next_bell -= delta
	if _next_bell <= 0.0:
		_next_bell = _rng.randf_range(1.8, 3.6)
		var p: AudioStreamPlayer = _bells[_rng.randi() % _bells.size()]
		p.pitch_scale = _hz(int(BELLS[_rng.randi() % BELLS.size()])) / BASE_HZ / 4.0
		p.volume_db = linear_to_db(0.35 * master)
		p.play()


func _start_chord(k: int) -> void:
	var notes: Array = CHORDS[k]
	for i in notes.size():
		for side in 2:
			var p := AudioStreamPlayer.new()
			p.stream = _tone
			p.pitch_scale = _hz(int(notes[i])) / BASE_HZ * (0.9985 if side == 0 else 1.0015)
			p.volume_db = -80.0
			add_child(p)
			p.play(_rng.randf() * 0.9)   # each voice from its own place: no beating in step
			_voices.append({"player": p, "chord": k, "gain": 0.0, "amp": (0.5 if i == 0 else 0.32), "phase": i + side * 0.5})


static func _hz(note: int) -> float:
	return 440.0 * pow(2.0, (note - 69) / 12.0)


## One second of the soft tone, looped.
static func _make_tone() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(RATE * 2)
	for i in RATE:
		var x := TAU * BASE_HZ * i / RATE
		var y := sin(x) + 0.22 * sin(2.0 * x) + 0.06 * sin(3.0 * x)
		data.encode_s16(i * 2, roundi(y * 0.7 * 32767.0 / 1.28))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = RATE
	return s


## A bell strike (at four times BASE_HZ: 880 Hz), 3 s, dying away.
static func _make_bell() -> AudioStreamWAV:
	var n := RATE * 3
	var data := PackedByteArray()
	data.resize(n * 2)
	var f := BASE_HZ * 4.0
	for i in n:
		var t := float(i) / RATE
		var env := (1.0 - exp(-t * 80.0)) * exp(-t * 1.7)
		var y := env * (sin(TAU * f * t) + 0.25 * sin(TAU * f * 2.76 * t) * exp(-t * 3.0))
		data.encode_s16(i * 2, roundi(y * 0.6 * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	return s
