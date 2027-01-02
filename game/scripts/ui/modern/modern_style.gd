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
const ACCENT_HOVER := Color8(0xff, 0xff, 0xff)   # 13 Dec (owner: "a yellow and lighter yellow and it's hard to see"): white, was #ffc25c
const BUTTON := Color(1, 1, 1, 0.08)
const BUTTON_HOVER := Color(1, 1, 1, 0.16)
const TEXT := Color8(0xee, 0xf3, 0xf0)
const DIM := Color8(0x9f, 0xb3, 0xaa)
const DARK_TEXT := Color8(0x1a, 0x12, 0x04)
const ZONES := {"up": Color8(0x3f, 0xbf, 0x6f), "playoff": Color8(0xf2, 0xa5, 0x31), "down": Color8(0xe0, 0x4f, 0x4f)}


## Pixels per unit for a control's size.
static func unit(size: Vector2) -> float:
	return maxf(size.y / 720.0, 0.5)


## A pixel picture as big as fits in the middle of r, its pixels sharp.
static func fit(ci: CanvasItem, tex: Texture2D, r: Rect2) -> void:
	var k := minf(r.size.x / tex.get_width(), r.size.y / tex.get_height())
	var s := tex.get_size() * k
	ci.draw_texture_rect(tex, Rect2((r.get_center() - s / 2.0).floor(), s), false)


static func font() -> Font:
	return ThemeDB.fallback_font


## The page behind every modern menu: a gradient, mown stripes and a halfway line with its circle.
static func page(ci: CanvasItem, size: Vector2) -> void:
	var back := str(Settings.get_value("display", "menu_background"))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--menu-background="):   # screenshots
			back = a.get_slice("=", 1)
	_busy = back != "pitch"
	if _busy:
		StadiumPage.draw(ci, size, back)
		return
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
	if animated():
		# A soft band of light drifting across the pitch, like floodlights on wet grass (v2).
		var period := 11.0
		var f := fmod(clock(), period) / period
		var band := size.x * 0.22
		var x := -band * 2.0 + f * (size.x + band * 4.0)
		var slant := size.y * 0.35
		for k in 3:
			var bw := band * (1.0 - k * 0.3)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - bw / 2 + slant, 0), Vector2(x + bw / 2 + slant, 0),
				Vector2(x + bw / 2, size.y), Vector2(x - bw / 2, size.y)]), Color(1, 1, 1, 0.012))
		# The centre circle breathes a little.
		ci.draw_arc(size / 2, size.y * 0.22 + sin(clock() * 0.9) * 6 * u, 0, TAU, 96, Color(LINE, LINE.a * 0.6), 1.5 * u, true)


## v2 menu animation (ModernAnimator): on unless Options > Menu animation is off.
static func animated() -> bool:
	return can_move() and bool(Settings.get_value("display", "menu_animation"))


## Not in tests and tools, nor with --still.
static func can_move() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root.get_node_or_null("GameData") == null:
		return false   # tests and tools: still pictures
	for a in OS.get_cmdline_user_args():
		if a == "--still":   # screenshots without movement
			return false
	return true


static func clock() -> float:
	return Time.get_ticks_msec() / 1000.0


## How far item i has come into place, 0..1 (eased), when its screen opened at `born`: items
## arrive one after another (STAGGER apart), each taking ITEM_TIME. 1 when not animated.
## calm: the screen on show is the same one redrawn after a choice (main.gd): no entrance again.
static var calm := false
const STAGGER := 0.035
const ITEM_TIME := 0.3
static func enter(i: int, born: float) -> float:
	if not animated() or calm:
		return 1.0
	var t := clampf((clock() - born - i * STAGGER) / ITEM_TIME, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3)


## A rectangle moved part of the way to `to` (the focus highlight gliding between choices).
static func glide(from: Rect2, to: Rect2) -> Rect2:
	if not animated() or from.size == Vector2.ZERO:
		return to
	var k := 0.35
	return Rect2(from.position.lerp(to.position, k), from.size.lerp(to.size, k))


static var _boxes := {}


## A rounded box (cached StyleBoxFlat per look).
## Over a stadium picture the faint white of buttons and rows gets a dark backing, or their words are lost in the crowd.
static var _busy := false
static func box(ci: CanvasItem, r: Rect2, fill: Color, radius: float, edge := Color(0, 0, 0, 0), edge_w := 0.0) -> void:
	if _busy and fill.a > 0.0 and fill.a < 0.3 and fill.r > 0.99 and fill.b > 0.99:
		fill = Color(Color(0.03, 0.07, 0.08).lerp(Color.WHITE, fill.a), 0.74)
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


