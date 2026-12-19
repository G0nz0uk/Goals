extends Node
## v2 crowd generator for the Stadium crowd (match/crowd_style "stadium"). Not in the original.
## the owner, 11 Dec: "there is a high pitch echo noise that is constantly going on and crowd is on a
## loop ... the crowd need to get noisier when you get near the goal ... keeper save sounds are
## wrong and stop abruptly". A recording of a match (tests: match.tscn -- --record-audio=<wav>)
## showed why: the original's murmur (effects 21 and 22) loops bongo3, a 0.4 s drum sample, all
## match (a 108 Hz tone in 51 of 61 half-second windows, the loudness repeating every 0.37-0.45 s
## at a correlation of 0.89), and v2's bed looped the 2.4 s of cheersv2 on three players.
##
## This makes the crowd as it goes, so nothing repeats:
##  - a roar: noise shaped to a crowd's band (pink-ish, high-passed at ROAR_LOW Hz, low-passed
##    from ROAR_DULL Hz quiet to ROAR_BRIGHT Hz at its loudest), its loudness drifting slowly on
##    three slow waves and a random walk, and following level (0-1, set by the match: higher as
##    the ball nears a goal);
##  - cheering and applause: grains (GRAIN_MIN-GRAIN_MAX s, faded in and out) from random places
##    in the disks' cheersv2 and nearclap at slightly different speeds, more of them the louder
##    the crowd; cheer() and clap() swell them for a while and let them die away;
##  - one-shots (the "oooh", chant10) played once with a fade at the end.
## Everything is mixed at RATE Hz, left and right from separate noise for width, and softly
## limited so it never clips. Presentation only: its own random numbers; the simulation never
## sees it. All figures are v2's choices, set by ear against the recording.

const RATE := 16000.0
const SOURCE_RATE := 8287.0     # cheersv2's rate in the original's effects (period 428); nearclap's assumed
const ROAR_LOW := 160.0
const ROAR_DULL := 650.0
const ROAR_BRIGHT := 1900.0
const GRAIN_MIN := 0.28
const GRAIN_MAX := 0.65
const MAX_GRAINS := 10

var level := 0.3                # the crowd's excitement, 0-1 (set each match update)
var volume := 1.0               # overall, 0-1
var _level := 0.3               # level, smoothed per block
var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _sources := {}              # name -> PackedFloat32Array (-1..1)
var _grains: Array = []         # {src, pos, step, len, age, gain, kind}
var _shots: Array = []          # {src, pos, step, gain, fade_from}
var _cheer := {"amount": 0.0, "hold": 0.0, "fade": 1.0, "target": 0.0}
var _clap := {"amount": 0.0, "hold": 0.0, "fade": 1.0, "target": 0.0}
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _walk := 0.0
var _phase := [0.0, 0.0, 0.0]
# Filter states: pink noise (3 poles) per side, high-pass and two low-pass stages per side.
var _pk := [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]
var _hp := [0.0, 0.0]
var _hp_in := [0.0, 0.0]
var _lp1 := [0.0, 0.0]
var _lp2 := [0.0, 0.0]
var paused := false
var last_block := PackedVector2Array()   # tests: the last block made
static var cost_ms := 0.0       # time making the sound, ms a frame (smoothed; the match's F4 readout)


func _ready() -> void:
	_rng.randomize()
	for name in ["cheersv2", "nearclap", "chant10"]:
		var raw := OriginalBinary.file(name + ".abs")
		var f := PackedFloat32Array()
		f.resize(raw.size())
		for i in raw.size():
			var v := int(raw[i])
			f[i] = float(v - 256 if v > 127 else v) / 128.0
		_sources[name] = f
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.2
	_player = AudioStreamPlayer.new()
	_player.stream = gen
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback()
	SoundBank.played["crowd bed:generator"] = SoundBank.played.get("crowd bed:generator", 0) + 1


## A cheer: the cheering grains swell by `amount` (0-1) for `hold` s, then die away over `fade` s.
func cheer(amount: float, hold := 1.2, fade := 3.0) -> void:
	_swell(_cheer, amount, hold, fade)
	SoundBank.played["crowd:cheer"] = SoundBank.played.get("crowd:cheer", 0) + 1


