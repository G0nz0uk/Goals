extends RefCounted
## v2 LED advertising boards at the big clubs' grounds (andre, 13 Dec: "LED boards for top
## clubs"). Not in the original, whose boards are printed (the pitch pictures' adidas boards).
## Presentation only.
##
## find() looks for the board faces on the pitch picture as drawn (either view, after the ground
## is built): long bands 9-18 px thick in the boards' own colours (the face #ccccee, its letters
## #444477, the shading #88aacc; measured on the pitch pictures, 14 Dec). A board seen from
## behind (the far end in the upright view) shows no face and is left as it is. Each face found
## is covered by a dark panel of LEDs showing, in turn: a welcome to the home ground scrolling by
## in the home colours, the score, the clubs' colours chasing along, and after a goal GOAL!
## flashing in the scorers' colours. Text in a 3x5 pixel font of v2's own, drawn 2 px a dot.
## Messages, timings and colours are v2's choices.

const FACE := [0xccccee, 0x444477, 0x88aacc]
const MIN_RUN := 40           # a band this long or longer, along the board
const GAP := 2                # breaks this short (a post) don't end a run
const THICK := Vector2i(9, 18)
const BACK := Color(0.04, 0.05, 0.07)
const DOT := 2                # screen-picture px per font dot
const SPEED := 30.0           # px a second the text scrolls
const SHOW := 9.0             # seconds each message stays

## The faces, in picture pixels: {rect: Rect2i, along_x: bool}.
var boards: Array = []
var home_name := "HOME"
var away_name := "AWAY"
var colours := [[Color.WHITE, Color.RED], [Color.WHITE, Color.BLUE]]   # each side's [main, second]
var _time := 0.0
var _goal_time := -100.0
var _goal_side := 0
var _score := [0, 0]
var _strips := {}             # message -> [ImageTexture along x, ImageTexture along y]


## Finds the boards' faces on the picture (any format).
func find(img: Image) -> void:
	boards.clear()
	var pic := img.duplicate() as Image
	pic.convert(Image.FORMAT_RGB8)
	var w := pic.get_width()
	var h := pic.get_height()
	var data := pic.get_data()
	var face := PackedByteArray()
	face.resize(w * h)
	for i in w * h:
		var c := (data[i * 3] << 16) | (data[i * 3 + 1] << 8) | data[i * 3 + 2]
		face[i] = 1 if c in FACE else 0
	var found := _bands(face, w, h, true) + _bands(face, w, h, false)
	# A band's rows can group twice (one run per section, and the whole length): keep the
	# largest, not the parts inside it.
	for b in found:
		var inside := false
		for o in found:
			if o != b and (o.rect as Rect2i).grow(2).encloses(b.rect) and (o.rect as Rect2i).get_area() > (b.rect as Rect2i).get_area():
				inside = true
				break
		if not inside:
			boards.append(b)


## Bands along x (rows of long runs, grouped) or along y.
func _bands(face: PackedByteArray, w: int, h: int, along_x: bool) -> Array:
	var lines := h if along_x else w
	var length := w if along_x else h
	var runs := []   # per line: [[from, to], ...]
	for l in lines:
		var found := []
		var start := -1
		var gap := 0
		for k in length + GAP + 1:
			var on := k < length and face[(l * w + k) if along_x else (k * w + l)] == 1
			if on:
				if start < 0:
					start = k
				gap = 0
			elif start >= 0:
				gap += 1
				if gap > GAP:
					var end := k - gap
					if end - start + 1 >= MIN_RUN:
						found.append([start, end])
					start = -1
					gap = 0
		runs.append(found)
	# Group runs on neighbouring lines that overlap into bands.
	var out := []
	var open := []   # {from line, to line, a, b}
	for l in lines + 1:
		var next_open := []
		var here: Array = runs[l] if l < lines else []
		var used := {}
		for band in open:
			var joined := false
			for i in here.size():
				var r: Array = here[i]
				if r[0] <= band.b and r[1] >= band.a and not used.has(i):
					band.to = l
					band.a = mini(band.a, r[0])
					band.b = maxi(band.b, r[1])
					used[i] = true
					joined = true
					break
			if joined:
				next_open.append(band)
			else:
				var thick: int = band.to - band.from + 1
				if thick >= THICK.x and thick <= THICK.y:
					var rect := Rect2i(band.a, band.from, band.b - band.a + 1, thick) if along_x \
						else Rect2i(band.from, band.a, thick, band.b - band.a + 1)
					out.append({"rect": rect, "along_x": along_x})
		for i in here.size():
			if not used.has(i):
				next_open.append({"from": l, "to": l, "a": here[i][0], "b": here[i][1]})
		open = next_open
	return out


