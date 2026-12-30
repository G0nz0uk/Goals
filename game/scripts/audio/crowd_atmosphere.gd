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
##    each kick-off, a cheer and applause for a keeper's save (owner, 7 Dec: kick-offs and saves
##    were silent; the original has no gasp sample, so the cheering swells instead); applause at
##    half and full time.
##  - chants now and then (rarer since 7 Dec: the owner found odd cheers in play).
## 8 Dec (owner: "check the crowd sounds with the original"): the original's crowd is now traced
## (SR $13fcc-$141b0, $175e6, $18366, $1a040; below, ORIGINAL), and is the default (option
## match/crowd_style "original"); the v2 crowd above stays as "v2".
## Presentation only: the simulation never sees it. Option: the original Options screen's
## CROWD FX (match/crowd). Rates: 8287 Hz is the rate the original's own effects give chant10
## and cheersv2 (period 428); the bed's other rates are v2 choices.

const RATE := 8287.0
const BED := [["cheersv2", 7000.0, 0], ["nearclap", 6400.0, 5000], ["cheersv2", 7700.0, 9000]]
const CHANTS := ["chant4", "chant7"]   # not chant10 (owner, 13 Dec: "don't use 13_chant10")
## ---- Stadium (match/crowd_style "stadium", the default from 1.2.9) ----
## the owner, 10 Dec: "the crowd atmosphere and ambient need to be singing/cheering and get louder as
## the team attacks the opposition's goal, hit a post, keeper saves, goal scored". v2's own
## mix, not the original's: the original's crowd runs underneath as it is (the murmurs that rise
## near a goal, the gasps and whistles at saves and near misses, the random sounds), and over it
## v2's cheering bed, louder the nearer the attack is to goal (the original's own excitement,
## more for the home side), singing (chant4, chant7, now and then with the drums) more often
## while the home side presses and after a home goal, an "oooh" and a swell when the ball hits
## the post or bar, applause after a save or near miss, the horn after a home goal. The bed runs
## at the rate the original gives cheersv2 (period 428, 8287 Hz), a little either side so the
## loops drift apart; nearclap's rate is in no record, so 8287 Hz is assumed.
## 11 Dec (owner: "a high pitch echo noise that is constantly going on and crowd is on a loop ...
## keeper save sounds are wrong and stop abruptly ... the crowd need to get noisier when you get
## near the goal"): the Stadium crowd's bed is now made as it goes (crowd_noise.gd: a roar and
## grains of cheering and applause, nothing looped); the original's murmur (bongo3 looped every
## 0.4 s) and random crowd sounds (chant7 looped every 1.3 s) are left out of it, and saves and
## near misses get the crowd's "oooh" (chant10) and applause instead of the original's whistles.
## The songs (each sample once, faded), the horn and the goal roar stay.
const STADIUM_BED := []
const SINGS := ["chant4", "chant7"]
## Stadium: cheers and applause are looped, held SWELL_HOLD s, then fade over SWELL_FADE s;
## other one-shots fade over their last END_FADE s (at most a third of them). v2's figures.
const SWELLS := ["cheersv2", "nearclap"]
const SWELL_HOLD := 1.2
const SWELL_FADE := 2.8
const END_FADE := 1.5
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
var _last_save_at := -100000            # physics frame of the last save reaction
const SAVE_GAP := 90
var _rng := RandomNumberGenerator.new()
var _on := true
## For the drawn crowd (v2_crowd.gd), worked out whether the sound is on or not: the swell (0-1),
## each end's joy after a goal ([home, away], 1 at the goal, fading once play restarts) and
## whether the home end is singing.
var level := 0.3
var joy := [0.0, 0.0]
var chant := 0.0
var _singing := 0                         # updates left of the current chant
var _sing_more := 0                       # stadium: songs still to come after a home goal
var _after_post := -1                     # stadium: updates until the cheer after the post
var _fades := {}                          # stadium: AudioStreamPlayer -> its fade (_one_shot)
var _noise = null                         # stadium: crowd_noise.gd
var _clap_after := -1                     # stadium: updates until the applause after an "oooh"
var _clap_amount := 0.0
## Stadium: real crowd recordings blended over the generator (recorded_crowd.gd; the owner, 12 Dec),
## when the build has them; null otherwise. With them the generator plays at REC_NOISE, and the
## disks' sounds stay in the mix (owner: "keep the v1 ones blended in"): the songs alternate with
## the recorded ones (REC_SONGS of them recorded), the disks' "oooh" (chant10) under the recorded
## one, and a foul brings the original's whistles (effects 33 and 34) with any recorded booing.
var _rec = null
const REC_NOISE := 0.2   # 13 Dec (owner: "a weird loop sound you have created" over the recordings): was 0.7
const REC_SONGS := 0.5
## With the new recordings (RecordedCrowd.is_new; the owner, 18 Dec): a near miss, a shot wide or the post is
## OOH_ALONE of the time the recorded "ooh" alone, at once, its quiet end kept (no applause over it),
## else the "ooh" with the cheering and applause as before; and the home side
## JEER_BY or more behind is jeered: as that goal goes in, then every JEER_GAP seconds or so of play,
## and at the end of the half. v2's figures.
const OOH_ALONE := 0.6
var _alone := false                       # the last near miss had the "ooh" alone: no applause as play stops
const JEER_BY := 3
const JEER_GAP := [50.0, 90.0]
var _jeer_in := -1                        # updates until the next jeers (-1 none)
## A small ground with the new recordings (small_ground(); the owner, 18 Dec: "too repetitive, i keep hearing a
## weird clapping and the goal celebrations were way too loud for a small stadium"): its murmur, the "ooh" for a
## near miss, the post and the saves (never over another), and its own goal alone, the away
## side's few at SMALL_AWAY. No applause, made-up crowd (crowd_noise.gd claps all the time), disks' roar
## (MatchView mutes it) or songs after a goal. v2's figures.
const SMALL_GOAL := 0.8
const SMALL_AWAY := 0.3
const SMALL_SAVE_CLAP := 1.0              # every save: real applause (owner, 18 Dec: "keeper saves need an applause")
## The odd song there (owner, 18 Dec: "add the odd chant"): the recordings only, every SMALL_CHANT_GAP seconds of
## play (sooner while the home side presses), and one SMALL_GOAL_CHANT s after a home goal.
const SMALL_CHANT_GAP := [45.0, 80.0]
const SMALL_GOAL_CHANT := 9.0
const SMALL_CHANT := 0.7
const STIR_GAP := [12.0, 30.0]            # seconds of play between its swells of chatter
var _stir_in := int(8.0 * TICKS)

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
var _orig_state := -1                     # the state the original's crowd last saw


