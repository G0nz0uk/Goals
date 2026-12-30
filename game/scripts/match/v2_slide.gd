extends RefCounted
## v2: slide tackles for the controlled player in live play, built from v1's ported kernels.
## v1's lab simulation (simulation.gd) has no slide; this joins the original pieces:
##  - $1a6f2 controller decision (OriginalControlledFree.choose): with fire up, a press held
##    under 10 updates and released under 5 updates ago starts the aerial kick when the ball
##    is below height 12, a header at 12 or more ($1b626, OriginalHeader through the player's
##    OriginalOutfieldActor); with fire up, the stick reversed against the remembered direction
##    and the ball 12+ high within 84 px, the overhead (bicycle) kick ($1b73e,
##    OriginalOverheadAction). The remembered direction is the controller update's ($b094): a
##    direction held 3+ updates, forgotten 4+ updates after the stick stops being steady.
##    (Owner, 26 Nov: no headers or bicycle kicks; only the slide had been joined up.)
##  - $1b3d6-$1b624 aerial action (OriginalAerialAction): tackle contact with the opponent on
##    the ball, ball contact/strike, referee request on a foul; then the $1b5fa decay and
##    $126bc slide animation/translation (OriginalAerialMotion).
##  - $180aa referee notice (OriginalReferee.notice_foul) with the match referee's threshold.
## Accepted fouls are handed to MatchFlow (v2's simplified free kick / penalty); the
## original's $1854e foul sequence, cards and injuries are not run yet (see NOTES.md).
## Off unless the match view sets `enabled`, so v1's lab behaviour is unchanged.

const ControlledFree = preload("res://scripts/original_controlled_free.gd")
const AerialAction = preload("res://scripts/original_aerial_action.gd")
const Referee = preload("res://scripts/original_referee.gd")
const OverheadAction = preload("res://scripts/original_overhead_action.gd")
const BicycleKick = preload("res://scripts/match/v2_bicycle_kick.gd")

var enabled := false
var aerial := AerialAction.new()
var movement: OriginalLocomotion       # the sliding player
var handled := false                   # this update's movement was the slide's
var referee_threshold := 85            # A5-$4b0; v1's captured value until a referee is chosen
var referee_busy := 0                  # set by an accepted foul until the restart
var foul: Dictionary = {}              # last accepted foul: fouler, victim (slots), position
var _controller := {"mode": 1, "held_ticks": 20000, "released_ticks": 20000, "fire_word": 0,
	"direction": -1, "remembered_direction": -1}
var _victim := -1
var overhead := OverheadAction.new()
var bicycle := BicycleKick.new()           # v2 option match/bicycle_button; does nothing while its `on` is false
var _header_actor: OriginalOutfieldActor   # the player's actor while he heads the ball
var touched := false                       # a header or overhead struck the ball this update
var _last_joy := -1
var _same_joy := 0
var _since_steady := 0
var _sim


func active() -> bool:
	return aerial.active or overhead.mode != "normal" or (_header_actor != null and _header_actor.header.active)


## Sprite anchor of the action the player is in (the header's comes from his actor).
func anchor() -> Vector2:
	return Vector2(overhead.anchor) if overhead.mode != "normal" else Vector2(aerial.anchor)


