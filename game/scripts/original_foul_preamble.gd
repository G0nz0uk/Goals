class_name OriginalFoulPreamble
extends RefCounted
## $1854e-$185dc: accepted-foul clock/ownership/control setup and two waits.
## Team action reset, discipline and restart follow this stage in the match loop.
var mode := "start"
var timer := 0
var clock_value := 0
var elapsed_counter := 0
var saved_clock := 0
var saved_elapsed := 0
var victim_control := 0
var team_states := Vector2i.ZERO
var owners := [true,true]
var focus_victim := false
var sounds := 0

func step() -> void:
	if mode == "start":
		owners = [false,false]
		saved_clock = clock_value
		clock_value = -4320000 # $ffbe1500, original suspended-clock sentinel.
		saved_elapsed = elapsed_counter
		focus_victim = true
		victim_control = 1
		team_states = Vector2i(57,57)
		mode = "first_wait"
		timer = 12
	elif mode == "first_return":
		sounds += 1
		mode = "second_wait"
		timer = 12
	elif mode == "second_return":
		mode = "reset_teams"
		return
	if mode in ["first_wait","second_wait"]:
		timer -= 1
		if timer <= 0: mode = "first_return" if mode == "first_wait" else "second_return"