## v2 (owner, 13 Dec: "small stadiums and teams ... the crowd sounds smaller and not as noisy as
## there are less people in the crowd. Currently a World Finals final is as loud and noisy as a
## League 2 game"): the crowd's size, 1 a full big ground (the ground picture's attendance: big
## clubs 1, middle 0.7, small 0.5; internationals CROWD_INTERNATIONAL), set by MatchView. Every
## player of the stadium crowd (the recordings, the generator, the bed and one-shots) goes
## through the "Crowd" bus at size_db(crowd_size), and songs come less often in a small crowd.
## The disks' own effects (SoundBank voices: the roar and horn at a goal) are left as they are.
## v2's figures, by ear.
var crowd_size := 1.0
## A non-league ground (set by MatchView; owner, 19 Dec): RecordedCrowd.NEW_VILLAGE. Quiet, with birds; a stir of chatter every
## VILLAGE_STIR seconds, a ripple of applause for a near miss, a save or the post, a grumble at a foul. v2's figures.
var village := false
const VILLAGE_STIR := [18.0, 45.0]
const VILLAGE_CLAP := 0.6
## v2 (owner, 18 Dec: derbies "are usually slightly more louder"): Derbies.heat, 0 for any other match: up to
## DERBY_DB louder, and songs come DERBY_SONGS times as often again at full heat.
var derby := 0.0
const DERBY_DB := 2.5
const DERBY_SONGS := 0.7
## v2 (owner, 13 Dec: "when practising the ground should be empty and just a training ground
## too, no fans"): no crowd at all, the Crowd bus muted and tick() idle. Set by MatchView before
## the node enters the tree.
var empty := false
## v2 (owner, 13 Dec: "if a team is doing bad in a game and it's 75% into the match show more
## empty seats or the crowd leaving and it getting more quiet"): from LEAVE_FROM of the match, a
## side losing by LEAVE_BY or more loses fans: LEAVE_PER of them for each goal behind past that,
## trickling away; they don't come back if it gets closer. [home, away] shares gone, drawn as
## empty seats (crowd.gdshader leave), and the crowd quieter as the home fans go. v2's figures.
var leave := [0.0, 0.0]
var progress := 0.0                 # MatchFlow.progress(), set by MatchView
const LEAVE_FROM := 0.75
const LEAVE_BY := 2
const LEAVE_PER := 0.18
const LEAVE_MOST := 0.55
const CROWD_BUS := "Crowd"
const CROWD_INTERNATIONAL := 1.2


## Decibels for a crowd size: 0 for a full big ground, about -4 for a middle one, down to -24 for
## a few hundred, up to +2 for a big international.
static func size_db(size: float) -> float:
	return clampf(26.0 * log(maxf(size, 0.05)) / log(10.0), -24.0, 2.0)


