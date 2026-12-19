extends Control
## First-run screen: the player points the port at their own Goal! files.

signal imported

var _log: RichTextLabel
var _status: Label
var _buttons: Array[Button] = []
var _thread: Thread
var _files_dialog: FileDialog
var _dir_dialog: FileDialog


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(720, 0)
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var title := Label.new()
	title.text = GameData.TITLE
	title.add_theme_font_size_override("font_size", 40)
	box.add_child(title)
	var intro := Label.new()
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.text = "This port needs your own copy of Goal! for the Amiga. Choose your disk images " \
		+ "(ADF), a WHDLoad install (folder, .lha or .zip) or a hard-disk image (.hdf). " \
		+ "You can also drag files onto this window. Supported: the v1.1 (SPS 1817) disks."
	box.add_child(intro)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_add_button(row, "Find my Goal! files", func(): _start(PackedStringArray(["*common*"])))
	_add_button(row, "Choose files…", func(): _files_dialog.popup_centered_ratio(0.7))
	_add_button(row, "Choose folder…", func(): _dir_dialog.popup_centered_ratio(0.7))

	_status = Label.new()
	box.add_child(_status)
	_log = RichTextLabel.new()
	_log.custom_minimum_size = Vector2(0, 220)
	_log.scroll_following = true
	box.add_child(_log)

	_files_dialog = _make_dialog(FileDialog.FILE_MODE_OPEN_FILES)
	_files_dialog.filters = PackedStringArray(["*.adf,*.lha,*.lzh,*.zip,*.hdf,Disk.*;Goal! files", "*;All files"])
	_files_dialog.files_selected.connect(_start)
	_dir_dialog = _make_dialog(FileDialog.FILE_MODE_OPEN_DIR)
	_dir_dialog.dir_selected.connect(func(d): _start(PackedStringArray([d])))
	get_window().files_dropped.connect(_start)
	_refresh_status()
	_buttons[0].grab_focus.call_deferred()  # pad users: A on the first button


func _add_button(parent: Node, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(action)
	parent.add_child(b)
	_buttons.append(b)


func _make_dialog(mode: FileDialog.FileMode) -> FileDialog:
	var d := FileDialog.new()
	d.file_mode = mode
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.use_native_dialog = not Settings.is_steam_deck()   # the Deck's own (portal) dialog misbehaved in Game Mode (owner, 7 Dec)
	add_child(d)
	return d


func _refresh_status() -> void:
	var have := []
	for n in [1, 2]:
		have.append("Disk %d: %s" % [n, "found" if GameData.disks.has(n) else "missing"])
	_status.text = "   ".join(have)


func _start(paths: PackedStringArray) -> void:
	if _thread != null or paths.is_empty():
		return
	for b in _buttons:
		b.disabled = true
	_log.append_text("Searching %s…\n" % ", ".join(Array(paths).map(func(p): return p.get_file() if p.get_file() != "" else p)))
	_thread = Thread.new()
	_thread.start(_scan.bind(paths))


func _scan(paths: PackedStringArray) -> GoalImporter:
	var imp := GoalImporter.new()
	# Keep disks already imported so the player can add them one at a time.
	for n in GameData.disks:
		imp.found[n] = {"data": GameData.disks[n].image, "sha1": GameData.manifest["disk%d" % n].sha1,
			"source": GameData.manifest["disk%d" % n].source, "release": GameData.manifest["disk%d" % n].release}
	if paths == PackedStringArray(["*common*"]):
		imp.search_common()
	else:
		imp.scan_paths(paths)
	_finish.call_deferred()
	return imp


func _finish() -> void:
	var imp: GoalImporter = _thread.wait_to_finish()
	_thread = null
	for b in _buttons:
		b.disabled = false
	for m in imp.messages:
		_log.append_text(m + "\n")
	if imp.found.is_empty():
		_log.append_text("[color=orange]No supported Goal! disks were found there.[/color]\n")
		return
	GameData.install(imp)
	_refresh_status()
	if GameData.ready_to_play():
		_log.append_text("[color=lightgreen]Both disks verified.[/color]\n")
		imported.emit()
	else:
		_log.append_text("Now add the other disk.\n")
