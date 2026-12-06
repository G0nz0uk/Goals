extends Control
## Pick home and away teams from the original team files, shown with their kits.

signal back

## The 2026/27 lists (Teams.match_files; the disk's with Options "Disk teams" or before an import).
var FILES: Array = Teams.match_files()

var _pal: Array
var _icons: Array = []
var _columns: Array = []  # per side: {files: OptionButton, list: ItemList, teams: Array}
var _summary: Label
var _pitch: OptionButton
var _length: OptionButton
const PITCHES := [["norm", "Normal"], ["wet", "Wet"], ["muddy", "Muddy"], ["wembl", "Wembley"],
	["snow", "Snow (v2)"], ["dry", "Dry (v2)"], ["plastic", "Artificial (v2)"]]


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_pal = Kits.palette(GameData.read("master.dex"))
	for i in 6:
		_icons.append(GameData.read("kit%dico.iff" % (i + 1)))
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)
	root.add_theme_constant_override("separation", 10)
	add_child(root)
	var title := Label.new()
	title.text = "Choose teams"
	title.theme_type_variation = "Title"
	root.add_child(title)
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	root.add_child(cols)
	for side in 2:
		_columns.append(_make_column(cols, side))
	var pitch_row := HBoxContainer.new()
	root.add_child(pitch_row)
	var pitch_label := Label.new()
	pitch_label.text = "Pitch"
	pitch_row.add_child(pitch_label)
	_pitch = OptionButton.new()
	for p in PITCHES:
		_pitch.add_item(p[1])
	_pitch.select(maxi(0, PITCHES.map(func(p): return p[0]).find(OriginalAssets.pitch_surface)))
	pitch_row.add_child(_pitch)
	var length_label := Label.new()
	length_label.text = "   Length"
	pitch_row.add_child(length_label)
	_length = OptionButton.new()
	for n in MatchFlow.LENGTH_NAMES:
		_length.add_item(n + " min")
	_length.select(OriginalAssets.match_length_option)
	pitch_row.add_child(_length)
	_summary = Label.new()
	root.add_child(_summary)
	var note := Label.new()
	note.text = "Kits, names and player abilities come from the team files on your disks. Each side's starting XI is shirts 1-11; speeds use the original formula at match speed 250."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.theme_type_variation = "Note"
	root.add_child(note)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(buttons)
	var back_button := Button.new()
	back_button.text = "Back"
	back_button.custom_minimum_size = Vector2(220, 0)
	back_button.pressed.connect(func(): back.emit())
	buttons.add_child(back_button)
	var play := Button.new()
	play.text = "Kick off"
	play.custom_minimum_size = Vector2(220, 0)
	play.pressed.connect(_play)
	buttons.add_child(play)
	# v2 (owner, 5 Dec): every team and player to a CSV file for a spreadsheet, and back (TeamCsv).
	var csv := HBoxContainer.new()
	csv.add_theme_constant_override("separation", 16)
	csv.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(csv)
	var csv_note := Label.new()
	csv_note.theme_type_variation = "Note"
	csv_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	csv_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	csv_note.text = "Teams and players as a spreadsheet: EXPORT writes %s; edit it, then IMPORT applies the changes as edits (the editor's Revert undoes them)." % ProjectSettings.globalize_path(TeamCsv.PATH)
	for b in [["Export CSV", func():
			var r := TeamCsv.export_all(Teams.match_files())
			csv_note.text = ("Exported %d teams, %d players to %s" % [r.teams, r.players, r.path]) if r.ok else "Export failed: " + String(r.error)],
		["Import CSV", func():
			var r := TeamCsv.import_file()
			csv_note.text = ("Imported %d rows: %d teams changed.%s" % [r.rows, r.teams, ("  Problems: " + "; ".join(r.errors.slice(0, 4))) if not r.errors.is_empty() else ""]) if r.ok 				else "Import failed: " + "; ".join(r.errors)
			_fill(_columns[0], _columns[0].files.selected)
			_fill(_columns[1], _columns[1].files.selected)],
		["Open folder", func(): DirAccess.make_dir_recursive_absolute(TeamCsv.PATH.get_base_dir()); OS.shell_open(ProjectSettings.globalize_path(TeamCsv.PATH.get_base_dir()))]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(180, 0)
		btn.pressed.connect(b[1])
		csv.add_child(btn)
	root.add_child(csv_note)
	_preselect(0, OriginalAssets.side_spec(0))
	_preselect(1, OriginalAssets.side_spec(1))


func _make_column(parent: Node, side: int) -> Dictionary:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(box)
	var label := Label.new()
	label.text = "Home (you)" if side == 0 else "Away (computer)"
	box.add_child(label)
	var files := OptionButton.new()
	for f in FILES:
		files.add_item(f[1])
	box.add_child(files)
	var list := ItemList.new()
	list.size_flags_vertical = SIZE_EXPAND_FILL
	list.fixed_icon_size = Vector2i(60, 23)
	list.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	list.item_selected.connect(func(_i): _update_summary())
	box.add_child(list)
	var edit := Button.new()
	edit.text = "Edit team…"
	box.add_child(edit)
	var col := {"files": files, "list": list, "teams": [], "originals": []}
	edit.pressed.connect(func(): _edit(col))
	files.item_selected.connect(func(i): _fill(col, i))
	return col


func _fill(col: Dictionary, file_index: int) -> void:
	col.teams = Teams.load_file(FILES[file_index][0])
	col.originals = Teams.original(FILES[file_index][0])
	var list: ItemList = col.list
	list.clear()
	for t in col.teams:
		list.add_item(t.name, ImageTexture.create_from_image(Kits.team_badge(t, _pal, _icons)))
	if list.item_count > 0:
		list.select(0)
	_update_summary()


func _preselect(side: int, spec: String) -> void:
	var parts := spec.split(":", true, 1)
	var col: Dictionary = _columns[side]
	var fi := 0
	for i in FILES.size():
		if FILES[i][0] == parts[0]:
			fi = i
	col.files.select(fi)
	_fill(col, fi)
	for i in col.teams.size():
		if parts.size() > 1 and (col.originals[i].name == parts[1] or col.teams[i].name == parts[1]):
			col.list.select(i)
			col.list.ensure_current_is_visible.call_deferred()
	_update_summary()


func _spec(side: int) -> String:
	var col: Dictionary = _columns[side]
	var sel: PackedInt32Array = col.list.get_selected_items()
	if sel.is_empty():
		return ""
	# Keyed by the original name, which edits never change.
	return "%s:%s" % [FILES[col.files.selected][0], col.originals[sel[0]].name]


func _update_summary() -> void:
	if _columns.size() < 2 or _summary == null:
		return
	_summary.text = "%s  v  %s" % [_selected_name(0), _selected_name(1)]


func _selected_name(side: int) -> String:
	var col: Dictionary = _columns[side]
	var sel: PackedInt32Array = col.list.get_selected_items()
	if sel.is_empty():
		return ""
	var t: TeamFile.Team = col.teams[sel[0]]
	return "%s (%s)" % [t.name, TeamFile.TACTICS[t.default_tactic]]


const TeamEditor := preload("res://scripts/ui/team_editor.gd")


func _edit(col: Dictionary) -> void:
	var sel: PackedInt32Array = col.list.get_selected_items()
	if sel.is_empty():
		return
	var file: String = FILES[col.files.selected][0]
	var editor := TeamEditor.new()
	editor.setup(file, col.originals[sel[0]].name)
	for c in get_children():
		c.visible = false
	add_child(editor)
	editor.closed.connect(func():
		editor.queue_free()
		for c in get_children():
			c.visible = true
		var keep := [_spec(0), _spec(1)]
		Teams.reload()
		_preselect(0, keep[0])
		_preselect(1, keep[1]))


func _play() -> void:
	if _spec(0) == "" or _spec(1) == "":
		return
	OriginalAssets.pitch_surface = PITCHES[_pitch.selected][0]
	OriginalAssets.match_length_option = _length.selected
	Settings.set_value("match", "pitch", OriginalAssets.pitch_surface)
	Settings.set_value("match", "length", _length.selected)
	Settings.set_value("match", "home", _spec(0))
	Settings.set_value("match", "away", _spec(1))
	OriginalAssets.select_teams(_spec(0), _spec(1))
	get_tree().change_scene_to_file("res://scenes/match.tscn")