## v2 (owner, 17 Dec: Allan v Porfor "sound like a 50000 seater stadium ... make the crowd less
## noisy in small stadiums"): the size for a crowd of this many people: 1 at about 45,000, by
## the 0.3rd power (about 0.78 at 20,000, 0.52 at 5,000, 0.26 at 500: -3, -7 and -15 dB; 1.2.28
## had the 0.45th, -23 dB at 500, so a small crowd's background all but went and each cheer
## stopped dead, the owner: "cut off sharply"). v2's figures, by ear still to come.
static func people_size(people: int) -> float:
	if people <= 0:
		return 1.0
	return clampf(pow(people / 45000.0, 0.3), 0.15, 1.1)


func _crowd_bus() -> void:
	var i := AudioServer.get_bus_index(CROWD_BUS)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, CROWD_BUS)
		AudioServer.set_bus_send(i, "Master")
	AudioServer.set_bus_volume_db(i, _bus_db())
	AudioServer.set_bus_mute(i, empty)


func _route(n: Node) -> void:
	for c in n.get_children():
		if c is AudioStreamPlayer and (c as AudioStreamPlayer).bus != CROWD_BUS:
			(c as AudioStreamPlayer).bus = CROWD_BUS
		_route(c)


func _ready() -> void:
	_crowd_bus()
	_on = bool(Settings.get_value("match", "crowd"))
	_style = str(Settings.get_value("match", "crowd_style"))
	_rng.randomize()
	_chant_in = _next_chant()
	if not _on:
		return
	if _style != "v2":
		if bank:
			for k in 2:
				if _style != "stadium":
					_murmur.append(bank.voice(k))   # channels 0 and 1: left and right
			for k in 6:
				_pool.append(bank.voice(k))
			_ambient = bank.voice(2)   # $1406c: channel 2
		_murmur_in = [-2, -2]
		if _style != "stadium":
			return
		_noise = preload("res://scripts/audio/crowd_noise.gd").new()
		add_child(_noise)
		_noise.pause(true)   # silent until the kick-off
		var rec = preload("res://scripts/audio/recorded_crowd.gd").new()
		if rec.load_clips():
			_rec = rec
			if str(Settings.get_value("match", "crowd_recordings")) == "mixed":
				rec.add_new(crowd_size, village, size_db(crowd_size))
			_rec.shot_out = lerpf(3.0, rec.SHOT_OUT, clampf(crowd_size, 0.0, 1.0))   # 17 Dec: longer fade in a small crowd
			add_child(_rec)
			_noise.volume = 0.0 if _rec.is_small else REC_NOISE
		else:
			rec.free()
	for b in (STADIUM_BED if _style == "stadium" else BED):
		var p := AudioStreamPlayer.new()
		var s := _stream(b[0], b[1], true)
		if s == null:
			continue
		p.stream = s
		p.volume_db = -60.0
		add_child(p)
		p.play(float(b[2]) / float(b[1]))
		p.stream_paused = true   # silent until the kick-off (owner, 8 Dec: an odd crowd sound before it)
		_bed.append(p)
		SoundBank.played["crowd bed:" + String(b[0])] = SoundBank.played.get("crowd bed:" + String(b[0]), 0) + 1
	_shout = _player()
	_drum = _player()
	_clap = _player()
	_route(self)
	if small_ground():
		_chant_in = _next_chant()


func _player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = CROWD_BUS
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
	if small_ground():
		return int(_rng.randf_range(SMALL_CHANT_GAP[0], SMALL_CHANT_GAP[1]) * TICKS / (1.0 + DERBY_SONGS * derby))
	if _style == "stadium":
		return int(_rng.randf_range(25.0, 50.0) * TICKS / clampf(crowd_size, 0.15, 1.2) / (1.0 + DERBY_SONGS * derby))   # 17 Dec: rare in a few hundred (was 0.4 at least)
	return int(_rng.randf_range(35.0, 70.0) * TICKS)


func _one_shot(p: AudioStreamPlayer, sample: String, rate: float, volume: float) -> void:
	var stadium := _style == "stadium"
	var loop := stadium and sample in SWELLS
	var s := _stream(sample, rate, loop)
	if s == null or p == null:
		return
	SoundBank.played["crowd:" + sample] = SoundBank.played.get("crowd:" + sample, 0) + 1
	p.stream = s
	p.volume_db = linear_to_db(volume)
	p.play()
	_fades.erase(p)
	if stadium:
		# Stadium (owner, 10 Dec: "a small cheer, but it cuts off abruptly, crowd sounds should
		# fade away"): a cheer or applause loops, holds, then dies away; a song or the horn
		# fades over its last part instead of stopping dead.
		var hold := SWELL_HOLD
		var fade := SWELL_FADE
		if not loop:
			var length := s.get_length()
			fade = minf(END_FADE, length / 3.0)
			hold = length - fade
		_fades[p] = {"volume": volume, "hold": int(hold * TICKS), "fade": maxi(int(fade * TICKS), 1), "t": 0}


