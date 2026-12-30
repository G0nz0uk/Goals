extends Node
## Only one copy of the game at a time (29 Dec: the owner, on the Steam Deck, heard a second match behind his own, "with different teams",
## and a new cup came back as "no cup in progress"). Two copies open were both worked by the one pad (Godot listens to it with its window
## behind too) and wrote the same save files over each other. boot.gd asks this first: the first copy listens on a port of this computer
## only (127.0.0.1, never the network), and a later one finds it there.

const PORT := 47619
const HELLO := "goals?"
const HERE := "goals!"
const CLOSE := "close!"
const WAIT := 1.0            # seconds for the other to answer
const CLOSING := 6.0         # and to be gone

var _server := TCPServer.new()
var _callers: Array = []     # the other copies asking: [StreamPeerTCP, what they've said]
var _other: StreamPeerTCP
var port := PORT


## Not for the tests or the LAN tests, which open two on purpose.
static func wanted() -> bool:
	return DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().is_empty()


## True: this is the only copy (or nobody answers as one), and from now on it says so to others.
func alone() -> bool:
	if _server.listen(port, "127.0.0.1") == OK:
		return true
	_other = StreamPeerTCP.new()
	if _other.connect_to_host("127.0.0.1", port) != OK:
		return true
	_other.set_no_delay(true)
	var said := false
	var heard := ""
	var until := Time.get_ticks_msec() + int(WAIT * 1000)
	while Time.get_ticks_msec() < until:
		_other.poll()
		if _other.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			if not said:
				_other.put_data(HELLO.to_ascii_buffer())
				said = true
			if _other.get_available_bytes() > 0:
				heard += _other.get_string(_other.get_available_bytes())
			if heard.begins_with(HERE):
				return false
		elif _other.get_status() != StreamPeerTCP.STATUS_CONNECTING:
			break
		await get_tree().process_frame
	_other.disconnect_from_host()
	_other = null
	return true      # some other program's port: play on as before


## Asks the other copy to close, and takes its place. False: it is still there.
func close_other() -> bool:
	_other.put_data(CLOSE.to_ascii_buffer())
	var until := Time.get_ticks_msec() + int(CLOSING * 1000)
	while Time.get_ticks_msec() < until:
		_other.poll()
		if _other.get_status() != StreamPeerTCP.STATUS_CONNECTED and _server.listen(port, "127.0.0.1") == OK:
			_other = null
			return true
		await get_tree().process_frame
	return false


func _process(_delta: float) -> void:
	if not _server.is_listening():
		return
	while _server.is_connection_available():
		_callers.append([_server.take_connection(), ""])
	for q in _callers.duplicate():
		var peer: StreamPeerTCP = q[0]
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_callers.erase(q)
			continue
		if peer.get_available_bytes() > 0:
			q[1] = (String(q[1]) + peer.get_string(peer.get_available_bytes())).left(64)
			if String(q[1]) == HELLO:
				peer.put_data(HERE.to_ascii_buffer())
			elif String(q[1]) == HELLO + CLOSE:
				_close()
	# While the other copy asks, the pad is answering its question, not playing here.
	var asked := _callers.any(func(q): return String(q[1]).begins_with(HELLO))
	if get_tree().root.gui_disable_input != asked:
		get_tree().root.gui_disable_input = asked


func _close() -> void:
	get_tree().quit()
