class_name MatchRunner
extends RefCounted
## A whole match with no screen and no input (docs/CAREER_2026_PLAN.md A.4): both sides played
## by the original's computer team code (GoalSimulation.set_home_computer; MatchFlow.scripted
## for the set pieces), the teams OriginalAssets.select_teams chose. Deterministic: the same
## teams, seed and options give the same match. About 15,000 updates for the shortest length.
##
## Returns {score, finished, updates, possession [home, away] (updates on the ball), touches,
## kicks [home, away], restarts, home_up (updates the home side had the ball in the top third),
## scorers [[side, slot], ...], extra (MatchFlow's), shootout [home, away] or []}.

const LIMIT := 400000   # updates: a stuck match gives up (finished false)


## player2 (v2, tests): called with the update number, gives the away side's {dir, fire} (GoalSimulation.player2).
## levels: [home, away] computer levels 0-2 (novice, average, ace; tests: ace v novice), else the
## Options level for both; watch: called after every update with (model, flow) (tests);
## like_match: the Options' skill effects, team levels and keeper tips too, as MatchView sets them.
static var tired_effects := false
static var start_energy: Array = [{}, {}]   # tests: MatchFlow.start_energy
static var practice := ""
static var derby_mood := -1   # tests: 0-2, this sort of derby; -1 as the fixture and the option say
static func play(seed := 0, length := -1, extra := 0, carried := [0, 0], tiring := 1, player2 := Callable(), levels := [], watch := Callable(), like_match := false) -> Dictionary:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	m.v2_seed = seed
	m.v2_goal_frame = true
	m.v2_home_keeper = true
	m.v2_ai_slide.enabled = true
	m.v2_dribble = true
	m.v2_tap_buffer_on = player2.is_valid() and Settings.get_value("match", "tap_buffer") != false   # player 2's taps, as MatchView (22 Dec)
	m.v2_close_down = bool(Settings.get_value("match", "close_down"))
	m.v2_pass_to_keeper = bool(Settings.get_value("match", "pass_to_keeper"))   # (player 2's)
	m.v2_mates_close_down = bool(Settings.get_value("match", "mates_close_down"))
	m.v2_shot_delay = bool(Settings.get_value("match", "computer_shot_delay"))
	m.v2_tuning = Settings.get_value("match", "tuning") == "v2"
	m.set_levels(int(Settings.get_value("match", "computer_level")), int(Settings.get_value("match", "keeper_level")))
	if like_match:
		m.v2_skill_effects = bool(Settings.get_value("match", "skill_effects"))
		m.v2_levels = str(Settings.get_value("match", "levels")) == "v2"
		m.v2_bar_rebound = bool(Settings.get_value("match", "bar_rebound"))
		m.v2_through_all = V2ThroughBall.mode() == "all"
		OriginalKeeperActor.tip_chance = 33 if Settings.get_value("match", "keeper_tips") else 0
		V2Woodwork.on = bool(Settings.get_value("match", "more_woodwork"))
		OriginalKeeperActor.rush = bool(Settings.get_value("match", "keeper_rush"))
		OriginalKeeperActor.gathers = bool(Settings.get_value("match", "keeper_gathers"))
		OriginalKeeperActor.wide = bool(Settings.get_value("match", "keeper_wide"))
	else:
		V2Woodwork.on = false
		OriginalKeeperActor.gathers = false
		OriginalKeeperActor.wide = false
		OriginalKeeperActor.rush = false   # the original's keepers (a static: not left from a like_match run)
	var f := MatchFlow.new(OriginalAssets.match_length() if length < 0 else length)
	f.scripted = true
	f.extra = extra
	f.fatigue_rate = tiring
	f.tired_effects = tired_effects and tiring > 1   # tests: tired players' mistakes, injuries and substitutions
	f.substitutions = f.tired_effects
	f.start_energy = start_energy
	f.rough_play = f.tired_effects
	f.kickoff_pass = player2.is_valid()
	f.derby_seed = seed
	if like_match and Settings.get_value("match", "derbies"):
		f.derby = Derbies.heat(OriginalAssets.side_team(0).name if OriginalAssets.side_team(0) else "", OriginalAssets.side_team(1).name if OriginalAssets.side_team(1) else "")
	f.derby_mood = derby_mood
	f.computer_tactics = like_match and bool(Settings.get_value("match", "computer_tactics"))
	f.practice = practice   # tests: the keeper-only practice
	f.shooter_credit = bool(Settings.get_value("match", "keeper_touch_scorer"))
	f.card_scale = MatchFlow.FEWER_CARDS if Settings.get_value("match", "cards") == "fewer" else [1, 1, 1]
	f.injury_scale = MatchFlow.FEWER_INJURIES if Settings.get_value("match", "injuries") == "fewer" else 1
	f.first = OriginalAssets.first_side()
	f.carried = carried
	f.throw_retake = bool(Settings.get_value("match", "throw_retake"))
	f.no_double_touch = bool(Settings.get_value("match", "no_double_touch"))
	for side in 2:
		var t := OriginalAssets.side_team(side)
		f.player_names[side] = t.lineup().map(func(p): return p.name.to_upper()) if t else []
		f.squads[side] = t.players.duplicate() if t else []
		f.on_pitch[side] = t.lineup().duplicate() if t else []
	f.start(m, seed & 1)
	m.set_home_computer(true)
	if levels.size() == 2:
		m.home_cpu.difficulty = clampi(int(levels[0]), 0, 2) * 25
		m.opponents.difficulty = clampi(int(levels[1]), 0, 2) * 25
	var out := {"possession": [0, 0], "touches": [0, 0], "kicks": [0, 0], "home_up": 0}
	var n := 0
	while f.state != MatchFlow.State.FULL_TIME and n < LIMIT:
		f.input_direction = -1
		f.input_fire = false
		m.player2 = player2.call(n) if player2.is_valid() and f.controls_active() else {}
		if f.before_tick(m):
			m.tick(Vector2.ZERO, false)
			f.after_tick(m)
			for e in m.home_events:
				_count(out, 0, e)
			for e in m.opponent_events:
				_count(out, 1, e)
			if m.home_cpu.owner > 0:
				out.possession[0] += 1
				if m.ball.y < 464:
					out.home_up += 1
			elif m.opponents.owner > 0:
				out.possession[1] += 1
		else:
			f.after_tick(m)
		if watch.is_valid():
			watch.call(m, f)
		n += 1
	out.score = f.score.duplicate()
	out.finished = f.state == MatchFlow.State.FULL_TIME
	out.updates = n
	out.restarts = f.restarts.size()
	out.scorers = f.goals.filter(func(g): return not bool(g.shootout)).map(func(g): return [int(g.scorer_side), int(g.scorer)])
	out.goals = f.goals.filter(func(g): return not bool(g.shootout)).map(func(g): return [int(g.side), String(g.get("name", "")), f.goal_minute(g)])
	out.own_goals = f.goals.filter(func(g): return not bool(g.shootout) and int(g.scorer_side) != int(g.side)).map(func(g): return [int(g.side), int(g.frame), g.trail])
	out.ratings = f.player_ratings()
	out.motm = f.man_of_the_match()
	out.report = f.report_stats()
	out.slides = [m.v2_home_slide.started, m.v2_ai_slide.started]
	out.energy = [range(11).map(func(i): return snappedf(f.condition(0, i).energy, 0.01)), range(11).map(func(i): return snappedf(f.condition(1, i).energy, 0.01))]
	out.injuries = f.injury_log.duplicate()
	out.fouls = (f.discipline.fouls as Array).duplicate() if not f.discipline.is_empty() else [0, 0]
	out.cards = f.card_log.size()
	out.subs = f.subs_log.map(func(e): return [int(e.side), int(e.slot)])
	out.shootout = []
	if not f._shootout.is_empty() or f.goals.any(func(g): return bool(g.shootout)):
		var s := [0, 0]
		for g in f.goals:
			if bool(g.shootout):
				s[int(g.side)] += 1
		out.shootout = s
	return out


static func _count(out: Dictionary, side: int, e: Dictionary) -> void:
	if e.kind in ["contact", "acquired", "kick", "pass", "header"]:
		out.touches[side] += 1
	if e.kind in ["kick", "pass"]:
		out.kicks[side] += 1
