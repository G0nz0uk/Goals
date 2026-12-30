class_name OriginalKeeperActor
extends RefCounted
## Research integration of recovered keeper kernels. Match-wide referee events,
## special-action catch overlays remain separate.
const Kernel = preload("res://scripts/original_goalkeeper.gd")
const KeeperMovement = preload("res://scripts/original_keeper_locomotion.gd")
const KeeperAnimation = preload("res://scripts/original_keeper_animation.gd")
const BallControl = preload("res://scripts/original_ball_control.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
var movement := KeeperMovement.new()
var animation := KeeperAnimation.new()
var side := 0
## v2 (owner, 7 Dec: too many goals): the squared reach of a save, 144 (12 pixels) in the
## original ($19416); GoalSimulation.keeper_reach sets it for both keepers.
var save_reach := 144
var skill := 90 # Captured Aberdeen keeper +$18c; maximum +$17c=245.
var mode := "normal"
var save_kind := "low"
var save_caught := false
var lateral := 0
var timer := 0
var cooldown := 0
var crossing := -1
var desired_direction := 4
var requested_speed := 0
var quadrant := -1
var pursuit_timer := 0
var destination := Vector2i.ZERO
var waypoint_state: Dictionary = {}
var events: Array = []
var pose := 564
var anchor := Vector2i(8,17)
var ball_draw_order := 0
var match_event_active := false
var match_release_ticks := 0
var control_counter := 0
var catch_callback: Callable
var decision_owner := false
var decision_receive_timer := 0
var hold_state: Dictionary = {}
var distribution_table: Dictionary = {}
var receiver_requests: Array = []
var distribution_active := false

func action_state() -> int:
	return 8 if holds_ball() or distribution_active else 0

func _init(team_side: int = 0) -> void:
	side = team_side
	movement.maximum_speed = 245
	movement.fixed_position = Vector2i(456 << 16,(6 if side == 0 else 1386) << 16)
	movement.direction = 4 if side == 0 else 0
	desired_direction = movement.direction
	pose = 560 + movement.direction

func holds_ball() -> bool:
	return mode in ["holding_start","holding_delay","outside_wait","outside_release","run_up_start","run_up","distribution_start","distribution_turn","clearance_turn","controlled_pending","controlled_hold","distribution_pending"] or (mode in ["save","recovery"] and save_caught)

func _controlled_hold(ball: OriginalBallMotion, context: Dictionary, random) -> void:
	var controller: Dictionary = context.controller
	hold_state.merge({"maximum":movement.maximum_speed,"desired_direction":desired_direction,"requested_speed":requested_speed,"button_clock":int(controller.held_ticks)},true)
	hold_state = Kernel.controlled_hold(_pixels(),side,movement.phase,int(controller.direction),int(controller.fire_word)!=0,hold_state)
	desired_direction = int(hold_state.desired_direction)
	requested_speed = int(hold_state.requested_speed)
	controller.held_ticks = int(hold_state.button_clock)
	if hold_state.route=="pass_selection":
		if context.has("teammates"): _select_distribution(ball,context,random,true)
		else:
			mode = "distribution_pending"
			events.append("pass_request")
	elif hold_state.route=="clearance":
		desired_direction = BallControl.direction_sector(Vector2i(456,1391 if side==0 else 0)-_pixels())
		mode = "clearance_turn"
		_controlled_clear(ball,context,random)

func _controlled_clear(ball: OriginalBallMotion, context: Dictionary, random) -> void:
	if movement.direction!=desired_direction: return
	_clear(ball,random)
	if bool(context.get("controlled_keeper",false)) and context.has("touch"): context.touch.begin(desired_direction)
	_begin_release_wait()

func _pixels() -> Vector2i:
	return Vector2i(movement.fixed_position.x >> 16,movement.fixed_position.y >> 16)

func _motion_state() -> Dictionary:
	return {"speed":movement.speed_fixed >> 16,"direction":movement.direction,"maximum":movement.maximum_speed,
		"desired_direction":desired_direction,"requested_speed":requested_speed,"quadrant":quadrant,"timer":pursuit_timer}

func _use_motion(state: Dictionary) -> void:
	desired_direction = int(state.desired_direction)
	requested_speed = int(state.requested_speed)
	quadrant = int(state.quadrant)
	pursuit_timer = int(state.get("timer",pursuit_timer))

func _target(ball: OriginalBallMotion, where: Vector2i) -> void:
	_use_motion(Kernel.target_motion(_pixels(),where,Vector2i(ball.position_fixed.x >> 16,ball.position_fixed.y >> 16),_motion_state()))

func _home(ball: OriginalBallMotion, project: bool = false) -> void:
	_target(ball,Kernel.target(ball.position_fixed,ball.velocity_fixed,side,project))

func _crossing_target(ball: OriginalBallMotion) -> void:
	if crossing < 0: _home(ball)
	else: _target(ball,Vector2i(crossing,6 if side == 0 else 1386))

func _drift() -> void:
	var result := Kernel.drift(movement.fixed_position.x,lateral)
	movement.fixed_position.x = int(result.position)
	lateral = int(result.lateral)

## v2 option match/keeper_tips (owner, 29 Nov: now and then a diving save should push the ball
## round the post for a corner instead of always catching it). Not in the original, whose
## catch ($1a02a, Kernel.catch_ball) either holds the ball or, failing, halves its speed and
## knocks it back out (skill / 110) or lets it carry on, with a random sideways spread.
## With tip_chance above 0, a diving catch of a hard (TIP_SPEED px per update or more), wide
## (TIP_WIDE px or more from the goal's middle) shot is turned into a tip, tip_chance % of the
## time: the ball goes on towards the goal line, slowed, and out past the post on its own side
## (TIP_PAST), so the keeper's touch gives a corner. The extra random number is only drawn when
## the option is on, so with it off every save is the original's. All the values are v2's
## choices. Static: keepers are made afresh at restarts.
static var tip_chance := 0
## v2 option match/keeper_rush (owner, 13 Dec: "make some keepers come off their line a bit to
## meet the ball, better keepers might do this ... if it's a 1 on 1 ... the keeper might try and
## get to the ball and run towards it"). The original's keeper stays on his line (home) until
## the ball is in his box (close_play). With this on, in a one-on-one (an opponent has the ball
## within RUSH_DEPTH of the goal line, plus up to RUSH_SKILL more for a better keeper (skill over
## RUSH_FROM), within RUSH_WIDE of the goal's middle, and none of the keeper's own outfield
## players is between the ball and the goal: within RUSH_COVER either side of the ball and nearer
## the goal line), he runs at the ball (the pursuit the original uses in his box), and his box's
## own play takes over as the ball comes in. No random numbers are drawn, so it changes nothing
## else. All figures are v2's. First try (200 px, no defender test) brought keepers out 140 times
## a match and let in more goals (keeper_rush_probe.gd).
## 18 Dec (the owner agreed: every keeper, "weaker ones coming out later and not as far"; on by default): below
## RUSH_FROM the reach and the setting-off line shrink with the skill to RUSH_WEAK and RUSH_WEAK_START at
## RUSH_LOW and under (Fourth Division's keepers are 80-86). v2's figures.
static var rush := false
## v2 option match/keeper_gathers (owner, 22 Dec: "the keeper came out to collect and he never seems to be able to grab the ball ...
## sometimes he should be able to"): the original's roll at a loose ball in his box (Kernel.catch_ball) holds it every time straight in
## front of him but about one time in five at his full reach, and knocks it back out otherwise. With this on he first has a chance of
## holding a ball that isn't hit hard (under TIP_SPEED), GATHER_LOW % at a keeping skill of RUSH_LOW or less, a point more for
## each point over it, up to GATHER_HIGH; then the original's roll. The extra random number is drawn only with it on. v2's figures.
static var gathers := false
const GATHER_LOW := 45
const GATHER_HIGH := 70


func _gathers(ball: OriginalBallMotion, random) -> bool:
	if not gathers or (Vector2(ball.velocity_fixed) / 65536.0).length() >= TIP_SPEED:
		return false
	if random.next_word() % 100 >= clampi(GATHER_LOW + skill - RUSH_LOW, GATHER_LOW, GATHER_HIGH):
		return false
	events.append("contact")
	events.append("caught")
	events.append("gathered")
	match_event_active = true
	if catch_callback.is_valid(): catch_callback.call()
	return true


## v2 option match/keeper_wide (the owner agreed, 22 Dec: "push loose balls wide when he can't hold them"): the original knocks a loose
## ball he can't hold back where it came from, often to an opponent in front of goal. With this on it goes to the side of the goal it is
## on, a little upfield so it never goes into his own net, and up over the attackers. No random numbers are drawn. Whole numbers (LAN).
## Tried 22 Dec, some 650-950 loose balls each in a crowded box: a shot followed 18 % of the original's knocks (roughly copied), 31 % of
## short pushes along the ground, 19 % of hard ones and 5 % of these. v2's figures.
static var wide := false
const WIDE_ACROSS := 294912   # 16.16 px an update: 4.5 across,
const WIDE_OUT := 98304       # 1.5 upfield
const WIDE_UP := 130000       # and up, a little more than a chip


func _push_wide(ball: OriginalBallMotion) -> void:
	if not wide or not events.has("deflected") or events.has("tipped"):
		return
	var across := WIDE_ACROSS if (ball.position_fixed.x >> 16) >= TIP_CENTRE else -WIDE_ACROSS
	ball.velocity_fixed = Vector2i(across, WIDE_OUT if side == 0 else -WIDE_OUT)
	ball.vertical_velocity_fixed = WIDE_UP
	events.append("wide")
const RUSH_LOW := 80
const RUSH_WEAK := 110
const RUSH_WEAK_START := 80
const RUSH_DEPTH := 170
const RUSH_SKILL := 100    # 23 Dec (owner: "good goalkeepers need to come out earlier"): was 50 (with 20 a point)
const RUSH_POINT := 25     # px for each point over RUSH_GOOD: at 95 195, Mickmard (96) 220, Raou (100) 270; before, 170, 190 and 220
const RUSH_GOOD := 94
const RUSH_FROM := 95      # keepers from this skill up come out the soonest (skill is the keeping skill / 2; english.tms 88-96, national.tms 85-97)
const RUSH_START := 130    # px from the line: he only sets off to meet a run arriving here or further out
var _rushing := false      # set off (_rush_at): carries on in closer while it stays a one-on-one
const RUSH_WIDE := 130
const RUSH_DIVE := 30      # px: he dives at the ball from this close
const RUSH_COVER := 100   # second try: 70 still brought them out 110 times a match


## v2 option match/no_double_touch: he took a goal kick and may not play the ball again until somebody else
## has (MatchFlow._bar_taker): he goes back to his line. False: the original's.
var barred := false


func _rush_at(ball_pixels: Vector2i, defenders: Array) -> bool:
	_rushing = _rush_test(ball_pixels, defenders)
	return _rushing


func _rush_test(ball_pixels: Vector2i, defenders: Array) -> bool:
	if absi(ball_pixels.x - 456) > RUSH_WIDE:
		return false
	var reach := RUSH_DEPTH + (clampi((skill - RUSH_GOOD) * RUSH_POINT, 0, RUSH_SKILL) if skill >= RUSH_FROM else 0)
	var start := RUSH_START
	if skill < RUSH_FROM:
		var worse := mini(RUSH_FROM - skill, RUSH_FROM - RUSH_LOW)
		reach -= (RUSH_DEPTH - RUSH_WEAK) * worse / (RUSH_FROM - RUSH_LOW)
		start -= (RUSH_START - RUSH_WEAK_START) * worse / (RUSH_FROM - RUSH_LOW)
	var from_line := ball_pixels.y if side == 0 else 1391 - ball_pixels.y
	if from_line < 0 or from_line > reach or (from_line < start and not _rushing):
		return false
	for d in defenders:
		var dp: Vector2i = d
		var d_line := dp.y if side == 0 else 1391 - dp.y
		if d_line < from_line and absi(dp.x - ball_pixels.x) < RUSH_COVER:
			return false   # a defender covers: no one-on-one
	return true
const TIP_SPEED := 4.0
const TIP_WIDE := 20
const TIP_PAST := [396, 516]     # outside the posts' frame (x 404-508, OriginalBallBoundaries)
const TIP_CENTRE := 456
## 8 Dec (the owner agreed; on by default): a tip can also go over the bar, or onto the post or the
## bar, where the original's frame (OriginalBallBoundaries: posts at x 404-412 and 500-508 up to
## 28 high, the bar 28-36 high) bounces it. A high shot (TIP_HIGH or more up) may be tipped even
## when central; it goes over the bar (TIP_OVER_BAR in 100) or onto it; a low wide shot goes round
## the post or, TIP_ON_POST in 100, onto it. The ball is aimed to be at the chosen height as it
## reaches the goal line (_lift). v2's figures.
const TIP_HIGH := 18
const TIP_OVER_BAR := 75
const TIP_ON_POST := 25
const TIP_POSTS := [408, 504]    # the posts' middles
const TIP_HEIGHTS := {"over": 46, "bar": 32, "post": 12, "post_out": 12, "round": -1}

func _try_catch(ball: OriginalBallMotion, random) -> bool:
	var result := Kernel.catch_ball(ball.position_fixed,ball.velocity_fixed,ball.vertical_velocity_fixed,_pixels().x,skill,cooldown,random)
	if result.caught and _tip_shot(ball) and random.next_word() % 100 < tip_chance:
		var roll: int = random.next_word() % 100
		var kind := "round"
		if (ball.height_fixed >> 16) >= TIP_HIGH:
			kind = "over" if roll < (V2Woodwork.OVER_BAR if V2Woodwork.on else TIP_OVER_BAR) else "bar"
		elif V2Woodwork.on and roll < V2Woodwork.POST_OUT:
			kind = "post_out"
		elif roll < (V2Woodwork.ON_POST if V2Woodwork.on else TIP_ON_POST):
			kind = "post"
		result = _tip(ball, kind)
		events.append("tipped")
		events.append("tipped_" + kind)
	events.append("contact")
	ball.velocity_fixed = result.velocity
	ball.vertical_velocity_fixed = int(result.vertical_velocity)
	cooldown = int(result.cooldown)
	if result.caught:
		match_event_active = true
		events.append("caught")
		if catch_callback.is_valid(): catch_callback.call()
	elif int(result.save_count) > 0: events.append("deflected")
	return bool(result.caught)

## A diving save at a hard, wide shot (see tip_chance).
func _tip_shot(ball: OriginalBallMotion) -> bool:
	if tip_chance <= 0 or mode != "save" or not save_kind in ["high_diving", "low_diving"]:
		return false
	var v := Vector2(ball.velocity_fixed) / 65536.0
	return v.length() >= TIP_SPEED and (absi((ball.position_fixed.x >> 16) - TIP_CENTRE) >= TIP_WIDE or (ball.height_fixed >> 16) >= TIP_HIGH)


## The tip: straight at a point on the goal line just past the post on the ball's side, at
## TIP_SLOW of the shot's speed (TIP_MIN to TIP_MAX px per update), with a little lift as the
## original's deflections have. Not caught; cooldown 15 as the original's deflection, so the
## diving keeper doesn't take it again. (7 Dec, owner: "when the keeper tipped the ball out it was
## 100 miles per hour": it was sent across to the post in the updates left before the line, very
## fast when the keeper was near it.) v2's figures.
const TIP_SLOW := 0.45
const TIP_MIN := 1.5
const TIP_MAX := 3.5

func _tip(ball: OriginalBallMotion, kind := "round") -> Dictionary:
	var p := Vector2(ball.position_fixed) / 65536.0
	var v := Vector2(ball.velocity_fixed) / 65536.0
	var line := 0.0 if side == 0 else 1391.0
	var out := 1 if p.x >= TIP_CENTRE else 0
	var aim := Vector2(float(TIP_PAST[out]), line)
	match kind:
		"post", "post_out": aim.x = float(TIP_POSTS[out])
		"over", "bar": aim.x = clampf(p.x, 420.0, 492.0)   # straight back over, inside the posts
	var speed := clampf(v.length() * TIP_SLOW, TIP_MIN, TIP_MAX)
	var vel := (aim - p).normalized() * speed if aim.distance_to(p) > 0.5 else Vector2(0, signf(line - p.y) * speed)
	var vi := Vector2i(int(vel.x * 65536.0), int(vel.y * 65536.0))
	var lift: int = ball.vertical_velocity_fixed + 30000
	if int(TIP_HEIGHTS[kind]) >= 0:
		lift = _lift(ball, vi, line, int(TIP_HEIGHTS[kind]))
	if V2Woodwork.on and kind in ["bar", "post", "post_out"]:
		# The option more_woodwork: the nearest spot on the bar or post, to the one aimed at, that sends the ball where it should go.
		# From far out no height suits the post, so a few plain lifts are tried too.
		var want := "out" if kind == "post_out" else "back"
		var found := false
		for off in [0, 1, -1, 2, -2, 3, -3, 4, -4]:
			var v2 := vi
			var height := int(TIP_HEIGHTS[kind])
			if kind == "bar":
				height += off
			else:
				var vel2 := (aim + Vector2(off, 0) - p).normalized() * speed
				v2 = Vector2i(int(vel2.x * 65536.0), int(vel2.y * 65536.0))
			for l2 in [_lift(ball, v2, line, height)] + ([] if kind == "bar" else [30000, 0, 70000]):
				if V2Woodwork.outcome(ball, v2, l2) == want:
					vi = v2
					lift = l2
					found = true
					break
			if found:
				break
	return {"caught": false, "velocity": vi, "vertical_velocity": lift, "cooldown": 15, "save_count": 1}


## The upward speed that has the ball `height` px up when it reaches the goal line (y = line),
## found by trying the flight (OriginalBallMotion's own steps) and halving the range.
static func _lift(ball: OriginalBallMotion, vel: Vector2i, line: float, height: int) -> int:
	var lo := -262144
	var hi := 1048576
	for i in 18:
		var mid: int = (lo + hi) / 2
		if _height_at_line(ball, vel, mid, line) < height:
			lo = mid
		else:
			hi = mid
	return hi


static func _height_at_line(ball: OriginalBallMotion, vel: Vector2i, vz: int, line: float) -> int:
	var b := OriginalBallMotion.new()
	b.position_fixed = ball.position_fixed
	b.height_fixed = ball.height_fixed
	b.velocity_fixed = vel
	b.vertical_velocity_fixed = vz
	b.gravity = ball.gravity if ball.gravity != 0 else 0x0d84
	b.bounce_multiplier = ball.bounce_multiplier
	b.friction_shift = ball.friction_shift
	var down := line > 696.0
	for t in 200:
		b.tick()
		var y := b.position_fixed.y / 65536.0
		if (down and y >= line) or (not down and y <= line):
			return b.height_fixed >> 16
	return -1


func _clear(ball: OriginalBallMotion, random) -> void:
	var result := Kernel.clearance(_pixels(),movement.speed_fixed,1415 if side == 0 else -24,random)
	ball.velocity_fixed = result.velocity
	ball.vertical_velocity_fixed = int(result.vertical_velocity)
	movement.speed_fixed = int(result.speed_fixed)
	cooldown = int(result.cooldown)
	requested_speed = 0
	ball.gravity = 0x0d84 # $19f3a -> $9bfe restores free-ball integration.
	events.append("clearance")

func _holding_start(ball: OriginalBallMotion) -> void:
	var entering := mode != "holding_start"
	mode = "holding_start"
	if entering:
		movement.phase = 0
		requested_speed = 0
		ball.gravity = 0 # $19b0a -> $9bf8 freezes integration while carried.
	var bounds := Kernel.holding_bounds(movement.fixed_position,ball.position_fixed,movement.direction,movement.speed_fixed >> 16,side)
	ball.position_fixed = bounds.ball
	movement.direction = int(bounds.direction)
	if bounds.route == "outside":
		control_counter = -1
		mode = "outside_wait"
		timer = 4
	elif bounds.route == "stopped":
		control_counter = 1
		mode = "holding_delay"
		timer = 4

func _begin_release_wait() -> void:
	control_counter = 2
	ball_draw_order = 68 # $19f3e -> $9e2a, for both throw and clearance.
	mode = "release_wait"
	movement.phase = 0 # $19f36 resets the restored normal animation.
	timer = 24
	if match_event_active: match_release_ticks = 2

func _start_save(ball: OriginalBallMotion, metrics: Dictionary, context: Dictionary, random, distance: int) -> void:
	var x := Kernel.crossing_x(ball.position_fixed,ball.velocity_fixed,_pixels().y)
	if x < 0: x = Kernel.crossing_x(ball.position_fixed,ball.velocity_fixed,0 if side == 0 else 1391)
	if x < 0:
		_home(ball)
		return
	x = Kernel.adjust_crossing(x,int(metrics.speed_word),skill,int(context.get("elapsed",25))+int(context.get("keeper_clock_bias",0)),random)
	var start := Kernel.dive_start(x,_pixels().x,ball.velocity_fixed.y,ball.vertical_velocity_fixed,ball.height_fixed,int(metrics.speed_word))
	lateral = int(start.lateral)
	var lateral_word := Motion.signed_word(lateral >> 16)
	save_kind = ("high_standing" if lateral_word == 0 else "high_diving") if start.high else ("low" if lateral_word == 0 else "low_diving")
	save_caught = false
	mode = "save"
	if lateral_word != 0:
		desired_direction = (3 if side == 0 else 1) if lateral_word > 0 else (5 if side == 0 else 7)
	elif start.high:
		desired_direction = BallControl.direction_sector(Vector2i(ball.position_fixed.x >> 16,ball.position_fixed.y >> 16)-_pixels())
		movement.direction = desired_direction
	movement.speed_fixed &= 65535
	requested_speed = 0
	animation.phase = 0
	if save_kind == "low":
		timer = 50
		control_counter = 50 # Same original $166 word doubles as save countdown.
	_save_step(ball,context,random,distance)

func _save_step(ball: OriginalBallMotion, context: Dictionary, random, distance: int) -> void:
	_drift()
	var phase := movement.phase if save_kind == "low" else animation.phase
	var window_kind := "low" if save_kind == "low_diving" else save_kind
	if not save_caught and Kernel.save_window(window_kind,phase,ball.height_fixed >> 16,distance,cooldown,bool(context.get("flag_4ce",false)),bool(context.get("flag_4a0",false)),save_reach):
		save_caught = _try_catch(ball,random)
		if save_caught:
			movement.speed_fixed &= 65535
			requested_speed = 0
			if save_kind == "low":
				_holding_start(ball)
				return
			# Successful catches fall straight into the caught-state callback
			# ($19548/$196b0/$197c8), which drifts again on this same update.
			_drift()
		elif save_kind == "low":
			mode = "small_wait"
			timer = 11
			return
	if save_kind == "low":
		timer -= 1
		control_counter = timer
		if timer <= 0: mode = "normal"
	elif phase < 0:
		var result := Kernel.recover(save_kind,save_caught,{"stage":"animation","phase":phase,"timer":0,"position":movement.fixed_position.x,"lateral":lateral})
		movement.fixed_position.x = int(result.position)
		lateral = int(result.lateral)
		timer = int(result.timer)
		mode = "recovery"

func _run_up_step(ball_pixels: Vector2i, random) -> void:
	waypoint_state.merge(_motion_state(),true)
	waypoint_state = Kernel.waypoint(_pixels(),destination,ball_pixels,movement.phase,waypoint_state)
	_use_motion(waypoint_state)
	if bool(waypoint_state.done):
		# The original resumes the parent coroutine on the next update.
		mode = "distribution_start"

func _distribution(random) -> void:
	var choice := Kernel.distribution(_pixels(),[{"position":_pixels(),"distance_squared":0,"active":true,"action_state":0}],[],1415 if side == 0 else -24,random)
	assert(choice.route == "clearance")
	desired_direction = BallControl.direction_sector(Vector2i(456,1391 if side == 0 else 0)-_pixels())
	mode = "clearance_turn"

func _select_distribution(ball: OriginalBallMotion, context: Dictionary, random, controlled: bool) -> void:
	# $19d8c/$19e0e builds once. $19e78 re-reads this same directional table
	# after turning, then uses that actor's current position/speed for the lead.
	distribution_active = true
	distribution_table = OriginalRecipientAI.build(_pixels(),context.teammates,3600,160000,0)
	var choice: Dictionary = Kernel.controlled_distribution(_pixels(),context.teammates,context.opponents,1415 if side==0 else -24,desired_direction,random) if controlled else Kernel.distribution(_pixels(),context.teammates,context.opponents,1415 if side==0 else -24,random)
	if choice.route=="clearance":
		desired_direction = BallControl.direction_sector(Vector2i(456,1391 if side==0 else 0)-_pixels())
		mode = "clearance_turn"
		_controlled_clear(ball,context,random)
	else:
		desired_direction = int(choice.direction)
		mode = "distribution_turn"
		_throw_pass(ball,context)

func _throw_pass(ball: OriginalBallMotion, context: Dictionary) -> void:
	if movement.direction!=desired_direction: return
	var recipient := OriginalRecipientAI.directional_choice(distribution_table,desired_direction)
	assert(recipient>=0,"Keeper pass table must retain a recipient while turning")
	var target: Dictionary = context.teammates[recipient]
	var passed := BallControl.pass_to(ball,movement.fixed_position,target.position_fixed,int(target.speed_fixed)>>16,int(target.direction))
	assert(passed,"Original keeper table must supply a nonzero-distance recipient")
	cooldown = 10
	receiver_requests.append({"index":recipient,"cooldown":0,"receive_timer":100})
	events.append("pass")
	var vx := Motion.signed_word(ball.velocity_fixed.x>>8)
	var vy := Motion.signed_word(ball.velocity_fixed.y>>8)
	requested_speed = Motion.signed_word(BallControl.original_sqrt(Motion.signed_long(vx*vx+vy*vy)))>>4
	movement.phase = 0
	mode = "throw_wait"

## v2 option match/pass_to_keeper (GoalSimulation._pass_to_keeper): a pass back is on its way to him, updates left. He runs to
## meet it and kicks it up the pitch as he reaches it (the original's clearance, at its full height), never picking it up.
var back_pass := 0
const BACK_PASS := 150


func takes_back_pass() -> bool:
	return mode == "normal" and not barred and back_pass == 0


func _meet_back_pass(ball: OriginalBallMotion, context: Dictionary, random, ball_pixels: Vector2i, distance: int, metrics: Dictionary) -> bool:
	if back_pass <= 0:
		return false
	back_pass -= 1
	if mode != "normal" or int(context.get("last_touch_side",-1)) != side or bool(context.get("opponent_owner",false)):
		back_pass = 0   # cut out, or he is busy: his ordinary play again
		return false
	if distance <= 196 and (ball.height_fixed >> 16) <= 20 and cooldown == 0:
		back_pass = 0
		events.append("back_pass")
		_clear(ball,random)
		mode = "backpass_wait"
		timer = 11
	else:
		_use_motion(Pursuit.update(_pixels(),ball.position_fixed,ball.velocity_fixed,ball.height_fixed,distance,int(metrics.direction),int(metrics.speed_word),_motion_state()))
	return true


## v2: play has stopped (MatchFlow._free_ball): whatever he was doing with the ball is over.
func let_go() -> void:
	if mode != "normal":
		mode = "normal_entry"
	save_caught = false
	distribution_active = false
	match_event_active = false
	match_release_ticks = 0
	lateral = 0
	back_pass = 0
	_rushing = false


## v2: back to his place on the line while a corner is set up.
func walk_home(ball: OriginalBallMotion) -> void:
	_home(ball)
	movement.tick(Vector2(movement.VECTORS[desired_direction]),false,requested_speed)
	pose = movement.pose
	anchor = Vector2i(8,17)


func step(ball: OriginalBallMotion, context: Dictionary, random) -> Array:
	events.clear()
	receiver_requests.clear()
	if match_release_ticks > 0:
		match_release_ticks -= 1
		if match_release_ticks == 0: match_event_active = false
	if cooldown > 0: cooldown -= 1
	var ball_pixels := Vector2i(ball.position_fixed.x >> 16,ball.position_fixed.y >> 16)
	var delta := ball_pixels-_pixels()
	var distance := delta.x*delta.x+delta.y*delta.y
	var metrics := Pursuit.ball_metrics(ball.velocity_fixed)
	if _meet_back_pass(ball,context,random,ball_pixels,distance,metrics):
		pass
	elif mode in ["normal","normal_entry"]:
		if mode == "normal_entry":
			movement.phase = 0 # $19820 normal coroutine entry resets animation.
			mode = "normal"
		var decision := Kernel.choose(ball.position_fixed,ball.velocity_fixed,{"distance_squared":distance,"height":ball.height_fixed >> 16,
			"side":side,"owns_ball":bool(context.get("owns_ball",false)),"receive_timer":int(context.get("receive_timer",0)),"crossing":crossing,"line_y":0 if side == 0 else 1391,
			"speed_word":metrics.speed_word,"ball_direction":metrics.direction,"clock_delta":int(context.get("elapsed",25)),
			"aftertouch_remaining":int(context.get("aftertouch_remaining",0)),"player_y":_pixels().y,"opponent_owner":bool(context.get("opponent_owner",false))})
		crossing = int(decision.crossing)
		decision_owner = bool(decision.owns_ball)
		decision_receive_timer = int(decision.receive_timer)
		var route := str(decision.route)
		var may_rush := rush and route in ["home", "projected_home"] and bool(context.get("opponent_owner",false))
		if not may_rush:
			_rushing = false
		if may_rush and _rush_at(ball_pixels, context.get("defenders", [])) \
				and (ball.velocity_fixed.y < 0 if side == 0 else ball.velocity_fixed.y > 0):   # the man running at goal
			route = "rush"
		if barred:
			route = "home"
		match route:
			"home": _home(ball)
			"projected_home": _home(ball,true)
			"rush":   # v2: off his line to meet the man running at goal (rush, _rush_at)
				if not events.has("rush"):
					events.append("rush")
				# the owner, 13 Dec: "if the keeper does come off his line he should try and dive or
				# grab the ball". At the ball (the original's catch reach, 12 px): he grabs it
				# (Kernel.catch_ball, as in his box); close to it, low: he dives at the man's
				# feet across its path (the original's save, _start_save).
				# the owner, 13 Dec: "a keeper can't catch the ball out of his area as will be handball
				# ... he should kick it out instead or up the field": outside his box he kicks it
				# clear (the original's clearance, _clear) and never dives.
				var low := (ball.height_fixed >> 16) <= 20 and cooldown == 0
				var in_area := ball_pixels.x >= 192 and ball_pixels.x <= 720 and ((ball_pixels.y >= 0 and ball_pixels.y <= 156) if side == 0 else (ball_pixels.y >= 1116 and ball_pixels.y <= 1392))
				if low and distance <= 144 and not in_area:
					events.append("rush_clear")
					_clear(ball,random)
					ball.vertical_velocity_fixed >>= 1
					mode = "backpass_wait"
					timer = 11
				elif low and distance <= 144:
					# 13 Dec (owner: "keeper came out and didn't pick the ball up so the other team
					# scored"): the original's catch roll (Kernel.catch_ball) fails when the ball is
					# off to his side, and a failed roll pushed the ball on past him. Having come
					# out to it, in his box, he gathers it.
					events.append("contact")
					events.append("caught")
					events.append("rush_catch")
					match_event_active = true
					if catch_callback.is_valid(): catch_callback.call()
					_holding_start(ball)
				elif low and in_area and distance <= RUSH_DIVE * RUSH_DIVE:
					events.append("rush_dive")
					_start_save(ball,metrics,context,random,distance)
				else:
					_use_motion(Pursuit.update(_pixels(),ball.position_fixed,ball.velocity_fixed,ball.height_fixed,distance,int(metrics.direction),int(metrics.speed_word),_motion_state()))
			"crossing_target": _crossing_target(ball)
			"dive": _start_save(ball,metrics,context,random,distance)
			"close_play":
				var in_box := ball_pixels.x >= 192 and ball_pixels.x <= 720 and ((ball_pixels.y >= 0 and ball_pixels.y <= 156) if side == 0 else (ball_pixels.y >= 1116 and ball_pixels.y <= 1392))
				if not in_box: _home(ball)
				elif distance > 144:
					_use_motion(Pursuit.update(_pixels(),ball.position_fixed,ball.velocity_fixed,ball.height_fixed,distance,int(metrics.direction),int(metrics.speed_word),_motion_state()))
				elif (ball.height_fixed >> 16) > 20 or cooldown > 0 or bool(context.get("flag_4a0",false)): _crossing_target(ball)
				elif int(context.get("last_touch_side",-1)) == side:
					_clear(ball,random)
					ball.vertical_velocity_fixed >>= 1
					mode = "backpass_wait"
					timer = 11
				elif _gathers(ball,random) or _try_catch(ball,random): _holding_start(ball)
				else:
					_push_wide(ball)
					movement.speed_fixed &= 65535
					desired_direction = BallControl.direction_sector(ball_pixels-_pixels())
	elif mode == "save": _save_step(ball,context,random,distance)
	elif mode == "recovery":
		var result := Kernel.recover(save_kind,save_caught,{"stage":"recovery","phase":animation.phase,"timer":timer,"position":movement.fixed_position.x,"lateral":lateral})
		movement.fixed_position.x = int(result.position)
		lateral = int(result.lateral)
		timer = int(result.timer)
		if result.stage == "holding": _holding_start(ball)
		elif result.stage == "home":
			mode = "normal_entry"
			movement.phase = 0
	elif mode == "holding_start": _holding_start(ball)
	elif mode in ["holding_delay","outside_wait"]:
		timer -= 1
		if timer <= 0:
			mode = "outside_release" if mode == "outside_wait" else "run_up_start"
	elif mode == "outside_release":
		_clear(ball,random)
		if bool(context.get("controlled_keeper",false)):
			events.append("control_request")
			if context.has("touch"): context.touch.begin(0 if ball.velocity_fixed.y<0 else 4)
		_begin_release_wait()
	elif mode == "run_up_start":
		if bool(context.get("controlled_keeper",false)):
			mode = "controlled_hold"
			hold_state = {"cycles":3,"remaining":150,"waiting_boundary":false}
			events.append("control_request")
			_controlled_hold(ball,context,random)
		elif bool(context.get("controlled_boundary",false)):
			mode = "controlled_pending"
			events.append("control_request")
		else:
			destination = Kernel.run_up_target(side,random)
			waypoint_state = _motion_state()
			waypoint_state.merge({"cycles":3,"waiting_boundary":false},true)
			mode = "run_up"
			_run_up_step(ball_pixels,random)
	elif mode == "run_up":
		_run_up_step(ball_pixels,random)
	elif mode == "controlled_hold": _controlled_hold(ball,context,random)
	elif mode == "distribution_start":
		if context.has("teammates"): _select_distribution(ball,context,random,bool(context.get("directional_distribution",false)))
		elif bool(context.get("distribution_boundary",false)):
			mode = "distribution_pending"
			events.append("distribution_request")
		else: _distribution(random)
	elif mode == "distribution_turn": _throw_pass(ball,context)
	elif mode == "throw_wait":
		if movement.phase<0: mode = "throw_resume"
	elif mode == "throw_resume":
		ball.gravity = 0x0d84
		ball_draw_order = 68
		_begin_release_wait()
	elif mode == "clearance_turn":
		if movement.direction == desired_direction:
			_clear(ball,random)
			if bool(context.get("controlled_keeper",false)) and context.has("touch"): context.touch.begin(desired_direction)
			_begin_release_wait()
	elif mode in ["release_wait","small_wait","backpass_wait"]:
		timer -= 1
		if timer <= 0: mode = "normal_entry" if mode == "backpass_wait" else "resume_home"
	elif mode == "resume_home":
		# Delay helper first pops its frame; the parent's return/pop consumes
		# another update before the normal keeper callback resumes.
		mode = "normal_entry"
		distribution_active = false
	# Original scheduler runs the selected animation after the action callback.
	if mode in ["throw_wait","throw_resume"]:
		movement.tick_throw(desired_direction,requested_speed,ball)
		pose = movement.pose
		anchor = movement.throw_anchor
		ball_draw_order = movement.ball_draw_order
	elif mode in ["save","recovery"] and save_kind != "low":
		animation.position_fixed = movement.fixed_position
		animation.desired_direction = desired_direction
		animation.speed = movement.speed_fixed >> 16
		animation.ball_position_fixed = ball.position_fixed
		animation.tick(save_kind,save_caught)
		movement.fixed_position = animation.position_fixed
		movement.direction = animation.direction
		movement.phase = animation.phase
		pose = animation.raw_pose
		anchor = animation.anchor
		if save_caught:
			ball.position_fixed = animation.ball_position_fixed
			ball.height_fixed = 0
			ball.velocity_fixed = Vector2i.ZERO
			ball.vertical_velocity_fixed = 0
			ball_draw_order = animation.ball_draw_order
	elif holds_ball():
		movement.tick_carry(Vector2(movement.VECTORS[desired_direction]),requested_speed,ball)
		pose = movement.pose
		anchor = Vector2i(8,17)
		ball_draw_order = movement.ball_draw_order
	else:
		movement.tick_context(Vector2(movement.VECTORS[desired_direction]),requested_speed,{"distance_squared":distance,"team_state":3 if match_event_active else 0,"side":side,
			"opponent_owner":bool(context.get("opponent_owner",false)),"speed_word":metrics.speed_word,"ball_direction":metrics.direction})
		pose = movement.pose
		anchor = Vector2i(8,17)
	return events.duplicate()

func state() -> Dictionary:
	return {"mode":mode,"position":[movement.fixed_position.x,movement.fixed_position.y],"direction":movement.direction,
		"speed_fixed":movement.speed_fixed,"phase":movement.phase,"pose":pose,"timer":timer,"cooldown":cooldown,
		"lateral":lateral,"crossing":crossing,"animation_phase":animation.phase,"holds_ball":holds_ball(),
		"match_event_active":match_event_active,"match_release_ticks":match_release_ticks}
