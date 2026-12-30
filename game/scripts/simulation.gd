class_name GoalSimulation
extends RefCounted
## Original locomotion, ball motion and contact calculations; incomplete match
## state machine. Field-edge handling remains provisional.
const Locomotion = preload("res://scripts/original_locomotion.gd")
const BallMotion = preload("res://scripts/original_ball_motion.gd")
const BallControl = preload("res://scripts/original_ball_control.gd")
const Tactics = preload("res://scripts/original_tactics.gd")
const Shooting = preload("res://scripts/original_shooting.gd")
const Aftertouch = preload("res://scripts/original_aftertouch.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")
const KeeperActor = preload("res://scripts/original_keeper_actor.gd")
const FormationMotion = preload("res://scripts/original_formation.gd")
const OwnerContact = preload("res://scripts/original_owner_contact.gd")
const ControllerChoice = preload("res://scripts/original_controller_choice.gd")
const OutfieldTeam = preload("res://scripts/outfield_team.gd")
const OutfieldActor = preload("res://scripts/original_outfield_actor.gd")
var opponents_enabled := false
var practice_mode := false
var opponents: OutfieldTeam
var player_actors: Array = []
var opponent_events: Array = []
var automatic_aftertouch := false
var automatic_aftertouch_direction := -1
var sample: Dictionary = {}

const FIELD := Rect2(0, 0, 912, 1392) # Original vnorm1 markings, image offset (224,112).
var v2_goal_frame := false # v2: set by scripts/match/match_view.gd only
var v2_boundary := {"status": 0, "exit_position": Vector2i.ZERO, "hit_timer": 0}
var v2_events: Array = []
var v2_sounds: Array = []
var v2_home_keeper := false # v2: set by scripts/match/match_view.gd only
var v2_keeper := KeeperActor.new(1)
## v2 option (owner, 26 Nov: "more responsive if the player is near the ball"): control goes
## to the man nearest the ball once he is NEAREST_MARGIN px nearer than the current man
## (stops it flicking between two men at about the same distance). Off: the original
## controller choice ($1be92, ControllerChoice). Set by the match view from Settings.
var v2_nearest_control := false
const NEAREST_MARGIN := 12
var v2_dribble := false # v2: original owner dribble $1ac52/$1af68 (off unless the match view enables it)
var v2_close_down := false # v2 option match/close_down: a goal-side defender steps out to the man on the ball (OutfieldTeam.close_down)
## v2 option match/mates_close_down (owner, 22 Dec, whose defenders held their places while the computer's stepped out): the
## same for a person's side. The team-mate nearest the ball among those goal-side of it runs to meet the man on it; he
## only runs: a tackle is the player's, who has him once he is the nearest (or changes to him).
var v2_mates_close_down := false
## v2 option match/mates_loose_ball (owner, 22 Dec: "none of my players were active at the time so I could stop him"): nobody else can
## be controlled while the player slides, and nobody went for a loose ball meanwhile. With this on the team-mate nearest it (within
## OutfieldTeam.CLOSE_RANGE) does, until he is the player's or v2_loose_after updates after the slide; reaching it first he takes it up the pitch. (Player 2's side has the
## computer's own chase.) v2's rule.
var v2_mates_loose := false
var v2_loose_after := 40    # updates after the slide he still goes (a slide is only about 13)
var v2_since_slide := 20000
var v2_slid := -1           # who slid: once another is the player's, nobody else goes
var v2_mate_had := -1      # as v2_mate_on_ball, the update before
var v2_mate_on_ball := -1  # the team-mate (0-9) who touched it so this update, -1 none (MatchFlow._track_toucher)
var v2_shot_delay := false   # v2 option match/computer_shot_delay (OutfieldTeam.shot_wait)
var v2_closer := -1        # this update's (0-9), -1 none (tests)
var v2_dribble_frame := -2
var v2_dribble_direction := -1
## v2 (owner, 26 Nov: receiving with fire held felt off): the original decides on fire RELEASE
## ($1aeba/$1aeee/$1af1c). Fire down with the ball at the feet traps it (turn with the stick);
## a tap (released within 10 updates) kicks in the facing direction ($1afd0); a longer hold
## released with the stick passes, without it keeps the ball. The press timer restarts at 20000
## when the ball first comes within 20 px ($1ad32), so fire held before the ball arrives always
## counts as a long hold. Off: v1's lab rule (a fresh press in possession shoots at once).
var v2_release_fire := false
var v2_tap_buffer_on := false # v2: set by scripts/match/match_view.gd only (see v2_tap_kick)
const V2_TAP_BUFFER := 12
const V2_TAP_REACH := 45
## v2 (owner, 13 Dec: "it would be great to do first time shots"): with the tap buffer on, a tap
## as a moving ball comes towards the player (within V2_FIRST_TIME_REACH px) is kept for
## V2_FIRST_TIME_WAIT updates, so he kicks it first time as it reaches him. v2's figures.
const V2_FIRST_TIME_REACH := 64
const V2_FIRST_TIME_WAIT := 24
var v2_tap_wait := 0
## v2 lob button (owner, 8 Dec: "I can't get it to lob high"; option match/lob "hold"): the match
## view sets v2_lob_input for one update when the button is let go (1 the original chip, 2 high,
## 3 highest, from how long it was held). The request waits up to V2_LOB_WAIT updates for the ball
## to be in reach (within 20 px, low, no touch cooldown), as the original's chip gesture asks,
## then the player lobs it the way the stick points (else the way he faces). Level 1 is the
## original chip ($14a52); 2 and 3 are v2's (unverified): about 58 and 70 px high, 420 and 500 px
## long on a still day, where the original's rises about 27 px over 325 px.
const V2_LOBS := [[400, 120000], [380, 180000], [420, 200000]]
const V2_LOB_WAIT := 75
var v2_lob_input := 0
var v2_lob := 0
var v2_lob_wait := 0
var v2_lob_flight := false # the last kick was a v2 lob (level 2 or 3): no dip from the stick
var v2_fire_hold := 20000
var v2_ball_near := false
var v2_slide = preload("res://scripts/match/v2_slide.gd").new() # v2: slide tackles (off unless the match view enables it)
var v2_ai_slide = preload("res://scripts/match/v2_ai_slide.gd").new() # v2: computer slide tackles (off unless enabled)
## v2 (7 Dec): the home side's slide tackles when the computer plays it (computer v computer), on
## when v2_ai_slide is: before, the home side never slid, so no one was ever fouled.
var v2_home_slide = _home_slide()

static func _home_slide() -> RefCounted:
	var s = preload("res://scripts/match/v2_ai_slide.gd").new()
	s.team_side = 0
	return s


## Every computer slide stops (set pieces, kick-offs).
func clear_ai_slides() -> void:
	v2_ai_slide.clear(self)
	v2_home_slide.clear(self)
const STEP := 1.0 / 50.0 # Laboratory clock, not verified original update frequency.
var movement := Locomotion.new()
var ball_motion := BallMotion.new()
var player := Vector2(456, 696)
var ball: Vector2:
	get: return Vector2(ball_motion.position_fixed) / 65536.0
	set(value): ball_motion.position_fixed = Vector2i(roundi(value.x * 65536.0), roundi(value.y * 65536.0))
var ball_velocity: Vector2:
	get: return Vector2(ball_motion.velocity_fixed) / 65536.0 / STEP
	set(value): ball_motion.velocity_fixed = Vector2i(roundi(value.x * STEP * 65536.0), roundi(value.y * STEP * 65536.0))
var facing := Vector2.DOWN
var frame := 0
## The original Options screen's COMPUTER LEVEL and KEEPER LEVEL (options.men buttons 110-112 and
## 40-42: Hard, Medium, Easy = 0, 1, 2), turned into play as the original does when a single
## match starts: difficulty A5-$2db6 = computer level x 25 ($df5a), the computer's waits and
## chasing (OutfieldTeam.difficulty); keeper bias A5-$2db4 = -(keeper level - 1) x 15 ($c32e),
## added to the time since the kick in both keepers' shot judgement ($19ffc). Medium (25, 0) is
## what the captures had. A league match uses the league's saved copy of the computer level.
var computer_difficulty := 25
var keeper_bias := 0


## Sets both levels from the Options values (0 hard, 1 medium, 2 easy).
func set_levels(computer_level: int, keeper_level: int) -> void:
	computer_difficulty = clampi(computer_level, 0, 2) * 25
	keeper_bias = -(clampi(keeper_level, 0, 2) - 1) * 15
	if opponents:
		opponents.difficulty = computer_difficulty
var trapped := false
var was_fire := false
var pose := 4
var contact_cooldown := 0
var player_contact_cooldowns: Array = []
var raised_contact_timer := 0
var raised_contact_direction := 0
var raised_contact_speed := 0
var players: Array = []
var controlled_index := 1 # Captured Aberdeen role 2, maximum speed 235.
var passing_target := -1
var pass_kind := "none"
var formation: Dictionary = {}
var shooting := Shooting.new()
var aftertouch := Aftertouch.new()
var v2_player2_touch := false   # the kick in flight is curled by player 2 (MatchFlow._strike_free_kick)
var v2_pitch = null # v2: pitch condition, set by scripts/match/match_view.gd only
var shooting_skills: Array = []
var fire_ticks := 0
var previous_input_direction := -1
var has_ball := true # Research reset starts with the ball at this player's feet.
var pursuit_states: Array = []
var receive_timer := 0
var opposing_keeper := KeeperActor.new(0)
var last_touch_side := 1
var last_kick_frame := -25
## v2 option match/no_double_touch (owner, 18 Dec: "you can't throw the ball and the same player can run
## with it, it has to be another player"): the taker of a throw-in or free kick, [side, slot 1-10], who
## may not play the ball until someone else has ([-1, -1]: no one). MatchFlow sets and clears it.
var v2_barred := [-1, -1]


func _bar_taker() -> void:
	if opponents != null:
		opponents.barred = int(v2_barred[1]) if int(v2_barred[0]) == 1 else -1
	if home_cpu != null:
		home_cpu.barred = int(v2_barred[1]) if int(v2_barred[0]) == 0 else -1


## The human side's barred player as an index into players, or -1.
func v2_barred_index() -> int:
	return int(v2_barred[1]) - 1 if int(v2_barred[0]) == 0 else -1
