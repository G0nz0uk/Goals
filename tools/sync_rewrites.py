"""Targeted rewrites that sync_v1.py applies after its mechanical ones.

Each (file, old, new) must match exactly once in the rewritten v1 script, or the sync stops,
so a change in v1 is noticed rather than silently mis-patched. Every rewrite keeps v1's own
behaviour available: in --v1-reference mode, or with the v2 flags off, the equivalence check
still reproduces v1's trace byte-for-byte.
"""

FIELD_LINE = 'const FIELD := Rect2(0, 0, 912, 1392) # Original vnorm1 markings, image offset (224,112).'

LAB_EDGES = '''\tball_motion.tick()
\t# Laboratory edge handling until original throw-ins/corners/goal code is ported.
\tif ball.x < FIELD.position.x + 3 or ball.x > FIELD.end.x - 3:
\t\tball_velocity.x *= -0.65
\tif ball.y < FIELD.position.y + 3 or ball.y > FIELD.end.y - 3:
\t\tball_velocity.y *= -0.65
\tvar bounded_ball := ball.clamp(FIELD.position + Vector2(3, 3), FIELD.end - Vector2(3, 3))
\tif bounded_ball != ball:
\t\tball = bounded_ball'''

LAB_EDGES_WITH_GOAL_FRAME = '''\tvar v2_previous_position := ball_motion.position_fixed
\tvar v2_previous_velocity := ball_motion.velocity_fixed
\tball_motion.tick()
\tif v2_pitch != null: v2_pitch.after_tick(ball_motion) # v2: mud and bumps (scripts/match/v2_pitch.gd)
\tvar v2_in_goal_frame := v2_goal_frame and _v2_goal_frame(v2_previous_position, v2_previous_velocity)
\t# Laboratory edge handling until original throw-ins/corners/goal code is ported.
\tif not v2_in_goal_frame:
\t\tif ball.x < FIELD.position.x + 3 or ball.x > FIELD.end.x - 3:
\t\t\tball_velocity.x *= -0.65
\t\tif ball.y < FIELD.position.y + 3 or ball.y > FIELD.end.y - 3:
\t\t\tball_velocity.y *= -0.65
\t\tvar bounded_ball := ball.clamp(FIELD.position + Vector2(3, 3), FIELD.end - Vector2(3, 3))
\t\tif bounded_ball != ball:
\t\t\tball = bounded_ball'''

GOAL_FRAME_FUNC = '''## v2: v1's verified OriginalBallBoundaries handles the ball at every line: touchlines,
## end lines, posts, bar, nets and goals. Its events (touchline, end_line, goal) drive v2's
## simplified restarts (scripts/match/match_flow.gd) until the original restart sequences are
## integrated. The lab edge handling is then off.
## A ball in a keeper's hands is carried, not in play at the lines: a keeper standing on his
## line holds it at y 0-1, which would otherwise give a corner, goal kick or goal after a
## catch (owner playtest 25 Nov). Assumed from the footage, where saves give no restart.
func _v2_goal_frame(previous_position: Vector2i, previous_velocity: Vector2i) -> bool:
	if opposing_keeper.holds_ball() or v2_keeper.holds_ball():
		return true
	v2_boundary = OriginalBallBoundaries.step(ball_motion, previous_position, previous_velocity, v2_boundary)
	v2_events.append_array(v2_boundary.events)
	for sound in v2_boundary.sounds:
		v2_sounds.append([3, int(sound)])
	return true

func state() -> Dictionary:'''

KEEPER_CLEARANCE = '''	if "clearance" in keeper_events:
		last_kick_frame = frame
		pass_kind = "keeper_clearance"'''

HOME_KEEPER = KEEPER_CLEARANCE + '''
	# v2: the human side's keeper (v1 has only the opposing one so far). KeeperActor is the
	# original side-generic routine; side 1 defends the bottom goal. Off unless v2 sets the flag.
	if v2_home_keeper and not practice_mode:
		var home_events: Array = v2_keeper.step(ball_motion,{"elapsed":frame-last_kick_frame,"aftertouch_remaining":aftertouch.remaining,
			"last_touch_side":last_touch_side,"opponent_owner":opponents.owner >= 0},shooting)
		if "contact" in home_events or "clearance" in home_events or "caught" in home_events:
			last_touch_side = 1
			has_ball = false
			trapped = false
		if "clearance" in home_events:
			last_kick_frame = frame'''

