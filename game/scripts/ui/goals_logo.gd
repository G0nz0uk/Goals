class_name GoalsLogo
extends RefCounted
## v2 (owner, 7 Dec: "edit this to say goals!"): the title logo from the player's disk (goal.iff,
## "GOAL!") with an S put in before the "!", at runtime: nothing from the disk is kept or shipped.
##
## The S is drawn in the logo's own style: the letters' italic slant (SLANT px right a row up), a
## blocky S of STROKE-px bars, filled row by row with the colours the other letters have on that
## row (their gold gradient and dither, white highlight at the top), a one-pixel black outline and
## the dark grey outer edge they have. The "!" (a separate shape, found by flood fill from the
## right) moves right to make room. If the picture isn't the one expected (another version of
## the disk) it is returned as it is.

const SLANT := 0.46             # px right for each row up (measured on the A, L and !: 7 Dec)
const S_WIDTH := 44             # the S's width along a row, outline included
const GAP := 5                  # between the S and the "!"
const BAR := 11                 # the S's bars' height
const STROKE := 17              # its upright strokes' width
const OUTLINE := Color8(0, 0, 0)
const EDGE := Color8(0x44, 0x44, 0x44)

static func make(img: Image) -> Image:
	if img == null or img.get_width() < 200 or img.get_height() < 50:
		return img
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	# The "!": the shape met first coming in from the right, a third of the way down.
	var seed := Vector2i(-1, -1)
	for x in range(w - 1, w / 2, -1):
		if img.get_pixel(x, h / 3).a > 0.5:
			seed = Vector2i(x, h / 3)
			break
	if seed.x < 0:
		return img
	var bang := _shape(img, seed)
	var left := w
	var top := h
	var bottom := 0
	for p in bang:
		left = mini(left, p.x)
		top = mini(top, p.y)
		bottom = maxi(bottom, p.y)
	if bang.size() < 200 or bang.size() > 4000:
		return img   # not the picture expected
	var shift := S_WIDTH + GAP
	var out := Image.create_empty(w + shift, h, false, Image.FORMAT_RGBA8)
	out.blit_rect(img, Rect2i(0, 0, w, h), Vector2i.ZERO)
	for p in bang:
		out.set_pixelv(p, Color(0, 0, 0, 0))
	for p in bang:
		out.set_pixelv(p + Vector2i(shift, 0), img.get_pixelv(p))
	# The S where the "!" stood: its outline from top + 1 to bottom - 1 (the grey edge round it).
	var y0 := top + 1
	var y1 := bottom - 1
	var x_bottom := left + 1                 # its left edge on the bottom row
	var mask := {}
	for y in range(y0, y1 + 1):
		var off := x_bottom + (y1 - y) * SLANT
		for u in S_WIDTH:
			if _in_s(u, y - y0, y1 - y0 + 1):
				mask[Vector2i(int(round(off)) + u, y)] = true
	var fills := _row_fills(img)
	for p in mask:
		var edge := false
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not mask.has(p + d):
				edge = true
		if edge:
			out.set_pixelv(p, OUTLINE)
		else:
			var pair: Array = fills.get(p.y, [])
			out.set_pixelv(p, pair[p.x & 1] if pair.size() == 2 else Color8(0xdd, 0xaa, 0x00))
	for p in mask:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = p + d
			if not mask.has(q) and q.x >= 0 and q.x < out.get_width() and q.y >= 0 and q.y < h and out.get_pixelv(q).a < 0.5:
				out.set_pixelv(q, EDGE)
	return out


## The S, upright, in a box S_WIDTH by height: top, middle and bottom bars, the upper stroke on the
## left and the lower on the right, the outer corners cut.
static func _in_s(u: int, v: int, height: int) -> bool:
	var mid := height / 2
	var top_bar := v < BAR
	var mid_bar := v >= mid - BAR / 2 and v < mid - BAR / 2 + BAR
	var bottom_bar := v >= height - BAR
	var upper_left := v < mid and u < STROKE
	var lower_right := v >= mid and u >= S_WIDTH - STROKE
	if not (top_bar or mid_bar or bottom_bar or upper_left or lower_right):
		return false
	# Cut corners: the top left and bottom right outer corners, and the open ends' corners.
	var cut := 4
	if v + u < cut or (height - 1 - v) + (S_WIDTH - 1 - u) < cut:
		return false
	if (S_WIDTH - 1 - u) + v < cut or u + (height - 1 - v) < cut:
		return false
	return true


## Each row's fill: two pixels from the middle of the first run of at least twelve of the letters'
## fill colours (gold or the white highlight) on that row, by column parity (the dither). Not its
## first two: those are the letter's darker rim, which speckled the top of the S (owner, 30 Dec).
static func _row_fills(img: Image) -> Dictionary:
	var out := {}
	for y in img.get_height():
		var run := 0
		for x in img.get_width():
			if _fill(img.get_pixel(x, y)):
				run += 1
				if run == 12:
					var a := img.get_pixel(x - 5, y)
					var b := img.get_pixel(x - 4, y)
					out[y] = [a, b] if (x - 5) % 2 == 0 else [b, a]
					break
			else:
				run = 0
	return out


static func _fill(c: Color) -> bool:
	if c.a < 0.5:
		return false
	var gold := c.r > 0.7 and c.g > 0.5 and c.b < 0.2
	var white := c.r > 0.95 and c.g > 0.95 and c.b > 0.95
	return gold or white


## The pixels of the shape at seed (4-connected, not see-through).
static func _shape(img: Image, seed: Vector2i) -> Array:
	var seen := {seed: true}
	var todo := [seed]
	var out := []
	var size := img.get_size()
	while not todo.is_empty():
		var p: Vector2i = todo.pop_back()
		out.append(p)
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = p + d
			if q.x >= 0 and q.y >= 0 and q.x < size.x and q.y < size.y and not seen.has(q) and img.get_pixelv(q).a > 0.5:
				seen[q] = true
				todo.append(q)
	return out
