extends RefCounted
## $1820a-$18368 keeper-catch match root. Keeper actions remain external.
var mode := "start"
var team := 0
var active: Array = []
var callbacks: Array = []
var owners := [-1,-1]
var team_states := Vector2i(58,58)
var counter := 0
var delay := 0
var timer := 0
var cached_audio := -1
var default_audio := 2
var default_tail := 0
var camera_word := 0
var audio_enabled := false
var audio_requests: Array = []
var foul_busy := 1

func step(keeper_counter: int, contact: int) -> void:
	counter = keeper_counter
	audio_requests.clear()
	if mode=="start":
		owners = [-1,-1]
		team_states[team] = 3
		team_states[1-team] = 4
		callbacks.resize(22)
		callbacks.fill(0)
		for index in range(22):
			if index%11!=0 and bool(active[index]): callbacks[index] = 0x2355a
		counter = 0
		mode = "wait_control"
		return
	if mode=="wait_control":
		if counter!=0: mode = "delay_entry"
		return
	if mode=="delay_entry":
		delay = 4
		mode = "delay"
	if mode=="delay":
		delay = OriginalBallMotion.signed_word(delay-1)
		if delay<=0: mode = "audio"
		return
	if mode=="audio":
		if counter>0:
			if cached_audio<0: cached_audio = default_audio
			if audio_enabled: audio_requests.append(1)
		else:
			# Source MOVE.L copies BOTH adjacent words, including camera flag.
			cached_audio = default_audio
			camera_word = default_tail
		mode = "wait_release"
	if mode=="wait_release":
		if counter==2: mode = "release_entry"
		return
	if mode=="release_entry":
		team_states = Vector2i.ZERO
		foul_busy = 0
		timer = 50
		mode = "contact_wait"
	if mode=="contact_wait":
		if contact==team*11:
			timer = OriginalBallMotion.signed_word(timer-1)
			if timer>0: return
		audio_requests.append(cached_audio)
		cached_audio = -1
		mode = "normal_entry"
