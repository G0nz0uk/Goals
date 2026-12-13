extends RefCounted
## v2: slide tackles by the computer's outfield players, from v1's ported kernels.
## v1's team adapter (outfield_team.gd) already runs the original off-ball choice ($1a7ae,
## OriginalOffBall.choose) and returns its "aerial_kick" route as a deferred request without
## acting on it. Here that request starts the original aerial action ($1b3d6,
## OriginalAerialAction): x3 entry speed, contact with the human player on the ball (he falls
## and loses it; head-on is a foul request), the $1b5fa decay and the $126bc slide animation.
## The referee ($180aa) uses the match threshold shared with the human side's slides
## (v2_slide.gd). While a player slides, the team adapter's own update of him is undone and the
## slide moves him instead (v2 joining, not original code). Off unless the match view sets
## `enabled`, so v1's lab behaviour is unchanged.

const AerialAction = preload("res://scripts/original_aerial_action.gd")
const Referee = preload("res://scripts/original_referee.gd")

var enabled := false
## v2 (7 Dec, computer v computer had no fouls): the side whose players slide. 1 the opponents
## (the original's computer side); 0 the home side when the computer plays it too
## (GoalSimulation.v2_home_slide), tackling the opponents' man on the ball.
var team_side := 1
var slides := {}
var started := 0          # slides begun (tests, MatchRunner)          # opponent actor index (0-based) -> OriginalAerialAction
var _saved := {}
var _sim


func _team(sim):   # OutfieldTeam (untyped: the class refers back to this script)
	return sim.opponents if team_side == 1 else sim.home_cpu


func active(index: int) -> bool:
	return slides.has(index)


func anchor(index: int) -> Vector2:
	return Vector2(slides[index].anchor)


## Before the team update: remember where each sliding player is, and keep the team's
## dispatcher off him (an unknown mode makes OriginalOutfieldActor.tick_action return at once).
func before(sim) -> void:
	_saved.clear()
	if not enabled:
		return
	for i in slides:
		var actor: OriginalOutfieldActor = _team(sim).actors[i]
		var m: OriginalLocomotion = actor.movement
		_saved[i] = [m.fixed_position, m.speed_fixed, m.direction, m.phase, m.pose]
		actor.mode = "v2_slide"


## After the team update: undo its move of sliding players, start new slides the original
## choice asked for, then run one update of every slide.
func after(sim) -> void:
	if not enabled:
		return
	_sim = sim
	for i in _saved:
		var m: OriginalLocomotion = _team(sim).actors[i].movement
		var s: Array = _saved[i]
		m.fixed_position = s[0]
		m.speed_fixed = s[1]
		m.direction = s[2]
		m.phase = s[3]
		m.pose = s[4]
	for request in _team(sim).deferred:
		var i := int(request.player) - 1
		var actor: OriginalOutfieldActor = _team(sim).actors[i]
		if request.kind != "aerial_kick" or slides.has(i) or actor.action_state() != 0:
			continue
		var aerial := AerialAction.new()
		aerial.begin(actor.movement)
		slides[i] = aerial
		started += 1
		actor.mode = "v2_slide"
		return_owner(sim, i)
	for i in slides.keys():
		if not _saved.has(i):
			continue  # started this update: the team already moved him
		_step(sim, i)


func return_owner(sim, i: int) -> void:
	if _team(sim).owner == i + 1:
		_team(sim).owner = -1


