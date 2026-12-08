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
## Records can chain further segments (handled at $a9a2); only the first is used here.
## Playback rate = PAL Paula clock / period. Sweep steps are taken as 50 Hz ticks
## (assumption: the channel update runs once per frame).
## v1 modules emit requests as [channel, effect]; play() takes the same pair.

const PAL_CLOCK := 3546895.0
const POINTERS := 0x26dc0
const EFFECTS := 54  # pointer table ends with a null at 54
## Load order of the samples (the original's file-name list after the tactics).
const SAMPLES := ["score1", "chant4", "chant7", "whistle4", "bounce1", "kick1", "ouch", "nearclap",
	"whistles", "horn5", "hitpost1", "hitpost3", "chant10", "cheersv2", "bongo1", "bongo3"]

## Tests (--log-sounds): how often each sample was started, "effect:kick1", "crowd:chant4" ...
static var played := {}

var _players: Array[AudioStreamPlayer] = []
## v2 (andre, 8 Dec: "the crowd chatting and gasps get cut off"): the crowd's samples play on
## players of their own, one a channel, so a kick or whistle on the same Paula channel no longer
## stops the goal roar or the crowd's "oooh". (The original has four channels only, so there it
## did.)
var _crowd_players: Array[AudioStreamPlayer] = []
const CROWD_SAMPLES := [0, 1, 2, 7, 8, 9, 10, 12, 13, 14, 15]   # all but whistle4, bounce1, kick1, ouch, hitpost3
var _streams := {}
var _effects := []


func _ready() -> void:
	for c in 4:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
		var q := AudioStreamPlayer.new()
		add_child(q)
		_crowd_players.append(q)
	_effects = effects()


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
			"volume": [w[7], w[8], w[9]], "start": w[10] & 0xfffe})
	return out


func stream_for(sample: int) -> AudioStreamWAV:
	if sample < 0 or sample >= SAMPLES.size():
		return null
	if not _streams.has(sample):
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_8_BITS  # signed 8-bit, as Paula plays
		wav.mix_rate = 22050
		wav.data = OriginalBinary.file(SAMPLES[sample] + ".abs")
		_streams[sample] = wav
	return _streams[sample]


## Plays effect `effect` on Paula channel `channel` (0-3), with its pitch and volume sweeps.
func play(channel: int, effect: int) -> void:
	if effect < 0 or effect >= _effects.size() or _effects[effect].is_empty():
		return
	var crowd := CROWD_SAMPLES.has(int(_effects[effect].sample))
	play_on((_crowd_players if crowd else _players)[clampi(channel, 0, 3)], effect)


## The sample an effect plays (-1 if unknown).
func sample_of(effect: int) -> int:
	return int(_effects[effect].get("sample", -1)) if effect >= 0 and effect < _effects.size() else -1


## Plays effect `effect` on a given player (the crowd's own; see play()). False if it can't be
## played (an effect whose sample isn't on the disks: samples 16-18).
func play_on(player: AudioStreamPlayer, effect: int) -> bool:
	if effect < 0 or effect >= _effects.size() or _effects[effect].is_empty():
		return false
	var e: Dictionary = _effects[effect]
	var stream := stream_for(e.sample)
	if stream == null or stream.data.is_empty():
		return false
	var key: String = "effect:" + SAMPLES[e.sample]
	played[key] = played.get(key, 0) + 1
	if player.has_meta("tween") and is_instance_valid(player.get_meta("tween")):
		(player.get_meta("tween") as Tween).kill()   # a sweep still running from the last effect
	player.stream = stream
	var rate_of := func(period: int) -> float: return PAL_CLOCK / maxi(period, 1) / stream.mix_rate
	player.pitch_scale = rate_of.call(e.period[0])
	player.volume_db = linear_to_db(maxf(e.volume[0], 0.5) / 64.0)
	player.play(float(e.start) / (PAL_CLOCK / maxi(e.period[0], 1)))
	# Only make a tween when something slides (an empty one logs "started with no Tweeners").
	var slide_pitch: bool = e.period[2] > 0 and e.period[0] != e.period[1]
	var slide_volume: bool = e.volume[2] > 0 and e.volume[0] != e.volume[1]
	if not (slide_pitch or slide_volume):
		return true
	var tween := create_tween().set_parallel()
	player.set_meta("tween", tween)
	if slide_pitch:
		tween.tween_property(player, "pitch_scale", rate_of.call(e.period[1]), e.period[2] / 50.0)
	if slide_volume:
		tween.tween_property(player, "volume_db", linear_to_db(maxf(e.volume[1], 0.5) / 64.0), e.volume[2] / 50.0)
	return true


func describe(effect: int) -> String:
	if effect < 0 or effect >= _effects.size() or _effects[effect].is_empty():
		return "?"
	var e: Dictionary = _effects[effect]
	var name: String = SAMPLES[e.sample] if e.sample < SAMPLES.size() else "sample %d (unknown)" % e.sample
	return "%2d  %-10s period %d→%d /%d  (%.0f→%.0f Hz)  volume %d→%d /%d  start %d" % [effect, name,
		e.period[0], e.period[1], e.period[2], PAL_CLOCK / maxi(e.period[0], 1), PAL_CLOCK / maxi(e.period[1], 1),
		e.volume[0], e.volume[1], e.volume[2], e.start]
