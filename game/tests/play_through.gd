extends Node
## Plays a whole match as a person does (the owner, 21 Dec: "play some full matches and test play"): from the menu's PLAY, through
## the match screen, with the real keys, to full time and back, then checks the result went where it should. The player here runs
## at the ball, dribbles upfield, passes now and then and shoots near goal. APPDATA must be a copy of the player's folder.
##   godot --headless --fixed-fps 50 --audio-driver Dummy --path game res://tests/play_through.tscn -- <single|career|league|cup|intl|nations_away|nations_leg2|nations_final> <length 0-4> <seed> [folder for pictures] --length=<the same>
## --levels=0,0: the competition's own computer and keeper level (0 hard, 1 medium, 2 easy; 28 Dec). --through: he plays through
## balls too (J held, then let go), with --set=through_ball="one" or "all".
## --any-teams (single): two teams from any of the lists, by the seed. --slow-ok: no complaint when the computer is busy.
## Prints "PLAY <what>: n checks, m failures" and the match's figures.

var checks := 0
var failures := 0
var what := ""
var nations := ""   # the Nations Series match wanted: away, leg2 or final
var at := -1        # its number
var length := 1
var shots := ""
var step := 0
var n := 0
var r := RandomNumberGenerator.new()
var flow
var state := -1
var state_for := 0
var longest := {}
var still := 0
var still_most := 0
var ball_was := Vector2.ZERO
var with_ball := 0
var tap := 0
var pass_way := Vector2.ZERO
var taken := 0
var goals_seen := 0
var before := ""
var kinds := {}
var balls := 0        # through balls played: his, the other side's
var theirs := 0
var due := {}


func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", text)


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	what = a[0]
	if what.begins_with("nations_"):
		nations = what.get_slice("_", 1)
		what = "intl"
	length = int(a[1])
	r.seed = int(a[2])
	shots = a[3] if a.size() > 3 and not a[3].begins_with("--") else ""
	if not ProjectSettings.globalize_path("user://").contains("goals-soak"):
		print("PLAY: refused, not in a copy")
		get_tree().quit()
		return
	if "--shuffle" in a:
		print("settings: ", preload("res://tests/shuffle_settings.gd").shuffle(r))
	for sa in OS.get_cmdline_user_args():   # --set=name=value,name=value: these options of the match, for finding one at fault
		if sa.begins_with("--set="):
			for kv in sa.trim_prefix("--set=").split(","):
				Settings.set_value(["match", "teams", "display"].filter(func(x): return Settings.DEFAULTS[x].has(kv.get_slice("=", 0)))[0], kv.get_slice("=", 0), _value(kv.get_slice("=", 1)) if kv.get_slice("=", 1) in ["true", "false"] or kv.get_slice("=", 1).is_valid_int() else kv.get_slice("=", 1))
	process_mode = Node.PROCESS_MODE_ALWAYS
	_begin.call_deferred()


## The competition's own levels, from --levels=.
func _levels() -> Array:
	for sa in OS.get_cmdline_user_args():
		if sa.begins_with("--levels="):
			return Array(sa.trim_prefix("--levels=").split(",")).map(func(x): return int(x))
	return MatchLevels.UNSET.duplicate()


## A setting from the command line: a number, true or a plain word (Windows drops a word's quotes).
func _value(text: String) -> Variant:
	var v: Variant = str_to_var(text)
	return text if v == null else v


func _begin() -> void:
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _teams(count: int) -> Array:
	var out := []
	var all := Teams.original("c26_first_division.tms")
	for i in count:
		out.append({"spec": "c26_first_division.tms:" + all[i].name, "name": String(all[i].name), "human": i == 0})
	return out