func tick(dt: float, score: Array, goal: bool, scorer_side: int) -> void:
	_time += dt
	if goal and _time - _goal_time > 6.0:
		_goal_time = _time
		_goal_side = scorer_side
	_score = score


## Draws every board in view (offset: the picture's top left as drawn; seen: the view's rect).
func draw(ci: CanvasItem, offset: Vector2, seen: Rect2) -> void:
	var msg := _message()
	for b in boards:
		var r := Rect2(Vector2(b.rect.position) + offset, Vector2(b.rect.size))
		if not r.intersects(seen):
			continue
		ci.draw_rect(r, BACK)
		match msg[0]:
			"chase":
				_chase(ci, r, bool(b.along_x))
			_:
				_text(ci, r, bool(b.along_x), msg[1], msg[2], msg[0] == "flash")


## What the boards show now: [kind, text, colour].
func _message() -> Array:
	if _time - _goal_time < 6.0:
		var c: Color = colours[_goal_side][0] if fmod(_time * 4.0, 2.0) < 1.0 else colours[_goal_side][1]
		return ["flash", "GOAL!  GOAL!  GOAL!  ", c]
	match int(_time / SHOW) % 3:
		0:
			return ["scroll", "WELCOME TO %s  *  " % home_name, colours[0][0]]
		1:
			return ["scroll", "%s %d - %d %s  *  " % [home_name, _score[0], _score[1], away_name], Color(1.0, 0.82, 0.25)]
	return ["chase", "", Color.WHITE]


## Text scrolling along the board (along y: reading upwards, as the printed boards do).
func _text(ci: CanvasItem, r: Rect2, along_x: bool, text: String, colour: Color, flash: bool) -> void:
	var tex: ImageTexture = _strip(text)[0 if along_x else 1]
	var size := Vector2(tex.get_size())
	var long := size.x if along_x else size.y
	var board := r.size.x if along_x else r.size.y
	var across := r.size.y if along_x else r.size.x
	var thick := size.y if along_x else size.x
	var pad := floorf((across - thick) / 2.0)
	var shift := 0.0 if flash else fposmod(_time * SPEED, long)
	var done := 0.0
	while done < board:
		var from := fposmod(shift + done, long)
		var n := minf(long - from, board - done)
		if along_x:
			ci.draw_texture_rect_region(tex, Rect2(r.position + Vector2(done, pad), Vector2(n, thick)), Rect2(from, 0, n, thick), colour)
		else:
			# Reading upwards: the strip's start at the bottom.
			var y := r.end.y - done - n
			ci.draw_texture_rect_region(tex, Rect2(Vector2(r.position.x + pad, y), Vector2(thick, n)), Rect2(0, long - from - n, thick, n), colour)
		done += n


## The two clubs' colours in blocks chasing along the board.
func _chase(ci: CanvasItem, r: Rect2, along_x: bool) -> void:
	var board := r.size.x if along_x else r.size.y
	var block := 12.0
	var shift := fposmod(_time * SPEED * 1.5, block * 4.0)
	var k := -1
	var p := -shift
	while p < board:
		k += 1
		var a := maxf(p, 0.0)
		var e := minf(p + block - 1.0, board)
		if e > a:
			var c: Color = [colours[0][0], colours[0][1], colours[1][0], colours[1][1]][k % 4]
			var inner := r.grow(-2.0)
			var seg := Rect2(r.position.x + a, inner.position.y, e - a, inner.size.y) if along_x \
				else Rect2(inner.position.x, r.end.y - e, inner.size.x, e - a)
			ci.draw_rect(seg, c.darkened(0.1))
		p += block


