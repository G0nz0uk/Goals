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

## v2: computer v computer (GoalSimulation.set_home_computer).
HOME_COMPUTER = '# ---- v2: the home side played by the computer (docs/CAREER_2026_PLAN.md A) ----\n## Computer v computer (career plan A): the home side\'s ten outfield players run the same\n## original computer team code as the opponents (OutfieldTeam: the decision dispatch, pursuit,\n## formation, owner and shot routines), on side 1 (attacking the top goal: goal_y 0, preference\n## -24, as v1\'s two-team roster engine has them). The OutfieldTeam\'s actors are the side\'s own\n## player_actors, so everything else (the view, MatchFlow\'s set pieces, which run the computer\'s\n## routines for both sides when MatchFlow.scripted is set) sees the same players. The human\n## path (tick\'s input handling) is left exactly as it was.\n## v2 simplifications, not the original\'s two-team scheduler: the home side\'s update runs\n## where the human\'s would (before the ball moves), the opponents\' after; the home side makes no\n## slide tackles (v2_ai_slide is the opponents\'), so it gives away no fouls.\nvar home_computer := false\nvar v2_seed := 0\nvar v2_resets := 0\nvar home_cpu: OutfieldTeam = null\nvar home_events: Array = []\n\n\nfunc set_home_computer(on: bool) -> void:\n\thome_computer = on\n\tif on:\n\t\t_link_home_computer()\n\telse:\n\t\thome_cpu = null\n\n\nfunc _link_home_computer() -> void:\n\thome_cpu = OutfieldTeam.new(formation.roles, sample)\n\thome_cpu.side = 1\n\thome_cpu.actors = player_actors\n\thome_cpu.difficulty = computer_difficulty\n\thome_cpu.nearest = controlled_index + 1\n\thome_events = []\n\thas_ball = false\n\ttrapped = false\n\n\n## The opponents\' records for the home side (slot 0 their keeper), as OutfieldTeam reads them.\nfunc _away_records(xy: Vector2i) -> Array:\n\tvar keeper_xy := Vector2i(opposing_keeper.movement.fixed_position.x >> 16, opposing_keeper.movement.fixed_position.y >> 16)\n\tvar rows := opponents.records(xy, keeper_xy)\n\tfor i in rows.size():\n\t\trows[i].stat188 = int(opponents.sample.contact_skills[i])\n\t\trows[i].requested_speed = opponents.actors[i - 1].requested_speed if i > 0 else 0\n\treturn rows\n\n\nfunc _tick_home_computer() -> void:\n\thas_ball = false\n\ttrapped = false\n\tpassing_target = -1\n\thome_cpu.difficulty = computer_difficulty\n\tvar xy := Vector2i(ball_motion.position_fixed.x >> 16, ball_motion.position_fixed.y >> 16)\n\tvar other := _away_records(xy)\n\tvar nearest_distance := 4000000\n\tfor i in range(1, other.size()):\n\t\tnearest_distance = mini(nearest_distance, int(other[i].distance_squared))\n\tvar away_owner := opponents.owner if opponents.owner > 0 else -1\n\tvar home_keeper_xy := Vector2i(v2_keeper.movement.fixed_position.x >> 16, v2_keeper.movement.fixed_position.y >> 16)\n\thome_cpu.step(ball_motion, shooting, aftertouch, {"clock": frame, "keeper_holds": v2_keeper.holds_ball(),\n\t\t"keeper_position": home_keeper_xy, "enemy_keeper_x": opposing_keeper.movement.fixed_position.x >> 16,\n\t\t"opponents": other, "opponent_owner": away_owner >= 0 or opposition_keeper_holds(), "opponent_index": away_owner,\n\t\t"opponent_nearest_distance": nearest_distance, "last_touch_side": last_touch_side})\n\thome_events = home_cpu.events.duplicate(true)\n\t_automatic_aftertouch(home_events, home_cpu)\n\tfor collision in home_cpu.collisions:\n\t\tvar index := int(collision.index) - 1\n\t\tif index < 0 or index >= opponents.actors.size():\n\t\t\tcontinue\n\t\tvar result: Dictionary = collision.state\n\t\tvar a: OriginalOutfieldActor = opponents.actors[index]\n\t\ta.movement.speed_fixed = int(result.speed_fixed)\n\t\ta.requested_speed = int(result.requested_speed)\n\t\ta.desired_direction = a.movement.direction\n\t\tif result.interruption != "none": a.interrupt(str(result.interruption))\n\t\tif not bool(result.owner) and opponents.owner == index + 1:\n\t\t\topponents.owner = -1\n\t\t\ta.owner = -1\n\tfor event in home_events:\n\t\tif event.kind in ["contact", "acquired", "kick", "pass", "header"]:\n\t\t\tlast_touch_side = 1\n\t\tif event.kind in ["kick", "pass", "header"]:\n\t\t\tlast_kick_frame = frame\n\t# The view follows the home side\'s man nearest the ball (as the human\'s controlled player).\n\tcontrolled_index = clampi((home_cpu.owner if home_cpu.owner > 0 else home_cpu.nearest) - 1, 0, players.size() - 1)\n\tmovement = players[controlled_index]\n\tplayer = movement.position_pixels()\n\tfacing = movement.facing_vector()\n\tpose = movement.pose\n\taftertouch.tick(ball_motion, automatic_aftertouch_direction if automatic_aftertouch else -1)\n\tvar v2_previous_position := ball_motion.position_fixed\n\tvar v2_previous_velocity := ball_motion.velocity_fixed\n\tball_motion.tick()\n\tif v2_pitch != null: v2_pitch.after_tick(ball_motion)\n\tvar v2_in_goal_frame := v2_goal_frame and _v2_goal_frame(v2_previous_position, v2_previous_velocity)\n\tif not v2_in_goal_frame:\n\t\tif ball.x < FIELD.position.x + 3 or ball.x > FIELD.end.x - 3:\n\t\t\tball_velocity.x *= -0.65\n\t\tif ball.y < FIELD.position.y + 3 or ball.y > FIELD.end.y - 3:\n\t\t\tball_velocity.y *= -0.65\n\t\tvar bounded_ball := ball.clamp(FIELD.position + Vector2(3, 3), FIELD.end - Vector2(3, 3))\n\t\tif bounded_ball != ball:\n\t\t\tball = bounded_ball\n\tif opponents_enabled and not practice_mode: _update_opponents_v_computer()\n\tvar home_owner := home_cpu.owner if home_cpu.owner > 0 else -1\n\tkeeper_events = []\n\tif not practice_mode:\n\t\tkeeper_events = opposing_keeper.step(ball_motion, {"elapsed": frame - last_kick_frame, "aftertouch_remaining": aftertouch.remaining,\n\t\t\t"last_touch_side": last_touch_side, "opponent_owner": home_owner >= 0, "keeper_clock_bias": keeper_bias}, shooting)\n\tif "contact" in keeper_events or "clearance" in keeper_events:\n\t\tlast_touch_side = 0\n\t\t_home_loses_ball()\n\tif "clearance" in keeper_events:\n\t\tlast_kick_frame = frame\n\t\tpass_kind = "keeper_clearance"\n\tif v2_home_keeper and not practice_mode:\n\t\tvar home_keeper_events: Array = v2_keeper.step(ball_motion, {"elapsed": frame - last_kick_frame, "aftertouch_remaining": aftertouch.remaining,\n\t\t\t"last_touch_side": last_touch_side, "opponent_owner": opponents.owner >= 0, "keeper_clock_bias": keeper_bias}, shooting)\n\t\tif "contact" in home_keeper_events or "clearance" in home_keeper_events or "caught" in home_keeper_events:\n\t\t\tlast_touch_side = 1\n\t\tif "clearance" in home_keeper_events:\n\t\t\tlast_kick_frame = frame\n\tframe += 1\n\twas_fire = false\n\tfire_ticks = 0\n\tprevious_input_direction = -1\n\n\n## A team\'s kick, pass or header this update ends the last shot\'s automatic aftertouch, and a\n## shot with automatic aftertouch starts its own (in the human path the human\'s kick_ball ends\n## it; with no human, nothing else would, and every later kick would curl).\nfunc _automatic_aftertouch(events: Array, team: OutfieldTeam) -> void:\n\tfor event in events:\n\t\tif event.kind in ["kick", "pass", "header"]:\n\t\t\tautomatic_aftertouch = false\n\t\t\tautomatic_aftertouch_direction = -1\n\tfor event in events:\n\t\tif event.kind == "automatic_aftertouch":\n\t\t\tautomatic_aftertouch = true\n\t\t\tautomatic_aftertouch_direction = team.actors[int(event.player) - 1].automatic_direction\n\n\nfunc _home_loses_ball() -> void:\n\tif home_cpu.owner > 0:\n\t\thome_cpu.actors[home_cpu.owner - 1].owner = -1\n\thome_cpu.owner = -1\n\n\n## update_opponents with the home side\'s computer players as their opponents.\nfunc _update_opponents_v_computer() -> void:\n\tvar xy := Vector2i(ball_motion.position_fixed.x >> 16, ball_motion.position_fixed.y >> 16)\n\tvar other := home_cpu.records(xy, Vector2i(v2_keeper.movement.fixed_position.x >> 16, v2_keeper.movement.fixed_position.y >> 16))\n\tvar nearest_distance := 4000000\n\tfor i in other.size():\n\t\tother[i].stat188 = int(sample.contact_skills[i])\n\t\tif i > 0:\n\t\t\tother[i].requested_speed = player_actors[i - 1].requested_speed\n\t\t\tnearest_distance = mini(nearest_distance, int(other[i].distance_squared))\n\tvar own_owner := home_cpu.owner if home_cpu.owner > 0 else -1\n\tv2_ai_slide.before(self)\n\topponents.step(ball_motion, shooting, aftertouch, {"clock": frame, "keeper_holds": opposing_keeper.holds_ball(),\n\t\t"keeper_position": Vector2i(opposing_keeper.movement.fixed_position.x >> 16, opposing_keeper.movement.fixed_position.y >> 16),\n\t\t"enemy_keeper_x": v2_keeper.movement.fixed_position.x >> 16, "opponents": other, "opponent_owner": own_owner >= 0 or v2_keeper.holds_ball(),\n\t\t"opponent_index": own_owner, "opponent_nearest_distance": nearest_distance, "last_touch_side": last_touch_side})\n\topponent_events = opponents.events.duplicate(true)\n\t_automatic_aftertouch(opponent_events, opponents)\n\tv2_ai_slide.after(self)\n\tfor collision in opponents.collisions:\n\t\tvar index := int(collision.index) - 1\n\t\tif index < 0:\n\t\t\tcontinue\n\t\tvar result: Dictionary = collision.state\n\t\tplayers[index].speed_fixed = int(result.speed_fixed)\n\t\tplayer_actors[index].requested_speed = int(result.requested_speed)\n\t\tplayer_actors[index].desired_direction = players[index].direction\n\t\tif result.interruption != "none": player_actors[index].interrupt(str(result.interruption))\n\t\tif not bool(result.owner) and home_cpu.owner == index + 1:\n\t\t\t_home_loses_ball()\n\tfor event in opponent_events:\n\t\tif event.kind in ["contact", "acquired", "kick", "pass", "header"]:\n\t\t\tlast_touch_side = 0\n\t\tif event.kind in ["acquired", "header"]:\n\t\t\t_home_loses_ball()\n\t\tif event.kind in ["kick", "pass", "header"]: last_kick_frame = frame\n\n\n'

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
    # v2: computer v computer (docs/CAREER_2026_PLAN.md A; off unless set_home_computer is called).
    ('simulation.gd', 'func tick(direction: Vector2, fire: bool) -> void:\n',
     'func tick(direction: Vector2, fire: bool) -> void:\n\tif home_cpu != null:\n\t\t_tick_home_computer()\n\t\treturn\n'),
    ('simulation.gd', '\tmovement = players[controlled_index]\n\tmovement.fixed_position = Vector2i(456 << 16,696 << 16)\n',
     '\tmovement = players[controlled_index]\n\tmovement.fixed_position = Vector2i(456 << 16,696 << 16)\n\tif home_computer:\n\t\t_link_home_computer()\n'),
    ('simulation.gd', '\tshooting = Shooting.new()\n\taftertouch = Aftertouch.new()\n\tfire_ticks = 0',
     "\tshooting = Shooting.new()\n\tif v2_seed != 0:  # v2: computer v computer matches differ (the human's input varies the rest)\n\t\tv2_resets += 1\n\t\tvar h := hash([v2_seed, v2_resets])\n\t\tshooting.random_words = Vector3i(h & 0xffff, (h >> 16) & 0xffff, ((h >> 8) & 0xffff) | 1)\n\taftertouch = Aftertouch.new()\n\tfire_ticks = 0"),
    ('simulation.gd', 'func cancel_held_input() -> void:', HOME_COMPUTER + 'func cancel_held_input() -> void:'),
    ('outfield_team.gd', '"goal_y":1391,"preference_goal_y":1415,',
     '"goal_y":1391 if side == 0 else 0,"preference_goal_y":1415 if side == 0 else -24,'),
    # v2 edits made in the scripts before they were registered here: the Options levels (set_levels, 1 Dec), each keeper's own skills (keeper_attributes, 2 Dec).
    ('simulation.gd',
     'var frame := 0\n',
     "var frame := 0\n## The original Options screen's COMPUTER LEVEL and KEEPER LEVEL (options.men buttons 110-112 and\n## 40-42: Hard, Medium, Easy = 0, 1, 2), turned into play as the original does when a single\n## match starts: difficulty A5-$2db6 = computer level x 25 ($df5a), the computer's waits and\n## chasing (OutfieldTeam.difficulty); keeper bias A5-$2db4 = -(keeper level - 1) x 15 ($c32e),\n## added to the time since the kick in both keepers' shot judgement ($19ffc). Medium (25, 0) is\n## what the captures had. A league match uses the league's saved copy of the computer level.\nvar computer_difficulty := 25\nvar keeper_bias := 0\n\n\n## Sets both levels from the Options values (0 hard, 1 medium, 2 easy).\nfunc set_levels(computer_level: int, keeper_level: int) -> void:\n\tcomputer_difficulty = clampi(computer_level, 0, 2) * 25\n\tkeeper_bias = -(clampi(keeper_level, 0, 2) - 1) * 15\n\tif opponents:\n\t\topponents.difficulty = computer_difficulty\n"),
    ('simulation.gd',
     '\topponents = OutfieldTeam.new(OriginalAssets.json("res://assets/original/tactics/away-tactic.json").roles,OriginalAssets.json("res://assets/original/tactics/sample-team-away.json"))\n',
     '\topponents = OutfieldTeam.new(OriginalAssets.json("res://assets/original/tactics/away-tactic.json").roles,OriginalAssets.json("res://assets/original/tactics/sample-team-away.json"))\n\topponents.difficulty = computer_difficulty\n'),
    ('simulation.gd',
     '\topposing_keeper = KeeperActor.new(0)\n',
     '\topposing_keeper = KeeperActor.new(0)\n\tkeeper_attributes(opposing_keeper, 1)\n\tkeeper_attributes(v2_keeper, 0)\n'),
    ('simulation.gd',
     '\traised_contact_timer = 0\n',
     '\traised_contact_timer = 0\n\n## Each keeper with his own team\'s keeping ($18c: the save roll $1a02a and the crossing error\n## $19fd0) and top speed ($17c), not the captured Granite City Red keeper\'s 90 and 245 (v2 fix, 2 Dec:\n## both keepers had played the same). side 0: the home keeper (v2_keeper), 1: the opponents\'.\nfunc keeper_attributes(keeper: KeeperActor, side: int) -> void:\n\tvar s: Dictionary = sample if side == 0 else (opponents.sample if opponents else {})\n\tif s.get("keeping_skills", []).size() > 0:\n\t\tkeeper.skill = int(s.keeping_skills[0])\n\tif s.get("maximum_speeds", []).size() > 0:\n\t\tkeeper.movement.maximum_speed = int(s.maximum_speeds[0])\n\n'),
    ('simulation.gd',
     '\t\tkeeper_events = opposing_keeper.step(ball_motion,{"elapsed":frame-last_kick_frame,"aftertouch_remaining":aftertouch.remaining,\n\t\t\t"last_touch_side":last_touch_side,"opponent_owner":has_ball},shooting)\n',
     '\t\tkeeper_events = opposing_keeper.step(ball_motion,{"elapsed":frame-last_kick_frame,"aftertouch_remaining":aftertouch.remaining,\n\t\t\t"last_touch_side":last_touch_side,"opponent_owner":has_ball,"keeper_clock_bias":keeper_bias},shooting)\n'),
    ('simulation.gd',
     '\t\tvar home_events: Array = v2_keeper.step(ball_motion,{"elapsed":frame-last_kick_frame,"aftertouch_remaining":aftertouch.remaining,\n\t\t\t"last_touch_side":last_touch_side,"opponent_owner":opponents.owner >= 0},shooting)\n',
     '\t\tvar home_events: Array = v2_keeper.step(ball_motion,{"elapsed":frame-last_kick_frame,"aftertouch_remaining":aftertouch.remaining,\n\t\t\t"last_touch_side":last_touch_side,"opponent_owner":opponents.owner >= 0,"keeper_clock_bias":keeper_bias},shooting)\n'),
    # v2 edits made in the scripts before they were registered here: keeper tips (option match/keeper_tips, 29 Nov).
    ('original_keeper_actor.gd',
     '\tlateral = int(result.lateral)\n\n',
     "\tlateral = int(result.lateral)\n\n## v2 option match/keeper_tips (owner, 29 Nov: now and then a diving save should push the ball\n## round the post for a corner instead of always catching it). Not in the original, whose\n## catch ($1a02a, Kernel.catch_ball) either holds the ball or, failing, halves its speed and\n## knocks it back out (skill / 110) or lets it carry on, with a random sideways spread.\n## With tip_chance above 0, a diving catch of a hard (TIP_SPEED px per update or more), wide\n## (TIP_WIDE px or more from the goal's middle) shot is turned into a tip, tip_chance % of the\n## time: the ball goes on towards the goal line, slowed, and out past the post on its own side\n## (TIP_PAST), so the keeper's touch gives a corner. The extra random number is only drawn when\n## the option is on, so with it off every save is the original's. All the values are v2's\n## choices. Static: keepers are made afresh at restarts.\nstatic var tip_chance := 0\nconst TIP_SPEED := 4.0\nconst TIP_WIDE := 20\nconst TIP_PAST := [396, 516]     # outside the posts' frame (x 404-508, OriginalBallBoundaries)\nconst TIP_CENTRE := 456\n\n"),
    ('original_keeper_actor.gd',
     '\tvar result := Kernel.catch_ball(ball.position_fixed,ball.velocity_fixed,ball.vertical_velocity_fixed,_pixels().x,skill,cooldown,random)\n',
     '\tvar result := Kernel.catch_ball(ball.position_fixed,ball.velocity_fixed,ball.vertical_velocity_fixed,_pixels().x,skill,cooldown,random)\n\tif result.caught and _tip_shot(ball) and random.next_word() % 100 < tip_chance:\n\t\tresult = _tip(ball)\n\t\tevents.append("tipped")\n'),
    ('original_keeper_actor.gd',
     '\treturn bool(result.caught)\n',
     '\treturn bool(result.caught)\n\n## A diving save at a hard, wide shot (see tip_chance).\nfunc _tip_shot(ball: OriginalBallMotion) -> bool:\n\tif tip_chance <= 0 or mode != "save" or not save_kind in ["high_diving", "low_diving"]:\n\t\treturn false\n\tvar v := Vector2(ball.velocity_fixed) / 65536.0\n\treturn v.length() >= TIP_SPEED and absi((ball.position_fixed.x >> 16) - TIP_CENTRE) >= TIP_WIDE\n\n\n## The tip: on towards the goal line at half speed (at least 1.5 px per update), and across fast\n## enough to cross it past the post on the ball\'s side, a little lift as the original\'s\n## deflections have. Not caught; cooldown 15 as the original\'s deflection, so the diving keeper\n## doesn\'t take it again.\nfunc _tip(ball: OriginalBallMotion) -> Dictionary:\n\tvar p := Vector2(ball.position_fixed) / 65536.0\n\tvar v := Vector2(ball.velocity_fixed) / 65536.0\n\tvar line := 0.0 if side == 0 else 1391.0\n\tvar vy := signf(line - p.y) * maxf(absf(v.y) * 0.5, 1.5)\n\tvar updates := maxf(absf(line - p.y) / absf(vy), 1.0)\n\tvar out := 1 if p.x >= TIP_CENTRE else 0\n\tvar vx := (float(TIP_PAST[out]) - p.x) / updates\n\tvx = maxf(vx, 1.0) if out == 1 else minf(vx, -1.0)\n\treturn {"caught": false, "velocity": Vector2i(int(vx * 65536.0), int(vy * 65536.0)),\n\t\t"vertical_velocity": ball.vertical_velocity_fixed + 30000, "cooldown": 15, "save_count": 1}\n\n'),
]