## The page with PLAY on it, and the competition behind it.
func _open(main: Node) -> String:
	match what:
		"career":
			if C26Career.load_slot(C26Career.slot) == null:   # a copy with no career: a new one, up to its first match
				var ids := C26Pack.installed().keys()
				ids.sort()
				var made := C26Career.start(C26Pack.load_pack(ids[0]), "grimsby_town" if r.randf() < 0.5 else "arsenal", r.randi() % 1000 + 1, C26Squads.load_squads(ids[0]))
				while made.pending().is_empty() and made.season.s.day < 60:
					made.advance()
				made.save(C26Career.slot)
			var on := C26Career.load_slot(C26Career.slot)   # one already played in: on to its next match
			var days := 0
			while on.pending().is_empty() and not on.season.finished() and days < 60:
				on.advance()
				days += 1
			if days > 0:
				on.save(C26Career.slot)
			if _levels() != MatchLevels.UNSET:
				var mine := C26Career.load_slot(C26Career.slot)
				mine.levels = _levels()
				mine.save(C26Career.slot)
			return "c26"
		"league":
			var l := League.new()
			l.teams = _teams(4)
			l.make_fixtures()
			while not l.human_in(l.next_index()):
				var g := l.quick_result(l.next_index(), r)
				l.record(l.next_index(), g.x, g.y)
			l.levels = _levels()
			l.save()
			return "league_table"
		"cup":
			var c := Cup.new()
			c.rounds_count = 1
			for k in c.stages:
				c.stages[k] = {"legs": 1, "extra_time": true, "penalties": 1}
			c.teams = _teams(2)
			c.start(5)
			c.levels = _levels()
			c.save()
			return "cup_table"
		"intl" when nations != "":
			var t: Tournament
			for go in 400:
				t = Tournament.create("nations", String(Tournament.eligible("nations").filter(func(x): return nations != "final" or x.name == "Spain")[0 if nations != "away" else r.randi() % 54].spec), r.randi() % 100000)
				while t.next_index() >= 0:
					at = t.next_index()
					var f: Dictionary = t.fixtures[at]
					if t.human_in(at) and {"away": f.stage == "group" and bool(t.teams[f.away].human), "leg2": f.has("first"), "final": f.stage == "final"}[nations]:
						break
					var q := t.quick(at, r)
					t.record(at, q.hg, q.ag, q.et, q.pens, {}, q.ft)
				if t.next_index() >= 0:
					break
			print("NATIONS ", nations, ": ", t.fixture_text(at), ", first leg ", t.carried(at))
			t.save()
			return "intl_table"
		"intl":
			var t := Tournament.create("world", String(Tournament.eligible("world")[0].spec), 7)
			while not t.human_in(t.next_index()):
				var i := t.next_index()
				var q := t.quick(i, r)
				t.record(i, q.hg, q.ag, q.et, q.pens, {}, q.ft)
			t.levels = _levels()
			t.save()
			return "intl_table"
	return "single"


func _result() -> String:
	match what:
		"career":
			var f := C26View.club_last(C26Career.load_slot(C26Career.slot))
			return "%s %d-%d %s" % [f.home, f.hg, f.ag, f.away] if not f.is_empty() else ""
		"league":
			var l := League.load_from()
			return str(l.fixtures.filter(func(f): return f.has("details") ).map(func(f): return [f.home, f.away, f.details.goals.size()]))
		"cup":
			return str(Cup.load_from().rounds).left(400)
		"intl":
			var t := Tournament.load_from()
			return str(t.fixtures.filter(func(f): return bool(f.get("played", false))).map(func(f): return [f.home, f.away, f.hg, f.ag]))
	return ""


var slow := 0        # times the updates were found too slow (a picture has 20 ms)
var slow_from := 0


