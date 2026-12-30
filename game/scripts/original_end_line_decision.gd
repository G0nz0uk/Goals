extends RefCounted
## $175ea-$176c0: end-line shot credit/audio and corner/goal-kick selection.
## Entry preamble, restart bodies and actor motion are separate.
const Motion = preload("res://scripts/original_ball_motion.gd")

static func decide(state: Dictionary) -> Dictionary:
	var result := {"route":"goal_kick","restart_team":int(state.last_team),"sounds":[],"credited":false,"shot_count":int(state.shot_count)}
	if int(state.exit_x)>372 and int(state.exit_x)<540 and int(state.height)<56:
		var x := Motion.signed_word(int(state.shot_x)-456)
		var y := int(state.shot_y)
		if y>696: y = Motion.signed_word(y-1392)
		var squared := Motion.signed_long(x*x+y*y)
		result.sounds = [[2,35],[3,36]] if squared<20736 else [[2,33],[3,34]]
		if (int(state.action_side)==0 and int(state.exit_y)>1392) or (int(state.action_side)!=0 and int(state.exit_y)<1392):
			result.credited = true
			result.shot_count = Motion.signed_word(int(state.shot_count)+1)
	if bool(state.demo): result.restart_team = 1-int(state.last_team)
	var side := int(state.team_sides[int(result.restart_team)])
	if (side==0 and int(state.exit_y)>696) or (side!=0 and int(state.exit_y)<=696): result.route = "corner"
	return result
