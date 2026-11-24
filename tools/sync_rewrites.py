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

GOAL_FRAME_FUNC = '''## v2: v1's verified OriginalBallBoundaries handles the ball near the goal frame (posts, bar,
## nets, goal detection). True while it owns the ball; end-line exits outside the posts go
## back to the lab edge handling, because original restarts are not integrated yet.
func _v2_goal_frame(previous_position: Vector2i, previous_velocity: Vector2i) -> bool:
\tvar near := ball.x >= 396.0 and ball.x <= 516.0 and (ball.y < 8.0 or ball.y > 1384.0)
\tif not near and int(v2_boundary.status) < 3:
\t\tv2_boundary.status = 0
\t\tv2_boundary.hit_timer = 0
\t\treturn false
\tv2_boundary = OriginalBallBoundaries.step(ball_motion, previous_position, previous_velocity, v2_boundary)
\tv2_events.append_array(v2_boundary.events)
\tfor sound in v2_boundary.sounds:
\t\tv2_sounds.append([3, int(sound)])
\treturn int(v2_boundary.status) != 2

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
]
