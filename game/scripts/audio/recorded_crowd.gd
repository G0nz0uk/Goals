extends Node
## v2 recorded crowd for the Stadium crowd (andre, 12 Dec: real crowd recordings, "you can blend
## sounds into others so they don't sound clipped"). Not in the original.
##
## The recordings are ZapSplat's (Standard licence: games allowed, "ZapSplat" credited; the
## sounds must never be shared on their own), cut by v2 into clips (fades, levelled loudness) and
## kept in res://audio/crowd/, which is never committed: they are in andre's builds only. Without
## them (anyone building from the repo) this does nothing and the generator (crowd_noise.gd) is
## the crowd, as before.
##
## Clips, by name (kind_n.ogg, n from 1): bed (steady background), buildup (the noise of an
## attack), goal, oooh, cheer, applause, chant, boo (a foul against the home side).
##  - The bed plays on two players: as one clip nears its end, another (a different one when
##    there are several) starts at a random place and they cross over BED_FADE s at equal power,
##    so it never loops the same way. Its loudness follows level (0-1, set by the match).
##  - The build-up runs the same way, faded in above BUILD_FROM level.
##  - One-shots fade in over SHOT_IN s and out over their last SHOT_OUT s; one of the same kind
##    already playing fades out over CUT_FADE s; while a goal, cheer or chant plays the bed dips
##    by DUCK. All figures are v2's choices, set by ear.

const DIR := "res://audio/crowd/"
const KINDS := ["bed", "buildup", "goal", "oooh", "cheer", "applause", "chant", "boo"]
const BED_FADE := 2.5
const BUILD_FROM := 0.45
const SHOT_IN := 0.15
const SHOT_OUT := 1.0
const CUT_FADE := 0.4
const DUCK := 0.7
const BED_GAIN := [0.55, 1.0]      # the bed's loudness at level 0 and 1 (13 Dec, andre: "you can't really hear the crowd from the wavs": was 0.3-0.75)
const BUILD_GAIN := 1.0
const BOOST_DB := 4.0              # every recording a little louder (13 Dec, same)
## andre, 14 Dec, by ear: some clips are another kind than their file name says, one is left
## out (""), and each clip's own volume in dB on top of the rest. Files are kept as they are.
## bed_3, chant_5, chant_6: -8, then -18 (andre, 14 Dec: still "far too loud").
## bed_1, bed_4: +3, then +7 (andre, 14 Dec: "make louder").
## buildup_1, buildup_2: -4, then -1 (andre, 14 Dec: "a bit louder").
## The applause (applause_1, applause_2, goal_2, oooh_2): +4 (andre, 14 Dec: "should be louder").
const RECLASS := {"cheer_3": "chant", "goal_2": "applause", "oooh_2": "applause", "oooh_1": ""}
const CLIP_DB := {"bed_1": 7.0, "bed_2": 3.0, "bed_4": 7.0, "bed_3": -18.0,
	"buildup_1": -1.0, "buildup_2": -1.0,
	"chant_1": 3.0, "chant_2": 3.0, "chant_3": 3.0, "chant_4": 3.0, "chant_5": -18.0, "chant_6": -18.0,
	"chant_7": 6.0, "cheer_3": 3.0,
	"applause_1": 4.0, "applause_2": 4.0, "goal_2": 4.0, "oooh_2": 4.0}
## Seconds cut from a clip's start (andre, 14 Dec: "bed 1 start from 6 seconds so it removes an
## annoying sound").
const CLIP_SKIP := {"bed_1": 6.0}

var level := 0.3
## v2 (andre, 17 Dec: at the smaller grounds "the save applause and goal is cut off sharply"):
## seconds a one-shot fades out over at its end, SHOT_OUT at a big ground, longer at a small one
## (set by CrowdAtmosphere from its crowd_size), so a quiet crowd's applause dies away. v2's figure.
var shot_out := SHOT_OUT
var paused := true
var _clips := {}                   # kind -> [AudioStream]
var _rng := RandomNumberGenerator.new()
var _layers := {}                  # "bed"/"buildup" -> {players [2], on (index), clip, fade (s left), gain}
var _shots: Array = []             # {player, kind, gain, age, length, out (s left of a cut fade, or -1)}
var _duck := 1.0
var _db := {}                      # AudioStream -> its own dB (CLIP_DB)
var _skip := {}                    # AudioStream -> seconds cut from its start (CLIP_SKIP)


## Loads the clips there are. False when there's no bed (then nothing is used).
func load_clips() -> bool:
	var moved := []                # [kind, stream]: reclassified clips go after a kind's own
	for kind in KINDS:
		for n in range(1, 10):
			var name := "%s_%d" % [kind, n]
			var path := "%s%s.ogg" % [DIR, name]
			if not ResourceLoader.exists(path):
				break
			var into: String = RECLASS.get(name, kind)
			if into == "":
				continue
			var s = load(path)
			if s is AudioStream:
				if s is AudioStreamOggVorbis:
					(s as AudioStreamOggVorbis).loop = false
				_db[s] = float(CLIP_DB.get(name, 0.0))
				_skip[s] = float(CLIP_SKIP.get(name, 0.0))
				if into == kind:
					_clips.get_or_add(kind, []).append(s)
				else:
					moved.append([into, s])
	for m in moved:
		_clips.get_or_add(m[0], []).append(m[1])
	return _clips.has("bed")


