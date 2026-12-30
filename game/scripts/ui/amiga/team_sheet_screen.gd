class_name TeamSheetScreen
extends AmigaScreen
## v2 (owner, 26 Nov, after Sensible World of Soccer's line-ups before a match): both teams'
## starting XI side by side over the pitch before kick-off, then fire to go on to the walk-out.
## Not in the original Goal!, which goes straight from PRESS FIRE TO START to the match. Drawn
## in the original's menu style: green panels with bevels, the large silver font for names and
## the orange font for shirt numbers, each team under its kit and name. Option match/team_sheet.

signal done

var _teams: Array = [null, null]
var _kits: Array = [null, null]
var _tactics := ["", ""]
var _age := 0.0
var _shirts := [Color.WHITE, Color.WHITE]   # each side's match shirt, for the heads (PlayerFaces)


func _ready() -> void:
	super._ready()
	focus_mode = FOCUS_ALL
	var pal := Kits.palette(OriginalBinary.file("master.dex"))
	for side in 2:
		_teams[side] = OriginalAssets.match_team_copy(side)
		var t: TeamFile.Team = _teams[side]
		if t != null:
			_tactics[side] = TacticList.name_of(t.default_tactic)
		_shirts[side] = PlayerFaces.side_shirt(side)
		var kit := OriginalAssets.side_kit(side)
		if kit.is_empty() or pal.size() != Kits.COLOURS:
			continue
		var img := Kits.icon(OriginalBinary.file("kit%dico.iff" % (mini(kit.style, 5) + 1)),
			pal[kit.main & 15].colour, pal[kit.second & 15].colour)
		if img:
			var bg := img.get_pixel(0, 0)
			for y in img.get_height():
				for x in img.get_width():
					if img.get_pixel(x, y) == bg:
						img.set_pixel(x, y, Color(0, 0, 0, 0))
			_kits[side] = ImageTexture.create_from_image(img)
	grab_focus.call_deferred()


## Fire anywhere goes on, as on PRESS FIRE TO START.
func fire_anywhere() -> bool:
	return true


func _process(delta: float) -> void:
	super._process(delta)
	_age += delta
	queue_redraw()   # rating stars of 90 and over turn and glint


func _input(event: InputEvent) -> void:
	super._input(event)
	if _age < 0.4:
		return  # the press that started the match mustn't skip the line-ups
	var go := false
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		go = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		go = true
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_K:
		go = true
	elif event is InputEventJoypadButton and event.pressed:
		go = true
	if go:
		get_viewport().set_input_as_handled()
		done.emit()


func draw_screen() -> void:
	var cols := [Rect2(8, 8, 148, 214), Rect2(164, 8, 148, 214)]
	for side in 2:
		var r: Rect2 = cols[absi(side - OriginalAssets.first_side())]   # the home team on the left
		panel(r, PANEL)
		var t: TeamFile.Team = _teams[side]
		# Kit and name across the top of the column, the tactic under the name.
		if _kits[side]:
			var k: Texture2D = _kits[side]
			draw_texture_rect(k, Rect2(r.position.x + 5, r.position.y + 4, 24, 22), false)
		var name_box := Rect2(r.position.x + 36, r.position.y + 4, r.size.x - 64, 12)
		label(name_box, t.name.to_upper() if t else "", GoalFont.Style.BIG_SILVER, Color.WHITE, false, true)
		label(Rect2(r.position.x + 36, r.position.y + 16, r.size.x - 64, 10), _tactics[side] + ("  " + t.manager.to_upper() if t and t.manager.strip_edges() != "" else ""), GoalFont.Style.SMALL_ORANGE, Color.WHITE, false, true)
		if t:   # v2 (owner, 8 Dec): the team's overall in a badge
			PlayerFaces.team_badge(self, Vector2(r.end.x - 14, r.position.y + 15), 24, PlayerRating.team_overall(t))
		fill_rect(Rect2(r.position.x + 4, r.position.y + 29, r.size.x - 8, 1), DARK)
		fill_rect(Rect2(r.position.x + 4, r.position.y + 30, r.size.x - 8, 1), LIGHT)
		if t == null:
			continue
		var xi := BestLineup.by_number(t).slice(0, 11)
		for i in xi.size():
			var y := r.position.y + 34 + i * 16
			if i % 2 == 1:
				fill_rect(Rect2(r.position.x + 3, y - 1, r.size.x - 6, 15), Color(0, 0, 0, 0.12))
			label(Rect2(r.position.x + 4, y, 18, 13), str(BestLineup.number(xi[i], t)), GoalFont.Style.BIG_ORANGE, Color.WHITE, true)
			# v2 (owner, 8 Dec): his head and, at 85 and over, his rating star (PlayerFaces).
			var head := PlayerFaces.head(xi[i], PlayerFaces.keeper_shirt(side) if xi[i].shirt == 1 else _shirts[side], t.name, side)
			if head:
				draw_texture_rect(head, Rect2(r.position.x + 24, y, 16, 13), false)
			var overall := PlayerRating.of(xi[i])
			var starred := PlayerFaces.star_colour(overall).a > 0.0
			# v2 (owner, 8 Dec): his flag after his head when his country is known.
			var nx := r.position.x + 42
			var nation := Nations.name_of(xi[i])
			if nation != "":
				Nations.draw_flag(self, Rect2(nx, y + 3, 11, 7), nation)
				nx += 13
			label(Rect2(nx, y, r.end.x - nx - (14 if starred else 4), 13), xi[i].name.to_upper() + Captains.mark(xi[i], t), GoalFont.Style.BIG_SILVER, Color.WHITE, false, true)
			PlayerFaces.star(self, Vector2(r.end.x - 9, y + 6.5), 4.5, overall, Time.get_ticks_msec() / 1000.0)
	label(Rect2(150, 8, 20, 30), "V", GoalFont.Style.BIG_ORANGE)
	panel(Rect2(110, 228, 100, 18), PANEL)
	label(Rect2(110, 229, 100, 16), "PRESS FIRE", GoalFont.Style.BIG_ORANGE)
