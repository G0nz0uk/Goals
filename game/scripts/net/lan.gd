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
## 22 Dec (owner: "LAN testing was laggy at home ... PC vs Steam Deck"): one lost Wi-Fi packet held up everything after it until
## ENet sent it again, and each input left an update late. Now an input goes at once, in a packet with every one the other
## computer hasn't said it has, sent again each update while either waits; and each computer sends as many updates ahead as the
## link needs (_judge, DELAY_LEAST to DELAY_MOST). How far ahead is each one's own affair: the match is the same.

const PORT := 24680
const DELAY := 4                # updates ahead at the start; the first DELAY updates have no input
const DELAY_LEAST := 3
const DELAY_MOST := 8
const JUDGE_EVERY := 50         # updates between looks at how the link does
const CALM := 6                 # good looks in a row before the delay comes down one
const CHECK_EVERY := 50
## Match settings that only change how this computer shows the match: each keeps its own.
const LOCAL_KEYS := ["zoom", "view", "radar_size", "show_fps", "interpolation", "home", "away", "speeds", "both_names"]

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
static var delay := DELAY        # how many updates ahead this computer sends its input now
static var got := DELAY - 1      # the last update whose input has come from the other computer
static var _sent := {}           # update -> this computer's input, until the other says it has it
static var _sent_to := DELAY - 1
static var _acked := DELAY - 1
static var _spare := 99          # the fewest inputs in hand when one was needed, since the last look (below 0: updates waited)
static var _spare_said := 99     # that of the last look, for the other computer
static var _look := 0            # number of the last look
static var _look_heard := 0
static var _calm := 0
static var _sent_at := -1        # the physics frame inputs were last sent in


static func active() -> bool:
	return role != "" and peer != null


static func host() -> int:
	close()
	peer = ENetMultiplayerPeer.new()
	var port := PORT
	for a in OS.get_cmdline_user_args():   # tests: several matches at once on one computer
		if a.begins_with("--lan-port="):
			port = int(a.get_slice("=", 1))
	var err := peer.create_server(port, 1)
	if err != OK:
		peer = null
		return err
	role = "host"
	_watch()
	return OK


static func join(address: String) -> int:
	close()
	peer = ENetMultiplayerPeer.new()
	var to := address.strip_edges()   # "address:port" for tests (tools/lan_wifi.py)
	var err := peer.create_client(to.get_slice(":", 0), int(to.get_slice(":", 1)) if to.count(":") == 1 else PORT)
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
	# ENet drops unreliable packets itself when the link's times vary: not these (they are small, and each is wanted).
	peer.peer_connected.connect(func(_id: int) -> void:
		for p in Lan.peer.host.get_peers():
			p.throttle_configure(5000, 32, 0))
	peer.peer_disconnected.connect(func(_id: int) -> void: Lan.left = Lan.linked)


static func close() -> void:
	if peer != null:
		if linked and not left and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			send({"t": "bye"})
			peer.poll()
		peer.close()
	peer = null
	TacticList.lend({})
	role = ""
	linked = false
	setup = {}
	_restart_inputs()


static func _restart_inputs() -> void:
	inputs = {}
	checks = {}
	delay = DELAY
	got = DELAY - 1
	_sent = {}
	_sent_to = DELAY - 1
	_acked = DELAY - 1
	_spare = 99
	_spare_said = 99
	_look = 0
	_look_heard = 0
	_calm = 0
	_sent_at = -1


## This computer's input for an update: [direction, fire, ready, lob, through ball]. Goes with send_inputs().
static func put_input(n: int, input: Array) -> void:
	_sent[n] = (int(input[0]) + 1) | (int(bool(input[1])) << 4) | (int(bool(input[2])) << 5) | (int(input[3]) << 6) | (int(input.size() > 4 and bool(input[4])) << 9)
	_sent_to = n


## Every input the other computer hasn't said it has, at once. Lost on the way, the next packet has them all again.
static func send_inputs() -> void:
	if peer == null or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	var some := PackedInt32Array()
	for n in range(_acked + 1, _sent_to + 1):
		some.append(int(_sent.get(n, 0)))
	peer.set_target_peer(MultiplayerPeer.TARGET_PEER_BROADCAST)
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	peer.put_packet(var_to_bytes(["i", _acked + 1, some, got, _look, _spare_said]))
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
	peer.host.flush()
	_sent_at = Engine.get_physics_frames()


