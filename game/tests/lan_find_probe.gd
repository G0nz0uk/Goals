extends SceneTree
## Finding hosted LAN friendlies (LanFind; the owner, 21 Dec): by broadcast and at a friend's address, saved friends, and rubbish
## from the network. One host and one looking in the same process, on the real port. Run: --script res://tests/lan_find_probe.gd
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


func _wait(host: LanFind, who: LanFind, seconds: float, waiting := true) -> void:
	for k in int(seconds * 50):
		host.poll(0.02, waiting)
		who.poll(0.02)
		OS.delay_msec(4)   # five times as fast as real


func _initialize() -> void:
	Settings.PATH = "user://lan_find_test.cfg"   # never the player's own
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.reread()
	var host := LanFind.new()
	var who := LanFind.new()
	check(host.answer(), "the host listens on port %d" % LanFind.PORT)
	if not Lan.addresses().is_empty():
		who.look([])
		_wait(host, who, 2.5)
		check(who.games.size() == 1, "found by broadcast, once: %s" % [who.games.values()])
	who.look(["127.0.0.1"])
	_wait(host, who, 2.5)
	var g: Dictionary = who.games.values()[0] if who.games.size() == 1 else {}
	check(g.get("friend", "") == "127.0.0.1" and g.get("address", "") == "127.0.0.1", "a friend's game, at his address: %s" % [who.games.values()])
	check(g.get("version", "") == Lan.version() and g.get("name", "") != "" and g.get("home", "") != "", "with the version, name and teams")
	who.look(["localhost"])   # a name, not a number
	_wait(host, who, 4.0)
	check(who.games.size() == 1 and who.games.values()[0].friend == "localhost", "a friend by his computer's name: %s" % [who.games.values()])
	_wait(host, who, 6.0, false)
	check(who.games.is_empty(), "gone from the list once the host has his player")
	# Rubbish sent to both, and answers nobody asked for.
	who.look(["127.0.0.1"])
	var bad := PacketPeerUDP.new()
	bad.bind(0, "127.0.0.1")
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for k in 300:
		var bytes := PackedByteArray()
		for i in r.randi_range(1, 1400):
			bytes.append(r.randi() % 256)
		if k % 3 == 0:
			bytes = JSON.stringify([{"game": LanFind.MAGIC, "ask": 5}, {"game": LanFind.MAGIC}, [1], {"game": 4}, {"game": LanFind.MAGIC, "to": "x", "id": "y", "name": "z", "version": "1", "home": "a", "away": "b"}][k / 3 % 5]).to_utf8_buffer()
		for port in [LanFind.PORT, who._askers[-1][0].get_local_port()]:
			bad.set_dest_address("127.0.0.1", port)
			bad.put_packet(bytes)
		if k % 20 == 0:
			_wait(host, who, 0.1)
	_wait(host, who, 2.5)
	check(who.games.size() == 1, "rubbish and answers to nobody aren't listed: %s" % [who.games.values()])
	var asked := {"to": "q", "id": "i", "name": "A\nB\u0007" + "x".repeat(100), "version": "1", "home": "h", "away": "a"}
	check(LanFind.game_of(asked, "q").name.length() <= 40 and not "\n" in LanFind.game_of(asked, "q").name, "a name is cut short and cleaned")
	check(LanFind.game_of(asked, "p").is_empty(), "an answer to another question isn't taken")
	host.stop()
	who.stop()
	# Friends.
	check(LanFind.friends().is_empty() and not LanFind.save_friend("Sam", " "), "no friends to begin with, nor one without an address")
	check(LanFind.save_friend("Sam", " 100.64.0.7 ") and LanFind.save_friend("Sammy", "100.64.0.7") and LanFind.save_friend("", "sams-pc"), "saved")
	Settings.reread()
	check(LanFind.friends() == [{"name": "Sammy", "address": "100.64.0.7"}, {"name": "sams-pc", "address": "sams-pc"}], "kept, one for each address: %s" % [LanFind.friends()])
	LanFind.remove_friend("sams-pc")
	check(LanFind.friends().size() == 1, "removed")
	for k in 20:
		LanFind.save_friend("", "10.0.0.%d" % k)
	check(LanFind.friends().size() == LanFind.MOST_FRIENDS, "no more than there's room for")
	Settings.set_value("net", "friends", "broken")
	check(LanFind.friends().is_empty(), "a spoilt list is an empty one")
	await _page()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	print("LAN FIND: %d checks, %d failures" % [checks, failures])
	quit()


func _button(page: Control, begins: String) -> Button:
	for b in page.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text.begins_with(begins):
			return b
	return null


## The LAN friendly page: its list, friends and buttons.
func _page() -> void:
	Settings.set_value("net", "friends", [])
	Settings.set_value("net", "lan_address", "")
	var page: Control = load("res://scripts/ui/lan_screen.gd").new()
	root.add_child(page)
	await process_frame
	await process_frame
	check(_button(page, "Host a match") != null and _button(page, "Join") != null, "the page opens, looking")
	_button(page, "Join").pressed.emit()
	check(page._status.text.begins_with("Type the host's address"), "Join without an address says so")
	page._address.text = "127.0.0.1"
	page._friend_name.text = "SAM"
	_button(page, "Save friend").pressed.emit()
	await process_frame
	check(_button(page, "SAM:  not hosting") != null and _button(page, "Remove") != null, "a friend in the list, not hosting")
	_button(page, "SAM").grab_focus()
	var host := LanFind.new()
	host.answer()
	for k in 200:
		host.poll(0.02)
		await process_frame
		OS.delay_msec(8)
		if _button(page, "SAM:  HOSTING NOW") != null:
			break
	var on := _button(page, "SAM:  HOSTING NOW")
	check(on != null and on.has_focus(), "now hosting, and the highlight stays on him")
	for g in page._find.games.values():   # another version
		g.version = "1.0.0"
	page._show_list()
	check(_button(page, "SAM").disabled and "1.0.0" in _button(page, "SAM").text, "another version can't be joined, and says why")
	host.stop()
	page._find.games = {}
	page._show_list()
	_button(page, "SAM").pressed.emit()   # nobody there
	check(Lan.role == "client" and page._status.text.begins_with("Joining"), "a friend not heard from can be tried")
	page._process(20.0)
	page._process(0.0)
	check(not Lan.active() and page._status.text.begins_with("No answer"), "nobody there: it says so (%s)" % page._status.text)
	_button(page, "Host a match").pressed.emit()
	check(Lan.role == "host" and _button(page, "Join") == null and _button(page, "Stop hosting") != null and not page._find.looking(), "hosting: the joining part goes")
	_button(page, "Stop hosting").pressed.emit()
	check(not Lan.active() and _button(page, "Join") != null and page._find.looking(), "stopped: looking again")
	_button(page, "Remove").pressed.emit()
	await process_frame
	check(_button(page, "SAM") == null and LanFind.friends().is_empty(), "a friend removed")
	page.queue_free()
	await process_frame
