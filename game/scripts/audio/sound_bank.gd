class_name SoundBank
extends Node
## The original sound effects, rebuilt from master.dex at runtime.
##
## SR $a6a2 (sound start) reads an effect record through a pointer table (SPS 1817:
## pointers at $26dc0, records from $26f54; SR $25230/$253c4). Record layout (first segment):
##   +2  u16 priority (compared with the playing effect's)
##   +5  u8  sample number (index into the loaded .abs list below)
##   +8  u16 period start, +10 period end, +12 steps (pitch sweep)
##   +14 u16 volume start, +16 volume end, +18 steps (volume sweep, 0-64)
##   +20 u16 start offset into the sample (bytes, even)
## Records chain further segments, run as the original's driver does (below, 8 Dec).
## Playback rate = PAL Paula clock / period. Updates at 50 a second (the driver runs from the
## vertical blank; assumed PAL).
## v1 modules emit requests as [channel, effect]; play() takes the same pair.

const PAL_CLOCK := 3546895.0
const POINTERS := 0x26dc0
const EFFECTS := 54  # pointer table ends with a null at 54
## Load order of the samples (the original's file-name list after the tactics).
const SAMPLES := ["score1", "chant4", "chant7", "whistle4", "bounce1", "kick1", "ouch", "nearclap",
	"whistles", "horn5", "hitpost1", "hitpost3", "chant10", "cheersv2", "bongo1", "bongo3"]

## Tests (--log-sounds): how often each sample was started, "effect:kick1", "crowd:chant4" ...
static var played := {}

## v2 (owner, 8 Dec: "the crowd chatting and gasps get cut off"): the crowd's samples play on
## voices of their own, one a channel (_crowd_voices), so a kick or whistle on the same Paula
## channel no longer stops the goal roar or the crowd's "oooh". (The original has four channels
## only, so there it did.)
const CROWD_SAMPLES := [0, 1, 2, 7, 8, 9, 10, 12, 13, 14, 15]   # all but whistle4, bounce1, kick1, ouch, hitpost3
## v2 (owner, 8 Dec: "the sound needs to be the same as the original"): Paula's stereo. Channels
## 0 and 3 play on the left, 1 and 2 on the right (Amiga hardware); before, everything was in the
## middle. Option sound/stereo: how far apart, in % (100 an Amiga's own; 70 WinUAE's default).
## Paula holds each sample value until the next (no smoothing), which gives the Amiga its crisp
## sound; Godot smooths between values. Each value is stored HOLD times over (and the rate
## raised to match), so Godot's smoothing has little left to smooth. Offsets in the effect
## records are in the original's bytes: x HOLD here.
const HOLD := 4
const LEFT_BUS := "PaulaLeft"
const RIGHT_BUS := "PaulaRight"
var _streams := {}
var _effects := []


func _ready() -> void:
	_ready_voices()
	_effects = effects()
	_limit_master()


## v2 (11 Dec: a recording of a match peaked at full scale for seconds at a time after a goal,
## the roar's two channels at full volume with the crowd): a limiter on the master bus keeps the
## mix just under full scale instead of clipping. v2's figures.
static func _limit_master() -> void:
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter:
			return
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.5
	lim.pre_gain_db = -1.5
	AudioServer.add_bus_effect(0, lim)


## Decodes all effect records. Returns [] if master.dex is unavailable.
static func effects() -> Array:
	var out := []
	var ptrs := OriginalBinary.values(POINTERS, "s32", EFFECTS)
	for p in ptrs:
		var w := OriginalBinary.values(int(p), "u16", 11)
		var b := OriginalBinary.values(int(p) + 5, "u8", 1)
		if w.size() < 11 or b.is_empty():
			out.append({})
			continue
		out.append({"priority": w[1], "sample": b[0], "period": [w[4], w[5], w[6]],
			"volume": [w[7], w[8], w[9]], "start": w[10] & 0xfffe, "ptr": int(p)})
	return out


func stream_for(sample: int) -> AudioStreamWAV:
	if sample < 0 or sample >= SAMPLES.size():
		return null
	if not _streams.has(sample):
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_8_BITS  # signed 8-bit, as Paula plays
		wav.mix_rate = 22050 * HOLD
		var raw := OriginalBinary.file(SAMPLES[sample] + ".abs")
		var held := PackedByteArray()
		held.resize(raw.size() * HOLD)
		for i in raw.size():
			for k in HOLD:
				held[i * HOLD + k] = raw[i]
		wav.data = held
		_streams[sample] = wav
	return _streams[sample]