## Every update, whatever the match is doing (a replay, the team sheet, the quit question): listens, and sends again what
## the other computer may be waiting for.
static func keep_up() -> void:
	poll()
	if _sent_at >= 0 and Engine.get_physics_frames() - _sent_at >= 2:
		send_inputs()


## Called as update n needs the other computer's input; waited: updates it has waited for it.
static func needed(n: int, waited: int) -> void:
	_spare = mini(_spare, got - n if waited == 0 else -waited)
	if waited == 0 and n % JUDGE_EVERY == 0:
		_look += 1
		_spare_said = _spare
		_spare = 99


## The other computer's last look at how this one's inputs come: late, and they go further ahead; well in hand for a while,
## one less.
static func _judge(spare: int) -> void:
	if spare < 0:
		delay = mini(delay + mini(-spare, 2), DELAY_MOST)
		_calm = 0
	elif spare >= 2:
		_calm += 1
		if _calm >= CALM:
			_calm = 0
			delay = maxi(delay - 1, DELAY_LEAST)
	else:
		_calm = 0


static func send(message: Variant) -> void:
	if peer == null or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	peer.set_target_peer(MultiplayerPeer.TARGET_PEER_BROADCAST)
	peer.put_packet(var_to_bytes(message))
	peer.host.flush()   # now, not with the next poll an update later


## The time to the other computer and back in ms, as ENet measures it (evened out over its pings), -1 before it has one.
static func ping() -> int:
	if not active() or not linked or left:
		return -1
	for p in peer.host.get_peers():
		return roundi(p.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
	return -1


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
			"i":
				if m.size() < 6 or not m[2] is PackedInt32Array:
					return
				for k in m[2].size():
					if int(m[1]) + k == got + 1:
						var v: int = m[2][k]
						got += 1
						inputs[got] = [(v & 15) - 1, v & 16 != 0, v & 32 != 0, (v >> 6) & 7, v & 512 != 0]
				while _acked < mini(int(m[3]), _sent_to):
					_acked += 1
					_sent.erase(_acked)
				if int(m[4]) > _look_heard:
					_look_heard = int(m[4])
					_judge(int(m[5]))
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
	var own := {}   # the host's own tactics in use (TacticList.MINE): the other computer hasn't them
	for side in 2:
		var t := OriginalAssets.side_team(side)
		if TacticList.is_mine(t.default_tactic):
			own[t.default_tactic] = TacticList.mine()[t.default_tactic]
		var list: Array[TeamFile.Team] = [t]
		teams.append(TeamFile.encode(list))
	return {"t": "setup", "views": [str(Settings.get_value("match", "view")), _other_view], "settings": settings, "teams": teams, "specs": [OriginalAssets.side_spec(0), OriginalAssets.side_spec(1)],
		"pitch": OriginalAssets.pitch_surface, "wind": [OriginalAssets.match_wind.x, OriginalAssets.match_wind.y],
		"referee": OriginalAssets.match_referee, "toss": toss, "speed": OriginalAssets.side_speed.duplicate(),
		"length": OriginalAssets.match_length_option, "tactics": own}


## Both computers, before the match: the set-up's teams and settings (this computer's own
## match settings are put back by restore_settings).
static func apply_setup(s: Dictionary) -> void:
	OriginalAssets.select_teams(String(s.specs[0]), String(s.specs[1]))
	var teams: Array = []
	for side in 2:
		var decoded := TeamFile.decode(s.teams[side])
		teams.append(decoded[0] if not decoded.is_empty() else null)
	OriginalAssets.match_team = teams
	TacticList.lend(s.get("tactics", {}))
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
	_restart_inputs()


static func restore_settings() -> void:
	if _saved_settings.is_empty():
		return
	for k in _saved_settings:
		Settings.cfg().set_value("match", k, _saved_settings[k])
	Settings.cfg().save(Settings.PATH)
	_saved_settings = {}
