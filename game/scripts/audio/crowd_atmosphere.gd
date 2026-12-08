extends Node
## v2 crowd atmosphere (owner, 28 Nov: "sound needs improving too, no atmosphere"). Not the
## original's crowd routine, which isn't traced (its effect table, SoundBank, has the goal roar
## score1, chants, cheers, drums and a horn as one-shots; "nearclap" is in no effect record, so
## the original plays it some other way). v2 builds an atmosphere from the same samples, read
## from the player's disks:
##  - a bed: cheersv2 and nearclap looped at low volume on three players, at slightly different
##    rates so the short loops drift apart rather than repeat in step;
##  - its swell: louder (and a little higher) as the ball nears a goal, most when the home side
##    attacks, loudest after a goal;
##  - now and then in play a chant (chant4, chant7, chant10), sometimes with the drums (bongo);
##  - reactions: a goal for the home side brings the horn and a chant after the original's roar;
##    a near miss (the ball goes out by a goal after a chance) applause; a cheer and applause at
##    each kick-off, a cheer and applause for a keeper's save (andre, 7 Dec: kick-offs and saves
##    were silent; the original has no gasp sample, so the cheering swells instead); applause at
##    half and full time.
##  - chants now and then (rarer since 7 Dec: andre found odd cheers in play).
## 8 Dec (andre: "check the crowd sounds with the original"): the original's crowd is now traced
## (SR $13fcc-$141b0, $175e6, $18366, $1a040; below, ORIGINAL), and is the default (option
## match/crowd_style "original"); the v2 crowd above stays as "v2".
## Presentation only: the simulation never sees it. Option: the original Options screen's
## CROWD FX (match/crowd). Rates: 8287 Hz is the rate the original's own effects give chant10
## and cheersv2 (period 428); the bed's other rates are v2 choices.

const RATE := 8287.0
const BED := [["cheersv2", 7000.0, 0], ["nearclap", 6400.0, 5000], ["cheersv2", 7700.0, 9000]]
const CHANTS := ["chant4", "chant7", "chant10"]
const DRUMS := ["bongo1", "bongo3"]
## The field (world pixels): goals at the top and bottom; a chance is the ball within DANGER of
## a goal line and the goal's width (plus a margin) of its centre.
const CENTRE_X := 456.0
const TOP_LINE := 40.0
const BOTTOM_LINE := 1352.0
const DANGER := 300.0
const WIDE := 260.0
const TICKS := 50.0                       # match updates a second

var home_side := 0                        # the side whose supporters fill the ground
var _bed: Array[AudioStreamPlayer] = []
var _shout: AudioStreamPlayer             # chants, horn
var _drum: AudioStreamPlayer
var _clap: AudioStreamPlayer              # applause
var _streams := {}
var _level := 0.3                         # the bed's swell, 0-1
var _peak := 0.0                          # the highest swell since the ball was last away from a goal
var _chant_in := 0                        # updates until the next chant
var _after_goal := -1                     # updates until the chant after a home goal
var _beats := 0                           # drum hits left in the beat under a chant
var _beat_in := 0
var _last_state := -1
var _last_score := [0, 0]
var _last_saves := 0
var _rng := RandomNumberGenerator.new()
var _on := true
## For the drawn crowd (v2_crowd.gd), worked out whether the sound is on or not: the swell (0-1),
## each end's joy after a goal ([home, away], 1 at the goal, fading once play restarts) and
## whether the home end is singing.
var level := 0.3
var joy := [0.0, 0.0]
var chant := 0.0
var _singing := 0                         # updates left of the current chant