## Part of a box spread over several list rows (a result card): only the top corners rounded on
## its first row, only the bottom ones on its last.
static func box_part(ci: CanvasItem, r: Rect2, fill: Color, radius: float, top: bool, bottom: bool) -> void:
	var key := "part|%s|%d|%s|%s" % [fill.to_html(), int(radius), top, bottom]
	var sb: StyleBoxFlat = _boxes.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = fill
		sb.anti_aliasing = true
		sb.corner_radius_top_left = int(radius) if top else 0
		sb.corner_radius_top_right = int(radius) if top else 0
		sb.corner_radius_bottom_left = int(radius) if bottom else 0
		sb.corner_radius_bottom_right = int(radius) if bottom else 0
		_boxes[key] = sb
	sb.draw(ci.get_canvas_item(), r)


## v2 (owner, 6 Dec: "colour these better showing weaks and strengths"): a skill's colour, from
## red (weak) through amber to green (strong). v2's own bands, out of TeamFile.SKILL_MAX (200).
const SKILL_COLOURS := [[160, Color8(0x3f, 0xbf, 0x6f)], [125, Color8(0x9c, 0xc8, 0x3e)], [90, Color8(0xf2, 0xa5, 0x31)], [0, Color8(0xe0, 0x4f, 0x4f)]]
static func skill_colour(value: int) -> Color:
	for band in SKILL_COLOURS:
		if value >= int(band[0]):
			return band[1]
	return SKILL_COLOURS[-1][1]


## Text in a box: align 0 left, 1 centre, 2 right; vertically centred; shrunk to fit the width.
static func text(ci: CanvasItem, r: Rect2, s: String, px: float, colour := TEXT, align := 0) -> int:   # the size it was drawn at
	s = AlteredClubs.shown(s)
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
	return size


## A button: primary ones in the accent colour.
static var watched := Callable()   # tests (menu_flow): told of every button drawn, (page, rect, words, letters' size)
static func button(ci: CanvasItem, r: Rect2, s: String, u: float, hover: bool, primary := false, px := 0.0) -> void:   # px: its row's (row)
	# 13 Dec (owner: highlights hard to see): the chosen button is white with dark text and an
	# orange ring around it, whatever kind it is.
	var fill := ACCENT_HOVER if hover else (ACCENT if primary else BUTTON)
	if hover:
		box(ci, r.grow(4 * u), Color(0, 0, 0, 0), 11 * u, ACCENT, 2.5 * u)
	box(ci, r, fill, 8 * u, Color(0, 0, 0, 0), 0.0)
	var drawn := text(ci, r.grow(-10 * u) if px <= 0.0 else r.grow_individual(-4 * u, 0, -4 * u, 0), s, px if px > 0.0 else 20 * u, DARK_TEXT if primary or hover else TEXT, 1)
	if watched.is_valid():
		watched.call(ci, r, s, drawn)