TARGETED = [
    # v1 uses one sample team for both sides; give the opponents the away team's stats,
    # and each side its own team's default tactic (v1 plays 4-4-2 for both).
    ('simulation.gd', 'opponents = OutfieldTeam.new(formation.roles,sample)',
     'opponents = OutfieldTeam.new(OriginalAssets.json("res://assets/original/tactics/away-tactic.json").roles,'
     'OriginalAssets.json("res://assets/original/tactics/sample-team-away.json"))'),
    ('simulation.gd', 'formation = OriginalAssets.json("res://assets/original/tactics/4-4-2.json")',
     'formation = OriginalAssets.json("res://assets/original/tactics/home-tactic.json")'),
    # v2 match flow: goal frame near the goals (off unless v2's match view sets v2_goal_frame).
    ('simulation.gd', FIELD_LINE,
     FIELD_LINE + '\nvar v2_goal_frame := false # v2: set by scripts/match/match_view.gd only'
     '\nvar v2_boundary := {"status": 0, "exit_position": Vector2i.ZERO, "hit_timer": 0}'
     '\nvar v2_events: Array = []\nvar v2_sounds: Array = []'
     '\nvar v2_home_keeper := false # v2: set by scripts/match/match_view.gd only'
     '\nvar v2_keeper := KeeperActor.new(1)'),
    ('simulation.gd', LAB_EDGES, LAB_EDGES_WITH_GOAL_FRAME),
    ('simulation.gd', 'func state() -> Dictionary:', GOAL_FRAME_FUNC),
    # v2: the human side's goalkeeper (flagged).
    ('simulation.gd', KEEPER_CLEARANCE, HOME_KEEPER),
    # v2: slide tackles for the controlled player (scripts/match/v2_slide.gd; off unless enabled).
    ('simulation.gd',
     'var v2_keeper := KeeperActor.new(1)',
     'var v2_keeper := KeeperActor.new(1)\nvar v2_slide = preload("res://scripts/match/v2_slide.gd").new() # v2: slide tackles (off unless the match view enables it)'),
    ('simulation.gd',
     '\tauto_activate_nearest(input_direction)',
     '\tif not v2_slide.active(): auto_activate_nearest(input_direction) # v2: no switching mid-slide'),
    ('simulation.gd',
     '\tvar interrupted: bool = player_actors[controlled_index].interruption.mode != "normal"',
     '\tvar interrupted: bool = player_actors[controlled_index].interruption.mode != "normal"\n\tif v2_slide.update(self, fire, was_fire, interrupted, input_direction): interrupted = true # v2: sliding'),
    ('simulation.gd',
     '\tif interrupted:\n\t\tplayer_actors[controlled_index].tick_action(ball_motion,shooting,aftertouch,{})',
     '\tif interrupted and v2_slide.handled:\n\t\tpass # v2: the slide moved the player this update\n\telif interrupted:\n\t\tplayer_actors[controlled_index].tick_action(ball_motion,shooting,aftertouch,{})'),
    # v2: the original controlled owner dribble (off unless the match view enables it).
    ('simulation.gd',
     'var v2_keeper := KeeperActor.new(1)',
     'var v2_keeper := KeeperActor.new(1)\nvar v2_dribble := false # v2: original owner dribble $1ac52/$1af68 (off unless the match view enables it)\nvar v2_dribble_frame := -2\nvar v2_dribble_direction := -1'),
    ('simulation.gd',
     '\telif ball_available and contact_cooldown == 0 and integer_ball_distance_squared() <= 81 and (ball_motion.height_fixed >> 16) <= 17:\n\t\tlast_touch_side = 1\n\t\tif direction == Vector2.ZERO:',
     '\telif v2_dribble and has_ball and ball_available and integer_ball_distance_squared() <= 121 and (ball_motion.height_fixed >> 16) <= 10:\n\t\tlast_touch_side = 1\n\t\t_v2_dribble_touch(input_direction)\n\telif ball_available and contact_cooldown == 0 and integer_ball_distance_squared() <= 81 and (ball_motion.height_fixed >> 16) <= 17:\n\t\tlast_touch_side = 1\n\t\tif direction == Vector2.ZERO:'),
    ('simulation.gd',
     'func integer_ball_distance_squared() -> int:',
     "## v2: the original controlled owner's dribble ($1ac52 close test, $1af68 move). Within 11 px:\n## no stick traps the ball at the feet; while already on the ball with the stick unchanged, the\n## player only runs until the ball is back within 8 px; the stick within one direction of the\n## facing touches it ahead in the stick's direction; a sharper turn pulls it back to the feet.\nfunc _v2_dribble_touch(input_direction: int) -> void:\n\tvar speed := movement.speed_fixed >> 16\n\tvar previous := v2_dribble_frame == frame - 1\n\tv2_dribble_frame = frame\n\tif input_direction < 0:\n\t\tBallControl.close_control(ball_motion, movement.fixed_position, speed, movement.direction)\n\telif previous and input_direction == v2_dribble_direction and integer_ball_distance_squared() > 64:\n\t\tpass\n\telif ((input_direction - movement.direction + 1) & 7) < 3:\n\t\tBallControl.running_touch(ball_motion, movement.fixed_position, speed, input_direction)\n\telse:\n\t\tBallControl.pull_back(ball_motion, movement.fixed_position, speed, movement.direction)\n\tv2_dribble_direction = input_direction\n\n\nfunc integer_ball_distance_squared() -> int:"),
    # v2: the pass receiver takes the ball on arrival (with the original dribble).
    ('simulation.gd',
     '\tcheck_pass_reception()\n\tplayer_contact_cooldowns[controlled_index] = contact_cooldown',
     '\tvar v2_receiver := passing_target\n\tcheck_pass_reception()\n\tif v2_dribble and v2_receiver >= 0 and passing_target < 0 and has_ball and controlled_index == v2_receiver:\n\t\t# v2: $1abe8 acquisition clears the owner flag and the owner body ($1ac52) runs in the\n\t\t# same update, so the receiver traps, touches or pulls back the ball as it arrives.\n\t\tv2_dribble_frame = -2\n\t\t_v2_dribble_touch(input_direction)\n\tplayer_contact_cooldowns[controlled_index] = contact_cooldown'),
    # v2: computer slide tackles (scripts/match/v2_ai_slide.gd; off unless enabled).
    ('simulation.gd',
     'var v2_slide = preload("res://scripts/match/v2_slide.gd").new() # v2: slide tackles (off unless the match view enables it)',
     'var v2_slide = preload("res://scripts/match/v2_slide.gd").new() # v2: slide tackles (off unless the match view enables it)\nvar v2_ai_slide = preload("res://scripts/match/v2_ai_slide.gd").new() # v2: computer slide tackles (off unless enabled)'),
    ('simulation.gd',
     '\topponents.step(ball_motion,shooting,aftertouch,{"clock":frame,',
     '\tv2_ai_slide.before(self)\n\topponents.step(ball_motion,shooting,aftertouch,{"clock":frame,'),
    ('simulation.gd',
     '\topponent_events = opponents.events.duplicate(true)\n',
     '\topponent_events = opponents.events.duplicate(true)\n\tv2_ai_slide.after(self)\n'),
    # v2: control to the man nearest the ball (option match/control).
    ('simulation.gd',
     'var v2_dribble := false # v2: original owner dribble',
     '## v2 option (owner, 26 Nov: "more responsive if the player is near the ball"): control goes\n## to the man nearest the ball once he is NEAREST_MARGIN px nearer than the current man\n## (stops it flicking between two men at about the same distance). Off: the original\n## controller choice ($1be92, ControllerChoice). Set by the match view from Settings.\nvar v2_nearest_control := false\nconst NEAREST_MARGIN := 12\nvar v2_dribble := false # v2: original owner dribble'),
    ('simulation.gd',
     '\t\tcontrol_switch_reason = "original controller selection"\n',
     '\t\tcontrol_switch_reason = "original controller selection"\n\t\tif v2_nearest_control and candidates[int(ordered[0])].active:\n\t\t\tvar nearest := int(ordered[0])\n\t\t\tvar current_distance := sqrt(float(candidates[controlled_index].distance_squared))\n\t\t\tvar nearest_distance := sqrt(float(candidates[nearest].distance_squared))\n\t\t\tif not candidates[controlled_index].active or nearest_distance + NEAREST_MARGIN < current_distance:\n\t\t\t\tselected = nearest\n\t\t\telse:\n\t\t\t\tselected = controlled_index\n\t\t\tcontrol_switch_reason = "v2 nearest to the ball"\n'),
    # v2: the original's fire-on-release ball control ($1aeba/$1aeee/$1af1c).
    ('simulation.gd',
     'var v2_dribble_direction := -1',
     "var v2_dribble_direction := -1\n## v2 (owner, 26 Nov: receiving with fire held felt off): the original decides on fire RELEASE\n## ($1aeba/$1aeee/$1af1c). Fire down with the ball at the feet traps it (turn with the stick);\n## a tap (released within 10 updates) kicks in the facing direction ($1afd0); a longer hold\n## released with the stick passes, without it keeps the ball. The press timer restarts at 20000\n## when the ball first comes within 20 px ($1ad32), so fire held before the ball arrives always\n## counts as a long hold. Off: v1's lab rule (a fresh press in possession shoots at once).\nvar v2_release_fire := false\nvar v2_fire_hold := 20000\nvar v2_ball_near := false"),
    ('simulation.gd',
     '\t# Possession survives the gap between running touches. A fresh fire press\n\t# must shoot during that gap, rather than require another foot contact.\n\tvar shoot_on_press := not interrupted',
     '\tif v2_release_fire:\n\t\tvar near := distance_squared <= 400\n\t\tif near and not v2_ball_near:\n\t\t\tv2_fire_hold = 20000 # $1ad32: the ball within 20 px restarts the press timer\n\t\tv2_ball_near = near\n\t\tif fire and not was_fire:\n\t\t\tv2_fire_hold = 0\n\t\telif fire:\n\t\t\tv2_fire_hold = mini(v2_fire_hold + 1, 20000)\n\t# v2: a tap released with the ball within 20 px, not trapped, kicks it ($1ad44 -> $1afd0;\n\t# the original sets up a kick action there, v2 kicks at once).\n\tvar v2_tap_kick := v2_release_fire and not interrupted and not raised_wait and ball_available and not fire and was_fire and not trapped and v2_fire_hold < 10 and contact_cooldown == 0 and distance_squared <= 400 and (ball_motion.height_fixed >> 16) <= 10\n\t# Possession survives the gap between running touches. A fresh fire press\n\t# must shoot during that gap, rather than require another foot contact.\n\tvar shoot_on_press := not v2_release_fire and not interrupted'),
    ('simulation.gd',
     '\telif chip_direction >= 0:\n\t\tkick_ball(chip_direction,true)\n\telif trapped:',
     '\telif chip_direction >= 0:\n\t\tkick_ball(chip_direction,true)\n\telif v2_tap_kick:\n\t\tlast_touch_side = 1\n\t\tv2_tap_shot()\n\telif trapped:'),
    ('simulation.gd',
     '\t\t\tif direction != Vector2.ZERO:\n\t\t\t\tattempt_pass()',
     '\t\t\tif v2_release_fire and v2_fire_hold < 10:\n\t\t\t\tv2_tap_shot() # v2: a tap kicks ($1af1c -> $1afd0)\n\t\t\telif direction != Vector2.ZERO:\n\t\t\t\tattempt_pass()'),
    # v2: the original's aimed tap shot near goal ($1af84 -> $14cfa).
    ('simulation.gd',
     'func attempt_pass() -> void:',
     "## v2_release_fire: the original's tap ($1af84) within 108 px of the centre of the goal it\n## attacks is the aimed shot $14cfa (at the side the keeper leaves open, lift from the distance,\n## no aftertouch); elsewhere the ordinary kick with 25 updates of aftertouch ($1afb0).\n## Unverified: the target's fraction words (D1/D2 high words on entry), taken as 0.\nfunc v2_tap_shot() -> void:\n\tvar at := Vector2i(movement.fixed_position.x >> 16, movement.fixed_position.y >> 16)\n\tif (Vector2i(456, 0) - at).length_squared() >= 11664:\n\t\tkick_ball(movement.direction,false)\n\t\treturn\n\tautomatic_aftertouch = false\n\thas_ball = false\n\tlast_touch_side = 1\n\tlast_kick_frame = frame\n\tShooting.close_goal_shot(ball_motion,opposing_keeper.movement.fixed_position.x >> 16,0,Vector2i.ZERO)\n\tpass_kind = \"shot\"\n\tcontact_cooldown = 10\n\tpassing_target = -1\n\treceive_timer = 0\n\ttrapped = false\n\taftertouch.remaining = 0\n\nfunc attempt_pass() -> void:"),
    # v2: pitch condition (mud and bumps).
    ('simulation.gd', 'var aftertouch := Aftertouch.new()', 'var aftertouch := Aftertouch.new()\nvar v2_pitch = null # v2: pitch condition, set by scripts/match/match_view.gd only'),
]