## ---- The original's crowd (match/crowd_style "original") ----
## As each half begins ($13fcc, from the match loop $1054c: before the walk-out, and not again
## after goals) two quiet murmurs start on channels 0 and 1, effect 21 and, half a
## second later, 22 (both bongo3, a low rumble, looped: the original then keeps setting their
## volume and period). Every second update ($1402e):
##  - a 30-in-1800 chance of a random crowd sound from the table at A5-$3bea (SPS): chant4,
##    chant7 and cheersv2 once each, hitpost1 nine times (a murmur), and samples 16 and 17
##    eighteen times, which aren't on the disks, so nothing plays then;
##  - the excitement: 10 unless the ball is in the half the side that last kicked it attacks;
##    there 10 + (640 - (|x - 456| + distance to that goal line)) / 8, from 10 to 64; the level
##    moves one step towards it, and the murmurs' volume is the level plus a random wobble of 0-10
##    each (out of 64), their periods 750 and 825 less 1.5 x the level (higher as it rises).
## Reactions: a keeper's save, whistles (effects 33 and 34, $1a0ac); the ball over an end line
## near the goal, whistles, or effect 35 and the horn (36) if the shot was from within 144 px
## ($175e6); the post or bar, half the time the crowd's "oooh" (chant10, 41/42) instead of the
## clang, and the goal roars (effects 0 and 1), both through MatchFlow's sounds. No cheer at
## kick-offs. Assumed: the murmurs loop (the record's later segments aren't decoded); the
## random wobble's step is the original's (+-1 a check, kept to 0-10).
const PAL := 3546895.0
const AMBIENT := [3, 4, 5, 44, 45, 46, 47, 48, 49, 50, 51, 52, 44, 45, 46, 47, 48, 49, 50, 51, 52, 44, 45, 46, 47, 48, 49, 50, 51, 52]
var bank: SoundBank                       # the match's sound bank (effect records)
var _style := "original"
var _murmur: Array = []                   # SoundBank.Voice: effects 21 and 22, their period and volume held
var _murmur_in := [0, 0]                  # updates until each murmur starts (-1 started)
var _pool: Array = []                     # SoundBank.Voice: reactions, so none cuts another off
var _ambient = null                       # SoundBank.Voice: the random crowd sounds
var _excite := 0                          # the original's level (A5-$3dce), 0-64
var _wobble := [0, 0]                     # A5-$3dcc / -$3dca
var _odd := false                         # every second update
var _started := false
var _half_on := false                     # the murmurs are going (this half)


func _ready() -> void:
	_on = bool(Settings.get_value("match", "crowd"))
	_style = str(Settings.get_value("match", "crowd_style"))
	_rng.randomize()
	_chant_in = _next_chant()
	if not _on:
		return
	if _style != "v2":
		if bank:
			for k in 2:
				_murmur.append(bank.voice(k))   # channels 0 and 1: left and right
			for k in 6:
				_pool.append(bank.voice(k))
			_ambient = bank.voice(2)   # $1406c: channel 2
		_murmur_in = [-2, -2]
		return
	for b in BED:
		var p := AudioStreamPlayer.new()
		var s := _stream(b[0], b[1], true)
		if s == null:
			continue
		p.stream = s
		p.volume_db = -60.0
		add_child(p)
		p.play(float(b[2]) / float(b[1]))
		p.stream_paused = true   # silent until the kick-off (andre, 8 Dec: an odd crowd sound before it)
		_bed.append(p)
		SoundBank.played["crowd bed:" + String(b[0])] = SoundBank.played.get("crowd bed:" + String(b[0]), 0) + 1
	_shout = _player()
	_drum = _player()
	_clap = _player()


func _player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	return p


## A sample from the disks as a stream at `rate` (signed 8-bit, as Paula plays it).
func _stream(sample: String, rate: float, loop := false) -> AudioStreamWAV:
	var key := "%s|%d|%s" % [sample, rate, loop]
	if not _streams.has(key):
		var data := OriginalBinary.file(sample + ".abs")
		if data.is_empty():
			return null
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_8_BITS
		wav.mix_rate = int(rate)
		wav.data = data
		if loop:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_end = data.size()
		_streams[key] = wav
	return _streams[key]


func _next_chant() -> int:
	return int(_rng.randf_range(35.0, 70.0) * TICKS)


func _one_shot(p: AudioStreamPlayer, sample: String, rate: float, volume: float) -> void:
	var s := _stream(sample, rate)
	if s == null or p == null:
		return
	SoundBank.played["crowd:" + sample] = SoundBank.played.get("crowd:" + sample, 0) + 1
	p.stream = s
	p.volume_db = linear_to_db(volume)
	p.play()