## Called once per update before the controlled player moves. Returns true when the slide
## owns this update (the caller treats the player as interrupted: no trap, shot or pass).
func update(sim, fire: bool, was_fire: bool, interrupted: bool, joy := -1) -> bool:
	handled = false
	touched = false
	if not enabled:
		return false
	_sim = sim
	bicycle.press()
	if not aerial.referee_callback.is_valid():
		aerial.referee_callback = _notice_foul
	# $b08c controller clock: held and released durations of the fire button.
	if fire:
		_controller.held_ticks = 1 if not was_fire else mini(int(_controller.held_ticks) + 1, 20000)
		_controller.released_ticks = 0
		if _used_press:
			_controller.held_ticks = 20000   # the kick-off's press, until it is let go
	else:
		_controller.released_ticks = mini(int(_controller.released_ticks) + 1, 20000)
		if _used_press and int(_controller.released_ticks) > 5:
			_used_press = false
	_controller.fire_word = 1 if fire else 0
	_controller.direction = joy
	if joy == _last_joy:
		_same_joy += 1
		if _same_joy > 2:
			_controller.remembered_direction = joy
			_since_steady = 0
		else:
			_forget_later()
	else:
		_last_joy = joy
		_same_joy = 0
		_forget_later()
	# A press used on the ball (trap, pass, shot) can't also start a slide once the ball has
	# gone. Unverified: assumed to match the owner route consuming the press.
	if sim.has_ball or sim.trapped or sim.through_coming():   # (or his own through ball on its way to him)
		_controller.held_ticks = 20000
	if not active() and not interrupted and sim.controlled_index != sim.v2_barred_index() and not sim.has_ball and not sim.trapped and sim.raised_contact_timer == 0:
		if sim.v2_tap_buffer_on and not fire and int(_controller.held_ticks) < 10 and not sim.opposition_keeper_holds() and sim._v2_ball_coming():
			_controller.held_ticks = 20000   # his first-time kick (GoalSimulation.first_time_ball), no slide
		var choice := ControlledFree.choose({"height": sim.ball_motion.height_fixed >> 16,
			"distance_squared": sim.integer_ball_distance_squared(), "direction": sim.movement.direction,
			"desired_direction": sim.movement.direction}, _controller)
		_controller = choice.controller
		match choice.route:
			"aerial_kick":
				movement = sim.movement
				aerial.begin(movement)
			"header":
				movement = sim.movement
				_header_actor = sim.player_actors[sim.controlled_index]
				_header_actor.begin_header()
			"overhead":
				movement = sim.movement
				movement.direction = int(choice.actor.direction)
				overhead.begin(movement)
			_:
				if bicycle.on and bicycle.jump(sim, joy):
					movement = sim.movement
					overhead.begin(movement)
	if not active():
		return false
	if movement != sim.movement:
		# Control moved to another player: the action finishes on its own.
		_step_action(sim, false)
		return false
	_step_action(sim, true)
	handled = true
	return true


## A press used for something else (the kick-off kick): its release doesn't start a slide, as a
## press used on the ball doesn't (held_ticks past the tap's limit).
func consume_press() -> void:
	_controller.held_ticks = 20000
	_used_press = true

var _used_press := false


func _forget_later() -> void:
	_since_steady += 1
	if _since_steady > 4:
		_controller.remembered_direction = -1


func _step_action(sim, controlled: bool) -> void:
	if aerial.active:
		_step(sim, controlled)
	elif overhead.mode != "normal":
		_step_overhead(sim, controlled)
	else:
		_step_header(sim, controlled)


## One update of a header ($1b626): the player's own actor runs it (contact, strike, animation).
func _step_header(sim, controlled: bool) -> void:
	var slot: int = sim.players.find(movement)
	_header_actor.cooldown = int(sim.player_contact_cooldowns[slot])
	_header_actor.tick_action(sim.ball_motion, sim.shooting, sim.aftertouch, {"goal_y": 0,
		"controlled": controlled, "joy": int(_controller.direction), "fire": int(_controller.fire_word),
		"self_index": slot + 1, "side": 0, "clock": sim.frame})
	sim.player_contact_cooldowns[slot] = _header_actor.cooldown
	if controlled:
		sim.contact_cooldown = _header_actor.cooldown
	if "header" in _header_actor.events:
		_struck(sim)
	if _header_actor.header.active:
		_header_actor.animate()


