extends SceneTree
## Your players set as not for sale at any price (C26Deals.keep; the owner, 22 Dec): nobody watches them, bids for them or asks to
## borrow them, through a whole summer window; saved with the career; and undone by letting clubs bid or by listing him.
##   godot --headless --path game --script res://tests/not_for_sale_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


func _init() -> void:
	Settings.PATH = "user://not_for_sale_test_settings.cfg"   # never the player's own
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	C26Career.DIR = "user://not_for_sale_test"
	if not "england-2026-27" in C26Pack.installed().keys():
		print("NOT FOR SALE: skipped, no English pack here")
		quit()
		return
	var pack := C26Pack.load_pack("england-2026-27")
	var club: String = pack.teams.filter(func(t): return t.name == "West London Bees")[0].id
	var offers := {}
	for keeping in [false, true]:
		var c := C26Career.start(pack, club, 3, C26Squads.load_squads("england-2026-27"))
		var names: Array = C26Market.squad(c, c.club).players.map(func(p): return String(p.name))
		var watched: Array = C26Deals.watch_list(c).values()
		check(not watched.is_empty(), "clubs watch your players to begin with")
		if keeping:
			var star := String(watched[0])
			c.offers.append({"season": c.season.s.label, "day": 0, "club": String(C26Deals.watch_list(c).keys()[0]), "player": star, "fee": 1, "replace": -1})
			check(C26Deals.keep(c, star).ok and C26Deals.is_kept(c, star) and c.offers.is_empty(), "blocking him turns down the offer there is")
			check(C26Deals.watchers(c, star).is_empty() and C26Deals.watch_text(c, star).begins_with("NOT FOR SALE"), "nobody watches him then")
			check(not C26Deals.watch_list(c).is_empty(), "those clubs look at your other players")
			C26Deals.keep(c, star)
			check(not C26Deals.is_kept(c, star) and not C26Deals.watchers(c, star).is_empty(), "and he's watched again once clubs may bid")
			for n in names:
				C26Deals.keep(c, n)
			check(C26Deals.watch_list(c).is_empty(), "a whole squad not for sale: nobody watches")
		var seen := 0
		while C26Market.window_open(int(c.season.s.day)) or int(c.season.s.day) < 5:
			var m := c.pending()
			if m.is_empty():
				c.advance()
			else:
				c.quick_player(m)
			seen += c.offers.filter(func(o): return String(o.player) in names).size()
			c.offers = []
			if int(c.season.s.day) > 120:
				break
		offers[keeping] = seen
		if keeping:
			c.save("t")
			var back := C26Career.load_slot("t")
			check(back.kept == c.kept and back.kept.size() == names.size(), "saved with the career")
			var i: int = C26Market.squad(back, back.club).players.find_custom(func(p): return int(p.shirt) > 11 and int(p.position) != 0 and not C26Market.settled(back, p))
			var him := String(C26Market.squad(back, back.club).players[i].name)
			check(C26Deals.toggle_list(back, i, false).ok and not C26Deals.is_kept(back, him), "listing him for sale lets clubs bid again")
			C26Deals.keep(back, him)
			check(C26Deals.listing(back, him).is_empty(), "and blocking bids takes him off the list")
			DirAccess.remove_absolute(C26Career.DIR + "/t.json")
			C26Jobs.leave(back, "TEST")
			check(back.kept.is_empty(), "left behind with the club")
	print("offers in the window: %s" % [offers])
	check(int(offers[false]) > 0 and int(offers[true]) == 0, "bids come as before, and none for players not for sale")
	DirAccess.remove_absolute(Settings.PATH)
	print("NOT FOR SALE: %d checks, %d failures" % [checks, failures])
	quit()