var keeper_events: Array = []
var v2_home_keeper_events: Array = [] # v2: the home keeper's events this update (crowd, MatchFlow)
var control_switch_reason := "reset"

func _init(include_opponents: bool = false) -> void:
	opponents_enabled = include_opponents
	formation = OriginalAssets.json("res://assets/original/tactics/home-tactic.json")
	reset()

func reset() -> void:
	sample = OriginalAssets.json("res://assets/original/tactics/sample-team.json")
	opponents = OutfieldTeam.new(OriginalAssets.json("res://assets/original/tactics/away-tactic.json").roles,OriginalAssets.json("res://assets/original/tactics/sample-team-away.json"))
	opponents.difficulty = computer_difficulty
	opponent_events.clear()
	automatic_aftertouch = false
	automatic_aftertouch_direction = -1
	player_actors.clear()
	shooting_skills = sample.shooting_skills
	passing_skills = sample.get("passing_skills", [])
	shooting = Shooting.new()
	if v2_seed != 0:  # v2: computer v computer matches differ (the human's input varies the rest)
		v2_resets += 1
		var h := hash([v2_seed, v2_resets])
		shooting.random_words = Vector3i(h & 0xffff, (h >> 16) & 0xffff, ((h >> 8) & 0xffff) | 1)
	aftertouch = Aftertouch.new()
	fire_ticks = 0
	previous_input_direction = -1
	has_ball = true
	players.clear()
	player_contact_cooldowns.clear()
	pursuit_states.clear()
	receive_timer = 0
	opposing_keeper = KeeperActor.new(0)
	keeper_attributes(opposing_keeper, 1)
	keeper_attributes(v2_keeper, 0)
	last_touch_side = 1
	last_kick_frame = -25
	through.clear()
	if opponents != null:
		opponents.through.clear()
	v2_barred = [-1, -1]
	keeper_events.clear()
	controlled_index = 1
	passing_target = -1
	pass_kind = "none"
	for role in range(1,11):
		var actor := Locomotion.new()
		actor.maximum_speed = int(sample.maximum_speeds[role])
		actor.fixed_position = Tactics.target(formation.roles,role,6,1) * 65536
		players.append(actor)
		var action_actor := OutfieldActor.new()
		action_actor.movement = actor
		action_actor.owner = -1
		player_actors.append(action_actor)
		player_contact_cooldowns.append(0)
		pursuit_states.append({"desired_direction": actor.direction, "quadrant": -1, "timer": 0})
	movement = players[controlled_index]
	movement.fixed_position = Vector2i(456 << 16,696 << 16)
	if home_computer:
		_link_home_computer()
	ball_motion = BallMotion.new()
	player = Vector2(456, 696)
	ball = Vector2(456, 706)
	ball_velocity = Vector2.ZERO
	facing = Vector2.DOWN
	frame = 0
	trapped = false
	was_fire = false
	pose = 4
	contact_cooldown = 0
	raised_contact_timer = 0

## Each keeper with his own team's keeping ($18c: the save roll $1a02a and the crossing error
## $19fd0) and top speed ($17c), not the captured Aberdeen keeper's 90 and 245 (v2 fix, 2 Dec:
## both keepers had played the same). side 0: the home keeper (v2_keeper), 1: the opponents'.
func keeper_attributes(keeper: KeeperActor, side: int) -> void:
	var s: Dictionary = sample if side == 0 else (opponents.sample if opponents else {})
	if s.get("keeping_skills", []).size() > 0:
		keeper.skill = int(s.keeping_skills[0])
	if s.get("maximum_speeds", []).size() > 0:
		keeper.movement.maximum_speed = int(s.maximum_speeds[0])


func set_practice_mode(enabled: bool) -> void:
	if practice_mode == enabled: return
	practice_mode = enabled
	# Test adapter only: clear opposition ownership without moving the ball
	# or players. Resuming must not reattach a ball collected during practice.
	opponents.owner = -1
	for actor in opponents.actors:
		actor.owner = -1
		actor.receive_countdown = 0
	if opposing_keeper.holds_ball():
		opposing_keeper.mode = "normal_entry"
		opposing_keeper.save_caught = false
	opponent_events.clear()
	keeper_events.clear()

func opposition_keeper_holds() -> bool:
	return not practice_mode and opposing_keeper.holds_ball()

## v2 match tuning (owner, 7 Dec: "tuned and tested": about 6.6 goals a match and the ball
## hardly ever out of play in computer v computer). On: keepers reach further for a save
## (KEEPER_REACH, squared pixels; the original's 144) and computer passes go a little astray
## (PASS_ERROR degrees either way, and a little long or short; long kicks too). Options match/tuning. v2 figures.
const KEEPER_REACH := 324
var v2_reach_override := 0   # v2: >0 replaces the keepers' save reach (MatchFlow: shoot-out kicks)
const PASS_ERROR := 30
var v2_tuning := false
## v2 option match/skill_effects (owner, 8 Dec: "should feel like you are playing with an 85+
## player as opposed to 60 or 70"). The original uses pace (top speed), shooting (how far a shot
## strays, $14bc0), tackling (winning a loose ball) and stamina, but every pass is exact whoever
## makes it, and passing counts only in quick results. With this on:
##  - passes stray with the passer's passing skill (skill >> 1, 0-100): yours not at all from
##    SKILL_EXACT up, SKILL_STRAY degrees a point below it (at most 30); the computer's, with
##    match tuning, PASS_ERROR x (110 - passing) / 50 (0.3 to 1.6 of it), and as yours without;
##  - shooting counts more: the skill used for a shot's spread is pulled away from 70 by half
##    (90 -> 100, 60 -> 55, 50 -> 40), for everyone;
##  - better shooters hit it harder: x (0.94 + 0.12 x shooting / 100).
## v2's figures, unverified. Off: as before.
var v2_skill_effects := false
## v2 option match/levels "v2" (see OriginalAssets.effective_speed): a computer team's level
## (from its speed setting) moves its difficulty (lower: chases the ball more readily, $1ab7e)
## by LEVEL_DIFFICULTY from the Options computer level's, and scales its pass error (match
## tuning) by LEVEL_PASS_ERROR. v2's figures.
var v2_levels := false
const LEVEL_DIFFICULTY := [20, 10, 0, -12, -25]
const LEVEL_PASS_ERROR := [1.5, 1.25, 1.0, 0.75, 0.5]
var passing_skills: Array = []
var v2_tired_stray: Array = []   # v2 (MatchFlow.tired_effects): extra stray degrees, by match slot (side 0)
const SKILL_EXACT := 80
const SKILL_STRAY := 0.6


## The shooting skill a shot uses (see v2_skill_effects).
static func shot_skill(skill: int, effects: bool) -> int:
	return clampi(skill + (skill - 70) / 2, 0, 100) if effects else skill


## Degrees a pass by a player of this passing skill (0-100) can stray either way.
static func pass_stray(passing: int, base: int) -> int:
	if base > 0:
		return roundi(base * clampf((110.0 - passing) / 50.0, 0.3, 1.6))
	return mini(roundi(maxf(0.0, SKILL_EXACT - passing) * SKILL_STRAY), 30)


## Turns a kicked ball up to `degrees` either way and makes it a little long or short (as
## OriginalOutfieldActor._misplace).
static func misplace(ball: OriginalBallMotion, degrees: int, random: OriginalShooting) -> void:
	if degrees <= 0:
		return
	var angle := deg_to_rad(float(int(random.next_word() % (2 * degrees + 1)) - degrees))
	var scale := 1.0 + float(int(random.next_word() % (2 * degrees + 1)) - degrees) / 200.0
	var v := Vector2(ball.velocity_fixed).rotated(angle) * scale
	ball.velocity_fixed = Vector2i(roundi(v.x), roundi(v.y))


## v2 long shots (owner, 17 Dec: "why is it impossible to score a long shot, even with Mouland,
## test"): with match tuning the keepers reach 18 px for a save (KEEPER_REACH), and a shot from
## 19 yards or more had time to reach him wherever it went: tests/long_shot_probe.gd scored 2 of
## 140 (none of 95 from 24 yards out). A shot the human kicks from LONG_SHOT_FROM px or more out
## from the goal line, with match tuning, has the keeper reach only LONG_SHOT_REACH (squared px,
## by the shooter's shooting: 85 and over, 70 and over, below) until he touches it, anyone has
## the ball, or LONG_SHOT_TIME updates pass. The original's reach is 144 (the middle one).
## v2's figures.
const LONG_SHOT_FROM := 120
const LONG_SHOT_REACH := [100, 144, 196]
const LONG_SHOT_TIME := 75
var v2_long_reach := 0
var _long_timer := 0


func _apply_tuning() -> void:
	var reach := KEEPER_REACH if v2_tuning else 144
	if v2_reach_override > 0:
		reach = v2_reach_override
	opposing_keeper.save_reach = reach
	v2_keeper.save_reach = reach
	if _long_timer > 0:
		_long_timer -= 1
		if "contact" in keeper_events or has_ball or trapped or opponents.owner > 0 or opposition_keeper_holds():
			_long_timer = 0
		elif v2_reach_override == 0:
			opposing_keeper.save_reach = mini(reach, v2_long_reach)
	var error := PASS_ERROR if v2_tuning else 0
	for team in [opponents, home_cpu]:
		if team == null:
			continue
		var team_error := error
		if v2_levels:
			var level := OriginalAssets.level_of(int(team.sample.get("speed_setting", OriginalAssets.DEFAULT_SPEED)))
			team.difficulty = clampi(computer_difficulty + int(LEVEL_DIFFICULTY[level]), 0, 50)
			team_error = roundi(error * float(LEVEL_PASS_ERROR[level]))
		team.pass_error = team_error
		team.skill_effects = v2_skill_effects
		team.pass_errors.clear()
		if v2_skill_effects:
			for p in team.sample.get("passing_skills", []):
				team.pass_errors.append(pass_stray(int(p), team_error))