func _process(_d: float) -> void:
	n += 1
	var now := get_tree().current_scene
	if now == null:
		return
	if n > 400000:
		check(false, "never ended: step %d" % step)
		_end()
		return
	if step == 0 and "_current" in now and n > 20:
		OriginalAssets.match_length_option = length
		now._show(_open(now))
		before = _result()
		step = 1
		n = 0
	elif step == 1 and n == 20:
		_shot("1 menu")
		if what == "single":
			if "--any-teams" in OS.get_cmdline_user_args():
				var pool := []
				for list in Teams.all_files(Teams.DISK_FILES):
					for t in Teams.original(list[0]):
						pool.append("%s:%s" % [list[0], t.name])
				var one: String = pool[r.randi() % pool.size()]
				var two := one
				while two == one:
					two = pool[r.randi() % pool.size()]
				OriginalAssets.select_teams(one, two)
				print("teams: %s v %s" % [one, two])
			now._replace(now._match_screen())
		else:
			now._screen.chosen.emit("play")
		step = 2
		n = 0
	elif step == 2 and n == 20:
		_shot("2 match screen")
		if not now._screen.has_signal("start_match"):
			check(false, "PLAY didn't open the match screen: on %s" % now._current)
			_end()
			return
		now._screen.start_match.emit()
		step = 3
		n = 0
	elif step == 3 and not "_current" in now and now.get("flow") != null:
		if flow == null:
			flow = now.flow
			var asked := _levels()
			if asked != MatchLevels.UNSET:
				check(now.model.computer_difficulty == int(asked[0]) * 25 and now.model.keeper_bias == -(int(asked[1]) - 1) * 15,
					"the competition's levels in the match: %s, not %d and %d" % [asked, now.model.computer_difficulty, now.model.keeper_bias])
			print("%s v %s, %s" % [flow.names[0], flow.names[1], MatchFlow.LENGTH_NAMES[length]])
		_play(now)
	elif step == 3 and "_current" in now and flow != null:
		step = 4
		n = 0
	elif step == 4 and n == 40:
		_shot("9 after")
		check(not OriginalAssets.competition(), "the match is still in hand")
		var after := _result()
		if what != "single":
			check(after != before, "the result wasn't recorded")
			check(now._current == {"career": "c26", "league": "league_table", "cup": "cup_table", "intl": "intl_table"}[what], "back on another page: %s" % now._current)
		if nations != "":
			var t := Tournament.load_from()
			var f: Dictionary = t.fixtures[at]
			var got := [0, 0]
			for g in flow.goals:
				if not bool(g.get("shootout", false)):
					got[int(g.side)] += 1
			if bool(t.teams[f.away].human):
				got.reverse()
			check(bool(f.played) and got == [int(f.hg), int(f.ag)], "the score was recorded the right way round: %s, %s" % [got, [f.hg, f.ag]])
			check(not t.is_knockout(at) or Tournament.winner_of(f) >= 0, "the tie has a winner")
			print("NATIONS result: ", t.last_result)
		print("recorded: ", after.right(120) if what != "career" else after)
		_end()


func _end() -> void:
	set_process(false)
	print("longest in each state (updates): ", longest)
	print("PLAY %s: %d checks, %d failures" % [what, checks, failures])
	await get_tree().process_frame
	get_tree().quit()


func _shot(name: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [shots, what, name.replace(" ", "_")])


## Half time (22 Dec): the assistant's page, all of it agreed to, and a change of tactic that reaches the players.
func _advice(now: Node) -> void:
	var screen: Control = now._break_layer.get_child(0)
	if not screen.can_advise:
		return
	screen.assistant.emit()
	var page: Control = now._break_layer.get_child(now._break_layer.get_child_count() - 1)
	check(page is AssistantPage, "the assistant's page opens")
	if not page is AssistantPage:
		return
	print("assistant: ", " / ".join(page.advice.lines), "  subs: ", page.advice.subs.map(func(s): return "%s for %s, %s" % [s.on.name, s.off.name, s.why]))
	var used: int = now.flow.subs_used[0]
	page.press(page._ids()[0] if page._ids()[0] != "done" else "tactic")
	check(now.flow.subs_used[0] == used + page.advice.subs.size(), "his substitutions are made")
	var roles = now.model.formation.roles
	page.set_tactic.call((int(page.advice.tactic) + 1) % TacticList.count())
	check(now.model.formation.roles != roles and now.model.formation.roles.size() == 10, "the tactic changes on the pitch")
	var second := int(page.advice.tactic)   # --tactic=n: the second half in that one (TacticList)
	for sa in OS.get_cmdline_user_args():
		if sa.begins_with("--tactic="):
			second = int(sa.trim_prefix("--tactic="))
	page.set_tactic.call(second)
	print("second half: ", TacticList.name_of(second))
	page.press("done")
	check(screen.visible, "back at half time")