## One update of an overhead kick ($1b73e): strike, slowing down, getting up.
func _step_overhead(sim, controlled: bool) -> void:
	var slot: int = sim.players.find(movement)
	overhead.cooldown = int(sim.player_contact_cooldowns[slot])
	overhead.action_contact = false
	overhead.tick_action(sim.ball_motion, movement, sim.shooting, sim.aftertouch, {"distance_squared": _distance_squared(sim),
		"joy": int(_controller.direction), "controlled": controlled, "skill": int(sim.shooting_skills[slot + 1]), "clock": sim.frame})
	sim.player_contact_cooldowns[slot] = overhead.cooldown
	if controlled:
		sim.contact_cooldown = overhead.cooldown
	if overhead.action_contact:
		_struck(sim)
		# The original's aftertouch after an overhead reads its direction from the shot's Y
		# speed ($1b81e) and looks it up in RAM past the 8-way table; v2 doesn't model that
		# lookup, so the overhead kick has no aftertouch (unverified).
		sim.aftertouch.remaining = 0
	if overhead.mode != "normal":
		overhead.animate(movement)
	bicycle.carry(movement, overhead.action_contact or overhead.mode != "overhead")


func _struck(sim) -> void:
	touched = true
	sim.last_touch_side = 1
	sim.last_kick_frame = sim.frame
	sim.has_ball = false
	sim.trapped = false
	sim.passing_target = -1
	if sim.opponents_enabled and not sim.practice_mode:
		sim.opponents.owner = -1


## One update of the slide: contact body, decay, then the slide animation and translation.
func _step(sim, controlled: bool) -> void:
	var enemy := {"owner": false}
	var enemy_actor = null
	var owner: int = sim.opponents.owner if sim.opponents_enabled and not sim.practice_mode else -1
	if owner > 0:
		enemy_actor = sim.opponents.actors[owner - 1]
		var at := Vector2i(enemy_actor.movement.fixed_position.x >> 16, enemy_actor.movement.fixed_position.y >> 16)
		var ball := Vector2i(sim.ball_motion.position_fixed.x >> 16, sim.ball_motion.position_fixed.y >> 16)
		enemy = {"owner": true, "position": at, "direction": enemy_actor.movement.direction,
			"action_state": enemy_actor.action_state(), "cooldown": enemy_actor.cooldown,
			"distance_squared": (at - ball).length_squared()}
		_victim = owner
	var slot: int = sim.players.find(movement)
	var context := {"distance_squared": _distance_squared(sim), "skill": int(sim.shooting_skills[slot + 1]),
		"clock": sim.frame, "controlled": controlled, "collision_enabled": 1, "referee_busy": referee_busy}
	aerial.cooldown = int(sim.player_contact_cooldowns[slot])
	aerial.step(sim.ball_motion, movement, sim.aftertouch, context, enemy)
	sim.player_contact_cooldowns[slot] = aerial.cooldown
	if controlled:
		sim.contact_cooldown = aerial.cooldown
	if enemy_actor != null:
		enemy_actor.cooldown = int(enemy.cooldown)
		if "fall" in aerial.events:
			enemy_actor.interrupt("fall")
			sim.v2_events.append("fall:0")   # v2 (owner, 13 Dec): the cry and the crowd as he goes down
		if not enemy.owner:
			enemy_actor.owner = -1
			sim.opponents.owner = -1
	if "contact" in aerial.events:
		sim.last_touch_side = 1
	if "strike" in aerial.events:
		sim.last_kick_frame = sim.frame
	# aerial.step already ran the $1b5fa decay (OriginalAerialAction calls it after contact).
	if aerial.active:
		aerial.animate(movement)


func _distance_squared(sim) -> int:
	var d := Vector2i(movement.fixed_position.x >> 16, movement.fixed_position.y >> 16) \
		- Vector2i(sim.ball_motion.position_fixed.x >> 16, sim.ball_motion.position_fixed.y >> 16)
	return d.length_squared()


## $180aa: the referee decides whether to give the foul (threshold from the match referee).
func _notice_foul() -> void:
	var decision := Referee.notice_foul(referee_busy, referee_threshold, _sim.shooting)
	referee_busy = int(decision.busy)
	if decision.accepted:
		foul = {"fouler_side": 0, "fouler": _sim.players.find(movement) + 1, "victim": _victim,
			"position": aerial.foul_position, "direction": aerial.foul_direction}
		_sim.v2_events.append("foul")
