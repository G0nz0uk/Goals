extends Node
## v2 recorded crowd for the Stadium crowd (owner, 12 Dec: real crowd recordings, "you can blend
## sounds into others so they don't sound clipped"). Not in the original.
##
## The recordings are ZapSplat's (Standard licence: games allowed, "ZapSplat" credited; the
## sounds must never be shared on their own), cut by v2 into clips (fades, levelled loudness) and
## kept in res://audio/crowd/, which is never committed: they are in the owner's builds only. Without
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
const BED_GAIN := [0.55, 1.0]      # the bed's loudness at level 0 and 1 (13 Dec, the owner: "you can't really hear the crowd from the wavs": was 0.3-0.75)
const BUILD_GAIN := 1.0
const BOOST_DB := 4.0              # every recording a little louder (13 Dec, same)
## the owner, 14 Dec, by ear: some clips are another kind than their file name says, one is left
## out (""), and each clip's own volume in dB on top of the rest. Files are kept as they are.
## bed_3, chant_5, chant_6: -8, then -18 (owner, 14 Dec: still "far too loud").
## bed_1, bed_4: +3, then +7 (owner, 14 Dec: "make louder").
## buildup_1, buildup_2: -4, then -1 (owner, 14 Dec: "a bit louder").
## The applause (applause_1, applause_2, goal_2, oooh_2): +4 (owner, 14 Dec: "should be louder").
const RECLASS := {"cheer_3": "chant", "goal_2": "", "oooh_2": "applause", "oooh_1": "",
	"boo_1": ""}   # the owner, 18 Dec: an odd sound at 3 s, "like someone sucking their teeth"; a foul keeps the disks' whistles
## goal_2 out (owner, 19 Dec: "an odd boo sound mid game", its low swell at 10 s: "yes this is it"); the small ground's goal 2.5 dB
## up (same day: "should be a little louder").
const CLIP_DB := {"bed_1": 7.0, "bed_2": 3.0, "bed_4": 7.0, "bed_3": -18.0,
	"buildup_1": -1.0, "buildup_2": -1.0,
	"chant_1": 3.0, "chant_2": 3.0, "chant_3": 3.0, "chant_4": 3.0, "chant_5": -18.0, "chant_6": -18.0,
	"chant_7": 6.0, "cheer_3": 3.0,
	"applause_1": 4.0, "applause_2": 4.0, "goal_2": 4.0, "oooh_2": 4.0}
## Seconds cut from a clip's start (owner, 14 Dec: "bed 1 start from 6 seconds so it removes an
## annoying sound").
## goal_1 from 2 s (owner, 18 Dec).
const CLIP_SKIP := {"bed_1": 6.0, "goal_1": 2.0}

## The new recordings (owner, 18 Dec: "included with the current ones, so we get various random stadium
## sounds that react to the game"): option match/crowd_recordings "mixed" (the default), "current"
## being everything above, untouched. In their own folder, not committed; from Freesound
## (CC BY and CC0: the credits are in README.md and on the Extras screen). They join the clips of the kinds listed here, by the
## ground's size (SMALL: crowd_size below it, some 8,000 people), and any of a kind may play; a
## small ground's background, goals and cheers are its own alone (OWN_SMALL: the others are big stadiums').
## "jeer": the home side well beaten (CrowdAtmosphere.JEER_BY).
const NEW_DIR := "res://audio/crowd_new/"
const SMALL := 0.6
## The small ground's background is put together from the recording's plain murmur only: the first cuts had
## people talking close by, clapping and a whistle (owner, 18 Dec: "i don't like"; this one: "better yes").
## The big grounds' background is their own too (OWN_BIG): before the kick-off, with nothing over it, the owner heard
## "someone shouting and kids screaming" (18 Dec, England v Croatia): bed_2, and quieter bed_3, have close, high
## voices nearly all through. These two, 75 s each, are made from the clean parts of bed_1 and bed_4.
## buildup_big_2 and cheer_big_1 are left out (owner, 18 Dec: "don't use").
const OWN_BIG := ["bed", "goal"]   # the goal: goal_big_3 only (owner, 18 Dec: his crowd-goal.wav, "clip and try this")
## the owner, 18 Dec, at Crawley: "the oohs make them louder and add a build up": the "oohs" up 3 dB, SMALL_OOH more at a
## small ground, whose build-up is 7 dB up, starts earlier in an attack and, like the big grounds', rises in
## BUILD_RISE s (was 1.5), so it is there as the shot goes in. v2's figures.
const SMALL_OOH := 1.0
## The applause up (owner, 18 Dec: "no applause when the keeper saves my shot": at Crawley it had played six
## times, quieter than the background).
const SMALL_CLAP := 4.5
const BIG_CLAP := 3.0
const SMALL_BUILD_FROM := 0.36
const BUILD_RISE := 0.7
const GOAL_DUCK := 0.45                # the background and build-up under a goal, so the goal is the loudest thing (owner, same)
## A foul (owner, 18 Dec: "there are no crowd sounds on a foul"): 3.5 s of angry crowd, three of them, in place of
## boo_1 and the disks' whistles ("odd"). The small ground's goal has applause in it ("make it fuller").
const NEW_BIG := {"boo": ["foul_1", "foul_2", "foul_3"], "bed": ["bed_big_long_1", "bed_big_long_2"], "buildup": ["buildup_big_1"], "goal": ["goal_big_3"],
	"oooh": ["near_miss_1", "near_miss_2"], "jeer": ["jeers_1", "jeers_2"]}