## ---- The original's effect driver (SR $a6a2 start, $a86c each update), 8 Dec ----
## the owner: "the sound is awful, can't it be like the original". Before, only an effect's first
## segment was played, once. The driver runs a chain of 18-byte segments from record +4:
##   +0 u8 flags, +1 u8 sample (0xff none), +2 u16 updates the sample plays (looping, as Paula
##   repeats a sample by itself), +4/+6/+8 period from, to, updates; +10/+12/+14 volume from,
##   to, updates; +16 start offset.
## When the sample's time is up, flags & 3: 0 the effect stops, 1 the next segment's sample,
## 2 this one again, 3 the first again (DMA off for an update unless flags & $80). When a pitch
## sweep ends, flags & $0c of its segment: 0 holds, 4 next, 8 again, $0c first; volume the same
## with $30 (0, $10, $20, $30). Sweeps are linear: from + (to - from) x done / updates. A
## routine may hold a channel's period or volume (the crowd's murmur: Voice.hold_period /
## hold_volume, the driver's $26/$28). An effect of a lower priority number on a channel that is
## sounding isn't interrupted by one of a higher number ($a6e4). Updates at 50 a second.

class Voice:
	var player: AudioStreamPlayer
	var crowd := false         # one of the crowd's own four (v2: crowd_db)
	var on := false
	var ptr := 0               # effect record address
	var effect := -1
	var priority := 0
	var flags := 0             # bit 1 pitch sweeping, 2 volume sweeping, 4 pitch held, 5 volume held, 7 sample restart due
	var count := 0             # updates left of the sample
	var sseg := 0
	var pseg := 0
	var vseg := 0
	var period := 428
	var volume := 0
	var p_delta := 0
	var p_time := 0
	var p_left := 0
	var p_neg := false
	var v_delta := 0
	var v_time := 0
	var v_left := 0
	var v_neg := false
	var hold_period := -1      # set by a caller: the period to keep (the driver's $26), -1 none
	var hold_volume := -1      # the same for the volume ($28)
	var paused := false

	func busy() -> bool:
		return on and volume > 0


var _voices: Array = []         # the four Paula channels
var _crowd_voices: Array = []   # the crowd's own four (see _crowd_players)
var _extra: Array = []          # voices made by voice() (the crowd's murmur and reactions)
var _segs := {}                 # [ptr, index] -> PackedInt32Array of the segment's words
var _clock := 0.0


func _make_voice(channel := 0) -> Voice:
	var v := Voice.new()
	v.player = AudioStreamPlayer.new()
	v.player.bus = _paula_bus(channel)
	add_child(v.player)
	return v


## The bus for a Paula channel's side (made on first use, its pan from option sound/stereo).
static func _paula_bus(channel: int) -> StringName:
	var right := channel % 4 == 1 or channel % 4 == 2
	var name := RIGHT_BUS if right else LEFT_BUS
	var sep := clampf(float(Settings.get_value("sound", "stereo")) / 100.0, 0.0, 1.0)
	var i := AudioServer.get_bus_index(name)
	if i < 0:
		i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, name)
		AudioServer.set_bus_send(i, "Master")
		AudioServer.add_bus_effect(i, AudioEffectPanner.new())
	(AudioServer.get_bus_effect(i, 0) as AudioEffectPanner).pan = sep if right else -sep
	return name


## A voice of its own for a caller (the crowd), driven as the Paula channels are, on the side
## of Paula channel `channel`.
func voice(channel := 0) -> Voice:
	if _voices.is_empty():
		_ready_voices()
	var v := _make_voice(channel)
	_extra.append(v)
	return v


func _ready_voices() -> void:
	if not _voices.is_empty():
		return
	for c in 4:
		_voices.append(_make_voice(c))
		var cv := _make_voice(c)
		cv.crowd = true
		_crowd_voices.append(cv)


## Segment k of the effect at ptr: [flags, sample, updates, p from, p to, p updates, v from,
## v to, v updates, start].
func _seg(ptr: int, k: int) -> PackedInt32Array:
	var key := Vector2i(ptr, k)
	if not _segs.has(key):
		var w := OriginalBinary.values(ptr + 4 + 18 * k, "u16", 9)
		var out := PackedInt32Array()
		if w.size() == 9:
			out = PackedInt32Array([int(w[0]) >> 8, int(w[0]) & 0xff, w[1], w[2], w[3], w[4], w[5], w[6], w[7], int(w[8]) & 0xfffe])
		_segs[key] = out
	return _segs[key]