func has(kind: String) -> bool:
	return _clips.has(kind)


func _ready() -> void:
	_rng.randomize()
	for name in ["bed", "buildup"]:
		if not _clips.has(name):
			continue
		var players := []
		for k in 2:
			var p := AudioStreamPlayer.new()
			p.volume_db = -80.0
			add_child(p)
			players.append(p)
		_layers[name] = {"players": players, "on": 0, "clip": -1, "fade": 0.0, "gain": 0.0}
		_next(name)
	SoundBank.played["crowd bed:recorded"] = SoundBank.played.get("crowd bed:recorded", 0) + 1
	pause(true)


## A one-shot of `kind` at `gain` (0-1). Returns its length in seconds (0 if there's none).
## number: that clip (kind_number.ogg) if there is one, else a random one of the kind.
func shot(kind: String, gain: float, number := 0) -> float:
	if not _clips.has(kind) or paused:
		return 0.0
	for s in _shots:
		if s.kind == kind and float(s.out) < 0.0:
			s.out = CUT_FADE
	var list: Array = _clips[kind]
	var stream: AudioStream = list[number - 1] if number >= 1 and number <= list.size() else list[_rng.randi() % list.size()]
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = -80.0
	p.pitch_scale = _rng.randf_range(0.97, 1.03)
	add_child(p)
	p.play()
	_shots.append({"player": p, "kind": kind, "gain": gain, "age": 0.0, "length": stream.get_length() / p.pitch_scale, "out": -1.0})
	SoundBank.played["crowd rec:" + kind] = SoundBank.played.get("crowd rec:" + kind, 0) + 1
	return stream.get_length()


## Starts the layer's other player on a clip (another one when there are several), at a random
## place far enough from the end for a whole cross-fade, and begins the cross-fade.
func _next(name: String) -> void:
	var l: Dictionary = _layers[name]
	var kind := name
	var list: Array = _clips[kind]
	var pick := _rng.randi() % list.size()
	if list.size() > 1 and pick == int(l.clip):
		pick = (pick + 1) % list.size()
	var stream: AudioStream = list[pick]
	var length := stream.get_length()
	var skip := float(_skip.get(stream, 0.0))
	var start := _rng.randf_range(skip, maxf(length - 3.0 * BED_FADE, skip))
	var first := int(l.clip) < 0
	l.on = 1 - int(l.on)
	l.clip = pick
	var p: AudioStreamPlayer = l.players[l.on]
	p.stream = stream
	p.play(start)
	p.stream_paused = paused
	l.fade = 0.01 if first else BED_FADE
	l.ends = length - start


func _process(delta: float) -> void:
	if paused:
		return
	# The bed dips under a goal, cheer or chant.
	var duck := 1.0
	for s in _shots:
		if s.kind in ["goal", "cheer", "chant"] and float(s.out) < 0.0:
			duck = DUCK
	_duck = move_toward(_duck, duck, delta / 0.6)
	for name in _layers:
		var l: Dictionary = _layers[name]
		var target: float
		if name == "bed":
			target = lerpf(BED_GAIN[0], BED_GAIN[1], clampf(level, 0.0, 1.0)) * _duck
		else:
			target = clampf((level - BUILD_FROM) / (1.0 - BUILD_FROM), 0.0, 1.0) * BUILD_GAIN
		l.gain = move_toward(float(l.gain), target, delta / 1.5)
		l.ends = float(l.ends) - delta
		if float(l.ends) <= BED_FADE and float(l.fade) <= 0.0:
			_next(name)
		var t := 1.0
		if float(l.fade) > 0.0:
			l.fade = maxf(float(l.fade) - delta, 0.0)
			t = 1.0 - float(l.fade) / BED_FADE
		var on: AudioStreamPlayer = l.players[l.on]
		var off: AudioStreamPlayer = l.players[1 - int(l.on)]
		on.volume_db = linear_to_db(maxf(float(l.gain) * sin(t * PI / 2.0), 0.0001)) + BOOST_DB + float(_db.get(on.stream, 0.0))
		if off.playing:
			if t >= 1.0:
				off.stop()
			else:
				off.volume_db = linear_to_db(maxf(float(l.gain) * cos(t * PI / 2.0), 0.0001)) + BOOST_DB + float(_db.get(off.stream, 0.0))
	for s in _shots.duplicate():
		var p: AudioStreamPlayer = s.player
		s.age = float(s.age) + delta
		var g := float(s.gain) * minf(float(s.age) / SHOT_IN, 1.0)
		var left := float(s.length) - float(s.age)
		if left < shot_out:
			g *= maxf(left / shot_out, 0.0)
		if float(s.out) >= 0.0:
			s.out = float(s.out) - delta
			g *= maxf(float(s.out) / CUT_FADE, 0.0)
		if not p.playing or left <= 0.0 or (float(s.out) >= 0.0 and float(s.out) <= 0.0):
			p.queue_free()
			_shots.erase(s)
			continue
		p.volume_db = linear_to_db(maxf(g, 0.0001)) + BOOST_DB + float(_db.get(p.stream, 0.0))


## Silent while a replay or a screen is up, and until the kick-off.
func pause(on: bool) -> void:
	paused = on
	for name in _layers:
		for p in _layers[name].players:
			(p as AudioStreamPlayer).stream_paused = on
	for s in _shots:
		(s.player as AudioStreamPlayer).stream_paused = on
