class_name LanFind
extends RefCounted
## v2 (the owner, 21 Dec: "can the LAN game look up if a game is hosting automatically"): finds hosted LAN friendlies. The computer
## looking asks every ASK_EVERY seconds, on PORT (UDP): the whole local network (a broadcast) and each saved friend at his own address,
## as broadcasts don't go through Tailscale or the like. A host waiting for a player answers the one who asked, with its teams, version
## and the computer's name; nothing is sent otherwise. Whatever comes from the network is checked and cut short before it is shown.
## v2's own ways and figures.

const PORT := 24681
const ASK_EVERY := 1.0
const GONE_AFTER := 4.0     # seconds without an answer: not hosting any more
const MOST := 20            # games shown
const MOST_ANSWERS := 40    # a second, however many ask
const MAGIC := "goals-lan"

var games := {}             # the host's id -> {id, name, home, away, version, address, friend, at}
var _listener: PacketPeerUDP = null
var _askers: Array = []     # [PacketPeerUDP, the local address it goes out from, "" for the friends' one]
var _friends: Array = []    # addresses as typed
var _lookups := {}          # a friend's name, not a number -> resolver id, or his number once known
var _id := ""               # hosting: this game's; looking: what the answers must carry
var _wait := 0.0
var _clock := 0.0
var _answered := 0
var _answer_second := -1


## The host: answers from now on. False if the port is taken (joining by address still works).
func answer() -> bool:
	stop()
	_id = _new_id()
	_listener = PacketPeerUDP.new()
	if _listener.bind(PORT, "0.0.0.0") != OK:
		_listener = null
		return false
	return true


## Looks for games, on the network and at these addresses.
func look(friends: Array) -> void:
	stop()
	_id = _new_id()
	_friends = friends.duplicate()
	# One socket for each of this computer's networks: a broadcast goes out on one only, and with Tailscale on it can be the wrong one.
	for a in Lan.addresses().slice(0, 8):
		_add_asker(a)
	_add_asker("")
	_wait = 0.0


func _add_asker(from: String) -> void:
	var p := PacketPeerUDP.new()
	if p.bind(0, from if from != "" else "0.0.0.0") == OK:
		p.set_broadcast_enabled(true)
		_askers.append([p, from])


func looking() -> bool:
	return not _askers.is_empty()


func stop() -> void:
	if _listener != null:
		_listener.close()
	_listener = null
	for a in _askers:
		a[0].close()
	_askers = []
	for v in _lookups.values():
		if v is int:
			IP.erase_resolve_item(v)
	_lookups = {}
	games = {}


## Call each frame. waiting: the host still has room for a player.
func poll(delta: float, waiting := true) -> void:
	_clock += delta
	if _listener != null:
		_answer(waiting)
	if _askers.is_empty():
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = ASK_EVERY
		_ask()
	for a in _askers:
		var p: PacketPeerUDP = a[0]
		while p.get_available_packet_count() > 0:
			var bytes := p.get_packet()
			_found(bytes, p.get_packet_ip())
	for id in games.keys():
		if _clock - float(games[id].at) > GONE_AFTER:
			games.erase(id)