## Stadium: one update of each fading sound (see _one_shot).
func _fade_tick() -> void:
	for p in _fades.keys():
		var f: Dictionary = _fades[p]
		f.t += 1
		if f.t <= f.hold:
			continue
		var left := 1.0 - float(f.t - f.hold) / float(f.fade)
		if left <= 0.0:
			(p as AudioStreamPlayer).stop()
			_fades.erase(p)
		else:
			(p as AudioStreamPlayer).volume_db = linear_to_db(float(f.volume) * left)


## Once per match update. ball: world pixels; state: MatchFlow.State; score: [side 0, side 1];
## home_attacks_top: whether the home side's supporters want the ball at the top goal.
## The disks' applause (nearclap) once, faded out (owner, 13 Dec, after hearing the disks' sounds:
## "08_nearclap should be used for keeper saves and near misses and fade away better, but still
## use the applause with this at the same time"): with the recorded applause, at full volume for
## NEARCLAP_HOLD s, then down to nothing over the rest of the sample.
const NEARCLAP_HOLD := 0.6
var _nc: AudioStreamPlayer = null
var _nc_age := -1.0
var _nc_volume := 0.0
var _nc_length := 1.0

func _nearclap(volume: float) -> void:
	if small_ground():
		return
	var s := _stream("nearclap", 8287.0)
	if s == null:
		return
	if _nc == null:
		_nc = _player()
	SoundBank.played["crowd:nearclap"] = SoundBank.played.get("crowd:nearclap", 0) + 1
	_nc.stream = s
	_nc_volume = volume
	_nc_age = 0.0
	_nc_length = maxf(s.get_length(), NEARCLAP_HOLD + 0.2)
	_nc.volume_db = linear_to_db(volume)
	_nc.play()
	if _heard.length - _heard.age < _nc_length:   # not over a longer applause
		_hear_applause(_nc_length, volume)


func _nearclap_fade(delta: float) -> void:
	if _nc == null or _nc_age < 0.0:
		return
	_nc_age += delta
	var left := 1.0 - clampf((_nc_age - NEARCLAP_HOLD) / (_nc_length - NEARCLAP_HOLD), 0.0, 1.0)
	_nc.volume_db = linear_to_db(maxf(_nc_volume * left * left, 0.0001))   # eased: a soft tail
	if left <= 0.0:
		_nc.stop()
		_nc_age = -1.0


func _leaving(score: Array) -> void:
	if score.size() < 2:
		return
	var was: float = leave[0]
	for k in 2:   # 0 the home fans, 1 the away fans
		var own := int(score[home_side if k == 0 else 1 - home_side])
		var other := int(score[1 - home_side if k == 0 else home_side])
		var behind := other - own
		if progress < LEAVE_FROM or behind < LEAVE_BY:
			continue
		var target := minf(LEAVE_PER * (behind - LEAVE_BY + 1) * clampf((progress - LEAVE_FROM) / (1.0 - LEAVE_FROM) + 0.3, 0.0, 1.0), LEAVE_MOST)
		leave[k] = maxf(leave[k], move_toward(leave[k], target, 0.02 / TICKS))   # a trickle: 2% a second at most
	if leave[0] != was and Engine.get_physics_frames() % 25 == 0:
		var i := AudioServer.get_bus_index(CROWD_BUS)
		if i >= 0:
			AudioServer.set_bus_volume_db(i, _bus_db())


## Half-time (owner, 18 Dec: "at half time make the crowd much quieter"; the applause had also gone on every
## CLAP_AGAIN s behind the page): CLAP_FOR updates of clapping the players off, then the whole crowd fades over
## HUSH_IN s to HUSH_DB down, by the time the page is up, and comes back over HUSH_OUT s as the second
## half's teams walk out. The clapping stops so at full time too, without the hush. v2's figures.
const CLAP_FOR := 200
const HUSH_DB := 16.0
const HUSH_IN := 2.4
const HUSH_OUT := 2.0
var _off_for := 0             # updates since the half or the match ended
var _hush := 0.0
func _bus_db() -> float:
	return size_db(crowd_size * (1.0 - leave[0])) + DERBY_DB * derby - HUSH_DB * _hush


