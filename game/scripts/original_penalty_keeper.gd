class_name OriginalPenaltyKeeper
extends RefCounted
## $19202-$19340 penalty-keeper entry through save-handler selection.
## Controller handover and selected save callbacks are supplied by match integration.
const Motion = preload("res://scripts/original_ball_motion.gd")
var mode := "start"
var timer := 0
var lateral := 0
var desired_direction := 0
var controller_charge := 0
var route := ""

func step(side: int, controlled: bool, direction: int, fire: bool, team_state: int, kick_delta: int) -> void:
	if mode == "start":
		if controlled:
			timer = 25
			mode = "wait_input"
		else:
			timer = 50
			if Motion.signed_word(team_state) == 0: timer -= 1
			mode = "normal"
			route = "projection" if Motion.signed_word(kick_delta) >= 4 else "normal"
			return
	if mode == "wait_input":
		if Motion.signed_word(direction) < 0 and not fire:
			timer = Motion.signed_word(timer-1)
			if timer > 0: return
		# Original pushes a one-update delay and consumes it immediately;
		# it reads the direction on the FOLLOWING update.
		mode = "select"
		return
	if mode != "select": return
	controller_charge = 20000
	lateral = 0
	var joy := Motion.signed_word(direction)
	if joy < 0 or joy == 4: route = "low"
	elif joy == 0: route = "high_standing"
	else:
		lateral = 196608 if joy <= 4 else -196608
		desired_direction = (3 if side==0 else 1) if lateral > 0 else (5 if side==0 else 7)
		route = "high_diving" if ((joy+1)&7) < 3 else "low_diving"
	mode = "selected"