func tick(direction: Vector2, fire: bool) -> void:
	_apply_tuning()
	_bar_taker()
	opponents.through.on = v2_through_all
	if home_cpu != null:
		home_cpu.through.on = v2_through_all
		_tick_home_computer()
		return
	var input_direction := -1 if direction == Vector2.ZERO else posmod(roundi(atan2(direction.x,-direction.y)/(TAU/8.0)),8)
	# v2 keeper_roll: while the human side's keeper holds the ball, fire is his (no slide or kick).
	var raw_fire := fire   # a press, not a button held from before he caught it
	var roll_fire := fire and v2_keeper_roll and v2_home_keeper and not practice_mode and v2_keeper.mode in ROLL_MODES
	if roll_fire:
		fire = false
	if fire:
		fire_ticks += 1
	player_contact_cooldowns[controlled_index] = contact_cooldown
	for index in range(players.size()):
		if int(player_contact_cooldowns[index]) > 0: player_contact_cooldowns[index] -= 1
	if v2_barred_index() >= 0:
		player_contact_cooldowns[v2_barred_index()] = maxi(int(player_contact_cooldowns[v2_barred_index()]), 2)
		if controlled_index == v2_barred_index():
			has_ball = false   # kicked: no longer his, however near
			trapped = false
	contact_cooldown = int(player_contact_cooldowns[controlled_index])
	if through_coming() and opponents_enabled and opponents.owner > 0:
		passing_target = -1   # his through ball was cut out: control as for any loose ball
		receive_timer = 0
	if not v2_slide.active(): auto_activate_nearest(input_direction) # v2: no switching mid-slide
	update_teammates()
	var interrupted: bool = player_actors[controlled_index].interruption.mode != "normal"
	if v2_slide.update(self, fire, was_fire, interrupted, input_direction): interrupted = true # v2: sliding
	if interrupted:
		has_ball = false
		trapped = false
	var distance_squared := integer_ball_distance_squared()
	var ball_available := not opposition_keeper_holds()
	if not ball_available: has_ball = false
	if distance_squared > 2500 or (ball_motion.height_fixed >> 16) > 22:
		has_ball = false
	elif ball_available and contact_cooldown == 0 and distance_squared <= 81 and (ball_motion.height_fixed >> 16) <= 17 and not through_coming():   # (his own through ball: check_pass_reception)
		has_ball = true
	var raised_wait := false
	if raised_contact_timer > 0:
		raised_contact_timer -= 1
		raised_wait = true
	elif not interrupted and ball_available and fire and was_fire and contact_cooldown == 0 and distance_squared <= 121 and (ball_motion.height_fixed>>16) > 10 and (ball_motion.height_fixed>>16) <= 22:
		var desired := movement.direction if input_direction < 0 else input_direction
		var result := OwnerContact.high_contact(ball_motion,movement.fixed_position,{"direction":movement.direction,"desired_direction":desired,
			"speed_fixed":movement.speed_fixed,"requested_speed":0 if input_direction < 0 else movement.maximum_speed,"cooldown":contact_cooldown,"receive_countdown":0})
		movement.speed_fixed = int(result.speed_fixed)
		contact_cooldown = int(result.cooldown)
		has_ball = not bool(result.get("clear_owner",false))
		trapped = false
		last_touch_side = 1
		raised_contact_timer = int(result.timer)
		raised_contact_direction = int(result.desired_direction)
		raised_contact_speed = int(result.requested_speed)
		raised_wait = true
	if v2_release_fire:
		var near := distance_squared <= 400
		if near and not v2_ball_near and not v2_tap_buffer_on:   # (a tap begun just before he met it did nothing: 22 Dec)
			v2_fire_hold = 20000 # $1ad32: the ball within 20 px restarts the press timer
		v2_ball_near = near
		if fire and not was_fire:
			v2_fire_hold = 0
		elif fire:
			v2_fire_hold = mini(v2_fire_hold + 1, 20000)
	# v2: a tap released with the ball within 20 px, not trapped, kicks it ($1ad44 -> $1afd0;
	# the original sets up a kick action there, v2 kicks at once).
	var v2_tap_kick := v2_release_fire and not interrupted and not raised_wait and ball_available and not fire and was_fire and not trapped and v2_fire_hold < 10 and contact_cooldown == 0 and distance_squared <= 400 and (ball_motion.height_fixed >> 16) <= 10
	# v2 tap buffer (owner, 8 Dec: the ball must connect for shots; option match/tap_buffer): a tap
	# let go while the ball is a little out of reach (within V2_TAP_REACH px, as it is about a third
	# of the time while dribbling) is kept for V2_TAP_BUFFER updates and kicks as soon as the ball
	# is in reach. Unverified: the original sets up a kick action on the tap; how long it waits
	# for the ball isn't traced.
	if v2_tap_buffer_on and v2_release_fire:
		if fire:
			v2_tap_wait = 0
		elif was_fire and not v2_tap_kick and not trapped and v2_fire_hold < 10 and not interrupted and not raised_wait and ball_available and distance_squared <= V2_TAP_REACH * V2_TAP_REACH and (has_ball or distance_squared <= 900):
			v2_tap_wait = V2_TAP_BUFFER
		elif was_fire and not v2_tap_kick and not trapped and not has_ball and v2_fire_hold < 10 and not interrupted and not raised_wait and ball_available and distance_squared <= V2_FIRST_TIME_REACH * V2_FIRST_TIME_REACH and _v2_ball_coming():
			v2_tap_wait = V2_FIRST_TIME_WAIT   # a first-time shot as the ball arrives
		elif v2_tap_wait > 0:
			v2_tap_wait -= 1
			if not interrupted and not raised_wait and ball_available and not trapped and contact_cooldown == 0 and distance_squared <= 400 and (ball_motion.height_fixed >> 16) <= 10:
				v2_tap_kick = true
		if v2_tap_kick:
			v2_tap_wait = 0
	# Possession survives the gap between running touches. A fresh fire press
	# must shoot during that gap, rather than require another foot contact.
	var shoot_on_press := not v2_release_fire and not interrupted and not raised_wait and fire and not was_fire and has_ball and contact_cooldown == 0
	if v2_lob_input > 0:
		v2_lob = clampi(v2_lob_input, 1, V2_LOBS.size())
		v2_lob_wait = V2_LOB_WAIT
		v2_lob_input = 0
	elif v2_lob > 0:
		v2_lob_wait -= 1
		if v2_lob_wait <= 0:
			v2_lob = 0
	var v2_lob_now := v2_lob > 0 and not interrupted and not raised_wait and ball_available and contact_cooldown == 0 and distance_squared <= 400 and (ball_motion.height_fixed >> 16) <= 10
	var through_now := through.step(self, input_direction, has_ball or trapped, not interrupted and not raised_wait and ball_available and contact_cooldown == 0 and distance_squared <= 400 and (ball_motion.height_fixed >> 16) <= 10)
	var chip_direction := previous_input_direction if not raised_wait and ball_available and not fire and not was_fire and contact_cooldown == 0 and input_direction >= 0 and previous_input_direction >= 0 and ((input_direction-previous_input_direction)&7) == 4 and distance_squared <= 400 and (ball_motion.height_fixed >> 16) <= 10 else -1
	# Controlled-player proximity $1acea uses $79; ordinary low-ball acquisition
	# $1a3b8 uses $51. The complete team/action state machine is still pending.
	if trapped and (distance_squared > 2500 or (ball_motion.height_fixed >> 16) > 22):
		trapped = false
	if not ball_available: trapped = false
	if not interrupted and not raised_wait and ball_available and fire and not shoot_on_press and contact_cooldown == 0 and (trapped or (distance_squared <= 121 and (ball_motion.height_fixed >> 16) <= 10)):
		trapped = true
		has_ball = true
	if trapped and through_coming():
		passing_target = -1   # his through ball, stopped with fire held
		receive_timer = 0
	var through_way := _through_guide(input_direction)
	if interrupted and v2_slide.handled:
		pass # v2: the slide moved the player this update
	elif interrupted:
		player_actors[controlled_index].tick_action(ball_motion,shooting,aftertouch,{})
		player_actors[controlled_index].animate()
	elif raised_wait: movement.tick_direction(raised_contact_direction,raised_contact_speed)
	elif through_way >= 0 and not trapped and not has_ball:
		player_actors[controlled_index].desired_direction = through_way
		player_actors[controlled_index].requested_speed = _through_pace
		movement.tick_direction(through_way, _through_pace)
	else:
		player_actors[controlled_index].desired_direction = movement.direction if input_direction < 0 else input_direction
		player_actors[controlled_index].requested_speed = 0 if direction == Vector2.ZERO or (trapped and fire) else movement.maximum_speed
		movement.tick(direction, trapped and fire)
	player = movement.position_pixels()
	var bounded := player.clamp(FIELD.position + Vector2(6, 6), FIELD.end - Vector2(6, 6))
	if bounded != player:
		player = bounded
		movement.fixed_position = Vector2i(roundi(player.x * 65536.0), roundi(player.y * 65536.0))
	facing = movement.facing_vector()
	pose = movement.pose
	# The laboratory moves the controlled player before handling the touch.
	# Recheck held-fire contact after that move, so stepping into reach cannot
	# accidentally perform a running touch that kicks the ball away.
	if not interrupted and not raised_wait and ball_available and fire and not shoot_on_press and contact_cooldown == 0 and integer_ball_distance_squared() <= 121 and (ball_motion.height_fixed>>16) <= 10:
		trapped = true
		has_ball = true
	if interrupted:
		has_ball = false
	elif raised_wait:
		pass # The original short contact callback owns movement during recovery.
	elif shoot_on_press:
		kick_ball(movement.direction,false)
	elif chip_direction >= 0:
		kick_ball(chip_direction,true)
	elif through_now:
		_play_through(input_direction)
	elif v2_lob_now:
		var lob_direction := movement.direction if input_direction < 0 else input_direction
		var level := v2_lob
		v2_lob = 0
		kick_ball(lob_direction, true, level)
	elif v2_tap_kick:
		last_touch_side = 1
		v2_tap_shot()
	elif trapped:
		last_touch_side = 1
		BallControl.close_control(ball_motion, movement.fixed_position, movement.speed_fixed >> 16, movement.direction)
		if not fire and was_fire:
			trapped = false
			# This is a trap acquired with fire already down. Release aims a pass;
			# shooting uses a fresh press in possession, never a release timer.
			if v2_release_fire and v2_fire_hold < 10:
				v2_tap_shot() # v2: a tap kicks ($1af1c -> $1afd0)
			elif direction != Vector2.ZERO:
				attempt_pass()
	elif v2_dribble and has_ball and ball_available and integer_ball_distance_squared() <= StarTouch.REACH[_v2_star_on_ball()] and (ball_motion.height_fixed >> 16) <= 10:
		last_touch_side = 1
		_v2_dribble_touch(input_direction)
	elif ball_available and contact_cooldown == 0 and integer_ball_distance_squared() <= 81 and (ball_motion.height_fixed >> 16) <= 17 and not through_coming():
		last_touch_side = 1
		if direction == Vector2.ZERO:
			BallControl.close_control(ball_motion, movement.fixed_position, movement.speed_fixed >> 16, movement.direction)
		else:
			BallControl.running_touch(ball_motion, movement.fixed_position, movement.speed_fixed >> 16, movement.direction)
	var touch_direction := automatic_aftertouch_direction if automatic_aftertouch else input_direction
	if v2_player2_touch:   # player 2's free kick (v2_free_kick.gd): his stick curls it
		touch_direction = int(player2.get("dir", -1))
		v2_player2_touch = aftertouch.curl_only
	if aftertouch.remaining <= aftertouch.cutoff:
		v2_lob_flight = false   # the lob's touch is over: not left for a set piece's kick (14 Dec)
	if v2_lob_flight and touch_direction >= 0:
		# v2 lobs: the stick held towards the target doesn't dip the ball (the original's LIFT for
		# the kick's own direction and either side of it); it still bends and, pulled back, lifts.
		var relative := (touch_direction - aftertouch.shot_direction) & 7
		touch_direction = -1 if relative == 0 else ((aftertouch.shot_direction + 2) & 7 if relative == 1 else ((aftertouch.shot_direction + 6) & 7 if relative == 7 else touch_direction))
	aftertouch.tick(ball_motion, touch_direction)
	var v2_previous_position := ball_motion.position_fixed
	var v2_previous_velocity := ball_motion.velocity_fixed
	ball_motion.tick()
	if v2_pitch != null: v2_pitch.after_tick(ball_motion) # v2: mud and bumps (scripts/match/v2_pitch.gd)
	var v2_in_goal_frame := v2_goal_frame and _v2_goal_frame(v2_previous_position, v2_previous_velocity)
	# Laboratory edge handling until original throw-ins/corners/goal code is ported.
	if not v2_in_goal_frame:
		if ball.x < FIELD.position.x + 3 or ball.x > FIELD.end.x - 3:
			ball_velocity.x *= -0.65
		if ball.y < FIELD.position.y + 3 or ball.y > FIELD.end.y - 3:
			ball_velocity.y *= -0.65
		var bounded_ball := ball.clamp(FIELD.position + Vector2(3, 3), FIELD.end - Vector2(3, 3))
		if bounded_ball != ball:
			ball = bounded_ball
	if opponents_enabled and not practice_mode: update_opponents()
	keeper_events = []
	if not practice_mode:
		keeper_events = opposing_keeper.step(ball_motion,{"elapsed":frame-last_kick_frame,"aftertouch_remaining":aftertouch.remaining,
			"last_touch_side":last_touch_side,"opponent_owner":has_ball,"keeper_clock_bias":keeper_bias,
			"defenders":_v2_defenders(opponents.actors.map(func(a): return a.movement)) if OriginalKeeperActor.rush else []},shooting)
	if "contact" in keeper_events or "clearance" in keeper_events:
		last_touch_side = 0
		has_ball = false
		trapped = false
	if "caught" in keeper_events:
		passing_target = -1
		receive_timer = 0
	if "clearance" in keeper_events:
		last_kick_frame = frame
		pass_kind = "keeper_clearance"
	# v2: the human side's keeper (v1 has only the opposing one so far). KeeperActor is the
	# original side-generic routine; side 1 defends the bottom goal. Off unless v2 sets the flag.
	v2_home_keeper_events = []
	if v2_home_keeper and not practice_mode:
		var home_events: Array = v2_keeper.step(ball_motion,{"elapsed":frame-last_kick_frame,"aftertouch_remaining":aftertouch.remaining,
			"last_touch_side":last_touch_side,"opponent_owner":opponents.owner >= 0,"keeper_clock_bias":keeper_bias,
			"defenders":_v2_defenders(players) if OriginalKeeperActor.rush else []},shooting)
		v2_home_keeper_events = home_events
		if "contact" in home_events or "clearance" in home_events or "caught" in home_events:
			last_touch_side = 1
			has_ball = false
			trapped = false
		if "clearance" in home_events:
			last_kick_frame = frame
		if roll_fire and not _roll_fire_was and v2_keeper.mode in ROLL_MODES:
			if _v2_keeper_roll(input_direction):
				v2_home_keeper_events.append("pass")
	_roll_fire_was = raw_fire
	_v2_note_tip()
	var v2_receiver := passing_target
	check_pass_reception()
	if v2_dribble and v2_receiver >= 0 and passing_target < 0 and has_ball and controlled_index == v2_receiver:
		# v2: $1abe8 acquisition clears the owner flag and the owner body ($1ac52) runs in the
		# same update, so the receiver traps, touches or pulls back the ball as it arrives.
		v2_dribble_frame = -2
		_v2_dribble_touch(input_direction)
	player_contact_cooldowns[controlled_index] = contact_cooldown
	frame += 1
	was_fire = fire
	if not fire:
		fire_ticks = 0
	previous_input_direction = input_direction