func _half_time(state: int) -> void:
	_off_for = _off_for + 1 if state in [MatchFlow.State.HALF_TIME, MatchFlow.State.FULL_TIME] else 0
	var was := _hush
	var down := state == MatchFlow.State.HALF_TIME and _off_for > CLAP_FOR
	_hush = move_toward(_hush, 1.0 if down else 0.0, 1.0 / ((HUSH_IN if down else HUSH_OUT) * TICKS))
	var i := AudioServer.get_bus_index(CROWD_BUS)
	if _hush != was and i >= 0:
		AudioServer.set_bus_volume_db(i, _bus_db())


## Starts the crowd without a kick-off (penalty practice: straight into the first kick).
func start_now() -> void:
	_started = true
	_half_on = true
	_excite = 0
	_murmur_in = [0, 25]


## The fans clapping the players off at half and full time (owner, 18 Dec: "show the fans clapping when the players
## come off"): the share of the home and the away fans doing it (crowd.gdshader), and the applause heard, again
## every CLAP_AGAIN s until the break's page. Few of the home fans with their side well behind (they jeer).
## Whenever applause is heard (owner, 19 Dec: "when the sound is the applause show the crowd clapping more too in
## sync"): clapping is the share of the home and the away fans clapping along, for as long as the sound lasts and dying
## away with it (_clap_along()); more of them the louder it is. v2's figures.
var clapping := [0.0, 0.0]
var _heard := {"age": 0.0, "length": 0.0, "share": 0.0}
func _hear_applause(seconds: float, volume: float) -> void:
	if seconds > 0.0:
		_heard = {"age": 0.0, "length": seconds, "share": clampf(0.45 + 0.6 * volume, 0.0, 0.9)}


func _clap_along() -> void:
	_heard.age += 1.0 / TICKS
	var left := clampf((1.0 - _heard.age / _heard.length) / 0.45, 0.0, 1.0) if _heard.length > 0.0 else 0.0
	for k in 2:
		clapping[k] = move_toward(clapping[k], _heard.share * left * (1.0 if k == 0 else 0.6), 4.0 / TICKS)


const OVATION := 0.9
const OVATION_BEHIND := 0.15
const CLAP_AGAIN := 4.5
var applaud := [0.0, 0.0]
var _clap_again := 0
func _clap_off(state: int, score: Array) -> void:
	var off := state in [MatchFlow.State.HALF_TIME, MatchFlow.State.FULL_TIME] and _off_for <= CLAP_FOR
	var jeered := _behind(score) >= JEER_BY
	for k in 2:
		var share := 0.0 if not off else (OVATION_BEHIND if k == 0 and jeered else OVATION)
		applaud[k] = move_toward(applaud[k], share, 0.9 / TICKS)   # they start one after another, over a second
	if not off or jeered or not _new():
		_clap_again = 0
		return
	if _clap_again == 0 and _rec:
		_hear_applause(_rec.shot("applause", SMALL_SAVE_CLAP if small_ground() else 0.8), 0.8)
	_clap_again = (_clap_again + 1) % int(CLAP_AGAIN * TICKS)


