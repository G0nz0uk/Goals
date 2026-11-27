class_name AmigaScreen
extends Control
## Base for screens rebuilt from the original game: a 320x256 Amiga screen, scaled to fit the
## window (whole-number scale when it fits), drawn with the original's colours and fonts.
## Layouts are measured from recordings of the original (reference/, NOTES.md) and cross-checked
## with the .men menu files where they agree.

## OCS colours measured from the original menus.
const BLACK := Color8(0, 0, 0)
const PANEL := Color8(0x44, 0x66, 0x44)      # $464 main menu panel
const FACE := Color8(0x44, 0x66, 0x55)       # $465 button face
const LIGHT := Color8(0xaa, 0xdd, 0xdd)      # $ADD bevel highlight
const DARK := Color8(0x33, 0x33, 0x33)       # $333 bevel shadow
const SIZE := Vector2(320, 256)

signal activated(id: String)

var k := 1.0             # pixels per Amiga pixel
var origin := Vector2.ZERO
## What fills the window around and behind the panels. The original's screens are on black;
## v2 shows the match through it when a screen opens over a match (match/overlay_alpha).
var backdrop := BLACK

## The menu pointer (SPS $20932 interrupt, $20a9c draw): a rolling football sprite. Its
## position carries over between screens as in the original (centred only the first time).
## Mouse: the pointer follows the mouse. D-pad, stick and arrow keys move it freely, as the
## original's joystick does, with its acceleration (SPS $b338: speed +$40 per update from 0, at
## most $800, times $80 per axis, 16.16 pixels; diagonals not normalised), and fire (pad A,
## Enter, Space) clicks whatever is under it (owner, 26 Nov: the old v2 jump between buttons
## didn't work for him). Screens see these as mouse events, so every screen works the same.
static var _pointer_atlas: Texture2D
static var _pointer := Vector2(160, 128)   # hotspot, Amiga pixels
static var _roll := Vector2i.ZERO          # movement counters that pick the frame
static var _pointer_set := false
static var _screens_shown := 0
var _pointer_speed := 0
var _pointer_by_mouse := true
var _tick_time := 0.0
const POINTER_TICK := 1.0 / 50.0
## Sprite top-left relative to the hotspot. The original places the sprite at HSTART x+$80 and
## VSTART $a9 - height/2 + y (SPS $20a9c); with the usual PAL display window ($2c81) that is
## 1 pixel left and 3 up. Unverified: the game's display window start.
const POINTER_OFFSET := Vector2(-1, -3)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)
	if _pointer_atlas == null:
		var img := AmigaSprites.decode_pointer(OriginalBinary.payload(), AmigaSprites.POINTER_ADDRESS - OriginalBinary.BASE)
		if img:
			_pointer_atlas = ImageTexture.create_from_image(img)
	if not _pointer_set:
		_pointer_set = true
		_pointer = SIZE / 2.0
	# The pointer replaces the system cursor while any original screen is showing.
	_screens_shown += 1
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	tree_exiting.connect(func() -> void:
		_screens_shown -= 1
		if _screens_shown <= 0:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE)
	set_process(true)


## Override: the rectangle of the button keys or pad chose before the pointer moved freely.
## Kept for screenshots and tests; not used for steering any more.
func focus_rect() -> Rect2:
	return Rect2()


## Override: true while fire should reach the screen as itself rather than as a click under
## the pointer (the match screen's PRESS FIRE TO START takes fire anywhere).
func fire_anywhere() -> bool:
	return false


const _DIRECTIONS := ["ui_left", "ui_right", "ui_up", "ui_down"]


## Each screen overrides this; the pointer feeds it mouse events (_click, _process).
func _gui_input(_event: InputEvent) -> void:
	pass


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouseMotion:
		_pointer_by_mouse = true
		_pointer_speed = 0
		var p := to_amiga(event.position).clamp(Vector2.ZERO, SIZE - Vector2.ONE)
		_move_pointer(p)
		return
	if event is InputEventMouse or get("_typing") == true:
		return
	for a in _DIRECTIONS:
		if event.is_action(a):
			_pointer_by_mouse = false
			get_viewport().set_input_as_handled()  # the pointer moves in _process
			return
	if event.is_action("ui_accept") and not event.is_echo() and not fire_anywhere():
		get_viewport().set_input_as_handled()
		_click(event.is_pressed())


## Fire with the pointer: a left click where the ball is.
func _click(pressed: bool) -> void:
	var at := origin + _pointer * k
	var motion := InputEventMouseMotion.new()
	motion.position = at
	_gui_input(motion)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.position = at
	_gui_input(click)


func _process(delta: float) -> void:
	var stick := Vector2(_axis("ui_left", "ui_right"), _axis("ui_up", "ui_down"))
	if stick == Vector2.ZERO or get("_typing") == true:
		_pointer_speed = 0
		_tick_time = 0.0
		return
	_pointer_by_mouse = false
	_tick_time = minf(_tick_time + delta, POINTER_TICK * 5)
	while _tick_time >= POINTER_TICK:
		_tick_time -= POINTER_TICK
		_pointer_speed = mini(_pointer_speed + 0x40, 0x800)
		var step := _pointer_speed * 0x80 / 65536.0
		_move_pointer((_pointer + stick * step).clamp(Vector2.ZERO, SIZE - Vector2.ONE))
	# Hover follows the pointer, as it does for the mouse.
	var motion := InputEventMouseMotion.new()
	motion.position = origin + _pointer * k
	_gui_input(motion)