func _step(sim, i: int) -> void:
	var actor: OriginalOutfieldActor = _team(sim).actors[i]
	var aerial: OriginalAerialAction = slides[i]
	var m: OriginalLocomotion = actor.movement
	var ball := Vector2i(sim.ball_motion.position_fixed.x >> 16, sim.ball_motion.position_fixed.y >> 16)
	var enemy := {"owner": false}
	var victim := -1
	var victim_actor: OriginalOutfieldActor = null
	var victim_cooldown := 0
	if team_side == 1 and sim.has_ball and not sim.practice_mode:
		victim = sim.controlled_index
		victim_actor = sim.player_actors[victim]
		victim_cooldown = sim.contact_cooldown
	elif team_side == 1 and sim.home_cpu != null and sim.home_cpu.owner > 0 and not sim.practice_mode:
		victim = sim.home_cpu.owner - 1   # computer v computer: the home side's man on the ball
		victim_actor = sim.player_actors[victim]
		victim_cooldown = int(sim.player_contact_cooldowns[victim])
	elif team_side == 0 and sim.opponents.owner > 0:
		victim = sim.opponents.owner - 1
		victim_actor = sim.opponents.actors[victim]
		victim_cooldown = victim_actor.cooldown
	if victim >= 0:
		var pm: OriginalLocomotion = victim_actor.movement
		var at := Vector2i(pm.fixed_position.x >> 16, pm.fixed_position.y >> 16)
		enemy = {"owner": true, "position": at, "direction": pm.direction,
			"action_state": victim_actor.action_state(), "cooldown": victim_cooldown,
			"distance_squared": (at - ball).length_squared()}
	var here := Vector2i(m.fixed_position.x >> 16, m.fixed_position.y >> 16)
	var skills: Array = sim.opponents.sample.shooting_skills if team_side == 1 else sim.shooting_skills
	var context := {"distance_squared": (here - ball).length_squared(), "skill": int(skills[i + 1]),
		"clock": sim.frame, "controlled": false, "collision_enabled": 1, "referee_busy": sim.v2_slide.referee_busy}
	aerial.cooldown = actor.cooldown
	aerial.referee_callback = func() -> void: _notice_foul(i, victim, aerial)
	aerial.step(sim.ball_motion, m, sim.aftertouch, context, enemy)
	actor.cooldown = aerial.cooldown
	if victim >= 0:
		if team_side == 1:
			if sim.home_cpu == null:
				sim.contact_cooldown = int(enemy.cooldown)
			sim.player_contact_cooldowns[victim] = int(enemy.cooldown)
		else:
			victim_actor.cooldown = int(enemy.cooldown)
		if "fall" in aerial.events:
			victim_actor.interrupt("fall")
			sim.v2_events.append("fall:%d" % team_side)   # v2 (andre, 13 Dec): the cry and the crowd as he goes down
		if not enemy.owner:
			if team_side == 0:
				victim_actor.owner = -1
				sim.opponents.owner = -1
			elif sim.home_cpu != null:
				sim._home_loses_ball()
			else:
				sim.has_ball = false
				sim.trapped = false
	if "contact" in aerial.events:
		sim.last_touch_side = 0 if team_side == 1 else 1   # 1: the home side touched last
	if "strike" in aerial.events:
		sim.last_kick_frame = sim.frame
	if aerial.active:
		aerial.animate(m)
	else:
		slides.erase(i)
		actor.mode = "normal"
		actor.requested_speed = 0
		actor.desired_direction = m.direction


## $180aa with the match threshold: an accepted foul goes to MatchFlow as for the human side.
func _notice_foul(i: int, victim: int, aerial: OriginalAerialAction) -> void:
	var decision := Referee.notice_foul(_sim.v2_slide.referee_busy, _sim.v2_slide.referee_threshold, _sim.shooting)
	_sim.v2_slide.referee_busy = int(decision.busy)
	if decision.accepted:
		_sim.v2_slide.foul = {"fouler_side": team_side, "fouler": i + 1, "victim": victim + 1, "position": aerial.foul_position, "direction": aerial.foul_direction}
		_sim.v2_events.append("foul")


## Set pieces and kick-offs: any slide in progress stops.
func clear(sim) -> void:
	var team = _team(sim)
	for i in slides:
		if team != null and i < team.actors.size():
			team.actors[i].mode = "normal"
	slides.clear()
	_saved.clear()