## v2: no crowd samples at all (practice: an empty ground; set by MatchView).
var mute_crowd := false
## v2 (owner, 17 Dec: a small ground's crowd "so loud"): decibels added to the disks' crowd
## samples (the roar at a goal, the "oooh"), set by MatchView from the day's crowd: 0 for a big
## ground, less in a small one (CrowdAtmosphere.size_db x 0.6: the roar still heard). v2's figure.
var crowd_db := 0.0
## v2 (owner, 18 Dec: "the ref whistle is too loud"): the referee's whistle (whistle4) this much quieter than on the
## disks. v2's figure.
const REF_SAMPLE := 3
const REF_DB := -8.0

## Plays effect `effect` on Paula channel `channel` (0-3), as the original's driver does.
func play(channel: int, effect: int) -> void:
	if effect < 0 or effect >= _effects.size() or _effects[effect].is_empty():
		return
	_ready_voices()
	var crowd := CROWD_SAMPLES.has(int(_effects[effect].sample))
	if crowd and mute_crowd:
		return
	play_voice((_crowd_voices if crowd else _voices)[clampi(channel, 0, 3)], effect)


## The sample an effect plays (-1 if unknown).
func sample_of(effect: int) -> int:
	return int(_effects[effect].get("sample", -1)) if effect >= 0 and effect < _effects.size() else -1


## Starts effect `effect` on a voice ($a6a2). False if it can't be played: an effect whose
## sample isn't on the disks (16-18), or a sounding effect of higher priority on the voice.
func play_voice(v: Voice, effect: int) -> bool:
	if effect < 0 or effect >= _effects.size() or _effects[effect].is_empty():
		return false
	var e: Dictionary = _effects[effect]
	var stream := stream_for(e.sample)
	if stream == null or stream.data.is_empty():
		return false
	if v.busy() and v.priority < int(e.priority):
		return false
	var key: String = "effect:" + SAMPLES[e.sample]
	played[key] = played.get(key, 0) + 1
	v.on = true
	v.ptr = int(e.ptr)
	v.effect = effect
	v.priority = int(e.priority)
	v.hold_period = -1
	v.hold_volume = -1
	v.sseg = 0
	v.pseg = 0
	v.vseg = 0
	v.flags = 0
	var s0 := _seg(v.ptr, 0)
	_load_pitch(v, s0)
	_load_volume(v, s0)
	_start_sample(v, s0)
	return true


func _load_pitch(v: Voice, s: PackedInt32Array) -> void:
	v.period = s[3]
	v.flags |= 2
	v.p_time = 0
	var d := s[4] - s[3]
	if d != 0:
		v.p_delta = absi(d)
		v.p_time = s[5]
		v.p_neg = d < 0
	v.p_left = s[5] - 1


func _load_volume(v: Voice, s: PackedInt32Array) -> void:
	v.volume = s[6]
	v.flags |= 4
	v.v_time = 0
	var d := s[7] - s[6]
	if d != 0:
		v.v_delta = absi(d)
		v.v_time = s[8]
		v.v_neg = d < 0
	v.v_left = s[8] - 1


func _start_sample(v: Voice, s: PackedInt32Array) -> void:
	v.count = s[2]
	var stream := _looped(s[1], s[9])
	if stream == null:
		v.player.stop()
		return
	v.player.stream = stream
	_apply(v)
	v.player.play(float(s[9] * HOLD) / stream.mix_rate)


## A sample looping from `start` to its end (Paula repeats the part it was given).
func _looped(sample: int, start: int) -> AudioStreamWAV:
	var key := Vector2i(sample, start)
	if not _streams.has(key):
		var base := stream_for(sample)
		if base == null or base.data.is_empty():
			return null
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_8_BITS
		wav.mix_rate = base.mix_rate
		wav.data = base.data
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = mini(start * HOLD, base.data.size() - 2)
		wav.loop_end = base.data.size()
		_streams[key] = wav
	return _streams[key]


func _apply(v: Voice) -> void:
	if v.player.stream == null:
		return
	v.player.pitch_scale = pitch_for(v.period, (v.player.stream as AudioStreamWAV).mix_rate)
	var vol := clampi(v.volume, 0, 64)
	v.player.volume_db = -80.0 if vol == 0 else linear_to_db(vol / 64.0) + (crowd_db if v.crowd else 0.0) + (REF_DB if sample_of(v.effect) == REF_SAMPLE else 0.0)


