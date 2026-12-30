extends RefCounted
## $183b6-$18524 goal-kick match root; keeper/formation bodies are separate.
const Motion = preload("res://scripts/original_ball_motion.gd")
var mode := "start"
var timer := 0
var kicking_team := 0
var active: Array = []
var callbacks: Array = []
var goal_kick_counts := Vector2i.ZERO
var team_states := Vector2i.ZERO
var kicker := -1
var kicker_counter := 0
var last_contact := -1
var flag_18f0 := 1
var foul_busy := 1
var cached_audio_mode := -1
var default_audio_mode := 2
var audio_enabled := false
var audio_requests: Array = []
var roster_requests: Array = []

func step(counter: int, contact: int) -> void:
	kicker_counter = counter
	last_contact = contact
	audio_requests.clear()
	roster_requests.clear()
	if mode=="start":
		assert(active.size()==22)
		callbacks.resize(22)
		callbacks.fill(0)
		roster_requests = [0x1e8ae,0x18c7e]
		team_states[kicking_team] = 3
		team_states[1-kicking_team] = 4
		goal_kick_counts[kicking_team] = Motion.signed_word(goal_kick_counts[kicking_team]+1)
		kicker = kicking_team*11
		kicker_counter = 0
		for index in range(22):
			if not bool(active[index]): continue
			callbacks[index] = 0x1a1b0 if index==kicker else 0x1a31e if index%11==0 else 0x2355a
		timer = 50
		mode = "wait"
		return
	if mode=="wait":
		timer -= 1
		if timer>0: return
		if cached_audio_mode<0: cached_audio_mode = default_audio_mode
		if audio_enabled: audio_requests.append(1)
		flag_18f0 = 0
		mode = "kick_wait"
	if mode=="kick_wait":
		if kicker_counter!=0: mode = "kick_return"
		return
	if mode=="kick_return":
		team_states = Vector2i.ZERO
		foul_busy = 0
		timer = 50
		mode = "contact_wait"
	if mode=="contact_wait":
		if last_contact==kicker:
			timer = Motion.signed_word(timer-1)
			if timer>0: return
		audio_requests.append(cached_audio_mode)
		cached_audio_mode = -1
		mode = "normal_entry"