## Once per match update. ball: world pixels; state: MatchFlow.State; score: [side 0, side 1];
## home_attacks_top: whether the home side's supporters want the ball at the top goal.
func tick(ball: Vector2, state: int, score: Array, home_attacks_top: bool, saves: Array = [0, 0], events: Array = [], kicker_side := -1) -> void:
	if _style != "v2":
		_tick_original(ball, state, score, events, kicker_side)
		return
	if state == MatchFlow.State.KICK_OFF:
		_started = true
	var target := 0.3
	var in_play := state == MatchFlow.State.PLAY
	if in_play:
		var to_top := ball.y - TOP_LINE
		var to_bottom := BOTTOM_LINE - ball.y
		var near := minf(to_top, to_bottom)
		if near < DANGER and absf(ball.x - CENTRE_X) < WIDE:
			var closeness := 1.0 - near / DANGER
			var home_chance := (to_top < to_bottom) == home_attacks_top
			target = 0.3 + closeness * (0.55 if home_chance else 0.3)
	elif state == MatchFlow.State.GOAL:
		target = 1.0
	elif state == MatchFlow.State.PENALTY or state == MatchFlow.State.CORNER:
		target = 0.5
	_level = move_toward(_level, target, 0.02 if target > _level else 0.006)
	if in_play:
		_peak = maxf(_peak, _level)
	for i in _bed.size():
		var gain := 0.05 + 0.3 * _level
		if i == 1:
			gain *= 0.7                       # the applause under the cheering
		_bed[i].volume_db = linear_to_db(gain)
		_bed[i].pitch_scale = 1.0 + 0.02 * _level
	# Goals: the original's roar plays (MatchFlow's sound requests); a home goal brings the horn
	# now and a chant when the roar has died down.
	if score.size() == 2 and (score[0] != _last_score[0] or score[1] != _last_score[1]):
		var home_scored: bool = score[home_side] != _last_score[home_side]
		_last_score = score.duplicate()
		joy[0 if home_scored else 1] = 1.0
		if home_scored:
			_one_shot(_shout, "horn5", 11745.0, 0.6)
			_after_goal = int(3.0 * TICKS)
		_peak = 0.0
	# A save: the cheering swells, with applause.
	if saves.size() == 2 and (int(saves[0]) + int(saves[1])) > _last_saves:
		_last_saves = int(saves[0]) + int(saves[1])
		_level = maxf(_level, 0.8)
		_one_shot(_clap, "nearclap", 7400.0, 0.6)
		_cheer(0.5)
	if _after_goal > 0:
		_after_goal -= 1
		if _after_goal == 0:
			_chant()
	# Changes of state: applause at kick-offs and the ends of the halves; a near miss (the ball
	# out by a goal after a chance) gets applause too.
	if state != _last_state:
		match state:
			MatchFlow.State.KICK_OFF:
				_level = maxf(_level, 0.65)
				_one_shot(_clap, "nearclap", RATE, 0.75)
				_cheer(0.55)
			MatchFlow.State.HALF_TIME, MatchFlow.State.FULL_TIME:
				_one_shot(_clap, "nearclap", RATE, 0.5)
			MatchFlow.State.CORNER, MatchFlow.State.GOAL_KICK:
				if _peak > 0.6:
					_one_shot(_clap, "nearclap", 7400.0, 0.35 + 0.3 * _peak)
		if state != MatchFlow.State.PLAY:
			_peak = 0.0
		_last_state = state
	# Now and then in play, a chant.
	if in_play:
		_chant_in -= 1
		if _chant_in <= 0:
			_chant()
	if not in_play and state != MatchFlow.State.GOAL:
		_level = move_toward(_level, 0.25, 0.004)
	_drum_tick()
	level = _level
	for k in 2:
		if state != MatchFlow.State.GOAL:
			joy[k] = move_toward(joy[k], 0.0, 1.0 / (3.0 * TICKS))
	if _singing > 0:
		_singing -= 1
	chant = move_toward(chant, 1.0 if _singing > 0 else 0.0, 0.05)


## A cheer: the cheering sample once, on top of the bed (unless a chant or the horn is on).
func _cheer(volume: float) -> void:
	if _shout and not _shout.playing:
		_one_shot(_shout, "cheersv2", RATE * _rng.randf_range(0.97, 1.05), volume)


func _chant() -> void:
	_chant_in = _next_chant()
	if _shout and _shout.playing:
		return
	_singing = int(5.0 * TICKS)
	_one_shot(_shout, CHANTS[_rng.randi() % CHANTS.size()], RATE * _rng.randf_range(0.95, 1.05), 0.45)
	if _rng.randf() < 0.25:
		_beats = 12
		_beat_in = 0


## The drums under a chant: a hit every 12 updates (about 4 a second), the two bongos in turn.
func _drum_tick() -> void:
	if _beats <= 0:
		return
	_beat_in -= 1
	if _beat_in <= 0:
		_beat_in = 12
		_beats -= 1
		_one_shot(_drum, DRUMS[_beats % 2], 6000.0, 0.3)


