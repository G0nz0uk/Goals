extends Control
## v2 LAN friendly (Lan): host a match or join one on the same network. The host plays the home
## side and the teams are its Single Match teams; the other computer plays the away side.
## --lan-auto=host or --lan-auto=join:ADDRESS (tests) host or join at once, and the host starts
## as soon as the other computer is there; --lan-auto=find joins the first game found.
## 21 Dec: the games being hosted and the saved friends are listed (LanFind); an address can still be typed.

signal closed

const AmigaMatchScreen := preload("res://scripts/ui/amiga/match_screen.gd")

var _status: Label
var _address: LineEdit
var _host_button: Button
var _join_button: Button
var _start: Button
var _started := false
var _auto := ""
var _find := LanFind.new()
var _join_part: VBoxContainer      # everything about joining, hidden while hosting
var _list: VBoxContainer
var _friend_name: LineEdit
var _shown := ""                   # the list as last drawn: made again only when it changes, so the highlight stays
var _joining := ""
var _join_time := 0.0
const JOIN_WAIT := 12.0            # seconds before saying nobody answered


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(680, 0)
	var panel := PanelContainer.new()   # the menus' pictures are too busy to read a list over
	var dark := StyleBoxFlat.new()
	dark.bg_color = Color(0.02, 0.06, 0.05, 0.88)
	dark.set_corner_radius_all(14)
	dark.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", dark)
	center.add_child(panel)
	panel.add_child(box)
	var title := Label.new()
	title.text = "LAN friendly"
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	var teams := Label.new()
	teams.text = "One match on two computers, on the same network or joined by an app such as Tailscale. The host plays the home side, the other computer the away side. The teams are the host's Single Match teams: %s v %s." % [_team_name(0), _team_name(1)]
	teams.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	teams.theme_type_variation = "Note"
	box.add_child(teams)
	_host_button = Button.new()
	_host_button.text = "Host a match"
	_host_button.pressed.connect(func(): _host() if Lan.role != "host" else _stop_hosting())
	box.add_child(_host_button)
	_join_part = VBoxContainer.new()
	_join_part.add_theme_constant_override("separation", 12)
	box.add_child(_join_part)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 190)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_join_part.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var row := HBoxContainer.new()
	_join_part.add_child(row)
	_address = LineEdit.new()
	_address.placeholder_text = "Or type the host's address, such as 192.168.1.20"
	_address.text = str(Settings.get_value("net", "lan_address"))
	_address.size_flags_horizontal = SIZE_EXPAND_FILL
	_address.text_submitted.connect(func(_t): _join())
	row.add_child(_address)
	_join_button = Button.new()
	_join_button.text = "Join"
	_join_button.pressed.connect(_join)
	row.add_child(_join_button)
	var save_row := HBoxContainer.new()
	_join_part.add_child(save_row)
	_friend_name = LineEdit.new()
	_friend_name.placeholder_text = "A name for this address, to keep it as a friend"
	_friend_name.max_length = 30
	_friend_name.size_flags_horizontal = SIZE_EXPAND_FILL
	_friend_name.text_submitted.connect(func(_t): _save_friend())
	save_row.add_child(_friend_name)
	var save := Button.new()
	save.text = "Save friend"
	save.pressed.connect(_save_friend)
	save_row.add_child(save)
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
	_look()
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
		_look()
		return
	var seen := _find.answer()
	_joining = ""
	_join_part.visible = false
	_start.visible = false
	_host_button.text = "Stop hosting"
	var where := Lan.addresses()
	_status.text = ("Hosting. On the other computer choose LAN friendly: on this network the game is in the list there. For a friend elsewhere, or if it isn't listed, the address is %s. Waiting..." if seen
		else "Hosting. On the other computer choose LAN friendly, type %s and press Join. Waiting...") % (
		" or ".join(where) if not where.is_empty() else "this computer's address")


func _stop_hosting() -> void:
	Lan.close()
	_status.text = ""
	_look()


## Back to looking for games.
func _look() -> void:
	_host_button.text = "Host a match"
	_join_part.visible = true
	_start.visible = false
	_find.look(LanFind.friends().map(func(f): return f.address))
	_show_list()


