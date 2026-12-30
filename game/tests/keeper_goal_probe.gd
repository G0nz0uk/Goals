extends SceneTree
## 22 Dec, the owner played with a midfielder in goal: SQUAD's swap refuses it while a goalkeeper can play, a career saved so is
## put right as it loads, and a change of tactic leaves the keeper alone. Also three men's hair, the moves in and out, and the
## board behind the top goal on every pitch. godot --headless --path game --script res://tests/keeper_goal_probe.gd

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("ok    " if ok else "FAIL  ") + what)


func at(c: C26Career, shirt: int) -> int:
	var players: Array = C26Market.squad(c, c.club).players
	for i in players.size():
		if int(players[i].shirt) == shirt:
			return i
	return -1


func _init() -> void:
	for s in ["norm", "wet", "muddy", "wembl", "dry", "snow", "plastic"]:
		var img := V2Surfaces.recolour(PitchMap.decode(OriginalBinary.file("v%s1.pit" % V2Surfaces.picture(s))).to_image(), s)
		img.convert(Image.FORMAT_RGBA8)
		(load("res://scripts/match/match_view.gd") as GDScript).end_board_forward(img)
		var led = load("res://scripts/match/v2_led_boards.gd").new("", 0)
		led.find(img)
		var ends: Array = led.boards.filter(func(b): return b.along_x and b.rect.size.x > 900)
		check(led.boards.size() == 4, "%s: four boards, none over the players' tunnel %s" % [s, led.boards.map(func(b): return b.rect)])
		check(ends.size() == 1 and int(ends[0].rect.position.y) == 34 and int(ends[0].rect.size.y) == 14, "%s: the board behind the top goal is found, clear of the stand %s" % [s, ends.map(func(b): return b.rect)])
	for x in [["MANUEL BERENI", 1, 0], ["LUCCA BERSTELL", 0, 3], ["ANGELOS KOVSKU", 0, 3]]:
		check(int(Looks.from_face(x[1], x[0]).hair) == x[2], "%s's hair is %s" % [x[0], TeamCsv.HAIR_WORDS[x[2]]])
	# The owner, 26 Dec: Bellinskic, Matong and Room, and the African countries the squad file has as fair.
	for x in [["JILI BELLINSKIC", 0, 8, true], ["JOSS BELLINSKIC", 0, 8, true], ["ARMEL MATONG", 2, 90, true], ["EMAD BOOK", 2, 164, true], ["MAILL MARIST", 0, 186, true],
			["CAMILO MALEON", 0, 215, true], ["SULEIMAN ZAKARIA", 0, 106, true], ["YOUSSEF BOURIA", 0, 115, false], ["JAYDEN MICKMARD", 0, 8, false]]:
		check((int(Looks.from_face(x[1], x[0], x[2]).skin) >= 3) == x[3], "%s's skin" % x[0])
	var ids := C26Pack.installed().keys()
	if ids.is_empty():
		print("KEEPER: no 2026/27 pack imported, the rest skipped")
		quit(mini(failures, 1))
		return
	var c := C26Career.start(C26Pack.load_pack(ids[0]), "tottenham_hotspur", 7)
	var players: Array = C26Market.squad(c, c.club).players
	var keeper := at(c, 1)
	var man := at(c, 8)
	check(int(players[keeper].position) == 0, "a goalkeeper starts in goal")
	check(C26Market.swap_refused(c, keeper, man) != "" and C26Market.swap_refused(c, man, keeper) != "", "an outfield player can't go in goal: %s" % C26Market.swap_refused(c, keeper, man))
	var other := -1
	for i in players.size():
		if i != keeper and int(players[i].position) == 0:
			other = i
	check(other >= 0 and C26Market.swap_refused(c, keeper, other) == "", "another goalkeeper can")
	check(C26Market.swap_refused(c, man, at(c, 9)) == "", "two outfield players can change places")
	var wrong := 0
	for t in TacticList.count():
		var sq: Dictionary = C26Market.squad(c, c.club).duplicate(true)
		sq.tactic = t
		C26Market.seat(sq)
		wrong += int(sq.players.filter(func(p): return int(p.shirt) == 1 and int(p.position) == 0).size() != 1)
	check(wrong == 0, "no tactic moves the goalkeeper")
	C26Market.swap(c, keeper, man)   # as the owner's career was saved
	c.save("keeper_test")
	var back := C26Career.load_slot("keeper_test")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(C26Career.DIR.path_join("keeper_test.json")))
	var now: Array = C26Market.squad(back, back.club).players
	check(int(now[at(back, 1)].position) == 0, "a career saved with an outfield player in goal has its goalkeeper back when loaded")
	var shirts := now.map(func(p): return int(p.shirt)).filter(func(n): return n >= 1 and n <= 11)
	shirts.sort()
	check(shirts == range(1, 12), "and still eleven men")
	for p in players:   # nobody to keep goal
		if int(p.position) == 0:
			p.position = 1
	check(C26Market.swap_refused(c, at(c, 1), at(c, 9)) == "", "with no goalkeeper at all, anyone may go in")
	print("KEEPER: %d checks, %d failures" % [checks, failures])
	quit(mini(failures, 1))
