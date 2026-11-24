class_name GoalFont
extends RefCounted
## The original game fonts from fonts.dat (320x145 ILBM), as Godot bitmap fonts.
##
## Four fonts, each 4 rows of 20 glyphs in 16-pixel cells, in ASCII order from space (32):
##   SMALL_SILVER rows at y 0/8/16/24 (8 px)    SMALL_ORANGE at y 32/40/48/56
##   BIG_SILVER   rows at y 64/74/84/94 (10 px) BIG_ORANGE   at y 104/114/124/134
## Capitals only, so lowercase is mapped to them. Some punctuation codes hold symbols
## (arrows for #$%&, logos and boxes after Z). Glyph widths are measured from the pixels.

enum Style { SMALL_SILVER, SMALL_ORANGE, BIG_SILVER, BIG_ORANGE }

const FIRST := 32
const COUNT := 80
const CELL := 16

static var _fonts := {}


static func get_font(style: Style) -> FontFile:
	if not _fonts.has(style):
		_fonts[style] = build(OriginalBinary.file("fonts.dat"), style)
	return _fonts[style]


## A theme using the large silver font at 2x for menus.
static func menu_theme() -> Theme:
	var t := Theme.new()
	t.default_font = get_font(Style.BIG_SILVER)
	t.default_font_size = 20
	return t


static func build(fonts_dat: PackedByteArray, style: Style) -> FontFile:
	var ilbm := Ilbm.decode(fonts_dat)
	if not ilbm.ok():
		return null
	var img := ilbm.to_image(true, 0)  # colour 0 is the background
	var big := style >= Style.BIG_SILVER
	var h := 10 if big else 8
	var y0 := (64 + (style - 2) * 40) if big else style * 32
	var font := FontFile.new()
	font.fixed_size = h
	font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.fallbacks = [ThemeDB.fallback_font]  # characters the original font lacks
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	var size := Vector2i(h, 0)
	font.set_texture_image(0, size, 0, img)
	font.set_cache_ascent(0, h, h - 1)
	font.set_cache_descent(0, h, 1)
	var space := 6 if big else 4
	var capitals := {}
	for i in COUNT:
		var code := FIRST + i
		var cell := Rect2i((i % 20) * CELL, y0 + (i / 20) * h, CELL, h)
		var extent := _extent(img, cell)
		var glyph_rect := Rect2(cell.position.x + extent.x, cell.position.y, maxi(extent.y - extent.x + 1, 1), h)
		var advance := space if code == 32 else int(glyph_rect.size.x) + 1
		_add(font, h, code, glyph_rect, advance, img)
		if code >= 65 and code <= 90:
			capitals[code] = [glyph_rect, advance]
	# Codes 96-111 hold symbols/blank cells in the sheet; lowercase text uses the capitals,
	# so map a-z last (after the sheet's own glyphs at those codes).
	for code in capitals:
		_add(font, h, code + 32, capitals[code][0], capitals[code][1], img)
	return font


## First and last non-transparent columns in a cell (x offsets), or (0, -1) if empty.
static func _extent(img: Image, cell: Rect2i) -> Vector2i:
	var lo := CELL
	var hi := -1
	for x in cell.size.x:
		for y in cell.size.y:
			if img.get_pixel(cell.position.x + x, cell.position.y + y).a > 0.5:
				lo = mini(lo, x)
				hi = maxi(hi, x)
				break
	return Vector2i(0, -1) if hi < 0 else Vector2i(lo, hi)


static func _add(font: FontFile, h: int, code: int, rect: Rect2, advance: int, _img: Image) -> void:
	var size := Vector2i(h, 0)
	font.set_glyph_texture_idx(0, size, code, 0)
	font.set_glyph_uv_rect(0, size, code, rect)
	font.set_glyph_size(0, size, code, rect.size)
	font.set_glyph_offset(0, size, code, Vector2(0, -h + 1))
	font.set_glyph_advance(0, h, code, Vector2(advance, 0))