func _play(now: Node) -> void:
	var m = now.model
	var f = now.flow
	if n % 10 == 0 and now._cost_sim > 15.0 and not "--slow-ok" in OS.get_cmdline_user_args():
		slow += 1
		if slow in [6, 50, 200]:
			check(false, "updates take %.1f ms, the last 10 %d ms, in %s, half %d minute %d" % [now._cost_sim, Time.get_ticks_msec() - slow_from, MatchFlow.State.keys()[f.state], f.half, f.minute()])
	if n % 10 == 0:
		slow_from = Time.get_ticks_msec()
	if now._break_layer != null:
		_hands_off()
		if state != 100 + f.half + int(f.state) * 10:
			state = 100 + f.half + int(f.state) * 10
			state_for = 0
		state_for += 1
		if state_for == 60:
			_shot("5 break %d" % f.half if f.state != MatchFlow.State.FULL_TIME else "8 full time")
			if f.state == MatchFlow.State.FULL_TIME:
				_figures(f)
		if state_for == 70 and f.state != MatchFlow.State.FULL_TIME:
			_advice(now)
		if state_for > 100:
			state_for = 0
			now._break_layer.get_child(0).resume.emit()
		return
	if f.state != state:
		if state >= 0 and state < 100:
			var key: String = MatchFlow.State.keys()[state]
			longest[key] = maxi(longest.get(key, 0), state_for)
		state = f.state
		state_for = 0
		kinds[state] = int(kinds.get(state, 0)) + 1
		if kinds[state] <= 2 and state != MatchFlow.State.PLAY:
			due["3 %s %d" % [MatchFlow.State.keys()[state], kinds[state]]] = 45
	if not now.replaying:   # not the goals shown again, at full time all of them
		state_for += 1
	elif f.state == MatchFlow.State.FULL_TIME and not "7 highlights" in kinds:
		kinds["7 highlights"] = 1
		due["7 highlights"] = 100
	if state_for == 3000 and state != MatchFlow.State.PLAY:
		check(false, "a minute in %s, half %d, minute %d" % [MatchFlow.State.keys()[state], f.half, f.minute()])
		_shot("STUCK")
		_end()
	if state == MatchFlow.State.PLAY and state_for in [250, 700]:
		due["4 play %d %d" % [int(kinds[state]), state_for]] = 1
	for k in due.keys():
		due[k] -= 1
		if due[k] <= 0:
			due.erase(k)
			if taken < 22:
				taken += 1
				_shot(k)
	if state == MatchFlow.State.PLAY and not now.replaying:
		still = still + 1 if m.ball.distance_to(ball_was) < 0.5 else 0
		ball_was = m.ball
		if still == 1000:
			check(false, "the ball lay still for 20 seconds in play, at %s, half %d minute %d" % [m.ball, f.half, f.minute()])
			_shot("STILL")
		still_most = maxi(still_most, still)
		if not Rect2(-300, -300, 1512, 1991).has_point(m.ball):
			check(false, "the ball far off the field: %s" % m.ball)
	if f.goals.size() > goals_seen:
		goals_seen = f.goals.size()
		due["6 goal %d" % goals_seen] = 60
		_save_goal(now)
	_keys(now, m, f)


## The goal saved as S does, and opened again (ReplayStore): the same teams and score.
func _save_goal(now: Node) -> void:
	var path: String = now._save_replay()
	var d := ReplayStore.load_file(path)
	check(not d.is_empty() and d.score == now.flow.score and d.history.size() == now.history.size(), "a saved goal doesn't open again: %s" % path)
	if not d.is_empty():
		for k in 2:
			var was := OriginalAssets.side_team(k)
			var got := ReplayStore.team_from(d.teams[k]) if not d.teams[k].is_empty() else Teams.find([d.home, d.away][k])
			check(got != null and got.name == was.name and got.kit == was.kit, "a saved goal with another team: %s" % was.name)
	DirAccess.remove_absolute(path)


