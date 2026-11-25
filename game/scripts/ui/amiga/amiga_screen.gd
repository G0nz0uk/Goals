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


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)


func _layout() -> void:
	# Fill the window like the original fills the screen (nearest-neighbour keeps pixels sharp).
	k = minf(size.x / SIZE.x, size.y / SIZE.y)
	origin = ((size - SIZE * k) / 2.0).floor()


## Amiga coordinates of a screen position.
func to_amiga(p: Vector2) -> Vector2:
	return (p - origin) / k


func _draw() -> void:
	_layout()
	draw_rect(Rect2(Vector2.ZERO, size), BLACK)
	draw_set_transform(origin, 0.0, Vector2(k, k))
	draw_screen()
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
		# spacing fits names like HEART OF MIDLOTHIAN into a 90-pixel button).
		var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, h).x
		var squeeze := minf(1.0, (r.size.x + 2.0) / maxf(w, 1.0))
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
