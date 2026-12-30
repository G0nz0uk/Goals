class_name OriginalKickoffEvent
extends RefCounted
## $17d2e-$17e14 kickoff handover through normal-match root entry.
## Kicker callback $132ca and ordinary match root execute separately.
var mode := "start"
var team_states := Vector2i(5,6)
var nearest_roles := Vector2i(1,1)
var callbacks: Array = []
var clock_enabled := 1
var control_counter := 0
var kicking_team := -1
var sounds: Array = []

func step(counter_input: int, last_contact_present: bool) -> void:
	sounds.clear()
	control_counter = counter_input
	if mode == "start":
		sounds.append([3,7])
		clock_enabled = 0
		kicking_team = 0 if team_states.x==5 else 1
		control_counter = 0
		callbacks.resize(22)
		callbacks.fill(0)
		callbacks[kicking_team*11+nearest_roles[kicking_team]] = 0x2357e
		mode = "wait_kick"
	elif mode == "wait_kick":
		if counter_input!=0: mode = "kick_return"
	elif mode == "kick_return":
		clock_enabled = 1
		if kicking_team==0:
			team_states = Vector2i.ZERO
			mode = "normal_root"
		else:
			team_states.y = 0
			mode = "contact_return" if last_contact_present else "wait_contact"
	elif mode == "wait_contact":
		if last_contact_present: mode = "contact_return"
	elif mode == "contact_return":
		team_states.x = 0
		mode = "normal_root"