# ---- v2: the home side played by the computer (docs/CAREER_2026_PLAN.md A) ----
## Computer v computer (career plan A): the home side's ten outfield players run the same
## original computer team code as the opponents (OutfieldTeam: the decision dispatch, pursuit,
## formation, owner and shot routines), on side 1 (attacking the top goal: goal_y 0, preference
## -24, as v1's two-team roster engine has them). The OutfieldTeam's actors are the side's own
## player_actors, so everything else (the view, MatchFlow's set pieces, which run the computer's
## routines for both sides when MatchFlow.scripted is set) sees the same players. The human
## path (tick's input handling) is left exactly as it was.
## v2 simplifications, not the original's two-team scheduler: the home side's update runs
## where the human's would (before the ball moves), the opponents' after; the home side's slide
## tackles are v2_home_slide's (7 Dec; none before, so no fouls).
var home_computer := false
var v2_seed := 0
var v2_resets := 0
var home_cpu: OutfieldTeam = null
## v2 (two players on one computer): player 2's controls for the away side, {"dir", "fire"}
## (OutfieldTeam.human); empty: the computer (the original). Set by match_view.gd each update.
var player2: Dictionary = {}
var home_events: Array = []


func set_home_computer(on: bool) -> void:
	home_computer = on
	if on:
		_link_home_computer()
	else:
		home_cpu = null


func _link_home_computer() -> void:
	home_cpu = OutfieldTeam.new(formation.roles, sample)
	home_cpu.side = 1
	home_cpu.actors = player_actors
	home_cpu.difficulty = computer_difficulty
	home_cpu.nearest = controlled_index + 1
	home_events = []
	has_ball = false
	trapped = false


## The opponents' records for the home side (slot 0 their keeper), as OutfieldTeam reads them.
func _away_records(xy: Vector2i) -> Array:
	var keeper_xy := Vector2i(opposing_keeper.movement.fixed_position.x >> 16, opposing_keeper.movement.fixed_position.y >> 16)
	var rows := opponents.records(xy, keeper_xy)
	for i in rows.size():
		rows[i].stat188 = int(opponents.sample.contact_skills[i])
		rows[i].requested_speed = opponents.actors[i - 1].requested_speed if i > 0 else 0
	return rows


func _tick_home_computer() -> void:
	has_ball = false
	trapped = false
	passing_target = -1
	home_cpu.difficulty = computer_difficulty
	var xy := Vector2i(ball_motion.position_fixed.x >> 16, ball_motion.position_fixed.y >> 16)
	var other := _away_records(xy)
	var nearest_distance := 4000000
	for i in range(1, other.size()):
		nearest_distance = mini(nearest_distance, int(other[i].distance_squared))
	var away_owner := opponents.owner if opponents.owner > 0 else -1
	var home_keeper_xy := Vector2i(v2_keeper.movement.fixed_position.x >> 16, v2_keeper.movement.fixed_position.y >> 16)
	v2_home_slide.enabled = v2_ai_slide.enabled
	v2_home_slide.before(self)
	home_cpu.close_down = v2_close_down
	home_cpu.shot_wait = OutfieldTeam.SHOT_WAIT if v2_shot_delay else 0
	home_cpu.step(ball_motion, shooting, aftertouch, {"clock": frame, "keeper_holds": v2_keeper.holds_ball(),
		"keeper_position": home_keeper_xy, "enemy_keeper_x": opposing_keeper.movement.fixed_position.x >> 16,
		"opponents": other, "opponent_owner": away_owner >= 0 or opposition_keeper_holds(), "opponent_index": away_owner,
		"opponent_nearest_distance": nearest_distance, "last_touch_side": last_touch_side})
	home_events = home_cpu.events.duplicate(true)
	_automatic_aftertouch(home_events, home_cpu)
	v2_home_slide.after(self)
	for collision in home_cpu.collisions:
		var index := int(collision.index) - 1
		if index < 0 or index >= opponents.actors.size():
			continue
		var result: Dictionary = collision.state
		var a: OriginalOutfieldActor = opponents.actors[index]
		a.movement.speed_fixed = int(result.speed_fixed)
		a.requested_speed = int(result.requested_speed)
		a.desired_direction = a.movement.direction
		if result.interruption != "none": a.interrupt(str(result.interruption))
		if not bool(result.owner) and opponents.owner == index + 1:
			opponents.owner = -1
			a.owner = -1
	for event in home_events:
		if event.kind in ["contact", "acquired", "kick", "pass", "header"]:
			last_touch_side = 1
		if event.kind in ["kick", "pass", "header"]:
			last_kick_frame = frame
	# The view follows the home side's man nearest the ball (as the human's controlled player).
	controlled_index = clampi((home_cpu.owner if home_cpu.owner > 0 else home_cpu.nearest) - 1, 0, players.size() - 1)
	movement = players[controlled_index]
	player = movement.position_pixels()
	facing = movement.facing_vector()
	pose = movement.pose
	aftertouch.tick(ball_motion, automatic_aftertouch_direction if automatic_aftertouch else -1)
	var v2_previous_position := ball_motion.position_fixed
	var v2_previous_velocity := ball_motion.velocity_fixed
	ball_motion.tick()
	if v2_pitch != null: v2_pitch.after_tick(ball_motion)
	var v2_in_goal_frame := v2_goal_frame and _v2_goal_frame(v2_previous_position, v2_previous_velocity)
	if not v2_in_goal_frame:
		if ball.x < FIELD.position.x + 3 or ball.x > FIELD.end.x - 3:
			ball_velocity.x *= -0.65
		if ball.y < FIELD.position.y + 3 or ball.y > FIELD.end.y - 3:
			ball_velocity.y *= -0.65
		var bounded_ball := ball.clamp(FIELD.position + Vector2(3, 3), FIELD.end - Vector2(3, 3))
		if bounded_ball != ball:
			ball = bounded_ball
	if opponents_enabled and not practice_mode: _update_opponents_v_computer()
	var home_owner := home_cpu.owner if home_cpu.owner > 0 else -1
	keeper_events = []
	if not practice_mode:
		keeper_events = opposing_keeper.step(ball_motion, {"elapsed": frame - last_kick_frame, "aftertouch_remaining": aftertouch.remaining,
			"last_touch_side": last_touch_side, "opponent_owner": home_owner >= 0, "keeper_clock_bias": keeper_bias}, shooting)
	if "contact" in keeper_events or "clearance" in keeper_events:
		last_touch_side = 0
		_home_loses_ball()
	if "clearance" in keeper_events:
		last_kick_frame = frame
		pass_kind = "keeper_clearance"
	v2_home_keeper_events = []
	if v2_home_keeper and not practice_mode:
		v2_home_keeper_events = v2_keeper.step(ball_motion, {"elapsed": frame - last_kick_frame, "aftertouch_remaining": aftertouch.remaining,
			"last_touch_side": last_touch_side, "opponent_owner": opponents.owner >= 0, "keeper_clock_bias": keeper_bias}, shooting)
		var home_keeper_events: Array = v2_home_keeper_events
		if "contact" in home_keeper_events or "clearance" in home_keeper_events or "caught" in home_keeper_events:
			last_touch_side = 1
		if "clearance" in home_keeper_events:
			last_kick_frame = frame
	_v2_note_tip()
	frame += 1
	was_fire = false
	fire_ticks = 0
	previous_input_direction = -1