## -1, 0 or 1: the original joystick is digital.
func _axis(negative: String, positive: String) -> float:
	var v := Input.get_action_strength(positive) - Input.get_action_strength(negative)
	return 0.0 if absf(v) < 0.35 else signf(v)


func _move_pointer(p: Vector2) -> void:
	var before := Vector2i(_pointer.floor())
	_pointer = p
	_roll += Vector2i(_pointer.floor()) - before
	queue_redraw()


func _draw_pointer() -> void:
	if _pointer_atlas == null:
		return
	var frame := ((_roll.x & 6) << 1) | ((_roll.y & 6) >> 1)
	draw_texture_rect_region(_pointer_atlas, Rect2(_pointer.floor() + POINTER_OFFSET, Vector2(16, 16)), Rect2(frame * 16, 0, 16, 16))


func _layout() -> void:
	# Fill the window like the original fills the screen (nearest-neighbour keeps pixels sharp).
	k = minf(size.x / SIZE.x, size.y / SIZE.y)
	origin = ((size - SIZE * k) / 2.0).floor()


## Amiga coordinates of a screen position.
func to_amiga(p: Vector2) -> Vector2:
	return (p - origin) / k


func _draw() -> void:
	_layout()
	draw_rect(Rect2(Vector2.ZERO, size), backdrop)
	draw_set_transform(origin, 0.0, Vector2(k, k))
	draw_screen()
	draw_set_transform(origin, 0.0, Vector2(k, k))
	_draw_pointer()
	draw_set_transform(Vector2.ZERO)


## Override: draw in Amiga pixels (0-320 x 0-256).
func draw_screen() -> void:
	pass


## A bevelled panel: light top/left, dark bottom/right, as the original draws them.
func panel(r: Rect2, fill: Color, bevel := 1.0) -> void:
	draw_rect(r, fill)
	draw_rect(Rect2(r.position, Vector2(r.size.x, bevel)), LIGHT)
	draw_rect(Rect2(r.position, Vector2(bevel, r.size.y)), LIGHT)
	draw_rect(Rect2(Vector2(r.position.x, r.end.y - bevel), Vector2(r.size.x, bevel)), DARK)
	draw_rect(Rect2(Vector2(r.end.x - bevel, r.position.y), Vector2(bevel, r.size.y)), DARK)


## A button as in the main menu: 2-pixel bevels around the face and a dark drop shadow.
## `face` is the measured face rectangle; pressed buttons swap the bevel colours.
func button(face: Rect2, pressed := false, fill := FACE) -> void:
	var outer := face.grow(2)
	draw_rect(Rect2(outer.position + Vector2(2, 2), outer.size), DARK)  # shadow
	draw_rect(outer, BLACK)
	var hi := DARK if pressed else LIGHT
	var lo := LIGHT if pressed else DARK
	draw_rect(Rect2(outer.position, Vector2(outer.size.x, 1)), hi)
	draw_rect(Rect2(outer.position, Vector2(1, outer.size.y)), hi)
	draw_rect(Rect2(outer.position + Vector2(2, 2), Vector2(outer.size.x - 2, 1)), hi)
	draw_rect(Rect2(outer.position + Vector2(2, 2), Vector2(1, outer.size.y - 2)), hi)
	draw_rect(Rect2(Vector2(outer.position.x, outer.end.y - 1), Vector2(outer.size.x, 1)), lo)
	draw_rect(Rect2(Vector2(outer.end.x - 1, outer.position.y), Vector2(1, outer.size.y)), lo)
	draw_rect(face, fill)


## Text in an original font, centred in `r` (lines split on \n), at the font's own size.
## `right` aligns each line to the right edge of `r` instead, `left` to the left edge.
func label(r: Rect2, text: String, style := GoalFont.Style.BIG_ORANGE, colour := Color.WHITE, right := false, left := false) -> void:
	var font := GoalFont.get_font(style)
	var h := 10 if style >= GoalFont.Style.BIG_SILVER else 8
	var lines := text.split("\n")
	var y := r.position.y + (r.size.y - lines.size() * (h + 1)) / 2.0 + h - 1
	for line in lines:
		# Centred; a line wider than its box is squeezed to fit (the original's tighter
		# spacing fits names like HEART OF MIDLOTHIAN into a 90-pixel button), 2 px clear of
		# each side so it stays off the button's bevel.
		var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, h).x
		var squeeze := minf(1.0, (r.size.x - 4.0) / maxf(w, 1.0))
		var x := r.end.x - w * squeeze if right else (r.position.x if left else r.get_center().x - w * squeeze / 2.0)
		draw_set_transform(origin + Vector2(x, 0) * k, 0.0, Vector2(k * squeeze, k))
		draw_string(font, Vector2(0, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, h, colour)
		draw_set_transform(origin, 0.0, Vector2(k, k))
		y += h + 1


## Splits `text` over two lines when it is wider than `width` (the original's menu buttons
## show SINGLE / MATCH, ARCADE / CHALLENGE, ACTION / REPLAYS on two lines, EDIT TEAMS on one).
func fit_lines(text: String, width: float, style := GoalFont.Style.BIG_ORANGE) -> String:
	var font := GoalFont.get_font(style)
	var h := 10 if style >= GoalFont.Style.BIG_SILVER else 8
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, h).x <= width or not " " in text:
		return text
	var words := text.split(" ")
	var half := words.size() / 2.0
	return " ".join(words.slice(0, ceili(half))) + "\n" + " ".join(words.slice(ceili(half)))
