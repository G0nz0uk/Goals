extends RefCounted
## v2 pitch marks (owner's idea, 28 Nov): very subtle marks where a keeper dives or a player
## slides in, kept for the rest of the match. Presentation only. Option match/pitch_marks. Not
## the earlier v2_pitch mud, which the owner turned off ("the mud and other bits look terrible").
##
## The colour is the original's own: the commonest brown in the muddy pitch picture's goalmouth
## (vmuddy1, decoded from the player's disks at run time), taken once. A few of its pixels at a
## time, dithered over the grass, where the dive landed or along the slide. Marks are kept in
## ground coordinates (the physical pitch, which doesn't change at half time when the teams change
## ends), so they stay put and can be painted again on another view's picture.
## The shapes and amounts are v2's choices.

const FALLBACK := Color8(0x88, 0x66, 0x33)   # assumed, only if the muddy picture can't be read
const FIELD := Vector2(912, 1392)

var brown := FALLBACK
var strong := false   # snow: the grass shows through solidly (find_grass)
var marks: Array = []           # [ground point, kind ("dive" or "slide"), seed]
var _pending: Array = []        # marks not yet painted on the overlay


## The goalmouth brown of the muddy pitch picture (vertical, picture pixels): the commonest
## colour with more red than green.
func find_brown(muddy: Image, goal_rect: Rect2i) -> void:
	if muddy == null:
		return
	var counts := {}
	var r := goal_rect.intersection(Rect2i(Vector2i.ZERO, muddy.get_size()))
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := muddy.get_pixel(x, y)
			if c.r > c.g + 0.05 and c.r < 0.8:  # browns (this picture's are mauve-brown), not the lines
				var key := c.to_rgba32()
				counts[key] = counts.get(key, 0) + 1
	var best := -1
	var best_n := 0
	for k in counts:
		if counts[k] > best_n:
			best_n = counts[k]
			best = k
	if best >= 0:
		brown = Color.hex(best)


## On snow (match view): the marks are the grass under it, the commonest green in this
## rectangle of the normal pitch's picture, and they show more strongly.
func find_grass(normal: Image, rect: Rect2i) -> void:
	if normal == null:
		return
	var counts := {}
	var r := rect.intersection(Rect2i(Vector2i.ZERO, normal.get_size()))
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := normal.get_pixel(x, y)
			if c.g > c.r + 0.06 and c.g > c.b + 0.06:
				var key := c.to_rgba32()
				counts[key] = counts.get(key, 0) + 1
	var best := -1
	var best_n := 0
	for k in counts:
		if counts[k] > best_n:
			best_n = counts[k]
			best = k
	if best >= 0:
		brown = Color.hex(best)
		strong = true


func add(ground: Vector2, kind: String) -> void:
	var m := [ground, kind, marks.size() * 7919 + int(ground.x) * 31 + int(ground.y)]
	marks.append(m)
	_pending.append(m)


## Paints new marks (or every mark, all = true) on the overlay. to_picture: ground point ->
## picture pixel. Returns true if anything was painted.
func paint(overlay: Image, to_picture: Callable, all := false) -> bool:
	var list := marks if all else _pending
	_pending = []
	if list.is_empty():
		return false
	var size := overlay.get_size()
	for m in list:
		var at: Vector2 = to_picture.call(m[0])
		var rng := RandomNumberGenerator.new()
		rng.seed = int(m[2])
		var n := 7 if m[1] == "dive" else 2
		var spread := Vector2(4, 2) if m[1] == "dive" else Vector2(1, 1)
		for i in n:
			var p := Vector2i((at + Vector2(rng.randf_range(-spread.x, spread.x), rng.randf_range(-spread.y, spread.y))).round())
			if p.x < 0 or p.y < 0 or p.x >= size.x or p.y >= size.y:
				continue
			# Subtle: a mark's pixel is half brown over what is already there.
			var under := overlay.get_pixelv(p)
			var c := brown
			c.a = minf(under.a + (0.8 if strong else 0.5), 1.0 if strong else 0.85)
			overlay.set_pixelv(p, c)
	return true