## The original's crowd, once per match update (see the notes at the top). kicker_side: the side
## that last touched the ball (0 attacks the top goal, y 0; 1 the bottom, y 1392).
func _tick_original(ball: Vector2, state: int, score: Array, events: Array, kicker_side: int) -> void:
	var in_play := state == MatchFlow.State.PLAY
	# Each half: the murmurs start from silence as the half begins ($1054c, the match loop, calls
	# $13fc6 once a half, before the walk-out; not at the kick-offs after goals), the second half
	# a second after the first; they stop with the half.
	if state != _last_state:
		if state in [MatchFlow.State.WALK_OUT, MatchFlow.State.KICK_OFF] and not _half_on:
			_half_on = true
			_excite = 0
			_murmur_in = [0, 25]
			_started = true
		elif state in [MatchFlow.State.HALF_TIME, MatchFlow.State.FULL_TIME] and _half_on:
			_half_on = false
			_murmur_in = [-1, -1]
			for v in _murmur:
				bank._stop(v)
		_last_state = state
	for k in _murmur.size():
		if int(_murmur_in[k]) >= 0:
			_murmur_in[k] = int(_murmur_in[k]) - 1
			if int(_murmur_in[k]) < 0 and bank.play_voice(_murmur[k], 21 + k):
				SoundBank.played["crowd:bongo3"] = SoundBank.played.get("crowd:bongo3", 0) + 1
	# Goals: the crowd drawn cheering (the roar itself is MatchFlow's).
	if score.size() == 2 and (score[0] != _last_score[0] or score[1] != _last_score[1]):
		var home_scored: bool = score[home_side] != _last_score[home_side]
		_last_score = score.duplicate()
		joy[0 if home_scored else 1] = 1.0
	for e in events:
		match String(e[0]):
			"save": _react(33, 34)
			"near_miss": _react(35, 36) if bool(e[1]) else _react(33, 34)
	_odd = not _odd
	if _started and _odd:
		# A random crowd sound now and then (on its own player; one at a time).
		if in_play and _rng.randi() % 1800 < 30 and _ambient and not _ambient.on:
			var fx: int = AMBIENT[_rng.randi() % AMBIENT.size()]
			if bank.play_voice(_ambient, fx) and fx in [3, 4]:
				_singing = int(5.0 * TICKS)
		# The excitement and the murmurs.
		var target := 10
		if in_play and kicker_side >= 0:
			var top := kicker_side == 0
			if (ball.y < 696.0) == top:
				var d := absf(ball.x - 456.0) + (ball.y if top else 1392.0 - ball.y)
				target = clampi(int((640.0 - d) / 8.0) + 10, 10, 64)
		_excite += signi(target - _excite)
		for k in 2:
			_wobble[k] = clampi(int(_wobble[k]) + (1 if _rng.randi() & 1 else -1), 0, 10)
		for k in _murmur.size():
			if int(_murmur_in[k]) < 0 and _murmur[k].on:
				_murmur[k].hold_volume = mini(_excite + int(_wobble[k]), 64)
				_murmur[k].hold_period = int((750.0 if k == 0 else 825.0) - 1.5 * _excite)
	level = 0.25 + 0.75 * clampf((_excite - 10) / 54.0, 0.0, 1.0)
	for k in 2:
		if state != MatchFlow.State.GOAL:
			joy[k] = move_toward(joy[k], 0.0, 1.0 / (3.0 * TICKS))
	if _singing > 0:
		_singing -= 1
	chant = move_toward(chant, 1.0 if _singing > 0 else 0.0, 0.05)


## Two effects together, each on a free player of the pool (nothing playing is cut off; if all
## are busy, the one that started first).
func _react(a: int, b: int) -> void:
	if bank == null:
		return
	for fx in [a, b]:
		var free = null
		for p in _pool:
			if not p.on:
				free = p
				break
		if free == null:
			free = _pool[0]
			_pool.push_back(_pool.pop_front())
		bank.play_voice(free, fx)


## Silent while a replay or a screen is up.
func pause(on: bool) -> void:
	if bank:
		for v in _murmur + _pool + ([_ambient] if _ambient else []):
			bank.pause_voice(v, on)
	for p in _bed:
		p.stream_paused = on or not _started
	for p in [_shout, _drum, _clap]:
		if p:
			(p as AudioStreamPlayer).stream_paused = on
