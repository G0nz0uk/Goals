extends Control
## Developer browser for everything on the imported disks.

signal change_files

## Sample rate used to preview .abs sounds. The game's real Paula periods are
## not yet recovered, so this is a guess (period 428 = 8287 Hz).
const PREVIEW_RATE := 8287

var _list: Tree
var _preview: TextureRect
var _scroll: ScrollContainer
var _text: TextEdit
var _info: Label
var _zoom := 2.0
var _player: AudioStreamPlayer
var _play: Button
var _current := ""
var _teams_list: ItemList
var _teams: Array = []
var _team_strip: TextureRect
var _sounds: SoundBank


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var split := HSplitContainer.new()
	split.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	split.split_offset = 260
	add_child(split)

	var left := VBoxContainer.new()
	split.add_child(left)
	var change := Button.new()
	change.text = "Change game files…"
	change.pressed.connect(func(): change_files.emit())
	left.add_child(change)
	var play := Button.new()
	play.text = "Play match (v2 widescreen, smooth)"
	play.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/match.tscn"))
	left.add_child(play)
	var lab := Button.new()
	lab.text = "v1 research lab (original view)"
	lab.pressed.connect(func(): get_tree().change_scene_to_file("res://v1/play.tscn"))
	left.add_child(lab)
	_list = Tree.new()
	_list.hide_root = true
	_list.size_flags_vertical = SIZE_EXPAND_FILL
	_list.item_selected.connect(_on_selected)
	left.add_child(_list)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	split.add_child(right)
	var bar := HBoxContainer.new()
	right.add_child(bar)
	_info = Label.new()
	_info.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(_info)
	_play = Button.new()
	_play.text = "Play"
	_play.visible = false
	_play.pressed.connect(func(): _player.play())
	bar.add_child(_play)
	for z in [1, 2, 3, 4]:
		var b := Button.new()
		b.text = "%dx" % z
		b.pressed.connect(func(): _zoom = z; _apply_zoom())
		bar.add_child(b)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	right.add_child(_scroll)
	_preview = TextureRect.new()
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview.stretch_mode = TextureRect.STRETCH_SCALE
	_scroll.add_child(_preview)
	_teams_list = ItemList.new()
	_teams_list.max_columns = 0
	_teams_list.same_column_width = true
	_teams_list.icon_mode = ItemList.ICON_MODE_TOP
	_teams_list.fixed_icon_size = Vector2i(120, 46)
	_teams_list.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_teams_list.custom_minimum_size = Vector2(0, 230)
	_teams_list.visible = false
	_teams_list.item_selected.connect(_show_team)
	right.add_child(_teams_list)
	_team_strip = TextureRect.new()
	_team_strip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_team_strip.stretch_mode = TextureRect.STRETCH_KEEP
	_team_strip.visible = false
	right.add_child(_team_strip)
	_text = TextEdit.new()
	_text.editable = false
	_text.size_flags_vertical = SIZE_EXPAND_FILL
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "Courier New", "monospace"])
	_text.add_theme_font_override("font", mono)
	_text.visible = false
	right.add_child(_text)
	_sounds = SoundBank.new()
	add_child(_sounds)
	_player = AudioStreamPlayer.new()
	add_child(_player)
	_populate()


func _populate() -> void:
	_list.clear()
	var root := _list.create_item()
	var fx := _list.create_item(root)
	fx.set_text(0, "Sound effects (%d, from master.dex)" % SoundBank.EFFECTS)
	fx.set_selectable(0, false)
	fx.collapsed = true
	for i in SoundBank.EFFECTS:
		var item := _list.create_item(fx)
		item.set_text(0, "effect %d" % i)
		item.set_metadata(0, "fx:%d" % i)
	for n in [1, 2]:
		var disk: GoalDisk = GameData.disks.get(n)
		if disk == null:
			continue
		var group := _list.create_item(root)
		group.set_text(0, "Disk %d (%d files)" % [n, disk.order.size()])
		group.set_selectable(0, false)
		for file_name in disk.order:
			var item := _list.create_item(group)
			item.set_text(0, file_name)
			item.set_metadata(0, file_name)


func _on_selected() -> void:
	var file_name: String = _list.get_selected().get_metadata(0)
	if file_name.begins_with("fx:"):
		var i := int(file_name.substr(3))
		_sounds.play(3, i)
		_info.text = "Sound effect %d — original pitch and volume sweep (click again to replay)" % i
		_scroll.visible = false
		_teams_list.visible = false
		_team_strip.visible = false
		_text.visible = true
		var lines := PackedStringArray(["Effect records (SR $a6a2; first segment). Rate = 3546895 / period."])
		for k in SoundBank.EFFECTS:
			lines.append(("> " if k == i else "  ") + _sounds.describe(k))
		_text.text = "
