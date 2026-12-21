class_name Lan
extends RefCounted
## v2 LAN friendly (the owner's list, 7 Dec): two computers on the same network play one match.
## Lockstep: both computers run the same match (the simulation is deterministic) and send each
## other their stick and fire for every update, DELAY updates ahead; an update runs only when
## both are there. The host plays the home side (player 1), the other computer the away side
## (player 2, as two players on one computer: MatchFlow.player2). The host sends the match's
## set-up first: both teams as .tms data, its match settings, the pitch, wind, referee, toss and
## speeds, so both run the same match. Every CHECK_EVERY updates each sends a fingerprint of the
## match, so a match that has gone out of step says so. ENet on PORT (UDP), v2 choices.

const PORT := 24680
const DELAY := 4
const CHECK_EVERY := 50
## Match settings that only change how this computer shows the match: each keeps its own.
const LOCAL_KEYS := ["zoom", "view", "radar_size", "show_fps", "interpolation", "home", "away", "speeds"]

static var peer: ENetMultiplayerPeer = null
static var role := ""            # "host", "client" or "" (no network game)
static var linked := false       # the other computer has said hello
static var other_version := ""
static var left := false         # the other computer has gone
static var views := ["vertical", "vertical"]   # how the host and the other computer show the pitch, for the scorers' runs to their fans
static var _other_view := "vertical"
static var setup := {}           # at the client: the host's set-up, once it has come
static var inputs := {}          # update -> [direction, fire, ready] from the other computer
static var checks := {}          # update -> the other computer's fingerprint
static var _saved_settings := {}


static func active() -> bool:
	return role != "" and peer != null


static func host() -> int:
	close()
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, 1)
	if err != OK:
		peer = null
		return err
	role = "host"
	_watch()
	return OK


static func join(address: String) -> int:
	close()
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_client(address.strip_edges(), PORT)
	if err != OK:
		peer = null
		return err
	role = "client"
	_watch()
	return OK


static func _watch() -> void:
	linked = false
	left = false
	setup = {}
	other_version = ""
	peer.peer_disconnected.connect(func(_id: int) -> void: Lan.left = Lan.linked)


static func close() -> void:
	if peer != null:
		if linked and not left and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			send({"t": "bye"})
			peer.poll()
		peer.close()
	peer = null
	role = ""
	linked = false
	setup = {}
	inputs = {}
	checks = {}


static func send(message: Variant) -> void:
	if peer == null or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	peer.set_target_peer(MultiplayerPeer.TARGET_PEER_BROADCAST)
	peer.put_packet(var_to_bytes(message))


## Takes in whatever has arrived. Call often (each frame).
static func poll() -> void:
	if peer == null:
		return
	if peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		left = left or linked
		return
	peer.poll()
	if role == "client" and not linked and other_version == "" and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		other_version = "?"
		send(_hello())
	while peer != null and peer.get_available_packet_count() > 0:
		_receive(bytes_to_var(peer.get_packet()))


static func _receive(m: Variant) -> void:
	if m is Array and m.size() >= 2:
		match String(m[0]):
			"i": inputs[int(m[1])] = [int(m[2]), bool(m[3]), bool(m[4]), int(m[5]) if m.size() > 5 else 0]
			"h": checks[int(m[1])] = int(m[2])
		return
	if not m is Dictionary:
		return
	match String(m.get("t", "")):
		"hello":
			other_version = String(m.get("version", ""))
			_other_view = String(m.get("view", "vertical"))
			if role == "host" and not linked:
				send(_hello())
			linked = true
		"setup":
			setup = m
		"bye":
			left = true


static func _hello() -> Dictionary:
	return {"t": "hello", "version": version(), "view": str(Settings.get_value("match", "view"))}


static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


## This computer's addresses on the network (for the host to tell the other player).
static func addresses() -> Array:
	var out := []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out


## The host: the match as it will be played, for both computers.
static func make_setup(toss: int) -> Dictionary:
	var settings := {}
	for k in Settings.DEFAULTS["match"]:
		if not k in LOCAL_KEYS:
			settings[k] = Settings.get_value("match", k)
	var teams := []
	for side in 2:
		var t := OriginalAssets.side_team(side)
		var list: Array[TeamFile.Team] = [t]
		teams.append(TeamFile.encode(list))
	return {"t": "setup", "views": [str(Settings.get_value("match", "view")), _other_view], "settings": settings, "teams": teams, "specs": [OriginalAssets.side_spec(0), OriginalAssets.side_spec(1)],
		"pitch": OriginalAssets.pitch_surface, "wind": [OriginalAssets.match_wind.x, OriginalAssets.match_wind.y],
		"referee": OriginalAssets.match_referee, "toss": toss, "speed": OriginalAssets.side_speed.duplicate(),
		"length": OriginalAssets.match_length_option}


## Both computers, before the match: the set-up's teams and settings (this computer's own
## match settings are put back by restore_settings).
static func apply_setup(s: Dictionary) -> void:
	OriginalAssets.select_teams(String(s.specs[0]), String(s.specs[1]))
	var teams: Array = []
	for side in 2:
		var decoded := TeamFile.decode(s.teams[side])
		teams.append(decoded[0] if not decoded.is_empty() else null)
	OriginalAssets.match_team = teams
	views = (s.get("views", ["vertical", "vertical"]) as Array).duplicate()
	_saved_settings = {}
	for k in s.settings:
		_saved_settings[k] = Settings.get_value("match", k)
		Settings.cfg().set_value("match", k, s.settings[k])
	OriginalAssets.pitch_surface = String(s.pitch)
	OriginalAssets.match_wind = Vector2i(int(s.wind[0]), int(s.wind[1]))
	OriginalAssets.match_referee = int(s.referee)
	OriginalAssets.toss_winner = int(s.toss)
	OriginalAssets.side_speed = s.speed.duplicate()
	OriginalAssets.match_length_option = int(s.length)
	inputs = {}
	checks = {}


static func restore_settings() -> void:
	if _saved_settings.is_empty():
		return
	for k in _saved_settings:
		Settings.cfg().set_value("match", k, _saved_settings[k])
	Settings.cfg().save(Settings.PATH)
	_saved_settings = {}