func tick(ball: Vector2, state: int, score: Array, home_attacks_top: bool, saves: Array = [0, 0], events: Array = [], kicker_side := -1) -> void:
	if empty or not _on:   # Crowd sound off: nothing to play it with (21 Dec)
		return
	_nearclap_fade(1.0 / TICKS)
	_leaving(score)
	_half_time(state)
	_clap_off(state, score)
	_clap_along()
	if Engine.get_physics_frames() % 25 == 0:
		_route(self)   # players made since (one-shots, recordings) go through the crowd bus
	if _style == "original":
		_tick_original(ball, state, score, events, kicker_side)
		return
	var stadium := _style == "stadium"
	if stadium:
		_tick_original(ball, state, score, events, kicker_side)
	if state == MatchFlow.State.KICK_OFF:
		_started = true
	var target := 0.3
	var in_play := state == MatchFlow.State.PLAY
	var home_pressing := 0.0
	if stadium and in_play:
		# The original's excitement (10-64), towards the goal the side on the ball attacks.
		var e := clampf((_excite - 10) / 54.0, 0.0, 1.0)
		var home_on_ball := kicker_side == home_side
		target = 0.3 + e * (0.7 if home_on_ball else 0.4)
		if home_on_ball:
			home_pressing = e
	elif in_play:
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
		target = 0.6 if stadium else 0.5
	_level = move_toward(_level, target, 0.02 if target > _level else 0.006)
	if in_play:
		_peak = maxf(_peak, _level)
	if _noise:
		_noise.level = _level
	if _rec:
		_rec.level = _level
	for i in _bed.size():
		var gain := (0.06 + 0.42 * _level) if stadium else (0.05 + 0.3 * _level)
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
		if _noise and not small_ground():
			var part := 0.5 if _new() and home_scored else 1.0   # under the roar (owner, 18 Dec)
			_noise.cheer(part if home_scored else 0.35, 5.0 if home_scored else 1.5, 6.0)
			_noise.clap(0.8 * part if home_scored else 0.3, 4.0, 5.0)
		if small_ground():
			_rec.shot("goal", SMALL_GOAL if home_scored else SMALL_AWAY)
			if home_scored:
				_after_goal = int(SMALL_GOAL_CHANT * TICKS)
		elif _rec and (own_goals() or (home_scored and not _new())):
			_rec.shot("goal", 1.0 if home_scored else AWAY_GOAL)
		if home_scored and not small_ground():
			# No horn (owner, 13 Dec, after hearing the disks' sounds: "don't use 10_horn5").
			_after_goal = int(3.0 * TICKS)
			_sing_more = 2 if stadium else 0
		_peak = 0.0
	# Stadium: the ball off the post or bar (the original's effects 39-42): a swell, then a cheer
	# and applause as the "oooh" dies; a near miss: applause.
	if stadium:
		for e in events:
			if String(e[0]) in ["post", "near_miss", "wide"]:
				_alone = small_ground() or (_new() and _rng.randf() < OOH_ALONE)
			match String(e[0]):
				"post" when _alone:
					_level = maxf(_level, 0.9)
					_ooh_alone(1.0)
				"near_miss" when _alone:
					_level = maxf(_level, 0.8)
					_ooh_alone(0.9)
				"wide" when _alone:
					_level = maxf(_level, 0.7)
					_ooh_alone(0.65)
				"post":
					_level = maxf(_level, 0.9)
					_after_post = int(0.8 * TICKS)
				"near_miss":
					_level = maxf(_level, 0.8)
					_oooh(0.55)
					_nearclap(0.6)
				"wide":
					_level = maxf(_level, 0.7)
					_oooh(0.4)
					_nearclap(0.45)
				"shot":
					_level = maxf(_level, 0.75)   # the crowd rises as the shot goes in (owner, 13 Dec)
		if _after_post > 0:
			_after_post -= 1
			if _after_post == 0:
				_cheer(0.55)
				_applause(0.55, SHOT_APPLAUSE)
		if _clap_after > 0:
			_clap_after -= 1
			if _clap_after == 0 and _noise:
				_applause(_clap_amount, SHOT_APPLAUSE)
	# Fouls (the tackle that knocked him down, or the foul given): the home crowd boos a foul on
	# its side; the away fans' whistles are fainter.
	# A save (owner, 13 Dec: "applause is delayed on keeper saves, it should be instant"): at the
	# keeper's touch (MatchFlow's "save" event; the saves count only rises once he's done with
	# the ball), the "oooh" and the applause together; one per SAVE_GAP.
	for e in events:
		match String(e[0]):
			"foul":
				var on_home := int(e[1]) != home_side
				_level = maxf(_level, 0.75 if on_home else 0.5)   # a roar of anger under the boos
				if not _new():   # the owner, 18 Dec: the disks' whistles at a foul sound "odd": the crowd just rises
					_react(33, 34) if on_home else _react(33, -1)
				if _quiet():
					_rec.shot("stir", 1.0 if on_home else 0.5)
				elif _rec and not (_new() and _rec.playing("boo")):
					_rec.shot("boo", (1.0 if on_home else 0.45) if _new() else (0.8 if on_home else 0.3))
			"save", "shot_held" when String(e[0]) == "save" or _new():
				var now := Engine.get_physics_frames()
				if now - _last_save_at < SAVE_GAP:
					continue
				_last_save_at = now
				_level = maxf(_level, 0.8)
				if small_ground():
					_hear_applause(_rec.shot("applause", SMALL_SAVE_CLAP), 0.7)
					_ooh_alone(_rng.randf_range(0.7, 0.95))
				elif _noise:
					_oooh(0.65)
					_clap_after = -1
					_applause(0.65, SHOT_APPLAUSE)
					_nearclap(0.7)
				else:
					_one_shot(_clap, "nearclap", 8287.0 if stadium else 7400.0, 0.6)
					_hear_applause(3.0, 0.6)
					_cheer(0.5)
	if _after_goal > 0:
		_after_goal -= 1
		if _after_goal == 0:
			_chant()
	# Stadium: after a home goal the singing goes on (two more songs, one after another).
	if stadium and _sing_more > 0 and _after_goal <= 0 and _shout and not _shout.playing and _singing <= 0:
		_sing_more -= 1
		_chant()
	# Changes of state: applause at kick-offs and the ends of the halves; a near miss (the ball
	# out by a goal after a chance) gets applause too.
	if state != _last_state:
		match state:
			MatchFlow.State.KICK_OFF:
				_level = maxf(_level, 0.65)
				if _noise:
					_noise.pause(false)
					if not small_ground():
						_noise.cheer(0.4, 0.8, 2.5)
				if _rec:
					_rec.pause(false)
				_applause(0.75 if not stadium else 0.5)
				if not stadium:
					_cheer(0.55)
			MatchFlow.State.HALF_TIME, MatchFlow.State.FULL_TIME:
				if _new() and _behind(score) >= JEER_BY:
					_rec.shot("jeer", 0.9)
				elif not _new():   # else _clap_off()
					_applause(0.6 if _noise else 0.5)
			MatchFlow.State.CORNER, MatchFlow.State.GOAL_KICK:
				if _peak > 0.6 and not _alone:
					_applause(0.35 + 0.3 * _peak)
		if state != MatchFlow.State.PLAY:
			_peak = 0.0
		else:
			_alone = false
		_last_state = state
	if _new():
		_jeers(score, in_play)
	if small_ground() and in_play:
		_stir_in -= 1
		if _stir_in <= 0:
			var gap: Array = VILLAGE_STIR if _quiet() else STIR_GAP
			_stir_in = int(_rng.randf_range(gap[0], gap[1]) * TICKS)
			_rec.shot("stir", _rng.randf_range(0.5, 1.0) * (0.6 if _quiet() else 1.0))
	# Now and then in play, a chant.
	if in_play:
		# Stadium: the home crowd sings sooner while its side presses (up to 3x as often).
		_chant_in -= 1 + int(round(2.0 * home_pressing)) if stadium else 1
		if _chant_in <= 0:
			_chant()
	if not in_play and state != MatchFlow.State.GOAL:
		_level = move_toward(_level, 0.25, 0.004)
	_drum_tick()
	if stadium:
		_fade_tick()
	level = _level
	for k in 2:
		if state != MatchFlow.State.GOAL:
			joy[k] = move_toward(joy[k], 0.0, 1.0 / (3.0 * TICKS))
	if _singing > 0:
		_singing -= 1
	chant = move_toward(chant, 1.0 if _singing > 0 else 0.0, 0.05)