## A team's kick, pass or header this update ends the last shot's automatic aftertouch, and a
## shot with automatic aftertouch starts its own (in the human path the human's kick_ball ends
## it; with no human, nothing else would, and every later kick would curl).
func _automatic_aftertouch(events: Array, team: OutfieldTeam) -> void:
	for event in events:
		if event.kind in ["kick", "pass", "header"]:
			automatic_aftertouch = false
			automatic_aftertouch_direction = -1
	for event in events:
		if event.kind == "automatic_aftertouch":
			automatic_aftertouch = true
			automatic_aftertouch_direction = team.actors[int(event.player) - 1].automatic_direction


func _home_loses_ball() -> void:
	if home_cpu.owner > 0:
		home_cpu.actors[home_cpu.owner - 1].owner = -1
	home_cpu.owner = -1


## update_opponents with the home side's computer players as their opponents.
func _update_opponents_v_computer() -> void:
	var xy := Vector2i(ball_motion.position_fixed.x >> 16, ball_motion.position_fixed.y >> 16)
	var other := home_cpu.records(xy, Vector2i(v2_keeper.movement.fixed_position.x >> 16, v2_keeper.movement.fixed_position.y >> 16))
	var nearest_distance := 4000000
	for i in other.size():
		other[i].stat188 = int(sample.contact_skills[i])
		if i > 0:
			other[i].requested_speed = player_actors[i - 1].requested_speed
			nearest_distance = mini(nearest_distance, int(other[i].distance_squared))
	var own_owner := home_cpu.owner if home_cpu.owner > 0 else -1
	v2_ai_slide.before(self)
	opponents.human = player2
	opponents.keep_tap = v2_tap_buffer_on
	opponents.keeper_pass = v2_pass_to_keeper and not practice_mode and opposing_keeper.takes_back_pass()
	opponents.close_down = v2_close_down if player2.is_empty() else v2_mates_close_down   # player 2's team-mates as player 1's
	opponents.shot_wait = OutfieldTeam.SHOT_WAIT if v2_shot_delay else 0
	opponents.step(ball_motion, shooting, aftertouch, {"clock": frame, "keeper_holds": opposing_keeper.holds_ball(),
		"keeper_position": Vector2i(opposing_keeper.movement.fixed_position.x >> 16, opposing_keeper.movement.fixed_position.y >> 16),
		"enemy_keeper_x": v2_keeper.movement.fixed_position.x >> 16, "opponents": other, "opponent_owner": own_owner >= 0 or v2_keeper.holds_ball(),
		"opponent_index": own_owner, "opponent_nearest_distance": nearest_distance, "last_touch_side": last_touch_side})
	opponent_events = opponents.events.duplicate(true)
	_automatic_aftertouch(opponent_events, opponents)
	v2_ai_slide.after(self)
	for collision in opponents.collisions:
		var index := int(collision.index) - 1
		if index < 0:
			continue
		var result: Dictionary = collision.state
		players[index].speed_fixed = int(result.speed_fixed)
		player_actors[index].requested_speed = int(result.requested_speed)
		player_actors[index].desired_direction = players[index].direction
		if result.interruption != "none": player_actors[index].interrupt(str(result.interruption))
		if not bool(result.owner) and home_cpu.owner == index + 1:
			_home_loses_ball()
	for event in opponent_events:
		if event.kind in ["contact", "acquired", "kick", "pass", "header"]:
			last_touch_side = 0
		if event.kind in ["acquired", "header"]:
			_home_loses_ball()
		if event.kind in ["kick", "pass", "header"]: last_kick_frame = frame


## v2 option match/through_ball (V2ThroughBall): the button's state is set in through.held before each update.
var through := V2ThroughBall.new()
var v2_through_all := false   # "all": the away side has it too, and a home side the computer plays (V2ThroughTeam)


## The other side's outfield players, for V2ThroughBall.
func v2_foes() -> PackedVector2Array:
	return PackedVector2Array(opponents.actors.map(func(a): return a.movement.position_pixels()))


func _play_through(input_direction: int) -> void:
	trapped = false
	if not through.play(self, input_direction):
		attempt_pass()
		return
	# The owner, 29 Dec: "the through ball seems activate the player it's aimed for too late": the runner is the player's at once.
	player_contact_cooldowns[controlled_index] = 10
	controlled_index = through.runner
	_through_man = controlled_index
	_through_stick = input_direction
	movement = players[controlled_index]
	player = movement.position_pixels()
	facing = movement.facing_vector()
	pose = movement.pose
	previous_input_direction = -1
	passing_target = through.runner
	receive_timer = maxi(100, through.flight + 30)
	pass_kind = "original_recipient"
	automatic_aftertouch = false
	has_ball = false
	last_touch_side = 1
	last_kick_frame = frame
	contact_cooldown = int(player_contact_cooldowns[controlled_index])
	aftertouch.remaining = 0   # the stick doesn't bend it


## The way the player's own man runs on to his through ball: by himself with the stick let go, as it was when the ball was played, or
## about that way; -1 the stick has him.
func _through_guide(input_direction: int) -> int:
	if not through_coming():
		return -1
	var way := through.runner_way(self, controlled_index)
	if way < 0:
		way = BallControl.direction_sector(Vector2i(ball_motion.position_fixed.x >> 16, ball_motion.position_fixed.y >> 16) - Vector2i(movement.fixed_position.x >> 16, movement.fixed_position.y >> 16))
		_through_pace = movement.maximum_speed
	else:
		_through_pace = through.runner_speed(movement.maximum_speed)
	if input_direction != _through_stick:
		_through_stick = -1   # moved since: from now on he is steered
	return way if input_direction < 0 or input_direction == _through_stick or ((input_direction - way + 1) & 7) < 3 else -1

var _through_pace := 0
var _through_man := -1


## Player 1's man waits for his own through ball (no other pass: a keeper's roll to him is as it always was).
func through_coming() -> bool:
	if passing_target != controlled_index:
		_through_man = -1
	return _through_man >= 0 and _through_man == controlled_index


var _through_stick := -1


func cancel_held_input() -> void:
	# Losing focus/disconnecting must not be mistaken for a deliberate shot.
	was_fire = false
	fire_ticks = 0
	trapped = false
	previous_input_direction = -1

func kick_ball(direction: int, chip: bool, lob := 1) -> void:
	automatic_aftertouch = false
	has_ball = false
	last_touch_side = 1
	last_kick_frame = frame
	v2_lob_flight = chip and lob > 1
	if chip and lob > 1:
		var l: Array = V2_LOBS[clampi(lob, 1, V2_LOBS.size()) - 1]
		ball_motion.velocity_fixed = Locomotion.VECTORS[direction & 7] * int(l[0])
		ball_motion.vertical_velocity_fixed = int(l[1])
		pass_kind = "chip"
	elif chip:
		Shooting.chip(ball_motion,direction)
		pass_kind = "chip"
	else:
		shooting.shoot(ball_motion,movement,direction,shot_skill(int(shooting_skills[controlled_index+1]), v2_skill_effects))
		if v2_skill_effects:
			var power := 0.94 + 0.12 * float(shooting_skills[controlled_index+1]) / 100.0
			ball_motion.velocity_fixed = Vector2i(roundi(ball_motion.velocity_fixed.x * power), roundi(ball_motion.velocity_fixed.y * power))
		if controlled_index + 1 < v2_tired_stray.size():
			misplace(ball_motion, int(v2_tired_stray[controlled_index + 1]) / 2, shooting)   # a tired player's shot
		pass_kind = "shot"
		_long_timer = 0
		if v2_tuning and (movement.fixed_position.y >> 16) - 16 >= LONG_SHOT_FROM:
			var skill := int(shooting_skills[controlled_index + 1]) if controlled_index + 1 < shooting_skills.size() else 0
			v2_long_reach = LONG_SHOT_REACH[0 if skill >= 85 else (1 if skill >= 70 else 2)]
			_long_timer = LONG_SHOT_TIME
	contact_cooldown = 10
	passing_target = -1
	receive_timer = 0
	trapped = false
	aftertouch.begin(direction)
	if pass_kind == "shot":
		aftertouch.boost = v2_shot_bend