## What a person's hands do.
func _keys(now: Node, m, f) -> void:
	var way := Vector2.ZERO
	var fire := false
	if now.replaying:
		fire = n % 200 < 4
	elif now._sub_open:
		fire = n % 40 < 4
	elif f.state == MatchFlow.State.PLAY and m.has_ball:
		with_ball += 1
		var goal: Vector2 = Vector2(456, 0) - m.player
		way = goal
		if goal.length() < 330.0:
			fire = with_ball % 30 >= 8 and with_ball % 30 < 18   # a shot, some power on it
		else:
			if with_ball % 90 == 1:
				pass_way = [Vector2(0, -1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0)][r.randi() % 5]
			if with_ball % 90 > 45:
				way = pass_way
			fire = with_ball % 90 >= 60 and with_ball % 90 < 64    # a pass
	elif f.state == MatchFlow.State.PLAY:
		with_ball = 0
		way = m.ball - m.player
		if way.length() < 5.0:
			way = Vector2.ZERO
		fire = way.length() < 26.0 and way.length() > 12.0 and n % 50 < 3   # a tackle
	else:   # set pieces: a little aim, then the kick
		way = Vector2([-1, 1, 0][(n / 150) % 3], -1) if n % 150 < 30 else Vector2.ZERO
		fire = n % 75 >= 50 and n % 75 < 62
	if now._ends_swapped and not f.human_aiming():
		way = -way
	var d := way.normalized()
	_key(KEY_LEFT, d.x < -0.38)
	_key(KEY_RIGHT, d.x > 0.38)
	_key(KEY_UP, d.y < -0.38)
	_key(KEY_DOWN, d.y > 0.38)
	# With --through: J held for the run early in each spell on the ball, then let go.
	var through: bool = "--through" in OS.get_cmdline_user_args() and f.state == MatchFlow.State.PLAY and m.has_ball and not now.replaying and with_ball % 60 >= 3 and with_ball % 60 < 20
	_key(KEY_J, through)
	_key(KEY_SPACE, fire and not through)
	balls = m.through.played
	theirs = m.opponents.through.by_computer


func _hands_off() -> void:
	for k in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_SPACE, KEY_J]:
		_key(k, false)


func _key(code: int, pressed: bool) -> void:
	if Input.is_physical_key_pressed(code) == pressed:
		return
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.keycode = code as Key
	e.pressed = pressed
	Input.parse_input_event(e)


func _figures(f) -> void:
	print("full time %s, updates %d" % [f.score, n])
	print("through balls: his %d, theirs %d" % [balls, theirs])
	print("scorers: %s | %s" % [f.scorers_text(0), f.scorers_text(1)])
	print("report: ", f.report_stats())
	print("cards %d, injuries %d, subs %d, still at most %.1f s" % [f.card_log.size(), f.injury_log.size(), f.subs_log.size(), still_most / 50.0])
	var rated: Array = f.player_ratings()
	for side in 2:
		var mine := rated.filter(func(x): return int(x.side) == side)
		check(mine.size() >= 11, "rated players: %d" % mine.size())
		print("  %s: %s" % [f.names[side], ", ".join(mine.slice(0, 5).map(func(x): return "%s %.1f (%d g %d a %d/%d p %d w)" % [x.name, x.rating, x.goals, x.assists, x.passes_ok, x.passes, x.won]))])
	for x in rated:
		if int(x.goals) > 0:
			check(String(x.name) in f.scorers_text(int(x.side)), "a scorer missing from the scorers' line: %s, %s" % [x.name, f.scorers_text(int(x.side))])
	check(f.goals.filter(func(g): return not bool(g.get("shootout", false))).size() == int(f.score[0]) + int(f.score[1]) or f.extra > 0, "goals and score")