## Applause, as cheer().
func clap(amount: float, hold := 1.5, fade := 3.0) -> void:
	_swell(_clap, amount, hold, fade)
	SoundBank.played["crowd:applause"] = SoundBank.played.get("crowd:applause", 0) + 1


func _swell(s: Dictionary, amount: float, hold: float, fade: float) -> void:
	s.target = maxf(float(s.target), clampf(amount, 0.0, 1.0))
	s.hold = maxf(float(s.hold), hold)
	s.fade = maxf(fade, 0.1)


## A sample once (chant10, the "oooh"), rising over its first 0.15 s and fading over its last
## third. rate: its playback rate in Hz.
func shot(name: String, gain: float, rate := SOURCE_RATE) -> void:
	if not _sources.has(name):
		return
	var src: PackedFloat32Array = _sources[name]
	_shots.append({"src": name, "pos": 0.0, "step": rate / RATE, "gain": gain, "len": float(src.size())})
	SoundBank.played["crowd:" + name] = SoundBank.played.get("crowd:" + name, 0) + 1


func pause(on: bool) -> void:
	paused = on
	if _player:
		_player.stream_paused = on


func _process(delta: float) -> void:
	if _playback == null or paused:
		return
	var t0 := Time.get_ticks_usec()
	var frames := _playback.get_frames_available()
	while frames > 0:
		var n := mini(frames, 256)
		_block(n)
		frames -= n
	cost_ms = lerpf(cost_ms, (Time.get_ticks_usec() - t0) / 1000.0, 0.1)


func _env(s: Dictionary, dt: float) -> float:
	# Rise quickly (0.25 s) to the target, hold, then fall over the fade.
	if float(s.amount) < float(s.target):
		s.amount = minf(float(s.target), float(s.amount) + dt / 0.25)
		return s.amount
	if float(s.hold) > 0.0:
		s.hold = float(s.hold) - dt
		return s.amount
	s.target = 0.0
	s.amount = maxf(0.0, float(s.amount) - dt / float(s.fade))
	return s.amount