## v2 option match/shot_bend (owner, 14 Dec: "how can I run diagonal and curve it into the
## corner?", a drawing of a shot from the left edge of the box kicked right and curling up into
## the far corner): a shot's aftertouch as a direct free kick's, spin (OriginalAftertouch: an
## even arc, the owner 14 Dec: "realistic, not crazy bending") at SHOT_BEND, about 21 degrees at most
## over the 25 updates. Off by default.
const SHOT_BEND := 2.5
var v2_shot_bend := 1.0

## v2_release_fire: the original's tap ($1af84) within 108 px of the centre of the goal it
## attacks is the aimed shot $14cfa (at the side the keeper leaves open, lift from the distance,
## no aftertouch); elsewhere the ordinary kick with 25 updates of aftertouch ($1afb0).
## Unverified: the target's fraction words (D1/D2 high words on entry), taken as 0.
## v2 (owner, 11 Dec: "kick off: you can pass but the player you pass to immediately kicks the
## ball"): the human's press has been used by a set piece (MatchFlow: the kick-off, a corner, a
## throw-in, a free or goal kick). The simulation doesn't run while the set piece is taken, so
## the press looked fresh when play started and letting go of it was a tap, which the tap buffer
## kept until the pass reached the receiver, who shot with it. Now it counts as held from before
## (as fire held before the ball comes near, $1ad32): held on, it still traps the ball; let go,
## it is no tap.
func use_press() -> void:
	was_fire = true
	v2_tap_wait = 0
	v2_fire_hold = 20000
	v2_slide.consume_press()


## The ball is moving (more than 1 px an update) towards the controlled player.
func _v2_ball_coming() -> bool:
	return first_time_ball(ball_motion, movement, opponents.actors.map(func(a): return a.movement.fixed_position) if opponents_enabled else [], opponents.owner if opponents_enabled else -1)


## v2 (owner, 22 Dec: "if i hit fire as i'm just about to meet the ball it will be a sliding tackle"): a tap now is for a
## first-time kick, not a slide: a low ball that he and it will have within a kick's reach in V2_FIRST_TIME_WAIT updates, no
## opponent nearer to it, and none running with it (enemies: their fixed positions, players 1-10; enemy_owner: which has it). (The slide came first, so a kept tap hardly ever shot.) v2's rule.
static func first_time_ball(ball: OriginalBallMotion, me: OriginalLocomotion, enemies: Array, enemy_owner: int) -> bool:
	if (ball.height_fixed >> 16) > 10:
		return false
	var at := Vector2(ball.position_fixed) / 65536.0
	var gap := at - Vector2(me.fixed_position) / 65536.0
	var mine := gap.length()
	if mine > V2_FIRST_TIME_REACH:
		return false
	var run := Vector2(OriginalLocomotion.VECTORS[me.direction]) * float(me.speed_fixed >> 16) / 65536.0
	var v := ball.velocity_fixed
	var nearest := mine
	for n in V2_FIRST_TIME_WAIT:
		if (ball.height_fixed >> 16) < 1:   # rolling, it slows (OriginalBallMotion.tick)
			v = Vector2i(ball.ground_resistance(v.x), ball.ground_resistance(v.y))
		gap += Vector2(v) / 65536.0 - run
		nearest = minf(nearest, gap.length())
	if nearest > 18.0:
		return false
	for i in enemies.size():
		var his := at.distance_to(Vector2(enemies[i]) / 65536.0)
		if his <= mine or (i + 1 == enemy_owner and his <= 30.0):
			return false
	return true


func v2_tap_shot() -> void:
	var at := Vector2i(movement.fixed_position.x >> 16, movement.fixed_position.y >> 16)
	if (Vector2i(456, 0) - at).length_squared() >= 11664:
		kick_ball(movement.direction,false)
		return
	automatic_aftertouch = false
	has_ball = false
	last_touch_side = 1
	last_kick_frame = frame
	Shooting.close_goal_shot(ball_motion,opposing_keeper.movement.fixed_position.x >> 16,0,Vector2i.ZERO)
	pass_kind = "shot"
	contact_cooldown = 10
	passing_target = -1
	receive_timer = 0
	trapped = false
	aftertouch.remaining = 0

## v2 option match/pass_to_keeper (owner, 22 Dec: "we should be able to pass to him and he then instantly boots the ball up the
## field"): the original only passes to outfield players (its keeper does kick away a ball that comes back to him in his box). With
## this on a pass towards the keeper, with no team-mate nearer that way, goes to him; he meets it and kicks it up the pitch at once
## (OriginalKeeperActor.back_pass). Player 2 the same (OriginalOutfieldActor._human_ground). The computer's players don't.
var v2_pass_to_keeper := false
const KEEPER_PASS := 500     # px at most from the ball to him


func _pass_to_keeper(mate: int) -> bool:
	if not v2_pass_to_keeper or not v2_home_keeper or practice_mode or not v2_keeper.takes_back_pass():
		return false
	var me := movement.fixed_position
	var him: Vector2i = v2_keeper.movement.fixed_position
	var from := Vector2i(ball_motion.position_fixed.x >> 16, ball_motion.position_fixed.y >> 16)
	var there := Vector2i(him.x >> 16, him.y >> 16)
	var far := (there - from).length_squared()
	if far <= 1296 or far > KEEPER_PASS * KEEPER_PASS or BallControl.direction_sector(there - Vector2i(me.x >> 16, me.y >> 16)) != movement.direction:
		return false
	if mate >= 0:
		var his := Vector2i(players[mate].fixed_position.x >> 16, players[mate].fixed_position.y >> 16)
		if BallControl.direction_sector(his - Vector2i(me.x >> 16, me.y >> 16)) == movement.direction and (his - from).length_squared() < far:
			return false
	if not BallControl.pass_to(ball_motion, me, him, 0, 0):
		return false
	v2_keeper.back_pass = OriginalKeeperActor.BACK_PASS
	passing_target = -1
	receive_timer = 0
	pass_kind = "to_keeper"
	has_ball = false
	trapped = false
	last_touch_side = 1
	last_kick_frame = frame
	contact_cooldown = 10
	return true


func attempt_pass() -> void:
	var candidates: Array = []
	var indices: Array = []
	for index in range(players.size()):
		if index == controlled_index:
			continue
		candidates.append({"position_fixed":players[index].fixed_position})
		indices.append(index)
	var selected := BallControl.select_recipient(movement.fixed_position,ball_motion.position_fixed,candidates,movement.direction)
	if _pass_to_keeper(int(indices[selected]) if selected >= 0 else -1):
		return
	if selected >= 0:
		var recipient: OriginalLocomotion = players[indices[selected]]
		if BallControl.pass_to(ball_motion,movement.fixed_position,recipient.fixed_position,recipient.speed_fixed >> 16,recipient.direction):
			if v2_skill_effects and controlled_index + 1 < passing_skills.size():
				misplace(ball_motion, pass_stray(int(passing_skills[controlled_index + 1]), 0), shooting)
			if controlled_index + 1 < v2_tired_stray.size():
				misplace(ball_motion, int(v2_tired_stray[controlled_index + 1]), shooting)   # a tired player's pass
			passing_target = int(indices[selected])
			receive_timer = 100 # $13faa sets recipient +$17a to one hundred.
			pass_kind = "original_recipient"
			has_ball = false
			last_touch_side = 1
			last_kick_frame = frame
			contact_cooldown = 10 # Original pass $13fb0 sets +$174 to ten.
			return
	# $1af58 returns to ordinary control if no recipient is available. Releasing
	# a sustained hold must not invent a forward shot.
	passing_target = -1
	receive_timer = 0
	pass_kind = "no_recipient"

func update_opponents() -> void:
	var xy := Vector2i(ball_motion.position_fixed.x>>16,ball_motion.position_fixed.y>>16)
	# Own goalkeeper actor is still pending; exclude its placeholder from AI
	# recipient/opponent searches rather than presenting a nonexistent player.
	var other: Array = [{"position":Vector2i.ZERO,"position_fixed":Vector2i.ZERO,"distance_squared":4000000,"active":false,
		"action_state":0,"quadrant":-1,"role":0,"speed":0,"speed_fixed":0,"direction":0,"stat188":int(sample.contact_skills[0])}]
	var nearest_distance := 4000000
	for index in range(players.size()):
		var row := OutfieldTeam.record(players[index],index+1,xy,int(player_contact_cooldowns[index]),player_actors[index].interruption.action_state)
		row.stat188 = int(sample.contact_skills[index+1])
		row.requested_speed = player_actors[index].requested_speed
		other.append(row)
		nearest_distance = mini(nearest_distance,int(row.distance_squared))
	var own_owner := controlled_index+1 if has_ball else passing_target+1 if passing_target >= 0 else -1
	v2_ai_slide.before(self)
	opponents.human = player2
	opponents.keep_tap = v2_tap_buffer_on
	opponents.keeper_pass = v2_pass_to_keeper and not practice_mode and opposing_keeper.takes_back_pass()
	opponents.close_down = v2_close_down if player2.is_empty() else v2_mates_close_down   # player 2's team-mates as player 1's
	opponents.shot_wait = OutfieldTeam.SHOT_WAIT if v2_shot_delay else 0
	opponents.step(ball_motion,shooting,aftertouch,{"clock":frame,"keeper_holds":opposing_keeper.holds_ball(),
		"keeper_position":Vector2i(opposing_keeper.movement.fixed_position.x>>16,opposing_keeper.movement.fixed_position.y>>16),
		"enemy_keeper_x":456,"opponents":other,"opponent_owner":own_owner >= 0,"opponent_index":own_owner,
		"opponent_nearest_distance":nearest_distance,"last_touch_side":last_touch_side})
	opponent_events = opponents.events.duplicate(true)
	v2_ai_slide.after(self)
	for collision in opponents.collisions:
		var index := int(collision.index)-1
		if index < 0: continue
		var result: Dictionary = collision.state
		players[index].speed_fixed = int(result.speed_fixed)
		player_actors[index].requested_speed = int(result.requested_speed)
		player_actors[index].desired_direction = players[index].direction
		if result.interruption != "none": player_actors[index].interrupt(str(result.interruption))
		if not bool(result.owner):
			if index == controlled_index:
				has_ball = false
				trapped = false
			if index == passing_target:
				passing_target = -1
				receive_timer = 0
	for event in opponent_events:
		if event.kind == "automatic_aftertouch":
			automatic_aftertouch = true
			automatic_aftertouch_direction = opponents.actors[int(event.player)-1].automatic_direction
		if event.kind == "keeper_pass":   # player 2's
			opposing_keeper.back_pass = OriginalKeeperActor.BACK_PASS
			last_touch_side = 0
			last_kick_frame = frame
		if event.kind in ["contact","acquired","kick","pass","header"]:
			last_touch_side = 0
		if event.kind in ["acquired","header"]:
			has_ball = false
			trapped = false
			passing_target = -1
			receive_timer = 0
		if event.kind in ["kick","pass","header"]: last_kick_frame = frame
	# Keep the controlled player's cached visual state in sync after contact.
	pose = movement.pose

