extends RefCounted
## $176c0-$17946 corner match coroutine. Actor completion/roster external.
const Motion = preload("res://scripts/original_ball_motion.gd")
var mode := "start"
var timer := 0
var next_mode := ""
var kicking_team := 0
var selected_roles := Vector2i(1,1)
var active: Array = []
var callbacks: Array = []
var corner_counts := Vector2i.ZERO
var team_states := Vector2i.ZERO
var owners := [-1,-1]
var kicker := -1
var kicker_counter := 0
var last_contact := -1
var exit_position := Vector2i.ZERO
var ball: OriginalBallMotion
var flag_18f0 := 1
var foul_busy := 1
var cached_audio_mode := -1
var default_audio_mode := 2
var audio_enabled := false
var camera_enabled := false
var sounds: Array = []
var audio_requests: Array = []
var camera_requests: Array = []
var roster_requests: Array = []

func _wait(count: int, after: String) -> void:
	timer = count
	next_mode = after
	mode = "wait"

func step(moved_count: int, counter: int, contact: int) -> void:
	kicker_counter = counter
	last_contact = contact
	sounds.clear()
	audio_requests.clear()
	camera_requests.clear()
	roster_requests.clear()
	if mode=="wait":
		timer -= 1
		if timer>0: return
		mode = next_mode
	if mode=="start":
		assert(active.size()==22 and ball!=null)
		callbacks.resize(22)
		callbacks.fill(0)
		sounds.append([3,6])
		_wait(50,"setup")
		return
	if mode=="setup":
		roster_requests = [0x1e8ae,0x18c7e]
		corner_counts[kicking_team] = Motion.signed_word(corner_counts[kicking_team]+1)
		owners = [-1,-1]
		team_states[kicking_team] = 1
		team_states[1-kicking_team] = 2
		for index in range(22):
			if not bool(active[index]): continue
			callbacks[index] = 0x1a31e if index%11==0 else 0x1cbde if (0 if index<11 else 1)==kicking_team else 0x1cc00
		_wait(50,"settle")
		return
	if mode=="settle": mode = "moved_wait"
	if mode=="moved_wait":
		if moved_count==0: mode = "settled_return"
		return
	if mode=="settled_return":
		flag_18f0 = 0
		if cached_audio_mode<0: cached_audio_mode = default_audio_mode
		if audio_enabled: audio_requests.append(1)
		if camera_enabled: camera_requests.append(0)
		ball.position_fixed = Vector2i(((4 if exit_position.x<=456 else 908)<<16)|(ball.position_fixed.x&65535),((4 if exit_position.y<=696 else 1388)<<16)|(ball.position_fixed.y&65535))
		ball.height_fixed = 0
		ball.velocity_fixed = Vector2i.ZERO
		ball.vertical_velocity_fixed = 0
		_wait(5,"select")
		return
	if mode=="select":
		kicker = kicking_team*11+selected_roles[kicking_team]
		kicker_counter = 0
		if bool(active[kicker]): callbacks[kicker] = 0x1ca78
		mode = "kick_wait"
	if mode=="kick_wait":
		if kicker_counter!=0: mode = "kick_return"
		return
	if mode=="kick_return":
		team_states[kicking_team] = 7
		team_states[1-kicking_team] = 8
		_wait(5,"flight")
		return
	if mode=="flight":
		foul_busy = 0
		if last_contact==kicker and ((ball.vertical_velocity_fixed>>16)>=0 or (ball.height_fixed>>16)>=64): return
		team_states = Vector2i.ZERO
		audio_requests.append(cached_audio_mode)
		cached_audio_mode = -1
		if camera_enabled: camera_requests.append(-1)
		mode = "normal_entry"