func _new() -> bool:
	return _rec != null and _rec.is_new


## Whether this ground has its own goal instead of the disks' roar (MatchView then mutes it): a small one, and a bigger
## one with BIG_GOAL. Without it the roar is the goal there, at full volume (owner, 18 Dec: "i think the v1 is best
## until i find a better big goal sound"; then his crowd-goal.wav, goal_big_3).
const BIG_GOAL := true
const AWAY_GOAL := 0.4                    # an away goal at a bigger ground: their end only
func own_goals() -> bool:
	return small_ground() or (BIG_GOAL and _new())


## Listening tests (MatchView --sound-keys): the crowd as if the home side had just scored.
func test_goal() -> void:
	_last_score = _last_score.duplicate()
	_last_score[home_side] = -1
	_level = 1.0


## A non-league ground with its own sounds.
func _quiet() -> bool:
	return _rec != null and _rec.is_village


func small_ground() -> bool:
	return _rec != null and _rec.is_small


## The recorded "ooh" with nothing over it; at a small ground not while the last one is still going.
func _ooh_alone(gain: float) -> void:
	if _quiet():
		if not _rec.playing("applause"):
			_hear_applause(_rec.shot("applause", VILLAGE_CLAP * gain), VILLAGE_CLAP * gain)
		return
	if not (small_ground() and _rec.playing("oooh")):
		_rec.shot("oooh", gain)


## Goals the home side is behind by.
func _behind(score: Array) -> int:
	return int(score[1 - home_side]) - int(score[home_side]) if score.size() == 2 else 0


func _jeers(score: Array, in_play: bool) -> void:
	if _behind(score) < JEER_BY:
		_jeer_in = -1
		return
	if _jeer_in < 0:
		_jeer_in = int(1.5 * TICKS)   # just gone this far behind: once play restarts
	if not in_play:
		return
	_jeer_in -= 1
	if _jeer_in <= 0:
		_rec.shot("jeer", 0.7)
		_jeer_in = int(_rng.randf_range(JEER_GAP[0], JEER_GAP[1]) * TICKS)


## Applause: the stadium crowd's generator, else the sample once. number: which recorded clip
## (applause_1 after a save, a near miss or the post: the owner, 12 Dec, "great for shots on target or
## close shots or keeper saves"). The rest: any applause clip (applause_2 was "more of a booing",
## the owner: now boo_1, the fouls').
const SHOT_APPLAUSE := 1
const OTHER_APPLAUSE := 0

