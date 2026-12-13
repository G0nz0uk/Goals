extends Control
## Edits one team: names, kits, default tactic and the squad. Saves only the changes to
## user://packs/edits.json (see Teams); "Export CSV" writes the team for a spreadsheet. (An
## "Export .tms" for the Amiga game was taken out, 7 Dec: andre, this is a PC/Linux/Deck port.)

signal closed

var file_name := ""
var original_name := ""
var _orig: TeamFile.Team
var _team: TeamFile.Team
var _index := -1
var _pal: Array
var _icons: Array = []
var _name: LineEdit
var _manager: LineEdit
var _tactic: OptionButton
var _kit_controls: Array = []  # [main, second, style] OptionButtons per kit
var _badge: TextureRect
var _strip: TextureRect
var _grid: Tree
var _status: Label
## Owner, 6 Dec ("how do we scroll over to the stats on the right? this screen is hard to use"):
## the squad shows one view at a time, so every column fits: SKILLS (positions, the eight skills,
## overall, value, wage) or LOOKS (skin, hair, eyes, ponytail). _cols: the logical columns shown
## (as the numbering below: 0 name ... LOOK_FIRST looks ... FIGURES overall, value, wage).
var _view := "skills"
var _cols: Array = []
var _view_button: Button


func setup(p_file: String, p_original_name: String) -> void:
	file_name = p_file
	original_name = p_original_name


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var originals := Teams.original(file_name)
	var edited := Teams.load_file(file_name)
	for i in originals.size():
		if originals[i].name == original_name:
			_index = i
	if _index < 0:
		closed.emit()
		return
	_orig = originals[_index]
	_team = edited[_index]
	_pal = Kits.palette(OriginalBinary.file("master.dex"))
	for i in 6:
		_icons.append(OriginalBinary.file("kit%dico.iff" % (i + 1)))

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 12)
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	root.add_child(top)
	_name = _line(top, "Team", _team.name, 19)
	_manager = _line(top, "Manager", _team.manager, 19)
	var tl := Label.new()
	tl.text = "Default tactic"
	top.add_child(tl)
	_tactic = OptionButton.new()
	for t in TeamFile.TACTICS:
		_tactic.add_item(t)
	_tactic.select(_team.default_tactic)
	_tactic.item_selected.connect(func(i): _team.default_tactic = i; _changed())
	top.add_child(_tactic)

	var kits := HBoxContainer.new()
	kits.add_theme_constant_override("separation", 10)
	root.add_child(kits)
	for k in 2:
		var l := Label.new()
		l.text = "First kit" if k == 0 else "   Second kit"
		kits.add_child(l)
		var row := []
		for part in 3:
			var ob := OptionButton.new()
			if part < 2:
				for c in Kits.COLOURS:
					var sw := Image.create_empty(16, 12, false, Image.FORMAT_RGBA8)
					sw.fill(_pal[c].colour if _pal.size() == Kits.COLOURS else Color.MAGENTA)
					ob.add_icon_item(ImageTexture.create_from_image(sw), "colour %d" % c)
			else:
				for st in TeamFile.KIT_STYLES:
					ob.add_item(st)
			ob.select(_team.kit[k * 3 + part])
			ob.item_selected.connect(func(i): _team.kit[k * 3 + part] = i; _changed())
			kits.add_child(ob)
			row.append(ob)
		_kit_controls.append(row)
	_badge = TextureRect.new()
	_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_badge.stretch_mode = TextureRect.STRETCH_KEEP
	kits.add_child(_badge)
	_strip = TextureRect.new()
	_strip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_strip.stretch_mode = TextureRect.STRETCH_KEEP
	root.add_child(_strip)

	_grid = Tree.new()
	_grid.size_flags_vertical = SIZE_EXPAND_FILL
	_grid.column_titles_visible = true
	_grid.hide_root = true
	_grid.item_edited.connect(_cell_edited)
	_grid.cell_selected.connect(_value_why)
	root.add_child(_grid)
	_set_view("skills")

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_status)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	root.add_child(buttons)
	_view_button = Button.new()
	_view_button.pressed.connect(func(): _set_view("looks" if _view == "skills" else "skills"))
	buttons.add_child(_view_button)
	_set_view(_view)
	_button(buttons, "Save", _save)
	_button(buttons, "Revert to original", _revert)
	_button(buttons, "Export CSV", _export_csv)
	_button(buttons, "Close", func(): closed.emit())
	_changed()
	_grid_start.call_deferred()


