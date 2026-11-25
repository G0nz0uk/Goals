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
     '\tvar interrupted: bool = player_actors[controlled_index].interruption.mode != "normal"\n\tif v2_slide.update(self, fire, was_fire, interrupted): interrupted = true # v2: sliding'),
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
]