## The team-mate who steps out (v2_mates_close_down), as OutfieldTeam._goal_side: this side defends y 1391.
func _mate_closing() -> int:
	if practice_mode or not opponents_enabled or opposition_keeper_holds() or has_ball:
		return -1
	var loose := _loose_in_slide()
	if not loose and (not v2_mates_close_down or opponents.owner <= 0):
		return -1
	var ball_xy := Vector2i(ball_motion.position_fixed.x >> 16, ball_motion.position_fixed.y >> 16)
	var best := OutfieldTeam.CLOSE_RANGE * OutfieldTeam.CLOSE_RANGE
	var pick := -1
	for index in players.size():
		if index == controlled_index or index == v2_barred_index() or player_actors[index].interruption.mode != "normal" or player_actors[index].interruption.action_state != 0:
			continue
		var at := Vector2i(players[index].fixed_position.x >> 16, players[index].fixed_position.y >> 16)
		if not loose and 1391 - at.y > 1391 - ball_xy.y - OutfieldTeam.CLOSE_GOAL_SIDE:
			continue
		var d := (at - ball_xy).length_squared()
		if d < best:
			best = d
			pick = index
	return pick


## Nobody has the ball and the controlled player is in a slide (v2_mates_loose).
func _loose_in_slide() -> bool:
	return v2_mates_loose and v2_since_slide <= v2_loose_after and controlled_index == v2_slid and opponents.owner <= 0 and passing_target < 0 and not has_ball and not v2_keeper.holds_ball()


## The team-mate at a loose ball while the player slides: he turns up the pitch with it. False while he is still on his way.
func _mate_takes(index: int, actor: OriginalLocomotion, distance_squared: int) -> bool:
	var high := ball_motion.height_fixed >> 16
	if not _loose_in_slide() or high > 17 or int(player_contact_cooldowns[index]) > 0 or distance_squared > (400 if v2_mate_had == index else 81):
		return false
	actor.tick(Vector2.UP, false, actor.maximum_speed)
	BallControl.close_control(ball_motion, actor.fixed_position, actor.speed_fixed >> 16, actor.direction)
	last_touch_side = 1
	v2_mate_on_ball = index
	return true


func update_teammates() -> void:
	v2_since_slide = 0 if v2_slide.active() else mini(v2_since_slide + 1, 20000)
	if v2_slide.active():
		v2_slid = controlled_index
	v2_closer = _mate_closing()
	v2_mate_had = v2_mate_on_ball
	v2_mate_on_ball = -1
	var sector := Tactics.ball_sector(ball_motion.position_fixed)
	if passing_target >= 0:
		# $1a420 decrements the designated owner's receiver countdown before
		# contact/pursuit. Expiry clears the owner; it does not fabricate a catch.
		receive_timer -= 1
		if receive_timer <= 0:
			passing_target = -1
			pass_kind = "expired_recipient"
	var owner_role := controlled_index + 1 if has_ball else (passing_target + 1 if passing_target >= 0 else -1)
	var moved_count := 0
	for index in range(players.size()):
		if index == controlled_index:
			continue
		var actor: OriginalLocomotion = players[index]
		if v2_slide.active() and v2_slide.movement == actor:
			continue   # v2: control has gone to another man, but his slide moves him until it is over (29 Dec: he ran as well, twice as fast, and it never ended)
		if player_actors[index].interruption.mode != "normal":
			player_actors[index].tick_action(ball_motion,shooting,aftertouch,{})
			player_actors[index].animate()
			continue
		var through_way := through.runner_way(self, index)
		if through_way >= 0:   # v2: his run on to a through ball
			actor.tick_direction(through_way, through.runner_speed(actor.maximum_speed))
			player_actors[index].desired_direction = through_way
			player_actors[index].requested_speed = through.runner_speed(actor.maximum_speed)
			continue
		if index == passing_target or index == v2_closer:
			var state: Dictionary = pursuit_states[index].duplicate()
			state.direction = actor.direction
			state.speed = actor.speed_fixed >> 16
			state.maximum = actor.maximum_speed
			state.requested_speed = actor.maximum_speed
			var position := Vector2i(actor.fixed_position.x >> 16, actor.fixed_position.y >> 16)
			var ball_pixels := Vector2i(ball_motion.position_fixed.x >> 16, ball_motion.position_fixed.y >> 16)
			var delta := ball_pixels - position
			if index == v2_closer and index != passing_target and _mate_takes(index, actor, delta.length_squared()):
				continue
			var metrics := Pursuit.ball_metrics(ball_motion.velocity_fixed)
			state = Pursuit.update(position, ball_motion.position_fixed, ball_motion.velocity_fixed,
				ball_motion.height_fixed, delta.x * delta.x + delta.y * delta.y,
				int(metrics.direction), int(metrics.speed_word), state)
			pursuit_states[index] = state
			actor.tick(Vector2(Locomotion.VECTORS[int(state.desired_direction)]), false, int(state.requested_speed))
			continue
		var enemy_possession := opposition_keeper_holds() or (opponents_enabled and not practice_mode and opponents.owner >= 0)
		var destination := Tactics.target(formation.roles,index+1,sector,1,owner_role,enemy_possession)
		var position := Vector2i(actor.fixed_position.x>>16,actor.fixed_position.y>>16)
		var ball_pixels := Vector2i(ball_motion.position_fixed.x>>16,ball_motion.position_fixed.y>>16)
		var delta := ball_pixels-position
		var state: Dictionary = pursuit_states[index].duplicate()
		state.speed = actor.speed_fixed>>16
		state.maximum = actor.maximum_speed
		state.player_index = index+1
		state.tested_index = frame%25
		state.moved_count = moved_count
		state = FormationMotion.ordinary(position,destination,ball_pixels,ball_motion.height_fixed,last_touch_side == 1,state,
			Vector2i(BallMotion.signed_word(delta.x*delta.x),BallMotion.signed_word(delta.x*delta.x+delta.y*delta.y)))
		moved_count = int(state.moved_count)
		pursuit_states[index] = state
		actor.tick_direction(int(state.desired_direction),int(state.requested_speed))
		player_actors[index].desired_direction = int(state.desired_direction)
		player_actors[index].requested_speed = int(state.requested_speed)

func auto_activate_nearest(input_direction: int = -1) -> bool:
	if integer_ball_distance_squared() > 2500 or (ball_motion.height_fixed>>16) > 22:
		has_ball = false
		trapped = false
	if has_ball or trapped:
		control_switch_reason = "retained possession"
		return false
	if raised_contact_timer > 0 or passing_target >= 0 or opposition_keeper_holds():
		control_switch_reason = "contact/pass/keeper state"
		return false
	var ball_pixels := Vector2i(ball_motion.position_fixed.x>>16,ball_motion.position_fixed.y>>16)
	var candidates: Array = []
	var ordered: Array = []
	var contact := -1
	var contact_distance := 0x7fffffff
	var height := ball_motion.height_fixed>>16
	var radius := 81 if height <= 17 else 64
	for index in range(players.size()):
		var position := Vector2i(players[index].fixed_position.x>>16,players[index].fixed_position.y>>16)
		var distance := (ball_pixels-position).length_squared()
		var action_state: int = player_actors[index].interruption.action_state
		candidates.append({"position":position,"distance_squared":distance,"active":action_state == 0 and index != v2_barred_index(),"action_state":action_state,"field_40e":false})
		ordered.append(index)
		if action_state == 0 and height <= 22 and distance <= radius and int(player_contact_cooldowns[index]) == 0 and distance < contact_distance:
			contact = index
			contact_distance = distance
	ordered.sort_custom(func(a,b):
		if candidates[a].active != candidates[b].active: return candidates[a].active
		return int(candidates[a].distance_squared) < int(candidates[b].distance_squared))
	var selected: int
	if contact >= 0:
		selected = contact # Normal low-ball acquisition also hands over control.
		control_switch_reason = "reachable loose ball"
	else:
		var metrics := Pursuit.ball_metrics(ball_motion.velocity_fixed)
		selected = ControllerChoice.select(candidates,controlled_index,int(ordered[0]),int(ordered[1]),ball_pixels,input_direction,int(metrics.direction))
		control_switch_reason = "original controller selection"
		if v2_nearest_control and candidates[int(ordered[0])].active:
			var nearest := int(ordered[0])
			var current_distance := sqrt(float(candidates[controlled_index].distance_squared))
			var nearest_distance := sqrt(float(candidates[nearest].distance_squared))
			if not candidates[controlled_index].active or nearest_distance + NEAREST_MARGIN < current_distance:
				selected = nearest
			else:
				selected = controlled_index
			control_switch_reason = "v2 nearest to the ball"
	if selected == v2_barred_index() and candidates[int(ordered[0])].active:
		selected = int(ordered[0])
		control_switch_reason = "v2 the taker can't play it twice"
	if selected == controlled_index: return false
	controlled_index = selected
	movement = players[selected]
	player = movement.position_pixels()
	facing = movement.facing_vector()
	pose = movement.pose
	contact_cooldown = int(player_contact_cooldowns[selected])
	previous_input_direction = -1
	return true

## v2 option match/keeper_roll (owner, 14 Dec: "when the keeper has the ball he should be able
## to roll it out to a defender"): while the human side's keeper holds the ball, a press of fire
## rolls it along the ground to the team-mate the stick points at (the original's recipient
## table, as an outfield pass), or with no stick the nearest one up the field. Left alone, he
## kicks it long as in the original (the original's own throw needs its controlled-keeper set-up,
## not traced here). The pass is the outfield players' own (pass_to: along the ground with low
## hops under 10 px; a pure roll stops after 60 px, the ground taking a tenth of its speed an
## update). v2's.
var v2_keeper_roll := false
var _roll_fire_was := false
const ROLL_MODES := ["holding_start", "holding_delay", "run_up_start", "run_up", "distribution_start", "clearance_turn"]