# ---- pad and keyboard (owner, 7 Dec: "hard to use the joypad ... is it built for mouse only?") ----
# The grid has the focus at first, its first player's position selected. Up/down: players;
# left/right: columns. A (Enter) on a number starts adjusting it: left/right 1 less or more,
# up/down 10, A or B to finish; A on the name opens it for typing. B (Escape) otherwise closes
# the editor. The other controls (name, kits, buttons) are reached with the stick as usual.
var _adjusting := false


func _grid_start() -> void:
	var first := _grid.get_root().get_first_child() if _grid.get_root() else null
	if first:
		_grid.set_selected(first, maxi(_tc(1), 0))   # the Pos column (the flag beside the name is read-only)
	_grid.grab_focus()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _adjusting:
		var it := _grid.get_selected()
		var tc := _grid.get_selected_column()
		if it == null or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			_adjust_end()
			get_viewport().set_input_as_handled()
			return
		var step := 0
		if event.is_action_pressed("ui_right", true):
			step = 1
		elif event.is_action_pressed("ui_left", true):
			step = -1
		elif event.is_action_pressed("ui_up", true):
			step = 10
		elif event.is_action_pressed("ui_down", true):
			step = -10
		if step != 0:
			it.set_range(tc, clampf(it.get_range(tc) + step, it.get_range_config(tc).min, it.get_range_config(tc).max))
			_apply_cell(it, tc)
			_status.text = _adjust_text(tc)
			get_viewport().set_input_as_handled()
		elif event is InputEventJoypadButton or event is InputEventKey:
			get_viewport().set_input_as_handled()   # nothing else while adjusting
		return
	if _grid.has_focus() and event.is_action_pressed("ui_accept"):
		var it := _grid.get_selected()
		var tc := _grid.get_selected_column()
		if it != null and tc >= 0 and it.is_editable(tc):
			if it.get_cell_mode(tc) == TreeItem.CELL_MODE_RANGE:
				_adjusting = true
				_status.text = _adjust_text(tc)
			else:
				_grid.edit_selected(true)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and not (get_viewport().gui_get_focus_owner() is LineEdit):
		get_viewport().set_input_as_handled()
		closed.emit()


func _adjust_text(tc: int) -> String:
	var title: String = _full_titles[_cols[tc]] if tc >= 0 and tc < _cols.size() else _grid.get_column_title(tc)
	return "Changing %s: left/right 1, up/down 10; A or B when done." % title.to_upper()


func _adjust_end() -> void:
	_adjusting = false
	_changed()


func _line(parent: Node, label: String, value: String, max_len: int) -> LineEdit:
	var l := Label.new()
	l.text = label
	parent.add_child(l)
	var e := LineEdit.new()
	e.text = value
	e.max_length = max_len
	e.custom_minimum_size = Vector2(220, 0)
	e.text_changed.connect(func(_t): _team.name = _name.text; _team.manager = _manager.text; _changed())
	parent.add_child(e)
	return e


