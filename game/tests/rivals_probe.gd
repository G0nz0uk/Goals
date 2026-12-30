extends SceneTree
## Rivals and new signings (C26Moves.rival_sale, old_rival; C26Market.settled; the owner, 20 Dec): derby rivals hardly ever deal,
## a player who left a club won't join its rivals for a while, and one who has just joined stays put.
##   godot --headless --path game --script res://tests/rivals_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


func _id(pack: Dictionary, name: String) -> String:
	return pack.teams.filter(func(t): return t.name == name)[0].id


func _init() -> void:
	Settings.PATH = "user://rivals_test_settings.cfg"   # never the player's own
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	C26Career.DIR = "user://rivals_test"
	if not "england-2026-27" in C26Pack.installed().keys():
		print("RIVALS: skipped, no English pack here")
		quit()
		return
	var pack := C26Pack.load_pack("england-2026-27")
	var squads := C26Squads.load_squads("england-2026-27")
	var arsenal := _id(pack, "North London Red")
	var spurs := _id(pack, "North London White")
	var leeds := _id(pack, "Yorkshire White")
	var c := C26Career.start(pack, arsenal, 7, squads)
	check(C26Moves.rivals(c, arsenal, spurs) and C26Moves.rivals(c, spurs, arsenal) and not C26Moves.rivals(c, arsenal, leeds), "North London Red and North London White are rivals, Leeds not")
	# North London White won't sell to you, but for the odd one.
	var sq: Array = C26Market.squad(c, spurs).players
	var refused := 0
	for i in sq.size():
		refused += int(C26Moves.rival_sale(c, spurs, arsenal, sq[i]) != "")
	check(refused >= sq.size() - 3 and refused > 0, "North London White refuse nearly all (%d of %d)" % [refused, sq.size()])
	var reason := ""
	for i in sq.size():
		var st := C26Market.stance(c, spurs, i)
		if String(st.reason).contains("RIVALS"):
			reason = st.reason
	check(reason == "NORTH LONDON WHITE WON'T DEAL WITH THEIR RIVALS NORTH LONDON RED", "the player's page says why (%s)" % reason)
	var reserve := -1
	for i in sq.size():
		if int(sq[i].shirt) > 11 and C26Moves.rival_sale(c, spurs, arsenal, sq[i]) != "":
			reserve = i
	check(reserve >= 0 and C26Moves.loan_refusal(c, spurs, reserve).contains("RIVALS"), "nor lend him")
	# A North London White player gone to Leeds: not to North London Red this season or next, in five seasons he would, and more of them each
	# season in between.
	var men := []
	for p in sq.duplicate(true):
		C26Moves.left_club(c, p, spurs)
		men.append(p)
	var year := c.year
	var willing := []
	for gone in 6:
		c.year = year + gone
		willing.append(men.filter(func(p): return C26Moves.old_rival(c, arsenal, p) == "").size())
	c.year = year
	check(willing[0] == 0 and willing[1] == 0 and willing[5] == men.size() and willing[2] <= willing[3] and willing[3] <= willing[4] and willing[4] < men.size(), "fading: %s of %d" % [willing, men.size()])
	check(C26Moves.old_rival(c, leeds, men[0]) == "" and C26Moves.move_refusal(c, leeds, arsenal, men[0]).contains("RIVALS SO SOON"), "he'd go anywhere else; his page says why: %s" % C26Moves.move_refusal(c, leeds, arsenal, men[0]))
	# Just joined: he won't talk, nor be lent. Bought in January: still not in the summer, free the January after.
	var p: Dictionary = C26Market.squad(c, leeds).players[14]
	c.season.s.day = 25
	C26Market.joined(c, p)
	check(C26Market.settled(c, p) and C26Moves.move_refusal(c, leeds, arsenal, p).contains("ONLY JOINED") and C26Moves.loan_refusal(c, leeds, 14).contains("ONLY JOINED"), "just joined: %s" % C26Moves.interest(c, leeds, p))
	c.season.s.label = "%d/%02d" % [year + 1, (year + 2) % 100]
	c.year = year + 1
	c.season.s.day = 1
	check(C26Market.settled(c, p) and C26Market.settled_text(c, leeds, p).contains("LAST JANUARY"), "bought in January: not in the summer")
	c.season.s.day = 25
	check(not C26Market.settled(c, p), "the January after he may go")
	c.season.s.day = 1
	p.moved_jan = false
	check(not C26Market.settled(c, p), "bought in the summer: he may go the summer after")
	# Two seasons of computer deals: rivals hardly ever deal, nobody joins a former club's rivals within two seasons.
	c = C26Career.start(pack, arsenal, 7, squads)
	var between := 0
	var deals := 0
	var soon := []
	for season in 2:
		c.simulate_season()
		for t in c.transfers:
			if String(t.season) != String(c.season.s.label) or not c.clubs.has(String(t.from)) or not c.clubs.has(String(t.to)):
				continue
			deals += 1
			between += int(C26Moves.rivals(c, String(t.from), String(t.to)))
		for id in C26Ages._clubs(c):
			for q in C26Market.squad(c, id).players:
				for was in q.get("left", {}):
					if String(was) != String(q.get("left_last", "")) and C26Moves.rivals(c, String(was), id) and int(q.left[was]) < c.year and c.year - int(q.left[was]) < 2 and String(q.get("moved", "")) == String(c.season.s.label):
						soon.append("%s %s>%s" % [q.name, c.name_of(String(was)), c.name_of(id)])
		c.next_season()
	check(deals > 100 and between <= deals / 50, "rivals dealt %d times in %d deals" % [between, deals])
	print("RIVALS: %d deals in two seasons, %d between rivals" % [deals, between])
	check(soon.is_empty(), "joined a former club's rivals within two seasons: %s" % [soon])
	# Off: as before.
	Settings.set_value("teams", "rivals", false)
	check(C26Moves.rival_sale(c, spurs, arsenal, sq[0]) == "" and C26Moves.old_rival(c, arsenal, men[0]) == "", "the option off: no rivals")
	Settings.set_value("teams", "rivals", true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	print("RIVALS: %d checks, %d failures" % [checks, failures])
	quit()
