class_name ModernStyle
extends RefCounted
## v2's modern menu style (owner, 2 Dec: "modernise all the menus"; the original screens stay as
## Options > Display > Menu style ORIGINAL). Drawn at the window's own resolution, so text is
## sharp at any size: a dark green page with faint pitch stripes, flat rounded cards, the
## original's orange as the accent, Godot's built-in font. Sizes are in units of the window
## height / 720 (u), so a screen looks the same at 720p, 1080p or 4K.

const PAGE_TOP := Color8(0x10, 0x2a, 0x1e)
const PAGE_BOTTOM := Color8(0x05, 0x10, 0x0b)
const STRIPE := Color(1, 1, 1, 0.025)
const LINE := Color(1, 1, 1, 0.06)
const CARD := Color(0.02, 0.06, 0.04, 0.78)
const CARD_EDGE := Color(1, 1, 1, 0.08)
const ROW := Color(1, 1, 1, 0.035)
const ROW_ALT := Color(1, 1, 1, 0.0)
const ROW_HOVER := Color(1, 1, 1, 0.09)
const HEADING := Color8(0x2c, 0x5a, 0x3c)
const MINE := Color8(0xf2, 0xa5, 0x31, 0x40)
const ACCENT := Color8(0xf2, 0xa5, 0x31)        # the original's menu orange
const ACCENT_HOVER := Color8(0xff, 0xc2, 0x5c)
const BUTTON := Color(1, 1, 1, 0.08)
const BUTTON_HOVER := Color(1, 1, 1, 0.16)
const TEXT := Color8(0xee, 0xf3, 0xf0)
const DIM := Color8(0x9f, 0xb3, 0xaa)
const DARK_TEXT := Color8(0x1a, 0x12, 0x04)
const ZONES := {"up": Color8(0x3f, 0xbf, 0x6f), "playoff": Color8(0xf2, 0xa5, 0x31), "down": Color8(0xe0, 0x4f, 0x4f)}


## Pixels per unit for a control's size.
static func unit(size: Vector2) -> float:
	return maxf(size.y / 720.0, 0.5)


static func font() -> Font:
	return ThemeDB.fallback_font


## The page behind every modern menu: a gradient, mown stripes and a halfway line with its circle.
static func page(ci: CanvasItem, size: Vector2) -> void:
	var steps := 24
	for i in steps:
		var t := float(i) / (steps - 1)
		ci.draw_rect(Rect2(0, size.y * i / steps, size.x, size.y / steps + 1), PAGE_TOP.lerp(PAGE_BOTTOM, t))
	var w := size.x / 12.0
	for i in range(0, 12, 2):
		ci.draw_rect(Rect2(i * w, 0, w, size.y), STRIPE)
	var u := unit(size)
	ci.draw_rect(Rect2(size.x / 2 - u, 0, 2 * u, size.y), LINE)
	ci.draw_arc(size / 2, size.y * 0.22, 0, TAU, 96, LINE, 2 * u, true)


static var _boxes := {}


## A rounded box (cached StyleBoxFlat per look).
static func box(ci: CanvasItem, r: Rect2, fill: Color, radius: float, edge := Color(0, 0, 0, 0), edge_w := 0.0) -> void:
	var key := "%s|%d|%s|%d" % [fill.to_html(), int(radius), edge.to_html(), int(edge_w)]
	var sb: StyleBoxFlat = _boxes.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = fill
		sb.set_corner_radius_all(int(radius))
		sb.anti_aliasing = true
		if edge_w > 0:
			sb.border_color = edge
			sb.set_border_width_all(int(maxf(edge_w, 1)))
		_boxes[key] = sb
	sb.draw(ci.get_canvas_item(), r)


## Text in a box: align 0 left, 1 centre, 2 right; vertically centred; shrunk to fit the width.
static func text(ci: CanvasItem, r: Rect2, s: String, px: float, colour := TEXT, align := 0) -> void:
	var f := font()
	var size := int(px)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	while w > r.size.x and size > 8:
		size -= 1
		w = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var asc := f.get_ascent(size)
	var desc := f.get_descent(size)
	var y := r.position.y + (r.size.y - (asc + desc)) / 2.0 + asc
	var x := r.position.x
	if align == 1:
		x = r.get_center().x - w / 2.0
	elif align == 2:
		x = r.end.x - w
	ci.draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, size, colour)


## A button: primary ones in the accent colour.
static func button(ci: CanvasItem, r: Rect2, s: String, u: float, hover: bool, primary := false) -> void:
	var fill := (ACCENT_HOVER if hover else ACCENT) if primary else (BUTTON_HOVER if hover else BUTTON)
	box(ci, r, fill, 8 * u, Color(1, 1, 1, 0.5) if hover and not primary else Color(0, 0, 0, 0), 1.5 * u if hover else 0.0)
	text(ci, r.grow(-10 * u), s, 20 * u, DARK_TEXT if primary else TEXT, 1)


## The Goal! logo from the player's disk (goal.iff), or null.
static var _logo: Texture2D
static func logo() -> Texture2D:
	if _logo == null:
		var ilbm := Ilbm.decode(_game_data_read("goal.iff"))
		if ilbm.ok():
			_logo = ImageTexture.create_from_image(ilbm.to_image(true))
	return _logo


## GameData.read through the autoload (looked up, so tests run without it).
static func _game_data_read(file_name: String) -> PackedByteArray:
	var tree := Engine.get_main_loop() as SceneTree
	var gd: Node = tree.root.get_node_or_null("GameData") if tree else null
	return gd.call("read", file_name) if gd else PackedByteArray()
