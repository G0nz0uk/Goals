extends RefCounted
## $1c876-$1ca74 touchline match coroutine; roster/presentation and actors external.
const Motion = preload("res://scripts/original_ball_motion.gd")
var mode := "start"
var timer := 0
var active: Array = []
var callbacks: Array = []
var team_states := Vector2i.ZERO
var owners := [-1,-1]
var last_team := 0
var throwing_team := -1
var thrower := -1
var selected_roles := Vector2i(1,1)
var throw_counts := Vector2i.ZERO
var last_contact := -1
var control_counter := 0
var demo := false
var flag_18f0 := 0
var flag_2d6 := 1
var foul_busy := 1
var cached_audio_mode := -1
var default_audio_mode := 2
var current_audio_mode := 3
var audio_enabled := false
var camera_enabled := false
var audio_requests: Array = []
var camera_requests: Array = []
var roster_requests: Array = []
var sounds: Array = []

func _finish() -> void:
	audio_requests.append(cached_audio_mode)
	cached_audio_mode = -1
	if camera_enabled: camera_requests.append(-1)
	mode = "normal_entry"

func step(counter: int, ball_status: int, contact: int) -> void:
	control_counter = counter
	last_contact = contact
	sounds.clear()
	audio_requests.clear()
	camera_requests.clear()
	roster_requests.clear()
	if mode == "start":
		assert(active.size()==22)
		callbacks.resize(22)
		callbacks.fill(0)
		sounds.append([3,6])
		team_states = Vector2i(58,58)
		for i in range(22):
			if i%11!=0 and bool(active[i]): callbacks[i] = 0x23560 # A5-$7cb0
		flag_18f0 = 1
		timer = 50
		mode = "wait"
		return
	if mode == "wait":
		timer -= 1
		if timer>0: return
		roster_requests = [0x1e8ae,0x18c7e]
		if cached_audio_mode<0: cached_audio_mode = default_audio_mode
		if audio_enabled: audio_requests.append(1)
		if camera_enabled: camera_requests.append(0)
		flag_2d6 = 0
		owners = [-1,-1]
		throwing_team = 0 if demo else last_team
		thrower = throwing_team*11+selected_roles[throwing_team]
		throw_counts[throwing_team] = Motion.signed_word(throw_counts[throwing_team]+1)
		team_states[throwing_team] = 50
		team_states[1-throwing_team] = 51
		for side in range(2):
			var keeper := side*11
			if bool(active[keeper]): callbacks[keeper] = 0x1a31e
			for role in range(1,11):
				var index := side*11+role
				if not bool(active[index]): continue
				callbacks[index] = 0x1c766 if side!=throwing_team else 0x1c696
				if index==thrower:
					callbacks[index] = 0x1c3f6
					control_counter = 0
					owners[side] = index
					last_contact = index
		mode = "ready"
	if mode == "ready":
		if control_counter<1: return
		mode = "ready_done"
		return
	if mode == "ready_done":
		flag_18f0 = 0
		mode = "released"
	if mode == "released":
		if control_counter!=2 or ball_status!=0: return
		team_states = Vector2i.ZERO
		foul_busy = 0
		timer = 50
		mode = "contact_wait"
	if mode == "contact_wait":
		timer = Motion.signed_word(timer-1)
		if timer!=0 and last_contact==thrower: return
		_finish()
