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
## 13 Dec (owner, playing as Spain: every foul on his players named his keeper): the man each
## slide reached (0-based), kept for the referee, who may only blow updates later, when the
## victim has lost the ball and the slide no longer has one (it then gave slot 0, the keeper).
var _victims := {}
const BallControl = preload("res://scripts/original_ball_control.gd")
var _sim
var hit := 0            # who touched the ball last with a slide (match slot), and when (MatchFlow._track_toucher)
var hit_frame := -9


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
	_rough_slides(sim)
	for i in slides.keys():
		if not _saved.has(i):
			continue  # started this update: the team already moved him
		_step(sim, i)


## v2 (OutfieldTeam.rough_on): besides the original's own slides, a tired player (his tired_errors,
## MatchFlow.tired_effects) or one in a side that goes in hard when ROUGH_BEHIND goals down may
## slide in at the man on the ball when he is within ROUGH_REACH px: ROUGH_TIRED and ROUGH_LOSING
## in 10000 an update (v2's figures, unverified). Late, from further off: more of them are fouls.
const ROUGH_REACH := 28
const ROUGH_TIRED := 40
const ROUGH_LOSING := 45
const ROUGH_BEHIND := 3
const ROUGH_DERBY := [0, 45, 110]   # v2 (owner, 18 Dec), by OutfieldTeam.derby: both sides, however the match stands
func _rough_slides(sim) -> void:
	var team = _team(sim)
	if team == null or not (team.rough_on or int(team.derby) > 0):
		return
	var target: OriginalLocomotion = null
	if team_side == 1:
		if sim.has_ball and not sim.practice_mode and sim.controlled_index >= 0:
			target = sim.players[sim.controlled_index]
		elif sim.home_cpu != null and sim.home_cpu.owner > 0:
			target = sim.players[sim.home_cpu.owner - 1]
	elif sim.opponents.owner > 0:
		target = sim.opponents.actors[sim.opponents.owner - 1].movement
	if target == null:
		return
	var at := Vector2i(target.fixed_position.x >> 16, target.fixed_position.y >> 16)
	var losing := ROUGH_LOSING if team.rough_on and team.rough and int(team.behind) >= ROUGH_BEHIND else 0
	for i in team.actors.size():
		if slides.has(i):
			continue
		var actor: OriginalOutfieldActor = team.actors[i]
		if actor.action_state() != 0 or team.owner == i + 1:
			continue
		var m: OriginalLocomotion = actor.movement
		var here := Vector2i(m.fixed_position.x >> 16, m.fixed_position.y >> 16)
		if (at - here).length_squared() > ROUGH_REACH * ROUGH_REACH or here.x < -1000:
			continue
		var tired: int = int(team.tired_errors[i + 1]) if i + 1 < team.tired_errors.size() else 0
		var chance: int = losing + (roundi(ROUGH_TIRED * clampf(tired / 14.0, 0.0, 1.0)) if team.rough_on else 0) + int(ROUGH_DERBY[int(team.derby)])
		if chance <= 0 or posmod(hash(["rough", sim.frame, team_side, i]), 10000) >= chance:
			continue
		m.direction = BallControl.direction_sector(at - here)
		var aerial := AerialAction.new()
		aerial.begin(m)
		slides[i] = aerial
		started += 1
		actor.mode = "v2_slide"
		return_owner(sim, i)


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
	if victim >= 0:
		_victims[i] = victim
	aerial.referee_callback = func() -> void: _notice_foul(i, victim if victim >= 0 else int(_victims.get(i, -1)), aerial)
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
			sim.v2_events.append("fall:%d" % team_side)   # v2 (owner, 13 Dec): the cry and the crowd as he goes down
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
		hit = i + 1
		hit_frame = sim.frame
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
		if victim < 0:
			victim = _nearest_victim(aerial.foul_position)
		_sim.v2_slide.foul = {"fouler_side": team_side, "fouler": i + 1, "victim": victim + 1, "position": aerial.foul_position, "direction": aerial.foul_direction}
		_sim.v2_events.append("foul")


## The other side's outfield player (0-based) nearest the foul, for a foul with no victim known.
func _nearest_victim(at: Vector2i) -> int:
	var movers: Array = []
	if team_side == 1:
		movers = _sim.players
	else:
		movers = _sim.opponents.actors.map(func(a): return a.movement)
	var best := 0
	var best_d := 1 << 30
	for k in movers.size():
		var p: OriginalLocomotion = movers[k]
		var d := (Vector2i(p.fixed_position.x >> 16, p.fixed_position.y >> 16) - at).length_squared()
		if d < best_d:
			best_d = d
			best = k
	return best


## Set pieces and kick-offs: any slide in progress stops.
func clear(sim) -> void:
	_victims.clear()
	var team = _team(sim)
	for i in slides:
		if team != null and i < team.actors.size():
			team.actors[i].mode = "normal"
	slides.clear()
	_saved.clear()