## After a match at Crawley (owner, 18 Dec: "too repetitive, i keep hearing a weird clapping and the goal
## celebrations were way too loud for a small stadium"): two 75 s backgrounds in place of one of 10 s, and
## no applause, cheers (cheer_small_1 is mostly claps) or big stadium's build-up there (NOT_SMALL).
const OWN_SMALL := ["bed", "goal"]
const NOT_SMALL := ["cheer", "buildup"]
## the owner after a second match there (18 Dec: "much better"; the goal "a little more like there are more people", the
## background "mix it up a bit"): the goal is goal_small_1 thickened with shifted copies of itself and a faint
## bigger crowd; a stir that rises with the attacks (buildup) and short swells of it now and then ("stir",
## CrowdAtmosphere.STIR_GAP), from the same lower league recording's later murmur.
const NEW_SMALL := {"bed": ["bed_small_long_1", "bed_small_long_2"], "goal": ["goal_small_clap_1", "goal_small_clap_2"], "boo": ["foul_1", "foul_2", "foul_3"],
	"buildup": ["buildup_small_1", "buildup_small_2"], "stir": ["stir_small_1", "stir_small_2", "stir_small_3", "stir_small_4"],
	"oooh": ["near_miss_1", "near_miss_2"], "jeer": ["jeers_1", "jeers_2"]}
const NEW_DB := {"bed_small_long_1": 6.0, "bed_small_long_2": 6.0, "bed_big_long_1": -1.0, "bed_big_long_2": -1.0, "goal_big_3": 9.0, "goal_small_clap_1": 14.0, "goal_small_clap_2": 14.0, "foul_1": 5.0, "foul_2": 5.0, "foul_3": 5.0,
	"buildup_small_1": 8.0, "buildup_small_2": 8.0, "near_miss_1": 3.0, "near_miss_2": 3.0, "stir_small_1": 5.0, "stir_small_2": 5.0, "stir_small_3": 5.0, "stir_small_4": 5.0}

## A non-league ground (Stadiums.is_village; owner, 19 Dec: "the none league teams crowd should be very quite at times, don't use the
## large crowd sounds ... an ambience sound and you mix in the current applause"): a park and a countryside recording of the owner's choosing as
## the background (the park's without its 27 to 34 s, people talking; the other's 0 to 31 s and 1:45 to 2:15), always at PARK_DB whatever the crowd; the lower
## league chatter comes and goes over it. No "oohs", songs, jeers, angry crowds or anything else from a big stadium: kinds not
## here aren't played, and CrowdAtmosphere has applause or a stir in their place. Levels are v2's.
const NEW_VILLAGE := {"bed": ["bed_park_1", "bed_park_2"], "goal": ["goal_small_1"], "buildup": ["buildup_small_1", "buildup_small_2"],
	"stir": ["stir_small_1", "stir_small_2", "stir_small_3", "stir_small_4"]}
const VILLAGE_DB := {"goal_small_1": 16.0, "buildup_small_1": 3.0, "buildup_small_2": 3.0}
const PARK_DB := -21.0            # was -11, then -17 (owner, 19 Dec: "tone down the volume on the new non league background sounds", "still too loud")
const PARK_GAIN := 0.75

var is_village := false            # and it is a non-league ground's
var is_new := false                # the new recordings are in use
var is_small := false              # and this is a small ground
var _last := {}                    # kind -> the one-shot clip last played, so none comes twice running
var level := 0.3
## v2 (owner, 17 Dec: at the smaller grounds "the save applause and goal is cut off sharply"):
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


static func new_there() -> bool:
	return ResourceLoader.exists(NEW_DIR + "near_miss_1.ogg")