## The text as a white strip, along x and turned to read upwards (cached).
func _strip(text: String) -> Array:
	if _strips.has(text):
		return _strips[text]
	if _strips.size() > 16:
		_strips.clear()
	var cols := 0
	for ch in text:
		cols += 4
	var img := Image.create(maxi(cols * DOT, 1), 5 * DOT, false, Image.FORMAT_RGBA8)
	var x := 0
	for ch in text:
		var rows: Array = FONT.get(ch, FONT[" "])
		for ry in 5:
			for rx in 3:
				if String(rows[ry])[rx] == "#":
					img.fill_rect(Rect2i((x + rx) * DOT, ry * DOT, DOT, DOT), Color.WHITE)
		x += 4
	var up := Image.create(img.get_height(), img.get_width(), false, Image.FORMAT_RGBA8)
	for yy in img.get_height():
		for xx in img.get_width():
			# Turned a quarter anticlockwise: the text's start at the bottom, its top on the left.
			up.set_pixel(yy, img.get_width() - 1 - xx, img.get_pixel(xx, yy))
	_strips[text] = [ImageTexture.create_from_image(img), ImageTexture.create_from_image(up)]
	return _strips[text]


## Upper-case text only. Letters the font lacks show as a space.
static func clean(s: String) -> String:
	var out := ""
	for ch in s.to_upper():
		out += ch if FONT.has(ch) else " "
	return out


const FONT := {
	" ": ["...", "...", "...", "...", "..."], "A": [".#.", "#.#", "###", "#.#", "#.#"],
	"B": ["##.", "#.#", "##.", "#.#", "##."], "C": [".##", "#..", "#..", "#..", ".##"],
	"D": ["##.", "#.#", "#.#", "#.#", "##."], "E": ["###", "#..", "##.", "#..", "###"],
	"F": ["###", "#..", "##.", "#..", "#.."], "G": [".##", "#..", "#.#", "#.#", ".##"],
	"H": ["#.#", "#.#", "###", "#.#", "#.#"], "I": ["###", ".#.", ".#.", ".#.", "###"],
	"J": ["..#", "..#", "..#", "#.#", ".#."], "K": ["#.#", "#.#", "##.", "#.#", "#.#"],
	"L": ["#..", "#..", "#..", "#..", "###"], "M": ["#.#", "###", "###", "#.#", "#.#"],
	"N": ["##.", "#.#", "#.#", "#.#", "#.#"], "O": [".#.", "#.#", "#.#", "#.#", ".#."],
	"P": ["##.", "#.#", "##.", "#..", "#.."], "Q": [".#.", "#.#", "#.#", "##.", ".##"],
	"R": ["##.", "#.#", "##.", "#.#", "#.#"], "S": [".##", "#..", ".#.", "..#", "##."],
	"T": ["###", ".#.", ".#.", ".#.", ".#."], "U": ["#.#", "#.#", "#.#", "#.#", "###"],
	"V": ["#.#", "#.#", "#.#", "#.#", ".#."], "W": ["#.#", "#.#", "###", "###", "#.#"],
	"X": ["#.#", "#.#", ".#.", "#.#", "#.#"], "Y": ["#.#", "#.#", ".#.", ".#.", ".#."],
	"Z": ["###", "..#", ".#.", "#..", "###"], "0": ["###", "#.#", "#.#", "#.#", "###"],
	"1": [".#.", "##.", ".#.", ".#.", "###"], "2": ["##.", "..#", ".#.", "#..", "###"],
	"3": ["##.", "..#", ".#.", "..#", "##."], "4": ["#.#", "#.#", "###", "..#", "..#"],
	"5": ["###", "#..", "##.", "..#", "##."], "6": [".##", "#..", "###", "#.#", "###"],
	"7": ["###", "..#", ".#.", ".#.", ".#."], "8": ["###", "#.#", "###", "#.#", "###"],
	"9": ["###", "#.#", "###", "..#", "##."], "-": ["...", "...", "###", "...", "..."],
	"!": [".#.", ".#.", ".#.", "...", ".#."], "*": ["...", "#.#", ".#.", "#.#", "..."],
	".": ["...", "...", "...", "...", ".#."], "'": [".#.", ".#.", "...", "...", "..."],
	"&": [".#.", "#.#", ".#.", "#.#", ".##"],
}