## n frames of the crowd.
func _block(n: int) -> void:
	var dt := n / RATE
	_t += dt
	_level = move_toward(_level, clampf(level, 0.0, 1.0), dt * (0.8 if level > _level else 0.35))
	var cheer_amt := _env(_cheer, dt)
	var clap_amt := _env(_clap, dt)
	# The roar's drift: three slow waves and a random walk.
	_walk = clampf(_walk + _rng.randf_range(-1.0, 1.0) * dt * 0.6, -0.25, 0.25)
	for k in 3:
		_phase[k] = fmod(_phase[k] + dt * [0.11, 0.23, 0.47][k] * TAU, TAU)
	var drift := 1.0 + 0.12 * sin(_phase[0]) + 0.08 * sin(_phase[1]) + 0.05 * sin(_phase[2]) + _walk
	var lv := _level
	var roar := (0.10 + 0.50 * lv * lv + 0.12 * lv) * drift * volume
	var cut := ROAR_DULL + (ROAR_BRIGHT - ROAR_DULL) * lv
	var a_lp := 1.0 - exp(-TAU * cut / RATE)
	var a_hp := exp(-TAU * ROAR_LOW / RATE)
	# Grains: how many of each kind to keep going.
	var want_cheer := int(round(clampf(lv * 1.6 - 0.35, 0.0, 1.0) * 4.0 + cheer_amt * 5.0))
	var want_clap := int(round(clap_amt * 4.0))
	var have := [0, 0]
	for g in _grains:
		have[0 if g.kind == 0 else 1] += 1
	if have[0] < want_cheer and _grains.size() < MAX_GRAINS:
		_spawn("cheersv2", 0, 0.20 + 0.14 * lv + 0.22 * cheer_amt)
	if have[1] < want_clap and _grains.size() < MAX_GRAINS:
		_spawn("nearclap", 1, 0.20 + 0.20 * clap_amt)
	var out := PackedVector2Array()
	out.resize(n)
	var roar_gain := roar * 4.0
	var chan := [PackedFloat32Array(), PackedFloat32Array()]
	for c in 2:
		var o: PackedFloat32Array = chan[c]
		o.resize(n)
		# Each channel's filters in locals for the sample loop (12 Dec: the arrays' reads were
		# most of the roar's cost), written back after.
		var pk: Array = _pk[c]
		var p0: float = pk[0]
		var p1: float = pk[1]
		var p2: float = pk[2]
		var hp: float = _hp[c]
		var hp_in: float = _hp_in[c]
		var lp1: float = _lp1[c]
		var lp2: float = _lp2[c]
		for i in n:
			# Pink-ish noise (three poles, after Paul Kellet's economy filter).
			var w := _rng.randf() * 2.0 - 1.0
			p0 = 0.99765 * p0 + w * 0.0990460
			p1 = 0.96300 * p1 + w * 0.2965164
			p2 = 0.57000 * p2 + w * 1.0526913
			var pink := (p0 + p1 + p2 + w * 0.1848) * 0.2
			# High-pass (one pole), then two low-pass stages.
			hp = a_hp * (hp + pink - hp_in)
			hp_in = pink
			lp1 += a_lp * (hp - lp1)
			lp2 += a_lp * (lp1 - lp2)
			o[i] = lp2 * roar_gain
		chan[c] = o
		_pk[c] = [p0, p1, p2]
		_hp[c] = hp
		_hp_in[c] = hp_in
		_lp1[c] = lp1
		_lp2[c] = lp2
	var ch_l: PackedFloat32Array = chan[0]
	var ch_r: PackedFloat32Array = chan[1]
	for i in n:
		out[i] = Vector2(ch_l[i], ch_r[i])
	# Grains and one-shots, added over the block (a sample at a time).
	for g in _grains:
		var src: PackedFloat32Array = _sources[g.src]
		var size := src.size()
		var pan: float = g.pan
		# Locals, not the grain's dictionary, inside the sample loop (12 Dec: with all ten grains,
		# at a corner or throw-in, the loop was most of the crowd's cost).
		var age: float = g.age
		var pos: float = g.pos
		var length: float = g.len
		var step: float = g.step
		var gain := float(g.gain) * volume
		var left := gain * (1.0 - pan)
		var right := gain * (1.0 + pan)
		var w := TAU / length
		var stop := mini(n, ceili(length - age))
		for i in stop:
			var e := (0.5 - 0.5 * cos(w * age)) * src[int(pos) % size]
			out[i] += Vector2(e * left, e * right)
			pos += step
			age += 1.0
		g.age = age
		g.pos = pos
	_grains = _grains.filter(func(g): return g.age < g.len)
	for s in _shots:
		var src: PackedFloat32Array = _sources[s.src]
		for i in n:
			if s.pos >= s.len - 1.0:
				break
			var x: float = s.pos / s.len
			var env := minf(1.0, x / 0.1) * (1.0 if x < 0.66 else (1.0 - x) / 0.34)
			var v := src[int(s.pos)] * env * float(s.gain) * volume
			out[i] += Vector2(v, v)
			s.pos += s.step
	_shots = _shots.filter(func(s): return s.pos < s.len - 1.0)
	# Soft limit: never clips.
	for i in n:
		var v := out[i]
		out[i] = Vector2(_soft(v.x), _soft(v.y))
	if _playback:
		_playback.push_buffer(out)
	last_block = out


static func _soft(v: float) -> float:
	return v if absf(v) < 0.5 else signf(v) * (0.5 + 0.5 * tanh((absf(v) - 0.5) / 0.5))


func _spawn(name: String, kind: int, gain: float) -> void:
	var src: PackedFloat32Array = _sources.get(name, PackedFloat32Array())
	if src.size() < 2000:
		return
	var speed := _rng.randf_range(0.94, 1.07)
	var length := _rng.randf_range(GRAIN_MIN, GRAIN_MAX) * RATE
	var step := SOURCE_RATE * speed / RATE
	var room := float(src.size()) - length * step - 2.0
	_grains.append({"src": name, "kind": kind, "pos": _rng.randf_range(0.0, maxf(room, 1.0)), "step": step,
		"len": length, "age": 0.0, "gain": gain * _rng.randf_range(0.8, 1.1), "pan": _rng.randf_range(-0.5, 0.5)})