## After load_clips: the new recordings added to the current ones, for a ground of this crowd_size.
## village: a non-league ground; size_db: what the crowd's bus takes off for so few people (the birds don't mind).
func add_new(crowd_size: float, village := false, size_db := 0.0) -> void:
	if not new_there():
		return
	is_new = true
	is_village = village and ResourceLoader.exists(NEW_DIR + "bed_park_1.ogg")
	is_small = crowd_size < SMALL or is_village
	var kinds: Dictionary = NEW_VILLAGE if is_village else (NEW_SMALL if is_small else NEW_BIG)
	for s in _clips.get("goal", []):
		_db[s] += 8.0   # goal_1 is a quiet recording: as loud as the new ones (only with them)
	if is_small:
		for kind in NOT_SMALL:
			_clips.erase(kind)
		_clips["chant"] = _clips.get("chant", []).filter(func(s): return float(_db[s]) > -10.0)   # not the two all but silent ones
		# Applause there is for the keepers' saves only (owner, 18 Dec), without applause_2's sharp single claps.
		_clips["applause"] = _clips.get("applause", []).filter(func(s): return not s.resource_path.ends_with("applause_2.ogg"))
		if _clips.applause.is_empty():
			_clips.erase("applause")
		if _clips.chant.is_empty():
			_clips.erase("chant")
	if is_village:
		for kind in _clips.keys():
			if kind != "applause":
				_clips.erase(kind)
	for s in _clips.get("applause", []):
		_db[s] += SMALL_CLAP if is_small else BIG_CLAP
	for kind in kinds:
		var list := []
		for name in kinds[kind]:
			var s = load(NEW_DIR + name + ".ogg") if ResourceLoader.exists(NEW_DIR + name + ".ogg") else null
			if s is AudioStreamOggVorbis:
				s.loop = false
				_db[s] = float(NEW_DB.get(name, 0.0)) + (SMALL_OOH if is_small and kind == "oooh" else 0.0)
				if is_village:
					_db[s] = PARK_DB - size_db if kind == "bed" else float(VILLAGE_DB.get(name, _db[s]))
				list.append(s)
		if list.is_empty():
			continue
		if kind in (OWN_SMALL if is_small else OWN_BIG):
			_clips[kind] = list
		else:
			_clips[kind] = _clips.get(kind, []) + list


func has(kind: String) -> bool:
	return _clips.has(kind)


## A one-shot of this kind is still playing.
func playing(kind: String) -> bool:
	return _shots.any(func(s): return s.kind == kind and float(s.out) < 0.0)


## A new player, on the crowd's own bus from its first moment. (Until 18 Dec CrowdAtmosphere moved it there
## up to half a second later, so at a small ground every sound began at a big ground's loudness.)
func _new_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	if AudioServer.get_bus_index("Crowd") >= 0:
		p.bus = "Crowd"
	p.volume_db = -80.0
	add_child(p)
	return p


func _ready() -> void:
	_rng.randomize()
	for name in ["bed", "buildup"]:
		if not _clips.has(name):
			continue
		var players := []
		for k in 2:
			players.append(_new_player())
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
	if number < 1 and is_new and list.size() > 1 and stream == _last.get(kind):
		stream = list[(list.find(stream) + 1) % list.size()]
	_last[kind] = stream
	var p := _new_player()
	p.stream = stream
	p.pitch_scale = _rng.randf_range(0.93, 1.07) if is_small else _rng.randf_range(0.97, 1.03)
	var skip := float(_skip.get(stream, 0.0))
	p.play(skip)
	_shots.append({"player": p, "kind": kind, "gain": gain, "age": 0.0, "length": (stream.get_length() - skip) / p.pitch_scale, "out": -1.0})
	_count(stream)
	SoundBank.played["crowd rec:" + kind] = SoundBank.played.get("crowd rec:" + kind, 0) + 1
	return stream.get_length() - skip


## Which clip was started, for --log-sounds.
func _count(stream: AudioStream) -> void:
	var key := "clip " + stream.resource_path.get_file().get_basename()
	if OS.has_feature("editor") and DisplayServer.get_name() != "headless":
		print("crowd ", key)   # run from the editor: its Output panel names each clip as it starts
	SoundBank.played[key] = SoundBank.played.get(key, 0) + 1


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
	_count(stream)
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
			duck = minf(duck, GOAL_DUCK if is_new and s.kind == "goal" else DUCK)
	_duck = move_toward(_duck, duck, delta / 0.6)
	for name in _layers:
		var l: Dictionary = _layers[name]
		var target: float
		if name == "bed":
			target = PARK_GAIN if is_village else lerpf(BED_GAIN[0], BED_GAIN[1], clampf(level, 0.0, 1.0)) * _duck
		else:
			var from := SMALL_BUILD_FROM if is_small else BUILD_FROM
			target = clampf((level - from) / (1.0 - from), 0.0, 1.0) * BUILD_GAIN * (minf(_duck / DUCK, 1.0) if is_new else 1.0)
		l.gain = move_toward(float(l.gain), target, delta / (BUILD_RISE if is_new and name == "buildup" and target > float(l.gain) else 1.5))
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