".join(lines)
		return
	_current = file_name
	var data := GameData.read(file_name)
	var ext := file_name.get_extension()
	var image: Image = null
	var note := ""
	_play.visible = false
	_player.stop()
	if (file_name.begins_with("s") and ext == "iff" and file_name.length() == 7) or file_name.begins_with("keeper"):
		image = AmigaSprites.decode_sheet(data)
		note = "player sheet, 16x24 cells"
	elif data.slice(0, 4).get_string_from_ascii() == "FORM" and data.slice(8, 12).get_string_from_ascii() == "ILBM":
		var ilbm := Ilbm.decode(data)
		image = ilbm.to_image(true)
		note = "ILBM %d planes" % ilbm.planes
	elif ext == "pit":
		var pit := PitchMap.decode(data)
		image = pit.to_image() if pit.ok() else null
		note = "pitch '%s' %dx%d tiles, %d banks, bounce %d, friction shift %d" % [pit.name, pit.map_width, pit.map_height, pit.banks.size(), pit.bounce_multiplier, pit.friction_shift]
	elif ext == "spr":
		image = AmigaSprites.decode_spr(data)
		note = "attached sprites"
	elif ext == "abs":
		image = _sound(data)
		var sample := SoundBank.SAMPLES.find(file_name.get_basename())
		var fx := SoundBank.effects().map(func(e): return e.get("sample", -1)).find(sample)
		if fx >= 0:
			_player.stop()
			_sounds.play(3, fx)
			note = "8-bit sample, played as original effect %d (%s)" % [fx, _sounds.describe(fx).strip_edges()]
		else:
			note = "8-bit sample, no effect record uses it; preview at %d Hz (guess)" % PREVIEW_RATE
	elif ext == "tac":
		image = TacticFile.plot(TacticFile.decode(data))
		note = "formation: 10 outfield roles x 152 targets (one colour per role)"
	var text := ""
	if ext == "tms":
		_teams = TeamFile.decode(data)
		note = "%d teams: first and second kits" % _teams.size()
		_fill_teams()
		text = TeamFile.describe_team(_teams[0]) if _teams.size() > 0 else ""
		if _teams.size() > 0:
			_show_team.call_deferred(0)
	elif file_name.begins_with("text."):
		var gt := GameText.decode(data)
		note = "%d sections" % gt.order.size()
		text = gt.describe()
	_teams_list.visible = ext == "tms"
	_team_strip.visible = ext == "tms"
	_info.text = "%s  —  %d bytes  —  %s" % [file_name, data.size(), note if note != "" else "data"]
	_scroll.visible = image != null
	_text.visible = image == null
	if image != null:
		_preview.texture = ImageTexture.create_from_image(image)
		_apply_zoom()
	else:
		if text == "":
			text = _as_text(data) if ext == "men" else _hex(data)
		_text.text = text


func _fill_teams() -> void:
	_teams_list.clear()
	var pal := Kits.palette(GameData.read("master.dex"))
	for t in _teams:
		var both := Image.create_empty(60, 23, false, Image.FORMAT_RGBA8)
		for k in 2:
			var kit: Dictionary = t.kit_of(k)
			var style: int = mini(kit.style, 5)
			if pal.size() == Kits.COLOURS:
				var icon := Kits.icon(GameData.read("kit%dico.iff" % (style + 1)),
					pal[kit.main & 15].colour, pal[kit.second & 15].colour)
				both.blit_rect(icon, Rect2i(0, 0, icon.get_width(), icon.get_height()), Vector2i(k * 31, 0))
		both.resize(120, 46, Image.INTERPOLATE_NEAREST)
		_teams_list.add_item(t.name, ImageTexture.create_from_image(both))
	if _teams.size() > 0:
		_teams_list.select(0)


## Squad text plus the team's players in both kits (recoloured original sprites).
func _show_team(i: int) -> void:
	var t: TeamFile.Team = _teams[i]
	_text.text = TeamFile.describe_team(t)
	var pal := Kits.palette(GameData.read("master.dex"))
	if pal.size() != Kits.COLOURS:
		return
	var frames := [0, 1, 2, 3, 4, 5, 6, 7, 40, 60, 100, 120]
	var strip := Image.create_empty(frames.size() * 2 * 16 + 8, 24, false, Image.FORMAT_RGBA8)
	strip.fill(Color(0.18, 0.45, 0.18))
	for k in 2:
		var kit := t.kit_of(k)
		var sheet := Kits.player_sheet(GameData.read("s%da.iff" % (mini(kit.style, 5) + 1)),
			pal[kit.main & 15].colour, pal[kit.second & 15].colour)
		for f in frames.size():
			var cell: int = frames[f]
			var src := Rect2i((cell % 20) * 16, (cell / 20) * 24, 16, 24)
			strip.blend_rect(sheet, src, Vector2i(k * (frames.size() * 16 + 8) + f * 16, 0))
	strip.resize(strip.get_width() * 3, 72, Image.INTERPOLATE_NEAREST)
	_team_strip.texture = ImageTexture.create_from_image(strip)


func _apply_zoom() -> void:
	if _preview.texture:
		_preview.custom_minimum_size = _preview.texture.get_size() * _zoom


func _sound(data: PackedByteArray) -> Image:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = PREVIEW_RATE
	wav.data = data
	_player.stream = wav
	_play.visible = true
	_player.play()
	var w := mini(data.size(), 1024)
	var img := Image.create_empty(w, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.08, 0.1, 0.09))
	for x in w:
		var s := data[x * data.size() / w]
		var v := s - 256 if s >= 128 else s
		var y := 64 - v / 2
		img.fill_rect(Rect2i(x, mini(y, 64), 1, absi(64 - y) + 1), Color(0.4, 0.9, 0.5))
	return img


func _as_text(data: PackedByteArray) -> String:
	var out := ""
	for b in data:
		out += "\n" if b == 0 else (char(b) if b >= 32 or b == 10 else ".")
	return out


func _hex(data: PackedByteArray) -> String:
	var lines := PackedStringArray()
	for o in range(0, mini(data.size(), 8192), 16):
		var row := data.slice(o, o + 16)
		var ascii := ""
		for b in row:
			ascii += char(b) if b >= 32 and b < 127 else "."
		lines.append("%06x  %-48s %s" % [o, " ".join(Array(row).map(func(b): return "%02x" % b)), ascii])
	if data.size() > 8192:
		lines.append("… (%d more bytes)" % (data.size() - 8192))
	return "\n".join(lines)