func _applause(volume: float, number := OTHER_APPLAUSE) -> void:
	if small_ground():
		return
	if _rec and _rec.has("applause"):
		_hear_applause(_rec.shot("applause", volume, OTHER_APPLAUSE if _new() else number), volume)   # with the new ones, all in turn (18 Dec)
		_noise.clap(volume * 0.5, 1.5, 3.5)
	elif _noise:
		_noise.clap(volume, 1.5, 3.5)
		_hear_applause(5.0, volume)
	else:
		_one_shot(_clap, "nearclap", RATE, volume)
		_hear_applause(3.0, volume)


## Stadium: a save or a near miss: the crowd's "oooh" (chant10, the original's own), the cheering
## up with it, then applause as it dies away.
func _oooh(volume: float) -> void:
	# Not the disks' chant10 (owner, 13 Dec: "don't use 13_chant10"): the recorded "oooh" and a
	# swell of cheering.
	if _rec and _rec.has("oooh"):
		_rec.shot("oooh", volume * 1.2)
	_noise.cheer(0.35 if _rec else volume * 0.6, 0.6, 2.0)
	_clap_after = int(0.9 * TICKS)
	_clap_amount = volume


## A cheer: the cheering sample once, on top of the bed (unless a chant or the horn is on).
func _cheer(volume: float) -> void:
	if small_ground():
		return
	if _rec and _rec.has("cheer"):
		_rec.shot("cheer", volume)
	if _noise:
		_noise.cheer(volume, 1.2, 3.0)
		return
	if _shout and not _shout.playing:
		_one_shot(_shout, "cheersv2", RATE * _rng.randf_range(0.97, 1.05), volume)


func _chant() -> void:
	_chant_in = _next_chant()
	if _rec and _singing > 0:
		return   # a song is still going
	if _shout and _shout.playing:
		return
	if small_ground():
		var sung: float = _rec.shot("chant", SMALL_CHANT)
		_singing = int(sung * TICKS)
		return
	_singing = int(5.0 * TICKS)
	if _style == "stadium":
		# Songs only (chant10 is the "oooh"), at the original's rate for them; louder with the swell.
		_singing = int(8.0 * TICKS)
		if _rec and _rec.has("chant") and (_rng.randf() < REC_SONGS):
			# The recorded songs instead of the disks' (one at a time; the drums stay off).
			var length: float = _rec.shot("chant", 0.45 + 0.35 * _level)
			if length > 0.0:
				_singing = int(length * TICKS)
				return
		_one_shot(_shout, SINGS[_rng.randi() % SINGS.size()], RATE * _rng.randf_range(0.98, 1.02), 0.4 + 0.3 * _level)
		if _rng.randf() < 0.4:
			_beats = 24
			_beat_in = 0
		return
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
	if state != _orig_state:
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
		_orig_state = state
	for k in _murmur.size():
		if int(_murmur_in[k]) >= 0:
			_murmur_in[k] = int(_murmur_in[k]) - 1
			if int(_murmur_in[k]) < 0 and bank.play_voice(_murmur[k], 21 + k):
				SoundBank.played["crowd:bongo3"] = SoundBank.played.get("crowd:bongo3", 0) + 1
	# Goals: the crowd drawn cheering (the roar itself is MatchFlow's).
	if _style == "original" and score.size() == 2 and (score[0] != _last_score[0] or score[1] != _last_score[1]):
		var home_scored: bool = score[home_side] != _last_score[home_side]
		_last_score = score.duplicate()
		joy[0 if home_scored else 1] = 1.0
	for e in events:
		if _noise:
			break   # stadium: tick() reacts (the "oooh" and applause, not the whistles)
		match String(e[0]):
			"save": _react(33, 34)
			"foul": _react(33, 34) if int(e[1]) != home_side else _react(33, -1)   # v2: the original's whistles at a foul
			"near_miss": _react(35, 36) if bool(e[1]) else _react(33, 34)
			_: pass
	_odd = not _odd
	if _started and _odd:
		# A random crowd sound now and then (on its own player; one at a time).
		# Not in the Stadium crowd: the effects loop their sample (chant7's 1.3 s for up to 6 s), which
		# was heard as the crowd on a loop (11 Dec recording); its generator does this job there.
		if in_play and _noise == null and _rng.randi() % 1800 < 30 and _ambient and not _ambient.on:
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
	if _style != "original":
		return   # stadium: the rest is tick()'s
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
	if bank == null or _pool.is_empty():   # no voices with Crowd sound off (21 Dec, the second long test)
		return
	for fx in [a, b]:
		if fx < 0:
			continue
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
	if _noise:
		_noise.pause(on or not _started)
	if _rec:
		_rec.pause(on or not _started)
	for p in [_shout, _drum, _clap]:
		if p:
			(p as AudioStreamPlayer).stream_paused = on
