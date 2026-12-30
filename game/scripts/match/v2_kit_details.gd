extends RefCounted
## v2 kit details (owner, 28 Nov: "a small club badge on the chest, a sponsor's name across the
## front and the player's number on the back"). Not in the original, whose shirts are plain.
## Option match/kit_details.
##
## Drawn over the player's sprite in quarter sprite pixels (a screen pixel at the usual 4x zoom),
## or one screen pixel where that is bigger (from 2 screen pixels a sprite pixel; below that they
## are left out, too small to read; was 3, which left them out at 720p): the shirt number
## on the back (frames facing away), a badge three quarters of a sprite pixel square in the
## second kit colour on the left chest and the sponsor across the front (frames facing the camera). Letters and digits
## are v2's own 3x5 font. Sponsors are v2's own made-up names, one per club, picked from the
## club's name: no real brands and no club crests.
##
## The torso is found on the player sheet itself: the first rows of kit-coloured pixels (not
## black, not skin, not the shadow, not see-through) under the hair (the ponytail's hair box),
## from the first row at least six pixels wide: the shoulders.

const SPONSORS := ["NOVA", "ORBIT", "KITE", "ACORN", "LUMEN", "MAPLE", "BRAVO", "VOLT", "PIXEL",
	"ZEPHA", "QUILL", "RAVEN", "OTTER", "COMET", "DYNA", "MOSS", "HAVEN", "FLINT"]

## 3x5 font, rows top to bottom, 3 bits each (4 = left column).
const FONT := {
	"0": [7, 5, 5, 5, 7], "1": [2, 6, 2, 2, 7], "2": [7, 1, 7, 4, 7], "3": [7, 1, 3, 1, 7],
	"4": [5, 5, 7, 1, 1], "5": [7, 4, 7, 1, 7], "6": [7, 4, 7, 5, 7], "7": [7, 1, 1, 2, 2],
	"8": [7, 5, 7, 5, 7], "9": [7, 5, 7, 1, 7],
	"A": [2, 5, 7, 5, 5], "B": [6, 5, 6, 5, 6], "C": [3, 4, 4, 4, 3], "D": [6, 5, 5, 5, 6],
	"E": [7, 4, 6, 4, 7], "F": [7, 4, 6, 4, 4], "G": [3, 4, 5, 5, 3], "H": [5, 5, 7, 5, 5],
	"I": [7, 2, 2, 2, 7], "J": [1, 1, 1, 5, 2], "K": [5, 5, 6, 5, 5], "L": [4, 4, 4, 4, 7],
	"M": [5, 7, 7, 5, 5], "N": [6, 5, 5, 5, 5], "O": [2, 5, 5, 5, 2], "P": [6, 5, 6, 4, 4],
	"Q": [2, 5, 5, 6, 3], "R": [6, 5, 6, 5, 5], "S": [3, 4, 2, 1, 6], "T": [7, 2, 2, 2, 2],
	"U": [5, 5, 5, 5, 7], "V": [5, 5, 5, 5, 2], "W": [5, 5, 7, 7, 5], "X": [5, 5, 2, 5, 5],
	"Y": [5, 5, 2, 2, 2], "Z": [7, 1, 2, 4, 7]}

var _torsos := {}     # sheet name -> Array of Rect2i (torso in each 16x24 cell, sheet pixels)


static func sponsor_for(club: String) -> String:
	return SPONSORS[(("sponsor:" + club).hash() & 0x7fffffff) % SPONSORS.size()]


## The torso box in each cell of a player sheet (sheet pixels within the cell), or an empty
## Rect2i where none is found. hair_box(cell) -> Rect2i gives the hair.
## dark_kit: the kit has black in it (stripes, a black shirt), so black pixels below the hair
## count as shirt (owner, 29 Nov: no details showed; a black-and-yellow striped side's torso
## was never found, its stripes taken for hair and boots).
func torso(sheet: String, img: Image, cell: int, hair: Rect2i, dark_kit := false) -> Rect2i:
	if not _torsos.has(sheet):
		_torsos[sheet] = {}
	var cache: Dictionary = _torsos[sheet]
	if cache.has(cell):
		return cache[cell]
	var box := Rect2i()
	if hair.has_area():
		var per_row := img.get_width() / 16
		var ox := (cell % per_row) * 16
		var oy := (cell / per_row) * 24
		var x0 := maxi(hair.position.x - 3, 0)
		var x1 := mini(hair.end.x + 3, 16)
		var top := -1
		for y in range(hair.end.y, 24):
			var n := 0
			var row := Rect2i()
			for x in range(x0, x1):
				if _kit(img.get_pixel(ox + x, oy + y), dark_kit):
					n += 1
					row = Rect2i(x, y, 1, 1) if not row.has_area() else row.expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
			if top < 0 and n >= 6:  # the shoulders (a face row, between them, is narrower)
				top = y
			if top >= 0:
				if y >= top + 5 or n == 0:
					break
				box = row if not box.has_area() else box.merge(row)
	cache[cell] = box
	return box


static func _kit(c: Color, dark_kit := false) -> bool:
	if c.a < 0.9:
		return false
	if c.r < 0.08 and c.g < 0.08 and c.b < 0.08 and not dark_kit:
		return false  # hair and boots
	return not c.is_equal_approx(Looks.SKIN)


## Text in the 3x5 font, centred on `centre` (top edge at centre.y), unit = one screen pixel in
## sprite pixels.
static func draw_text(canvas: CanvasItem, text: String, centre: Vector2, unit: float, colour: Color, edge := Color(0, 0, 0, 0)) -> void:
	if edge.a > 0.0:  # an edge round the letters, drawn first (readable over stripes)
		for o in [Vector2(-unit, 0), Vector2(unit, 0), Vector2(0, -unit), Vector2(0, unit)]:
			draw_text(canvas, text, centre + o, unit, edge)
	var width := (text.length() * 4 - 1) * unit
	var x := centre.x - width / 2.0
	for ch in text:
		var rows: Array = FONT.get(ch, [])
		for r in rows.size():
			for b in 3:
				if int(rows[r]) & (4 >> b):
					canvas.draw_rect(Rect2(Vector2(x + b * unit, centre.y + r * unit), Vector2(unit, unit)), colour)
		x += 4 * unit


## True when two colours are too close in brightness to read one on the other.
static func clash(a: Color, b: Color) -> bool:
	return absf(a.get_luminance() - b.get_luminance()) < 0.3


static func ink(main: Color) -> Color:
	return Color(0.08, 0.08, 0.1) if main.get_luminance() > 0.55 else Color(0.95, 0.95, 0.95)