## The pitch_scale that plays a stream (held HOLD times over, at mix_rate) at Paula's rate for
## `period`: PAL_CLOCK / period original sample values a second, so HOLD x that held values.
## (1.2.6-1.2.8 left out the HOLD, so everything played 4x slow: the owner, 10 Dec, "it sounds like
## it's in slow motion".)
static func pitch_for(period: int, mix_rate: int) -> float:
	return clampf(PAL_CLOCK / maxi(period, 1) * HOLD / mix_rate, 0.01, 16.0)


func _process(delta: float) -> void:
	_clock += delta
	var n := 0
	while _clock >= 0.02 and n < 5:
		_clock -= 0.02
		n += 1
		for v in _voices + _crowd_voices + _extra:
			_update(v)
	if n == 5:
		_clock = 0.0


## One update of a voice ($a87c-$ab88).
func _update(v: Voice) -> void:
	if not v.on or v.paused:
		return
	if v.flags & 0x80:
		v.flags &= ~0x80
		var s := _seg(v.ptr, v.sseg)
		if s.is_empty():
			_stop(v)
		elif s[1] != 0xff:
			_start_sample(v, s)
		return
	if v.count <= 0:
		var s := _seg(v.ptr, v.sseg)
		if s.is_empty():
			_stop(v)
			return
		match s[0] & 3:
			0:
				_stop(v)
				return
			1: v.sseg += 1
			3: v.sseg = 0
		if s[0] & 0x80 == 0:
			v.player.stop()
		v.flags |= 0x80
		return
	# Pitch.
	if (v.flags & 0x10) or not (v.flags & 2):
		if v.hold_period >= 0:
			v.period = v.hold_period
	else:
		var ps := _seg(v.ptr, v.pseg)
		if v.p_time != 0:
			if v.hold_period >= 0:
				v.period = v.hold_period
			else:
				var d := v.p_delta * (v.p_time - v.p_left) / v.p_time
				v.period = ps[3] + (-d if v.p_neg else d)
		v.p_left -= 1
		if v.p_left < 0:
			match ps[0] & 0x0c:
				0: v.flags |= 0x10
				_:
					if ps[0] & 0x0c == 4: v.pseg += 1
					elif ps[0] & 0x0c == 0x0c: v.pseg = 0
					var nps := _seg(v.ptr, v.pseg)
					if nps.is_empty(): v.flags |= 0x10
					else: _load_pitch(v, nps)
	# Volume.
	if (v.flags & 0x20) or not (v.flags & 4):
		if v.hold_volume >= 0:
			v.volume = v.hold_volume
	else:
		var vs := _seg(v.ptr, v.vseg)
		if v.v_time != 0:
			if v.hold_volume >= 0:
				v.volume = v.hold_volume
			else:
				var d := v.v_delta * (v.v_time - v.v_left) / v.v_time
				v.volume = vs[6] + (-d if v.v_neg else d)
		v.v_left -= 1
		if v.v_left < 0:
			match vs[0] & 0x30:
				0: v.flags |= 0x20
				_:
					if vs[0] & 0x30 == 0x10: v.vseg += 1
					elif vs[0] & 0x30 == 0x30: v.vseg = 0
					var nvs := _seg(v.ptr, v.vseg)
					if nvs.is_empty(): v.flags |= 0x20
					else: _load_volume(v, nvs)
	_apply(v)
	v.count -= 1


func _stop(v: Voice) -> void:
	v.on = false
	v.volume = 0
	v.player.stop()


## Pauses or resumes a voice (replays, screens over the match).
func pause_voice(v: Voice, on: bool) -> void:
	v.paused = on
	v.player.stream_paused = on


## Stops every voice.
func stop_all() -> void:
	for v in _voices + _crowd_voices + _extra:
		_stop(v)


func describe(effect: int) -> String:
	if effect < 0 or effect >= _effects.size() or _effects[effect].is_empty():
		return "?"
	var e: Dictionary = _effects[effect]
	var name: String = SAMPLES[e.sample] if e.sample < SAMPLES.size() else "sample %d (unknown)" % e.sample
	return "%2d  %-10s period %d→%d /%d  (%.0f→%.0f Hz)  volume %d→%d /%d  start %d" % [effect, name,
		e.period[0], e.period[1], e.period[2], PAL_CLOCK / maxi(e.period[0], 1), PAL_CLOCK / maxi(e.period[1], 1),
		e.volume[0], e.volume[1], e.volume[2], e.start]