func _v2_keeper_roll(input_direction: int) -> bool:
	var k := v2_keeper
	var from: Vector2i = k.movement.fixed_position
	var upfield := 0 if (from.y >> 16) > 696 else 4
	var direction := input_direction if input_direction >= 0 else upfield
	var candidates: Array = []
	for index in players.size():
		candidates.append({"position_fixed": players[index].fixed_position})
	var chosen := BallControl.select_recipient(from, ball_motion.position_fixed, candidates, direction)
	if chosen < 0:
		var best := 0x7fffffff
		for index in players.size():
			var d: Vector2i = (players[index].fixed_position - from) / 65536
			if d.x * d.x + d.y * d.y < best:
				best = d.x * d.x + d.y * d.y
				chosen = index
	if chosen < 0:
		return false
	var recipient: OriginalLocomotion = players[chosen]
	ball_motion.height_fixed = 0
	if not BallControl.pass_to(ball_motion, from, recipient.fixed_position, recipient.speed_fixed >> 16, recipient.direction):
		return false
	ball_motion.gravity = 0x0d84               # free ball again ($19f3a)
	k.cooldown = 10
	k.requested_speed = 0
	k.desired_direction = BallControl.direction_sector((recipient.fixed_position - from) / 65536)
	k._begin_release_wait()
	passing_target = chosen
	receive_timer = 100
	pass_kind = "original_recipient"
	has_ball = false
	last_touch_side = 1
	last_kick_frame = frame
	return true

func check_pass_reception() -> void:
	if passing_target < 0 or opposition_keeper_holds():
		return
	if player_actors[passing_target].interruption.action_state != 0: return
	var recipient: OriginalLocomotion = players[passing_target]
	var delta := Vector2i(ball_motion.position_fixed.x >> 16,ball_motion.position_fixed.y >> 16) - Vector2i(recipient.fixed_position.x >> 16,recipient.fixed_position.y >> 16)
	var height := ball_motion.height_fixed >> 16
	var radius_squared := 81 if height <= 17 else 64
	if delta.x * delta.x + delta.y * delta.y > radius_squared or height > 22:
		return
	# $1a44e/$1ac32: low-ball recipient acquires possession and the team's
	# controller. Full opponent interception/action-state arbitration is pending.
	controlled_index = passing_target
	passing_target = -1
	receive_timer = 0
	movement = recipient
	player = movement.position_pixels()
	facing = movement.facing_vector()
	pose = movement.pose
	contact_cooldown = 0
	has_ball = true
	last_touch_side = 1

## v2: the original controlled owner's dribble ($1ac52 close test, $1af68 move). Within 11 px:
## no stick traps the ball at the feet; while already on the ball with the stick unchanged, the
## player only runs until the ball is back within 8 px; the stick within one direction of the
## facing touches it ahead in the stick's direction; a sharper turn pulls it back to the feet.
## v2 option match/star_control: a star (v2_stars[slot], rated 85 and over, set by the view) keeps the ball much closer and turns
## with it (scripts/match/v2_star_touch.gd). v2_stars[slot] is 0 (under 85), 1 (85-86), 2 (87-89) or 3 (90 and over).
const StarTouch = preload("res://scripts/match/v2_star_touch.gd")
var v2_stars: Array = []

static func star_grade(rating: int) -> int:
	return 3 if rating >= 90 else (2 if rating >= 87 else (1 if rating >= 85 else 0))

func _v2_star_on_ball() -> int:
	return int(v2_stars[controlled_index]) if controlled_index < v2_stars.size() else 0

func _v2_dribble_touch(input_direction: int) -> void:
	var speed := movement.speed_fixed >> 16
	var previous := v2_dribble_frame == frame - 1
	v2_dribble_frame = frame
	var grade := _v2_star_on_ball()
	if input_direction < 0:
		BallControl.close_control(ball_motion, movement.fixed_position, speed, movement.direction)
	elif grade > 0 and StarTouch.turns(grade, movement.direction, input_direction):
		StarTouch.touch(ball_motion, movement.fixed_position, speed, input_direction, grade)
	elif grade == 0 and previous and input_direction == v2_dribble_direction and integer_ball_distance_squared() > 64:
		pass
	elif ((input_direction - movement.direction + 1) & 7) < 3:
		BallControl.running_touch(ball_motion, movement.fixed_position, speed, input_direction)
	else:
		BallControl.pull_back(ball_motion, movement.fixed_position, speed, movement.direction)
	v2_dribble_direction = input_direction


func integer_ball_distance_squared() -> int:
	var delta := Vector2i(ball_motion.position_fixed.x >> 16, ball_motion.position_fixed.y >> 16) - Vector2i(movement.fixed_position.x >> 16, movement.fixed_position.y >> 16)
	return delta.x * delta.x + delta.y * delta.y

## v2: v1's verified OriginalBallBoundaries handles the ball at every line: touchlines,
## end lines, posts, bar, nets and goals. Its events (touchline, end_line, goal) drive v2's
## simplified restarts (scripts/match/match_flow.gd) until the original restart sequences are
## integrated. The lab edge handling is then off.
## A ball in a keeper's hands is carried, not in play at the lines: a keeper standing on his
## line holds it at y 0-1, which would otherwise give a corner, goal kick or goal after a
## catch (owner playtest 25 Nov). Assumed from the footage, where saves give no restart.
## v2: one update of the ball alone (the shoot-out's pause after a kick, MatchFlow: the owner, 12 Dec,
## "it would only go in a few pixels and not hit the net"): it flies on into the net, or on out
## of play, as in a match; nobody else moves.
func v2_ball_only_tick() -> void:
	var previous_position := ball_motion.position_fixed
	var previous_velocity := ball_motion.velocity_fixed
	ball_motion.tick()
	if v2_goal_frame:
		_v2_goal_frame(previous_position, previous_velocity)

## v2 option match/bar_rebound (owner, 13 Dec: "odd goals where the ball does not go in the goal
## and hit the net"; found with tests/goal_probe.gd): the original's crossbar impact ($after_impact
## "bar") gives a goal whenever the ball comes down off the bar, even when the bounce sends it back
## onto the pitch, where it then plays on as the goal is celebrated. With this on, a goal off the bar
## needs the ball still heading into the goal; one bouncing back out is a rebound, play on.
var v2_bar_rebound := false
var _v2_tip_frame := -1000   # the keeper's last tip (V2Woodwork leaves a tipped ball alone)
var v2_dead_ball := -1000    # the last free kick, penalty or goal kick (MatchFlow): V2Woodwork never lifts those onto the bar
var _v2_dip_kick := -1       # the kick V2Woodwork.dip last looked at: once a shot


## V2Woodwork: after a keeper's tip the ball is his, so the shooter's curl on it ends (it bent the ball past the post).
func _v2_note_tip() -> void:
	if "tipped" in keeper_events or "tipped" in v2_home_keeper_events:
		_v2_tip_frame = frame
		if V2Woodwork.on:
			aftertouch.remaining = 0


func _v2_goal_frame(previous_position: Vector2i, previous_velocity: Vector2i) -> bool:
	if opposing_keeper.holds_ball() or v2_keeper.holds_ball():
		return true
	var status_before := int(v2_boundary.get("status", 0))
	var a_shot := absi(frame - _v2_tip_frame) > 60
	if a_shot:
		if _v2_dip_kick != last_kick_frame and V2Woodwork.close(ball_motion, v2_boundary):
			_v2_dip_kick = last_kick_frame
			V2Woodwork.dip(ball_motion, frame, absi(last_kick_frame - v2_dead_ball) > 2)
	v2_boundary = OriginalBallBoundaries.step(ball_motion, previous_position, previous_velocity, v2_boundary)
	if a_shot:
		V2Woodwork.drop(ball_motion, previous_velocity, v2_boundary, frame)
	if v2_bar_rebound and status_before < 3 and "goal" in v2_boundary.events:
		var top := (ball_motion.position_fixed.y >> 16) < 696
		var outwards := ball_motion.velocity_fixed.y > 0 if top else ball_motion.velocity_fixed.y < 0
		if outwards:
			v2_boundary.status = 0
			v2_boundary.events.erase("goal")
			v2_boundary.events.append("rebound")
	v2_events.append_array(v2_boundary.events)
	for sound in v2_boundary.sounds:
		v2_sounds.append([3, int(sound)])
	return true

func state() -> Dictionary:
	var team: Array = []
	for actor in players:
		team.append([actor.fixed_position.x,actor.fixed_position.y,actor.speed_fixed,actor.direction,actor.pose])
	return {"automatic_aftertouch":automatic_aftertouch,"automatic_aftertouch_direction":automatic_aftertouch_direction,"opponents":opponents.state() if opponents_enabled else {},"opponent_events":opponent_events.duplicate(true),"frame": frame, "player": [player.x, player.y], "ball": [ball.x, ball.y],
		"ball_velocity": [ball_velocity.x, ball_velocity.y], "direction": movement.direction,
		"speed_fixed": movement.speed_fixed, "position_fixed": [movement.fixed_position.x, movement.fixed_position.y], "pose": pose, "trapped": trapped,
		"ball_fixed": [ball_motion.position_fixed.x,ball_motion.position_fixed.y], "ball_velocity_fixed": [ball_motion.velocity_fixed.x,ball_motion.velocity_fixed.y],
		"ball_height_fixed": ball_motion.height_fixed,"ball_vertical_velocity_fixed": ball_motion.vertical_velocity_fixed,"contact_cooldown":contact_cooldown,
		"controlled_index":controlled_index,"passing_target":passing_target,"pass_kind":pass_kind,"team":team,
		"fire_ticks":fire_ticks,"has_ball":has_ball,"aftertouch_remaining":aftertouch.remaining,"random_words":[shooting.random_words.x,shooting.random_words.y,shooting.random_words.z],
		"receive_timer": receive_timer, "pursuit_states": pursuit_states.duplicate(true),"keeper":opposing_keeper.state(),
		"keeper_events":keeper_events.duplicate(),"last_touch_side":last_touch_side,"last_kick_frame":last_kick_frame}


## v2 (keeper_rush): a side's outfield players' pixel positions, for its keeper's one-on-one test.
func _v2_defenders(movements: Array) -> Array:
	var out := []
	for m in movements:
		if m != null:
			out.append(Vector2i(m.fixed_position.x >> 16, m.fixed_position.y >> 16))
	return out