func _save_friend() -> void:
	var address := _address.text.strip_edges()
	if address == "":
		_status.text = "Type your friend's address first, then a name for it."
		return
	if not LanFind.save_friend(_friend_name.text, address):
		_status.text = "There's room for %d friends: remove one first." % LanFind.MOST_FRIENDS
		return
	_status.text = "Saved. When your friend is hosting it says so in the list."
	_friend_name.text = ""
	_look()


## The games found, then the friends: made again only when something changed.
func _show_list() -> void:
	var rows := []   # [key, text, the address to join ("": can't), a friend's address to remove]
	var hosting := {}
	for id in _find.games:
		var g: Dictionary = _find.games[id]
		var what := "%s v %s" % [String(g.home).to_upper(), String(g.away).to_upper()]
		if g.version != Lan.version():
			what += "  (Goals! %s: you both need the same version)" % g.version
		var to := String(g.address) if g.version == Lan.version() else ""
		if g.friend != "":
			hosting[g.friend] = [what, to]
		else:
			rows.append(["game:" + String(id), "%s,  hosted by %s" % [what, g.name], to, ""])
	var found := rows.size()
	for f in LanFind.friends():
		var on: Array = hosting.get(f.address, [])
		# Not heard from: he can be tried all the same, as only the finding may be blocked.
		rows.append(["friend:" + String(f.address), "%s:  %s" % [f.name, "HOSTING NOW,  " + String(on[0]) if not on.is_empty() else "not hosting"], on[1] if not on.is_empty() else f.address, f.address])
	var now := str(rows)
	if now == _shown:
		return
	_shown = now
	var held := ""
	for c in _list.find_children("*", "Button", true, false):
		if c.has_focus():
			held = String(c.get_meta("key"))
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var friends_said := false
	_heading("GAMES ON THIS NETWORK")
	if found == 0:
		_heading("None yet. Still looking...", true)
	for r in rows:
		if r[3] != "" and not friends_said:
			friends_said = true
			_heading("FRIENDS")
		var line := HBoxContainer.new()
		_list.add_child(line)
		var b := Button.new()
		b.text = r[1]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.disabled = r[2] == ""
		b.set_meta("key", r[0])
		b.pressed.connect(_join_at.bind(String(r[2])))
		line.add_child(b)
		if r[3] != "":
			var gone := Button.new()
			gone.text = "Remove"
			gone.set_meta("key", "remove:" + String(r[3]))
			gone.pressed.connect(func():
				LanFind.remove_friend(String(r[3]))
				_look()
				_host_button.grab_focus())
			line.add_child(gone)
	if held != "":
		var back_to: Control = _host_button
		for c in _list.find_children("*", "Button", true, false):
			if String(c.get_meta("key")) == held and not c.disabled:
				back_to = c
		back_to.grab_focus()


func _heading(text: String, note := false) -> void:
	var l := Label.new()
	l.text = text
	if note:
		l.theme_type_variation = "Note"
	_list.add_child(l)


func _join() -> void:
	var address := _address.text.strip_edges()
	if address == "":
		_status.text = "Type the host's address first (the host's screen shows it)."
		return
	Settings.set_value("net", "lan_address", address)
	_join_at(address)


func _join_at(address: String) -> void:
	if address == "":
		return
	var err := Lan.join(address)
	_joining = address if err == OK else ""
	_join_time = 0.0
	_status.text = "Joining %s..." % address if err == OK else "Couldn't join (error %d)." % err


func _exit_tree() -> void:
	_find.stop()


func _process(delta: float) -> void:
	if _started:
		return
	_find.poll(delta, not Lan.linked)
	if _find.looking():
		_show_list()
		if _auto == "find" and not Lan.active():
			for id in _find.games:
				if _find.games[id].version == Lan.version():
					print("LAN FOUND %s" % [_find.games[id]])
					_join_at(String(_find.games[id].address))
					break
	if not Lan.active():
		return
	Lan.poll()
	if Lan.left:   # gone again before the match
		if Lan.role == "host":
			_host()
			_status.text = "The other player left. " + _status.text
		else:
			Lan.close()
			_status.text = "The host has gone."
			_joining = ""
		return
	if not Lan.linked:
		if _joining != "":
			_join_time += delta
			if _join_time > JOIN_WAIT:
				Lan.close()
				_status.text = "No answer from %s. Is the other computer hosting, and does its firewall let Goals! through?" % _joining
				_joining = ""
		return
	_joining = ""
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
