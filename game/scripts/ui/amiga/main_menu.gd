extends AmigaScreen
## The original's main menu, rebuilt from the recording (reference/session1 frames 224-236,
## session2 112): a $464 panel with corner studs, seven 95x22 buttons around the adidas ball,
## labels from text.eng (MainMenu) in the large orange font. The rolling pointer (AmigaScreen)
## moves over the buttons; keys and pad choose one by angle from the centre, fire selects.

## Measured button faces (Amiga pixels) and the item each opens.
const BUTTONS := [
	["options", "Options", Rect2(111, 52, 95, 22)],
	["single", "Single Match", Rect2(24, 92, 95, 22)],
	["practice", "Practice", Rect2(202, 90, 95, 22)],
	["arcade", "Arcade Challenge", Rect2(23, 137, 95, 22)],
	["league", "League", Rect2(202, 137, 95, 22)],
	["replays", "Action Replays", Rect2(51, 184, 95, 22)],
	["edit", "Edit Teams", Rect2(176, 184, 95, 22)],
	# v2 addition (career mode, 28 Nov): not in the original, in the free top right corner.
	["career", "Career", Rect2(212, 56, 88, 22)],
	# v2 (5 Dec): the original's Cup (text.eng MainMenu has "Cup"; not on the recorded menu), in
	# the free top left corner.
	["cup", "Cup", Rect2(20, 56, 88, 22)],
	# v2 (6 Dec): International (the World Finals and the European Finals), centred below the bottom row.
	["intl", "International", Rect2(111, 212, 95, 16)],
	# v2 (owner, 18 Dec): Quit, with a yes or no; the bottom right corner.
	["quit", "Quit", Rect2(212, 212, 84, 16)],
]
const PANEL_RECT := Rect2(9, 43, 303, 189)
const BALL_CENTRE := Vector2(162, 137)

var _ball: Texture2D
var _selected := 1
var _pressed := -1
var _labels := {}


func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	var img := Ilbm.decode(OriginalBinary.file("adiball.iff"))
	if img.ok():
		var image := img.to_image(true, 999)
		# The ball's square is filled with the panel's blue key colour: make it transparent.
		var key := image.get_pixel(0, 0)
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x, y).is_equal_approx(key):
					image.set_pixel(x, y, Color(0, 0, 0, 0))
		_ball = ImageTexture.create_from_image(image)
	# Labels: the game's own words (text.eng, section MainMenu), matched by their English text.
	var words: PackedStringArray = GameText.decode(OriginalBinary.file("text.eng")).sections.get("MainMenu", PackedStringArray())
	for b in BUTTONS:
		var text: String = b[1]
		for w in words:
			if w.to_lower() == text.to_lower():
				text = w
		_labels[b[0]] = text.to_upper()
	grab_focus.call_deferred()


func draw_screen() -> void:
	panel(PANEL_RECT, PANEL)
	for c in [Vector2(12, 46), Vector2(301, 46), Vector2(12, 222), Vector2(301, 222)]:
		fill_rect(Rect2(c, Vector2(7, 6)), DARK)
		fill_rect(Rect2(c, Vector2(6, 5)), LIGHT)
		fill_rect(Rect2(c + Vector2(1, 1), Vector2(5, 4)), DARK)
	for i in BUTTONS.size():
		var b: Array = BUTTONS[i]
		var face: Rect2 = b[2]
		button(face, i == _pressed)
		label(face, fit_lines(_labels.get(b[0], b[1].to_upper()), face.size.x - 4))
	# v2 (owner, 8 Dec): the release's version, under the panel's bottom right corner.
	label(Rect2(200, 238, 112, 8), "%s %s" % [GameData.TITLE.to_upper(), GameData.version()], GoalFont.Style.SMALL_ORANGE, Color.WHITE, true)
	if _ball:
		# The big ball never changes (session 1 frames 226-236); the small rolling ball that
		# moves about is the menu pointer, drawn by AmigaScreen.
		draw_texture(_ball, BALL_CENTRE - _ball.get_size() / 2.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hit := _hit(to_amiga(event.position))
		if hit >= 0 and hit != _selected:
			_selected = hit
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit := _hit(to_amiga(event.position))
		if hit >= 0:
			_selected = hit
			_choose()
	elif event.is_action_pressed("ui_accept"):
		_choose()
		accept_event()
	else:
		for action in ["ui_up", "ui_down", "ui_left", "ui_right"]:
			if event.is_action_pressed(action):
				_turn(Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down"))
				accept_event()
				return


func _hit(p: Vector2) -> int:
	for i in BUTTONS.size():
		if (BUTTONS[i][2] as Rect2).grow(2).has_point(p):
			return i
	return -1


## Keys and pad: take the button nearest that direction by angle from the big ball.
func _turn(stick: Vector2) -> void:
	if stick == Vector2.ZERO:
		return
	# Quit lies almost the same way from the ball as Edit Teams: it is reached from the buttons
	# beside it (right from International, down from Edit Teams).
	var here: String = BUTTONS[_selected][0]
	if (here == "intl" and stick.x > 0.5) or (here == "edit" and stick.y > 0.5):
		_selected = BUTTONS.size() - 1
		queue_redraw()
		return
	var best := _selected
	var best_angle := INF
	for i in BUTTONS.size() - 1:
		var to: Vector2 = (BUTTONS[i][2] as Rect2).get_center() - BALL_CENTRE
		var a := absf(stick.angle_to(to))
		if a < best_angle:
			best_angle = a
			best = i
	_selected = best
	queue_redraw()


func _choose() -> void:
	_pressed = _selected
	queue_redraw()
	await get_tree().create_timer(0.12).timeout
	_pressed = -1
	queue_redraw()
	activated.emit(BUTTONS[_selected][0])


## The pointer rolls to the button chosen by keys or pad (AmigaScreen).
func focus_rect() -> Rect2:
	return BUTTONS[_selected][2]
