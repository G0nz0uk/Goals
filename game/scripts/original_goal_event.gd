class_name OriginalGoalEvent
extends RefCounted
## $18ec0-$191ac goal celebration/credit/centre reset through kickoff entry.
## Actor callbacks and pending lineup/substitution processing remain external.
const Motion = preload("res://scripts/original_ball_motion.gd")
var mode := "start"
var timer := 0
var next_mode := ""
var goal_status := 3
var team_sides := Vector2i(0,1)
var scores := Vector2i.ZERO
var team_goal_counts := Vector2i.ZERO
var team_states := Vector2i.ZERO
var owners := [true,true]
var demo := false
var scoring_team := -1
var action_player := -1
var active: Array = []
var callbacks: Array = []
var actor_goals: Array = []
var goal_credits: Dictionary = {}
var ball: OriginalBallMotion
var focus_ball := true
var focus_player := -1
var sounds: Array = []
var replay_mode := 2
var replay_request := -1
var foul_busy := 1
var lineup_pending := false

func _wait(count: int, after: String) -> void:
	timer = count-1
	next_mode = after
	mode = "wait" if timer>0 else after

func step(moved_count: int) -> void:
	sounds.clear()
	replay_request = -1
	if mode == "start":
		assert(active.size()==22 and actor_goals.size()==22)
		owners = [false,false]
		sounds.append([2,0])
		var credited_team := 0 if (goal_status==3 and team_sides.x!=0) or (goal_status!=3 and team_sides.x==0) else 1
		scores[credited_team] = Motion.signed_word(scores[credited_team]+1)
		team_goal_counts[credited_team] = Motion.signed_word(team_goal_counts[credited_team]+1)
		if demo: team_states = Vector2i(5,6)
		else:
			scoring_team = credited_team
			team_states[credited_team] = 6
			team_states[1-credited_team] = 5
		callbacks.resize(22)
		callbacks.fill(0)
		for index in range(22):
			if active[index]: callbacks[index] = 0x1a31e if index%11==0 else 0x2355a
		if not demo and action_player>=0 and (0 if action_player<11 else 1)==scoring_team: callbacks[action_player] = 0x23578
		_wait(6,"cheer")
	elif mode == "wait":
		timer -= 1
		if timer<=0: mode = next_mode
	elif mode == "cheer":
		sounds.append([3,1])
		_wait(100,"credit")
	elif mode == "credit":
		if action_player>=0:
			assert(scoring_team>=0,"Demo action-player credit needs an explicit scoring-team snapshot")
			focus_ball = false
			focus_player = action_player
			actor_goals[action_player] = Motion.signed_word(int(actor_goals[action_player])+1)
			var role := action_player%11
			if (0 if action_player<11 else 1)!=scoring_team: role += 20
			var key := "%d:%d" % [scoring_team,role]
			goal_credits[key] = Motion.signed_word(int(goal_credits.get(key,0))+1)
		_wait(100,"replay")
	elif mode == "replay":
		if replay_mode!=2: replay_request = 114 if replay_mode==0 else 13
		_wait(50,"centre")
	elif mode == "centre":
		ball.position_fixed = Vector2i(456,696)*65536
		ball.height_fixed = 32<<16
		ball.velocity_fixed = Vector2i.ZERO
		ball.vertical_velocity_fixed = 0
		ball.wind_fixed = Vector2i.ZERO
		focus_ball = true
		focus_player = -1
		goal_status = 0
		mode = "wait_settled" if moved_count!=0 else "settled_return"
	elif mode == "wait_settled":
		if moved_count==0: mode = "settled_return"
	elif mode == "settled_return":
		if lineup_pending: mode = "lineup_pending"
		else: _wait(100,"kickoff_return")
	elif mode == "kickoff_return":
		foul_busy = 0
		mode = "kickoff"