func _button(parent: Node, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(action)
	parent.add_child(b)


## v2 look columns (TeamFile.Player.look): key, title, choices. Auto = picked from the name.
const LOOK_COLUMNS := [
	["skin", "Skin", "Auto,1 light,2,3,4,5 dark"],
	["hair", "Hair", "Auto,Black,Dark brown,Brown,Blond,Ginger"],
	["eyes", "Eyes", "Auto,Dark,Brown,Blue,Green"],
	["tail", "Ponytail", "Auto,No,Yes"],
]
const LOOK_FIRST := 4 + 8
const FIGURES := LOOK_FIRST + 4
const SHORT_TITLES := {"Stamina": "Stam", "Resilience": "Resil", "Aggression": "Aggr", "Passing": "Pass",
	"Shooting": "Shoot", "Tackling": "Tackle", "Keeping": "Keep", "Overall": "Ovr"}
var _full_titles: Array = []
const COUNTRY := FIGURES + 3   # v2 (andre, 7 Dec: flags in the team editor): the flag, read-only (the country's name as its tooltip)


## Shows the SKILLS or LOOKS columns.
func _set_view(view: String) -> void:
	_view = view
	var titles := ["Player", "Pos", "Shirt", "Role"]
	for s in TeamFile.SKILLS:
		titles.append(s.label)
	for c in LOOK_COLUMNS:
		titles.append(c[1])
	titles += ["Overall", "Value", "Wage/wk", ""]   # v2 (PlayerRating, C26Market; Nations' flag), for reading
	if view == "skills":
		_cols = [0, COUNTRY] + range(1, LOOK_FIRST) + [FIGURES, FIGURES + 1, FIGURES + 2]
	else:
		_cols = [0, COUNTRY, 1, 2] + range(LOOK_FIRST, FIGURES) + [FIGURES]
	_grid.columns = _cols.size()
	_full_titles = titles
	for c in _cols.size():
		var logical: int = _cols[c]
		# Short headings so the table fits the window with the flags (andre, 7 Dec: couldn't see the
		# columns on the right); the full name shows while changing a value (_adjust_text).
		_grid.set_column_title(c, SHORT_TITLES.get(titles[logical], titles[logical]))
		_grid.set_column_expand(c, c == 0)
		_grid.set_column_clip_content(c, false)
		var width := 64
		if c == 0:
			width = 190
		elif logical <= 3:
			width = 52
		elif logical >= LOOK_FIRST and logical < FIGURES:
			width = 130
		elif logical == FIGURES + 1:
			width = 84   # the value: "£106.7M" (7 Dec: cut short at 64)
		elif logical == COUNTRY:
			width = 34
		_grid.set_column_custom_minimum_width(c, width)
	if _view_button:
		_view_button.text = "Show looks" if view == "skills" else "Show skills"
	if _team:
		_fill_grid()


## The tree column showing a logical column, or -1.
func _tc(logical: int) -> int:
	return _cols.find(logical)


func _fill_grid() -> void:
	_grid.clear()
	var root := _grid.create_item()
	for i in _team.players.size():
		var p := _team.players[i]
		var it := _grid.create_item(root)
		it.set_metadata(0, i)
		it.set_editable(0, true)
		it.set_text(0, p.name)
		it.set_tooltip_text(0, p.name)
		_range(it, 1, p.position, 0, 3, "G,D,M,F")
		_range(it, 2, p.shirt, 0, 99)
		_range(it, 3, p.role, 0, 11)
		for s in 8:
			_range(it, 4 + s, p.skills[s], 0, TeamFile.SKILL_MAX)
		for c in LOOK_COLUMNS.size():
			var key: String = LOOK_COLUMNS[c][0]
			var v: Variant = p.look.get(key)
			var shown := 0
			if v is bool:
				shown = 2 if v else 1
			elif v != null:
				shown = int(v) + 1
			_range(it, LOOK_FIRST + c, shown, 0, LOOK_COLUMNS[c][2].count(","), LOOK_COLUMNS[c][2])
		_figures(it, p)


## The Overall, Value and Wage columns: read-only but the value, which can be typed (owner, 7 Dec:
## "I need see why and edit"): "15m", "500k", "£15.5M"; empty works it out again. A value set by
## hand has a * after it.
func _figures(it: TreeItem, p: TeamFile.Player) -> void:
	var texts := [str(PlayerRating.of(p)), C26Market.money(PlayerRating.value_of(p)) + ("*" if p.value_set > 0 else ""),
		C26Market.wage_text(PlayerRating.with_tier(PlayerRating.as_dict(p), _team.name if _team else ""), true).trim_suffix("/WK")]
	for k in 3:
		var c := _tc(FIGURES + k)
		if c >= 0:
			it.set_text(c, texts[k])
			it.set_editable(c, k <= 1)   # 13 Dec (andre): the overall can be typed too
	var cc := _tc(COUNTRY)
	var nation := Nations.name_of(p)
	if cc >= 0 and nation != "":
		it.set_cell_mode(cc, TreeItem.CELL_MODE_CUSTOM)
		it.set_selectable(cc, false)
		it.set_tooltip_text(cc, Nations.nice(nation))
		it.set_custom_draw_callback(cc, _draw_country.bind(nation))


func _draw_country(_item: TreeItem, rect: Rect2, nation: String) -> void:
	var h := minf(rect.size.y - 8.0, 16.0)
	Nations.draw_flag(_grid, Rect2(rect.get_center().x - h * 0.75, rect.get_center().y - h / 2.0, h * 1.5, h), nation)


## Selecting a player's value says where it comes from (C26Market.value_why).
func _value_why() -> void:
	var it := _grid.get_selected()
	var tc := _grid.get_selected_column()
	if it == null or tc < 0 or tc >= _cols.size() or _cols[tc] != FIGURES + 1 or _team == null:
		return
	_status.text = PlayerRating.value_why_of(_team.players[int(it.get_metadata(0))])


func _range(it: TreeItem, logical: int, value: int, lo: int, hi: int, options := "") -> void:
	var col := _tc(logical)
	if col < 0:
		return
	it.set_cell_mode(col, TreeItem.CELL_MODE_RANGE)
	if options != "":
		it.set_text(col, options)
	it.set_range_config(col, lo, hi, 1)
	it.set_range(col, value)
	it.set_editable(col, true)


func _cell_edited() -> void:
	_apply_cell(_grid.get_edited(), _grid.get_edited_column())


## One cell's value into the player (mouse edits and the pad's adjusting).
func _apply_cell(it: TreeItem, tc: int) -> void:
	var col: int = _cols[tc]
	var p := _team.players[int(it.get_metadata(0))]
	match col:
		0: p.name = it.get_text(tc).left(15)
		1:
			p.position = int(it.get_range(tc))
			p.overall = 0   # the player file's overall no longer fits him (PlayerRating)
		2: p.shirt = int(it.get_range(tc))
		3: p.role = int(it.get_range(tc))
		_ when col == FIGURES:
			# v2 (andre, 13 Dec: "how do you change the overall stat"): typed 1-99 it stands (ball
			# control, ratings, value); empty works it out from the skills again.
			var t := it.get_text(tc).strip_edges()
			if t == "":
				p.overall = 0
			elif t.is_valid_int():
				p.overall = clampi(int(t), 1, 99)
			_figures(it, p)
			_changed()
			_value_why()
			return
		_ when col == FIGURES + 1:
			var typed := C26Market.parse_money(it.get_text(tc).trim_suffix("*"))
			if typed >= 0:
				p.value_set = 0
				var worked := PlayerRating.value_of(p)
				p.value_set = typed if typed > 0 and typed != worked else 0
			_figures(it, p)
			_changed()
			_value_why()
			return
		_ when col >= FIGURES:
			pass
		_ when col >= LOOK_FIRST:
			var key: String = LOOK_COLUMNS[col - LOOK_FIRST][0]
			var v := int(it.get_range(tc))
			if v == 0:
				p.look.erase(key)
			else:
				p.look[key] = (v == 2) if key == "tail" else v - 1
		_:
			p.skills[col - 4] = int(it.get_range(tc))
			p.overall = 0
	_figures(it, p)
	_changed()


func _changed() -> void:
	if _pal.size() == Kits.COLOURS:
		var b := Kits.team_badge(_team, _pal, _icons)
		b.resize(120, 46, Image.INTERPOLATE_NEAREST)
		_badge.texture = ImageTexture.create_from_image(b)
		var frames := [0, 1, 2, 3, 40, 60, 100]
		var strip := Image.create_empty(2 * frames.size() * 16 + 8, 24, false, Image.FORMAT_RGBA8)
		strip.fill(Color(0.18, 0.45, 0.18))
		for k in 2:
			var kit := _team.kit_of(k)
			var sheet := Kits.player_sheet(OriginalBinary.file("s%da.iff" % (mini(kit.style, 5) + 1)),
				_pal[kit.main].colour, _pal[kit.second].colour)
			for f in frames.size():
				var cell: int = frames[f]
				strip.blend_rect(sheet, Rect2i((cell % 20) * 16, (cell / 20) * 24, 16, 24),
					Vector2i(k * (frames.size() * 16 + 8) + f * 16, 0))
		strip.resize(strip.get_width() * 2, 48, Image.INTERPOLATE_NEAREST)
		_strip.texture = ImageTexture.create_from_image(strip)
	var warnings := Teams.validate(_team)
	var changes := Teams.diff(_orig, _team)
	_status.text = ("%d changed field groups. " % changes.size() if not changes.is_empty() else "Unchanged from the original. ") \
		+ (" ".join(warnings) if not warnings.is_empty() else "Squad is valid.")


func _save() -> void:
	Teams.save_team(file_name, _orig, _team)
	_status.text = "Saved to %s. " % ProjectSettings.globalize_path(Teams.EDITS) + _status.text


func _revert() -> void:
	_team = Teams.original(file_name)[_index]
	Teams.save_team(file_name, _orig, _team)
	_name.text = _team.name
	_manager.text = _team.manager
	_tactic.select(_team.default_tactic)
	for k in 2:
		for part in 3:
			_kit_controls[k][part].select(_team.kit[k * 3 + part])
	_fill_grid()
	_changed()


## This team as a CSV (TeamCsv.export_team), for a spreadsheet.
func _export_csv() -> void:
	var list := file_name
	for entry in Teams.match_files():
		if String(entry[0]) == file_name:
			list = String(entry[1])
	var path := TeamCsv.folder().path_join("%s.csv" % _team.name.to_lower().replace(" ", "_").replace("/", "_").replace(".", ""))
	var r := TeamCsv.export_team(list, file_name, original_name, _team, path)
	_status.text = ("Exported %s (CSV, for a spreadsheet; to edit teams and read them back, use Extras > Export and import teams). " % r.path) if r.ok else String(r.error) + ". "
