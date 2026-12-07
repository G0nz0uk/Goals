extends Control
## v2 LAN friendly (Lan): host a match or join one on the same network. The host plays the home
## side and the teams are its Single Match teams; the other computer plays the away side.
## --lan-auto=host or --lan-auto=join:ADDRESS (tests) host or join at once, and the host starts
## as soon as the other computer is there.

signal closed

const AmigaMatchScreen := preload("res://scripts/ui/amiga/match_screen.gd")

var _status: Label
var _address: LineEdit
var _host_button: Button
var _join_button: Button
var _start: Button
var _started := false
var _auto := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(620, 0)
	center.add_child(box)
	var title := Label.new()
	title.text = "LAN friendly"
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	var teams := Label.new()
	teams.text = "Two computers on the same network, one match. The host plays the home side, the other computer the away side. The teams are the host's Single Match teams: %s v %s." % [_team_name(0), _team_name(1)]
	teams.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	teams.theme_type_variation = "Note"
	box.add_child(teams)
	_host_button = Button.new()
	_host_button.text = "Host a match"
	_host_button.pressed.connect(_host)
	box.add_child(_host_button)
	var row := HBoxContainer.new()
	box.add_child(row)
	_address = LineEdit.new()
	_address.placeholder_text = "The host's address, such as 192.168.1.20"
	_address.text = str(Settings.get_value("net", "lan_address"))
	_address.size_flags_horizontal = SIZE_EXPAND_FILL
	_address.text_submitted.connect(func(_t): _join())
	row.add_child(_address)
	_join_button = Button.new()
	_join_button.text = "Join"
	_join_button.pressed.connect(_join)
	row.add_child(_join_button)
	_start = Button.new()
	_start.text = "Start the match"
	_start.visible = false
	_start.pressed.connect(_begin)
	box.add_child(_start)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(func():
		Lan.close()
		closed.emit())
	box.add_child(back)
	_host_button.grab_focus.call_deferred()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lan-auto="):
			_auto = a.substr(11)
	if _auto == "host":
		_host()
	elif _auto.begins_with("join:"):
		_address.text = _auto.substr(5)
		_join()


func _team_name(side: int) -> String:
	var t := OriginalAssets.side_team(side)
	return t.name.to_upper() if t else "?"


func _host() -> void:
	var err := Lan.host()
	if err != OK:
		_status.text = "Couldn't host (error %d). Is another copy of the game hosting already?" % err
		return
	var where := Lan.addresses()
	_status.text = "Hosting. On the other computer choose LAN friendly, type %s and press Join. Waiting..." % (
		" or ".join(where) if not where.is_empty() else "this computer's address")


func _join() -> void:
	var address := _address.text.strip_edges()
	if address == "":
		_status.text = "Type the host's address first (the host's screen shows it)."
		return
	Settings.set_value("net", "lan_address", address)
	var err := Lan.join(address)
	_status.text = "Joining %s..." % address if err == OK else "Couldn't join (error %d)." % err


func _process(_delta: float) -> void:
	if not Lan.active() or _started:
		return
	Lan.poll()
	if not Lan.linked:
		return
	if Lan.other_version != Lan.version():
		_status.text = "The other computer has Goals! %s and this one %s: both need the same version." % [Lan.other_version, Lan.version()]
		_start.visible = false
		return
	if Lan.role == "host":
		if not _start.visible:
			_status.text = "The other player is here. Start the match when you're both ready."
			_start.visible = true
			_start.grab_focus()
		if _auto == "host":
			_begin()
	elif not Lan.setup.is_empty():
		_started = true
		Lan.apply_setup(Lan.setup)
		get_tree().change_scene_to_file("res://scenes/match.tscn")
	else:
		_status.text = "Joined. Waiting for the host to start the match..."


## The host: the referee, pitch and wind as a new match screen picks them (main._match_screen),
## the toss, then the set-up to both computers and into the match.
func _begin() -> void:
	if _started or not Lan.linked:
		return
	_started = true
	var referee := int(Settings.get_value("match", "referee"))
	OriginalAssets.match_referee = referee if referee >= 0 else randi() % 16
	OriginalAssets.match_wind = AmigaMatchScreen.roll_wind() if Settings.get_value("match", "wind") else Vector2i.ZERO
	if Settings.get_value("match", "pitch") == "random":
		OriginalAssets.pitch_surface = AmigaMatchScreen.SURFACES[randi() % 4]
	var s := Lan.make_setup(randi() % 2)
	Lan.send(s)
	Lan.apply_setup(s)
	get_tree().change_scene_to_file("res://scenes/match.tscn")
