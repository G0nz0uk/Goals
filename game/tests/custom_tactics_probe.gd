extends SceneTree
## The player's own tactics (the owner, 23 Dec; TacticList.MINE): kept and read back, every place the ball can be, a match played with
## one, the same on both computers over LAN, and what's left when one is deleted. Prints "CUSTOM TACTICS: n checks, m failures".
##   godot --headless --path game --script res://tests/custom_tactics_probe.gd

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _spots(ti: int, cell: int) -> Array:
	return TacticList.roles(ti).map(func(r): return [int(r[cell].x), int(r[cell].y)])


func _init() -> void:
	var packs := C26Pack.installed()
	if TacticList.roles(2).size() != 10 or packs.is_empty():
		print("CUSTOM TACTICS: skipped (no game files or career pack)")
		quit()
		return
	TacticList.PATH = "user://custom_tactics_test_%d.json" % OS.get_process_id()
	TacticList._mine = null
	var me := TacticList.MINE
	check(TacticList.valid(me) == 2 and not me in TacticList.choices(), "none to start with")
	for base in TacticList.count():
		TacticList.save_mine(me, {"base": base, "with": _spots(base, TacticList.WITH), "without": _spots(base, TacticList.WITHOUT)})
		check(TacticList.role_lists(me) == TacticList.role_lists(base), "%s as it is, nobody moved: the same" % TacticList.name_of(base))
	var with := _spots(2, TacticList.WITH)
	var without := _spots(2, TacticList.WITHOUT)
	with[8] = [100, 200]        # a wide midfielder right up the wing
	without[8] = [300, 1200]    # and behind the back four
	TacticList.save_mine(me, {"base": 2, "with": with, "without": without})
	TacticList._mine = null     # as the next time the game starts
	var was := TacticList.role_lists(2)
	var now := TacticList.role_lists(me)
	check(now[8][TacticList.WITH] == [100, 200] and now[8][TacticList.WITHOUT] == [300, 1200], "he stands where he was put (%s, %s)" % [now[8][TacticList.WITH], now[8][TacticList.WITHOUT]])
	check(range(10).all(func(r): return r == 8 or now[r] == was[r]), "nobody else has moved")
	check(range(144, 152).all(func(c): return now[8][c] == was[8][c]), "restarts as they were")
	check(range(24, 144).all(func(c): return now[8][c][1] <= was[8][c][1]) and range(12, 24).all(func(c): return now[8][c][1] >= was[8][c][1]), "further up wherever we have it, further back wherever they do")
	check(now.all(func(r): return r.all(func(p): return p[0] >= 0 and p[0] <= 912 and p[1] >= 0 and p[1] <= 1392)), "always on the pitch")
	check(me in TacticList.choices() and TacticList.name_of(me) == "MY TACTIC 1" and BestLineup.lines_of(me) == BestLineup.lines_of(2) and TacticList.counts(me) == [4, 4, 2], "offered, with 4-4-2's lines")
	_matches(packs, me)
	_lan(me, now)
	for bad in ["{", "[]", '{"100": 3}', '{"100": {"base": 2, "with": [], "without": []}}', '{"100": {"base": 99}}', '{"7": {"base": 2}}']:
		FileAccess.open(TacticList.PATH, FileAccess.WRITE).store_string(bad)
		TacticList._mine = null
		TacticList.forget()
		check(TacticList.valid(me) == 2 and TacticList.choices().size() == TacticList.built_in().size(), "a spoilt file is left out: %s" % bad)
	DirAccess.remove_absolute(TacticList.PATH)
	print("CUSTOM TACTICS: %d checks, %d failures" % [checks, failures])
	quit()


## A team set to it plays it: he's further up with the ball and further back without it, and a match is the same every time.
func _matches(packs: Dictionary, me: int) -> void:
	C26Career.DIR = "user://custom_tactics_none"
	var c := C26Career.start(C26Pack.load_pack(packs.keys()[0]), "tottenham_hotspur", 1)
	var all := C26Market.all_squads(c)
	var seen := {}
	var scores := []
	for ti in [2, me, me]:
		OriginalAssets.select_teams("c26:tottenham_hotspur", "c26:arsenal")
		OriginalAssets.match_team = [C26Squads.team_for("tottenham_hotspur", "North London White", all), C26Squads.team_for("arsenal", "North London Red", all)]
		OriginalAssets.match_team[0].default_tactic = ti
		OriginalAssets.match_team_changed()
		var y := {true: [0.0, 0], false: [0.0, 0]}
		var g := MatchRunner.play(7, 0, 0, [0, 0], 1, Callable(), [], func(m, f):
			# The first half only (they change ends after it), and against his team-mates: the whole side goes up and back with the play.
			if f.state == MatchFlow.State.PLAY and f.half == 1 and (m.home_cpu.owner > 0 or m.opponents.owner > 0):
				var mv: OriginalLocomotion = f._mover(m, 0, 9)
				var k: bool = m.home_cpu.owner > 0
				var rest := 0.0
				for i in range(1, 11):
					var mate: OriginalLocomotion = f._mover(m, 0, i)
					rest += mate.fixed_position.y / 65536.0 / 10.0
				y[k][0] += mv.fixed_position.y / 65536.0 - rest
				y[k][1] += 1)
		check(g.finished, "%s: a match to the end, %s" % [TacticList.name_of(ti), g.score])
		seen[ti] = [y[true][0] / maxi(y[true][1], 1), y[false][0] / maxi(y[false][1], 1)]
		scores.append([g.score, g.updates, y])
	print("  his place up the pitch with the ball and without: %s" % seen)
	check(scores[1] == scores[2], "the same match twice")
	check(scores[0] != scores[1], "and not the one 4-4-2 plays")
	check(seen[me][1] - seen[me][0] > seen[2][1] - seen[2][0] + 60.0, "he goes up and comes back further than in 4-4-2")


## The computer that joins has none, or others of its own: it plays by the host's.
func _lan(me: int, want: Array) -> void:
	OriginalAssets.match_team[0].default_tactic = me
	var setup: Dictionary = bytes_to_var(var_to_bytes(Lan.make_setup(0)))
	var other := _spots(1, TacticList.WITH)
	TacticList.save_mine(me, {"base": 1, "with": other, "without": other})
	check(TacticList.role_lists(me) != want, "the other computer's own is another")
	Lan.apply_setup(setup)
	check(TacticList.valid(OriginalAssets.side_team(0).default_tactic) == me and TacticList.role_lists(me) == want, "it plays the host's in the match")
	check(OriginalAssets.json("res://assets/original/tactics/home-tactic.json").roles == want, "in the simulation too")
	Lan.close()
	Lan._saved_settings = {}
	check(TacticList.role_lists(me) != want, "and has its own back afterwards")
	TacticList.save_mine(me, {})
	check(TacticList.valid(me) == 2 and TacticList.name_of(me) == "4-4-2" and TacticList.role_lists(me) == TacticList.role_lists(2), "deleted: a team set to it plays 4-4-2")