## A row of buttons with their words all one size (the owner, 1 Jan 2027: "we need all the fonts to be the same size"; each button used to
## shrink its own): {px, widths}. As wide as each other, `most` at the widest, while the longest word fits; else each as wide as its word
## needs, and smaller letters for them all only when even that is too much. `least` is the room around a word.
static func row(words: Array, width: float, gap: float, u: float, most := INF, least := 20.0) -> Dictionary:
	var n := words.size()
	if n == 0:
		return {"px": 20 * u, "widths": []}
	var room := width - gap * (n - 1)
	var each := minf(room / n, most)
	var px := int(20 * u)
	while true:
		var wide := words.map(func(s): return font().get_string_size(AlteredClubs.shown(String(s)), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + least * u)
		if wide.max() <= each:
			return {"px": float(px), "widths": wide.map(func(_w): return each)}
		var sum: float = wide.reduce(func(a, b): return a + b, 0.0)
		if sum <= room:
			var more := (room - sum) / n if most == INF else minf((room - sum) / n, 30 * u)
			return {"px": float(px), "widths": wide.map(func(w): return w + more)}
		if px <= 8:   # no smaller: a narrow window, or a very long search
			return {"px": float(px), "widths": wide.map(func(w): return w * room / sum)}
		px -= 1
	return {}


## The letters' size for buttons laid out already, each [words, width]: as big as fits them all (the owner, 2 Jan 2027: "same font size at
## the bottom of menus").
static func same(buttons: Array, u: float) -> float:
	var px := int(20 * u)
	while px > 8 and buttons.any(func(b): return font().get_string_size(AlteredClubs.shown(String(b[0])), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > float(b[1]) - 12 * u):
		px -= 1
	return float(px)


## The Goal! logo from the player's disk (goal.iff), or null.
static var _logo: Texture2D
static func logo() -> Texture2D:
	if _logo == null:
		var ilbm := Ilbm.decode(_game_data_read("goal.iff"))
		if ilbm.ok():
			_logo = ImageTexture.create_from_image(GoalsLogo.make(ilbm.to_image(true)))   # "GOALS!" (owner, 7 Dec)
	return _logo


## GameData.read through the autoload (looked up, so tests run without it).
static func _game_data_read(file_name: String) -> PackedByteArray:
	var tree := Engine.get_main_loop() as SceneTree
	var gd: Node = tree.root.get_node_or_null("GameData") if tree else null
	return gd.call("read", file_name) if gd else PackedByteArray()


static var _kits := {}
static var _palette: Array = []


## A team's kit as the original's kit-style icon (kit1ico.iff ... kit6ico.iff from the player's
## disk) in its colours; `which` 0 first kit, 1 second. Cached per look.
static func kit_icon(t: TeamFile.Team, which := 0) -> Texture2D:
	if t == null or t.kit.size() < 6:
		return null
	if _palette.is_empty():
		_palette = Kits.palette(OriginalBinary.file("master.dex"))
		if _palette.is_empty():
			return null
	var kit := t.kit_of(which)
	var key := "%d:%d:%d" % [kit.style, kit.main, kit.second]
	if not _kits.has(key):
		var img := Kits.icon(OriginalBinary.file("kit%dico.iff" % (mini(kit.style, 5) + 1)),
			_palette[kit.main & 15].colour, _palette[kit.second & 15].colour)
		if img:
			# The icon's square (the kit designer's panel colour) made see-through.
			var bg := img.get_pixel(0, 0)
			for y in img.get_height():
				for x in img.get_width():
					if img.get_pixel(x, y).is_equal_approx(bg):
						img.set_pixel(x, y, Color(0, 0, 0, 0))
		_kits[key] = ImageTexture.create_from_image(img) if img else null
	return _kits[key]


## A team's first-kit colour (for stripes and badges).
static func kit_colour(t: TeamFile.Team, second := false) -> Color:
	if t == null or t.kit.size() < 6:
		return ACCENT
	if _palette.is_empty():
		_palette = Kits.palette(OriginalBinary.file("master.dex"))
		if _palette.is_empty():
			return ACCENT
	var kit := t.kit_of(0)
	return _palette[(kit.second if second else kit.main) & 15].colour


## A small rounded tag (a rating, "YOU", "CPU").
static func tag(ci: CanvasItem, r: Rect2, s: String, u: float, fill: Color, colour := TEXT) -> void:
	box(ci, r, fill, r.size.y / 2.0)
	text(ci, r.grow(-4 * u), s, r.size.y * 0.6, colour, 1)


## A search or text field: rounded, dim placeholder when empty, a caret when focused.
static func field(ci: CanvasItem, r: Rect2, s: String, placeholder: String, u: float, focused: bool) -> void:
	box(ci, r, Color(0, 0, 0, 0.35), r.size.y / 2.0, ACCENT if focused else Color(1, 1, 1, 0.14), 1.5 * u)
	var inner := r.grow_individual(-18 * u, 0, -18 * u, 0)
	if s == "":
		text(ci, inner, placeholder, 17 * u, DIM, 0)
	else:
		text(ci, inner, s + ("|" if focused else ""), 18 * u, TEXT, 0)


## A row with a label on the left and a value between < and > steppers on the right; returns
## the two arrow rects [left, right] for hit testing.
static func stepper(ci: CanvasItem, r: Rect2, label: String, value: String, u: float, focused: bool, hover := "") -> Array:
	box(ci, r, BUTTON_HOVER if focused else Color(1, 1, 1, 0.05), 10 * u, ACCENT if focused else Color(0, 0, 0, 0), 1.5 * u if focused else 0.0)
	text(ci, Rect2(r.position.x + 20 * u, r.position.y, r.size.x * 0.5, r.size.y), label, 18 * u, TEXT, 0)
	var aw := r.size.y - 14 * u
	var right := Rect2(r.end.x - 8 * u - aw, r.position.y + 7 * u, aw, aw)
	var vw := 190 * u
	var left := Rect2(right.position.x - vw - aw - 16 * u, right.position.y, aw, aw)
	for a in [[left, "<", "left"], [right, ">", "right"]]:
		box(ci, a[0], BUTTON_HOVER if hover == a[2] else BUTTON, aw / 2.0)
		_triangle(ci, a[0].get_center(), 6 * u, -1 if a[1] == "<" else 1, TEXT)
	text(ci, Rect2(left.end.x + 8 * u, r.position.y, vw, r.size.y), value, 19 * u, ACCENT if focused else TEXT, 1)
	return [left, right]


static func _triangle(ci: CanvasItem, c: Vector2, s: float, dir: int, colour: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(dir * s, 0), c + Vector2(-dir * s * 0.7, -s), c + Vector2(-dir * s * 0.7, s)]), colour)