func _ask() -> void:
	var question := JSON.stringify({"game": MAGIC, "ask": _id}).to_utf8_buffer()
	for a in _askers:
		var p: PacketPeerUDP = a[0]
		if a[1] != "":
			var parts: PackedStringArray = String(a[1]).split(".")
			for to in ["255.255.255.255", "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]]:
				if p.set_dest_address(to, PORT) == OK:
					p.put_packet(question)
		else:
			for f in _friends:
				var number := _number(String(f))
				if number != "" and p.set_dest_address(number, PORT) == OK:
					p.put_packet(question)


## A friend's address as a number: names (Tailscale gives computers names too) are looked up without holding the page up.
func _number(address: String) -> String:
	if address.is_valid_ip_address():
		return address
	if address == "":
		return ""
	var known: Variant = _lookups.get(address)
	if known is String:
		return known
	if known == null:
		var item := IP.resolve_hostname_queue_item(address, IP.TYPE_IPV4)
		if item != IP.RESOLVER_INVALID_ID:
			_lookups[address] = item
		return ""
	var status := IP.get_resolve_item_status(known)
	if status == IP.RESOLVER_STATUS_WAITING:
		return ""
	var number := IP.get_resolve_item_address(known) if status == IP.RESOLVER_STATUS_DONE else ""
	IP.erase_resolve_item(known)
	if number == "":
		_lookups.erase(address)   # asked again next time
	else:
		_lookups[address] = number
	return number


func _answer(waiting: bool) -> void:
	while _listener.get_available_packet_count() > 0:
		var q := read(_listener.get_packet())
		if not waiting or not q.get("ask") is String:
			continue
		if int(_clock) != _answer_second:
			_answer_second = int(_clock)
			_answered = 0
		_answered += 1
		if _answered > MOST_ANSWERS:
			continue
		var teams := [OriginalAssets.side_team(0), OriginalAssets.side_team(1)]
		var reply := {"game": MAGIC, "to": String(q.ask).left(40), "id": _id, "name": computer_name(), "version": Lan.version(),
			"home": teams[0].name if teams[0] else "?", "away": teams[1].name if teams[1] else "?"}
		if _listener.set_dest_address(_listener.get_packet_ip(), _listener.get_packet_port()) == OK:
			_listener.put_packet(JSON.stringify(reply).to_utf8_buffer())


func _found(bytes: PackedByteArray, from: String) -> void:
	var g := game_of(read(bytes), _id)
	if g.is_empty() or (not games.has(g.id) and games.size() >= MOST):
		return
	g.address = from
	g.at = _clock
	g.friend = ""
	for f in _friends:
		if _number(String(f)) == from:
			g.friend = String(f)
	var had: Dictionary = games.get(g.id, {})
	if String(had.get("friend", "")) != "" and g.friend == "":   # one computer answering on two networks: the friend's address stays
		had.at = _clock
		return
	if not had.is_empty() and g.friend == "":   # or the first one heard
		g.address = had.address
	games[g.id] = g


## A message from the network, {} if it isn't one of ours.
static func read(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < 2 or bytes.size() > 1000 or bytes[0] != 123:   # "{"
		return {}
	var json := JSON.new()
	if json.parse(bytes.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return {}
	var d: Dictionary = json.data
	return d if d.get("game") is String and d.game == MAGIC else {}


## A host's answer made safe to show, {} if it isn't an answer to this question.
static func game_of(d: Dictionary, asked: String) -> Dictionary:
	for k in ["to", "id", "name", "version", "home", "away"]:
		if not d.get(k) is String:
			return {}
	if d.to != asked or d.id == "":
		return {}
	var g := {}
	for k in ["id", "name", "version", "home", "away"]:
		g[k] = clean(d[k])
	return g


static func clean(s: String) -> String:
	var out := ""
	for c in s.left(40):
		if c.unicode_at(0) >= 32 and c.unicode_at(0) != 127:
			out += c
	return out.strip_edges()


## What this computer is called, for the other player's list.
static func computer_name() -> String:
	var n := OS.get_environment("COMPUTERNAME")   # Windows
	if n == "":
		n = OS.get_environment("HOSTNAME")
	if n == "" and FileAccess.file_exists("/etc/hostname"):
		n = FileAccess.get_file_as_string("/etc/hostname")
	n = clean(n)
	return n if n != "" else "Another computer"


static func _new_id() -> String:
	return Crypto.new().generate_random_bytes(8).hex_encode()


# ---- saved friends (Settings net/friends): [{name, address}] ----
const MOST_FRIENDS := 12

static func friends() -> Array:
	var out := []
	var kept: Variant = Settings.get_value("net", "friends")
	for f in kept if kept is Array else []:
		if f is Dictionary and String(f.get("address", "")) != "":
			out.append({"name": clean(String(f.get("name", ""))), "address": String(f.address)})
	return out


## Adds a friend, or gives the one at this address a new name. False when the list is full.
static func save_friend(name: String, address: String) -> bool:
	address = address.strip_edges()
	name = clean(name)
	var list := friends()
	for f in list:
		if f.address == address:
			f.name = name if name != "" else f.name
			Settings.set_value("net", "friends", list)
			return true
	if address == "" or list.size() >= MOST_FRIENDS:
		return false
	list.append({"name": name if name != "" else address, "address": address})
	Settings.set_value("net", "friends", list)
	return true


static func remove_friend(address: String) -> void:
	Settings.set_value("net", "friends", friends().filter(func(f): return f.address != address))
